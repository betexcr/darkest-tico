extends SceneTree

## Accessibility screenshots (P7-10), driven by key presses like tests/test_keyboard.gd:
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/a11y_screenshot.gd -- <out_dir>
## Saves a11y_town_focus.png (a building reached with Tab), a11y_page_focus.png (the focus
## ring on a button inside a building), a11y_map.png (room letters and the legend),
## a11y_fight_focus.png (Tab on the combat bar, the key labels, ▲/▼ on the status icons),
## a11y_fight_target.png (the target cursor ▼ and the × marks) and a11y_settings.png (Ajustes
## with "Reducir movimiento").

func _initialize() -> void:
	_run.call_deferred()


func _snap(out_dir: String, file: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))
	print("saved ", file)


func _key(code: int, shift: bool = false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	e.shift_pressed = shift
	root.push_input(e)
	var up: InputEventKey = e.duplicate()
	up.pressed = false
	root.push_input(up)
	await process_frame


func _run() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	await process_frame
	root.size = Vector2i(1280, 720)
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")
	var town_building = load("res://scripts/hacienda/town_building.gd")
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	gs.active_event_id = ""
	gs.colones = 4200

	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	for i in 8:
		await process_frame
	for i in 80:
		await _key(KEY_TAB)
		var f: Control = root.gui_get_focus_owner()
		if f != null and f.get_script() == town_building and str(f.id) == "pulperia":
			break
	await _snap(out_dir, "a11y_town_focus.png")
	await _key(KEY_ENTER)
	await _key(KEY_TAB)
	await _snap(out_dir, "a11y_page_focus.png")
	await _key(KEY_ESCAPE)
	var made: Array = load("res://scripts/ui/settings_card.gd").card_dialog("Ajustes", 420.0)
	load("res://scripts/ui/settings_card.gd").build_settings(made[1])
	hub.add_child(made[0])
	made[0].popup_centered()
	for i in 4:
		await process_frame
	made[0].reset_size()
	made[0].popup_centered()
	var rm: Control = made[1].get_node("ReducedMotion")
	rm.grab_focus()
	await _snap(out_dir, "a11y_settings.png")
	made[0].hide()
	hub.queue_free()
	for i in 4:
		await process_frame

	gs.selected_difficulty_id = "aprendiz"
	gs.start_mission()
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _snap(out_dir, "a11y_map.png")
	var fight: String = ""
	for id in gs.mission_nodes_index:
		if str(gs.mission_nodes_index[id].get("type", "")) == "combat":
			fight = str(id)
			break
	ex._start_combat(fight)
	for i in 900:
		await process_frame
		if not ex._combat.active_hero().is_empty() and ex._bar_kids().any(func(b): return b is BaseButton and not b.disabled):
			break
	var se = load("res://scripts/domain/status_effects.gd")
	se.apply(gs.party[0], "sangrado", 3, 2)
	se.apply(gs.party[0], "chiva", 3, 0, {"mods": {"accuracy": 5}})
	se.apply(gs.party[1], "sobado", 3, 2)
	if not ex._combat.enemies.is_empty():
		se.apply(ex._combat.enemies[0], "veneno", 3, 2)
		se.apply(ex._combat.enemies[0], "fichado", 3, 0)
	for u in ex._hero_units + ex._enemy_units:
		u.refresh()
	# Tab until the combat bar has the focus (its first skill).
	for i in 30:
		await _key(KEY_TAB)
		var f: Control = root.gui_get_focus_owner()
		if f != null and ex._skills.is_ancestor_of(f):
			break
	await _snap(out_dir, "a11y_fight_focus.png")
	ex._selected_enemy = {}
	await _key(KEY_1)
	await _key(KEY_LEFT)
	await _snap(out_dir, "a11y_fight_target.png")
	quit(0)
