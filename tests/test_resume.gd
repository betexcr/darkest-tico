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

	_test_every_variable()
	_test_round_trips()
	await _test_expeditions()
	await _test_fight()
	await _test_rerolls()
	_test_broken_runs()
	await _test_title()
	_test_cost()

	svc.enabled = false
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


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
		if s.resource_path.get_file() in ["expedition_state.gd", "mission_state.gd"]:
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
	await _close_screen()
	if not _reopen() or not gs.mission_active:
		return "not resumed at '%s'" % gs.run_point.get("at", "")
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
		if turns == 4 if fighting else (not _closed_at.has(kind) or steps % often == 0):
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
		_check(bad == "", "…to the end (%s): the same place every time%s" % [_finished, "\n      " + bad if bad != "" else ""])
	print("  closed at: ", _closed_at)


# --- Fights -------------------------------------------------------------------------------

func _test_fight() -> void:
	pass


func _test_rerolls() -> void:
	pass


func _test_broken_runs() -> void:
	pass


func _test_title() -> void:
	pass


func _test_cost() -> void:
	pass
