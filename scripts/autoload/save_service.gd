extends Node

## Campaign save, user://save.json (P1-19 hardening, after the dev save was lost on 2026-11-12).
## - Headless `-s` scripts (tests, tools/sim_combat.gd, tools/screens/*) never read or write the
##   real save. Several of them can run at once; one that read a half-written file used to start
##   a new game and save it over the owner's save.
## - A save is written to a temp file, read back, the previous good save becomes `.bak`, and only
##   then is the temp file renamed into place. A crash mid-write leaves the old save intact.
## - A save that fails to load is never overwritten: it is copied aside
##   (save.broken-<unix time>.json) and the `.bak` is loaded instead when it is readable.
## - A save from a newer build (its "version" > SAVE_VERSION, P8-02, doc 14 §5.1) is neither
##   loaded nor overwritten: `newer_save_version` says so and the title screen asks first.

const SAVE_PATH := "user://save.json"

## Where the campaign is saved. Tests point it at a scratch folder.
var save_path: String = SAVE_PATH
## False while a `-s` script runs: save_game() and load_game() do nothing.
var enabled: bool = true
## True once there is a campaign worth continuing (P7-01 title screen "Continuar"): a save was
## loaded at start, or the player has entered the town this session. A first run starts false.
var campaign_started: bool = false
## P8-02: the version of a save.json written by a newer build (0 = none). While it is set, the
## save is left alone; `set_aside_newer()` moves it out of the way for a new campaign.
var newer_save_version: int = 0


func _ready() -> void:
	enabled = not is_script_run()
	if not enabled:
		seed_from_args()
		# Scripts start from a fresh catalog party, not the owner's campaign.
		GameState.reset_party_from_catalog()
		return
	campaign_started = load_game()
	if not campaign_started:
		GameState.reset_party_from_catalog(true)  # new campaign: random 2 warriors + 2 supports
	save_game()


## P7-08: a `-s` script started with `-- --seed N` rolls the global RNG (randi, randf,
## shuffle) from seed N from here on, so a test that rolls dice does the same every run.
## tests/run_tests.gd passes one to every test; without it a script stays random.
static func seed_from_args() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = a.find("--seed")
	if i >= 0 and i + 1 < a.size() and a[i + 1].is_valid_int():
		seed(int(a[i + 1]))


## True when Godot was started with `-s`/`--script` (the main loop is the script's SceneTree),
## or with `-- --smoke` (P8-01: the exported build's boot check, scripts/bootstrap/smoke_check.gd).
static func is_script_run() -> bool:
	var args: PackedStringArray = OS.get_cmdline_args()
	if args.has("-s") or args.has("--script") or OS.get_cmdline_user_args().has("--smoke"):
		return true
	var loop: MainLoop = Engine.get_main_loop()
	return loop != null and loop.get_script() != null


func save_game() -> void:
	if not enabled or newer_save_version > 0:
		return
	save_to(save_path, GameState.to_save_dict())


## Dev reset (debug builds): deletes the save and its backup so the next start is a first run.
## Copies of broken saves are left alone.
func wipe_save() -> void:
	for p in [save_path, backup_path(save_path), save_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(_abs(p))


## A brand-new campaign (title screen "Nueva campaña", the hub's DEV reset): the save and its
## backup are deleted (only when saving is on: a `-s` script never touches the owner's save),
## GameState starts over as on a first run, and the fresh campaign is saved.
func new_campaign() -> void:
	if enabled:
		wipe_save()
	GameState.dev_reset_campaign()
	save_game()


func load_game() -> bool:
	if not enabled:
		return false
	return load_from(save_path)


static func backup_path(path: String) -> String:
	return path + ".bak"


## P8-02: the save version of parsed save `data` when it is newer than `current`, else 0.
static func newer_version_of(data: Variant, current: int = -1) -> int:
	var cur: int = current if current >= 0 else int(GameState.SAVE_VERSION)
	if data is Dictionary and int(data.get("version", 0)) > cur:
		return int(data.get("version", 0))
	return 0


## P8-02: copies the newer save at `path` aside as save.newer-v<N>.json and removes it (and its
## `.bak`, also kept as save.newer-v<N>.json.bak), so a new campaign can start. Returns the copy.
func set_aside_newer(path: String = "") -> String:
	var src: String = path if path != "" else save_path
	var ver: int = newer_version_of(_read(src))
	if ver <= 0:
		ver = newer_save_version
	var dest: String = src.get_base_dir().path_join("save.newer-v%d.json" % ver)
	if FileAccess.file_exists(src):
		if DirAccess.copy_absolute(_abs(src), _abs(dest)) != OK:
			return ""
		DirAccess.remove_absolute(_abs(src))
	var bak: String = backup_path(src)
	if FileAccess.file_exists(bak):
		DirAccess.copy_absolute(_abs(bak), _abs(dest + ".bak"))
		DirAccess.remove_absolute(_abs(bak))
	newer_save_version = 0
	return dest


## Writes `data` to `path` safely (temp file, read back, old save → .bak, rename). False on failure.
func save_to(path: String, data: Dictionary) -> bool:
	var tmp: String = path + ".tmp"
	if FileAccess.file_exists(path) and newer_version_of(_read(path)) > 0:
		push_warning("SaveService: %s is from a newer version of the game; not overwritten" % path)
		return false
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("SaveService: cannot write %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if _read(tmp) == null:
		push_warning("SaveService: %s did not read back; the old save is kept" % tmp)
		DirAccess.remove_absolute(_abs(tmp))
		return false
	if FileAccess.file_exists(path):
		if _read(path) != null:
			# The current save is good: it becomes the backup.
			var bak: String = backup_path(path)
			if FileAccess.file_exists(bak):
				DirAccess.remove_absolute(_abs(bak))
			DirAccess.rename_absolute(_abs(path), _abs(bak))
		else:
			# Unreadable: load_from already copied it aside; keep the older .bak as is.
			DirAccess.remove_absolute(_abs(path))
	var err: Error = DirAccess.rename_absolute(_abs(tmp), _abs(path))
	if err != OK:
		push_warning("SaveService: cannot move %s into place (%s)" % [tmp, error_string(err)])
		return false
	return true


## Loads `path` into GameState. An unreadable save is copied aside and the `.bak` is tried.
func load_from(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data: Variant = _read(path)
	var newer: int = newer_version_of(data)
	if newer > 0:
		newer_save_version = newer
		push_warning("SaveService: %s is save version %d (this build: %d); left alone" % [path, newer, GameState.SAVE_VERSION])
		return false
	if data != null:
		GameState.apply_save_data(data)
		return true
	var kept: String = _keep_broken(path)
	push_warning("SaveService: %s is unreadable; copied to %s" % [path, kept])
	var bak: String = backup_path(path)
	if FileAccess.file_exists(bak):
		data = _read(bak)
		if newer_version_of(data) > 0:
			newer_save_version = newer_version_of(data)
			return false
		if data != null:
			push_warning("SaveService: loaded the backup %s" % bak)
			GameState.apply_save_data(data)
			return true
	return false


## The parsed save (a Dictionary) or null when the file is missing, empty or not valid JSON.
static func _read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	# JSON.parse() returns the error instead of printing it (a broken save is handled, not a bug).
	var json := JSON.new()
	if json.parse(f.get_as_text()) != OK or not (json.data is Dictionary):
		return null
	return json.data


## Copies an unreadable save next to it as <name>.broken-<unix time>.json; returns that path.
static func _keep_broken(path: String) -> String:
	var dest: String = "%s.broken-%d.json" % [path.get_basename(), int(Time.get_unix_time_from_system())]
	DirAccess.copy_absolute(_abs(path), _abs(dest))
	return dest


static func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)
