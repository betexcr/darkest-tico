extends SceneTree

## Store screenshots (P8-04): 8 clean 1920×1080 pictures for the store page and the press kit.
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 \
##     -s tools/screens/store_shots.gd -- [--out docs/press/screenshots] [--only 01,05] [--seed 3]
## Settings at their defaults, no hint cards (off in -s runs), no DEV button, the same state
## every run (seed, catalog party, money). Each picture gets a <name>.metadata.json saying it
## is a game screenshot, with this tool and the commit it was taken on (`git rev-parse --short
## HEAD`, or --commit <hash>).
## Look at every picture before committing it: a fight's turn order and the map's rooms come
## from the seed, so a content change can move what a shot shows, and --only draws different
## maps than the full run (the committed set is always a full run).

const DEFAULT_OUT := "res://docs/press/screenshots"
const SIZE := Vector2i(1920, 1080)
## Frames a screen gets to settle (layout, deferred fits, fade-ins) before its picture.
const SETTLE := 14
## Frames to wait for a hero's turn in a fight.
const TURN_FRAMES := 2400

var _out: String = ""
var _only: Array = []
var _commit: String = ""
var _gs
var _se
var _count: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, fallback: String = "") -> String:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = a.find(name)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else fallback


func _settle(frames: int = SETTLE) -> void:
	for i in frames:
		await process_frame


func _want(name: String) -> bool:
	return _only.is_empty() or _only.any(func(o): return name.begins_with(str(o)))


func _shot(name: String, what: String) -> void:
	await _settle()
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	if img.get_size() != SIZE:
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	img.save_png(_out.path_join(name + ".png"))
	var meta := {
		"kind": "game_screenshot",
		"note": "In-game screenshot, not Stable Diffusion art. Retake it with the tool below.",
		"shows": what,
		"tool": "tools/screens/store_shots.gd",
		"command": "xvfb-run -a -s \"-screen 0 1920x1080x24\" godot --path . --rendering-driver opengl3 -s tools/screens/store_shots.gd",
		"commit": _commit,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "")),
		"size": [SIZE.x, SIZE.y],
	}
	var f := FileAccess.open(_out.path_join(name + ".metadata.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "  ") + "\n")
	f.close()
	_count += 1
	print("  %s  %s" % [name, what])


func _close_windows(n: Node) -> void:
	for c in n.get_children():
		if c is Window and c.visible:
			c.hide()
			if is_instance_valid(c):
				c.queue_free()
		elif not (c is Window):
			_close_windows(c)
	await _settle(3)


## The DEV button only exists in debug builds; a store shot must not show it.
func _hide_dev(n: Node) -> void:
	for c in n.get_children():
		if c is Button and c.text == "DEV":  # notr
			c.visible = false
		else:
			_hide_dev(c)


func _run() -> void:
	await process_frame
	root.size = SIZE
	seed(int(_arg("--seed", "3")))
	_out = ProjectSettings.globalize_path(_arg("--out", DEFAULT_OUT))
	_only = Array(_arg("--only").split(",", false))
	_commit = _arg("--commit", "")
	if _commit == "":
		var out: Array = []
		if OS.execute("git", ["rev-parse", "--short", "HEAD"], out) == 0 and not out.is_empty():
			_commit = str(out[0]).strip_edges()
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = root.get_node("GameState")
	_se = load("res://scripts/domain/status_effects.gd")
	root.get_node("Settings").reset_to_defaults()
	_gs.recruit_pool = []
	_gs.graveyard = []
	_gs.reset_party_from_catalog()
	_gs.reset_inventory_to_starter()
	_gs.colones = 3850
	_gs.reliquias = 5
	_gs.week = 6
	_gs.active_event_id = ""
	_gs.event_seen = true
	_gs.refresh_recruits()
	_gs.refresh_taller()
	_gs.refresh_feria()
	# A campaign some weeks in: a couple of regions behind them, seasoned heroes with gear (no
	# "not enough resolve" lines in the log, no stress from them).
	for r in ["sotanos", "bosque"]:
		_gs.record_region_clear(r, "aprendiz")
	# Pieces whose icons read as objects at store size.
	var gear: Array = [
		["machete_bendito", "delantal_de_herreria", "panuelo_de_la_abuela", "botas_de_hule"],
		["garrocha_de_sabanero", "coraza_de_comal", "colmillo_de_cadejo", ""],
		["bordon_de_peregrino", "", "bolsita_de_ruda", "ojo_de_venado"],
		["", "coraza_de_carreta", "reloj_del_abuelo", ""],
	]
	for i in _gs.party.size():
		var h: Dictionary = _gs.party[i]
		for id in (gear[i] if i < gear.size() else []):
			if str(id) != "":
				_gs.add_item(str(id), 1)
				_gs.equip(h, str(id))
	print("Store shots → %s" % _out)
	if _want("01") or _want("02") or _want("07"):
		await _hub()
	if _want("03") or _want("04"):
		await _expedition()
	if _want("06"):
		await _curio()
	if _want("05"):
		await _boss()
	if _want("08"):
		await _porton()
	print("store_shots: %d pictures in %s" % [_count, _out])
	quit(0)


## Full health, no stress, no statuses or Quebrantos: every scene starts from the same party,
## at the lowest resolve the region's expedition asks for (no refusals, no underlevel stress).
func _fresh_party(region_path: String) -> void:
	_gs.selected_mission_region_path = region_path
	var diff: Dictionary = _gs.selected_expedition("", region_path)
	var rs = load("res://scripts/domain/resolve_system.gd")
	for h in _gs.party:
		var lvl: int = int(diff.get("min_level", 0))
		h["resolve_level"] = lvl
		h["resolve_xp"] = rs.xp_for_level(lvl)
		_gs.recompute_stats(h)
		h["hp"] = int(h["hp_max"])
		h["stress"] = 0
		h["dead"] = false
		h["affliction_id"] = ""
		h["virtud_id"] = ""
		_se.clear(h)


func _hub() -> void:
	_fresh_party("res://data/regions/bosque.json")
	_gs.party[1]["hp"] = int(_gs.party[1]["hp_max"]) - 9
	_gs.party[2]["stress"] = 38
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	_hide_dev(hub)
	await _close_windows(hub)
	if _want("01"):
		await _shot("01-town", "The town (hacienda hub) with every building")
	if _want("02"):
		hub._show_hero_sheet(_gs.party[0])
		await _shot("02-hero-sheet", "A hero's sheet: stats, skills, equipment, quirks")
		await _close_windows(hub)
	if _want("07"):
		if not _gs.feria_stock.any(func(i): return _gs.is_cursed(str(i))):
			_gs.feria_stock.append("diente_de_la_segua")
		hub._selected = _gs.roster[0]
		hub.open_building("feria")
		hub._equip_open = true
		hub._refresh()
		hub._refresh_who()
		await _shot("07-feria", "The Feria Nocturna's stall of accessories (a cursed trinket on top)")
		hub.close_building()
	hub.queue_free()
	await _settle(2)


func _wait_turn(ex) -> void:
	for i in TURN_FRAMES:
		await process_frame
		if ex._combat != null and not ex._combat.active_hero().is_empty():
			return


func _expedition() -> void:
	_fresh_party("res://data/regions/bosque.json")
	_gs.start_mission("res://data/regions/bosque.json")
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _settle()
	if _want("03"):
		# A few rooms walked and the rest scouted, so the map shows the region's shape.
		for id in _gs.mission_nodes_index:
			if not _gs.scouted_node_ids.has(str(id)):
				_gs.scouted_node_ids.append(str(id))
		ex._refresh_all()
		ex._show_page(false)
		await _shot("03-map", "The expedition map with its rooms scouted (Bosque Nuboso Maldito)")
	if _want("04"):
		ex._start_combat(_biggest_fight())
		await _wait_turn(ex)
		_statuses(ex)
		await _shot("04-fight", "A fight on a hero's turn, statuses on both sides")
	ex.queue_free()
	await _settle(2)
	_gs.end_mission_abandon()


## The non-boss fight room with the most enemies (a full squad reads better than one cat).
func _biggest_fight() -> String:
	var best: String = ""
	var most: int = -1
	for id in _gs.mission_nodes_index:
		var nd: Dictionary = _gs.mission_nodes_index[id]
		if str(nd.get("type", "")) != "combat" or bool(nd.get("is_boss", false)):
			continue
		_gs.build_combat_context_for_node(str(id))
		var n: int = (_gs.combat_context.get("enemies", []) as Array).size()
		if n > most:
			most = n
			best = str(id)
	return best


func _curio() -> void:
	_fresh_party("res://data/regions/pueblo_fantasma.json")
	_gs.start_mission("res://data/regions/pueblo_fantasma.json")
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _settle()
	for id in _gs.mission_nodes_index:
		var nd: Dictionary = _gs.mission_nodes_index[id]
		if str(nd.get("type", "")) == "curio" and str(nd.get("curio_id", "")) != "":
			_gs.current_node_id = str(id)
			break
	ex._refresh_all()
	ex._open_curio()
	await _shot("06-curio", "A curio and its choices (Pueblo Fantasma)")
	ex.queue_free()
	await _settle(2)
	_gs.end_mission_abandon()


## Bleeding, a buff and a mark on the heroes; poison and a debuff on the enemies.
func _statuses(ex) -> void:
	if ex._combat == null:
		return
	var heroes: Array = _gs.party.filter(func(h): return not h.get("dead", false))
	if heroes.size() >= 3:
		_se.apply(heroes[1], "sangrado", 3, 2, {"ignore_resist": true})
		_se.apply(heroes[0], "chiva", 3, 0, {"mods": {"dmg_pct": 15}})
		_se.apply(heroes[2], "fichado", 3, 0, {"ignore_resist": true})
		heroes[1]["hp"] = maxi(1, int(int(heroes[1]["hp_max"]) * 0.55))
		heroes[2]["stress"] = 47
	var en: Array = ex._combat.enemies
	if en.size() >= 1:
		_se.apply(en[0], "veneno", 3, 2, {"ignore_resist": true})
	if en.size() >= 2:
		_se.apply(en[1], "salado", 3, 0, {"mods": {"accuracy": -6, "dmg_pct": -20}, "ignore_resist": true})
	ex._refresh_all()


func _boss() -> void:
	_fresh_party("res://data/regions/pueblo_fantasma.json")
	_gs.start_mission("res://data/regions/pueblo_fantasma.json")
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _settle()
	for id in _gs.mission_nodes_index:
		if bool(_gs.mission_nodes_index[id].get("is_boss", false)):
			ex._start_combat(str(id))
			break
	await _wait_turn(ex)
	await _shot("05-boss", "A region boss fight (Pueblo Fantasma)")
	ex.queue_free()
	await _settle(2)
	_gs.end_mission_abandon()


func _porton() -> void:
	_fresh_party("res://data/regions/porton.json")
	for r in ["canaverales", "pueblo_fantasma", "ruinas_volcanicas"]:
		_gs.record_region_clear(r, "veterano")
	_gs.start_mission("res://data/regions/porton.json")
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _settle()
	ex._start_combat(_biggest_fight())
	await _wait_turn(ex)
	await _shot("08-porton", "The final arc: a fight at the Portón")
	ex.queue_free()
	await _settle(2)
	_gs.end_mission_abandon()
