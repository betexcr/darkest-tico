extends SceneTree

## Fights where the place matters (P9-22, doc 05 §1): when one happens, what each rule does to
## both sides, and where it shows.
##   godot --headless --path . -s tests/test_arenas.gd

const ArenaScript := preload("res://scripts/domain/arena.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")

var _fail: int = 0
var gs
var cc
var said: Array = []


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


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


func _setup(foes: Array) -> void:
	if cc != null:
		cc.queue_free()
	cc = load("res://scripts/combat/combat_controller.gd").new()
	cc.instant = true
	root.add_child(cc)
	cc.party = gs.party
	cc.enemies = foes
	cc.hero_units = gs.party.map(func(h): return StubUnit.new(h))
	cc.enemy_units = foes.map(func(e): return StubUnit.new(e))
	cc.enemy_spawner = func(e: Dictionary): return StubUnit.new(e)
	cc._ended = false
	cc._round = 1
	cc.logged.connect(func(t, _c): said.append(str(t)))
	for h in gs.party:
		h["hp"] = h["hp_max"]
		h["dead"] = false
		h["statuses"] = {}
		h["stress"] = 0


func _foes(n: int) -> Array:
	var out: Array = []
	for i in n:
		var e: Dictionary = gs.make_enemy("peon_penado", i)
		e["hp"] = 50
		e["hp_max"] = 50
		e["elements"] = {}
		e["status_resist"] = {}
		out.append(e)
	return out


## A real fight start in `region`; returns the arena it drew.
func _start(elite: bool, boss: bool, ambush: bool = false) -> Dictionary:
	var foes: Array = _foes(2)
	_setup(foes)
	cc.start(gs.party, foes, cc.hero_units, cc.enemy_units, elite, boss, ambush)
	return cc.arena


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.start_mission("res://data/regions/bosque.json")
	gs.mission_light = 100
	seed(11)

	print("When")
	BalanceScript.override("arenas.chance", 1.0)
	var a: Dictionary = _start(false, false)
	_check(str(a.get("region", "")) == "bosque", "an ordinary fight draws one of its region's places (%s)" % a.get("id", "-"))
	_check(said.any(func(l): return l.begins_with(str(a["name"]) + ":")), "and says so before the first turn")
	cc._close_fight()
	_check(cc.arena.is_empty() and not gs.party.any(func(h): return h.has("_arena_mods")), "nothing of it stays after the fight")
	_check(_start(true, false).is_empty() and _start(false, true).is_empty() and _start(false, false, true).is_empty(), "never with an elite, a boss or an ambush")
	BalanceScript.override("arenas.chance", 0.3)
	var hits: int = 0
	for i in 1000:
		hits += 0 if ArenaScript.draw("bosque", randf(), randf()).is_empty() else 1
	_check(hits > 240 and hits < 360, "about the share in balance.json (%d of 1000)" % hits)
	_check(ArenaScript.draw("porton", 0.0, 0.0).is_empty(), "the Portón has none")

	print("Positions")
	var foes: Array = _foes(4)
	_setup(foes)
	cc.arena = ArenaScript.get_arena("neblina")
	ArenaScript.refresh(cc.arena, [cc.party, cc.enemies])
	var dodge := func(u): return StatusEffectsScript.stat(u, "dodge")
	_check(dodge.call(cc.party[2]) - dodge.call(cc.party[0]) == 10 and dodge.call(foes[3]) == 10 and dodge.call(foes[0]) == 0, "Neblina hides positions 3 and 4 of both sides")
	var back: Dictionary = foes[3]
	await cc._force_move(back, {"move_target": -3})
	_check(is_same(cc.enemies[0], back) and dodge.call(back) == 0, "pulled to the front it loses the cover at once")

	print("Pushes")
	foes = _foes(3)
	_setup(foes)
	cc.arena = ArenaScript.get_arena("piso_podrido")
	var pushed: Dictionary = foes[0]
	await cc._force_move(pushed, {"move_target": 1})
	_check(int(pushed["hp"]) >= 45 and int(pushed["hp"]) <= 47, "a pushed enemy goes through the floor (%d of 50 PV)" % int(pushed["hp"]))
	var h: Dictionary = cc.party[0]
	h["status_resist"] = {}
	h["hp"] = 2
	cc._arena_harm(h, true, cc.arena["on_move"])
	_check(int(h["hp"]) == 1 and not bool(h.get("al_borde", false)), "a hero never goes below 1 PV because of the place")

	print("Rounds")
	foes = _foes(2)
	_setup(foes)
	cc.arena = ArenaScript.get_arena("canal_en_llamas")
	var hot := func(r: int): return not ArenaScript.round_rule(cc.arena, r).is_empty()
	_check(not hot.call(1) and hot.call(2) and not hot.call(3) and hot.call(4), "from round 2, every 2 rounds")
	cc._round = 2
	var hp0: int = int(cc.party[0]["hp"])
	cc._arena_round()
	_check(int(cc.party[0]["hp"]) < hp0 and int(cc.party[1]["hp"]) == int(cc.party[1]["hp_max"]) and int(foes[0]["hp"]) < 50 and int(foes[1]["hp"]) == 50, "the fire burns the front of both sides")
	hp0 = int(cc.party[0]["hp"])
	cc.party[0]["guarding"] = true
	cc._arena_round()
	_check(int(cc.party[0]["hp"]) == hp0, "a hero on Guard is spared")
	cc.party[0]["guarding"] = false
	foes[0]["hp"] = 1
	cc._arena_round()
	_check(bool(foes[0]["dead"]), "an enemy it can kill")
	cc.arena = ArenaScript.get_arena("campanadas")
	cc.party[2]["stress"] = 0
	cc._arena_round()
	_check(int(cc.party[2]["stress"]) > 0, "Campanadas stresses the heroes")
	_check(cc._elemental(100, "fuego", {"elements": {}}) == 100, "no elements here")
	cc.arena = ArenaScript.get_arena("canal_en_llamas")
	_check(cc._elemental(100, "fuego", {"elements": {"fuego": 1.5}}) == 180, "fire hits harder in the burning cane, on top of a weakness")

	print("What the player sees")
	var Chip = load("res://scripts/ui/arena_chip.gd")
	var stage := Control.new()
	root.add_child(stage)
	for ar in ArenaScript.all():
		var tip: String = Chip.tooltip_for(ar)
		_check(tip.begins_with(str(ar["name"])) and tip.contains(str(ar["hint"])) and tip.split("\n").size() >= 4, "%s: %s" % [ar["name"], " / ".join(tip.split("\n").slice(2, -1))])
	Chip.show_on(stage, ArenaScript.get_arena("neblina"))
	_check(stage.get_node("ArenaChip").tooltip_text.contains("10 de esquiva") or stage.get_node("ArenaChip").tooltip_text.contains("squiva"), "the chip's tooltip has the numbers")
	Chip.show_on(stage, {})
	_check(stage.get_node_or_null("ArenaChip") == null, "the chip leaves with the fight")
	stage.queue_free()
	_check((load("res://scripts/ui/glossary_card.gd").entry("lugares").get("bullets", []) as Array).size() >= ArenaScript.all().size(), "the Glosario lists every place")

	BalanceScript.reset()
	print("\nALL PASSED" if _fail == 0 else "\n%d FAILED" % _fail)
	quit(1 if _fail > 0 else 0)
