extends "res://tools/screens/after_screenshot.gd"

## Screens of El Pozo sin Fondo (P9-12b): the mission board, the hub with it picked, a floor, the landing, the
## bar after "Quedarse", the victory page.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/screens/pozo_screenshot.gd -- [--out build/after] [--scale 1.3] [--lang en] [--only landing]


func _run() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var st = root.get_node("Settings")
	st.reset_to_defaults()
	st.set_value("reduced_motion", true)
	for i in a.size() - 1:
		match a[i]:
			"--out": _out = a[i + 1]
			"--scale": st.set_value("text_scale", float(a[i + 1]))
			"--lang": st.set_value("language", a[i + 1])
			"--only": _only = a[i + 1].split(",")
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1280, 720)
	seed(3)
	_gs = root.get_node("GameState")
	_gs.reset_party_from_catalog()
	_gs.week = 48
	_gs.colones = 6200
	for r in _gs.MissionsScript.data()["regions"]:
		_gs.regions_cleared[r] = {"aprendiz": 1}
	_gs.story_flags = {"campaign_won": true}
	_gs.refresh_mission_offers()
	for h in _gs.party:  # someone has a personal quest to tell, so the board has every kind of row
		h["resolve_level"] = 4
	root.get_node("Records").set_record("pozo", {"floor": 4, "week": 46, "condena": 5, "heroes": _gs.party.map(func(h):
		return {"name": h["name"], "hero_id": h["hero_id"], "sex": h["sex"], "level": 3})})
	var hub = load(HubScene).instantiate()
	root.add_child(hub)
	await _shot("pozo_hub")
	var board = load("res://scripts/hacienda/mission_board.gd").open(hub)
	for i in 5:
		await process_frame
	var row: Control = board.find_child("Descent", true, false)
	var scroll: Node = row
	while scroll != null and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	if scroll != null:
		scroll.ensure_control_visible(row)
	await _shot("pozo_board")
	row.find_child("Pick", true, false).pressed.emit()
	await _shot("pozo_picked")
	for w in root.get_children():
		if w is Window:
			w.hide()
	await _clear()
	_gs.start_mission()
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _shot("pozo_floor")
	for n in 5:
		_gs.current_node_id = _gs.descent_stairs()
		_gs.visited_node_ids.append(_gs.current_node_id)
		if n < 4:
			_gs.finish_floor()
			_gs.descend()
	ex._mission.descent.open_landing("La Segua")
	await _shot("pozo_landing")
	ex._mission.descent._stay()
	await _shot("pozo_stay")
	ex._mission.go_home()
	await process_frame
	await _clear()
	var victory = load("res://scripts/expedition/victory_screen.gd").new()
	root.add_child(victory)
	for i in 90:
		await process_frame
	await _shot("pozo_victory")
	quit()
