extends SceneTree

## The Archivo Familiar's books and the Cementerio (P9-40/60/82/83) at text size 1.0 and 1.3, for review.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/archive_screenshot.gd -- <out_dir>

const CAUSES := [{"kind": "enemy", "id": "capataz_de_ceniza", "skill": "rejazo_de_ceniza"}, {"kind": "status", "id": "sangrado"}, {"kind": "colapso", "by": "segua_boss"}]

var _out: String = ""
var _scale: float = 1.0


func _initialize() -> void:
	_run.call_deferred()


func _snap(file: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%d.png" % [file, int(_scale * 10)]))


## A campaign with some history: expeditions played on paper through the real hooks.
func seed_history(gs) -> void:
	seed(7)
	gs.reset_party_from_catalog()
	gs.week = 1
	var regions: Array = ["sotanos", "sotanos", "canaverales", "bosque", "pueblo_fantasma", "ruinas_volcanicas"]
	for i in 14:
		gs.regions_cleared["sotanos"] = {"aprendiz": 1}
		gs.start_mission("res://data/regions/%s.json" % regions[i % regions.size()])
		for h in gs.party:
			h["hp"] = h["hp_max"]
		gs.mission_ledger.merge({"loot_colones": 400 + i * 37, "fights": 3 + i % 4, "elites": i % 2, "bosses": int(i % 3 != 1), "reliquias": i % 3,
			"items": {"candela_sebo": 1 + i % 3, "gallo_pinto": 2}}, true)
		if i % 4 == 2:
			gs.party[1]["dead"] = true
			gs.party[1]["death"] = CAUSES[(i / 4) % CAUSES.size()]
		gs.log_mission_end(["objective", "flee", "objective", "defeat"][i % 4])
		gs.end_mission_abandon()
		gs.end_of_expedition_week()
		while gs.party.size() < 4:
			gs.roster.append(gs.recruit_pool[0])
			gs.party.append(gs.recruit_pool.pop_front())


## Half the enemies met, some of them often.
func seed_bestiary(gs) -> void:
	var b = load("res://scripts/domain/bestiary.gd")
	var n: int = 0
	for id in gs.enemy_catalog():
		n += 1
		var e: Dictionary = gs.enemy_data(id)
		if n % 2 == 0 and not id in ["peon_penado", "segua_boss"]:
			continue
		b.note(gs.records, "seen", e, null, "bosque" if n % 3 == 0 else "sotanos")
		b.note(gs.records, "phase", e, 0)
		for s in e["skills"].slice(0, 1 + n % 4):
			b.note(gs.records, "skill", e, s["id"])
		for k in n % 10:
			b.note(gs.records, "killed", e)


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	await process_frame
	root.size = Vector2i(1280, 720)
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")
	var archive = load("res://scripts/ui/archive_card.gd")
	seed_history(gs)
	for s in [1.0, 1.3]:
		_scale = s
		st.set_value("text_scale", s)
		var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
		root.add_child(hub)
		await _snap("hub")
		var dlg = archive.open(hub, "bitacora")
		await _snap("bitacora_totales")
		dlg.find_child("ArchiveCard", true, false).show_tab("bitacora", "2")
		dlg.find_child("ArchiveCard", true, false).focus_page()
		await _snap("bitacora")
		seed_bestiary(gs)
		dlg.hide()
		dlg = archive.open(hub, "bestiario", "segua_boss")
		await _snap("bestiario_jefe")
		dlg.find_child("ArchiveCard", true, false).show_tab("bestiario", "peon_penado")
		dlg.find_child("ArchiveCard", true, false).focus_page()
		await _snap("bestiario")
		dlg.hide()
		var ach = root.get_node("Achievements")
		ach.enabled = true
		root.get_node("Records").set_record("achievements", {})
		var t0: int = Time.get_ticks_usec()
		ach.campaign_facts()
		print("campaign_facts: %d us" % (Time.get_ticks_usec() - t0))
		ach.check("fight", {"light": 0})
		await create_timer(0.6).timeout
		await _snap("logro_aviso")
		dlg = archive.open(hub, "logros", "con_la_luz_apagada")
		await _snap("logros")
		ach.enabled = false
		dlg.hide()
		hub._buildings["cementerio"].grab_focus()
		await _snap("cementerio_pueblo")
		hub.open_building("cementerio")
		await _snap("cementerio")
		hub.queue_free()
		await process_frame
		gs.start_mission("res://data/regions/sotanos.json")
		var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
		root.add_child(ex)
		await process_frame
		ex._start_combat(gs.objective_node_id)
		await create_timer(1.0).timeout
		ex._show_enemy_info(ex._combat.enemies[0])
		await _snap("pelea_panel")
		ex.queue_free()
		gs.end_mission_abandon()
	quit(0)
