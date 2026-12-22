extends SceneTree

## Contact sheets of the combat effects (P9-70): each row is one effect of data/combat_fx.json
## caught three times (early, middle, late), on an enemy (left) and a hero (right).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/screens/fx_screenshot.gd -- --out <dir> [--effects fuego,hielo] [--region <path>] [--reduced]
## Writes <dir>/fx_<n>.png, 4 effects a sheet, and prints which rows are which.

const ROWS := 4
const TIMES := [0.1, 0.28, 0.55]
const CELL := Vector2i(420, 330)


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
	root.get_node("Settings").set_value("reduced_motion", OS.get_cmdline_user_args().has("--reduced"))
	gs.reset_party_from_catalog()
	gs.start_mission(_arg("--region", "res://data/regions/sotanos.json"))
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	var squad: Array = [gs.make_enemy("mandador_en_pena", 1), gs.make_enemy("mandador_en_pena", 2)]
	screen._spawn_enemies(squad)
	screen._set_background(screen._region_bg("combat_background", screen.BG_COMBAT))
	var fx = screen._combat.fx
	var ids: Array = Array(_arg("--effects").split(",", false))
	if ids.is_empty():
		ids = fx.data()["effects"].keys()
	for k in 20:
		await process_frame
	var tints: Dictionary = {}
	for st in fx.data()["statuses"].values():
		tints[st["effect"]] = str(st["color"])
	var sheet: Image = null
	for k in ids.size():
		if k % ROWS == 0:
			sheet = Image.create_empty(CELL.x * TIMES.size(), CELL.y * mini(ROWS, ids.size() - k), false, Image.FORMAT_RGB8)
		var id: String = str(ids[k])
		fx.play(id, screen._enemy_units[0], str(tints.get(id, "")))
		fx.play(id, screen._hero_units[0], str(tints.get(id, "")))
		var t0: float = Time.get_ticks_msec() / 1000.0
		for c in TIMES.size():
			while Time.get_ticks_msec() / 1000.0 - t0 < TIMES[c]:
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = root.get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(Vector2i(410, 160), CELL), Vector2i(c * CELL.x, (k % ROWS) * CELL.y))
		while fx.alive() > 0:
			await process_frame
		if k % ROWS == ROWS - 1 or k == ids.size() - 1:
			var name: String = "fx_%d.png" % [k / ROWS]
			sheet.save_png(out.path_join(name))
			print("%s: %s" % [name, ", ".join(ids.slice(k - k % ROWS, k + 1))])
	quit(0)
