extends SceneTree

## Mission types and lengths (P9-10, docs 01 §5 and 13 §3.9). Every type in data/missions.json is played at
## state level (no screen: fights are won on the spot) in the 5 regular regions, at every length, over many
## seeds: its rooms are always reachable and it can always be met. Also: offers, pay and XP by length, only
## the boss hunt clears a region, abandoning, the save, and the running mission as plain JSON.
##   godot --headless --path . -s tests/test_missions.gd

const MissionsScript := preload("res://scripts/domain/missions.gd")
const SEEDS := 12

var _fail: int = 0
var gs


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _types() -> Array:
	return MissionsScript.data()["types"].filter(func(t): return str(t["id"]) != MissionsScript.BOSS).map(func(t): return str(t["id"]))


func _lengths() -> Array:
	return MissionsScript.data()["lengths"].map(func(l): return str(l["id"]))


func _regions() -> Array:
	return MissionsScript.data()["regions"].keys()


## A healthy, well-stocked party: these tests are about the objective, not about surviving.
func _fresh() -> void:
	gs.reset_party_from_catalog()
	gs.week = 5
	for r in _regions():
		gs.regions_cleared[r] = {"aprendiz": 1}
	gs.selected_difficulty_id = "aprendiz"
	_heal()


func _heal() -> void:
	for h in gs.party:
		h["dead"] = false
		h["hp"] = int(h["hp_max"])
		h["stress"] = 0
	gs.mission_light = gs.light_max()


func _start(type: String, length: String, region: String, pick: int = 0) -> bool:
	gs.inventory.clear()
	return gs.start_offer({"id": "t", "type": type, "length": length, "region": region, "pick": pick, "reward_item": ""})


## The fight the mission just built is won: every enemy dead, then what the screen does next.
func _win_fight() -> void:
	if bool(gs.combat_context.get("is_roaming", false)):
		gs.finish_roaming(true)
	if str(gs.combat_context.get("mission_option", "")) != "":
		_settle(gs.mission_fight_won())


func _settle(res: Dictionary) -> void:
	if bool(res.get("fight", false)):
		_win_fight()


## Walks to the nearest room the mission says helps and takes a choice there, until it is met.
## `want` = the option to prefer ("" = by turns). Returns the moves it took, or -1.
func _play(want: String = "") -> int:
	var moves: int = 0
	var turn: int = 0
	gs.mission_update()
	while not bool(gs.mission["done"]):
		if moves > 400 or bool(gs.mission["failed"]):
			return -1
		_heal()
		var goals: Array = gs.mission_goal_rooms().map(func(g): return str(g))
		if goals.is_empty():
			return -1
		if not goals.has(gs.current_node_id):
			var step: String = _toward(goals)
			if step == "" or not gs.move_to_node(step):
				return -1
			gs.pending_hazards.clear()
			moves += 1
		if gs.roaming_here():
			gs.build_roaming_context(gs.current_node_id)
			_win_fight()
		elif not gs.is_node_cleared(gs.current_node_id):
			if gs.mission_room().is_empty():
				gs.mark_node_cleared(gs.current_node_id)
			else:
				var opts: Array = gs.mission_options().filter(func(o): return bool(o["enabled"]))
				if opts.is_empty():
					return -1
				var pick: Array = opts.filter(func(o): return str(o["id"]) == want)
				_settle(gs.mission_choose(str((pick[0] if not pick.is_empty() else opts[turn % opts.size()])["id"])))
				turn += 1
				moves += 1
		gs.mission_update()
	return moves


## The next room on the shortest way to any of `goals`, or "".
func _toward(goals: Array) -> String:
	var links: Dictionary = gs.room_links()
	var best: String = ""
	var best_d: int = 9999
	for n in links[gs.current_node_id]:
		var dist: Dictionary = MissionsScript.distances(links, str(n))
		for g in goals:
			if dist.has(g) and int(dist[g]) < best_d:
				best_d = int(dist[g])
				best = str(n)
	return best


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	_fresh()
	_offers()
	_reachable()
	_pay()
	_altars()
	_saints()
	_hunt()
	_neighbour()
	_abandon()
	_saved()
	_boss_hunt()
	_harder()
	print("\n%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _offers() -> void:
	print("Offers")
	var per_week: int = int(MissionsScript.data()["offers"]["per_week"])
	var bad: int = 0
	var types: Dictionary = {}
	var lengths: Dictionary = {}
	for w in range(1, 60):
		gs.week = w
		gs.refresh_mission_offers()
		if gs.mission_offers.size() != per_week:
			bad += 1
		for o in gs.mission_offers:
			types[o["type"]] = true
			lengths[o["length"]] = true
			if o["type"] == MissionsScript.BOSS or not _regions().has(o["region"]) or MissionsScript.clean_offer(o, gs.mission_regions()).is_empty():
				bad += 1
	_check(bad == 0, "%d a week, never the boss hunt nor the Portón, each one valid" % per_week)
	_check(types.size() == _types().size() and lengths.size() == _lengths().size(), "every type and every length turns up over 59 weeks (%s; %s)" % [", ".join(types.keys()), ", ".join(lengths.keys())])
	gs.week = 9
	gs.refresh_mission_offers()
	var a: Array = gs.mission_offers.duplicate(true)
	gs.refresh_mission_offers()
	_check(a == gs.mission_offers, "the same week draws the same offers")
	gs.regions_cleared = {}
	gs.refresh_mission_offers()
	_check(gs.mission_offers.all(func(o): return o["region"] == "sotanos"), "with one region open, all are there")
	gs.end_of_expedition_week()
	_check(gs.week == 10 and not gs.mission_offers.is_empty() and gs.selected_mission_id == "", "a new week brings new ones and forgets the pick")
	for r in _regions():
		gs.regions_cleared[r] = {"aprendiz": 1}


func _reachable() -> void:
	print("Every objective can be met: %d seeds × regions × lengths" % SEEDS)
	for type in _types():
		for length in _lengths():
			var bad: Array = []
			var most: int = 0
			var rooms := [999, 0]
			for region in _regions():
				for s in SEEDS:
					seed(hash([type, length, region, s]))
					_heal()
					if not _start(type, length, region, s):
						bad.append("%s/%d does not start" % [region, s])
						continue
					var total: int = gs.mission_nodes_index.size()
					rooms = [mini(rooms[0], total), maxi(rooms[1], total)]
					var dist: Dictionary = MissionsScript.distances(gs.room_links(), gs.current_node_id)
					var expected: int = 0
					for sp in MissionsScript.type_of(type)["spots"]:
						expected += int(sp["count"][length]) if sp["count"] is Dictionary else int(gs.mission["need"])
					if gs.mission_rooms().size() != expected or dist.size() != total or gs.objective_node_id != "":
						bad.append("%s/%d map (%d of %d rooms of the mission)" % [region, s, gs.mission_rooms().size(), expected])
					var moves: int = _play()
					most = maxi(most, moves)
					if moves < 0:
						bad.append("%s/%d not met (%s)" % [region, s, JSON.stringify(gs.mission)])
					gs.end_mission_abandon()
			var want: Array = MissionsScript.length_of(length)["rooms"]
			if rooms[0] < int(want[0]) or rooms[1] > int(want[1]):
				bad.append("rooms %s outside %s" % [rooms, want])
			_check(bad.is_empty(), "%s, %s: %d–%d rooms, met in at most %d steps%s" % [type, length, rooms[0], rooms[1], most, "" if bad.is_empty() else " — %s" % bad[0]])


func _pay() -> void:
	print("Pay, experience and what only the boss gives")
	_fresh()
	var before_clears: Dictionary = gs.regions_cleared.duplicate(true)
	for type in _types():
		var seen: Array = []
		for h in gs.party:  # or they outgrow Aprendiz
			h["resolve_xp"] = 0
			h["resolve_level"] = 0
		for length in _lengths():
			seed(7)
			_heal()
			gs.fragmentos = 0
			gs.selected_difficulty_id = "aprendiz"
			_start(type, length, "bosque")
			_play()
			var info: Dictionary = gs.mission_info({"type": type, "length": length, "region": "bosque", "pick": 0, "reward_item": ""})
			var pct: int = int(gs.mission["pay_pct"])
			var rel: int = gs.reliquias
			var s: Dictionary = gs.complete_mission()
			seen.append([int(info["xp"]), int(info["colones"])])
			var paid: int = int(s["ledger"]["objective_colones"])
			if absi(paid - int(round(int(info["colones"]) * (100 + pct) / 100.0))) > 1:
				_check(false, "%s %s pays what its card says (%d, card %d, %+d%%)" % [type, length, paid, info["colones"], pct])
			if gs.reliquias - rel != int(info["reliquias"]):
				_check(false, "%s %s gives the Reliquias of its card (%d, card %d)" % [type, length, gs.reliquias - rel, info["reliquias"]])
			if str(s["mission"]["type"]) != type or str(s["mission"]["done_text"]) == "":
				_check(false, "%s: the summary says what was done" % type)
			gs.end_mission_abandon()
		_check(seen[0][0] < seen[1][0] and seen[1][0] < seen[2][0] and seen[0][1] < seen[1][1] and seen[1][1] < seen[2][1], "%s: longer pays and teaches more %s" % [type, seen])
	_check(gs.regions_cleared == before_clears and gs.fragmentos == 0, "none of them clears a region or gives Fragmentos")


func _altars() -> void:
	print("Limpiar los altares (P9-10b)")
	_fresh()
	seed(21)
	_start("altares", "media", "bosque")
	var altars: Array = gs.mission_rooms("altar")
	_check(altars.size() == 2 and altars.all(func(a): return gs.scouted_node_ids.has(a)), "the altars are on the map from the start")
	var decay: int = int(gs.mission_params["light_decay"])
	var luz: int = gs.mission_light
	gs.move_to_node(_toward(altars))
	_check(luz - gs.mission_light == decay + 4 and not gs.mission_tracker()["notes"].is_empty(), "two standing altars take 4 more Luz on a move, and the tracker says so")
	gs.current_node_id = altars[0]
	var water: Array = gs.mission_options().filter(func(o): return o["id"] == "agua")
	_check(not water[0]["enabled"] and water[0]["reason"] != "", "no holy water: that choice is blocked and says why")
	gs.add_item("agua_bendita", 1)
	var res: Dictionary = gs.mission_choose("agua")
	_check(gs.item_count("agua_bendita") == 0 and int(gs.mission["have"]) == 1 and not res["fight"] and gs.is_node_cleared(altars[0]), "holy water cleans it and is spent")
	gs.mission_update()
	_check(int(gs.mission_params["light_tax"]) == 2, "one altar less, less Luz lost")
	gs.current_node_id = altars[1]
	res = gs.mission_choose("quebrar")
	_check(bool(res["fight"]) and bool(gs.combat_context["is_elite"]) and int(gs.mission["have"]) == 1, "breaking it wakes an elite; nothing is done yet")
	gs.mission_fight_won()
	_check(gs.mission_update() and bool(gs.mission["done"]), "…and winning the fight cleans it")
	gs.end_mission_abandon()


func _saints() -> void:
	print("Los santos robados (P9-10b)")
	_fresh()
	seed(22)
	_start("santos", "media", "sotanos")
	var saints: Array = gs.mission_rooms("santo")
	var free: int = gs.inventory_slots()
	gs.current_node_id = saints[0]
	gs.mission_choose("al_hombro")
	_check(int(gs.mission["carried"]) == 1 and gs.inventory_slots() == free - 2, "a saint takes 2 spaces")
	_check(gs.mission_chase_pct() > 0, "…and draws what lives there")
	gs.current_node_id = saints[1]
	while gs.inventory.size() < gs.inventory_slots():
		gs.inventory.append({"id": "gallo_pinto", "qty": 1})
	gs.inventory[3] = {"id": "agua_bendita", "qty": 4}
	_check(gs.mission_slots_short() == 2 and gs.mission_options().all(func(o): return not o["enabled"]), "a full alforja: it does not fit")
	var leave: Array = gs.mission_leavable()
	_check(str(leave[0]["id"]) == "gallo_pinto" and str(leave[-1]["id"]) == "agua_bendita", "what is worth least is offered first")
	gs.mission_leave_stack(int(leave[0]["index"]))
	gs.mission_leave_stack(int(gs.mission_leavable()[0]["index"]))
	_check(gs.mission_slots_short() == 0 and bool(gs.mission_options()[-1]["enabled"]), "leaving two things behind makes room")
	gs.mission_choose("al_hombro")
	var hits: int = 0
	gs.current_node_id = saints[0]
	for _k in 400:
		if gs.mission_chase() != "":
			hits += 1
	_check(hits == 2 and bool(gs.combat_context["is_ambush"]), "being followed stops at the length's limit (%d)" % hits)
	gs.apply_objective_rewards()
	_check(gs.inventory_slots() == free, "handing them over gives the spaces back")
	gs.end_mission_abandon()
	_check(gs.inventory_slots() == free, "…and so does giving up")


func _hunt() -> void:
	print("Espanto suelto (P9-10c)")
	_fresh()
	seed(23)
	_start("caza", "media", "bosque", 1)
	var prey: Dictionary = gs.mission["prey"]
	_check(gs.roaming_node() != "" and gs.roaming_seen_node() == "" and gs.roaming_enemy_name() == "Tata Barbas", "it is somewhere, by name, and nobody knows where")
	gs.build_roaming_context(gs.roaming_node())
	var e: Dictionary = gs.combat_context["enemy"]
	_check(e["name"] == "Tata Barbas" and gs.combat_context["enemies"].size() == 2 and int(e["flee_after"]) > 0 and gs.combat_context["surprise"] == "party", "found with no trail read: it strikes first, with company")
	var holds: int = int(e["flee_after"])
	e["fled"] = true
	e["dead"] = true
	e["hp"] = int(e["hp_max"]) / 2
	var from: String = gs.roaming_node()
	gs.current_node_id = from
	gs.finish_roaming(false)
	_check(int(gs.mission["have"]) == 0 and gs.roaming_node() != from and gs.roaming_seen_node() != "" and int(prey["hurt"]) in [50, 51, 49], "it runs far, on the map now, and keeps its wounds (%d%%)" % int(prey["hurt"]))
	gs.build_roaming_context(gs.roaming_node())
	e = gs.combat_context["enemy"]
	_check(int(e["hp"]) < int(e["hp_max"]) * 0.6 and gs.combat_context["surprise"] == "", "…so the next fight starts with them, and nobody is surprised")
	_check(int(e["flee_after"]) == holds + 1, "…and it holds out a round longer before running again")
	gs.fragmentos = 0
	gs.finish_roaming(true)
	_check(gs.mission_update() and gs.fragmentos == 0, "killed: the mission is done, with no Fragmentos")
	gs.end_mission_abandon()
	_heal()
	_start("caza", "media", "bosque")
	prey = gs.mission["prey"]
	var trails: Array = gs.mission_rooms("rastro")
	gs.current_node_id = trails[0]
	var res: Dictionary = gs.mission_choose("seguir")
	_check(int(prey["clues"]) == 1 and res["lines"].size() == 2 and str(prey["hint"]) != "", "a trail says which way and how far (%s)" % prey["hint"])
	gs.current_node_id = trails[1]
	gs.add_item("gallo_pinto", 2)
	gs.mission_choose("cebo")
	_check(bool(prey["tracked"]) and gs.scouted_node_ids.has(gs.roaming_seen_node()) and gs.item_count("gallo_pinto") == 0, "two are enough: it is on the map; the bait is spent")
	gs.build_roaming_context(gs.roaming_node())
	_check(gs.combat_context["surprise"] == "enemies", "…and the party strikes first")
	gs.current_node_id = trails[2]
	prey["alert"] = false
	res = gs.mission_choose("gritar")
	_check(bool(res["fight"]) and gs.roaming_here() and gs.combat_context["surprise"] == "party", "shouting brings it now, on its terms")
	gs.end_mission_abandon()


func _neighbour() -> void:
	print("Sacar a un vecino (P9-10d)")
	_fresh()
	seed(24)
	_start("vecino", "media", "bosque", 1)
	_check(not gs.guest_alive() and not gs.guest_draws_attack() and gs.mission_abandoned().is_empty(), "not found yet: no neighbour, no attacks on them, leaving costs nothing")
	gs.current_node_id = gs.mission_rooms("cautivo")[0]
	var vale: Dictionary = gs.mission_options().filter(func(o): return o["id"] == "vale")[0]
	_check(str(vale["label"]).contains("-35"), "a choice paid out of the mission's pay says so (%s)" % vale["label"])
	gs.mission_choose("vale")
	var g: Dictionary = gs.mission["guest"]
	var start: String = str(gs.mission_region_data["start_node"])
	_check(gs.guest_alive() and gs.guest_needs_carrier() and gs.mission_goal_rooms() == [start] and int(gs.mission["pay_pct"]) == -35, "out: now back to the entrance")
	var full: int = int(g["hp_max"])
	gs.set_guest_carrier(0)
	var res: Dictionary = gs.hit_guest(6)
	_check(int(res["dmg"]) == 6 and int(g["hp"]) == full - 6 and not gs.guest_needs_carrier(), "walking, they take the whole hit")
	var h: Dictionary = gs.party[0]
	gs.set_guest_carrier(int(h["uid"]))
	res = gs.hit_guest(6)
	_check(int(res["dmg"]) == 3 and h["camp_buffs"].size() == 1, "carried, half of it, and the one who carries is slower")
	gs.set_guest_carrier(int(gs.party[1]["uid"]))
	_check(h["camp_buffs"].is_empty() and gs.party[1]["camp_buffs"].size() == 1, "somebody else takes over")
	gs.party[1]["dead"] = true
	_check(gs.guest_needs_carrier(), "the one who carried falls: it has to be decided again")
	gs.party[1]["dead"] = false
	gs.add_item("venda_manta", 1)
	var before: int = int(g["hp"])
	_check(gs.heal_guest_with_item() > 0 and int(g["hp"]) > before and gs.item_count("venda_manta") == 0, "a bandage heals them")
	g["hp"] = 1
	gs.mission_camped()
	_check(int(g["hp"]) == 1 + int(ceil(full * 0.5)), "a night at the fogata, half of their PV")
	var drawn: int = 0
	for _k in 1000:
		drawn += 1 if gs.guest_draws_attack() else 0
	_check(drawn > 160 and drawn < 280, "they draw about 22%% of the single attacks (%d of 1000)" % drawn)
	gs.current_node_id = start
	_check(gs.mission_update() and bool(gs.mission["done"]), "at the entrance: done")
	gs.end_mission_abandon()
	_heal()
	_start("vecino", "corta", "sotanos")
	gs.current_node_id = gs.mission_rooms("cautivo")[0]
	gs.mission_choose("vale")
	_check(gs.mission_leave_warning() != "" and not gs.mission_abandoned().is_empty() and int(gs.party[0]["stress"]) > 0, "leaving them behind costs stress, and the button warns")
	_heal()
	gs.set_guest_carrier(0)
	res = gs.hit_guest(999)
	_check(bool(res["dead"]) and bool(gs.mission["failed"]) and int(gs.party[0]["stress"]) > 0 and not gs.guest_alive(), "dead: the mission is lost and it weighs on everyone")
	gs.current_node_id = str(gs.mission_region_data["start_node"])
	_check(not gs.mission_update() and gs.mission_goal_rooms().is_empty(), "…for good")
	gs.end_mission_abandon()


func _abandon() -> void:
	print("Abandoning and losing")
	_fresh()
	for type in _types():
		seed(3)
		_heal()
		_start(type, "media", "sotanos")
		var money: int = gs.colones
		gs.log_mission_end("flee")
		gs.end_mission_abandon()
		_check(gs.mission.is_empty() and gs.colones == money and not gs.mission_active, "%s abandoned: no pay, nothing left running" % type)
		_check(gs.start_mission("res://data/regions/sotanos.json") and gs.is_boss_hunt(), "…and the next expedition starts clean")
		gs.end_mission_abandon()


func _saved() -> void:
	print("Plain data")
	_fresh()
	for type in _types():
		seed(11)
		_heal()
		_start(type, "larga", "canaverales", 1)
		var stop: int = 0
		while stop < 6 and not bool(gs.mission["done"]):
			var goals: Array = gs.mission_goal_rooms()
			var step: String = _toward(goals)
			if step == "":
				break
			gs.move_to_node(step)
			if not gs.mission_room().is_empty() and not gs.is_node_cleared(gs.current_node_id):
				_settle(gs.mission_choose(str(gs.mission_options().filter(func(o): return o["enabled"])[0]["id"])))
			stop += 1
		var state := {"mission": gs.mission, "roaming": gs.mission_roaming, "params": gs.mission_params}
		var back = JSON.parse_string(JSON.stringify(state))
		_check(JSON.stringify(back) == JSON.stringify(JSON.parse_string(JSON.stringify(back))) and _same(state, back), "%s: the running mission survives JSON" % type)
		gs.mission = back["mission"]
		gs.mission_roaming = back["roaming"]
		gs.mission_params = back["params"]
		_check(_play() >= 0, "…and can be finished from it")
		gs.end_mission_abandon()
	gs.week = 12
	gs.refresh_mission_offers()
	gs.select_mission(str(gs.mission_offers[1]["id"]))
	var offers: Array = gs.mission_offers.duplicate(true)
	var data = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.reset_party_from_catalog()
	gs.apply_save_data(data)
	_check(_same(offers, gs.mission_offers) and gs.selected_mission_id == str(offers[1]["id"]) and gs.selected_offer()["type"] == offers[1]["type"], "the week's offers and the pick are saved")
	data["mission_offers"] = [{"id": "x", "type": "nada"}, {"id": "y", "type": MissionsScript.BOSS, "length": "corta", "region": "sotanos"}, 4]
	gs.apply_save_data(data)
	_check(gs.mission_offers.is_empty() and gs.selected_mission_id == "", "offers that make no sense are dropped")
	data.erase("mission_offers")
	data.erase("selected_mission_id")
	gs.apply_save_data(data)
	_check(gs.mission_offers.size() == int(MissionsScript.data()["offers"]["per_week"]), "a save from before missions gets this week's offers")


## Equal once numbers read from JSON (floats) are compared by value.
func _same(a, b) -> bool:
	if a is Dictionary and b is Dictionary:
		return a.size() == b.size() and a.keys().all(func(k): return b.has(k) and _same(a[k], b[k]))
	if a is Array and b is Array:
		return a.size() == b.size() and range(a.size()).all(func(k): return _same(a[k], b[k]))
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	return typeof(a) == typeof(b) and a == b


func _boss_hunt() -> void:
	print("The boss hunt, as before")
	_fresh()
	gs.regions_cleared = {}
	seed(5)
	_check(gs.start_mission("res://data/regions/sotanos.json"), "a path starts the boss hunt")
	_check(gs.is_boss_hunt() and bool(gs.mission_nodes_index[gs.objective_node_id].get("is_boss", false)) and gs.mission_rooms().is_empty(), "…with the boss at the end and no mission rooms")
	gs.mission_boss_down()
	var s: Dictionary = gs.complete_mission()
	gs.end_mission_abandon()
	_check(bool(s["mission"]["clears"]) and gs.is_region_cleared("sotanos"), "…and it clears the region")
	gs.selected_mission_region_path = "res://data/regions/bosque.json"
	gs.selected_mission_id = ""
	_check(gs.start_mission() and gs.is_boss_hunt() and gs.current_region_id == "bosque", "the hub's region with no offer picked is its boss hunt")
	gs.end_mission_abandon()


## P9-98b: the enemies of an encargo are harder than a boss hunt's by the tier's `difficulty_mods`, and only
## those of the week's encargos: not the boss hunt, a class story or the descent.
func _harder() -> void:
	print("Harder encargos, per difficulty")
	_fresh()
	var keys: Array = ["enemy_hp", "enemy_dmg", "enemy_stress"]
	var mods: Dictionary = MissionsScript.data()["difficulty_mods"]
	var path: String = gs.region_path_of("bosque")
	var region: Dictionary = gs.ExpeditionLoaderScript.load_region(path)
	var bad: Array = []
	for d in gs.ResolveSystemScript.difficulties():
		var tier: String = str(d["id"])
		var plain: Dictionary = gs.ResolveSystemScript.expedition(tier, int(region["region_level"]), region.get("difficulty_mods", {}))
		gs.selected_difficulty_id = tier
		for h in gs.party:
			h["resolve_level"] = int(plain["max_level"])
		for type in _types():
			if not _start(type, "corta", "bosque"):
				bad.append("%s/%s does not start" % [tier, type])
				continue
			for k in keys:
				if not is_equal_approx(float(gs.mission_difficulty[k]), float(plain[k]) * float(mods.get(tier, {}).get(k, 1.0))):
					bad.append("%s/%s %s" % [tier, type, k])
			if int(gs.mission_difficulty["xp"]) != MissionsScript.xp(MissionsScript.length_of("corta"), int(plain["xp"])):
				bad.append("%s/%s changes the XP" % [tier, type])
			for k in ["reward", "reliquias", "level", "min_level", "max_level"]:
				if gs.mission_difficulty.get(k) != plain.get(k):
					bad.append("%s/%s changes %s" % [tier, type, k])
			gs.end_mission_abandon()
		if not gs.start_mission(path) or keys.any(func(k): return not is_equal_approx(float(gs.mission_difficulty[k]), float(plain[k]))):
			bad.append("%s/boss hunt" % tier)
		gs.end_mission_abandon()
		for other in ["historia_%s" % str(gs.party[0]["hero_id"]), "pozo"]:
			if MissionsScript.type_of(other).is_empty() or MissionsScript.harden(plain, other) != plain:
				bad.append("%s/%s" % [tier, other])
	_check(bad.is_empty(), "each tier's factors reach its encargos and nothing else: no pay, XP or levels, no boss hunt, story or Pozo (%s)" % ", ".join(bad))
	_check(mods.has("campeon") and not mods.has("aprendiz") and not mods.has("veterano"), "only Campeón has them")
	gs.mission_offers = [{"id": "e", "type": _types()[0], "length": "corta", "region": "bosque", "pick": 0, "reward_item": ""}]
	gs.select_mission("e")
	var shown: float = float(gs.selected_expedition("campeon")["enemy_hp"])
	gs.select_mission("", path)
	var hunt: float = float(gs.selected_expedition("campeon")["enemy_hp"])
	_check(is_equal_approx(shown, hunt * float(mods["campeon"]["enemy_hp"])), "the hub shows the picked mission's enemies")
