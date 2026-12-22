extends SceneTree

## The camera moments of P9-71 (crit, Al Borde, phase change), caught during the hold, on the
## fighters nearest the edges too.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/screens/camera_screenshot.gd -- --out <dir> [--region <path>] [--text 1.3] [--light 100]

const SHOTS := [["crit", "enemy", 0], ["crit", "enemy", 3], ["al_borde", "hero", 3], ["phase", "enemy", 0], ["crit", "hero", 0]]


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, fallback: String = "") -> String:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = a.find(name)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else fallback


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	seed(3)
	var out: String = _arg("--out", "user://")
	DirAccess.make_dir_recursive_absolute(out)
	var gs = root.get_node("GameState")
	root.get_node("Settings").set_value("text_scale", float(_arg("--text", "1.0")))
	gs.reset_party_from_catalog()
	gs.start_mission(_arg("--region", "res://data/regions/bosque.json"))
	gs.mission_light = int(_arg("--light", "100"))
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	var pool: Array = gs.mission_region_data["generator"]["enemy_pool"]
	var squad: Array = []
	for k in 4:
		squad.append(gs.make_enemy(str(pool[k % pool.size()]) if not pool.is_empty() else "mandador_en_pena", k + 1))
	screen._spawn_enemies(squad)
	screen._set_background(screen._region_bg("combat_background", screen.BG_COMBAT))
	screen._refresh_all()
	for i in 20:
		await process_frame
	var combat = screen._combat
	for k in SHOTS.size():
		var s: Array = SHOTS[k]
		var units: Array = screen._enemy_units if s[1] == "enemy" else screen._hero_units
		var u = units[mini(int(s[2]), units.size() - 1)]
		if s[0] == "crit":
			combat.fx.prime(u, {"kind": "attack", "id": "machetazo"}, {"hero_id": "campesino"})
			combat.fx.impact(u, 9, true, false)
		else:
			combat.fx.moment(s[0], u)
		combat.camera.moment(s[0], u)
		await create_timer(combat.camera.pause_of(s[0]) * 0.75).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(out.path_join("camera_%d_%s_%s.png" % [k, s[0], s[1]]))
		for i in 200:
			await process_frame
			if not combat.camera.is_zoomed() and combat.fx.alive() == 0:
				break
		u.rest()
	print("camera_screenshot: ", out)
	quit(0)
