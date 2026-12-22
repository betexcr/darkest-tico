extends SceneTree

## The three save slots (P9-80): the old user://save.json moves to slot 1 and is never lost,
## cut off after any step (and cut off again on the next start), for a healthy save, one from a
## newer build, an unreadable one, one with only its .bak and one caught mid-write; saving and
## deleting cut off after any step; create, open and delete through SaveService and through
## main.gd's title screen, by keyboard; nothing leaks from one campaign to the next; and the
## records file shared by every slot (scripts/autoload/records.gd).
## Everything runs in a scratch folder; the real saves are never touched.
##   godot --headless --path . -s tests/test_save_slots.gd

const FIXTURE := "res://tests/fixtures/save_v23.json"

var SafeFile: GDScript
var svc: Node
var gs: Node
var dir: String = ""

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


func _write(file: String, text: String) -> void:
	var f := FileAccess.open(dir.path_join(file), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _text(file: String) -> String:
	return FileAccess.get_file_as_string(dir.path_join(file)) if _has(file) else ""


func _has(file: String) -> bool:
	return FileAccess.file_exists(dir.path_join(file))


func _files() -> Array:
	var out: Array = Array(DirAccess.get_files_at(dir))
	out.sort()
	return out


func _wipe() -> void:
	for f in _files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))


## A small valid save (the migrations fill in the rest).
func _save_text(colones: int, week: int = 3, more: Dictionary = {}) -> String:
	var d: Dictionary = {"version": gs.SAVE_VERSION, "colones": colones, "week": week}
	d.merge(more, true)
	return JSON.stringify(d, "\t")


## Runs `work` with the disk cut off at change `step`. False when the work finished before it.
func _crash_at(step: int, work: Callable) -> bool:
	SafeFile.crash_after = step
	SafeFile.crashed = false
	work.call()
	var hit: bool = SafeFile.crashed
	SafeFile.crash_after = -1
	SafeFile.crashed = false
	return hit


func _run() -> void:
	await process_frame
	SafeFile = load("res://scripts/data/safe_file.gd")
	svc = root.get_node("SaveService")
	gs = root.get_node("GameState")
	dir = "user://test_save_slots_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(dir)
	_wipe()
	svc.base_dir = dir
	svc.enabled = true

	_move_old_save()
	_move_edge_cases()
	_cut_off_saving()
	_cut_off_deleting()
	_slots()
	await _title_flow()
	_records()

	svc.enabled = false
	svc.base_dir = "user://"
	_wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


# --- The old single save ---------------------------------------------------------------------

func _move_old_save() -> void:
	print("The old save.json moves to slot 1, cut off after any step")
	var real: String = FileAccess.get_file_as_string(FIXTURE)
	var older: String = _save_text(1111, 2)
	# name -> [files before, slot 1's files after, colones once opened (-1: can't open)]
	var cases: Dictionary = {
		"a real v23 save with its .bak": [{"save.json": real, "save.json.bak": older}, {"save_1.json": real, "save_1.json.bak": older}, int(JSON.parse_string(real)["colones"])],
		"a save without .bak": [{"save.json": real}, {"save_1.json": real}, int(JSON.parse_string(real)["colones"])],
		"a save from a newer build": [{"save.json": _save_text(7, 9, {"version": 999}), "save.json.bak": _save_text(6, 9, {"version": 999})},
			{"save_1.json": _save_text(7, 9, {"version": 999}), "save_1.json.bak": _save_text(6, 9, {"version": 999})}, -1],
		"an unreadable save with a good .bak": [{"save.json": "{\"colones\": 22", "save.json.bak": older}, {"save_1.json": "{\"colones\": 22", "save_1.json.bak": older}, 1111],
		"both unreadable": [{"save.json": "", "save.json.bak": "nope"}, {"save_1.json": "", "save_1.json.bak": "nope"}, -1],
		"only the .bak": [{"save.json.bak": older}, {"save_1.json.bak": older}, 1111],
		"caught between the two renames of a save (.tmp and .bak)": [{"save.json.tmp": real, "save.json.bak": older}, {"save_1.json": real, "save_1.json.bak": older}, int(JSON.parse_string(real)["colones"])],
		"a half-written .tmp beside a good save": [{"save.json": real, "save.json.bak": older, "save.json.tmp": real.left(500)}, {"save_1.json": real, "save_1.json.bak": older}, int(JSON.parse_string(real)["colones"])],
	}
	for what in cases:
		var before: Dictionary = cases[what][0]
		var after: Dictionary = cases[what][1]
		var steps: int = 0
		var lost: Array = []
		var wrong: Array = []
		var first: int = 0
		# Cut off at step `first`, and the next start cut off at step `second`; then a normal one.
		while true:
			var hit: bool = false
			var second: int = 0
			while true:
				_wipe()
				for f in before:
					_write(f, before[f])
				hit = _crash_at(first, svc.move_legacy)
				lost.append_array(_missing(before))
				var hit2: bool = _crash_at(second, svc.move_legacy)
				lost.append_array(_missing(before))
				svc.move_legacy()
				for f in after:
					if _text(f) != after[f] or not _has(f):
						wrong.append("%d/%d: %s" % [first, second, f])
				if _files().size() != after.size() and what != "both unreadable" and not _only_copies(after):
					wrong.append("%d/%d: %s" % [first, second, ", ".join(_files())])
				steps += 1
				second += 1
				if not hit2:
					break
			first += 1
			if not hit:
				break
		_check(lost.is_empty(), "%s: every byte is on the disk after each of %d crashes %s" % [what, steps, lost.slice(0, 3)])
		_check(wrong.is_empty(), "…and the next start has it whole in slot 1, nothing left behind %s" % [wrong.slice(0, 3)])
		svc.start()
		var colones: int = int(cases[what][2])
		if colones >= 0:
			_check(svc.active_slot == 1 and svc.campaign_started and gs.colones == colones, "…and it is the campaign Continuar opens (%d ₡)" % gs.colones)
		else:
			_check(svc.active_slot == 0 and not svc.campaign_started and gs.week == 1, "…it can't be opened, and the game starts without a campaign")
			var state: String = str(svc.slot_info(1)["state"])
			_check(state == ("newer" if what.contains("newer") else "broken"), "…slot 1 says so (%s)" % state)
			svc.save_game()
			_check(_missing(before).is_empty() and _missing(after).is_empty(), "…and saving never writes over it")


## The contents of `want` (file -> text) that no file on the disk holds, half-written ones aside
## (a .tmp that never finished is not a save).
func _missing(want: Dictionary) -> Array:
	var texts: Array = _files().map(func(f): return _text(f))
	return want.keys().filter(func(f): return not texts.has(want[f]) and not (str(f).ends_with(".tmp") and JSON.new().parse(want[f]) != OK))


## Only slot 1's files plus .part leftovers.
func _only_copies(after: Dictionary) -> bool:
	return _files().all(func(f): return after.has(f) or str(f).ends_with(".part"))


func _move_edge_cases() -> void:
	print("Moving with slots taken")
	_wipe()
	_write("save_1.json", _save_text(100, 4, {"opened": 3, "saved_at": 50}))
	_write("save_1.json.bak", _save_text(90))
	_write("save.json", _save_text(200))
	_write("save.json.bak", _save_text(190))
	svc.start()
	_check(_text("save_2.json") == _save_text(200) and _text("save_2.json.bak") == _save_text(190) and not _has("save.json"), "slot 1 is taken (an older build ran again): the save goes to slot 2")
	_check(_text("save_1.json").contains("100") and svc.active_slot == 1, "…slot 1 is untouched and is still the last one played")
	_write("save_3.json", _save_text(300))
	_write("save.json", _save_text(400))
	svc.start()
	_check(svc.legacy_waiting and _text("save.json") == _save_text(400), "three slots taken: the old save waits where it is")
	_check(svc.delete_slot(2), "one is deleted…")
	svc.start()
	_check(not svc.legacy_waiting and _text("save_2.json") == _save_text(400) and not _has("save.json"), "…and the next start moves it in")
	# A save that can't be moved (Windows: another program has it open). A folder in the way of
	# the rename does the same here.
	_wipe()
	var block: String = ProjectSettings.globalize_path(dir.path_join("save_1.json"))
	DirAccess.make_dir_absolute(block)
	_write("save.json", _save_text(600))
	_write("save.json.bak", _save_text(590))
	svc.start()
	_check(svc.active_slot == 1 and gs.colones == 600 and _files() == ["save.json", "save.json.bak"], "a locked save.json is played where it is, as slot 1")
	gs.colones = 601
	svc.save_game()
	_check(_text("save.json").contains("601") and _text("save.json.bak") == _save_text(600), "…and saved there")
	DirAccess.remove_absolute(block)
	svc.start()
	_check(gs.colones == 601 and _text("save_1.json").contains("601") and not _has("save.json"), "…until a start can move it")
	_wipe()
	svc.start()
	_check(_files().is_empty() and svc.active_slot == 0 and gs.roster.size() == 4, "a first run writes nothing and has a fresh campaign waiting")


# --- Cut-off writes and deletes ----------------------------------------------------------------

func _cut_off_saving() -> void:
	print("Saving cut off after any step")
	for broken in [false, true]:
		var got: Dictionary = {}
		var bad: Array = []
		var step: int = 0
		while true:
			_wipe()
			_write("save_1.json", _save_text(222) if not broken else "{\"col")
			_write("save_1.json.bak", _save_text(111))
			svc.start()
			gs.colones = 333
			var hit: bool = _crash_at(step, svc.save_game)
			svc.start()
			got[gs.colones] = true
			if svc.active_slot != 1 or not gs.colones in ([333, 111] if broken else [333, 222]):
				bad.append("step %d: %d ₡" % [step, gs.colones])
			if hit and _missing({"old": _save_text(111 if broken else 222)}).size() > 0 and gs.colones != 333:
				bad.append("step %d lost the old save" % step)
			gs.colones = 444
			svc.save_game()
			svc.start()
			if gs.colones != 444:
				bad.append("step %d: the save after it reads %d ₡" % [step, gs.colones])
			step += 1
			if not hit:
				break
		_check(bad.is_empty() and got.has(333) and got.size() == 2, "%s: %d crashes, each start has the new state or the one before %s" % [
			"over an unreadable save" if broken else "over a good save", step - 1, bad])


func _cut_off_deleting() -> void:
	print("Deleting cut off after any step")
	var bad: Array = []
	var step: int = 0
	while true:
		_wipe()
		_write("save_1.json", _save_text(222))
		_write("save_1.json.bak", _save_text(111))
		_write("save_2.json", _save_text(500))
		svc.start()
		var hit: bool = _crash_at(step, svc.delete_slot.bind(1))
		var info: Dictionary = svc.slot_info(1)
		if info["state"] != "empty" and int(info["colones"]) != 222:
			bad.append("step %d: an older backup came back" % step)
		svc.delete_slot(1)
		if svc.slot_info(1)["state"] != "empty" or _text("save_2.json") != _save_text(500):
			bad.append("step %d: slot 1 not empty or slot 2 changed" % step)
		step += 1
		if not hit:
			break
	_check(bad.is_empty(), "%d crashes: the campaign is whole or gone, never an older one, and slot 2 is untouched %s" % [step - 1, bad])
	bad = []
	step = 0
	var newer: Dictionary = {"save_1.json": _save_text(7, 9, {"version": 999}), "save_1.json.bak": _save_text(6, 9, {"version": 999})}
	while true:
		_wipe()
		for f in newer:
			_write(f, newer[f])
		var hit: bool = _crash_at(step, svc.delete_slot.bind(1))
		if not _missing(newer).is_empty():
			bad.append("step %d: lost %s" % [step, _missing(newer)])
		step += 1
		if not hit:
			break
	_check(bad.is_empty() and step > 4, "a newer build's save: %d crashes, always on the disk %s" % [step - 1, bad])
	_check(_files() == ["save_1.newer-v999.json", "save_1.newer-v999.json.bak"], "…and at the end it is aside and the slot is free (%s)" % ", ".join(_files()))
	_wipe()
	_write("save_1.json", "{\"col")
	_write("save_1.json.bak", "nope")
	_check(svc.delete_slot(1) and svc.slot_info(1)["state"] == "empty" and _missing({"a": "{\"col", "b": "nope"}).is_empty() and _files().size() == 2,
		"an unreadable save is kept aside when its slot is freed (%s)" % ", ".join(_files()))


# --- Slots -------------------------------------------------------------------------------------

func _slots() -> void:
	print("Create, open, delete")
	_wipe()
	svc.start()
	_check(svc.slots().map(func(i): return i["state"]) == ["empty", "empty", "empty"] and svc.free_slot() == 1 and svc.last_slot() == 0, "three empty slots")
	_check(svc.start_slot(2) and svc.active_slot == 2 and _has("save_2.json"), "a new campaign in slot 2 is saved at once")
	gs.colones = 2222
	gs.week = 12
	for r in ["sotanos", "bosque"]:
		gs.record_region_clear(r, "aprendiz")
	gs.story_flags["final_arc_open"] = true
	gs.story_flags["campaign_won"] = true
	gs.event_flags = {"leak": true}
	gs.stolen_items = ["gallo_pinto"]
	gs.dev_infinite_money = true
	svc.save_game()
	var info: Dictionary = svc.slot_info(2)
	_check(info["state"] == "ok" and info["week"] == 12 and info["colones"] == gs.colones and info["regions_cleared"] == 2 and info["regions_total"] == 5 and info["won"] and info["final_arc"],
		"its card: week, colones, 2 of 5 regions, won (%s)" % info)
	_check(absi(int(info["saved_at"]) - int(Time.get_unix_time_from_system())) < 10 and not info["from_backup"], "…and when it was played")
	var two: String = _text("save_2.json")
	_check(not svc.start_slot(2) and _text("save_2.json") == two and gs.week == 12, "a new campaign never starts over a taken slot")
	_check(svc.start_slot(1) and gs.week == 1 and gs.colones != 2222, "another one in slot 1 starts from zero")
	_check(gs.story_flags.is_empty() and gs.regions_cleared.is_empty() and not gs.dev_infinite_money, "…with nothing of slot 2's")
	_check(_text("save_2.json") == two, "…and slot 2's file is untouched")
	_write("save_3.json", _save_text(50, 5, {"opened": 1}))
	svc.open_slot(2)
	_check(gs.week == 12 and gs.stolen_items == ["gallo_pinto"], "opening slot 2 brings its campaign back")
	svc.save_game()
	_check(svc.open_slot(3) and gs.week == 5 and gs.colones == 50 and gs.event_flags.is_empty() and gs.stolen_items.is_empty() and gs.regions_cleared.is_empty() and gs.story_flags.is_empty(),
		"a sparse save in slot 3 takes nothing from the campaign open before it")
	_check(svc.last_slot() == 2, "the last one played is the last one saved, not the last file")
	# A computer clock that goes back: the counter still knows.
	var d: Dictionary = JSON.parse_string(_text("save_1.json"))
	d["saved_at"] = 4000000000
	_write("save_1.json", JSON.stringify(d))
	_check(svc.last_slot() == 2, "…whatever the clock said")
	svc.start()
	_check(svc.active_slot == 2 and gs.week == 12, "the next start opens it")
	svc.new_campaign()
	_check(svc.active_slot == 2 and gs.week == 1 and int(svc.slot_info(2)["week"]) == 1 and int(svc.slot_info(3)["week"]) == 5, "the hub's DEV reset starts over in the same slot")
	_check(svc.delete_slot(2) and svc.active_slot == 0 and not svc.campaign_started, "deleting the open campaign closes it")
	svc.save_game()
	_check(not _has("save_2.json"), "…and a late save doesn't bring it back")
	_check(not svc.open_slot(2) and svc.active_slot == 0, "an empty slot doesn't open")
	# Broken beside a good one.
	_write("save_2.json", "{\"we")
	_write("save_2.json.bak", _save_text(77, 7))
	info = svc.slot_info(2)
	_check(info["state"] == "ok" and info["from_backup"] and info["week"] == 7, "an unreadable save shows its .bak")
	_check(svc.open_slot(2) and gs.colones == 77 and _files().any(func(f): return str(f).begins_with("save_2.broken-")), "…opens it, and keeps the broken file aside")
	_check(int(svc.slot_info(3)["colones"]) == 50, "…without touching the others")


# --- The title screen and main.gd ----------------------------------------------------------------

func _key(code: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		var w: Window = root
		for c in root.get_embedded_subwindows():
			if c.visible and c.has_focus():
				w = c
		w.push_input(e)
	await _frames(3)


func _title_flow() -> void:
	print("Title screen (keyboard) and main.gd")
	root.size = Vector2i(1280, 720)
	_wipe()
	_write("save.json", _save_text(1234, 8))
	svc.start()
	var main = load("res://scenes/bootstrap/main.tscn").instantiate()
	root.add_child(main)
	await _frames(4)
	var title = main.get_child(0)
	_check(title.button("open_1") != null and title.button("new_2") != null and title.button("new_3") != null, "the old campaign is on slot 1's card, 2 and 3 are empty")
	_check(root.gui_get_focus_owner() == title.button("continue"), "the focus starts on Continuar")
	await _key(KEY_RIGHT)
	_check(root.gui_get_focus_owner() == title.button("open_1"), "→ goes to slot 1's Continuar")
	await _key(KEY_DOWN)
	_check(root.gui_get_focus_owner() == title.button("delete_1"), "↓ to its Borrar")
	await _key(KEY_DOWN)
	_check(root.gui_get_focus_owner() == title.button("new_2"), "↓ to slot 2's Nueva campaña")
	await _key(KEY_ENTER)
	await _frames(6)
	var hub = main.get_child(0)
	_check(hub.has_signal("title_requested") and svc.active_slot == 2 and _has("save_2.json"), "Enter starts it: the town, saved in slot 2")
	_check(int(svc.slot_info(1)["week"]) == 8, "…and slot 1 is as it was")
	hub.title_requested.emit()
	await _frames(6)
	title = main.get_child(0)
	_check(title.button("continue").tooltip_text.contains("partida 2"), "back on the title, Continuar is slot 2's")
	title.button("open_1").pressed.emit()
	await _frames(6)
	hub = main.get_child(0)
	_check(hub.has_signal("title_requested") and svc.active_slot == 1 and gs.colones == 1234 and gs.week == 8, "slot 1's Continuar opens its own campaign")
	hub.title_requested.emit()
	await _frames(6)
	title = main.get_child(0)
	title.button("delete_2").grab_focus()
	await _key(KEY_ENTER)
	await _frames(3)
	var dlg = title.get_node_or_null("ConfirmDelete")
	_check(dlg != null and dlg.visible and _has("save_2.json"), "Borrar asks first")
	await _key(KEY_ENTER)
	_check(_has("save_2.json") and title.get_node_or_null("ConfirmDelete") == null, "Enter right away is Cancelar")
	title.button("delete_2").pressed.emit()
	await _frames(4)
	dlg = title.get_node_or_null("ConfirmDelete")
	if dlg != null:
		dlg.get_ok_button().pressed.emit()
	await _frames(4)
	_check(not _has("save_2.json") and not _has("save_2.json.bak") and _has("save_1.json"), "Borrar removes slot 2 and only slot 2")
	_check(root.gui_get_focus_owner() == title.button("new_2"), "…and the focus stays on that slot")
	# The file disappears under the title screen: no crash, the title again.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join("save_1.json")))
	if _has("save_1.json.bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join("save_1.json.bak")))
	title.button("continue").pressed.emit()
	await _frames(6)
	title = main.get_child(0)
	_check(title.has_signal("continue_requested") and title.button("continue") == null and title.button("new_1") != null, "a save that vanished: the title again, with the slot empty")
	main.queue_free()
	await _frames()


# --- Records ---------------------------------------------------------------------------------------

func _records() -> void:
	print("Records shared by the slots")
	var rec: Node = root.get_node("Records")
	_check(not rec.enabled and rec.get_record("x") == null and not rec.set_record("off", 1), "off in a -s run: nothing is written")
	_wipe()
	rec.path = dir.path_join("records.json")
	rec.enabled = true
	rec.load_records()
	_check(rec.get_record("off", 0) == 0 and _files().is_empty(), "no file: no records, and reading makes none")
	_check(rec.set_record("best", 4) and rec.set_record("endings", {"contrato": 2}), "two records written")
	rec.get_record("endings")["contrato"] = 99
	rec.load_records()
	_check(int(rec.get_record("best", 0)) == 4 and int(rec.get_record("endings", {})["contrato"]) == 2, "they load back, and a caller only gets a copy")
	svc.start()
	svc.start_slot(1)
	svc.delete_slot(1)
	_check(_has("records.json") and int(rec.get_record("best", 0)) == 4, "starting and deleting campaigns leaves them alone")
	var bad: Array = []
	var step: int = 0
	while true:
		rec.set_record("best", 5)
		var hit: bool = _crash_at(step, rec.set_record.bind("best", 6))
		rec.load_records()
		if not int(rec.get_record("best", 0)) in [5, 6]:
			bad.append("step %d: %s" % [step, rec.get_record("best")])
		step += 1
		if not hit:
			break
	_check(bad.is_empty() and step > 3, "%d crashes while writing: the new records or the ones before %s" % [step - 1, bad])
	_write("records.json", "{\"vers")
	rec.load_records()
	_check(int(rec.get_record("best", 0)) == 5 and _files().any(func(f): return str(f).begins_with("records.broken-")), "a broken file: the .bak, and the broken one kept aside")
	var newer: String = "{\"version\": 99, \"records\": {\"best\": 50}}"
	_write("records.json", newer)
	rec.load_records()
	_check(int(rec.get_record("best", 0)) == 50 and not rec.set_record("best", 51) and _text("records.json") == newer, "a newer build's file is read, never written over")
	rec.enabled = false
	rec.path = rec.RECORDS_PATH
	rec.load_records()
