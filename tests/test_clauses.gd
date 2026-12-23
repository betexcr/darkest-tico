extends SceneTree

## Otra vuelta (P9-12a, doc 04 §10): the clauses' rules and what each one changes, the Condena on
## the slot card, in the hub and in the records, the card that signs them, and the way from the
## title and the ending to a new campaign in an empty slot (never over another one).
##   godot --headless --path . -s tests/test_clauses.gd

const Clauses := preload("res://scripts/domain/clauses.gd")
const Resolver := preload("res://scripts/domain/combat_resolver.gd")
const Stress := preload("res://scripts/domain/stress_system.gd")
const SOTANOS := "res://data/regions/sotanos.json"
const DIR := "user://test_clauses"

var _fail: int = 0
var gs
var svc
var rec


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	svc = root.get_node("SaveService")
	rec = root.get_node("Records")
	root.get_node("Settings").reset_to_defaults()
	gs.reset_party_from_catalog()
	_rules()
	_effects()
	_saved()
	await _slots_and_records()
	await _title()
	await _ending()
	print("")
	print("test_clauses: %s" % ("OK" if _fail == 0 else "%d FAILED" % _fail))
	quit(0 if _fail == 0 else 1)


func _rules() -> void:
	var ids: Array = Clauses.all().map(func(c): return str(c["id"]))
	_check(ids.size() >= 8, "%d clauses" % ids.size())
	_check(Clauses.condena([]) == 0 and Clauses.condena(["precio_de_turista", "sin_apelacion"]) == 5, "the Condena is the sum of the levels")
	_check(Clauses.max_condena() == Clauses.condena(ids), "and its top is every clause signed")
	_check(Clauses.clean(["sin_apelacion", "nope", "sin_apelacion", 3, "precio_de_turista"]) == ["precio_de_turista", "sin_apelacion"], "a saved list keeps known ids, once, in data order")
	_check(Clauses.clean("x") == [] and Clauses.clean(null) == [], "anything that is not a list: none signed")
	for c in Clauses.all():
		_check(Clauses.effect_text(c) != "", "%s says what it does: %s" % [c["name"], Clauses.effect_text(c)])
	_check(Clauses.best_win([{"condena": 2, "week": 9}, {"condena": 6, "week": 50}, {"condena": 6, "week": 40}]).get("week") == 50, "the best win has the highest Condena, the first of equals")
	_check(Clauses.best_win(null).is_empty(), "no wins, no best")


## Every clause changes its number, the way that hurts, and nothing without it.
func _effects() -> void:
	var h: Dictionary = gs.roster[0]
	h["hp"] = int(h["hp_max"]) - 10
	var measure := func() -> Dictionary:
		seed(4)
		gs.start_mission(SOTANOS)
		h["hp"] = int(h["hp_max"]) - 10
		var foe: Dictionary = gs.make_enemy("penado_encadenado", 1)
		if foe.is_empty():
			foe = gs.make_enemy("espanto", 1)
		var hurt: Dictionary = {"stress": 0}
		Stress.add_stress(hurt, 50)
		var out: Dictionary = {"foe_hp_pct": foe["hp_max"], "foe_dmg_pct": foe["dmg_mult"], "light_decay_pct": gs.mission_params["light_decay"],
			"stress_pct": hurt["stress"], "death_pct": -Resolver.death_save_chance({"stress": 0}), "pay_pct": -gs.loot_mult(),
			"hunger_moves": -gs.hunger_every(), "beds": -gs.roster_cap(),
			"cost_pct": [gs.item_price("gallo_pinto") * 10 + gs.item_price("agua_pipa"), gs.heal_cost(h), gs.activity_cost("iglesia", "rezo"), gs.camp_price("learn"), gs.gear_rank_cost(h, "weapon"), gs.skill_rank_cost(h, str(h["skill_ids"][0]))].reduce(func(a, b): return a + b, 0)}
		var before: int = gs.reliquias
		for _k in 200:
			gs.grant_reliquias(1)
		out["reliquias_pct"] = -(gs.reliquias - before)
		gs.reliquias = before
		var c0: int = gs.colones
		gs.apply_objective_rewards()
		out["paid"] = gs.colones - c0
		out["kit"] = gs.mission_provisions({}, SOTANOS, "full")
		gs.end_mission_abandon()
		return out
	gs.clauses = []
	var base: Dictionary = measure.call()
	for c in Clauses.all():
		gs.clauses = [str(c["id"])]
		var got: Dictionary = measure.call()
		for key in Clauses.EFFECT_KEYS:
			if c["effects"].has(key):
				_check(float(got[key]) > float(base[key]), "%s: %s %s -> %s" % [c["name"], key, base[key], got[key]])
			elif key != "reliquias_pct":
				_check(is_equal_approx(float(got[key]), float(base[key])), "%s leaves %s alone" % [c["name"], key])
		if c["effects"].has("pay_pct"):
			_check(int(got["paid"]) == int(round(int(base["paid"]) * (1.0 - int(c["effects"]["pay_pct"]) / 100.0))), "and the objective pays that much less (%d -> %d)" % [base["paid"], got["paid"]])
			_check(int(gs.mission_info({}, SOTANOS)["colones"]) == int(got["paid"]), "as the hub's card says")
		if c["effects"].has("hunger_moves"):
			_check(int(got["kit"]["gallo_pinto"]) > int(base["kit"]["gallo_pinto"]), "the advised kit has more food (%d -> %d)" % [base["kit"]["gallo_pinto"], got["kit"]["gallo_pinto"]])
	_check(is_equal_approx(Resolver.death_penalty, 0.0) and is_equal_approx(Stress.season_mult, 1.0), "the end of the expedition puts the shared rules back")
	gs.clauses = []


func _saved() -> void:
	gs.sign_clauses(["precio_de_turista", "what"])
	_check(gs.clauses == ["precio_de_turista"], "signing keeps what exists")
	var hints: Array = gs.HintsScript.hints().filter(func(x): return str(x["trigger"]) == "clauses").map(func(x): return str(x["id"]))
	_check(not hints.is_empty() and hints.all(func(id): return not gs.hints_seen.has(id)) and gs.hints_seen.has("semana"), "a second heir only gets the new hints")
	var d: Dictionary = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.clauses = []
	gs.apply_save_data(d)
	_check(gs.clauses == ["precio_de_turista"], "the clauses are in the save")
	d.erase("clauses")
	gs.apply_save_data(d)
	_check(gs.clauses.is_empty(), "a save without them is a first round")


func _slots_and_records() -> void:
	for n in [1, 2, 3]:
		for f in ["save_%d.json" % n, "save_%d.json.bak" % n]:
			DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(DIR.path_join("records.json"))
	DirAccess.remove_absolute(DIR.path_join("records.json.bak"))
	DirAccess.make_dir_recursive_absolute(DIR)
	svc.base_dir = DIR
	svc.enabled = true
	rec.path = DIR.path_join("records.json")
	rec.enabled = true
	rec.load_records()
	svc.start()
	_check(not svc.another_round_open(), "nobody has won: no Otra vuelta")
	svc.start_slot(1)
	_check(not svc.another_round_open(), "a campaign in progress does not open it")
	# An older save, won before the records existed.
	gs.story_flags["campaign_won"] = true
	gs.week = 60
	gs.colones = 9000
	var neighbour: Dictionary = gs.ResidentsScript.all()[0]
	gs.ResidentsScript.hear(gs.residents, str(neighbour["id"]), str(neighbour["steps"][0]["id"]), "", 60)
	_check(not (gs.residents["heard"] as Array).is_empty(), "the residents have talked in that one")
	var teller: Dictionary = gs.party[0]
	teller["resolve_level"] = 6
	var ending: Dictionary = gs.ClassQuestsScript.ending(str(teller["hero_id"]), "a")
	gs.ClassQuestsScript.state(teller).merge({"tries": 2, "retry": 55, "ending": "a", "owed": str(ending["item"]), "seen": true, "told": true}, true)
	gs.add_item(str(ending["item"]), 1)
	svc.save_game()
	_check((rec.get_record("wins", []) as Array).is_empty() and svc.another_round_open(), "an older won save opens it")
	_check(bool(rec.get_record("round_open", false)), "and it stays open if that save is deleted")
	# main.gd's path: an empty slot, the clauses, a save.
	var main = load("res://scenes/bootstrap/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await main._on_another_round(2, ["sin_apelacion", "doble_diezmo"])
	_check(svc.active_slot == 2 and gs.clauses == ["doble_diezmo", "sin_apelacion"] and gs.week == 1, "Otra vuelta starts in the empty slot with its clauses")
	_check(gs.colones == gs.BalanceScript.int_of("hub.start_colones") and gs.reliquias == 0 and gs.story_flags.is_empty() and gs.roster.size() == 4 and gs.building_levels.is_empty(), "nothing else comes along")
	_check((gs.residents["heard"] as Array).is_empty() and (gs.residents["chose"] as Dictionary).is_empty(), "the town's residents start their stories again")
	_check(gs.roster.all(func(h): return gs.ClassQuestsScript.state(h) == gs.ClassQuestsScript.clean(null, str(h["hero_id"]))) and gs.quest_news().is_empty()
		and gs.item_count(str(ending["item"])) == 0, "no hero has begun a personal quest, and no memento of the old ones is around")
	_check(Clauses.condena(svc.slot_info(2)["clauses"]) == 5 and Clauses.condena(svc.slot_info(1)["clauses"]) == 0, "slot 2's card knows its Condena")
	_check(int(svc.slot_info(1)["week"]) == 60 and bool(svc.slot_info(1)["won"]), "the won campaign is untouched")
	_check(main.find_child("ClausesChip", true, false) != null and main.find_child("ClausesChip", true, false).tooltip_text.contains(str(Clauses.get_clause("sin_apelacion")["name"])), "the hub shows the Condena and what was signed")
	# Winning it.
	gs.story_flags["finale_pending"] = true
	gs.week = 71
	gs.choose_ending("romper")
	var best: Dictionary = Clauses.best_win(rec.get_record("wins", []))
	_check(int(best.get("condena", 0)) == 5 and str(best.get("ending", "")) == "romper" and int(best.get("week", 0)) == 71, "the ending is recorded with its Condena")
	rec.load_records()
	_check(int(Clauses.best_win(rec.get_record("wins", [])).get("condena", 0)) == 5, "on disk")
	svc.save_game()
	await main._on_another_round(1, ["sin_apelacion"])
	_check(int(svc.slot_info(1)["week"]) == 60 and gs.week == 71, "a taken slot is refused and nothing changes")
	svc.start_slot(3)
	_check(svc.free_slot() == 0, "three campaigns")
	main.queue_free()
	await process_frame


func _title() -> void:
	var T = load("res://scripts/bootstrap/title_screen.gd")
	_check(T.menu_ids(true, true, true) == ["continue", "new", "round", "settings", "credits", "quit"], "the menu gets Otra vuelta after a win")
	var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	var asked: Array = []
	title.another_round_requested.connect(func(slot, ids): asked.append([slot, ids]))
	_check(title.button("round") != null, "the title shows it")
	var full = title.show_round()
	_check(full.name == "SlotsFull" and asked.is_empty(), "with the three slots taken it says so and starts nothing")
	full.hide()
	svc.delete_slot(3)
	title.refresh()
	var card = title.show_round()
	await process_frame
	_check(card.name == "RoundCard" and card.find_child("Condena", true, false).text.contains("0"), "the card opens at Condena 0")
	card.find_child("vigencia_prolongada", true, false).button_pressed = true
	card.find_child("cobro_por_la_fuerza", true, false).button_pressed = true
	card.find_child("viatico_recortado", true, false).button_pressed = true
	card.find_child("viatico_recortado", true, false).button_pressed = false
	_check(card.find_child("Condena", true, false).text.contains("5"), "the sum follows the ticks (%s)" % card.find_child("Condena", true, false).text)
	_check(card.find_child("Best", true, false) != null, "and the best Condena so far is there")
	card.confirmed.emit()
	_check(asked == [[3, ["vigencia_prolongada", "cobro_por_la_fuerza"]]], "it asks for the empty slot with the signed clauses")
	card.hide()
	title.queue_free()
	await process_frame


func _ending() -> void:
	gs.story_flags = {"finale_pending": true}
	gs.clauses = ["sin_apelacion", "cobro_por_la_fuerza", "vigencia_prolongada"]
	var end = load("res://scripts/expedition/ending_screen.gd").new()
	root.add_child(end)
	await process_frame
	end._choose("romper")
	await process_frame
	_check(end.find_child("AnotherRound", true, false) != null, "the last page offers Otra vuelta")
	_check(", ".join(end.stats_lines()).contains("8 (¡récord!)"), "and says the Condena is a record")
	var asked: Array = []
	end.another_round.connect(func(slot, ids): asked.append([slot, ids]))
	var card = end.show_round()
	card.find_child("sin_apelacion", true, false).button_pressed = true
	card.confirmed.emit()
	_check(asked == [[3, ["sin_apelacion"]]], "in the empty slot")
	card.hide()
	end.queue_free()
	await process_frame
	svc.start_slot(3)
	var end2 = load("res://scripts/expedition/ending_screen.gd").new()
	root.add_child(end2)
	await process_frame
	var full = end2.show_round()
	_check(full.name == "SlotsFull", "no empty slot: it says what to do, and nothing is deleted")
	full.hide()
	end2.queue_free()
	await process_frame
