extends SceneTree

## UI smoke test, missions on the real expedition screen (P9-10): every type walked from the entrance to
## "Encargo cumplido" with real fights (enemies at 1 PV) and real clicks, then home or "Seguir explorando"
## and home from the bar. Also: the hunted one running off mid-fight, making room for a saint, an enemy
## hitting the neighbour and the panel of a lost mission. A SCRIPT ERROR fails it through run_tests.gd.
##   godot --headless --path . -s tests/test_screens_missions.gd

const MissionsScript := preload("res://scripts/domain/missions.gd")
const Mode := {"EXPLORE": 0, "EVENT": 1, "COMBAT": 2, "ENDED": 3}
const STEP_FRAMES := 6000

var _fail: int = 0
var ui
var gs
var ex
var _finished: String = ""
## Buttons to press first when they are there (starts of their texts).
var _prefer: Array = []


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	Engine.time_scale = 20.0
	_run.call_deferred()


func _heal() -> void:
	for h in gs.party:
		h["dead"] = false
		h["hp"] = int(h["hp_max"])
		h["stress"] = 0
		h["resolve_xp"] = 0
		h["resolve_level"] = 0
	gs.mission_light = gs.light_max()


func _open(type: String, length: String, region: String = "bosque") -> void:
	_heal()
	gs.reset_inventory_to_starter()
	gs.selected_difficulty_id = "aprendiz"
	if not gs.start_offer({"id": "t", "type": type, "length": length, "region": region, "pick": 0, "reward_item": "cutacha_de_monte"}):
		_check(false, "%s starts" % type)
	_finished = ""
	ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	ex.results_modal = true
	ex.expedition_finished.connect(func(r): _finished = r)
	root.add_child(ex)
	await ui.settle(4)


func _shut() -> void:
	await ui.close_windows(root)
	ex.queue_free()
	if gs.mission_active:
		gs.end_mission_abandon()
	gs.last_expedition_summary = {}
	await ui.settle(4)


func _acts() -> Array:
	return ex._event_actions.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion() and not b.disabled)


func _press(start: String) -> bool:
	for b in _acts():
		if str(b.text).begins_with(start):
			b.pressed.emit()
			return true
	return false


## Until the party is exploring again or a mission panel waits: cards closed, choices pressed, fights won.
func _drive(weak: bool = true) -> void:
	for i in STEP_FRAMES:
		await process_frame
		if ex._result_dialog != null and is_instance_valid(ex._result_dialog) and ex._result_dialog.visible:
			ex._result_dialog.hide()
			continue
		match int(ex._mode):
			Mode.EXPLORE, Mode.ENDED:
				# A card may still be about to open on the next frame.
				await process_frame
				if int(ex._mode) in [Mode.EXPLORE, Mode.ENDED] and not (ex._result_dialog != null and is_instance_valid(ex._result_dialog) and ex._result_dialog.visible):
					return
			Mode.EVENT:
				var done: bool = false
				for p in _prefer:
					if not done and _press(str(p)):
						done = true
				if not done and not _acts().is_empty():
					_acts()[0].pressed.emit()
			Mode.COMBAT:
				for h in gs.party:
					h["hp"] = int(h["hp_max"])
					h["stress"] = 0
				if weak:
					for e in ex._combat.enemies:
						if int(e.get("hp", 0)) > 1:
							e["hp"] = 1
				_fight_turn()
	_check(false, "TIMEOUT")


func _fight_turn() -> void:
	if ex._combat.active_hero().is_empty():
		return
	var skills: Array = ex._skills.get_children().filter(func(b): return not b.is_queued_for_deletion()).slice(0, 4).filter(func(b): return not b.disabled)
	if skills.is_empty():
		return
	skills[0].pressed.emit()
	if not ex._pending.is_empty():
		var opts: Array = ex._living_units(str(ex._pending["side"]) == "ally")
		if not opts.is_empty():
			ex._on_unit_clicked(opts[opts.size() - 1])


func _toward(goals: Array) -> String:
	var links: Dictionary = gs.room_links()
	var best: String = ""
	var best_d: int = 9999
	for n in links[gs.current_node_id]:
		var dist: Dictionary = MissionsScript.distances(links, str(n))
		for g in goals:
			if int(dist.get(str(g), 9999)) < best_d:
				best_d = int(dist[str(g)])
				best = str(n)
	return best


## Walks the mission on the screen until its panel opens (or `until` says so). Returns the rooms walked.
func _walk(until: Callable = Callable()) -> int:
	var steps: int = 0
	while int(ex._mode) != Mode.ENDED and steps < 150 and not (until.is_valid() and until.call()):
		_heal()
		var step: String = _toward(gs.mission_goal_rooms())
		if step == "":
			return -1
		ex._on_room_clicked(step)
		await _drive()
		steps += 1
	return steps


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	ui = load("res://tests/screens_lib.gd").new(self)
	gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	for r in MissionsScript.data()["regions"]:
		gs.regions_cleared[r] = {"aprendiz": 1}
	await _whole_missions()
	await _defeat()
	await _runaway()
	await _full_alforja()
	await _neighbour()
	await ui.close_windows(root)
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _whole_missions() -> void:
	print("Every type, from the entrance to the pay")
	var stay: bool = false
	for type in MissionsScript.offer_types():
		seed(hash(type))
		await _open(type, "corta")
		_check(ex._mission.tracker.visible, "%s: the tracker is up" % type)
		var steps: int = await _walk()
		_check(int(ex._mode) == Mode.ENDED and bool(gs.mission.get("done", false)) and gs.last_expedition_summary.is_empty(), "…met after %d rooms, and nothing paid yet" % steps)
		if stay and _press("Seguir"):
			await _drive()
			var home: Button = ex._skills.find_child("GoHome", false, false)
			_check(int(ex._mode) == Mode.EXPLORE and home != null, "…they stay, with the way home on the bar")
			if home != null:
				home.pressed.emit()
		else:
			_press("Volver")
		await ui.settle()
		_check(_finished == "objective" and str(gs.last_expedition_summary.get("mission", {}).get("type", "")) == type, "…and home, with the summary of the mission")
		stay = not stay
		await _shut()


func _defeat() -> void:
	print("Every type, lost")
	for type in MissionsScript.offer_types():
		await _open(type, "media")
		gs.mission["done"] = true  # even with the objective met: they stayed too long
		for h in gs.party:
			h["hp"] = 0
			h["dead"] = true
		var money: int = gs.colones
		_check(ex._check_wipe() and int(ex._mode) == Mode.ENDED, "%s: with nobody standing it is over" % type)
		_acts()[0].pressed.emit()
		await ui.settle()
		_check(_finished == "defeat" and gs.colones == money and gs.last_expedition_summary.is_empty() and gs.mission.is_empty(), "…with no pay")
		await _shut()


func _runaway() -> void:
	print("Espanto suelto: it runs off")
	seed(31)
	await _open("caza", "corta")
	ex._combat_node_id = ""
	gs.current_node_id = gs.roaming_node()
	var from: String = gs.current_node_id
	ex._enter_room()
	for i in 600:
		await process_frame
		if int(ex._mode) == Mode.COMBAT and not ex._combat.enemies.is_empty():
			break
		if int(ex._mode) == Mode.EVENT and not _acts().is_empty():
			_acts()[0].pressed.emit()
	for e in ex._combat.enemies:
		if bool(e.get("prey", false)):
			e["flee_after"] = 1
			e["hp_max"] = 4000
			e["hp"] = 4000
	await _drive(false)
	_check(gs.mission_active and int(gs.mission["have"]) == 0 and gs.roaming_node() != from and gs.roaming_seen_node() != "", "gone, but marked on the map")
	await _walk()
	_check(bool(gs.mission.get("done", false)), "…and it falls on the second try")
	await _shut()


func _full_alforja() -> void:
	print("Los santos: hacer campo")
	seed(32)
	await _open("santos", "corta")
	while gs.inventory.size() < gs.inventory_slots():
		gs.inventory.append({"id": "gallo_pinto", "qty": 1})
	gs.current_node_id = gs.mission_rooms("santo")[0]
	ex._mission.open_room()
	_check(_press("Hacer campo"), "no room: the panel offers to leave something behind")
	await ui.settle()
	_check(_press("Dejar"), "…a stack")
	await ui.settle()
	_check(_press("Dejar"), "…and another")
	await ui.settle()
	_check(_press("Echárselo"), "…and the saint fits")
	await _drive()
	ex._show_page(true)
	await ui.settle()
	_check(int(gs.mission["carried"]) == 1 and ex._inventory.get_children().filter(func(c): return not c.is_queued_for_deletion()).size() == gs.inventory_slots() + 2, "the alforja shows its 2 spaces taken")
	await _shut()


func _neighbour() -> void:
	print("El vecino: hit in a fight, then lost")
	seed(33)
	await _open("vecino", "corta")
	_prefer = ["Firmarles", "Que cargue"]
	await _walk(func(): return gs.guest_alive())
	_prefer = []
	_check(gs.guest_alive() and not gs.guest_needs_carrier() and ex._skills.find_child("Guest", false, false) != null, "out, somebody carries them, and the bar can tend to them")
	ex.find_child("Guest", true, false).pressed.emit()
	await ui.settle()
	_check(int(ex._mode) == Mode.EVENT and _press("Que camine"), "the panel changes who carries")
	await ui.settle()
	var rules: Dictionary = MissionsScript.type_of("vecino")["guest"]
	var pct: int = int(rules["hit_pct"])
	rules["hit_pct"] = 100
	gs.mission["guest"]["hp"] = 1
	gs.build_ambush_context(gs.current_node_id)
	ex._start_combat_from_context(gs.current_node_id)
	for i in STEP_FRAMES:
		await process_frame
		if bool(gs.mission["failed"]):
			break
		if int(ex._mode) != Mode.COMBAT:
			break
		for h in gs.party:
			h["hp"] = int(h["hp_max"])
		if not ex._combat.active_hero().is_empty():
			ex._combat.skip_turn() if ex._combat.has_method("skip_turn") else _fight_turn()
	rules["hit_pct"] = pct
	_check(bool(gs.mission["failed"]), "an enemy goes for them, and they do not make it")
	await _drive()
	_check(int(ex._mode) == Mode.ENDED and str(ex._event_title.text) == "El encargo se perdió", "the party is told, once the fight is won")
	_press("Seguir")
	await _drive()
	_check(int(ex._mode) == Mode.EXPLORE, "…and may keep exploring")
	await _shut()
