extends SceneTree

## The hero sheet (Ficha) for review: a male Exorcista (other-sex portrait, P4-24) and the
## Resistencias grid with icons, plus the tooltip on hovering one resistance.
##   Linux:    xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/hero_sheet_screenshot.gd -- <out_dir>
## Saves hero_sheet.png and hero_sheet_tooltip.png in <out_dir>, and the "Vínculos" (P9-11c) at
## text sizes 1.0 and 1.3: hero_bonds_<100|130>.png (sheet), hero_bonds_cantina_…, hero_bonds_info_….

var _out: String = "user://"


func _initialize() -> void:
	_run.call_deferred()


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join("%s.png" % file))


func _find_tip(n: Node, prefix: String) -> Control:
	if n is Control and str(n.tooltip_text).begins_with(prefix):
		return n
	for c in n.get_children():
		var f := _find_tip(c, prefix)
		if f != null:
			return f
	return null


func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	await process_frame
	root.size = Vector2i(1280, 720)
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	gs.active_event_id = ""
	var h: Dictionary = gs._instantiate_hero(gs.get_hero_template("exorcista"), "m")
	gs.party[0] = h
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	for i in 10:
		await process_frame
	hub._show_hero_sheet(h)
	for i in 10:
		await process_frame
	await _shot("hero_sheet")
	var cell := _find_tip(root, "Golpe de gracia")
	if cell != null:
		# The sheet is its own dialog window: send the mouse there, in its coordinates.
		var vp: Viewport = cell.get_viewport()
		var at: Vector2 = cell.get_global_rect().get_center()
		for pos in [at + Vector2(3, 3), at]:
			var ev := InputEventMouseMotion.new()
			ev.position = pos
			ev.global_position = pos
			vp.push_input(ev)
			await process_frame
		await create_timer(1.0).timeout
		await _shot("hero_sheet_tooltip")
	hub.queue_free()
	await process_frame
	for scale in [1.0, 1.3]:
		await _bonds(gs, scale)
	quit()


## Bonds on the sheet, at the Cantina and in the expedition's hero info.
func _bonds(gs: Node, scale: float) -> void:
	var tag: String = "%d" % roundi(scale * 100)
	root.get_node("Settings").set_value("text_scale", scale)
	gs.reset_party_from_catalog()
	var p: Array = gs.party
	gs.bonds = {gs.BondsScript.key(p[0]["uid"], p[1]["uid"]): "compadres", gs.BondsScript.key(p[0]["uid"], p[2]["uid"]): "pleito"}
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	for i in 10:
		await process_frame
	hub._selected = p[0]
	hub.open_building("cantina")
	hub._refresh_relief()
	for i in 10:
		await process_frame
	await _shot("hero_bonds_cantina_" + tag)
	hub._show_hero_sheet(p[0])
	for i in 10:
		await process_frame
	var sheet: ScrollContainer = root.find_child("SheetScroll", true, false)
	var title: Control = _find_text(sheet, "VÍNCULOS")
	sheet.scroll_vertical = int(title.get_global_rect().position.y - sheet.get_global_rect().position.y) - 60
	for i in 5:
		await process_frame
	await _shot("hero_bonds_" + tag)
	hub.queue_free()
	await process_frame
	gs.start_mission()
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	for i in 10:
		await process_frame
	screen._show_hero_info(p[0])
	screen._barks.say("bond_pleito", p[2], p[0])
	screen.results_modal = true
	for i in 40:
		await process_frame
	await _shot("hero_bonds_info_" + tag)
	screen._battle_start = {}
	for h in p:
		screen._battle_start[int(h["uid"])] = {"hp": h["hp"], "stress": h["stress"], "dead": false, "aff": "", "vir": ""}
	screen._show_battle_result("¡Victoria!", 120, {"bond": gs.BondsScript._bind(gs.bonds, p[1], p[3], "pleito")["line"]})
	for i in 10:
		await process_frame
	await _shot("hero_bonds_result_" + tag)
	screen.queue_free()
	await process_frame


func _find_text(n: Node, text: String) -> Control:
	if n is Label and (n as Label).text == text:
		return n
	for c in n.get_children():
		var f := _find_text(c, text)
		if f != null:
			return f
	return null
