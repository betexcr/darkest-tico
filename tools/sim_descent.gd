extends "res://tools/playtest_campaign.gd"

## How far typical parties get in El Pozo sin Fondo (P9-12b, doc 05 §6): the campaign bot walks descents on the
## real expedition screen, room by room to the stairs, with the shared hero policy (tools/sim_policy.gd).
##   godot --headless --path . -s tools/sim_descent.gd -- --runs 50 --level 6 --ranks 5 --gear 4
## --runs N, --seed N, --party a,b,c,d (default: a different open party every run), --level / --ranks / --gear N
## (as playtest_campaign's --start-*), --kit short|full (provisions carried), --leave P (careful: leaves on a
## landing with a hero dead, the party under P% of its PV on average, or someone past 100 stress; 0 = never, until
## they fall), --max N (stop there), --set path=value (data/descent.json, dotted), --clauses a,b.
## --verbose 1 prints every run.
## Prints how many reached each floor, the median, the deaths and what each run brought home.

const DescentScript := preload("res://scripts/domain/descent.gd")

var _d := {"runs": 20, "seed": 1, "party": [], "level": 0, "ranks": 1, "gear": 0, "kit": "full", "leave": 0, "max": 40, "set": [], "clauses": [], "verbose": 0}


func _parse_descent() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for k in range(0, a.size() - 1, 2):
		var key: String = a[k].trim_prefix("--")
		if not _d.has(key):
			push_warning("sim_descent: unknown option %s" % a[k])
		elif key == "set":
			_d["set"].append(a[k + 1])
		elif _d[key] is Array:
			_d[key] = Array(a[k + 1].split(",", false))
		elif _d[key] is int:
			_d[key] = int(a[k + 1])
		else:
			_d[key] = a[k + 1]


func _override(kv: String) -> void:
	var at: PackedStringArray = kv.get_slice("=", 0).split(".")
	var box = DescentScript.data()
	for i in at.size() - 1:
		box = box[int(at[i])] if box is Array else box[at[i]]
	var v = JSON.parse_string(kv.get_slice("=", 1))
	if box is Array:
		box[int(at[-1])] = v
	else:
		box[at[-1]] = v


func _run() -> void:
	await process_frame
	_parse_descent()
	# Nobody is watching: animations over in a frame or two.
	Engine.time_scale = 400.0
	root.get_node("Settings").set_value("reduced_motion", true)
	seed(int(_d["seed"]))
	for kv in _d["set"]:
		_override(str(kv))
	_gs = root.get_node("GameState")
	_loader = load("res://scripts/domain/expedition_loader.gd")
	_scene = load("res://scenes/expedition/expedition_screen.tscn")
	_opts.merge({"start-level": _d["level"], "start-ranks": _d["ranks"], "start-gear": _d["gear"], "clauses": _d["clauses"]}, true)
	print("## Descent — %d runs, resolve %d, ranks %d, %d gear, kit %s, %s, seed %d%s" % [_d["runs"], _d["level"], _d["ranks"], _d["gear"],
		_d["kit"], "until they fall" if int(_d["leave"]) <= 0 else "leaving under %d%% PV" % _d["leave"], _d["seed"], " " + str(_d["set"]) if not _d["set"].is_empty() else ""])
	var t0: int = Time.get_ticks_msec()
	var rows: Array = []
	for i in int(_d["runs"]):
		rows.append(await _one(i))
		if bool(_d["verbose"]):
			print("  %s" % rows[-1])
	_report(rows)
	print("Done in %.1f s." % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)


## In a won campaign every class is open.
func _class_ids() -> Array:
	for r in _gs.MissionsScript.data()["regions"]:
		_gs.regions_cleared[r] = {"aprendiz": 1}
	return _gs.unlocked_class_ids()


func _pick_party() -> Array:
	if not _d["party"].is_empty():
		return _d["party"]
	# One class per position, from the front, as a player would line them up.
	var ids: Array = _class_ids()
	var out: Array = []
	for pos in [1, 2, 3, 4]:
		var fit: Array = ids.filter(func(id): return not out.has(id) and (_gs.get_hero_template(str(id)).get("ranks", []) as Array).any(func(r): return int(r) == pos))
		if fit.is_empty():
			fit = ids.filter(func(id): return not out.has(id))
		out.append(fit[randi() % fit.size()])
	return out


func _one(i: int) -> Dictionary:
	_opts["party"] = _pick_party()
	_new_campaign()
	_gs.party = _gs.roster.slice(0, 4)
	_gs.week = 50 + i
	for r in _gs.MissionsScript.data()["regions"]:
		_gs.regions_cleared[r] = {"aprendiz": 1}
	_gs.story_flags = {"campaign_won": true}
	_gs.inventory.clear()
	var kit: Dictionary = DescentScript.kit(str(_d["kit"]))
	for id in kit:
		_gs.add_item(str(id), int(kit[id]))
	_gs.select_mission("pozo")
	var row: Dictionary = {"week": _gs.week, "hunger": 0, "unfed": 0, "disarmed": 0, "careful": 0, "trap_hits": 0, "curios": 0, "camped": false,
		"items_used": 0, "floor": 1, "landed": false, "deaths": 0, "result": "no start", "bank": {}, "party": "/".join(PackedStringArray(_opts["party"].map(func(x): return str(x))))}
	if not _gs.start_mission():
		push_error("sim_descent: it did not start")
		return row
	await _walk_down(row)
	return row


func _walk_down(row: Dictionary) -> void:
	_finished = ""
	var screen = _scene.instantiate()
	screen.set_script(load("res://tools/sim_screen.gd"))
	screen.expedition_finished.connect(func(reason: String): _finished = reason)
	root.add_child(screen)
	await process_frame
	var policy = SimPolicyScript.new(screen._combat, _gs, "smart")
	policy.use_items = true
	var room_done: String = ""
	var floor_seen: int = 0
	for step in MAX_STEPS:
		if bool(_d["verbose"]) and step % 5000 == 4999:
			print("    step %d: mode %d, floor %d, %s, event '%s'" % [step, screen._mode, _gs.descent_floor(), _gs.current_node_id, screen._event_title.text])
		if _finished != "":
			break
		await process_frame
		row["floor"] = _gs.descent_floor() if _gs.mission_active else row["floor"]
		row["landed"] = bool(_gs.mission.get("landed", false)) if _gs.mission_active else row["landed"]
		if _gs.mission_active:
			row["bank"] = _gs.mission["bank"].duplicate()
		match int(screen._mode):
			0:
				if room_done != "%d:%s" % [_gs.descent_floor(), _gs.current_node_id]:
					room_done = "%d:%s" % [_gs.descent_floor(), _gs.current_node_id]
					row["items_used"] += _use_items_between_rooms()
				if floor_seen != _gs.descent_floor():
					floor_seen = _gs.descent_floor()
				if _gs.on_landing():
					screen._mission.descent.go_down()
					continue
				var path: Array = _way()
				if path.size() >= 2:
					screen._on_room_clicked(str(path[1]))
			1, 3:
				if screen._event_title.text.begins_with("Descanso del piso"):
					var out: bool = _should_leave() or _gs.descent_floor() >= int(_d["max"])
					if out:
						screen._mission.go_home()
					else:
						screen._mission.descent.go_down()
				else:
					_event_step(screen, row)
			2:
				if screen._combat._awaiting_hero:
					var hero: Dictionary = screen._combat.active_hero()
					if not hero.is_empty() and screen._pending.is_empty():
						screen._clear_skills()
						_gs.equip_turn_hero = {}
						policy.act(hero)
	row["result"] = _finished if _finished != "" else "stuck"
	row["deaths"] = _gs.party.filter(func(h): return bool(h.get("dead", false))).size()
	screen.queue_free()
	await process_frame


## A player does not know where the stairs are: the nearest room not visited yet, the fogata first when they
## know of it and somebody needs it.
func _way() -> Array:
	var stairs: String = _gs.descent_stairs()
	var here: String = _gs.current_node_id
	if _gs.is_room_revealed(stairs) and not _fire_wanted():
		return _path_to(here, stairs)
	var prev: Dictionary = {here: ""}
	var queue: Array = [here]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		for nb in _loader.neighbors(_gs.mission_region_data, cur):
			var n: String = str(nb)
			if prev.has(n):
				continue
			prev[n] = cur
			if not _gs.visited_node_ids.has(n) and (n != stairs or not _fire_wanted()):
				return _path_to(here, n)
			if n != stairs:
				queue.append(n)
	return _path_to(here, stairs)


func _fire_wanted() -> bool:
	return _gs.mission_firewood > 0 and _gs.mission_nodes_index.values().any(func(nd): return str(nd["type"]) == "camp" and _gs.can_camp_at(str(nd["id"])))


func _should_leave() -> bool:
	if int(_d["leave"]) <= 0:
		return false
	var hp: float = 0.0
	for h in _gs.party:
		if bool(h.get("dead", false)) or int(h.get("stress", 0)) >= 100:
			return true
		hp += float(h["hp"]) / maxf(float(h["hp_max"]), 1.0)
	return hp / _gs.party.size() * 100.0 < float(_d["leave"])


## Floors finished: the one they were on, or the one above if they never saw its stairs.
static func _done(r: Dictionary) -> int:
	return int(r["floor"]) if bool(r["landed"]) else int(r["floor"]) - 1


func _report(rows: Array) -> void:
	var depths: Array = rows.map(_done)
	depths.sort()
	var n: int = depths.size()
	print("Floors finished: median %d, average %.1f, best %d, quarter %d / %d" % [depths[n / 2], float(depths.reduce(func(a, b): return a + b, 0)) / n, depths[-1], depths[n / 4], depths[n * 3 / 4]])
	var line: PackedStringArray = PackedStringArray()
	for f in range(1, int(depths[-1]) + 1):
		line.append("%d: %d%%" % [f, roundi(100.0 * depths.filter(func(d): return d >= f).size() / n)])
	print("Reached the stairs of floor: " + ", ".join(line))
	var res: Dictionary = {}
	for r in rows:
		res[r["result"]] = int(res.get(r["result"], 0)) + 1
	var home: Array = rows.filter(func(r): return r["result"] == "objective")
	print("Ended: %s; heroes lost per run %.1f; hungry stops unfed %.1f" % [res, float(rows.reduce(func(a, r): return a + int(r["deaths"]), 0)) / n, float(rows.reduce(func(a, r): return a + int(r["unfed"]), 0)) / n])
	if not home.is_empty():
		print("Brought home (average of the %d that left): %d colones, %.1f XP, %.1f Reliquias" % [home.size(),
			home.reduce(func(a, r): return a + int(r["bank"]["colones"]), 0) / home.size(), float(home.reduce(func(a, r): return a + int(r["bank"]["xp"]), 0)) / home.size(), float(home.reduce(func(a, r): return a + int(r["bank"]["reliquias"]), 0)) / home.size()])
