extends SceneTree

## Pictures of the candlelight and the weather (P9-72): every region at every Luz tier, on the
## map and in a fight, and the town with and without the Temporada de lluvias.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/screens/atmosphere_screenshot.gd -- --out <dir> [--regions bosque] [--luz 90,60,40,15,0]
##     [--mode fight|map] [--town] [--full] [--reduced]
## Writes one sheet per region (stage only, two columns; --full: whole screens, one file each)
## and town_dry.png / town_rain.png.


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, fallback: String = "") -> String:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = a.find(name)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else fallback


func _flag(name: String) -> bool:
	return OS.get_cmdline_user_args().has(name)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	seed(3)
	var out: String = _arg("--out", "user://")
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	root.get_node("Settings").set_value("reduced_motion", _flag("--reduced"))
	gs.reset_party_from_catalog()
	if _flag("--town"):
		var modifiers = load("res://scripts/domain/modifiers.gd")
		for season in ["", "temporada_de_lluvias"]:
			if season == "":
				modifiers.clear_override()
			else:
				modifiers.set_override([season])
			var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
			root.add_child(hub)
			await _wait(1.0)
			(await _grab()).save_png(out.path_join("town_%s.png" % ("dry" if season == "" else "rain")))
			hub.queue_free()
			await process_frame
		modifiers.clear_override()
		quit()
		return
	var regions: Array = Array(_arg("--regions", "sotanos,bosque,canaverales,pueblo_fantasma,ruinas_volcanicas,porton").split(","))
	var luz: Array = Array(_arg("--luz", "90,60,40,15,0").split(","))
	var fight: bool = _arg("--mode", "fight") == "fight"
	for r in regions:
		gs.reset_party_from_catalog()
		gs.start_mission("res://data/regions/%s.json" % r)
		var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
		root.add_child(screen)
		await process_frame
		if fight:
			var pool: Array = gs.mission_region_data.get("enemy_pool", ["mandador_en_pena"])
			var ids: Array = pool.map(func(x): return str(x.get("id", x.get("enemy", ""))) if x is Dictionary else str(x))
			ids = ids.filter(func(x): return x != "")
			if ids.is_empty():
				ids = ["mandador_en_pena"]
			screen._mode = screen.Mode.COMBAT
			screen._spawn_enemies([gs.make_enemy(ids[0], 1), gs.make_enemy(ids[-1], 2)])
			screen._set_background(screen._region_bg("combat_background", screen.BG_COMBAT))
		var stage := Vector2i(1280, int(screen.get_node("Stage").size.y))
		var small: Vector2i = stage / 2
		var sheet := Image.create_empty(small.x * 2, small.y * int(ceil(luz.size() / 2.0)), false, Image.FORMAT_RGB8)
		for k in luz.size():
			gs.mission_light = int(luz[k])
			screen._refresh_all()
			await _wait(1.4)
			var img: Image = await _grab()
			if _flag("--full"):
				img.save_png(out.path_join("%s_%s.png" % [r, luz[k]]))
				continue
			img.crop(stage.x, stage.y)
			img.resize(small.x, small.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, small), Vector2i(small.x * (k % 2), small.y * (k / 2)))
		if not _flag("--full"):
			sheet.save_png(out.path_join("%s.png" % r))
		print("  ", r)
		screen.queue_free()
		await process_frame
	quit()
