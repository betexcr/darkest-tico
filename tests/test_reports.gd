extends SceneTree

## Crash and bug reports (P8-02): the session lock (unclean-exit detection), the report zip's
## contents, the newer-save guard (doc 14 §5.1) and the cards on the title screen and in Ajustes.
## Everything runs in a scratch folder under user://; the real save, lock and reports are
## never touched (BugReport and SaveService are off in `-s` runs).
##   godot --headless --path . -s tests/test_reports.gd

# Loaded in _run: these scripts name autoloads, which a -s script can't see at compile time.
var ReportCardScript: GDScript

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in n:
		await process_frame


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _clean(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d in DirAccess.get_directories_at(dir):
		_clean(dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


func _version_in(path: String) -> int:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return int(d.get("version", -1)) if d is Dictionary else -1


func _run() -> void:
	await process_frame
	ReportCardScript = load("res://scripts/ui/report_card.gd")
	var br = root.get_node("BugReport")
	var svc = root.get_node("SaveService")
	var gs = root.get_node("GameState")
	var dir: String = "user://test_reports_%d" % OS.get_process_id()
	_clean(dir)
	DirAccess.make_dir_recursive_absolute(dir)

	print("Session lock")
	_check(not br.enabled and not br.crash_detected, "a -s run has no lock and no crash card")
	br.lock_path = dir.path_join("session.lock")
	_check(not br.check_lock() and not br.crash_detected, "no lock: the last session quit cleanly")
	br.write_lock()
	var lock: Variant = JSON.parse_string(FileAccess.get_file_as_string(br.lock_path))
	_check(lock is Dictionary and str(lock.get("version", "")) == str(ProjectSettings.get_setting("application/config/version"))
		and int(lock.get("t", 0)) > 0 and str(lock.get("started", "")) != "", "the lock holds the version and the start time")
	br.clear_lock()
	_check(not FileAccess.file_exists(br.lock_path), "a clean quit removes the lock")
	_check(not br.check_lock(), "…so the next start finds nothing")
	# A crash: the lock of a process that is gone stays behind.
	_write(br.lock_path, JSON.stringify({"version": "0.6.9-beta", "started": "2026-12-18 22:10:00", "t": 1, "pid": 999999999}))
	_check(br.check_lock() and br.crash_detected, "a lock left by a dead process means the last session crashed")
	_check(str(br.last_session.get("version", "")) == "0.6.9-beta", "…and what it said is kept for the report")
	_check(br.is_stale_lock("not json") and br.is_stale_lock({}), "an unreadable or empty lock also counts as a crash")
	_check(br.is_stale_lock({"pid": OS.get_process_id()}), "a lock with this very process id is stale (left by an earlier run)")
	if OS.get_name() == "Linux":
		_check(not br.is_stale_lock({"pid": 1}), "Linux: a lock whose process still runs is another copy of the game, not a crash")
	br.clear_lock()
	br.crash_detected = false

	print("Report zip")
	var udir: String = dir.path_join("user")
	DirAccess.make_dir_recursive_absolute(udir.path_join("logs"))
	_write(udir.path_join("save.json"), "{\"version\": 23}")
	_write(udir.path_join("save.json.bak"), "{\"version\": 22}")
	_write(udir.path_join("save.broken-123.json"), "{\"colo")
	_write(udir.path_join("save.newer-v24.json"), "{\"version\": 24}")
	_write(udir.path_join("telemetry.jsonl"), "{\"kind\":\"session\"}\n")
	_write(udir.path_join("settings.cfg"), "[settings]\n")
	_write(udir.path_join("not_in_report.txt"), "x")
	for n in ["godot2026-12-17.log", "godot2026-12-18.log", "godot.log"]:
		_write(udir.path_join("logs").path_join(n), "log " + n)
	var srcs: Array = br.report_sources(udir).map(func(s): return str(s[0]))
	_check(srcs.size() == 8, "8 files picked (%s)" % ", ".join(srcs))
	var desk: String = dir.path_join("Desktop")
	DirAccess.make_dir_recursive_absolute(desk)
	var out: Dictionary = br.make_report(udir, dir.path_join("reports"), desk)
	_check(not out.is_empty() and FileAccess.file_exists(str(out.get("path", ""))), "the zip is written to the reports folder")
	_check(str(out.get("path", "")).get_file().begins_with("reporte-") and str(out["path"]).ends_with(".zip"), "named reporte-<date>.zip")
	_check(str(out.get("desktop", "")) != "" and FileAccess.file_exists(str(out.get("desktop", ""))), "…and copied to the desktop")
	var zr := ZIPReader.new()
	_check(zr.open(str(out.get("path", ""))) == OK, "the zip opens")
	var names: Array = Array(zr.get_files())
	for want in ["save.json", "save.json.bak", "save.broken-123.json", "save.newer-v24.json", "telemetry.jsonl", "settings.cfg", "info.txt"]:
		_check(names.has(want), "the zip holds %s" % want)
	var logs: Array = names.filter(func(n): return str(n).begins_with("logs/") and not str(n).ends_with("/"))
	_check(logs.size() == 2 and logs.has("logs/godot.log"), "…and the newest 2 logs, the current one first (%s)" % ", ".join(logs))
	_check(not names.has("not_in_report.txt"), "other files stay out")
	_check(zr.read_file("save.json").get_string_from_utf8() == "{\"version\": 23}", "the save inside is byte for byte")
	var info: String = zr.read_file("info.txt").get_string_from_utf8()
	_check(info.contains(str(ProjectSettings.get_setting("application/config/version"))) and info.contains("SAVE_VERSION): %d" % gs.SAVE_VERSION)
		and info.contains(OS.get_name()) and info.contains("Idioma:") and info.contains("Pantalla:") and info.contains("Fecha:"),
		"info.txt: version, save version, OS, locale, screen, date")
	_check(info.contains("0.6.9-beta"), "info.txt names the crashed session")
	zr.close()
	var no_desk: Dictionary = br.make_report(udir, dir.path_join("reports"), dir.path_join("no_such_desktop"))
	_check(not no_desk.is_empty() and str(no_desk["desktop"]) == "", "no desktop folder: the zip stays in reports, silently")

	print("Newer-save guard")
	_check(svc.newer_version_of({"version": 999}) == 999, "a v999 save is newer")
	_check(svc.newer_version_of(gs.to_save_dict()) == 0 and svc.newer_version_of(null) == 0 and svc.newer_version_of({}) == 0,
		"today's save, an unreadable one and an old one are not")
	var path: String = dir.path_join("save.json")
	var fake: Dictionary = gs.to_save_dict()
	fake["version"] = 999
	fake["colones"] = 424242
	_write(path, JSON.stringify(fake))
	gs.colones = 77
	_check(not svc.load_from(path) and svc.newer_save_version == 999, "load_from refuses it and says which version it is")
	_check(gs.colones == 77, "…and nothing of it reaches GameState")
	_check(not svc.save_to(path, gs.to_save_dict()), "save_to never writes over it")
	_check(_version_in(path) == 999 and not FileAccess.file_exists(svc.backup_path(path)), "…the newer save is untouched and not rotated to .bak")
	_write(svc.backup_path(path), "{\"version\": 999}")
	var aside: String = svc.set_aside_newer(path)
	_check(aside.get_file() == "save.newer-v999.json" and _version_in(aside) == 999, "set aside as save.newer-v999.json")
	_check(FileAccess.file_exists(aside + ".bak"), "…with its .bak")
	_check(not FileAccess.file_exists(path) and svc.newer_save_version == 0, "the slot is free and the guard is off")
	_check(svc.save_to(path, gs.to_save_dict()) and _version_in(path) == gs.SAVE_VERSION, "a new campaign saves normally")

	print("Cards")
	var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	title.save_override = false
	root.add_child(title)
	await _frames()
	_check(title.get_node_or_null("CrashCard") == null and title.get_node_or_null("NewerSaveCard") == null, "a clean start shows no card")
	br.crash_detected = true
	var card: Window = title.show_start_card()
	await _frames()
	_check(card != null and card.name == "CrashCard" and card.visible, "after a crash the title screen asks about a report")
	_check(card is ConfirmationDialog and (card as ConfirmationDialog).ok_button_text == "Guardar reporte"
		and (card as ConfirmationDialog).cancel_button_text == "Ahora no", "…Guardar reporte / Ahora no")
	_check(not br.crash_detected and title.show_start_card() == null, "it asks once per session")
	card.hide()
	await _frames()

	svc.save_path = path
	_write(path, JSON.stringify(fake))
	svc.newer_save_version = 999
	var got: Array = []
	title.new_campaign_requested.connect(func(w): got.append(w))
	title.button("new").pressed.emit()
	await _frames()
	card = title.get_node_or_null("NewerSaveCard")
	_check(got.is_empty() and card != null and card.visible, "Nueva campaña from the menu shows the newer-save card, not a new campaign")
	if card != null:
		card.hide()
	await _frames()
	card = title.show_start_card()
	await _frames()
	_check(card != null and card.name == "NewerSaveCard" and card.visible, "a newer save shows its card first")
	_check((card as ConfirmationDialog).ok_button_text == "Empezar otra campaña" and (card as ConfirmationDialog).cancel_button_text == "Salir",
		"…Salir / Empezar otra campaña")
	(card as ConfirmationDialog).confirmed.emit()
	card.hide()
	await _frames()
	_check(got == [true] and FileAccess.file_exists(dir.path_join("save.newer-v999.json")) and not FileAccess.file_exists(path),
		"Empezar otra campaña sets the save aside, then asks for a fresh campaign")
	svc.save_path = svc.SAVE_PATH

	var saved: AcceptDialog = ReportCardScript.saved_card(title, out)
	await _frames()
	_check(saved.visible and saved.find_child("OpenFolder", true, false) is Button and saved.find_child("OpenIssues", true, false) is Button,
		"the saved card offers Abrir carpeta and Abrir página de reportes")
	var where: Label = saved.find_child("ReportPath", true, false)
	_check(where != null and where.text == str(out["desktop"]), "…and shows where the zip went (the desktop copy)")
	_check(str(br.ISSUES_URL).begins_with("https://") and str(br.ISSUES_URL).ends_with("/issues/new/choose"), "the issues page is doc 15's URL")
	saved.hide()
	var failed: AcceptDialog = ReportCardScript.saved_card(title, {})
	await _frames()
	_check(failed.visible and failed.find_child("OpenFolder", true, false) == null, "a failed zip says so, without the buttons")
	failed.hide()
	var sdlg: AcceptDialog = title.show_settings()
	await _frames()
	var rp: Button = sdlg.find_child("ReportProblem", true, false)
	_check(rp != null and rp.text == "Reportar problema", "Ajustes has Reportar problema")
	sdlg.hide()
	title.queue_free()
	await _frames()

	_clean(dir)
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
