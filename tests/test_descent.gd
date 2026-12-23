extends SceneTree

## The descent, El Pozo sin Fondo (P9-12b, docs 05 §6 and 13 §3.11): when it opens, how its floors grow, what
## the bank pays and when it is lost, the record, and that it leaves the week's offers, the region clears and
## the story alone. Fights are won on the spot; the last part walks two floors on the real screen.
##   godot --headless --path . -s tests/test_descent.gd

const DescentScript := preload("res://scripts/domain/descent.gd")
const MissionsScript := preload("res://scripts/domain/missions.gd")
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const ArenaScript := preload("res://scripts/domain/arena.gd")
const DEEP := 16

var _fail: int = 0
var gs
var rec


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	Engine.time_scale = 20.0
	_run.call_deferred()


## A campaign as an old won save has it: the regions cleared and the story flag, nothing about the descent.
func _won() -> void:
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	gs.week = 44
	gs.active_event_id = ""
	gs.regions_cleared = {}
	for r in MissionsScript.data()["regions"]:
		gs.regions_cleared[r] = {"aprendiz": 1}
	gs.story_flags = {"campaign_won": true}
	gs.refresh_mission_offers()
	rec.set_record("pozo", {})
	_heal()


func _heal() -> void:
	for h in gs.party:
		h["dead"] = false
		h["hp"] = int(h["hp_max"])
		h["stress"] = 0


## Straight to the stairs of the running floor, as if every fight on the way were won.
func _reach_stairs() -> void:
	gs.current_node_id = gs.descent_stairs()
	gs.visited_node_ids.append(gs.current_node_id)


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	rec = root.get_node("Records")
	seed(1)
	_rules()
	_doors()
	_stories()
	_floors()
	_money()
	await _screen()
	await _quitting()
	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _rules() -> void:
	print("Rules")
	var worse: bool = true
	for n in range(1, 40):
		for k in ["enemy_hp", "enemy_dmg", "enemy_stress", "reward"]:
			worse = worse and DescentScript.grown(k, n + 1) > DescentScript.grown(k, n)
		worse = worse and int(DescentScript.pay(n + 5)["colones"]) > int(DescentScript.pay(n)["colones"])
	_check(worse, "every floor is harder than the one above, and pays more")
	_check(DescentScript.next_camp(3) == 6 and DescentScript.next_camp(4) == 6 and DescentScript.next_guardian(5) == 10, "the next fogata and guardian")
	_check(DescentScript.landing_text(1) != "" and DescentScript.landing_text(500) != "", "every landing has its line")
	var way: Array = DescentScript.route(["a", "b", "c", "d", "e"], 7)
	_check(way.size() == 5 and way == DescentScript.route(["a", "b", "c", "d", "e"], 7), "the same week goes the same way: %s" % [way])


func _doors() -> void:
	print("When it opens")
	_won()
	gs.story_flags = {}
	_check(not gs.descent_open() and gs.offer_by_id("pozo").is_empty(), "closed until the campaign is won")
	gs.select_mission("pozo")
	_check(gs.selected_offer().is_empty(), "…and it can't be picked")
	gs.story_flags = {"campaign_won": true}
	_check(gs.descent_open(), "open in any won campaign, also one saved before it existed")
	var offers: Array = gs.mission_offers.duplicate(true)
	gs.select_mission("pozo")
	_check(gs.descent_picked() and gs.mission_offers == offers, "picked, and this week's offers are as they were")
	for d in ["aprendiz", "campeon"]:
		gs.selected_difficulty_id = d
		for lv in [0, 6]:
			for h in gs.party:
				h["resolve_level"] = lv
			_check(gs.party_refusals().is_empty() and gs.party_underleveled().is_empty(), "%s picked, resolve %d: nobody refuses, nobody is short" % [d, lv])
	var kit: Array = gs.missing_provisions("", "full").map(func(m): return str(m["id"]))
	_check(kit.has("gallo_pinto") and gs.mission_provisions(gs.descent_offer(), "", "full") == DescentScript.kit("full"), "its own provisions are the ones advised")
	var data: Dictionary = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.select_mission("")
	gs.apply_save_data(data)
	_check(gs.descent_picked(), "the pick is saved")
	var never: bool = true
	for w in 200:
		gs.week = w + 1
		gs.refresh_mission_offers()
		never = never and gs.mission_offers.size() == 3 and not gs.mission_offers.any(func(o): return str(o["type"]) == "pozo")
	_check(never and not MissionsScript.offer_types().has("pozo"), "never one of the week's offers")
	_check(MissionsScript.clean_offer({"type": "pozo", "length": "corta", "region": "bosque"}, ["bosque"]).is_empty(), "…nor in a tampered save")


## A hero's story (P9-30) and the descent, side by side.
func _stories() -> void:
	print("Personal quests")
	_won()
	var h: Dictionary = gs.party[0]
	h["resolve_level"] = 6
	gs.select_mission("pozo")
	_check(not gs.ClassQuestsScript.has_story(gs.party[1]) and gs.quest_news() == h and gs.expedition_block_reason() == "", "a story to tell does not hold the descent back")
	var before: Dictionary = gs.ClassQuestsScript.state(h).duplicate()
	_check(gs.start_mission() and gs.in_descent() and not gs.is_quest() and gs.quest_hero().is_empty(), "the descent is nobody's story")
	_reach_stairs()
	gs.finish_floor()
	var fell: bool = bool(h["dead"])
	h["dead"] = true
	_check(not gs.mission_update() and not bool(gs.mission["failed"]), "and it goes on if that hero falls")
	h["dead"] = fell
	gs.complete_mission()
	gs.end_mission_abandon()
	_check(gs.ClassQuestsScript.state(h) == before, "it neither tries nor ends it")
	_check(gs.pick_quest(h) == "" and not gs.descent_picked() and gs.start_mission() and gs.is_quest() and not gs.in_descent(), "that week or another, the story can be picked instead")
	gs.end_mission_abandon()


func _floors() -> void:
	print("Floors")
	_won()
	gs.selected_difficulty_id = "campeon"
	gs.select_mission("pozo")
	_check(gs.start_mission(), "it starts")
	_check(gs.in_descent() and not gs.is_boss_hunt() and gs.descent_floor() == 1 and gs.party.all(func(h): return int(h["stress"]) == 0), "floor 1, with no penalty for the difficulty picked")
	var homes: Dictionary = {}
	for r in RegionProgressScript.entries():
		var g: Dictionary = gs.ExpeditionLoaderScript.load_region(str(r["path"]))["generator"]
		for p in ["enemy_pool", "elite_pool"]:
			for e in g[p]:
				homes[str(e)] = homes.get(str(e), []) + [str(r["id"])]
	var regions: Dictionary = {}
	var met: Dictionary = {}
	var guards: Dictionary = {}
	var strangers: int = 0
	var ok: Dictionary = {"reach": true, "camp": true, "guardian": true, "harder": true, "json": true, "told": true, "roam": true, "size": true}
	var hp: float = 0.0
	for n in range(1, DEEP + 1):
		ok["harder"] = ok["harder"] and float(gs.mission_difficulty["enemy_hp"]) > hp and int(gs.mission_difficulty["level"]) == n
		hp = float(gs.mission_difficulty["enemy_hp"])
		regions[gs.current_region_id] = true
		ok["told"] = ok["told"] and str(gs.mission_region_data["region_id"]) == gs.current_region_id and ArenaScript.for_region(gs.current_region_id).size() >= 2
		var stairs: String = gs.descent_stairs()
		var dist: Dictionary = MissionsScript.distances(gs.room_links(), gs.current_node_id)
		ok["reach"] = ok["reach"] and dist.size() == gs.mission_nodes_index.size() and int(dist.get(stairs, 0)) >= int(DescentScript.data()["floor"]["min_far"])
		var types: Array = gs.mission_nodes_index.values().map(func(nd): return str(nd["type"]))
		ok["camp"] = ok["camp"] and types.has("camp") == DescentScript.has_camp(n) and (not DescentScript.has_camp(n) or gs.mission_firewood > 0)
		ok["guardian"] = ok["guardian"] and types.has("boss") == DescentScript.has_guardian(n) and types.has("mission") != DescentScript.has_guardian(n)
		ok["roam"] = ok["roam"] and gs.roaming_node() == ""
		var span: Array = DescentScript.data()["floor"]["rooms"]
		ok["size"] = ok["size"] and types.size() >= int(span[0]) and types.size() <= int(span[1])
		for nd in gs.mission_nodes_index.values():
			for e in nd.get("enemy_ids", []):
				met[str(e)] = true
				if homes.has(str(e)) and not homes[str(e)].has(gs.current_region_id):
					strangers += 1
				if gs._enemies_by_id.get(str(e), {}).is_empty():
					_check(false, "unknown enemy %s" % e)
		ok["json"] = ok["json"] and JSON.stringify(JSON.parse_string(JSON.stringify(gs.mission))) == JSON.stringify(JSON.parse_string(JSON.stringify(gs.mission.duplicate(true)))) and _plain(gs.mission)
		gs.mission_light = 60
		gs.moves_since_meal = 2
		_reach_stairs()
		if DescentScript.has_guardian(n):
			gs.build_combat_context_for_node(stairs)
			ok["told"] = ok["told"] and gs.combat_context["enemies"].any(func(e): return e.has("telegraph"))
			guards[gs.combat_context["enemy"]["name"]] = true
			_check(bool(gs.combat_context["is_boss"]), "floor %d: %s holds the stairs" % [n, gs.combat_context["enemy"]["name"]])
		gs.finish_floor()
		var food: int = gs.item_count("gallo_pinto")
		gs.descend()
		if n == 1:
			_check(gs.mission_light == 60 and gs.moves_since_meal == 2 and gs.item_count("gallo_pinto") > food, "the Luz and the hunger go down with the party; there is food on the landing")
	_check(ok["reach"], "every room of every floor can be reached, and the stairs are never next to the entrance")
	_check(ok["camp"], "a fogata and its leña every %d floors" % int(DescentScript.data()["camp_every"]))
	_check(ok["guardian"], "a guardian every %d floors, and only there" % int(DescentScript.data()["guardian_every"]))
	_check(ok["harder"], "each floor's enemies are tougher")
	_check(ok["json"], "the running descent is plain data")
	_check(ok["roam"] and ok["size"], "no roaming mini-boss, and small maps")
	_check(guards.size() == 3, "the guardians change: %s" % [guards.keys()])
	_check(ok["told"], "each floor's fights may be in its region's own places; the guardians announce their big attack")
	_check(regions.size() == 5 and strangers > DEEP, "it goes through the %d regions and mixes them (%d enemies, %d out of place)" % [regions.size(), met.size(), strangers])
	_check(met.keys().any(func(e): return homes.get(str(e), []) == ["porton"]), "deep down, the Portón's come up too")
	gs.end_mission_abandon()


func _plain(v: Variant) -> bool:
	if v is Dictionary:
		return v.keys().all(func(k): return k is String) and v.values().all(_plain)
	if v is Array:
		return v.all(_plain)
	return v == null or v is bool or v is int or v is float or v is String


func _money() -> void:
	print("The bank and the record")
	_won()
	gs.select_mission("pozo")
	gs.start_mission()
	var clears: Dictionary = gs.regions_cleared.duplicate(true)
	var flags: Dictionary = gs.story_flags.duplicate(true)
	var before: Array = [gs.colones, gs.reliquias, gs.fragmentos, gs.week]
	_check(gs.descend().is_empty() and gs.descent_floor() == 1, "nobody goes down away from the stairs")
	var want: Array = [0, 0, 0]
	for n in range(1, 6):
		_reach_stairs()
		want[0] += int(DescentScript.pay(n)["colones"])
		want[1] += int(DescentScript.pay(n)["reliquias"])
		want[2] += int(gs.mission_difficulty["xp"])
		_check(not gs.finish_floor().is_empty() and gs.finish_floor().is_empty(), "floor %d goes to the bank once" % n)
		if n < 5:
			gs.descend()
	_check(gs.colones == before[0] and int(gs.descent_best()["floor"]) == 5, "nothing is paid down there; the mark is 5")
	_check(gs.mission_tracker()["title"] == "El Pozo sin Fondo · piso 5" and not gs.mission_update(), "the tracker says the floor; the descent is never 'done'")
	var out: Dictionary = gs.complete_mission()
	_check([gs.colones - before[0], gs.reliquias - before[1], int(out["xp"])] == want, "leaving pays all of it: %s" % [want])
	_check(gs.fragmentos == before[2] and gs.regions_cleared == clears and gs.story_flags == flags and out["regions_opened"].is_empty() and gs.week == before[3],
		"no Fragmentos, no region cleared, no story, no week")
	_check(int(out["mission"]["floor"]) == 5 and str(out["region_name"]) == "El Pozo sin Fondo" and int(out["mission"]["rooms_total"]) >= 30, "the summary counts every floor")
	gs.log_mission_end("objective")
	_check(int(gs.records["log"][-1]["floor"]) == 5, "the Bitácora says how deep")
	gs.end_mission_abandon()
	gs.end_of_expedition_week()
	_check(gs.week == before[3] + 1 and not gs.descent_picked() and gs.mission_offers.size() == 3, "then a week goes by, like after any expedition")
	_heal()
	gs.select_mission("pozo")
	gs.start_mission()
	before[0] = gs.colones
	for n in 2:
		_reach_stairs()
		gs.finish_floor()
		gs.descend()
	_check(gs.mission_leave_warning() != "", "giving up warns about the bank")
	gs.end_mission_abandon()
	_check(gs.colones == before[0] and gs.mission.is_empty() and int(gs.descent_best()["floor"]) == 5, "falling or giving up pays nothing, and the mark stays")


func _screen() -> void:
	print("On the screen")
	var ui = load("res://tests/screens_lib.gd").new(self)
	# The largest text: the landing's buttons still have to fit.
	var st = root.get_node("Settings")
	st.set_value("text_scale", 1.3)
	_won()
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await ui.settle()
	var board = load("res://scripts/hacienda/mission_board.gd").open(hub)
	await ui.settle()
	var row: Node = board.find_child("Descent", true, false)
	_check(row != null, "the board has it")
	if row != null:
		row.find_child("Pick", true, false).pressed.emit()
		await ui.settle()
	_check(gs.descent_picked() and hub._difficulty_option.disabled and not hub._btn_start.disabled, "picked: the difficulty is off, the party can leave")
	await ui.close_windows(root)
	hub.queue_free()
	await ui.settle()
	gs.start_mission()
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	var ended: Array = []
	ex.expedition_finished.connect(func(r): ended.append(r))
	root.add_child(ex)
	await ui.settle()
	for n in 2:
		_reach_stairs()
		ex._enter_room()
		await ui.settle()
		var labels: Array = ex._event_actions.get_children().filter(func(b): return not b.is_queued_for_deletion()).map(func(b): return b.text)
		_check(ex._event_panel.visible and labels == ["Bajar al piso %d" % (n + 2), "Salir del pozo", "Quedarse"], "floor %d, the landing: %s" % [n + 1, labels])
		var low: float = 0.0
		for b in ex._event_actions.get_children():
			low = maxf(low, b.get_global_rect().end.y)
		_check(low <= ex.get_node("Stage").get_global_rect().end.y and ex._event_panel.get_global_rect().position.y >= 0.0, "…all of it on screen at the largest text (down to %d)" % low)
		if n == 0:
			ex._mission.descent._stay()
			await ui.settle()
			var bar: Array = ex._skills.get_children().filter(func(b): return not b.is_queued_for_deletion()).map(func(b): return str(b.name))
			_check(bar.has("GoDown") and bar.has("GoHome"), "staying leaves both ways out on the bar")
			ex._mission.descent.go_down()
			await ui.settle()
			_check(gs.descent_floor() == 2 and gs.current_node_id == "r0" and ex._mode == 0, "down to floor 2, at its entrance")
			await ui.close_windows(root)
	ex._mission.go_home()
	await ui.settle()
	_check(ended == ["objective"] and not gs.mission_active, "out with the pay")
	ex.queue_free()
	var victory = load("res://scripts/expedition/victory_screen.gd").new()
	root.add_child(victory)
	await ui.settle()
	victory._on_next()
	await ui.settle()
	victory.queue_free()
	st.set_value("text_scale", 1.0)
	await ui.settle()


# --- Closing the game down there (P9-13, doc 13 §2.2) ---------------------------------------

const DIR := "user://test_descent"
var svc
var ui
var ex


func _bytes() -> PackedByteArray:
	return var_to_bytes([gs.RUN_VARS.map(func(v): return gs.get(v)), gs.party, Dice.save(), gs.run_point, gs.colones, gs.reliquias])


## The game closes and opens again: only the file is left.
func _reopen() -> bool:
	gs.clear_campaign()
	return svc.open_slot(1) and gs.mission_active


func _open() -> void:
	ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	ex.results_modal = true
	root.add_child(ex)
	await ui.settle(3)


func _sight() -> Array:
	var panel: Array = [ex._event_title.text, ex._event_text.text] + ex._event_actions.get_children().filter(func(b): return not b.is_queued_for_deletion()).map(func(b): return b.text) if ex._event_panel.visible else []
	return [ex._room_label.text, ex._mode, ex._light_label.text, panel, _card(), gs.mission_tracker(), gs.run_point]


func _card() -> String:
	var d = ex._result_dialog
	return str(d.title) if d != null and is_instance_valid(d) and d.visible else ""


## Closes the screen and the game where they are; "" when everything is the same after opening them again.
func _close_and_compare() -> String:
	var seen: String = var_to_str(_sight())
	var was: PackedByteArray = _bytes()
	if ex._result_dialog != null and is_instance_valid(ex._result_dialog):
		ex._result_dialog.set_block_signals(true)
		ex._result_dialog.hide()
	ex.queue_free()
	await process_frame
	if not _reopen():
		return "not resumed"
	if _bytes() != was:
		return "the run changed"
	await _open()
	var now: String = var_to_str(_sight())
	return "" if now == seen else "%s\n   -> %s" % [seen, now]


func _quitting() -> void:
	print("Closing the game down there")
	svc = root.get_node("SaveService")
	ui = load("res://tests/screens_lib.gd").new(self)
	DirAccess.make_dir_recursive_absolute(DIR)
	svc.base_dir = DIR
	svc.enabled = true
	svc.start()
	for i in 3:
		svc.delete_slot(i + 1)
	svc.start_slot(1)
	_won()
	gs.clauses = ["sin_apelacion", "notificacion_nocturna"]
	gs.select_mission("pozo")
	gs.start_mission()
	var bad: String = ""
	for n in range(1, 13):
		for landing in 2:
			var was: PackedByteArray = _bytes()
			svc.save_game()
			if bad == "" and (not _reopen() or _bytes() != was or gs.descent_floor() != n or gs.on_landing() != (landing == 1)):
				bad = "floor %d, landing %d" % [n, landing]
			if landing == 0:
				_reach_stairs()
				gs.finish_floor()
		gs.descend()
	_check(bad == "", "twelve floors, saved at each entrance and each landing, come back byte for byte %s" % bad)
	_check(gs.CombatResolverScript.death_penalty == 15 and gs.StressSystemScript.season_mult > 1.0, "with the clauses in force")
	gs.end_mission_abandon()
	_heal()
	gs.select_mission("pozo")
	gs.start_mission()
	await _open()
	for n in range(1, 6):
		var why: Array = [await _close_and_compare()]
		_reach_stairs()
		if n < 5:
			ex._enter_room()
		else:
			ex._show_room()  # as when the guardian has just fallen
			ex._mission.descent.open_landing("La Segua")
		await ui.settle(3)
		var bank: Dictionary = gs.mission["bank"].duplicate()
		why.append(await _close_and_compare())
		var paid_once: bool = gs.mission["bank"] == bank and gs.on_landing()
		if n % 2 == 0:
			ex._mission.descent._stay()
			await ui.settle(3)
			why.append(await _close_and_compare())
		var food: int = gs.item_count("gallo_pinto")
		ex._mission.descent.go_down()
		await ui.settle(3)
		var card: String = _card()
		why.append(await _close_and_compare())
		_check(why.all(func(w): return w == "") and paid_once and card == "Piso %d" % (n + 1) and gs.descent_floor() == n + 1 and gs.item_count("gallo_pinto") == food + int(DescentScript.supplies()["gallo_pinto"]),
			"floor %d: closed on the map, the landing%s and the next floor's card, all as it was %s" % [n, ", after staying" if n % 2 == 0 else "", "".join(why)])
		ex._result_dialog.hide()
		await ui.settle(3)
		_check(gs.run_point["at"] in ["idle", "entered"], "…and then the way in goes on (%s)" % gs.run_point["at"])
	ex.queue_free()
	await ui.settle(3)
	# Otra vuelta from the title, with that descent still open in slot 1.
	var main = load("res://scenes/bootstrap/main.tscn").instantiate()
	root.add_child(main)
	await ui.settle(3)
	await main._on_another_round(2, ["doble_diezmo"])
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(svc.slot_path(2)))
	_check(svc.active_slot == 2 and not gs.mission_active and gs.mission.is_empty() and gs.run_point.is_empty() and not gs.run_resumed and not file.has("run") and not file.has("run_over"),
		"an Otra vuelta starts in the hacienda, with no expedition left over")
	main.queue_free()
	await ui.settle(3)
	_check(svc.open_slot(1) and gs.in_descent() and gs.descent_floor() == 6, "and the descent of the other slot is still on floor 6")
	_check(gs.expedition_place(svc.slot_info(1)) == "El Pozo sin Fondo", "and the slot's card says where they are")
	gs.end_mission_abandon()
	svc.enabled = false
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(DIR)
