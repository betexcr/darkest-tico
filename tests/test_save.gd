extends SceneTree

## Save safety (P1-19): scripts never touch the real save; writes go through a temp file and
## keep a .bak; an unreadable save is copied aside and the .bak is loaded instead.
##   godot --headless --path . -s tests/test_save.gd

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _colones_in(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -1
	var d: Variant = JSON.parse_string(f.get_as_text())
	return int(d["colones"]) if d is Dictionary else -1


func _broken_copies(dir: String) -> int:
	var n: int = 0
	for f in DirAccess.get_files_at(dir):
		if f.contains(".broken-"):
			n += 1
	return n


func _clean(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	var svc = root.get_node("SaveService")

	# 1) A -s script never uses the real save.
	_check(svc.is_script_run(), "a -s run is detected")
	_check(not svc.enabled, "saving is off while a script runs")
	var dir: String = "user://test_save_%d" % OS.get_process_id()
	_clean(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join("save.json")
	var bak: String = svc.backup_path(path)
	svc.base_dir = dir
	svc.active_slot = 1
	svc.save_game()
	_check(DirAccess.get_files_at(dir).is_empty(), "save_game() writes nothing while disabled")
	svc.active_slot = 0

	# 2) Writes: temp file, then rename; the previous good save becomes .bak.
	gs.reset_party_from_catalog()
	gs.colones = 1111
	_check(svc.save_to(path, gs.to_save_dict()), "first save written")
	_check(_colones_in(path) == 1111 and not FileAccess.file_exists(bak), "first save: no .bak yet")
	_check(not FileAccess.file_exists(path + ".tmp"), "no temp file left behind")
	gs.colones = 2222
	svc.save_to(path, gs.to_save_dict())
	_check(_colones_in(path) == 2222 and _colones_in(bak) == 1111, "second save: the old one is the .bak")

	# 3) An unreadable save (half-written) is copied aside and the .bak loads.
	_write(path, "{\"colones\": 22")
	gs.colones = 0
	_check(svc.load_from(path), "a broken save falls back to the .bak")
	_check(gs.colones == 1111, "the .bak's campaign is loaded (colones %d)" % gs.colones)
	_check(_broken_copies(dir) == 1, "the broken file is copied aside")
	# Saving now must not turn the broken file into the backup.
	gs.colones = 3333
	svc.save_to(path, gs.to_save_dict())
	_check(_colones_in(path) == 3333 and _colones_in(bak) == 1111, "saving after a broken load keeps the good .bak")

	# 4) Both unreadable: load fails, nothing is lost.
	_write(path, "")
	_write(bak, "not json")
	_check(not svc.load_from(path), "load fails when save and .bak are both unreadable")
	_check(_broken_copies(dir) >= 1 and FileAccess.file_exists(bak), "both files are still on disk")

	# 4b) A crash inside save_to, between moving the old save to .bak and the new one into place:
	# the complete .tmp is the newest state, and it is what loads.
	_write(path + ".tmp", JSON.stringify({"version": gs.SAVE_VERSION, "colones": 5555, "week": 9}))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_write(bak, JSON.stringify({"version": gs.SAVE_VERSION, "colones": 4444, "week": 8}))
	_check(svc.load_from(path) and gs.colones == 5555, "a complete .tmp with no save beside it is the save (colones %d)" % gs.colones)
	_check(_colones_in(path) == 5555 and _colones_in(bak) == 4444, "…and it is put in place, with the .bak untouched")
	_write(path + ".tmp", "{\"colones\": 99")
	_check(svc.load_from(path) and gs.colones == 5555, "half a .tmp is ignored")

	# 5) A missing save is just a new game.
	_clean(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_check(not svc.load_from(path), "no save file: new game")

	_clean(dir)
	svc.base_dir = "user://"
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
