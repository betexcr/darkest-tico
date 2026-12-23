extends Node

## Crash and bug reports (P8-02). Nothing is ever sent anywhere: the player saves a zip and
## attaches it to an issue (doc 15 §0).
## - Unclean exits: at start a `user://session.lock` (version, start time, process id) is
##   written; a clean quit (window close, get_tree().quit()) removes it. If it is still there at
##   the next start, the last session crashed: `crash_detected` turns true, a `crash_detected`
##   telemetry event is logged and the title screen offers to save a report.
## - Report zip (`make_report`): every save slot with its backups (P9-80), the records, the telemetry, the newest Godot logs
##   (`user://logs/`, project.godot `debug/file_logging/*`), settings.cfg and an info.txt, in
##   `user://reports/reporte-<date>.zip`, plus a copy on the desktop when there is one.
## Off in `-s` runs and `--smoke` (like SaveService); tests call the helpers with their own
## folders. Editor runs skip the crash check (the editor's Stop button kills the game), unless
## the game is started with `-- --crash-card`.

const LOCK_PATH := "user://session.lock"
const REPORTS_DIR := "user://reports"
const LOGS_DIR := "user://logs"
## The new-issue page "Reportar problema" opens (doc 15 §0; the owner confirms it before launch).
const ISSUES_URL := "https://github.com/betexcr/darkest-tico/issues/new/choose"
## How many Godot logs go in a report (the current one and the one before: the crashed session).
const LOG_COUNT := 2
## SaveService.slot_info's states, as info.txt says them.
const SLOT_STATES := {"ok": "bien", "empty": "vacía", "newer": "de una versión más nueva", "broken": "dañada"}  # i18n

var enabled: bool = true
var lock_path: String = LOCK_PATH
## True after a start that found the last session's lock (until the title screen asks once).
var crash_detected: bool = false
## What the stale lock said ({version, started, pid}); empty when there was none.
var last_session: Dictionary = {}


func _ready() -> void:
	enabled = not SaveService.is_script_run()
	if not enabled:
		return
	var forced: bool = OS.get_cmdline_user_args().has("--crash-card")
	if forced or not OS.has_feature("editor"):
		check_lock()
		if forced:
			crash_detected = true
	write_lock()


func _notification(what: int) -> void:
	if enabled and (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE):
		clear_lock()


func _exit_tree() -> void:
	if enabled:
		clear_lock()


# --- Session lock -------------------------------------------------------------------------

## The lock's contents for this session.
static func lock_data() -> Dictionary:
	return {
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
		"started": Time.get_datetime_string_from_system(false, true),
		"t": int(Time.get_unix_time_from_system()),
		"pid": OS.get_process_id(),
	}


## True when a lock left behind means a crash. On Linux a lock whose process is still alive
## (/proc/<pid>) is a second copy of the game running, not a crash; elsewhere Godot can only
## see its own child processes, so any lock left behind counts.
static func is_stale_lock(data: Variant) -> bool:
	if not data is Dictionary:
		return data != null
	var pid: int = int(data.get("pid", 0))
	if pid > 0 and pid != OS.get_process_id() and OS.get_name() == "Linux":
		return not DirAccess.dir_exists_absolute("/proc/%d" % pid)
	return true


## Reads the lock at `lock_path`: when it is stale, sets `crash_detected`, keeps what it said in
## `last_session` and logs `crash_detected`. Returns crash_detected.
func check_lock() -> bool:
	if not FileAccess.file_exists(lock_path):
		return false
	var text: String = FileAccess.get_file_as_string(lock_path)
	var data: Variant = JSON.parse_string(text) if text != "" else {}
	if not is_stale_lock(data):
		return false
	crash_detected = true
	last_session = data if data is Dictionary else {}
	Telemetry.log_event("crash_detected", {"last_version": str(last_session.get("version", "?")),
		"last_started": str(last_session.get("started", "?"))})
	return true


func write_lock() -> void:
	var f := FileAccess.open(lock_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(lock_data()))
	f.close()


func clear_lock() -> void:
	if FileAccess.file_exists(lock_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(lock_path))


# --- Report zip ---------------------------------------------------------------------------

## A save slot (save_1.json…), the single save of older builds (save.json) or the records, with
## their .bak, a .tmp left by a crash and the copies set aside (.broken-…, .newer-v…).
static func is_save_file(file_name: String) -> bool:
	var stem: String = file_name.get_slice(".", 0)
	if stem != "save" and stem != "records" and not (stem.begins_with("save_") and stem.trim_prefix("save_").is_valid_int()):
		return false
	var rest: String = file_name.trim_prefix(stem)
	return rest in [".json", ".json.bak", ".json.tmp"] or rest.begins_with(".broken-") or rest.begins_with(".newer-")


## The files a report holds, as [name in the zip, source path]: every file in `user_dir` whose
## name is a save slot, the records file, a backup or a copy of either (`is_save_file`), the
## telemetry or settings.cfg, plus the newest
## LOG_COUNT logs in `user_dir`/logs.
static func report_sources(user_dir: String = "user://") -> Array:
	var out: Array = []
	var names: Array = Array(DirAccess.get_files_at(user_dir))
	names.sort()
	for n in names:
		if is_save_file(n) or n.begins_with("telemetry.jsonl") or n == "settings.cfg":
			out.append([n, user_dir.path_join(n)])
	var logs_dir: String = user_dir.path_join("logs")
	var logs: Array = []
	if DirAccess.dir_exists_absolute(logs_dir):
		for n in DirAccess.get_files_at(logs_dir):
			if n.ends_with(".log"):
				var p: String = logs_dir.path_join(n)
				# The running session's godot.log first when the times tie (they are in seconds).
				logs.append([FileAccess.get_modified_time(p) + (1 if n == "godot.log" else 0), n, p])
	logs.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	for i in mini(LOG_COUNT, logs.size()):
		out.append(["logs/" + str(logs[i][1]), logs[i][2]])
	return out


## info.txt: what the person reading the report needs before opening the save.
func info_text() -> String:
	var lines: PackedStringArray = []
	lines.append(tr("Darkest Tico — reporte de problema"))
	lines.append(tr("Fecha: %s") % Time.get_datetime_string_from_system(false, true))
	lines.append(tr("Versión del juego: %s") % ProjectSettings.get_setting("application/config/version", "?"))
	lines.append(tr("Versión de la partida (SAVE_VERSION): %d") % GameState.SAVE_VERSION)
	lines.append(tr("Sistema: %s %s") % [OS.get_name(), OS.get_version()])
	lines.append(tr("Idioma: %s") % OS.get_locale())
	lines.append(tr("Pantalla: %s") % str(DisplayServer.screen_get_size()))
	lines.append(tr("Ventana: %s") % str(DisplayServer.window_get_size()))
	lines.append(tr("Video: %s") % RenderingServer.get_video_adapter_name())
	lines.append(tr("Semana de la campaña: %d") % GameState.week)
	lines.append(tr("Partida abierta: %d") % SaveService.active_slot)
	for info in SaveService.slots():
		lines.append(slot_line(info))
	if crash_detected or not last_session.is_empty():
		lines.append(tr("La sesión anterior se cerró de golpe: versión %s, empezó %s") % [
			last_session.get("version", "?"), last_session.get("started", "?")])
	return "\n".join(lines) + "\n"


## One slot in info.txt: "Partida 2: bien, semana 6, 4200 colones, versión 24".
static func slot_line(info: Dictionary) -> String:
	var state: String = I18n.t(str(SLOT_STATES.get(info["state"], "")))
	if not info.has("week"):
		return I18n.t("Partida %d: %s") % [info["slot"], state]
	return I18n.t("Partida %d: %s, semana %d, %d colones, versión %d") % [info["slot"], state, info["week"], info["colones"], info["version"]]


## The zip's file name for now: reporte-2026-12-19_21-05-33.zip.
static func report_name() -> String:
	return "reporte-%s.zip" % Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")


## Writes a report zip of `user_dir` into `out_dir` (made if missing) and, when `desktop` is not
## empty, copies it there too. Returns {path, desktop (the copy's path or ""), files (names in
## the zip)}, or {} when the zip could not be written.
func make_report(user_dir: String = "user://", out_dir: String = REPORTS_DIR, desktop: String = "<system>") -> Dictionary:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var path: String = out_dir.path_join(report_name())
	var zp := ZIPPacker.new()
	if zp.open(path) != OK:
		push_warning("BugReport: cannot write %s" % path)
		return {}
	var files: Array = []
	for src in report_sources(user_dir):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(str(src[1]))
		if bytes.is_empty() and FileAccess.get_open_error() != OK:
			continue
		zp.start_file(str(src[0]))
		zp.write_file(bytes)
		zp.close_file()
		files.append(str(src[0]))
	zp.start_file("info.txt")
	zp.write_file(info_text().to_utf8_buffer())
	zp.close_file()
	files.append("info.txt")
	zp.close()
	var copy: String = ""
	var desk: String = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP) if desktop == "<system>" else desktop
	if desk != "" and DirAccess.dir_exists_absolute(desk):
		var dest: String = desk.path_join(path.get_file())
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(path), dest) == OK:
			copy = dest
	return {"path": path, "desktop": copy, "files": files}
