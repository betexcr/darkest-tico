extends SceneTree

## P9-32 / P9-31 for review: the pencil on the hero sheet (closed, open, a name that is taken),
## the Casa Comunal with the two paths of a hero at resolve 4, the confirmation, the path on
## the sheet and on the roster card.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/heroes_p9_screenshot.gd -- <out_dir> [text_scale] [class]

var _out: String = "user://"


func _initialize() -> void:
	_run.call_deferred()


func _shot(file: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join("%s.png" % file))


func _find(node_name: String) -> Node:
	for c in root.find_children(node_name, "", true, false):
		if c is Control and c.is_visible_in_tree():
			return c
	return null


func _close_windows() -> void:
	for c in root.find_children("*", "Window", true, false):
		if c.visible:
			c.hide()
	for i in 4:
		await process_frame


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0:
		_out = a[0]
	await process_frame
	root.size = Vector2i(1280, 720)
	if a.size() > 1:
		root.get_node("Settings").set_value("text_scale", float(a[1]))
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.active_event_id = ""
	var h: Dictionary = gs._instantiate_hero(gs.get_hero_template(a[2] if a.size() > 2 else "abuela"), "f")
	h["uid"] = gs._take_uid()
	h["resolve_level"] = 4
	gs.roster[0] = h
	gs.party[0] = h
	gs.recompute_stats(h)
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	hub._show_hero_sheet(h)
	await _shot("rename_closed")
	_find("Rename").pressed.emit()
	await _shot("rename_open")
	var f = _find("Name")
	f.text = str(gs.roster[1]["name"])
	f.text_changed.emit(f.text)
	await _shot("rename_taken")
	await _close_windows()
	hub._selected = h
	hub.open_building("casa_comunal")
	hub._refresh()
	await _shot("paths")
	var box = root.find_child("SpecBox", true, false)
	for b in box.find_children("*", "Button", true, false):
		if b.has_meta("path"):
			b.pressed.emit()
			break
	await _shot("paths_confirm")
	await _close_windows()
	gs.choose_spec(h, str(gs.SpecializationsScript.paths_for(h["hero_id"])[0]["id"]))
	hub._refresh()
	await _shot("paths_taken")
	hub.close_building()
	hub._show_hero_sheet(h)
	for i in 6:
		await process_frame
	var sc = root.find_child("SheetScroll", true, false)
	sc.scroll_vertical = 640
	await _shot("sheet_path")
	quit()
