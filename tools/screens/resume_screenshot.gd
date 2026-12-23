extends SceneTree

## Renders what the player sees of a saved expedition (P9-13), for review, at text size 1.0 and 1.3
## ("_large"): resume_title.png, resume_crash.png, resume_menu.png (the map), resume_menu_fight.png,
## resume_back.png (a fight resumed with a fallen hero). Uses a scratch save folder.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/resume_screenshot.gd -- <out_dir>

var _out: String = "user://"
var _tag: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _snap(file: String, frames: int = 25) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join(file + _tag + ".png"))


func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	await process_frame
	root.size = Vector2i(1280, 720)
	var gs = root.get_node("GameState")
	var svc = root.get_node("SaveService")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://resume_shots"))
	svc.base_dir = "user://resume_shots"
	svc.enabled = true
	svc.start()
	if str(svc.slot_info(1)["state"]) != "empty":
		svc.delete_slot(1)
	svc.start_slot(1)
	for scale in [1.0, 1.3]:
		root.get_node("Settings").set_value("text_scale", scale)
		_tag = "" if scale == 1.0 else "_large"
		gs.reset_party_from_catalog()
		gs.start_mission("res://data/regions/bosque.json")
		gs.run_point = {"at": "idle"}
		svc.save_game()
		var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
		root.add_child(screen)
		await _snap("resume_map")
		var menu = screen._menu.open()
		await _snap("resume_menu")
		menu.hide()
		for id in gs.mission_nodes_index:
			if str(gs.mission_nodes_index[id].get("type", "")) == "combat":
				gs.build_combat_context_for_node(str(id))
				break
		gs.party[1]["dead"] = true
		gs.party[1]["hp"] = 0
		gs.party[2]["hp"] = 5
		gs.run_point = {"at": "fight"}
		svc.save_game()
		screen.queue_free()
		await process_frame
		var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
		root.add_child(title)
		await _snap("resume_title")
		root.get_node("BugReport").crash_detected = true
		var card = title.show_start_card()
		await _snap("resume_crash")
		card.hide()
		title.queue_free()
		await process_frame
		svc.open_slot(1)
		screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
		root.add_child(screen)
		await _snap("resume_back", 150)
		menu = screen._menu.open()
		await _snap("resume_menu_fight")
		menu.hide()
		screen.queue_free()
		await process_frame
		gs.saves_held = false
	quit(0)
