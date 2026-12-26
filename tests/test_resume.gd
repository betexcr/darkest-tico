extends SceneTree

## Resuming an expedition (P9-13, doc 13 §2.2). Everything goes through the real save files (in a scratch
## folder) and the real expedition screen:
## - every variable of an expedition is in the save, or listed as not needed (run_state.gd);
## - the run of every mission type at every length comes back byte for byte;
## - whole expeditions are played while the game is "closed" at every new kind of moment: the party, the
##   room, the panel or card that was open and its choices are the same after opening it again;
## - a fight starts over with the same rolls, whatever else rolled dice in between;
## - a run that is damaged or names things that don't exist is abandoned and the campaign is kept;
## - the title screen, the crash card and the victory screen; what one save costs.
##   godot --headless --path . -s tests/test_resume.gd

const Mode := {"EXPLORE": 0, "EVENT": 1, "COMBAT": 2, "ENDED": 3}
const TYPES := ["jefe", "explorar", "altares", "santos", "caza", "vecino"]
const REGIONS := ["sotanos", "bosque", "canaverales", "pueblo_fantasma", "ruinas_volcanicas", "sotanos"]
## Frames an expedition of the bot may take.
const MAX_FRAMES := 40000
## Milliseconds one save in the middle of a long mission may take, with a wide margin for a busy machine.
const SAVE_MS := 60.0

var _fail: int = 0
var gs
var svc
var ui
var loader
var ex = null
var dir: String = ""
var _finished: String = ""
## Kinds of moment the bot has closed the game at -> how many times.
var _closed_at: Dictionary = {}


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	Engine.time_scale = 20.0
	_run.call_deferred()


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	svc = root.get_node("SaveService")
	loader = load("res://scripts/domain/expedition_loader.gd")
	ui = load("res://tests/screens_lib.gd").new(self)
	dir = "user://test_resume_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	svc.base_dir = dir
	svc.enabled = true
	svc.start()
	svc.start_slot(1)

	await _tests()

	svc.enabled = false
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _tests() -> void:
	_test_every_variable()
	_test_round_trips()
	await _test_expeditions()
	await _test_moments()
	await _test_fight()
	await _test_rerolls()
	_test_broken_runs()
	await _test_title()
	_test_cost()


# --- Helpers ------------------------------------------------------------------------------

func _offer(type: String, length: String, region: String) -> Dictionary:
	return {} if type == "jefe" else {"id": "t", "type": type, "length": length, "region": region, "pick": 1, "reward_item": ""}


## A healthy party with provisions, sent on a mission.
func _start(type: String, length: String = "media", region: String = "sotanos") -> bool:
	gs.end_mission_abandon()
	gs.last_expedition_summary = {}
	gs.reset_party_from_catalog()
	gs.week = 5
	gs.selected_difficulty_id = "aprendiz"
	gs.inventory.clear()
	for id in ["gallo_pinto", "candela_sebo", "venda", "agua_pipa"]:
		gs.add_item(id, 12)
	return gs.start_mission("res://data/regions/%s.json" % region) if type == "jefe" else gs.start_offer(_offer(type, length, region))


## Everything the run is, exactly: same bytes = same values, same types, same order.
func _run_bytes() -> PackedByteArray:
	var all: Dictionary = {}
	for v in gs.RUN_VARS:
		all[v] = gs.get(v)
	return var_to_bytes([all, gs.party, Dice.save(), gs.run_point, gs.colones, gs.reliquias, gs.bonds])


## The names of what differs between two runs, for a failed check.
func _diff(a: PackedByteArray, b: PackedByteArray) -> String:
	if a == b:
		return ""
	var x: Array = bytes_to_var(a)
	var y: Array = bytes_to_var(b)
	var out: PackedStringArray = PackedStringArray()
	for v in x[0]:
		if var_to_bytes(x[0][v]) != var_to_bytes(y[0][v]):
			out.append("%s: %s → %s" % [v, str(x[0][v]).left(300), str(y[0][v]).left(300)])
	for k in x[1].size():
		for key in x[1][k]:
			if k >= y[1].size() or var_to_bytes(x[1][k][key]) != var_to_bytes(y[1][k].get(key, null)):
				out.append("hero %d %s: %s → %s" % [k, key, x[1][k][key], y[1][k].get(key, null) if k < y[1].size() else null])
		if k < y[1].size() and x[1][k].keys() != y[1][k].keys():
			out.append("hero %d keys %s → %s" % [k, x[1][k].keys(), y[1][k].keys()])
	for k in range(2, x.size()):
		if var_to_bytes(x[k]) != var_to_bytes(y[k]):
			out.append("%s → %s" % [str(x[k]).left(300), str(y[k]).left(300)])
	return "\n        " + "\n        ".join(out)


## The game closes and opens again: nothing in memory survives, the slot is read from disk.
func _reopen() -> bool:
	gs.clear_campaign()
	return svc.open_slot(1)


func _disk_run() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(svc.slot_path(1))).get("run", {})


# --- What is saved ------------------------------------------------------------------------

func _test_every_variable() -> void:
	print("Every variable of an expedition is accounted for")
	var missing: Array = []
	var seen: Array = []
	var s: Script = gs.get_script()
	while s != null:
		if s.resource_path.get_file() in ["expedition_state.gd", "mission_state.gd", "quest_state.gd", "descent_state.gd"]:
			var below: Array = s.get_base_script().get_script_property_list().map(func(p): return p["name"])
			for p in s.get_script_property_list():
				var v: String = str(p["name"])
				if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not below.has(v):
					seen.append(v)
					if not gs.RUN_VARS.has(v) and not gs.NOT_IN_RUN.has(v):
						missing.append(v)
		s = s.get_base_script()
	_check(seen.size() > 30 and missing.is_empty(), "%d variables: each is in RUN_VARS or NOT_IN_RUN (scripts/state/run_state.gd)%s" % [
		seen.size(), "; add: " + ", ".join(missing) if not missing.is_empty() else ""])
	_check(gs.RUN_VARS.all(func(v): return v in gs) and gs.NOT_IN_RUN.keys().all(func(v): return v in gs), "and every name listed exists")


## State only: some rooms walked, some choices taken, the save read back after each.
func _test_round_trips() -> void:
	print("Every mission type and length comes back byte for byte")
	for type in TYPES:
		var bad: String = ""
		var trips: int = 0
		for length in ["corta", "media", "larga"]:
			if not _start(type, length, REGIONS[TYPES.find(type)]):
				bad = "not started"
				break
			for step in 10:
				if step == 3:
					gs.party[0]["statuses"] = [{"id": "sangrado", "turns": 2, "value": 3, "stacks": 1}]
					gs.apply_event_outcome({"buff": {"name": "Prueba", "mods": {"dmg_pct": 5}, "fights": 2, "party": true}, "damage_random": 4, "stress_party": 7})
				elif step == 5:
					gs.use_item_outside_combat("agua_pipa", gs.party[1])
					gs.build_combat_context_for_node(gs.current_node_id)
				elif step == 7:
					gs.build_ambush_context(gs.current_node_id)
				var before: PackedByteArray = _run_bytes()
				svc.save_game()
				if not _reopen() or not gs.mission_active:
					bad = "not resumed"
					break
				trips += 1
				bad = _diff(before, _run_bytes())
				if bad != "":
					break
				for o in gs.mission_options():
					if bool(o["enabled"]):
						gs.mission_choose(str(o["id"]))
						break
				gs.mission_update()
				var near: Array = gs.mission_neighbors()
				gs.move_to_node(str(near[randi() % near.size()]))
			if bad != "":
				break
		_check(bad == "" and trips == 30, "%s: %d saves%s" % [type, trips, bad])
	# The alforja at home, with the Pulpería's Despensa Central full of things.
	_start("jefe")
	gs.end_mission_abandon()
	gs.building_levels = {"pulperia": {"despensa_central": 1}}
	gs.inventory.clear()
	for e in gs._items_by_id.keys().slice(0, gs.inventory_slots()):
		gs.add_item(str(e), 1)
	var stacks: int = gs.inventory.size()
	svc.save_game()
	_reopen()
	_check(stacks == gs.inventory_slots() and gs.inventory.size() == stacks, "a full alforja with Despensa Central comes back whole (%d of %d)" % [gs.inventory.size(), stacks])
	_start("jefe")
	_check(gs.party.all(func(h): return gs.roster.any(func(r): return is_same(r, h))), "the party is the roster's heroes, not copies")
	_check(is_same(gs.mission_nodes_index[gs.current_node_id], gs.mission_region_data["nodes"].filter(func(n): return str(n["id"]) == gs.current_node_id)[0]),
		"the rooms by id are the map's own rooms")


# --- Whole expeditions, closed all the time ------------------------------------------------

func _open_screen() -> void:
	ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	ex.results_modal = true
	ex.expedition_finished.connect(func(r): _finished = r)
	root.add_child(ex)
	await ui.settle(3)


func _close_screen() -> void:
	if ex._result_dialog != null and is_instance_valid(ex._result_dialog):
		ex._result_dialog.set_block_signals(true)  # closed with the game, not by the player
		ex._result_dialog.hide()
	ex.queue_free()
	ex = null
	await process_frame


func _texts(n: Node, out: Array = []) -> Array:
	if n is Label or n is Button:
		out.append(str(n.text))
	for c in n.get_children():
		if not c.is_queued_for_deletion() and (not c is Window or c.visible):
			_texts(c, out)
	return out


## What the player sees and has: the room, the panel with its choices, the open card, the map, the party.
func _sight() -> Dictionary:
	var out: Dictionary = {"room": gs.current_node_id, "label": ex._room_label.text, "mode": ex._mode, "light": ex._light_label.text,
		"map": [gs.visited_node_ids, gs.cleared_node_ids, gs.scouted_node_ids].duplicate(true), "bag": gs.inventory.duplicate(true),
		"tracker": _texts(ex._mission.tracker), "party": gs.party.map(func(h): return [h["name"], h["hp"], h["stress"], h.get("dead", false)]),
		"panel": [], "card": []}
	if ex._event_panel.visible:
		out["panel"] = [ex._event_title.text, ex._event_text.text] + _texts(ex._event_actions)
	if ex._result_dialog != null and is_instance_valid(ex._result_dialog) and ex._result_dialog.visible:
		out["card"] = [ex._result_dialog.title] + _texts(ex._result_dialog)
	if ex._mode == Mode.COMBAT:
		# A fight comes back at its start: its enemies whole, whoever was there.
		out["foes"] = ex._combat.enemies.map(func(e): return [e["name"], e["hp"]])
	return out


func _kind() -> String:
	var at: String = str(gs.run_point.get("at", ""))
	if ex._event_panel.visible and at in ["enter", "entered", "idle"]:
		return "panel: " + ("mission" if str(gs.current_node().get("type", "")) == "mission" else ("hunger" if gs.hunger_due() else str(gs.current_node().get("type", ""))))
	return at + (" " + str(gs.run_point["phase"]) if at == "camp" else "") + (" → " + str(gs.run_point["then"]) if gs.run_point.has("then") else "")


## Closes the game here, opens it again and compares.
func _close_and_compare() -> String:
	var before: Dictionary = _sight()
	var bytes: PackedByteArray = _run_bytes()
	var at_curio: bool = _kind() == "panel: curio"
	await _close_screen()
	if not _reopen() or not gs.mission_active:
		return "not resumed at '%s'" % gs.run_point.get("at", "")
	if at_curio:
		# The save is from the way in, before a choice event out of its moment became its fallback;
		# opening the room does that again. The player's view is compared below.
		gs.room_curio()
	var bad: String = "" if ex_mode_is_fight(before) else _diff(bytes, _run_bytes())
	await _open_screen()
	for i in 30:
		if ex._mode != Mode.COMBAT or not ex._combat.active_hero().is_empty() or not (before["card"] as Array).is_empty():
			break
		await process_frame
	var after: Dictionary = _sight()
	for k in before:
		if ex_mode_is_fight(before) and k in ["party", "light", "foes", "tracker"]:
			continue
		if var_to_str(before[k]) != var_to_str(after.get(k, null)):
			bad += "\n        %s: %s\n          → %s" % [k, before[k], after.get(k, null)]
	return bad


func ex_mode_is_fight(sight: Dictionary) -> bool:
	return int(sight["mode"]) == Mode.COMBAT


## Plays one expedition with a simple bot. Closes the game at every kind of moment it has not closed it at
## yet, and at every `often`-th step besides.
func _play(often: int) -> String:
	_finished = ""
	svc.save_game()
	await _open_screen()
	var steps: int = 0
	var turns: int = 0
	var trail: Dictionary = {}
	for i in MAX_FRAMES:
		if _finished != "":
			break
		await process_frame
		var waits: bool = ex._mode != Mode.COMBAT or not ex._combat.active_hero().is_empty()
		if not waits:
			continue
		var kind: String = _kind()
		steps += 1
		if OS.get_cmdline_user_args().has("--trace"):
			print("      %d.%d %s %s %s" % [i, steps, gs.current_node_id, kind, ex._mode])
		var fighting: bool = ex._mode == Mode.COMBAT
		if fighting:
			turns += 1
		# In a fight only once per expedition, some turns into it (it starts over each time).
		# Not while the camp asks "¿a quién?": nothing is chosen yet, so it comes back to the camp's menu.
		var asking: bool = kind == "camp respite" and ex._event_panel.visible and str(ex._event_text.text).contains(ex.tr("%s: ¿a quién? %s").get_slice("%s", 1))
		if turns == 4 if fighting else (not asking and (not _closed_at.has(kind) or steps % often == 0)):
			_closed_at[kind] = int(_closed_at.get(kind, 0)) + 1
			var bad: String = await _close_and_compare()
			if bad != "":
				return "closed at '%s': %s" % [kind, bad]
			continue
		if ex._result_dialog != null and is_instance_valid(ex._result_dialog) and ex._result_dialog.visible:
			ex._result_dialog.hide()
			continue
		match int(ex._mode):
			Mode.EXPLORE:
				var goals: Array = gs.mission_goal_rooms()
				if bool(gs.mission.get("done", false)) or bool(gs.mission.get("failed", false)) or goals.is_empty():
					ex._skills.get_child(0).pressed.emit()
				else:
					var next: String = _toward(goals, trail)
					trail[next] = int(trail.get(next, 0)) + 1
					ex._on_room_clicked(next)
			Mode.EVENT, Mode.ENDED:
				var acts: Array = _buttons(ex._event_actions)
				if not acts.is_empty():
					# The camp's first button is "Dormir": one skill first.
					var pick: int = 1 if str(gs.run_point.get("phase", "")) == "respite" and gs.run_point.get("used", []).is_empty() and acts.size() > 1 else 0
					acts[pick].pressed.emit()
			Mode.COMBAT:
				for e in ex._combat.enemies:
					e["hp"] = mini(int(e["hp"]), 6)
				_act()
	await _close_screen()
	return "" if _finished != "" else "no end after %d frames (%s)" % [MAX_FRAMES, gs.run_point]


func _buttons(box: Node, out: Array = []) -> Array:
	for b in box.get_children():
		if b is Button and not b.is_queued_for_deletion() and not b.disabled:
			out.append(b)
		_buttons(b, out)
	return out


## The next room on the shortest way to one of `goals`, now and then to a room not seen yet.
func _toward(goals: Array, trail: Dictionary) -> String:
	var near: Array = gs.mission_neighbors().map(func(x): return str(x))
	near.sort_custom(func(a, b): return int(trail.get(a, 0)) < int(trail.get(b, 0)))
	if int(trail.get(near[0], 0)) == 0 and trail.size() < 6 and near[0] != gs.objective_node_id:
		return near[0]
	var links: Dictionary = gs.room_links()
	var best: String = near[0]
	var least: int = 9999
	for g in goals:
		var d: Dictionary = load("res://scripts/domain/missions.gd").distances(links, str(g))
		for id in near:
			if int(d.get(id, 9999)) < least:
				least = int(d.get(id, 9999))
				best = id
	return best


## The hero up attacks with the first skill that can be used, else keeps guard.
func _act() -> void:
	var live: Array = ex._bar_kids()
	var skills: Array = live.slice(0, 4).filter(func(b): return not b.disabled)
	if skills.is_empty():
		var g: Array = live.filter(func(b): return str(b.get("title")) == "Guardia" and not b.disabled)
		if not g.is_empty():
			g[0].pressed.emit()
		return
	skills[0].pressed.emit()
	if not ex._pending.is_empty():
		var opts: Array = ex._living_units(str(ex._pending["side"]) == "ally")
		if not opts.is_empty():
			ex._on_unit_clicked(opts[opts.size() - 1])


func _test_expeditions() -> void:
	print("Closed and opened again at every kind of moment")
	for k in TYPES.size():
		_check(_start(TYPES[k], "corta", REGIONS[k]), "%s in %s" % [TYPES[k], REGIONS[k]])
		var t0: int = Time.get_ticks_msec()
		var bad: String = await _play(9)
		print("    %.1f s, %s" % [(Time.get_ticks_msec() - t0) / 1000.0, _closed_at])
		_check(bad == "", "…to the end (%s): the same place every time%s" % [_finished, bad.replace("\n", " ")])
	print("  closed at: ", _closed_at)


# --- Moments that are hard to walk into ---------------------------------------------------

## A run in the middle of `type`'s mission, its screen open in a room of that kind (made one if need be).
func _in_room(mission: String, kind: String, region: String = "sotanos") -> void:
	_start(mission, "corta", region)
	var id: String = str(gs.mission_neighbors()[0])
	gs.move_to_node(id)
	gs.pending_hazards.clear()
	gs.mission_roaming = {} if not gs.mission.has("prey") else gs.mission_roaming
	var nd: Dictionary = gs.current_node()
	for k in ["curio_id", "trap_id", "enemy_ids", "mission_kind"]:
		nd.erase(k)
	nd["type"] = kind
	if kind == "curio":
		nd["curio_id"] = "trapiche_viejo"
	elif kind == "trap":
		nd["trap_id"] = str(load("res://scripts/domain/trap_rules.gd").data()["traps"][0]["id"])
	elif kind == "combat":
		nd["enemy_ids"] = ["espanto", "espanto"]
	gs.run_point = {"at": "enter"}
	svc.save_game()


func _until(done: Callable, frames: int = 3000) -> bool:
	for i in frames:
		if done.call():
			return true
		await process_frame
	return false


func _carded() -> bool:
	return ex._result_dialog != null and is_instance_valid(ex._result_dialog) and ex._result_dialog.visible


func _my_turn() -> bool:
	return ex._mode == Mode.COMBAT and not ex._combat.active_hero().is_empty()


func _same_after(what: String) -> void:
	var bad: String = await _close_and_compare()
	_check(bad == "", "%s: the same after closing the game%s" % [what, bad])


func _test_moments() -> void:
	print("Moments that are hard to walk into")
	# A hazard on the way in: its card, and after it the room.
	await _in_room("jefe", "curio")
	var line: String = ResultTone.bad("Todos pierden 1 PV (prueba).")
	gs.pending_hazards = [{"name": "Derrumbe", "text": "Cae una piedra.", "lines": [line]}]
	svc.save_game()
	await _open_screen()
	_check(_carded(), "a hazard's card is open")
	await _same_after("a hazard's card")
	_check(_carded() and _texts(ex._result_dialog).has("▼ " + line), "…and bad news is still marked as bad")
	ex._result_dialog.hide()
	await ui.settle(2)
	_check(ex._event_panel.visible and gs.pending_hazards.is_empty(), "then the room")
	await _same_after("the room after it")
	_check(not _carded(), "…without the hazard again")
	await _close_screen()

	# The roaming mini-boss in a curio room: after its card, the curio is still there.
	_in_room("jefe", "curio")
	gs.mission_roaming = {"node": gs.current_node_id, "moves": 0}
	svc.save_game()
	await _open_screen()
	_check(await _until(_my_turn), "the roaming mini-boss is waiting in a curio room")
	await _win()
	_check(str(gs.run_point.get("then", "")) == "room" and gs.mission_roaming.is_empty(), "beaten; its bounty is already in the save")
	await _same_after("its card")
	ex._result_dialog.hide()
	await ui.settle(2)
	_check(ex._event_panel.visible and str(gs.run_point["at"]) == "entered", "then the curio of the room")
	await _same_after("the curio")
	await _close_screen()

	# A night ambush: no way back to before sleeping.
	_in_room("jefe", "camp")
	gs.mission_firewood = 1
	svc.save_game()
	await _open_screen()
	load("res://scripts/domain/balance.gd").override("light.max", 100)
	while not (ex._mode == Mode.COMBAT or _carded()):
		if ex._mode == Mode.EVENT:
			gs.mission_light = 0
			_buttons(ex._event_actions)[0].pressed.emit()
		await process_frame
	load("res://scripts/domain/balance.gd").reset()
	_check(str(_disk_run()["at"]) in ["fight", "result"] and gs.mission_firewood == 0, "sleeping is settled before it shows (%s)" % _disk_run()["at"])
	await _close_screen()

	# Retreating: back in the room before, with the stress it cost.
	_in_room("jefe", "combat")
	await _open_screen()
	await _until(_my_turn)
	var fled: Array = [false]
	ex._combat.combat_fled.connect(func(): fled[0] = true)
	var left: String = gs.current_node_id
	for k in 40:
		if fled[0] or not await _until(func(): return _my_turn() or fled[0]):
			break
		if not fled[0]:
			for e in ex._combat.enemies:
				e["dmg_mult"] = 0.0
			ex._combat.retreat()
	_check(fled[0] and gs.current_node_id != left and str(_disk_run()["at"]) == "idle", "a retreat is saved at once")
	await _same_after("after a retreat")
	_check(not gs.is_node_cleared(left), "…and the fight they left is still there")
	await _close_screen()

	# The neighbour: who carries them, and the news that they died.
	_in_room("vecino", "empty")
	gs._rescue(20)
	svc.save_game()
	await _open_screen()
	await ui.settle(3)
	_check(ex._event_panel.visible and gs.guest_needs_carrier(), "somebody has to carry the neighbour")
	await _same_after("who carries")
	_buttons(ex._event_actions)[0].pressed.emit()
	await ui.settle(2)
	await _same_after("carrying them")
	_check(int(gs.mission["guest"]["carrier"]) > 0 and gs.party.any(func(h): return h["camp_buffs"].any(func(b): return b["source"] == gs.GUEST_BUFF)), "…with the weight on the hero")
	gs.hit_guest(9999)
	ex._mission.after_room()
	await ui.settle(2)
	_check(str(gs.run_point["at"]) == "failed" and ex._event_panel.visible, "the neighbour dies: the mission is lost")
	await _same_after("the news")
	await _close_screen()

	# Nobody left: closing the game on the last screen doesn't bring the fight back.
	_in_room("jefe", "combat")
	await _open_screen()
	await _until(_my_turn)
	gs.records["log"] = []
	for h in gs.party:
		h["hp"] = 0
		h["dead"] = true
	ex._combat._finish(false)
	_check(str(_disk_run()["at"]) == "end", "a lost party is saved with the last blow, before the pause")
	await _close_screen()
	_reopen()
	await _open_screen()
	_check(await _until(func(): return ex._mode == Mode.ENDED), "then the last screen")
	await ui.settle(2)
	_check(gs.records["log"].size() == 1, "the Bitácora has its row")
	await _same_after("the end of the expedition")
	_check(gs.records["log"].size() == 1, "…and only one")
	_finished = ""
	_buttons(ex._event_actions)[0].pressed.emit()
	_check(_finished == "defeat" and not gs.mission_active, "…and there is only the way home")
	await _close_screen()

	# P8-29: whoever carries the neighbour falls: the tracker says so at once, as it does after a reopening.
	_in_room("vecino", "combat")
	gs._rescue(20)
	gs.set_guest_carrier(int(gs.party[0]["uid"]))
	await _open_screen()
	await _until(_my_turn)
	_check(" ".join(_texts(ex._mission.tracker)).contains(str(gs.party[0]["name"])), "the tracker names who carries the neighbour")
	gs.party[0]["hp"] = 0
	gs.party[0]["dead"] = true
	ex._combat._mourn()
	_check(not " ".join(_texts(ex._mission.tracker)).contains(str(gs.party[0]["name"])), "…and no longer once they fall")
	for h in gs.party:
		h["hp"] = 0
		h["dead"] = true
	await _close_screen()


## Wins the fight on screen (enemies with 1 PV), up to its card.
func _win() -> void:
	for k in 400:
		if not await _until(func(): return _my_turn() or _carded()) or _carded():
			break
		for e in ex._combat.enemies:
			e["hp"] = mini(int(e["hp"]), 1)
			e["dmg_mult"] = 0.0
			e.erase("flee_after")
		_act()
		await process_frame


# --- Fights -------------------------------------------------------------------------------

## Fights with the first skill every turn, from what is on disk, up to the card or the end; `noise` rolls the
## global dice and plays sounds in between, as clicking around does. Returns [the log, the run afterwards].
func _fight_from_disk(noise: bool, stop_after: int = 9999) -> Array:
	_reopen()
	var log: Array = []
	await _open_screen_logged(log)
	for k in stop_after:
		if not await _until(func(): return _my_turn() or _carded() or ex._mode == Mode.ENDED) or not _my_turn():
			break
		if noise:
			for x in 1 + k % 3:
				randf()
			root.get_node("Sfx").play("click")
			svc.save_game()
		_act()
		await process_frame
	return [log, _run_bytes()]


func _open_screen_logged(log: Array) -> void:
	ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	ex.results_modal = true
	ex.ready.connect(func(): ex._combat.logged.connect(func(t, _c): log.append(t)))
	root.add_child(ex)
	await ui.settle(3)


func _test_fight() -> void:
	print("A fight starts over with the same dice")
	# In a special place (P9-22); the boss and the elite announce attacks (P9-21). None of it is saved: it is
	# drawn again, the same, from the first round.
	var bal = load("res://scripts/domain/balance.gd")
	bal.override("arenas.chance", 1.0)
	for what in ["an ordinary fight", "the boss", "a night ambush"]:
		_in_room("jefe", "combat", "bosque")
		match what:
			"the boss":
				gs.build_combat_context_for_node(gs.objective_node_id)
			"a night ambush":
				gs.build_ambush_context(gs.current_node_id)
			_:
				gs.build_combat_context_for_node(gs.current_node_id)
		gs.party[2]["hp"] = 3
		gs.run_point = {"at": "fight"}
		svc.save_game()
		var start: String = FileAccess.get_file_as_string(svc.slot_path(1))
		var some: Array = await _fight_from_disk(false, 6)
		var state: Dictionary = JSON.parse_string(start)["run"]
		_check(_disk_run()["state"] == state["state"], "%s: %d turns in, what is on disk is still its start" % [what, 6])
		await _close_screen()
		var one: Array = await _fight_from_disk(false)
		_check(str(_disk_run()["at"]) in ["battle", "end", "done"], "…and once it is over (%s, %d lines) it is saved" % [_disk_run()["at"], one[0].size()])
		await _close_screen()
		var f := FileAccess.open(svc.slot_path(1), FileAccess.WRITE)
		f.store_string(start)
		f.close()
		var two: Array = await _fight_from_disk(true)
		await _close_screen()
		var same: int = 0
		while same < mini(one[0].size(), two[0].size()) and one[0][same] == two[0][same]:
			same += 1
		_check(one[0] == two[0], "the same choices bring the same fight, line by line%s" % (
			"" if one[0] == two[0] else ": line %d of %d: %s → %s" % [same, one[0].size(), one[0].slice(same, same + 2), two[0].slice(same, same + 2)]))
		_check(some[0] == one[0].slice(0, some[0].size()), "…also up to where it was closed the first time")
		if what == "an ordinary fight":
			var places: Array = load("res://scripts/domain/arena.gd").for_region("bosque").map(func(a): return str(a["name"]))
			_check(one[0].any(func(l): return places.any(func(n): return str(l).begins_with(n + ":"))), "…in the same special place")
		_check(one[1] == two[1], "…and the same party, loot and dice afterwards" + _diff(one[1], two[1]))
	bal.reset()


func _test_rerolls() -> void:
	print("A result can't be rolled again")
	for kind in ["curio", "trap", "camp"]:
		_in_room("jefe", kind)
		gs.mission_firewood = 0
		svc.save_game()
		await _open_screen()
		_check(ex._event_panel.visible, "%s: the choice is open" % kind)
		var untouched: String = FileAccess.get_file_as_string(svc.slot_path(1))
		_buttons(ex._event_actions)[0].pressed.emit()
		var disk: Dictionary = _disk_run()
		_check(str(disk["at"]) in ["result", "end"], "it is on disk in the frame it was chosen")
		await ui.settle(2)
		var first: Dictionary = _sight()
		for k in 3:
			await _close_screen()
			_reopen()
			for x in 5:
				randi()
			await _open_screen()
		_check(var_to_str(_sight()) == var_to_str(first), "three times opened, the same result: %s" % [first["card"].slice(0, 6)])
		await _close_screen()
		# Closed before choosing: the same choice, the same result.
		var f := FileAccess.open(svc.slot_path(1), FileAccess.WRITE)
		f.store_string(untouched)
		f.close()
		_reopen()
		await _open_screen()
		_buttons(ex._event_actions)[0].pressed.emit()
		await ui.settle(2)
		_check(var_to_str(_sight()) == var_to_str(first), "…and closing it before choosing doesn't change it either")
		await _close_screen()


# --- Runs that can't be resumed -----------------------------------------------------------

func _test_broken_runs() -> void:
	print("A run that can't be resumed is abandoned, and the campaign is kept")
	_start("caza", "media", "bosque")
	gs.colones = 777
	gs.party[1]["dead"] = true
	gs.party[1]["hp"] = 0
	var name: String = str(gs.party[1]["name"])
	gs.build_combat_context_for_node(gs.current_node_id)
	gs.run_point = {"at": "fight"}
	var good: Dictionary = gs.to_save_dict()
	var people: int = gs.roster.size()
	var state: Dictionary = gs.unpack(good["run"])
	var cases: Dictionary = {
		"not a run": func(s): return "x",
		"empty": func(s): return {},
		"cut short": func(s): var r: Dictionary = good["run"].duplicate(); r["state"] = str(r["state"]).left(900); return r,
		"a letter changed": func(s): var r: Dictionary = good["run"].duplicate(); r["state"] = "A" + str(r["state"]).substr(1); return r,
		"nonsense that checks out": func(s): return {"size": 3, "state": "abcd", "check": gs._check_code(3, "abcd")},
		"other data that checks out": func(s): return gs._pack({"hola": 1}),
		"unknown region": func(s): s["vars"]["current_region_id"] = "limon"; return gs._pack(s),
		"no map": func(s): s["vars"]["mission_region_data"] = {}; return gs._pack(s),
		"missing room": func(s): s["vars"]["current_node_id"] = "r999"; return gs._pack(s),
		"a path to nowhere": func(s): s["vars"]["mission_region_data"]["edges"].append({"from": "r0", "to": "r999"}); return gs._pack(s),
		"unknown item": func(s): s["vars"]["inventory"].append({"id": "motosierra", "qty": 1}); return gs._pack(s),
		"unknown enemy": func(s): s["vars"]["combat_context"]["enemies"][0]["id"] = "chupacabras"; return gs._pack(s),
		"unknown curio": func(s): s["vars"]["mission_region_data"]["nodes"][2]["curio_id"] = "nada"; return gs._pack(s),
		"unknown mission": func(s): s["vars"]["mission"]["type"] = "turismo"; return gs._pack(s),
		"unknown class": func(s): s["heroes"][0]["hero_id"] = "influencer"; return gs._pack(s),
		"unknown skill": func(s): s["heroes"][0]["skill_ids"] = ["siesta"]; return gs._pack(s),
		"somebody who isn't here": func(s): s["heroes"][0]["uid"] = 9999; return gs._pack(s),
		"the same hero twice": func(s): s["heroes"][3] = s["heroes"][0]; return gs._pack(s),
		"nobody alive": func(s): s["heroes"].map(func(h): h["dead"] = true); return gs._pack(s),
		"unknown moment": func(s): s["point"]["at"] = "baile"; return gs._pack(s),
		"a wrong kind of value": func(s): s["vars"]["mission_light"] = "mucha"; return gs._pack(s),
		"a fight without enemies": func(s): s["vars"]["combat_context"] = {}; return gs._pack(s),
	}
	for what in cases:
		var save: Dictionary = good.duplicate(true)
		save["run"] = cases[what].call(state.duplicate(true))
		save = JSON.parse_string(JSON.stringify(save))
		gs.clear_campaign()
		gs.apply_save_data(save)
		_check(not gs.mission_active and gs.run_lost and gs.colones == 777 and gs.roster.size() == people - 1 and Dice.run == null
			and gs.party.size() == 3 and gs.graveyard.any(func(h): return str(h["name"]) == name), what)
	gs.clear_campaign()
	gs.apply_save_data(JSON.parse_string(JSON.stringify(good)))
	_check(gs.mission_active and not gs.run_lost, "(the same save untouched is resumed)")
	good["run"]["build"] = "0.0.1"
	gs.clear_campaign()
	gs.apply_save_data(JSON.parse_string(JSON.stringify(good)))
	_check(gs.mission_active and gs.party.size() == 4, "…also when another build of the game wrote it")
	good.erase("run")
	gs.clear_campaign()
	gs.apply_save_data(JSON.parse_string(JSON.stringify(good)))
	_check(not gs.mission_active and not gs.run_lost, "a save without one (0.8.0-beta) just loads")


# --- Title, crash card, victory -----------------------------------------------------------

func _test_title() -> void:
	print("Title, crash card and victory screen")
	root.size = Vector2i(1280, 720)
	_in_room("jefe", "combat", "bosque")
	var main = load("res://scenes/bootstrap/main.tscn").instantiate()
	root.add_child(main)
	await ui.settle(4)
	var title = main.get_child(0)
	var region: String = gs.region_name("bosque")
	_check(_texts(title.find_child("Slot1", true, false)).any(func(t): return t == "En expedición: " + region), "slot 1's card says where they are")
	_check(title.button("continue").tooltip_text.contains(region), "…and so does Continuar's tooltip")
	title.button("continue").pressed.emit()
	await ui.settle(8)
	ex = main.get_child(0)
	_check(ex.has_signal("expedition_finished") and await _until(_my_turn), "Continuar goes straight to the fight")
	_act()
	await _until(_my_turn)
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	_check(ex._keyboard(key), "Esc opens the menu")
	await ui.settle(3)
	var menu: Window = ex.find_child("ExpeditionMenu", true, false)
	_check(menu != null and _texts(menu).any(func(t): return t.contains("primera ronda")), "it says what happens to the fight")
	var turn: Array = [gs.party.map(func(h): return [h["hp"], h["stress"]])]
	menu.find_child("Title", true, false).pressed.emit()
	await _until(func(): return main.get_child_count() > 0 and main.get_child(0).has_signal("continue_requested"))
	await ui.settle(3)
	title = main.get_child(0)
	_check(gs.mission_active and not gs.saves_held and str(gs.run_point["at"]) == "fight" and title.button("open_1") != null, "back on the title, the expedition is still on")
	root.get_node("BugReport").crash_detected = true
	var card = title.show_start_card()
	await ui.settle(2)
	var said: Node = card.find_child("SavedExpedition", true, false)
	_check(said != null and said.text.contains(region) and said.text.contains("primera ronda"), "the crash card says the expedition is safe")
	card.hide()
	title.button("open_1").pressed.emit()
	await ui.settle(8)
	ex = main.get_child(0)
	_check(await _until(_my_turn), "and into the fight again")
	for h in gs.party:
		h["hp"] = h["hp_max"]
	gs.mission_boss_down()
	ex._combat._ended = true
	ex._clear_enemies()
	ex._mission.open_done("Listo.")
	var before: int = gs.colones
	_buttons(ex._event_actions)[0].pressed.emit()
	await ui.settle(6)
	var paid: int = gs.colones
	_check(main.get_child(0).has_signal("continue_pressed") and paid > before, "home with the pay: the victory screen")
	var shown: Array = _texts(main.get_child(0))
	main.queue_free()
	await ui.settle(2)
	_reopen()
	_check(not gs.mission_active and gs.colones == paid and gs.week == 5, "closed there: paid once, the week still to turn")
	main = load("res://scenes/bootstrap/main.tscn").instantiate()
	root.add_child(main)
	await ui.settle(4)
	main.get_child(0).button("continue").pressed.emit()
	await ui.settle(8)
	_check(main.get_child(0).has_signal("continue_pressed") and _texts(main.get_child(0)) == shown, "Continuar shows the same victory screen")
	main.get_child(0).continue_pressed.emit()
	await ui.settle(8)
	_check(main.get_child(0).has_signal("start_mission_requested") and gs.week == 6 and gs.last_expedition_summary.is_empty(), "and then the town, a week later")
	# A lost run says so in the town.
	_in_room("jefe", "empty")
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(svc.slot_path(1)))
	save["run"]["check"] = "x"
	svc.save_to(svc.slot_path(1), save)
	main._on_continue(1)
	await ui.settle(8)
	_check(main.get_child(0).has_signal("start_mission_requested") and main.get_child(0)._hub_status.text.contains("no se pudo recuperar"), "a run that can't be resumed: the town says so")
	main.queue_free()
	await ui.settle(2)


# --- Cost ---------------------------------------------------------------------------------

func _test_cost() -> void:
	print("What saving costs")
	_start("explorar", "larga", "pueblo_fantasma")
	for k in 25:
		var near: Array = gs.mission_neighbors()
		gs.move_to_node(str(near[randi() % near.size()]))
		gs.mark_node_cleared(gs.current_node_id)
	gs.build_combat_context_for_node(gs.current_node_id)
	gs.run_point = {"at": "fight"}
	var times: Array = []
	for k in 30:
		var t0: int = Time.get_ticks_usec()
		svc.save_game()
		times.append((Time.get_ticks_usec() - t0) / 1000.0)
	times.sort()
	print("  one save in the middle of a long mission (%d rooms): %.1f ms (slowest of 30: %.1f), a file of %.0f kB" % [
		gs.mission_nodes_index.size(), times[15], times[-1], FileAccess.get_file_as_bytes(svc.slot_path(1)).size() / 1024.0])
	var t1: int = Time.get_ticks_usec()
	for k in 30:
		gs.to_save_dict()
	print("  of it, %.1f ms gathering and packing the campaign and the expedition; the rest is the file" % ((Time.get_ticks_usec() - t1) / 30000.0))
	_check(times[0] < SAVE_MS, "the quickest under %.0f ms (the others depend on what else the machine is doing)" % SAVE_MS)
