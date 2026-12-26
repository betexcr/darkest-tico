extends SceneTree

## Expedition systems outside combat: shared hero damage (P1-16), Luz tiers (P1-17), travel
## hunger (P1-18), traps (P2-01), curio outcomes and camp fixes (P2-09), Sótanos room events (P2-02).
##   godot --headless --path . -s tests/test_expedition_systems.gd

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


## The picture on the event panel ("" = none).
func _event_art(screen) -> String:
	var frame: Node = screen._event_row.get_node_or_null("EventPicture")
	return "" if frame == null else str(frame.get_node("Picture").texture.resource_path)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	load("res://scripts/domain/balance.gd").override("arenas.chance", 0.0)  # P9-22 has its own test
	gs.start_mission()
	_test_hero_damage(gs)
	_test_light(gs)
	_test_hunger(gs)
	await _test_traps(gs)
	await _test_curios(gs)
	await _test_room_events(gs)
	_test_items(gs)
	_test_option_variety(gs)
	load("res://scripts/domain/balance.gd").reset()
	load("res://scripts/domain/balance.gd").override("arenas.chance", 0.0)
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


## Stand-in for BattleUnit (the combat controller in instant mode, as in tools/sim_combat.gd).
class StubUnit extends RefCounted:
	const COLOR_STRESS := Color.WHITE
	var data: Dictionary

	func _init(d: Dictionary) -> void:
		data = d

	func play_action(_k: String = "") -> void:
		pass

	func play_hurt(_a: int = 0, _c: bool = false) -> void:
		pass

	func play_death(_a: int = 0, _c: bool = false) -> void:
		pass

	func play_heal(_a: int = 0, _s: int = 0) -> void:
		pass

	func float_text(_t: String = "", _c: Color = Color.WHITE) -> void:
		pass

	func refresh() -> void:
		pass

	func set_active(_on: bool = false) -> void:
		pass

	func set_targeted(_on: bool = false) -> void:
		pass

	func is_dead() -> bool:
		return bool(data.get("dead", false))

	func get_parent():
		return null


func _hero(hp: int = 10) -> Dictionary:
	return {"name": "Prueba", "hp": hp, "hp_max": 20, "stress": 0}


func _test_hero_damage(gs) -> void:
	print("Hero damage outside combat (P1-16)")
	var hd = load("res://scripts/domain/hero_damage.gd")
	var h := _hero(10)
	hd.take(h, 4)
	_check(int(h["hp"]) == 6 and not h.get("al_borde", false), "damage below the PV left just subtracts")
	var logs: PackedStringArray = hd.take(h, 9)
	_check(int(h["hp"]) == 0 and bool(h.get("al_borde", false)) and not h.get("dead", false), "dropping to 0 PV makes the hero Al Borde")
	_check(logs.size() == 1 and logs[0].contains("Al Borde"), "…and says so")
	# A hit while Al Borde rolls Golpe de gracia; with no resist the hero dies.
	h["status_resist"] = {"golpe_de_gracia": 0}
	hd.take(h, 1)
	_check(bool(h.get("dead", false)) and int(h.get("borde_checks", 0)) == 1, "a hit while Al Borde rolls Golpe de gracia (0%: dies)")
	var safe := _hero(3)
	hd.take(safe, 50, false)
	_check(int(safe["hp"]) == 1 and not safe.get("al_borde", false), "can_kill = false floors at 1 PV")

	# Curio damage goes through the same rule.
	var v: Dictionary = gs.party[0]
	for other in gs.party.slice(1):
		other["dead"] = true
	v["hp"] = 2
	gs.apply_event_outcome({"damage_random": 6})
	_check(int(v["hp"]) == 0 and bool(v.get("al_borde", false)), "curio damage to 0 PV makes the hero Al Borde")
	for other in gs.party:
		other["dead"] = false
		other["al_borde"] = false
		other["hp"] = other["hp_max"]


func _test_light(gs) -> void:
	print("Luz tiers (P1-17)")
	var ls = load("res://scripts/domain/light_system.gd")
	var bal = load("res://scripts/domain/balance.gd")
	var names: Array = [100, 76, 75, 51, 50, 26, 25, 1, 0].map(func(l): return str(ls.tier(l)["id"]))
	_check(names == ["radiante", "radiante", "tenue", "tenue", "penumbra", "penumbra", "oscuro", "oscuro", "negro"], "tier boundaries 76/51/26/1/0: %s" % [names])
	_check(not ls.is_low(51) and ls.is_low(50) and ls.is_low(0), "Penumbra and darker count as low light")

	# Loot: the tier's bonus multiplies the room reward.
	gs.mission_event = {}
	gs.mission_light = 100
	var bright: float = gs.loot_mult()
	gs.mission_light = 0
	var dark: float = gs.loot_mult()
	_check(is_equal_approx(bright, 1.0) and is_equal_approx(dark, 1.0 + ls.val(0, "loot_pct") / 100.0), "loot x%.2f at Radiante, x%.2f at Negro" % [bright, dark])

	# Combat: hero stress taken grows in the dark (_stress_after_mods reads the live Luz).
	var cc = load("res://scripts/combat/combat_controller.gd").new()
	var h := _hero(10)
	gs.mission_light = 100
	var s_bright: int = cc._stress_after_mods(h, 10)
	gs.mission_light = 0
	var s_dark: int = cc._stress_after_mods(h, 10)
	_check(s_bright == 10 and s_dark == int(round(10 * (1.0 + ls.val(0, "stress_pct") / 100.0))), "stress 10 -> %d at Radiante, %d at Negro" % [s_bright, s_dark])
	cc.free()

	# Surprise: forced through the tier numbers.
	bal.override("light.tiers", [
		{"id": "a", "name": "A", "min": 50, "hero_accuracy": 0, "enemy_dmg_pct": 0, "enemy_crit": 0, "stress_pct": 0, "loot_pct": 0, "party_surprised_pct": 0, "enemies_surprised_pct": 100, "trap_pct": 0, "move_stress": 0, "move_stress_all": false, "low": false},
		{"id": "b", "name": "B", "min": 0, "hero_accuracy": 0, "enemy_dmg_pct": 0, "enemy_crit": 0, "stress_pct": 0, "loot_pct": 0, "party_surprised_pct": 100, "enemies_surprised_pct": 0, "trap_pct": 0, "move_stress": 4, "move_stress_all": true, "low": true}])
	_check(ls.roll_surprise(80) == "enemies" and ls.roll_surprise(10) == "party", "surprise rolls follow the tier (100% enemies / 100% party)")
	# Walking in the dark: move_stress to everyone in the all-tier.
	var start_id: String = gs.current_node_id
	var nb: Array = gs.mission_neighbors()
	gs.mission_light = 10
	for p in gs.party:
		p["stress"] = 0
	gs.move_to_node(str(nb[0]))
	_check(gs.party.all(func(p): return int(p["stress"]) == 4), "each move in the darkest tier: +4 stress to every hero")
	gs.mission_light = 90
	var lux0: int = gs.mission_light
	gs.move_to_node(start_id)
	_check(gs.mission_light == lux0 - int(gs.mission_params["light_decay"]) and gs.party.all(func(p): return int(p["stress"]) == 4), "a bright move only costs Luz (%d per move)" % int(gs.mission_params["light_decay"]))
	bal.reset()
	bal.override("arenas.chance", 0.0)
	for p in gs.party:
		p["stress"] = 0
	# Apagar la candela.
	gs.mission_light = 60
	var lost: int = gs.snuff_light()
	_check(lost == bal.int_of("light.snuff") and gs.mission_light == 60 - lost, "Apagar la candela: -%d Luz" % lost)
	gs.mission_light = 10
	_check(gs.snuff_light() == 10 and gs.mission_light == 0, "…never below 0")
	# Camp: ambush in low light, exhausted party, Luz resets to light_max.
	var camp = load("res://scripts/domain/camping_system.gd")
	var calm: Array = [{"stress": 10}, {"stress": 20}]
	var tired: Array = [{"stress": 60}, {"stress": 50}]
	_check(camp.ambush_chance(100, false, calm) == 12 and camp.ambush_chance(30, false, calm) == 18, "ambush 12% bright / 18% at Penumbra")
	_check(camp.ambush_chance(100, false, tired) == 16 and camp.ambush_chance(100, true, tired) == 0, "exhausted party (avg stress 50+) +4%; a watch still makes it 0")
	gs.mission_light = 100


func _test_hunger(gs) -> void:
	print("Travel hunger (P1-18)")
	var bal = load("res://scripts/domain/balance.gd")
	var every: int = bal.int_of("hunger.every_moves")
	gs.mission_light = 100
	gs.moves_since_meal = 0
	var a: String = gs.current_node_id
	var b: String = str(gs.mission_neighbors()[0])
	for k in every - 1:
		gs.move_to_node(b if k % 2 == 0 else a)
	_check(not gs.hunger_due(), "not hungry after %d moves" % (every - 1))
	gs.move_to_node(b if gs.current_node_id == a else a)
	_check(gs.hunger_due(), "hungry after %d moves" % every)

	for p in gs.party:
		p["hp"] = p["hp_max"]
		p["stress"] = 0
	gs.inventory.clear()
	gs.add_item("gallo_pinto", 6)
	gs.travel_meal(4)
	_check(gs.item_count("gallo_pinto") == 2 and not gs.hunger_due(), "everyone eats: 4 gallo pinto, count reset")
	_check(gs.party.all(func(p): return int(p["hp"]) == int(p["hp_max"]) and int(p["stress"]) == 0), "…and nobody suffers")

	# Short of food: the most hurt eat first; the rest lose PV (never below 1) and gain stress.
	gs.party[2]["hp"] = 1
	gs.travel_meal(2)
	var hungry: Array = gs.party.filter(func(p): return int(p["stress"]) == bal.int_of("hunger.stress"))
	_check(gs.item_count("gallo_pinto") == 0 and hungry.size() == 2, "2 gallo pinto for 4 heroes: 2 go hungry (+%d stress)" % bal.int_of("hunger.stress"))
	_check(int(gs.party[2]["stress"]) == 0 and int(gs.party[2]["hp"]) == 1, "the most hurt hero eats first")
	var h0: Dictionary = hungry[0]
	_check(int(h0["hp"]) == int(h0["hp_max"]) - int(round(int(h0["hp_max"]) * bal.int_of("hunger.hp_pct") / 100.0)), "hunger costs %d%% of max PV" % bal.int_of("hunger.hp_pct"))
	var weak := {"name": "Débil", "hp": 1, "hp_max": 30, "stress": 0}
	load("res://scripts/domain/camping_system.gd").travel_meal([weak], 0)
	_check(int(weak["hp"]) == 1 and not weak.get("al_borde", false), "hunger never drops a hero below 1 PV")
	gs.travel_meal(4)
	_check(gs.item_count("gallo_pinto") == 0, "with no food nobody eats (nothing goes negative)")

	# Provisions: the region's recommended list against the alforja.
	gs.inventory.clear()
	gs.add_item("gallo_pinto", 3)
	var miss: Array = gs.missing_provisions()
	var gp: Array = miss.filter(func(m): return m["id"] == "gallo_pinto")
	_check(not gp.is_empty() and int(gp[0]["missing"]) == 7 and int(gp[0]["price"]) == 7 * gs.item_price("gallo_pinto"), "provisions: 7 gallo pinto missing of 10 (%d ₡)" % (int(gp[0]["price"]) if not gp.is_empty() else -1))
	gs.colones = 100000
	gs.buy_missing_provisions()
	_check(gs.missing_provisions().is_empty() and gs.item_count("gallo_pinto") == 10, "buying what is missing fills the short kit")
	# P5-02e: the full-exploration kit asks for more.
	var miss_full: Array = gs.missing_provisions("", "full").filter(func(m): return m["id"] == "gallo_pinto")
	_check(not miss_full.is_empty() and int(miss_full[0]["missing"]) == 6, "full kit: 6 more gallo pinto on top of the short kit's 10")
	gs.buy_missing_provisions("", "full")
	_check(gs.missing_provisions("", "full").is_empty() and gs.missing_provisions("", "short").is_empty() and gs.item_count("gallo_pinto") == 16, "buying the full kit covers both (16 gallo pinto)")
	_check(gs.missing_provisions("", "nope").is_empty(), "an unknown kit asks for nothing")
	# P6-52: the provisions card warns when the kit doesn't fit in the alforja.
	gs.inventory.clear()
	_check(gs.provisions_slots_short("", "full") == 0, "an empty alforja takes the whole kit")
	while gs.inventory.size() < gs.inventory_slots() - 1:
		gs.inventory.append({"id": "venda_manta", "qty": 1})
	_check(gs.provisions_slots_short("", "full") > 0, "one free slot can't hold the full kit (%d slots short)" % gs.provisions_slots_short("", "full"))
	gs.inventory.clear()
	for p in gs.party:
		p["hp"] = p["hp_max"]
		p["stress"] = 0
	gs.moves_since_meal = 0


func _test_traps(gs) -> void:
	print("Traps (P2-01)")
	var tr = load("res://scripts/domain/trap_rules.gd")
	var ls = load("res://scripts/domain/light_system.gd")
	var se = load("res://scripts/domain/status_effects.gd")
	var trap: Dictionary = tr.get_trap("alambre_de_pua")
	_check(not trap.is_empty(), "alambre_de_pua is in traps.json")
	var best: int = 0
	for h in gs.party:
		best = maxi(best, se.resist_value(h, "trampa"))
	var bright: int = tr.disarm_chance(trap, gs.party, 100)
	var dark: int = tr.disarm_chance(trap, gs.party, 0)
	_check(bright == clampi(best + ls.val(100, "trap_pct") - int(trap["difficulty"]), tr.num("disarm_min"), tr.num("disarm_max")), "disarm = best trampa %d + Luz %+d - difficulty %d -> %d%%" % [best, ls.val(100, "trap_pct"), int(trap["difficulty"]), bright])
	_check(dark < bright, "darker is harder to disarm (%d%% at Negro)" % dark)
	_check(tr.disarm_chance({"difficulty": -999}, gs.party, 100) == tr.num("disarm_max") and tr.disarm_chance({"difficulty": 999}, gs.party, 0) == tr.num("disarm_min"), "disarm chance is clamped")

	# Springing: alambre bleeds the hero it cuts; piso hundido roots them (resists off).
	var resists: Array = gs.party.map(func(p): return p.get("status_resist", {}))
	for p in gs.party:
		p["hp"] = p["hp_max"]
		p["status_resist"] = {}
		se.clear(p)
	gs.apply_event_outcome(trap["effects"])
	var cut: Array = gs.party.filter(func(p): return int(p["hp"]) < int(p["hp_max"]))
	_check(cut.size() == 1 and se.has(cut[0], "sangrado"), "Alambre de púas: one hero loses PV and bleeds")
	for p in gs.party:
		p["hp"] = p["hp_max"]
		se.clear(p)
	gs.apply_event_outcome(tr.get_trap("piso_hundido")["effects"])
	_check(gs.party.filter(func(p): return se.has(p, "amarrado")).size() == 1, "Piso hundido: one hero is Amarrado")
	for k in gs.party.size():
		gs.party[k]["hp"] = gs.party[k]["hp_max"]
		gs.party[k]["status_resist"] = resists[k]
		se.clear(gs.party[k])

	# The generator gives trap rooms a trap_id (try seeds until a map has a trap room).
	var mg = load("res://scripts/domain/map_generator.gd")
	var region: Dictionary = load("res://scripts/domain/expedition_loader.gd").load_region("res://data/regions/sotanos.json")
	var gen_trap: Dictionary = {}
	for sd in 40:
		for n in mg.generate(region, sd)["nodes"]:
			if str(n.get("type", "")) == "trap":
				gen_trap = n
		if not gen_trap.is_empty():
			break
	_check(not gen_trap.is_empty() and region["generator"]["traps"].has(str(gen_trap.get("trap_id", ""))), "generated trap rooms carry a trap_id from the region list (%s)" % gen_trap.get("trap_id", "?"))
	# The real trap event: "Pasar con cuidado" costs Luz (trigger chance forced to 0).
	var trap_id: String = "sim_trap"
	gs.mission_nodes_index[trap_id] = {"id": trap_id, "type": "trap", "trap_id": "vigas_inestables", "label": "Vigas inestables"}
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	gs.current_node_id = trap_id
	gs.mission_light = 100
	var saved: int = tr.data()["careful_trigger_pct"]
	tr.data()["careful_trigger_pct"] = 0
	screen._open_trap()
	var buttons: Array = screen._event_actions.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion())
	_check(buttons.size() == 2 and str(buttons[0].text).begins_with("Desarmar") and str(buttons[1].text).begins_with("Pasar con cuidado"), "trap event offers Desarmar and Pasar con cuidado")
	buttons[1].pressed.emit()
	_check(gs.mission_light == 100 - tr.num("careful_light") and gs.is_node_cleared(trap_id), "Pasar con cuidado: -%d Luz, room cleared" % tr.num("careful_light"))
	tr.data()["careful_trigger_pct"] = saved
	gs.mission_nodes_index.erase(trap_id)
	screen.queue_free()
	await process_frame
	gs.mission_light = 100


func _test_curios(gs) -> void:
	print("Curios per doc 07 (P2-09)")
	var se = load("res://scripts/domain/status_effects.gd")
	var camp = load("res://scripts/domain/camping_system.gd")
	var altar: Dictionary = gs.get_curio("altar_roto")
	var curse: Dictionary = altar["blind"].filter(func(o): return o.has("debuff"))[0]
	for p in gs.party:
		p["camp_buffs"] = []
		p["stress"] = 0
	var acc0: int = se.stat(gs.party[0], "accuracy")
	gs.apply_event_outcome(curse)
	_check(gs.party.all(func(p): return p["camp_buffs"].size() == 1 and str(p["camp_buffs"][0]["name"]) == "Maldición del altar"), "Altar roto (blind): the whole party is cursed")
	_check(se.stat(gs.party[0], "accuracy") == acc0 - 5 and str(gs.party[0]["camp_buffs"][0]["from"]) == "lugar extraño", "the curse counts in combat stats (-5 precisión) and says where it came from")
	_check(camp.is_debuff(gs.party[0]["camp_buffs"][0]["mods"]) and not camp.is_debuff({"stress_pct": -10}), "a curse is shown as a debuff; less stress taken is a buff")
	for k in 3:
		for p in gs.party:
			camp.tick_fight(p)
	_check(gs.party.all(func(p): return p["camp_buffs"].is_empty()), "the curse wears off after 3 fights")

	var fever: Dictionary = gs.get_curio("arbol_amarillo")["blind"].filter(func(o): return o.has("debuff"))[0]
	gs.apply_event_outcome(fever)
	_check(gs.party.filter(func(p): return not p["camp_buffs"].is_empty()).size() == 1, "Árbol amarillo (blind): one hero gets Fiebre")
	for p in gs.party:
		p["camp_buffs"] = []
		p["hp"] = p["hp_max"]
		p["status_resist"] = {}
	var pozo: Dictionary = gs.get_curio("pozo_seco")["blind"].filter(func(o): return o.has("applies"))[0]
	gs.apply_event_outcome(pozo)
	var fell: Array = gs.party.filter(func(p): return int(p["hp"]) < int(p["hp_max"]))
	_check(fell.size() == 1 and se.has(fell[0], "susto"), "Pozo seco (blind): the one who falls gets Susto")
	gs.reset_party_from_catalog()
	gs.start_mission()

	# Ambush outcomes (caja, radio) start a fight in which the enemies act first.
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	gs.mission_nodes_index["sim_curio"] = {"id": "sim_curio", "type": "curio", "curio_id": "caja_abuelo", "label": "Caja del abuelo"}
	gs.current_node_id = "sim_curio"
	var caja_bad: Dictionary = gs.get_curio("caja_abuelo")["blind"].filter(func(o): return o.has("ambush"))[0]
	screen._apply_outcome(str(caja_bad["text"]), caja_bad)
	var n: int = gs.combat_context.get("enemies", []).size()
	# 1-2 monsters rolled; a Rata de troje brings its pair (P2-04 pack), so up to 3.
	var rats: int = gs.combat_context.get("enemies", []).filter(func(e): return str(e.get("id", "")) == "rata_de_troje").size()
	var rolled: int = n - maxi(rats - 1, 0)
	_check(int(screen._mode) == 2 and bool(gs.combat_context.get("is_ambush", false)) and rolled >= 1 and rolled <= 2, "Caja del abuelo (blind): an ambush of %d enemies (%d rolled), enemies first" % [n, rolled])
	_check(screen._combat.is_ambush, "the fight opens as an ambush")
	screen.queue_free()
	for i in 5:
		await process_frame
	gs.mission_nodes_index.erase("sim_curio")


func _test_room_events(gs) -> void:
	print("Sótanos room events (P2-02)")
	gs.reset_party_from_catalog()
	gs.start_mission()
	var gen: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/regions/sotanos.json"))["generator"]
	var trap_rules = load("res://scripts/domain/trap_rules.gd")
	_check(gen["curios"].size() + gen["traps"].size() >= 30, "Sótanos has %d room events (≥ 30)" % (gen["curios"].size() + gen["traps"].size()))
	# Every outcome of every Sótanos event applies cleanly (ambushes are started by the screen).
	var outcomes: Array = []
	for cid in gen["curios"]:
		var c: Dictionary = gs.get_curio(str(cid))
		outcomes.append_array(c.get("key_outcomes", []))
		outcomes.append_array(c.get("blind", []))
		for ch in c.get("choices", []):
			outcomes.append_array(ch["outcomes"])
	for tid in gen["traps"]:
		outcomes.append(trap_rules.get_trap(str(tid))["effects"])
	var ok: bool = true
	for o in outcomes:
		for p in gs.party:
			p["hp"] = p["hp_max"]
			p["dead"] = false
			p["al_borde"] = false
			p["stress"] = 0
		gs.inventory.clear()
		gs.apply_event_outcome(o)
		ok = ok and gs.living_party_count() == gs.party.size()
	_check(ok and outcomes.size() > 60, "all %d Sótanos event outcomes apply without killing a fresh party" % outcomes.size())

	# New outcome keys.
	gs.mission_light = 50
	gs.apply_event_outcome({"light": -70})
	_check(gs.mission_light == 0, "light: Luz never drops below 0")
	gs.apply_event_outcome({"light": 500})
	_check(gs.mission_light == gs.light_max(), "light: Luz never goes over the maximum")
	for p in gs.party:
		p["stress"] = 0
	gs.apply_event_outcome({"stress_random": 9})
	_check(gs.party.filter(func(p): return int(p["stress"]) == 9).size() == 1, "stress_random hits one hero")

	# Choice events: item and colones costs, no "Dejarlo".
	var caminante: Dictionary = gs.get_curio("caminante_perdido")
	gs.inventory.clear()
	var opts: Array = gs.curio_options(caminante)
	_check(opts.size() == 3 and not opts[0]["enabled"] and opts[1]["enabled"], "Caminante perdido: feeding him needs gallo pinto")
	_check(not gs.curio_can_leave(caminante) and gs.curio_can_leave(gs.get_curio("altar_roto")), "choice events offer their own way out (no Dejarlo)")
	gs.add_item("gallo_pinto", 2)
	opts = gs.curio_options(caminante)
	var got: Dictionary = gs.pick_curio_option(opts[0])
	_check(opts[0]["enabled"] and gs.item_count("gallo_pinto") == 1 and str(got.get("text", "")) != "", "feeding him spends one gallo pinto")
	var mercado: Dictionary = gs.get_curio("mercado_clandestino")
	gs.colones = 100
	_check(not gs.curio_options(mercado)[0]["enabled"], "Mercado clandestino: buying needs 300 ₡")
	gs.colones = 1000
	gs.pick_curio_option(gs.curio_options(mercado)[0])
	_check(gs.colones == 700, "buying costs 300 ₡")
	# Key item option only when carried; plain curios are examined.
	gs.inventory.clear()
	var nicho: Dictionary = gs.get_curio("nicho_de_santos")
	_check(gs.curio_options(nicho).map(func(o): return o["label"]) == ["Examinar"], "no candle: only Examinar")
	gs.add_item("candela_sebo", 1)
	opts = gs.curio_options(nicho)
	_check(opts.size() == 2 and str(opts[0]["label"]).begins_with("Usar"), "with a candle: Usar first")
	got = gs.pick_curio_option(opts[0])
	# Either key outcome (P3-16 made it weighted: -12 with a Reliquia 75%, -4 25%).
	_check(gs.item_count("candela_sebo") == 0 and int(got.get("stress_party", 0)) in [-12, -4], "the key item is spent for its outcome")

	# P2-10: conditions. The Mercado only right after a won fight; the Visión only in low Luz.
	var mid: String = "sim_cond"
	gs.mission_nodes_index[mid] = {"id": mid, "type": "curio", "curio_id": "mercado_clandestino", "label": "Mercado clandestino"}
	gs.current_node_id = mid
	gs.note_fight_won()
	gs.rooms_since_fight += 1
	var rc: Dictionary = gs.room_curio()
	_check(str(rc["curio"]["id"]) == "mercado_clandestino" and str(rc["note"]) == "", "Mercado: there in the room right after a fight")
	gs.rooms_since_fight = 3
	rc = gs.room_curio()
	_check(str(rc["curio"]["id"]) == "carreta_pintada" and str(rc["note"]) != "" and str(gs.mission_nodes_index[mid]["label"]) == "Carreta pintada", "Mercado later on: the room becomes its fallback (Carreta pintada) for good")
	gs.mission_nodes_index[mid] = {"id": mid, "type": "curio", "curio_id": "vision_del_abuelo", "label": "Visión del abuelo"}
	gs.mission_light = 30
	_check(str(gs.room_curio()["curio"]["id"]) == "vision_del_abuelo", "Visión del abuelo: there at Luz 30")
	gs.mission_light = 90
	_check(str(gs.room_curio()["curio"]["id"]) == "retrato_del_abuelo", "Visión at Luz 90: only the Retrato del abuelo")
	gs.mission_light = 100
	_check(gs.curio_ready(gs.get_curio("caminante_perdido")), "events without requires are always there")
	gs.mission_nodes_index.erase(mid)

	# The screen shows the choices and no Dejarlo.
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	gs.mission_nodes_index["sim_choice"] = {"id": "sim_choice", "type": "curio", "curio_id": "mesa_de_domino", "label": "Mesa de dominó"}
	gs.current_node_id = "sim_choice"
	screen._open_curio()
	var labels: Array = screen._event_actions.get_children().filter(func(b): return not b.is_queued_for_deletion()).map(func(b): return str(b.text))
	_check(labels == ["Sentarse a jugar", "Dejar la partida"], "the screen lists the choices (%s)" % str(labels))
	# P8-15: the art of a curio or a trap stands beside the text; an event without art shows none.
	var art: String = gs.curio_image_path(gs.get_curio("mesa_de_domino"))
	_check(art == "res://assets/curios/mesa_de_domino.png" and _event_art(screen) == (art if ResourceLoader.exists(art) else ""), "a curio opens with its picture")
	gs.mission_nodes_index["sim_choice"] = {"id": "sim_choice", "type": "trap", "trap_id": "cepo_oxidado", "label": "Cepo oxidado"}
	screen._open_trap()
	art = "res://assets/traps/cepo_oxidado.png"
	_check(_event_art(screen) == (art if ResourceLoader.exists(art) else ""), "a trap opens with its picture")
	art = "res://assets/events/forastero.png"
	screen._open_event("Prueba", "Con dibujo.", art)
	screen._open_event("Prueba", "Con dibujo.", art)
	_check(_event_art(screen) == art and screen._event_row.get_child_count() == 2, "one picture, left of the text")
	screen._open_event("Prueba", "Sin dibujo.")
	var plain: float = screen._event_panel.offset_left
	_check(_event_art(screen) == "" and is_equal_approx(plain, -260.0), "the next event without one goes back to the plain panel")
	screen._open_event("Prueba", "Archivo que no existe.", "res://assets/curios/no_existe.png")
	_check(_event_art(screen) == "" and is_equal_approx(screen._event_panel.offset_left, plain), "a missing file leaves the text only")
	screen.queue_free()
	for i in 5:
		await process_frame
	gs.mission_nodes_index.erase("sim_choice")


func _test_items(gs) -> void:
	print("Items (P2-09)")
	gs.reset_party_from_catalog()
	gs.start_mission()
	gs.inventory.clear()
	gs.add_item("bombeta", 1)
	var se = load("res://scripts/domain/status_effects.gd")
	var cc = load("res://scripts/combat/combat_controller.gd").new()
	cc.instant = true
	root.add_child(cc)
	var foe := {"id": "x", "name": "Bicho", "hp": 30, "hp_max": 30, "speed": -50, "dodge": 0, "accuracy": 0, "ranks": [1, 2, 3, 4],
		"skills": [{"name": "Nada", "basic": true, "damage": [0, 0], "target_ranks": [1, 2, 3, 4]}]}
	se.apply(foe, "santiguado", 0, 1, {"ignore_resist": true})
	var party: Array = gs.party
	cc.start(party, [foe], party.map(func(h): return StubUnit.new(h)), [StubUnit.new(foe)], false, false, false, true)
	_check(not cc.active_hero().is_empty(), "a hero is up first (enemies surprised)")
	cc.use_item("bombeta", {})
	_check(int(foe["hp"]) == 30 and not se.has(foe, "santiguado") and gs.item_count("bombeta") == 0, "a thrown bombeta is blocked by Santiguado (and uses it up)")
	# Luz tiers: heroes aim worse in the dark. Force it: a tier with -100 accuracy, no hit floor.
	var bal = load("res://scripts/domain/balance.gd")
	var ls = load("res://scripts/domain/light_system.gd")
	_check(ls.val(100, "hero_accuracy") == 0 and ls.val(0, "hero_accuracy") < ls.val(40, "hero_accuracy") and ls.val(40, "hero_accuracy") < 0, "hero accuracy: 0 at Radiante, %d at Penumbra, %d at Negro" % [ls.val(40, "hero_accuracy"), ls.val(0, "hero_accuracy")])
	var blind: Dictionary = ls.tier(0).duplicate()
	blind["min"] = 0
	blind["hero_accuracy"] = -100
	bal.override("light.tiers", [blind])
	bal.override("combat.hit_min", 0.0)
	gs.mission_light = 0
	var hero: Dictionary = cc.active_hero()
	if hero.is_empty():
		cc._ended = true
		cc.queue_free()
		bal.reset()
		bal.override("arenas.chance", 0.0)
		return
	var atk: Dictionary = {}
	for sid in hero["skill_ids"]:
		var sk: Dictionary = gs.hero_skill(hero, str(sid))
		if str(sk.get("kind", "")) == "attack" and cc.skill_usable(hero, sk):
			atk = sk
			break
	var hp0: int = int(foe["hp"])
	cc.target_enemy = foe
	cc.use_skill(atk)
	_check(not atk.is_empty() and int(foe["hp"]) == hp0, "at -100 accuracy in the dark the hero's %s misses" % atk.get("name", "?"))
	bal.reset()
	bal.override("arenas.chance", 0.0)
	gs.mission_light = 100
	cc._ended = true
	cc.queue_free()


## Owner 2026-11-19: no event option has a single fixed result; key items mostly give their
## good result, sometimes a twist.
func _test_option_variety(gs) -> void:
	print("Option variety")
	var single: Array = []
	for c in gs._curios_by_id.values():
		gs.inventory.clear()
		if str(c.get("key_item", "")) != "":
			gs.add_item(str(c["key_item"]), 1)
		for o in gs.curio_options(c):
			if (o["outcomes"] as Array).size() < 2:
				single.append("%s / %s" % [c["id"], o["label"]])
	_check(single.is_empty(), "every curio option has at least 2 possible results (%s)" % ", ".join(single))
	var c: Dictionary = gs.get_curio("pozo_seco")
	var seen: Dictionary = {}
	for i in 200:
		gs.inventory.clear()
		gs.add_item("mecate", 1)
		var key_opt: Dictionary = gs.curio_options(c)[0]
		var got: Dictionary = gs.pick_curio_option(key_opt)
		seen[str(got.get("text", ""))] = int(seen.get(str(got.get("text", "")), 0)) + 1
	var counts: Array = seen.values()
	counts.sort()
	_check(seen.size() == 2 and counts[1] > counts[0], "the key item gives both results over 200 tries, mostly the good one (%s)" % str(counts))
	gs.inventory.clear()

