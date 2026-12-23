extends SceneTree

## Hero engine for the new classes (P6-04, doc 03 nos. 11-16): self_move (lunge / step back),
## after_move bonuses, multi-target attacks, armor pierce, the bonus against large enemies,
## on_kill heals, the trinket boost, expedition buffs (trap disarm, drops, scouting) and the
## tooltip lines.
##   godot --headless --path . -s tests/test_hero_engine.gd

const BalanceScript := preload("res://scripts/domain/balance.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const TrapRulesScript := preload("res://scripts/domain/trap_rules.gd")
# Loaded at run time: these scripts use the GameState autoload, unknown while this file compiles.
var CombatControllerScript
var SkillButtonScript

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	Engine.time_scale = 20.0
	_run.call_deferred()


func _run() -> void:
	await process_frame
	CombatControllerScript = load("res://scripts/combat/combat_controller.gd")
	SkillButtonScript = load("res://scripts/ui/skill_button.gd")
	_test_static()
	_test_tooltips()
	await _test_combat()
	_test_expedition_buffs()
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _test_static() -> void:
	print("Rules")
	_check(CombatControllerScript.pierced_prot(40, 50) == 20, "pierce 50% of 40 protection leaves 20")
	_check(CombatControllerScript.pierced_prot(40, 0) == 40 and CombatControllerScript.pierced_prot(40, 100) == 0, "no pierce keeps it; 100% removes it")
	_check(CombatControllerScript.hits_enemy({"kind": "attack", "target": "enemies"}), "a multi-target attack hits the enemy side")


func _test_tooltips() -> void:
	print("Tooltips")
	var body: String = SkillButtonScript.body_for({"kind": "attack", "damage_min": 2, "damage_max": 4, "target": "enemies",
		"self_move": -1, "after_move": {"crit": 20}, "pierce_pct": 50, "vs_large_pct": 40,
		"on_kill": {"heal_min": 2, "heal_max": 4, "marked_only": true}})
	for want in ["Avanza 1 posición", "Si se movió: +20", "Ignora 50% de protección", "+40% de daño a enemigos grandes",
			"Si mata a un fichado: cura 2–4 PV", "todos los enemigos a su alcance"]:
		_check(body.contains(want), "attack tooltip says '%s'" % want)
	var buff: String = SkillButtonScript.body_for({"kind": "buff", "target": "self", "trinket_boost_pct": 50, "turns": 3,
		"expedition_buff": {"name": "Herramienta fina", "mods": {"trap_pct": 20}, "fights": 2}})
	_check(buff.contains("Potencia los accesorios un 50% (3 turnos)"), "buff tooltip shows the trinket boost")
	_check(buff.contains("Por 2 peleas: +20 % desarmar trampas"), "buff tooltip shows the expedition buff")


func _wait_hero(cc) -> Dictionary:
	for i in 900:
		await process_frame
		if not cc.active_hero().is_empty():
			return cc.active_hero()
	return {}


func _test_combat() -> void:
	print("Combat")
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	load("res://scripts/domain/balance.gd").override("arenas.chance", 0.0)  # P9-22 has its own test
	gs.start_mission()
	var node_id: String = ""
	for id in gs.mission_nodes_index:
		if str(gs.mission_nodes_index[id].get("type", "")) == "combat":
			node_id = str(id)
			break
	var nd: Dictionary = gs.mission_nodes_index[node_id]
	nd["enemy_ids"] = ["peon_penado", "murcielago_bodega", "peon_penado"]
	nd.erase("is_elite")
	nd.erase("is_boss")
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	screen._start_combat(node_id)
	var cc = screen._combat
	cc.instant = true
	var hero: Dictionary = await _wait_hero(cc)
	_check(not hero.is_empty(), "a hero's turn comes up")
	if hero.is_empty():
		return
	for e in cc.enemies:
		e["hp_max"] = 999
		e["hp"] = 999
		e["dodge"] = -500
		e["skills"] = []
	BalanceScript.override("combat.hit_min", 1.0)
	BalanceScript.override("combat.hit_max", 1.0)
	var party: Array = cc.party
	var h2: Dictionary = party[1]

	# self_move: a lunge from position 2 to 1, a step back again; Amarrado holds.
	var lunge := {"id": "t_lunge", "name": "Derrape", "kind": "attack", "damage_min": 1, "damage_max": 1, "self_move": -1}
	await cc._self_move(h2, -1)
	_check(cc.position_of(h2) == 1, "self_move -1: position 2 → 1")
	_check(bool(h2.get("_moved", false)) and bool(party[1].get("_moved", false)), "both heroes that changed place are flagged as moved")
	await cc._self_move(h2, 1)
	_check(cc.position_of(h2) == 2, "self_move +1: back to position 2")
	StatusEffectsScript.apply(h2, "amarrado", 2, 0, {"ignore_resist": true})
	await cc._self_move(h2, -1)
	_check(cc.position_of(h2) == 2, "Amarrado: no self_move")
	StatusEffectsScript.remove(h2, "amarrado")

	# after_move: the crit only comes when the hero moved.
	BalanceScript.override("combat.crit_cap", 1.0)
	var blind := {"id": "t_blind", "name": "Punto Ciego", "kind": "attack", "damage_min": 1, "damage_max": 1, "after_move": {"crit": 1000}}
	var saved_crit: int = int(h2.get("crit", 5))
	h2["crit"] = -500
	var foe: Dictionary = cc.enemies[0]
	foe.erase("_crit_hit")
	cc._resolve_hero_attack(h2, blind, [foe], false)
	_check(not foe.has("_crit_hit"), "after_move: no bonus when the hero didn't move")
	cc._resolve_hero_attack(h2, blind, [foe], true)
	_check(foe.has("_crit_hit"), "after_move: crit +1000 after moving → a crit")
	h2["crit"] = saved_crit
	foe.erase("_crit_hit")
	BalanceScript.override("combat.crit_cap", 0.0)

	# Multi-target: every enemy in reach takes a hit.
	var net := {"id": "t_net", "name": "Red Enredada", "kind": "attack", "target": "enemies", "damage_min": 3, "damage_max": 3, "target_ranks": [1, 2, 3]}
	var before: Array = cc.enemies.map(func(e): return int(e["hp"]))
	cc._resolve_hero_attack(h2, net, cc.targets_for(net), false)
	var hit: int = 0
	for k in cc.enemies.size():
		if int(cc.enemies[k]["hp"]) < int(before[k]):
			hit += 1
	_check(hit == cc.targets_for(net).size() and hit == 3, "Red Enredada hits all %d enemies in reach" % hit)

	# Pierce and vs_large_pct, measured against a plain hit in the same state (Luz, buffs…).
	var plain_hit := {"id": "t", "name": "t", "kind": "attack", "damage_min": 10, "damage_max": 10}
	var base: int = _dmg(cc, h2, plain_hit, foe)
	foe["prot"] = 50
	var armored: int = _dmg(cc, h2, plain_hit, foe)
	var pierced: int = _dmg(cc, h2, {"id": "t", "name": "t", "kind": "attack", "damage_min": 10, "damage_max": 10, "pierce_pct": 100}, foe)
	_check(armored < base and pierced == base, "pierce 100%% ignores the protection (%d / %d armored / %d pierced)" % [base, armored, pierced])
	foe["prot"] = 0
	foe["size"] = 2
	var large: int = _dmg(cc, h2, {"id": "t", "name": "t", "kind": "attack", "damage_min": 10, "damage_max": 10, "vs_large_pct": 50}, foe)
	_check(absi(large - int(round(base * 1.5))) <= 1, "vs_large_pct 50 on a size-2 enemy: %d → %d" % [base, large])
	foe["size"] = 1

	# on_kill with marked_only: heals only on a marked kill.
	var calm := {"id": "t_calm", "name": "Aguas Tranquilas", "kind": "attack", "damage_min": 50, "damage_max": 50,
		"on_kill": {"heal_min": 5, "heal_max": 5, "marked_only": true}}
	h2["hp"] = 1
	foe["hp"] = 10
	cc._resolve_hero_attack(h2, calm, [foe], false)
	_check(bool(foe.get("dead", false)) and int(h2["hp"]) == 1, "on_kill marked_only: an unmarked kill heals nothing")
	var foe2: Dictionary = cc.enemies[1]
	foe2["hp"] = 10
	StatusEffectsScript.apply(foe2, "fichado", 3, 0)
	cc._resolve_hero_attack(h2, calm, [foe2], false)
	_check(bool(foe2.get("dead", false)) and int(h2["hp"]) == 6, "on_kill marked_only: a marked kill heals 5 (hp %d)" % int(h2["hp"]))

	# Trinket boost: a Chiva of 50% of the accessory bonuses.
	h2["equipment"] = {"accessory1": _accessory_with(gs, "crit"), "accessory2": ""}
	var acc_bonus: Dictionary = gs.get_item(str(h2["equipment"]["accessory1"])).get("bonus", {})
	var tm: Dictionary = CombatControllerScript.trinket_boost_mods(h2, 50)
	_check(tm.has("crit") and int(tm["crit"]) == int(round(int(acc_bonus["crit"]) * 0.5)), "trinket boost 50%%: crit %s from %s" % [tm, acc_bonus])
	var polish := {"id": "t_polish", "name": "Pulido de Reliquia", "kind": "buff", "target": "ally", "trinket_boost_pct": 50, "turns": 3}
	cc._resolve_support(h2, polish, h2)
	_check(StatusEffectsScript.has(h2, "chiva") and StatusEffectsScript.stat(h2, "crit") >= int(tm["crit"]), "Pulido de Reliquia gives a Chiva with those mods")

	# expedition_buff: a camp-style buff; casting again replaces it.
	var tool := {"id": "t_tool", "name": "Herramienta Fina", "kind": "buff", "target": "party",
		"expedition_buff": {"name": "Herramienta fina", "mods": {"trap_pct": 25}, "fights": 2}}
	cc._resolve_support(h2, tool, {})
	cc._resolve_support(h2, tool, {})
	var n: int = party[0].get("camp_buffs", []).filter(func(b): return str(b.get("name", "")) == "Herramienta fina").size()
	_check(n == 1 and StatusEffectsScript.stat(party[0], "trap_pct") == 25, "expedition_buff on the party, not stacked (%d)" % n)
	BalanceScript.reset()
	BalanceScript.override("arenas.chance", 0.0)
	screen.queue_free()
	await process_frame


## Damage one attack does to `foe` (always hits in this test; no crits).
func _dmg(cc, hero: Dictionary, skill: Dictionary, foe: Dictionary) -> int:
	var hp0: int = int(foe["hp"])
	cc._resolve_hero_attack(hero, skill, [foe], false)
	return hp0 - int(foe["hp"])


## An accessory id with a positive `stat` bonus.
func _accessory_with(gs, stat: String) -> String:
	for id in gs._items_by_id:
		var it: Dictionary = gs._items_by_id[id]
		if str(it.get("slot", "")) == "accessory" and not bool(it.get("cursed", false)) and int(it.get("bonus", {}).get(stat, 0)) > 0:
			return str(id)
	return ""


func _test_expedition_buffs() -> void:
	print("Expedition buffs")
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.start_mission()
	var trap: Dictionary = TrapRulesScript.get_trap("vigas_inestables")
	var base: int = TrapRulesScript.disarm_chance(trap, gs.party, 100)
	gs.party[2]["camp_buffs"] = [{"name": "Herramienta fina", "mods": {"trap_pct": 10}, "fights": 2}]
	var up: int = TrapRulesScript.disarm_chance(trap, gs.party, 100)
	_check(up == mini(base + 10, TrapRulesScript.num("disarm_max")), "trap_pct +10 raises Desarmar (%d → %d)" % [base, up])
	var m0: float = gs.drop_mult()
	gs.party[1]["camp_buffs"] = [{"name": "Negocio redondo", "mods": {"loot_pct": 50}, "fights": 2}]
	_check(is_equal_approx(gs.drop_mult(), m0 * 1.5), "loot_pct 50 raises the drop multiplier ×1.5")
	_check(gs.scout_chance() == 0, "no scouting without a buff")
	gs.party[0]["camp_buffs"] = [{"name": "Vista de águila", "mods": {"scout_pct": 500}, "fights": 2}]
	_check(gs.scout_chance() == BalanceScript.int_of("scouting.max_pct"), "scout chance is capped by scouting.max_pct")
	BalanceScript.override("scouting.max_pct", 100)
	var target: String = str(gs.mission_neighbors()[0])
	var seen: int = gs.scouted_node_ids.size()
	gs.move_to_node(target)
	_check(gs.scouted_node_ids.size() > seen and gs.pending_scout_note != "", "scout 100%: entering a new room reveals rooms beyond it")
	BalanceScript.reset()
	BalanceScript.override("arenas.chance", 0.0)
