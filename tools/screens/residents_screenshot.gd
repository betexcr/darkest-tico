extends SceneTree

## Renders the residents of the town (P9-41), for review.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/residents_screenshot.gd -- <out_dir> [resident id] [--big]
## Saves town.png (the bubbles), building.png (the button in a building's window), <resident>_<step>.png
## for every step (first answer each time), after.png and idle.png. --big: text size 1.3.

func _initialize() -> void:
	_run.call_deferred()


func _snap(out_dir: String, file: String) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))


func _run() -> void:
	var args: Array = Array(OS.get_cmdline_user_args())
	var big: bool = args.has("--big")
	args.erase("--big")
	var out_dir: String = args[0] if not args.is_empty() else "user://"
	var only: String = args[1] if args.size() > 1 else ""
	await process_frame
	root.size = Vector2i(1280, 720)
	root.gui_embed_subwindows = true
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.colones = 4200
	gs.week = 3
	if big:
		root.get_node("Settings").set_value("text_scale", 1.3)
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _snap(out_dir, "town.png")
	var who: Array = gs.ResidentsScript.all().filter(func(r): return only == "" or r["id"] == only)
	hub.open_building(who[0]["building"])
	await _snap(out_dir, "building.png")
	hub.close_building()
	gs.records["fallen"] = [{"uid": 99, "name": "Doña Chela", "hero_id": "abuela", "sex": "f", "week": 1}]
	gs.regions_cleared = {}
	for id in ["sotanos", "bosque", "canaverales", "pueblo_fantasma", "ruinas_volcanicas"]:
		gs.regions_cleared[id] = {"aprendiz": 1}
	for r in who:
		for s in r["steps"]:
			gs.week += 9
			gs.residents["offers"] = {"week": gs.week, "ids": [r["id"]]}
			hub._refresh()
			hub.open_building(r["building"])
			hub._resident_btn.pressed.emit()
			await _snap(out_dir, "%s_%s.png" % [r["id"], s["id"]])
			var dlg = hub.get_node_or_null("ResidentCard")
			if dlg == null:
				print("no card for ", r["id"], ".", s["id"])
				continue
			for b in dlg.find_children("Choice_*", "Button", true, false):
				if not b.disabled:
					b.pressed.emit()
					break
			if s == r["steps"][0]:
				await _snap(out_dir, "after.png")
			dlg.hide()
			await process_frame
			await process_frame
			hub.close_building()
	hub.open_building(who[0]["building"])
	hub._resident_btn.pressed.emit()
	await _snap(out_dir, "idle.png")
	print("saved to ", out_dir)
	quit(0)
