extends SceneTree

## Ruinas Volcánicas art check (P6-13b): the exploration background and five fights with the new enemies.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/ruinas_screenshot.gd -- <out_dir>
## Saves <out_dir>/ruinas_map.png and ruinas_fight_1..5.png (Guardián, Salamandra, Sacerdote, Penitente;
## Minero, Fuellero, Diablillos; Toro + Zopilotes; Coloso + Boticario; El Herrero). Uses fight, elite and
## boss rooms (a Ruinas map may have only three plain fight rooms).

const REGION := "res://data/regions/ruinas_volcanicas.json"
const FIGHTS := [["guardian_de_obsidiana", "salamandra_del_arenal", "sacerdote_de_la_lava", "penitente_del_irazu"],
	["minero_del_azufre", "fuellero_del_herrero", "diablillo_del_crater"], ["toro_de_magma", "zopilote_de_ceniza"],
	["coloso_de_basalto", "boticario_del_azufre"], ["herrero_del_crater"]]


func _initialize() -> void:
	_run.call_deferred()


func _shot(path: String) -> void:
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)


func _run() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	await process_frame
	root.size = Vector2i(1280, 720)
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	gs.start_mission(REGION)
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await _shot(out_dir.path_join("ruinas_map.png"))
	var k: int = 0
	for id in gs.mission_nodes_index:
		var nd: Dictionary = gs.mission_nodes_index[id]
		if not str(nd.get("type", "")) in ["combat", "elite", "boss"] or k >= FIGHTS.size():
			continue
		nd["enemy_ids"] = FIGHTS[k]
		nd.erase("enemy_id")
		screen._start_combat(str(id))
		k += 1
		await _shot(out_dir.path_join("ruinas_fight_%d.png" % k))
		if k < FIGHTS.size():
			screen.queue_free()
			await process_frame
			screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
			root.add_child(screen)
			await process_frame
	quit(0)
