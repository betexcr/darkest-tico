extends SceneTree

## Missions (P9-10), for review: the hub's bottom bar and board, one expedition of each type (its rooms,
## map, tracker and the "Encargo cumplido" panel) and the victory screen, at text size 1.0 and 1.3.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/screens/missions_screenshot.gd -- <out_dir> [type,type]
## Saves <type>_<what>_<100|130>.png in <out_dir>.

var _out: String = "user://"
var _only: Array = []
var _tag: String = "100"
var _gs


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int = 8) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _wait()
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [name, _tag]))
	print("  ", name, " ", _tag)


func _close(n: Node) -> void:
	for c in n.get_children():
		if c is Window and c.visible:
			c.hide()
		elif not (c is Window):
			_close(c)
	await _wait(3)


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	if args.size() > 1:
		_only = Array(args[1].split(","))
	await process_frame
	root.size = Vector2i(1280, 720)
	_gs = root.get_node("GameState")
	for scale in [1.0, 1.3]:
		_tag = str(int(scale * 100))
		root.get_node("Settings").set_value("text_scale", scale)
		seed(7)
		_gs.reset_party_from_catalog()
		_gs.reset_inventory_to_starter()
		_gs.week = 4
		_gs.regions_cleared = {"sotanos": {"aprendiz": 1}, "bosque": {"aprendiz": 1}}
		_gs.refresh_mission_offers()
		if _only.is_empty() or _only.has("hub"):
			await _hub()
		for t in _gs.MissionsScript.offer_types():
			if _only.is_empty() or _only.has(t):
				await _mission(t)
	quit()


func _hub() -> void:
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _wait()
	_gs.select_mission(str(_gs.mission_offers[0]["id"]))
	hub.mission_picked()
	await _shot("hub_bar")
	hub.MissionBoardScript.open(hub)
	await _shot("hub_board")
	var scroll: ScrollContainer = hub.find_child("Scroll", true, false)
	for c in hub.get_children():
		if c is Window and c.visible:
			scroll = c.find_child("Scroll", true, false)
	if scroll != null:
		scroll.scroll_vertical = 100000
	await _shot("hub_board_end")
	await _close(hub)
	hub._confirm_provisions()
	await _shot("hub_provisions")
	await _close(hub)
	hub.queue_free()
	await _wait()


func _mission(type: String) -> void:
	seed(11)
	_gs.start_offer({"id": "shot", "type": type, "length": "media", "region": "bosque", "pick": 0, "reward_item": "cutacha_de_monte"})
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	ex.results_modal = true
	await _wait()
	await _shot(type + "_start")
	var kinds: Dictionary = {}
	for id in _gs.mission_rooms():
		var kind: String = str(_gs.mission_nodes_index[id]["mission_kind"])
		if kinds.has(kind):
			continue
		kinds[kind] = true
		_gs.current_node_id = id
		_gs.visited_node_ids.append(id)
		ex._enter_room()
		await _shot("%s_%s" % [type, kind])
		var acts: Array = ex._event_actions.get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
		acts[0].pressed.emit()
		await _shot("%s_%s_after" % [type, kind])
		await _close(ex)
		if int(ex._mode) != 0:
			ex._close_event()
			ex._mode = 0
	if type == "vecino":
		if not _gs.guest_alive():
			_gs.mission_choose("vale")
		ex._mission.open_guest()
		await _shot("vecino_cargar")
		ex._mission._set_carrier(int(_gs.party[0]["uid"]))
		_gs.hit_guest(14)
		await _shot("vecino_camino")
		_gs.add_item("venda_manta", 1)
		ex._mission.open_guest()
		await _shot("vecino_atender")
		ex._mission._close_guest()
	if _gs.mission_carry_slots() > 0:
		ex._show_page(true)
		await _shot(type + "_alforja")
		ex._show_page(false)
	_gs.mission["have"] = _gs.mission["need"]
	_gs.mission["done"] = true
	ex._mission.open_done(str(_gs.mission_summary()["done_text"]))
	await _shot(type + "_done")
	_gs.complete_mission()
	ex.queue_free()
	await _wait()
	var v = load("res://scripts/expedition/victory_screen.gd").new()
	root.add_child(v)
	await _shot(type + "_victory")
	v.queue_free()
	_gs.end_mission_abandon()
	_gs.last_expedition_summary = {}
	await _wait()
