extends SceneTree

## Announced attacks (P9-21, doc 05 §2.8): who announces, when it lands, and the four answers
## (Guard, stun, leaving its reach, killing the enemy).
##   godot --headless --path . -s tests/test_telegraph.gd

const TelegraphScript := preload("res://scripts/domain/telegraph.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const BadgeScript := preload("res://scripts/ui/intent_badge.gd")

var _fail: int = 0
var gs
var cc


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
	for h in gs.party:
		h["hp"] = h["hp_max"]
		h["dead"] = false
		h["statuses"] = {}
		h["stress"] = 0


## The boss `id` alone, armed for a boss fight, never missing and hitting for exactly `dmg`.
func _boss(id: String, dmg: int) -> Dictionary:
	var e: Dictionary = gs.make_enemy(id, 0)
	e["accuracy"] = 500
	e["crit"] = 0
	e["dmg_mult"] = 1.0
	e["stress_mult"] = 1.0
	_setup([e])
	TelegraphScript.arm(cc.enemies, false, true)
	cc._ended = false
	cc._round = 1
	var sk: Dictionary = TelegraphScript.skill_of(e)
	sk["damage"] = [dmg, dmg]
	sk.erase("applies")
	sk.erase("element")
	return e


func _calm(h: Dictionary) -> void:
	h["dodge"] = 0
	h["prot"] = 0
	h["stress_resist"] = 0
	h["hp_max"] = 100
	h["hp"] = 100
	h["guarding"] = false


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.start_mission()
	gs.mission_light = 100
	BalanceScript.override("telegraph.power_pct", 50)
	BalanceScript.override("combat.hit_max", 1.0)

	print("Who announces")
	var may: Dictionary = gs.make_enemy("mayordomo_hundido", 0)
	var man: Dictionary = gs.make_enemy("mandador_en_pena", 2, 1.25)
	var man2: Dictionary = gs.make_enemy("mandador_en_pena", 2)
	TelegraphScript.arm([man2, man], false, false)
	_check(TelegraphScript.reserved_id(man) == "" and TelegraphScript.reserved_id(man2) == "", "nobody in an ordinary fight")
	TelegraphScript.arm([man2, man], true, false)
	_check(TelegraphScript.reserved_id(man) == "rebajo_del_jornal" and TelegraphScript.reserved_id(man2) == "", "in an elite room only the elite (the one with the most PV)")
	TelegraphScript.arm([may], false, true)
	_check(TelegraphScript.reserved_id(may) == "pulso_de_oscuridad", "a boss does")
	gs.selected_difficulty_id = "campeon"
	var was: Dictionary = gs.mission_difficulty
	gs.mission_difficulty = {"id": "campeon"}
	var segua: Dictionary = gs.make_enemy("segua_boss", 0)
	gs.mission_difficulty = was
	gs.selected_difficulty_id = "aprendiz"
	_check(str(TelegraphScript.skill_of(segua).get("id", "")) == "galope_de_niebla", "a boss variant announces its own new skill")

	print("The roll")
	var e: Dictionary = _boss("segua_boss", 10)
	var seen: Dictionary = {"now": 0, "next": 0}
	for _i in 300:
		seen["now"] += 1 if str(cc._pick_enemy_skill(e).get("id", "")) == "relincho" else 0
		seen["next"] += 1 if str(cc._pick_enemy_skill(e, true).get("id", "")) == "relincho" else 0
	_check(int(seen["now"]) == 0 and int(seen["next"]) > 30, "the big one is never a surprise: only the roll for the next turn picks it (%d / %d of 300)" % [seen["now"], seen["next"]])
	e = _boss("mayordomo_hundido", 10)
	cc._round = 3
	cc._announce_next(e)
	_check(str(TelegraphScript.prepared(e).get("skill", {}).get("id", "")) == "pulso_de_oscuridad", "a skill on a beat (every 4 rounds) is announced the round before")
	e["speed"] = 90
	cc._round = 4
	cc._roll_initiative_queue()
	_check(is_same(cc._turn_queue[0]["actor"], e), "a blow on the whole party keeps the enemy's initiative")
	var aimed: Dictionary = cc.party[2]
	TelegraphScript.prepare(e, e["skills"][0], aimed)
	cc._roll_initiative_queue()
	var at := func(u): return cc._turn_queue.find_custom(func(x): return is_same(x["actor"], u))
	_check(at.call(e) == at.call(aimed) + 1, "an aimed one lands right after its hero plays, however fast the enemy is")
	TelegraphScript.clear(e)
	cc._round = 3
	cc._announce_next(e)
	var badge: Control = BadgeScript.for_enemy(e)
	_check(badge != null and badge.tooltip_text.contains("Pulso de oscuridad") and badge.tooltip_text.contains("toda la cuadrilla"), "the danger sign names the attack and whom it hits")
	badge.free()

	print("Guard")
	for h in gs.party:
		_calm(h)
	gs.party[1]["guarding"] = true
	await cc._enemy_turn(e)
	_check(int(gs.party[0]["hp"]) == 85 and int(gs.party[1]["hp"]) == 92, "10 +50%% = 15 to a hero, half (8) to one on guard, though it is magical (%d, %d)" % [gs.party[0]["hp"], gs.party[1]["hp"]])
	_check(int(gs.party[0]["stress"]) == 4 and int(gs.party[1]["stress"]) == 2, "Guard halves its stress too (%d, %d)" % [gs.party[0]["stress"], gs.party[1]["stress"]])
	_check(TelegraphScript.prepared(e).is_empty() and BadgeScript.for_enemy(e) == null, "then the sign goes away")

	print("Stun")
	e = _boss("mayordomo_hundido", 10)
	for h in gs.party:
		_calm(h)
	TelegraphScript.prepare(e, TelegraphScript.skill_of(e))
	StatusEffectsScript.apply(e, "aturdido", 1, 0, {"ignore_resist": true})
	var acted: bool = await cc._enemy_turn(e)
	_check(not acted and TelegraphScript.prepared(e).is_empty() and gs.party.all(func(h): return int(h["hp"]) == 100), "stunning it cancels the attack")

	print("Out of reach")
	e = _boss("notario_de_la_tinta", 10)  # Tinta que no seca reaches positions 1-3
	for h in gs.party:
		_calm(h)
	var aim: Dictionary = gs.party[2]
	TelegraphScript.prepare(e, TelegraphScript.skill_of(e), aim)
	await cc._enemy_turn(e)
	_check(int(aim["hp"]) == 85, "a hero who stays put takes it")
	aim["hp"] = 100
	TelegraphScript.prepare(e, TelegraphScript.skill_of(e), aim)
	cc._swap_units(cc.party, cc.hero_units, aim, gs.party[3])
	await cc._enemy_turn(e)
	_check(gs.party.all(func(h): return int(h["hp"]) == 100), "a hero who left its positions makes it miss everyone")
	TelegraphScript.prepare(e, TelegraphScript.skill_of(e), aim)
	aim["dead"] = true
	await cc._enemy_turn(e)
	_check(gs.party.filter(func(h): return int(h["hp"]) == 85).size() == 1, "if its target died it takes another")
	aim["dead"] = false

	print("Mirror images")
	BalanceScript.reset()
	var img: Dictionary = gs.make_enemy("segua_boss", 0)
	_setup([img])
	TelegraphScript.arm(cc.enemies, false, true)
	cc._spawn_clones(img, {"count": 1, "hp_pct": 15})
	_check(cc.enemies.size() == 2 and TelegraphScript.reserved_id(cc.enemies[1]) == "" and TelegraphScript.skill_of(cc.enemies[1]).is_empty(), "a mirror image announces nothing")

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)
