extends Node

## Campaign saves: three slots, user://save_1.json … save_3.json (P9-80), each written safely by
## scripts/data/safe_file.gd with its own `.bak` (P1-19 hardening, after the dev save was lost on
## 2026-11-12).
## - Headless `-s` scripts (tests, tools/sim_combat.gd, tools/screens/*) never read or write the
##   real saves. Several of them can run at once; one that read a half-written file used to start
##   a new game and save it over the owner's save. A test turns this on for a scratch folder:
##   `base_dir = dir; enabled = true; start()`.
## - A save that fails to load is never overwritten: it is copied aside
##   (save_1.broken-<unix time>.json) and the `.bak` is loaded instead when it is readable.
## - A save from a newer build (its "version" > SAVE_VERSION, P8-02, doc 14 §5.1) is neither
##   loaded nor overwritten: its slot says so, and freeing the slot moves it aside.
## - Up to 0.7.0-beta there was one save, user://save.json: `move_legacy()` moves it (with its
##   `.bak`) to the first free slot at start, whatever is inside it (doc 13 §2).
## - Two keys belong to this service, not to GameState: "saved_at" (unix time) and "opened" (a
##   counter that goes up each time a slot is opened, so "Continuar" finds the last one played
##   even when the computer's clock is wrong).

const SafeFile := preload("res://scripts/data/safe_file.gd")
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const StoryScript := preload("res://scripts/domain/story.gd")
const ClausesScript := preload("res://scripts/domain/clauses.gd")

const SLOT_COUNT := 3
const SLOT_FILE := "save_%d.json"
## The only save of the builds before P9-80.
const LEGACY_FILE := "save.json"

## Where the saves live. Tests point it at a scratch folder.
var base_dir: String = "user://"
## False while a `-s` script runs: nothing is read or written.
var enabled: bool = true
## The slot GameState's campaign belongs to (0 = none: a fresh campaign nobody has started).
var active_slot: int = 0
## True once there is a campaign in memory worth continuing: a slot was opened or started, or
## the player has entered the town this session. A first run starts false.
var campaign_started: bool = false
## True when the old user://save.json is still waiting because the three slots are taken.
var legacy_waiting: bool = false

## The slot that plays from user://save.json this session because the file could not be moved
## (locked by another program); the next start tries again. 0 = none.
var _in_place: int = 0
## The "opened" counter written with this session's saves.
var _opened: int = 0


func _ready() -> void:
	enabled = not is_script_run()
	if not enabled:
		seed_from_args()
		# Scripts start from a fresh catalog party, not the owner's campaign.
		GameState.reset_party_from_catalog()
		return
	start()


## At start: the old save moves to its slot, and the last campaign played is loaded (the title
## screen's "Continuar"). Nothing is written until a slot is opened. Without any campaign, a new
## one waits in memory: random 2 warriors + 2 supports.
func start() -> void:
	active_slot = 0
	campaign_started = false
	move_legacy()
	var n: int = last_slot()
	if n > 0 and open_slot(n):
		return
	GameState.clear_campaign()
	GameState.reset_party_from_catalog(true)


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


# --- Slots --------------------------------------------------------------------------------

func slot_path(slot: int) -> String:
	return legacy_path() if slot == _in_place and slot > 0 else base_dir.path_join(SLOT_FILE % slot)


func legacy_path() -> String:
	return base_dir.path_join(LEGACY_FILE)


## What is in a slot, for its card on the title screen (only reads):
## {slot, state, version, from_backup, saved_at, opened, week, colones, regions_cleared,
##  regions_total, final_arc, won, expedition, fighting}. `state`: "empty", "ok", "newer" (from a newer build) or
## "broken" (neither the save nor its `.bak` can be read).
func slot_info(slot: int) -> Dictionary:
	var out: Dictionary = {"slot": slot, "state": "empty"}
	if not enabled:
		# A `-s` run has no files: the campaign in memory stands in for slot 1.
		if slot == 1 and campaign_started:
			out.merge(summary_of(GameState.to_save_dict()), true)
			out["state"] = "ok"
		return out
	var p: Dictionary = SafeFile.pick(slot_path(slot), GameState.SAVE_VERSION)
	if not p["exists"]:
		return out
	if p["data"] == null:
		out["state"] = "broken"
		return out
	out.merge(summary_of(p["data"]), true)
	if int(out["saved_at"]) <= 0:
		out["saved_at"] = int(FileAccess.get_modified_time(p["file"]))
	out["from_backup"] = p["from"] == "bak"
	out["state"] = "newer" if int(p["newer"]) > 0 else "ok"
	return out


func slots() -> Array:
	return range(1, SLOT_COUNT + 1).map(slot_info)


## The numbers a slot card shows, from a parsed save of any version.
static func summary_of(data: Dictionary) -> Dictionary:
	var regular: Array = RegionProgressScript.entries().filter(func(e): return not bool(e.get("final", false)) and not bool(e.get("wip", false)))
	var cleared: Dictionary = data["regions_cleared"] if data.get("regions_cleared", null) is Dictionary else {}
	var run: Dictionary = data["run"] if data.get("run", null) is Dictionary else {}
	var flags: Dictionary = data["story_flags"] if data.get("story_flags", null) is Dictionary else {}
	return {
		"version": int(data.get("version", 0)),
		"from_backup": false,
		"saved_at": int(data.get("saved_at", 0)),
		"opened": int(data.get("opened", 0)),
		"week": int(data.get("week", 1)),
		"colones": int(data.get("colones", 0)),
		"regions_cleared": regular.filter(func(e): return RegionProgressScript.is_cleared(cleared, str(e.get("id", "")))).size(),
		"regions_total": regular.size(),
		"final_arc": bool(flags.get("final_arc_open", false)),
		# P9-12a: the clauses of an Otra vuelta.
		"clauses": ClausesScript.clean(data.get("clauses", [])),
		"won": bool(flags.get(StoryScript.CAMPAIGN_WON_FLAG, false)),
		# P9-13: the region of the expedition in progress ("" = in the hacienda) and whether it is in a fight.
		"expedition": str(run.get("region", "")),
		"mission": str(run.get("mission", "")),
		"fighting": str(run.get("at", "")) == "fight",
	}


## The slot played last among `infos` (default: the files), or 0. Only campaigns this build can
## open count, unless `any_state`: then also newer ones.
func last_slot(infos: Array = [], any_state: bool = false) -> int:
	var best: Dictionary = {}
	for info in (infos if not infos.is_empty() else slots()):
		if info["state"] != "ok" and not (any_state and info["state"] == "newer"):
			continue
		if best.is_empty() or int(info["opened"]) > int(best["opened"]) \
				or (int(info["opened"]) == int(best["opened"]) and int(info["saved_at"]) > int(best["saved_at"])):
			best = info
	return int(best.get("slot", 0))


## The first empty slot, or 0 when the three are taken.
func free_slot() -> int:
	for info in slots():
		if info["state"] == "empty":
			return int(info["slot"])
	return 0


## P9-12a: Otra vuelta is open once any campaign was won: in the records, or in a slot (a save won
## before the records existed; it is noted, so deleting that slot doesn't close it).
func another_round_open(infos: Array = []) -> bool:
	if bool(Records.get_record("round_open", false)) or not (Records.get_record("wins", []) as Array).is_empty():
		return true
	if not (infos if not infos.is_empty() else slots()).any(func(i): return bool(i.get("won", false))):
		return false
	if enabled:
		Records.set_record("round_open", true)
	return true


## Loads the campaign of `slot` into GameState. False (and nothing changes) when there is none
## this build can read.
func open_slot(slot: int) -> bool:
	if not enabled:
		return true
	var data: Variant = _load_checked(slot_path(slot))
	if data == null:
		return false
	# A clean GameState first: what an older save doesn't list must not stay from another slot.
	GameState.clear_campaign()
	GameState.apply_save_data(data)
	_enter_slot(slot)
	return true


## Starts a new campaign in an empty `slot` and saves it. False (and nothing changes) when there
## is anything in it: a campaign is only ever removed by `delete_slot`.
func start_slot(slot: int) -> bool:
	if enabled and slot_info(slot)["state"] != "empty":
		push_warning("SaveService: slot %d is taken; no new campaign there" % slot)
		return false
	_enter_slot(slot)
	GameState.dev_reset_campaign()
	save_game()
	return true


## Empties a slot (the title screen asks first). A save from a newer build or an unreadable one
## is copied aside before (save_<n>.newer-v<N>.json, save_<n>.broken-<time>.json).
func delete_slot(slot: int) -> bool:
	if enabled:
		var path: String = slot_path(slot)
		var state: String = str(slot_info(slot)["state"])
		if state == "newer":
			if set_aside_newer(path) == "":
				return false
		elif state == "broken":
			for p in [path, SafeFile.backup_path(path)]:
				if FileAccess.file_exists(p) and SafeFile.keep_broken(p) == "":
					return false
		if not SafeFile.remove_set(path):
			return false
		if slot == _in_place:
			_in_place = 0
	if slot == active_slot or not enabled:
		active_slot = 0
		campaign_started = false
		GameState.clear_campaign()
		GameState.reset_party_from_catalog(true)
	return true


## The hub's DEV reset: the campaign being played starts over in its own slot.
func new_campaign() -> void:
	var slot: int = active_slot if active_slot > 0 else free_slot()
	if slot == 0:
		GameState.dev_reset_campaign()
		return
	delete_slot(slot)
	start_slot(slot)


func _enter_slot(slot: int) -> void:
	_opened = 0
	if enabled:
		for info in slots():
			_opened = maxi(_opened, int(info.get("opened", 0)))
	_opened += 1
	active_slot = slot
	campaign_started = true


# --- Saving and loading --------------------------------------------------------------------

## Nothing is written during a fight: what is on disk is its start, and it starts over from there (P9-13).
func save_game() -> void:
	if not enabled or active_slot == 0 or GameState.saves_held:
		return
	var data: Dictionary = GameState.to_save_dict()
	data["saved_at"] = int(Time.get_unix_time_from_system())
	data["opened"] = _opened
	save_to(slot_path(active_slot), data)


## Writes `data` to `path` safely; never over a save from a newer build. False on failure.
func save_to(path: String, data: Dictionary) -> bool:
	return SafeFile.write(path, data, GameState.SAVE_VERSION)


## Loads `path` into GameState. An unreadable save is copied aside and the `.bak` is tried.
func load_from(path: String) -> bool:
	var data: Variant = _load_checked(path)
	if data == null:
		return false
	GameState.apply_save_data(data)
	return true


## The save at `path` when this build can load it, else null.
func _load_checked(path: String) -> Variant:
	var p: Dictionary = SafeFile.load_file(path, GameState.SAVE_VERSION)
	if int(p["newer"]) > 0:
		push_warning("SaveService: %s is save version %d (this build: %d); left alone" % [path, p["newer"], GameState.SAVE_VERSION])
		return null
	return p["data"]


static func backup_path(path: String) -> String:
	return SafeFile.backup_path(path)


## P8-02: the save version of parsed save `data` when it is newer than `current`, else 0.
static func newer_version_of(data: Variant, current: int = -1) -> int:
	return SafeFile.newer_version(data, current if current >= 0 else int(GameState.SAVE_VERSION))


## P8-02: moves the newer save at `path` (and its `.bak`) aside as <name>.newer-v<N>.json, so its
## slot is free. Returns the copy, or "" when it could not be copied (then nothing is removed).
func set_aside_newer(path: String) -> String:
	var p: Dictionary = SafeFile.pick(path, GameState.SAVE_VERSION)
	var tag: String = "newer-v%d" % int(p["newer"])
	var kept: String = ""
	for f in [path, SafeFile.backup_path(path)]:
		if FileAccess.file_exists(f):
			var dest: String = SafeFile.keep_aside(f, tag)
			if dest == "":
				return ""
			if kept == "":
				kept = dest
	return kept if SafeFile.remove_set(path) else ""


# --- The old single save -------------------------------------------------------------------

## Moves user://save.json to the first free slot (slot 1 for everyone coming from an older
## build), with its `.bak`. It never opens or changes what is inside, so a save from a newer
## build or an unreadable one arrives as it was. Returns the slot, or 0 when there was nothing
## to move or no room (`legacy_waiting`: the file stays where it is).
func move_legacy() -> int:
	_in_place = 0
	legacy_waiting = false
	var old: String = legacy_path()
	var old_bak: String = SafeFile.backup_path(old)
	if not SafeFile.pick(old, GameState.SAVE_VERSION)["exists"]:
		return 0
	if not FileAccess.file_exists(old) and SafeFile.read(SafeFile.temp_path(old)) == null:
		# Only the .bak is left: the last step of a move that was cut off, if a slot has it already.
		for n in range(1, SLOT_COUNT + 1):
			if SafeFile.same_bytes(old_bak, SafeFile.backup_path(slot_path(n))):
				SafeFile.remove_set(old)
				return 0
	for n in range(1, SLOT_COUNT + 1):
		if SafeFile.can_take(old, slot_path(n)):
			if SafeFile.move_set(old, slot_path(n)):
				return n
			# Still whole at its old place: play from there and try again at the next start.
			push_warning("SaveService: %s could not be moved to slot %d; it is used where it is" % [old, n])
			_in_place = n
			return n
	legacy_waiting = true
	return 0
