extends SceneTree

## UI smoke test, the expedition screen (P7-08): a room move on the map, the alforja (every
## item pressed, one used on a hero), a trap, a curio and a camp (their choices pressed until
## the room clears, the result cards shown and closed), a fight left with Retirada, a fight won
## to its battle card, the boss fight to "Fin de la expedición" and the victory screen's two
## pages. Result cards are on (results_modal), as in the game. At the end the screens are
## freed and no orphan node is left. A SCRIPT ERROR fails it through tests/run_tests.gd.
##   godot --headless --path . -s tests/test_screens_expedition.gd

const Mode := {"EXPLORE": 0, "EVENT": 1, "COMBAT": 2, "ENDED": 3}
## Frames a step may take (fights at time scale 20 take a few hundred).
const STEP_FRAMES := 4000

var _fail: int = 0
var ui
var gs
var ex
var loader
var _finished: String = ""


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	Engine.time_scale = 20.0
	_run.call_deferred()


## A neighbouring room that is not the boss's, turned into `type` (the test picks what the
## next room holds); "" = leave it as generated.
func _next_room(type: String) -> String:
	var near: Array = loader.neighbors(gs.mission_region_data, gs.current_node_id).map(func(n): return str(n)).filter(func(n): return n != gs.objective_node_id)
	# A room not cleared yet, else one walked through already (made new again).
	near.sort_custom(func(a, b): return int(gs.is_node_cleared(a)) < int(gs.is_node_cleared(b)))
	for nid in near:
		gs.cleared_node_ids.erase(nid)
		var nd: Dictionary = gs.mission_nodes_index[nid]
		if type != "":
			nd["type"] = type
			nd["is_boss"] = false
			nd["is_elite"] = false
			# A real trap / curio of this expedition, copied from a room the map made with one.
			if type in ["trap", "curio"] and str(nd.get(type + "_id", "")) == "":
				for other in gs.mission_nodes_index.values():
					if str(other.get(type + "_id", "")) != "":
						nd[type + "_id"] = str(other[type + "_id"])
						break
			gs.mission_nodes_index[nid] = nd
		return nid
	return ""


## Hunger stops, hazard cards and the room's own event: closes result cards, presses the first
## choice that can be used, fights with `_fight_turn` until the screen is back to exploring
## (or the expedition ended). Returns the titles of the events seen.
func _drive(weak_enemies: bool = false) -> Array:
	var seen: Array = []
	for i in STEP_FRAMES:
		await process_frame
		if ex._result_dialog != null and is_instance_valid(ex._result_dialog) and ex._result_dialog.visible:
			seen.append("card: " + str(ex._result_dialog.title))
			ex._result_dialog.hide()
			continue
		match int(ex._mode):
			Mode.EXPLORE:
				return seen
			Mode.ENDED:
				return seen
			Mode.EVENT:
				var acts: Array = ex._event_actions.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion() and not b.disabled)
				if not acts.is_empty():
					var t: String = str(ex._event_title.text)
					if not seen.has(t):
						seen.append(t)
					acts[0].pressed.emit()
			Mode.COMBAT:
				if weak_enemies:
					for e in ex._combat.enemies:
						if int(e.get("hp", 0)) > 1:
							e["hp"] = 1
				_fight_turn()
	seen.append("TIMEOUT")
	return seen


## One bot action when a hero is up: the first usable skill, the last target in reach.
func _fight_turn() -> void:
	if ex._combat.active_hero().is_empty():
		return
	var live: Array = ex._skills.get_children().filter(func(b): return not b.is_queued_for_deletion())
	var skills: Array = live.slice(0, 4).filter(func(b): return not b.disabled)
	if skills.is_empty():
		return
	skills[0].pressed.emit()
	if not ex._pending.is_empty():
		var opts: Array = ex._living_units(str(ex._pending["side"]) == "ally")
		if not opts.is_empty():
			ex._on_unit_clicked(opts[opts.size() - 1])


func _bar(title: String) -> BaseButton:
	for b in ex._skills.get_children():
		if not b.is_queued_for_deletion() and str(b.get("title")) == title:
			return b
	return null


func _hero_turn() -> bool:
	for i in STEP_FRAMES:
		await process_frame
		if int(ex._mode) != Mode.COMBAT:
			return false
		if not ex._combat.active_hero().is_empty() and _bar("Retirada") != null and not _bar("Retirada").disabled:
			return true
	return false


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	ui = load("res://tests/screens_lib.gd").new(self)
	gs = root.get_node("GameState")
	loader = load("res://scripts/domain/expedition_loader.gd")
	var Balance = load("res://scripts/domain/balance.gd")
	gs.reset_party_from_catalog()
	load("res://scripts/domain/balance.gd").override("arenas.chance", 0.0)  # P9-22 has its own test
	gs.reset_inventory_to_starter()
	gs.colones = 5000
	var base: int = ui.orphans()
	_check(gs.start_mission(), "a Sótanos expedition starts")
	ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	ex.results_modal = true
	ex.expedition_finished.connect(func(r): _finished = r)
	root.add_child(ex)
	await ui.settle(6)

	print("Alforja")
	ex._show_page(true)
	await ui.settle()
	_check(ex._inventory.visible and not ex._map_view.visible, "the alforja page opens")
	var n0: int = gs.item_count("agua_pipa")
	ex._on_item_pressed("agua_pipa")
	await ui.settle()
	_check(gs.item_count("agua_pipa") == n0 - 1, "pressing agua de pipa uses one on the hero shown")
	var n: int = await ui.click_all(ex._inventory, "alforja", 1)
	_check(n > 0, "pressed %d items in the alforja" % n)
	ex._show_page(false)
	await ui.settle()
	_check(ex._map_view.visible, "back to the map")

	print("Map move")
	var start: String = gs.current_node_id
	var nid: String = _next_room("safe")
	ex._on_room_clicked(nid)
	var seen: Array = await _drive()
	_check(gs.current_node_id == nid and nid != start, "a click on a neighbouring room walks there (%s)" % ", ".join(seen))

	for kind in ["trap", "curio", "camp"]:
		print(kind.capitalize())
		nid = _next_room(kind)
		_check(nid != "", "%s: there is a room next door" % kind)
		if nid == "":
			continue
		ex._on_room_clicked(nid)
		seen = await _drive()
		_check(gs.current_node_id == nid and int(ex._mode) == Mode.EXPLORE and not seen.has("TIMEOUT"),
			"%s: its choices played out (%s)" % [kind, ", ".join(seen)])
		_check(seen.any(func(s): return str(s).begins_with("card: ")) or kind == "camp", "%s: the result card showed and closed" % kind)
		if gs.living_party_count() == 0:
			break

	print("Retirada")
	Balance.override("combat.retreat_chance", 1.0)
	var before: String = gs.current_node_id
	var fight: String = _next_room("combat")
	ex._on_room_clicked(fight)
	for i in 60:
		await process_frame
		if int(ex._mode) == Mode.COMBAT or ex._mode == Mode.EVENT:
			break
	if int(ex._mode) == Mode.EVENT:
		await _drive()  # a hunger stop first
	_check(int(ex._mode) == Mode.COMBAT, "walking into the fight room starts a fight")
	var up: bool = await _hero_turn()
	_check(up, "a hero's turn comes with Retirada on the bar")
	if up:
		ex._show_hero_info(ex._combat.active_hero())
		ex._show_enemy_info(ex._combat.enemies[0])
		await ui.settle()
		ex._hide_enemy_info()
		_bar("Retirada").pressed.emit()
		for i in 600:
			await process_frame
			if int(ex._mode) == Mode.EXPLORE:
				break
	_check(int(ex._mode) == Mode.EXPLORE and gs.current_node_id == before, "Retirada takes the party back to the room it came from")
	Balance.reset()
	Balance.override("arenas.chance", 0.0)

	print("A fight won, to its battle card")
	ex._on_room_clicked(fight)
	seen = await _drive(true)
	_check(gs.is_node_cleared(fight) and seen.has("card: ¡Victoria!"), "the fight is won and the battle card shows (%s)" % ", ".join(seen))

	print("The boss, to the victory screen")
	ex._start_combat(gs.objective_node_id)
	seen = await _drive(true)
	_check(int(ex._mode) == Mode.ENDED, "beating the boss ends the expedition")
	var back: Array = ex._event_actions.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion())
	_check(back.size() == 2 and gs.last_expedition_summary.is_empty(), "Encargo cumplido: home or keep exploring, and nothing is paid yet (P9-10)")
	back[0].pressed.emit()
	await ui.settle()
	var summary: Dictionary = gs.last_expedition_summary.duplicate(true)
	_check(_finished == "objective" and not summary.is_empty(), "…which reports the objective (with its summary)")
	ex.queue_free()
	await ui.settle(4)
	var v = load("res://scripts/expedition/victory_screen.gd").new()
	var cont: Array = []
	v.continue_pressed.connect(func(): cont.append(true))
	root.add_child(v)
	await ui.settle()
	_check(v.page == 0, "the victory screen opens on the loot")
	v._next.pressed.emit()
	await ui.settle()
	_check(v.page == 1, "…then the heroes")
	v._next.pressed.emit()
	await ui.settle()
	_check(cont == [true], "…then back to town")
	v.queue_free()
	gs.last_expedition_summary = {}
	await ui.close_windows(root)
	await ui.settle(6)
	var now: int = ui.orphans()
	if now > base:
		Node.print_orphan_nodes()
	_check(now <= base, "the expedition and victory screens are freed with no orphan nodes left (%d → %d)" % [base, now])

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
