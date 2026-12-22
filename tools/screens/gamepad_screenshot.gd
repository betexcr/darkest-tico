extends SceneTree

## The game with a gamepad (P9-81), driven by simulated buttons only:
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/gamepad_screenshot.gd -- <out_dir> [text_scale] [WxH]
## Saves pad_*.png: title, town, a building with a focused card, the item menu, the hero sheet, the
## letters, the Archivo, Controles, the map, a fight and its target cursor.

var _out: String = "user://"


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int = 6) -> void:
	for i in frames:
		await process_frame


func _snap(file: String) -> void:
	await create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("pad_%s.png" % file))
	print("saved pad_", file, "  focus=", _name())


func _name() -> String:
	var g = root.get_node("Gamepad")
	var c: Control = g.focus_owner(g.top_window())
	return "none" if c == null else "%s '%s'" % [c.name, str(c.get("text")).get_slice("\n", 0)]


func _b(button: int) -> void:
	for on in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = on
		Input.parse_input_event(e)
		await process_frame
	await _wait(5)


func _axis(axis: int, value: float) -> void:
	for v in [value, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = v
		Input.parse_input_event(e)
		await process_frame
	await _wait(5)


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else _out
	await process_frame
	root.size = Vector2i(1280, 720)
	if args.size() > 2:
		root.size = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")
	if args.size() > 1:
		st.set_value("text_scale", float(args[1]))
	st.set_value("reduced_motion", true)
	st.set_value("combat_speed", 3.0)
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	for id in gs.all_item_ids():
		if gs.is_equipment(id) and gs.inventory.size() < 9:
			gs.add_item(id, 1)
	gs.active_event_id = ""
	gs.colones = 4200
	gs.reliquias = 6

	var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	root.add_child(title)
	await _wait(8)
	await _b(JOY_BUTTON_DPAD_DOWN)
	await _snap("title")
	title.queue_free()
	await _wait()

	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _wait(10)
	await _b(JOY_BUTTON_RIGHT_SHOULDER)
	await _snap("town")
	hub.open_building("pulperia")
	await _wait()
	await _b(JOY_BUTTON_DPAD_RIGHT)
	await _b(JOY_BUTTON_DPAD_DOWN)
	await _snap("pulperia")
	hub.open_building("taller")
	await _wait()
	await _b(JOY_BUTTON_X)
	for i in 4:
		await _b(JOY_BUTTON_DPAD_RIGHT)
	await _snap("pack")
	await _b(JOY_BUTTON_X)
	await _snap("item_menu")
	await _b(JOY_BUTTON_B)
	hub.open_building("casa_comunal")
	await _wait()
	await _snap("casa_comunal")
	await _b(JOY_BUTTON_DPAD_DOWN)
	await _b(JOY_BUTTON_DPAD_DOWN)
	await _snap("casa_comunal_2")
	await _b(JOY_BUTTON_Y)
	await _wait(10)
	await _b(JOY_BUTTON_DPAD_UP)
	await _snap("sheet")
	var g = root.get_node("Gamepad")
	g.focus(g.top_window().find_child("Rename", true, false))
	await _b(JOY_BUTTON_A)
	await _b(JOY_BUTTON_A)
	await _wait(10)
	await _snap("letters")
	await _b(JOY_BUTTON_B)
	await _b(JOY_BUTTON_B)
	await _b(JOY_BUTTON_B)
	load("res://scripts/ui/archive_card.gd").open(hub, "bestiario")
	await _wait(10)
	await _b(JOY_BUTTON_LEFT_SHOULDER)
	await _snap("archive")
	await _b(JOY_BUTTON_B)
	load("res://scripts/ui/controls_card.gd").open(hub)
	await _wait(10)
	await _snap("controls")
	await _b(JOY_BUTTON_B)
	await _b(JOY_BUTTON_BACK)
	await _snap("glossary")
	await _b(JOY_BUTTON_B)
	await _b(JOY_BUTTON_START)
	await _snap("menu")
	await _b(JOY_BUTTON_B)
	load("res://scripts/hacienda/mission_board.gd").open(hub)
	await _wait(10)
	await _b(JOY_BUTTON_DPAD_UP)
	await _snap("missions")
	await _b(JOY_BUTTON_B)
	hub.queue_free()
	await _wait()

	gs.selected_difficulty_id = "aprendiz"
	gs.start_mission()
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _wait(10)
	await _snap("map")
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _snap("map_equipment")
	await _b(JOY_BUTTON_B)
	await _b(JOY_BUTTON_X)
	await _snap("map_bag")
	await _b(JOY_BUTTON_B)
	await _b(JOY_BUTTON_START)
	await _snap("map_menu")
	await _b(JOY_BUTTON_B)
	ex._open_curio()
	await _wait()
	await _snap("event")
	ex._close_event()
	ex._mode = 0
	for nid in gs.mission_nodes_index:
		if str(gs.mission_nodes_index[nid].get("type", "")) == "combat":
			ex._start_combat(nid)
			break
	await _wait(10)
	var until: int = Time.get_ticks_msec() + 60000
	while ex._combat.active_hero().is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _wait(6)
	await _snap("fight")
	await _b(JOY_BUTTON_Y)
	await _snap("fight_info")
	await _b(JOY_BUTTON_B)
	await _b(JOY_BUTTON_X)
	await _snap("fight_bag")
	await _b(JOY_BUTTON_B)
	ex._bar_kids()[5].pressed.emit()
	await _wait()
	await _b(JOY_BUTTON_DPAD_RIGHT)
	await _snap("fight_target")
	quit()
