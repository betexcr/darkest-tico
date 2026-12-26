extends SceneTree

## The final arc (P6-42, doc 05 §3.3): the Portón region opens with the key, each expedition
## ends at the next act's boss (Los Tres Notarios, El Corazón del Portón, El Pacto del Abuelo),
## the notaries react as a council, the Heart changes the arena and ends the fight when it falls,
## and the heir chooses an ending (one needs every memory).
##   godot --headless --path . -s tests/test_final_arc.gd

const StoryScript := preload("res://scripts/domain/story.gd")
const PORTON := "res://data/regions/porton.json"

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


## A campaign with four regions cleared and the key, ready for the Portón.
func _ready_for_porton() -> void:
	gs.regions_cleared = {}
	gs.story_flags = {}
	for r in ["sotanos", "bosque", "pueblo_fantasma"]:
		gs.record_region_clear(r, "veterano")
	gs.record_region_clear("ruinas_volcanicas", "veterano")


func _boss_ids() -> Array:
	return Array(gs.mission_nodes_index[gs.objective_node_id].get("enemy_ids", []))


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.regions_cleared = {}
	gs.story_flags = {}

	print("The Portón opens with the key")
	_check(not gs.region_unlocked(PORTON), "closed at the start")
	_check(gs.region_lock_reason(PORTON).contains("Llave del Portón"), "…and says it needs the key (%s)" % gs.region_lock_reason(PORTON))
	_ready_for_porton()
	_check(gs.final_arc_open() and gs.region_unlocked(PORTON), "open with the key and four bosses")
	_check(gs.region_rows().any(func(r): return str(r["id"]) == "porton" and str(r["name"]).contains("Acto I")), "the hub names the first act")
	var cleared_before: int = gs.regions_cleared.size()

	print("Each expedition ends at the next act's boss")
	var acts: Array = StoryScript.acts()
	_check(acts.size() == 3, "three acts")
	for k in acts.size():
		_check(gs.start_mission(PORTON), "act %d: the expedition starts" % (k + 1))
		var want: Array = [str(acts[k]["boss_enemy_id"])] + Array(acts[k].get("boss_escort", []))
		_check(_boss_ids() == want, "act %d: the boss room holds %s (%s)" % [k + 1, str(want), str(_boss_ids())])
		_check(str(gs.mission_region_data.get("name", "")).contains(str(acts[k]["title"])), "act %d: the expedition carries the act's name" % (k + 1))
		_check(not gs.finale_pending(), "act %d: no finale yet" % (k + 1))
		var sm: Dictionary = gs.complete_mission()
		_check(str(sm.get("act", "")) == str(acts[k]["title"]) and str(sm.get("act_after", "")) != "", "act %d: the victory card names it" % (k + 1))
	_check(gs.finale_pending() and gs.last_expedition_summary.get("finale", false), "after the third act the finale is pending")
	_check(gs.regions_cleared.size() == cleared_before and not gs.regions_cleared.has("porton"), "the Portón is not a regular clear (no memory, mutation or component)")

	print("Endings")
	var ends: Array = gs.available_endings()
	_check(ends.size() >= 2, "a branching finale (%d endings)" % ends.size())
	var cerrar: Array = ends.filter(func(e): return e.has("requires"))
	_check(not cerrar.is_empty() and not bool(cerrar[0]["available"]), "the true ending needs every memory (4 of 5 found)")
	_check(gs.choose_ending(str(cerrar[0]["id"])).is_empty(), "…and can't be chosen yet")
	gs.story_flags[StoryScript.fragment_flag("canaverales")] = true
	_check(gs.available_endings().filter(func(e): return e.has("requires")).all(func(e): return bool(e["available"])), "with all five memories it opens")
	gs.colones = 1000
	var romper: Dictionary = gs.choose_ending("romper")
	_check(not romper.is_empty() and gs.colones == 500, "Romper el contrato: half the colones (%d)" % gs.colones)
	_check(gs.campaign_won() and not gs.finale_pending(), "the campaign is won and the finale is over")
	_check(not gs.region_unlocked(PORTON) and gs.region_lock_reason(PORTON) == str(StoryScript.finale().get("sealed_text", "")), "the Portón closes after the ending")
	_check(gs.choose_ending("firmar").is_empty(), "only one ending")
	_check(gs.journal_entries().any(func(e): return str(e["id"]) == "final_romper"), "the Diario keeps the ending")
	gs.current_region_id = "sotanos"
	_check(gs.region_mutations("sotanos").is_empty(), "breaking the pact ends the mutations")
	gs.story_flags.erase(StoryScript.PACT_ENDED_FLAG)
	_check(not gs.region_mutations("sotanos").is_empty(), "(they were there before)")

	print("Los Tres Notarios: a council")
	gs.current_region_id = ""
	_setup([gs.make_enemy("notario_de_la_tinta", 0), gs.make_enemy("notario_del_sello", 0), gs.make_enemy("notario_de_la_firma", 0)])
	var tinta: Dictionary = cc.enemies[0]
	var sello: Dictionary = cc.enemies[1]
	sello["hp"] = 10
	cc._apply_damage_to_enemy(tinta, 999)
	_check(bool(tinta["dead"]), "the Notario de la Tinta falls")
	_check(int(sello["hp"]) > 10, "the others heal when a colleague falls (%d)" % int(sello["hp"]))
	_check(gs.StatusEffectsScript.has(sello, "chiva"), "…and hit harder (Chiva)")

	print("El Corazón del Portón: the arena changes, and it ends the fight")
	_setup([gs.make_enemy("custodio_del_porton", 0), gs.make_enemy("corazon_del_porton", 0)])
	var heart: Dictionary = cc.enemies[1]
	var order_before: Array = gs.party.map(func(h): return int(h["uid"]))
	gs.mission_light = 80
	# The expedition rolls with Dice, not the global generator: a fair shuffle leaves four heroes as they were 1 time in 24.
	load("res://scripts/domain/dice.gd").start(3)
	cc._apply_damage_to_enemy(heart, int(heart["hp_max"]) - int(heart["hp_max"]) * 49 / 100)
	_check(gs.mission_light == 65, "at half PV the Luz drops 15 (%d)" % gs.mission_light)
	_check(gs.party.map(func(h): return int(h["uid"])) != order_before or gs.party.size() < 2, "at 75% the party is shuffled")
	_check(cc.hero_units.size() == gs.party.size() and range(gs.party.size()).all(func(k): return is_same(cc.hero_units[k].data, gs.party[k])), "…and the stage units follow their heroes")
	cc._apply_damage_to_enemy(heart, 9999)
	cc._ended = false  # the fight is running (begin() would set it)
	_check(cc._check_end(), "when the Heart dies the fight is over")
	var custodios: Array = cc.enemies.filter(func(e): return str(e["id"]) == "custodio_del_porton")
	_check(cc.enemies.all(func(e): return bool(e["dead"])) and custodios.all(func(e): return bool(e.get("fled", false))), "…the custodios give up (no drops; %d of them)" % custodios.size())

	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
