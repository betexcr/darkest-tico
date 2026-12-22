extends SceneTree

## Combat effects (P9-70): every element, skill kind and status resolves to an effect of
## data/combat_fx.json, every effect draws and cleans up after itself, "Reducir movimiento"
## leaves one still glow, the combat speed reaches the particles, and nothing at all happens
## in `instant` fights.
##   godot --headless --path . -s tests/test_combat_fx.gd

var _fail: int = 0
var Fx
var gs
var settings


## Stands in for the effect layer and writes down what it is told.
class Recorder extends RefCounted:
	var calls: Array = []
	func cast(_u, s, _a): calls.append("cast " + str(s.get("id", "")))
	func prime(_u, _s, _a, _c = false): calls.append("prime")
	func prime_statuses(_u): pass
	func impact(_u, lost, _c, _d): calls.append("impact" if lost > 0 else "none")
	func support(_u, _s): calls.append("support")
	func status(_u, id): calls.append("status " + str(id))
	func moment(id, _u): calls.append("moment " + str(id))


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	Fx = load("res://scripts/combat/combat_fx.gd")
	gs = root.get_node("GameState")
	settings = root.get_node("Settings")
	settings.reset_to_defaults()
	_tables()
	var screen = await _stage()
	await _draws(screen)
	await _controller(screen)
	screen.queue_free()
	await process_frame
	settings.reset_to_defaults()
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _tables() -> void:
	print("Which effect")
	var effects: Dictionary = Fx.data()["effects"]
	for e in gs.ELEMENT_NAMES:
		_check(effects.has(str(Fx.element_def(e).get("impact", ""))), "element %s → %s" % [e, Fx.element_def(e).get("impact", "")])
	var missing: Array = []
	var skills: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://data/skills.json")) as Dictionary)["skills"]
	for sk in skills:
		var k: Dictionary = Fx.kind_def(sk)
		if k.is_empty() or not effects.has(Fx.hit_id(sk, {}) if k.get("weapon", false) else str(k.get("impact", ""))):
			missing.append(sk["id"])
	_check(missing.is_empty(), "every hero skill has a look %s" % str(missing))
	missing = []
	var enemies: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/enemies.json")) as Dictionary)["enemies"]
	for eid in enemies:
		for sk in enemies[eid].get("skills", []):
			if Fx.kind_def(sk).is_empty() or not effects.has(Fx.hit_id(sk, enemies[eid])):
				missing.append("%s/%s" % [eid, sk.get("id", "")])
	_check(missing.is_empty(), "every enemy skill has a look %s" % str(missing))
	missing = []
	for id in load("res://scripts/domain/status_effects.gd").defs():
		if not effects.has(str(Fx.status_def(id).get("effect", ""))):
			missing.append(id)
	_check(missing.is_empty(), "every status has a look %s" % str(missing))
	_check(Fx.hit_id({}, {"hero_id": "campesino"}) == "corte" and Fx.hit_id({"id": "polvazo"}, {"hero_id": "campesino"}) == "polvo"
		and Fx.hit_id({}, {"family": "bestias"}) == "garra" and Fx.hit_id({}, {}) == "golpe", "a blow looks like the skill, then the weapon, then the family")
	_check(Fx.element_of({"element": "agua"}, {"element": "fuego"}) == "agua" and Fx.element_of({}, {"element": "fuego"}) == "fuego", "a skill's own element beats the weapon's")
	var c: Color = load("res://scripts/ui/fx_particles.gd").paint("@light:0.5", Color.RED)
	_check(is_equal_approx(c.a, 0.5) and c.g > 0.3 and load("res://scripts/ui/fx_particles.gd").paint("@", Color.RED) == Color.RED, "tint colours")


func _stage():
	gs.reset_party_from_catalog()
	gs.start_mission()
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	screen._spawn_enemies([gs.make_enemy("mandador_en_pena", 1), gs.make_enemy("mandador_en_pena", 2)])
	await process_frame
	return screen


func _draws(screen) -> void:
	print("Drawing")
	var fx = screen._combat.fx
	_check(fx != null and fx.get_index() > screen._enemy_row.get_index() and fx.get_index() < screen._narration.get_index(),
		"the layer sits over the fighters and under the text")
	for id in Fx.data()["effects"]:
		fx.play(id, screen._enemy_units[0])
		await process_frame
	_check(fx.alive() > 0, "effects are playing")
	_check(fx.alive() <= fx.MAX_ALIVE, "at most %d effects at once" % fx.MAX_ALIVE)
	await _drain(fx)
	_check(fx.alive() == 0, "every effect frees itself")
	settings.set_value("combat_speed", 2.0)
	fx.play("fuego", screen._hero_units[0])
	var ps: Array = fx.get_child(fx.get_child_count() - 1).get_children().filter(func(n): return n is CPUParticles2D)
	_check(not ps.is_empty() and ps.all(func(p): return is_equal_approx(p.speed_scale, 2.0)), "combat speed ×2 reaches the particles")
	settings.set_value("combat_speed", 1.0)
	await _drain(fx)
	settings.set_value("reduced_motion", true)
	fx.play("fuego", screen._hero_units[0])
	var kids: Array = fx.get_child(0).get_children()
	_check(kids.size() == 1 and kids[0] is Sprite2D and kids[0].modulate.a < 0.5, "Reducir movimiento: one dim, still glow")
	settings.set_value("reduced_motion", false)
	await _drain(fx)
	fx.play("no_such_effect", screen._hero_units[0])
	_check(fx.alive() == 0, "an unknown effect draws nothing")


func _drain(fx) -> void:
	Engine.time_scale = 8.0
	for i in 600:
		if fx.alive() == 0:
			break
		await process_frame
	Engine.time_scale = 1.0


func _controller(screen) -> void:
	print("What the controller reports")
	var combat = screen._combat
	var rec := Recorder.new()
	combat.fx = rec
	var hero: Dictionary = gs.party[0]
	var foe: Dictionary = gs.make_enemy("mandador_en_pena", 1)
	screen._spawn_enemies([foe])
	combat.party = gs.party
	combat.enemies = [foe]
	combat.hero_units = screen._hero_units
	combat.enemy_units = screen._enemy_units
	foe["dodge"] = -999
	foe["hp"] = 500
	foe["hp_max"] = 500
	combat.instant = true
	combat._strike(hero, gs.hero_skill(hero, hero["skill_ids"][0]), foe, {})
	combat._try_apply(foe, {"status": "fichado", "chance": 1.0, "turns": 2}, false, "")
	_check(rec.calls.is_empty(), "an instant fight reports nothing")
	combat.instant = false
	var before: Array = combat._enemy_snapshot()
	for i in 40:
		if int(foe["hp"]) < before[0]:
			break
		combat._strike(hero, gs.hero_skill(hero, hero["skill_ids"][0]), foe, {})
	_check(rec.calls.has("prime"), "a hit primes its effect")
	await combat._animate_enemy_changes(before)
	_check(rec.calls.has("impact"), "and plays it with the hurt motion")
	combat._try_apply(hero, {"status": "chiva", "chance": 1.0, "turns": 2}, false, "")
	_check(rec.calls.has("status chiva"), "a status that lands is reported")
	combat.party = []
	combat.enemies = []
