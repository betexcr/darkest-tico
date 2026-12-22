extends SceneTree

## Class combos (P9-20, doc 01 §2.6): who opens, who finishes, what it pays and where it shows.
##   godot --headless --path . -s tests/test_combos.gd

const CombosScript := preload("res://scripts/domain/combos.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")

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
	cc._ended = false
	cc._round = 1
	for h in gs.party:
		h["hp"] = h["hp_max"]
		h["dead"] = false
		h["statuses"] = {}
		h["stress"] = 0


## A foe with plenty of PV that is always hit.
func _foe() -> Dictionary:
	var e: Dictionary = gs.make_enemy("segua_boss", 0)
	e["hp"] = 5000
	e["hp_max"] = 5000
	e["dodge"] = -500
	e["prot"] = 0
	e["elements"] = {}
	e["status_resist"] = {}
	e["statuses"] = {}
	e.erase("_openings")
	return e


func _hero(cls: String, uid: int) -> Dictionary:
	var h: Dictionary = gs._instantiate_hero(gs.get_hero_template(cls))
	h["uid"] = uid
	h["crit"] = -500
	return h


## `skill` of `hero` with fixed damage and sure statuses.
func _skill(hero: Dictionary, id: String, dmg: int = 100) -> Dictionary:
	var sk: Dictionary = gs.hero_skill(hero, id).duplicate(true)
	sk["damage_min"] = dmg
	sk["damage_max"] = dmg
	var aps = sk.get("applies", null)
	for ap in (aps if aps is Array else [aps]):
		if ap is Dictionary:
			ap["chance"] = 1.0
	return sk


func _hit(hero: Dictionary, sk: Dictionary, e: Dictionary) -> int:
	var was: int = int(e["hp"])
	cc._resolve_hero_attack(hero, sk, [e])
	return was - int(e["hp"])


func _run() -> void:
	gs = root.get_node("GameState")
	await process_frame
	gs.reset_party_from_catalog()
	gs.start_mission()
	gs.mission_light = 100
	seed(7)
	BalanceScript.override("combat.hit_max", 1.0)
	var tec: Dictionary = _hero("tecnologo", 901)
	var cur: Dictionary = _hero("curandero", 902)
	var med: Dictionary = _hero("medica_josefina", 903)
	var cam: Dictionary = _hero("campesino", 904)
	gs.party.assign([cam, cur, med, tec])

	print("Data")
	_check(CombosScript.all().size() >= 12, "at least 12 combos (%d)" % CombosScript.all().size())

	print("Opening and finishing")
	var e: Dictionary = _foe()
	_setup([e])
	var zap: Dictionary = _skill(tec, "corrientazo")
	_check(CombosScript.ready(tec, zap, e).is_empty(), "nothing to finish on a clean enemy")
	_hit(cur, _skill(cur, "deuda_espiritual"), e)
	_check(StatusEffectsScript.has(e, "salado") and str(CombosScript.ready(tec, zap, e).get("id", "")) == "corriente_con_sal", "the curandero's Salado opens the tecnólogo's combo")
	_check(CombosScript.waiting(e, "salado", gs.party) and not CombosScript.waiting(e, "salado", [cur]), "the opening waits for a companion who can finish it")
	var plain: Dictionary = _foe()
	StatusEffectsScript.apply(plain, "salado", 3, 0, {"ignore_resist": true, "mods": e["statuses"]["salado"]["stacks"][0].get("mods", {})})
	var base: int = _hit(tec, zap, plain)
	var hit: int = _hit(tec, zap, e)
	_check(hit == int(round(base * 1.3)), "+30%% of damage (%d against %d without a companion's opening)" % [hit, base])
	_check(StatusEffectsScript.has(e, "salado") and CombosScript.ready(tec, zap, e).is_empty(), "the status stays, the opening is spent")
	_check(_hit(tec, zap, e) == base, "the next hit is a normal one")
	_hit(cur, _skill(cur, "deuda_espiritual"), e)
	_check(not CombosScript.ready(tec, zap, e).is_empty(), "leaving the status again opens it again")

	print("Not alone")
	e = _foe()
	_setup([e])
	_hit(cur, _skill(cur, "deuda_espiritual"), e)
	var solo: Dictionary = cur.duplicate(true)
	_check(CombosScript.ready(solo, zap, e).is_empty(), "whoever left the opening can't finish it")
	e["status_resist"] = {"salado": 100}
	CombosScript.spend(e, CombosScript.ready(tec, zap, e))
	_hit(cur, _skill(cur, "deuda_espiritual"), e)
	_check(CombosScript.ready(tec, zap, e).is_empty(), "a resisted status opens nothing, even with an old one still on")
	e["status_resist"] = {}
	_hit(cur, _skill(cur, "deuda_espiritual"), e)
	StatusEffectsScript.remove(e, "salado")
	_check(CombosScript.ready(tec, zap, e).is_empty(), "no status, no combo")

	print("Other effects")
	e = _foe()
	_setup([e])
	var cut: Dictionary = _skill(cam, "golpe_de_faena")
	_hit(cam, cut, e)
	cur["hp"] = 5
	_hit(med, _skill(med, "bisturi"), e)
	_check(int(cur["hp"]) >= 8 and int(cur["hp"]) <= 10, "Cirugía de Campaña heals the worst-hurt hero (%d PV)" % int(cur["hp"]))
	cc._close_fight()
	_check(not e.has("_openings"), "the fight's end clears the openings")

	print("What the player sees")
	e = _foe()
	_setup([e])
	_hit(cur, _skill(cur, "deuda_espiritual"), e)
	var note: String = CombosScript.ready_note(tec, zap, [e])
	_check(note.contains("Corriente con Sal") and note.contains(str(e["name"])), "the button's note names the combo and the enemy")
	var B = load("res://scripts/ui/skill_button.gd")
	var body: String = B.body_for(gs.hero_skill(tec, "corrientazo"))
	_check(body.contains("Corriente con Sal") and body.contains("Salado"), "the skill's tooltip explains its combo at all times")
	var b = B.new()
	root.add_child(b)
	b.setup("corrientazo", "attack", "Corrientazo", body)
	b.set_combo(note)
	_check(b._combo_mark.visible and b.tooltip_text.begins_with(note), "a ready combo marks the button and leads its tooltip")
	b.setup("corrientazo", "attack", "Corrientazo", body)
	b.set_combo("")
	_check(not b._combo_mark.visible and not b.tooltip_text.contains("¡Combo listo!"), "the mark goes away on the next hero")
	b.queue_free()
	var G = load("res://scripts/ui/glossary_card.gd")
	_check((G.entry("combos").get("bullets", []) as Array).size() >= CombosScript.all().size(), "the Glosario lists every combo")

	BalanceScript.reset()
	print("\nALL PASSED" if _fail == 0 else "\n%d FAILED" % _fail)
	quit(1 if _fail > 0 else 0)
