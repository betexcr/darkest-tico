extends SceneTree

## Trinket sets (P9-50): every set in data/item_sets.json has two ordinary Feria pieces,
## turns on with both worn and only then, and adds exactly its bonus. Cursed trinkets
## (P9-51): every curse rule of scripts/domain/curse_rules.gd does what its card says, in the
## real combat controller, the hunger stop and the camp.
##   godot --headless --path . -s tests/test_trinkets.gd

const ItemSetsScript := preload("res://scripts/domain/item_sets.gd")
const CurseRulesScript := preload("res://scripts/domain/curse_rules.gd")
const CampingScript := preload("res://scripts/domain/camping_system.gd")
const ItemEffectsScript := preload("res://scripts/domain/item_effects.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const CONTROLLER_PATH := "res://scripts/combat/combat_controller.gd"

var _fail: int = 0


## Stand-in for BattleUnit: same calls, nothing drawn.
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

	func play_heal(_h: int = 0, _s: int = 0) -> void:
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


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	_sets(gs)
	_cursed_data(gs)
	_curse_meals(gs)
	_curse_heals(gs)
	_curse_fights(gs)
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _sets(gs) -> void:
	print("Trinket sets")
	var sets: Array = ItemSetsScript.all()
	_check(sets.size() >= 8, "at least 8 sets (%d)" % sets.size())
	var h: Dictionary = gs.party[0]
	for sd in sets:
		var sid: String = str(sd["id"])
		var pieces: Array = gs.all_item_ids().filter(func(i): return str(gs.get_item(str(i)).get("set", "")) == sid)
		_check(pieces.size() == ItemSetsScript.pieces(sd), "%s: %s" % [sid, ", ".join(PackedStringArray(pieces))])
		_check(pieces.all(func(i): return gs.shop_of(str(i)) == "feria" and not gs.is_cursed(str(i)) and not gs.is_infernal(str(i))), "  ordinary pieces, sold at the Feria")
		h["equipment"] = {"accessory1": pieces[0]}
		gs.recompute_stats(h)
		var one: Dictionary = _stats(h)
		_check(gs.hero_sets(h).all(func(s): return not bool(s["on"])), "  one piece: off")
		h["equipment"] = {"accessory1": pieces[0], "accessory2": pieces[1]}
		gs.recompute_stats(h)
		var both: Dictionary = _stats(h)
		var second: Dictionary = gs.get_item(str(pieces[1])).get("bonus", {})
		var want: Dictionary = sd.get("bonus", {})
		var ok: bool = bool(gs.hero_sets(h)[0]["on"])
		for k in one:
			ok = ok and int(both[k]) - int(one[k]) == int(second.get(k, 0)) + int(want.get(k, 0))
		_check(ok, "  both pieces: on, and exactly its bonus on top of the pieces (%s)" % ", ".join(gs.set_bonus_lines(sd)))
	h["equipment"] = {}
	gs.recompute_stats(h)


func _stats(h: Dictionary) -> Dictionary:
	return {"damage": h["dmg_bonus"], "accuracy": h["accuracy"], "crit": h["crit"], "dodge": h["dodge"], "speed": h["speed"],
		"hp_max": h["hp_max"], "prot": h["prot"], "stress_resist": h["stress_resist"]}


func _cursed_data(gs) -> void:
	print("Cursed trinkets: data and cards")
	var cursed: Array = gs.all_item_ids().filter(func(i): return gs.is_cursed(str(i)))
	var ruled: Array = cursed.filter(func(i): return gs.get_item(str(i)).get("curse", null) is Dictionary)
	_check(cursed.size() >= 15, "at least 15 cursed accessories (%d)" % cursed.size())
	_check(ruled.size() >= 5, "at least 5 change a rule (%d)" % ruled.size())
	var card = load("res://scripts/ui/tooltip_card.gd")
	var used: Dictionary = {}
	for i in ruled:
		var curse: Dictionary = gs.get_item(str(i))["curse"]
		for k in curse:
			used[k] = true
		var tip: Array = gs.item_tooltip_parts(str(i))["stats"]
		var bad: Array = tip.filter(func(l): return str(l).begins_with("Maldición") and card.is_bad_line(str(l)))
		_check(bad.size() == curse.size(), "  %s says its curse, in red: %s" % [i, ", ".join(PackedStringArray(bad))])
	_check(used.size() == CurseRulesScript.FLAGS.size() + CurseRulesScript.NUMBERS.size(), "every curse rule is used by some trinket")
	var m: Dictionary = CurseRulesScript.merge([{"curse": {"no_guard": true, "party_stress": 3}}, {"curse": {"party_stress": 2}}, {"id": "x"}])
	_check(bool(m["no_guard"]) and int(m["party_stress"]) == 5, "two curses add up")


func _wear(gs, h: Dictionary, id: String) -> void:
	h["equipment"] = {"accessory1": id} if id != "" else {}
	gs.recompute_stats(h)


func _reset(gs) -> void:
	for h in gs.party:
		_wear(gs, h, "")
		h["hp"] = int(h["hp_max"])
		h["stress"] = 0
		h["dead"] = false
		h["al_borde"] = false


func _curse_meals(gs) -> void:
	print("Cuchara del Duende: eats for two")
	_reset(gs)
	var h: Dictionary = gs.party[0]
	_check(CampingScript.travel_meal_cost(gs.party) == 4, "4 gallo pinto for 4 heroes")
	_wear(gs, h, "cuchara_del_duende")
	_check(CampingScript.travel_meal_cost(gs.party) == 5, "5 with the spoon")
	var feast: Dictionary = CampingScript.meals().filter(func(x): return int(x.get("food", 0)) == 4)[0]
	_check(CampingScript.meal_cost(feast, gs.party) == 5, "the camp meal costs one more too")
	h["hp"] = int(h["hp_max"])
	for k in range(1, 4):
		gs.party[k]["hp"] = int(gs.party[k]["hp_max"]) - 5
	var have: int = gs.item_count("gallo_pinto")
	if have < 5:
		gs.add_item("gallo_pinto", 5 - have)
	have = gs.item_count("gallo_pinto")
	gs.travel_meal(4)
	_check(gs.item_count("gallo_pinto") == have - 3, "4 shared: the other three eat, nothing is wasted (%d eaten)" % (have - gs.item_count("gallo_pinto")))
	_check(int(h["hp"]) < int(h["hp_max"]) and int(h["stress"]) > 0, "…and the one who eats for two goes hungry")
	_reset(gs)
	_check(CurseRulesScript.of(h).is_empty(), "taken off: no curse left")


func _curse_heals(gs) -> void:
	print("Clavo de ataúd: heals give less")
	_reset(gs)
	var h: Dictionary = gs.party[0]
	_wear(gs, h, "clavo_de_ataud")
	var left: float = 1.0 + int(gs.get_item("clavo_de_ataud")["curse"]["heal_pct"]) / 100.0
	_check(left > 0.0 and left < 1.0, "heals are cut to %d%%" % int(round(left * 100.0)))
	h["hp"] = 1
	ItemEffectsScript.apply_to_hero({"effects": {"heal": 10}}, h)
	_check(int(h["hp"]) == 1 + int(round(10 * left)), "a 10 PV item heals less (%d)" % (int(h["hp"]) - 1))
	h["hp"] = 1
	CampingScript.heal_pct(h, 50)
	_check(int(h["hp"]) == 1 + int(round(round(int(h["hp_max"]) * 0.5) * left)), "so does a camp meal (%d)" % int(h["hp"]))
	h["hp"] = 1
	gs.apply_event_outcome({"heal_party": 4})
	_check(int(h["hp"]) == 1 + int(round(4 * left)), "and a curio's +4 (%d)" % (int(h["hp"]) - 1))
	CampingScript.heal_pct(h, -10)
	_check(int(h["hp"]) >= 1, "hunger is not changed by it")
	_reset(gs)


## Starts a fight with party[k] wearing `id`; the first turn is `actor`'s if given.
func _fight(gs, k: int, id: String, actor: int = -1):
	_reset(gs)
	_wear(gs, gs.party[k], id)
	if actor >= 0:
		gs.party[actor]["speed"] = 100
	gs.mission_light = 90
	gs.colones = 1000
	var foe: Dictionary = gs.make_enemy("espanto", 0)
	foe["speed"] = -50
	foe["hp"] = 500
	foe["hp_max"] = 500
	var cc = load(CONTROLLER_PATH).new()
	cc.instant = true
	root.add_child(cc)
	cc.start(gs.party, [foe], gs.party.map(func(h): return StubUnit.new(h)), [StubUnit.new(foe)], false, false)
	return cc


func _curse_fights(gs) -> void:
	print("Curses in a fight")
	gs.start_mission()
	var a: Dictionary = gs.party[0]
	var cc = _fight(gs, 0, "herradura_al_reves", 0)
	_check(is_same(cc.active_hero(), a), "the wearer acts first")
	cc.guard()
	_check(not bool(a.get("guarding", false)) and not is_same(cc.active_hero(), a), "Herradura: no Guardia (a stray call only waits)")
	cc.free()

	var back: Dictionary = gs.party[3]
	cc = _fight(gs, 3, "cencerro_de_la_carreta")
	_check(FormationScript.position_of(back, cc.party) == 3, "Cencerro: the wearer starts one position further forward (4 to 3)")
	var aligned: bool = true
	for k in cc.party.size():
		aligned = aligned and is_same(cc.hero_units[k].data, cc.party[k])
	_check(aligned, "…and the stage units follow")
	cc.free()
	gs.party.erase(back)
	gs.party.append(back)

	cc = _fight(gs, 1, "as_del_tahur", 0)
	_check(not cc.can_retreat(), "As del tahúr: no retreat while the wearer lives")
	gs.party[1]["dead"] = true
	_check(cc.can_retreat(), "…and a way out once they fall")
	cc.free()

	cc = _fight(gs, 0, "linterna_tragaluz")
	_check(gs.mission_light == 90 - int(gs.get_item("linterna_tragaluz")["curse"]["light_per_fight"]), "Linterna tragaluz: Luz %d" % gs.mission_light)
	cc.free()
	cc = _fight(gs, 0, "pagare_del_prestamista")
	_check(gs.colones == 1000 - int(gs.get_item("pagare_del_prestamista")["curse"]["colones_per_fight"]), "Pagaré: %d ₡ left" % gs.colones)
	cc.free()
	cc = _fight(gs, 0, "trapo_de_torear")
	_check(StatusEffectsScript.has(gs.party[0], "fichado"), "Trapo de torear: starts Fichado")
	cc.free()
	cc = _fight(gs, 0, "muneca_de_la_llorona")
	_check(int(gs.party[0]["stress"]) == 0 and gs.party.slice(1).all(func(h): return int(h["stress"]) > 0), "Muñeca de la Llorona: the others gain stress, the wearer none")
	cc.free()

	var healer: int = 0
	for k in gs.party.size():
		if str(gs.party[k]["hero_id"]) == "abuela":
			healer = k
	var ab: Dictionary = gs.party[healer]
	cc = _fight(gs, healer, "rencor_embotellado")
	var skills: Array = ab["skill_ids"].map(func(s): return gs.hero_skill(ab, str(s)))
	_check(skills.any(func(s): return str(s["kind"]) != "attack") and skills.all(func(s): return str(s["kind"]) == "attack" or not cc.skill_usable(ab, s)), "Rencor embotellado: only attacks")
	_check(skills.any(func(s): return str(s["kind"]) == "attack" and cc.skill_usable(ab, s)), "…and those still work")
	cc.free()
	_reset(gs)
	gs.end_mission_abandon()
