extends SceneTree

## Performance and memory probe (P7-06). Plays the game the way main.gd does (title, town,
## expedition screen, a 4-vs-4 fight, the victory screen, back to town) and measures:
##   - load time (to the first frame drawn) of the title, the town, the map and a 4-vs-4 fight;
##   - frame time during that fight (p50 / p95 / max);
##   - nodes, objects, resources, orphan nodes and static memory at each screen (and texture /
##     video memory when a real renderer runs);
##   - growth of those counts at the town over N expeditions in a row (leaks), each with a new
##     random party in the next region, so new art and new enemies come into play every time;
##   - the size and the save / load time of a late-campaign save (the roster at its 40 beds,
##     the graveyard full, the alforja full, every hero seasoned);
##   - optionally (--textures) where every picture under assets/ is drawn and how big.
## Every number is checked against data/perf_budget.json; the exit code is 1 when one is over.
##
##   godot --headless --path . -s tools/perf_probe.gd -- [options]
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/perf_probe.gd -- [options]        (adds texture / video memory and real draws)
##
## Options (after the "--"):
##   --expeditions N   expeditions in a row for the leak check (default: budget leak.expeditions)
##   --warmup N        expeditions before the leak baseline (default: budget leak.warmup)
##   --skip-imports    leave out the imported-pictures check (a checkout whose .import files
##                     Godot made with its defaults, before tools/texture_import.py ran)
##   --budget PATH     the budget file (default res://data/perf_budget.json)
##   --report PATH     write the results as Markdown (docs/playtests/<date>-perf.md)
##   --json PATH       write the raw results as JSON
##   --textures PATH   also sample every drawn picture (each screen, every building page, the
##                     hero sheet, the info panels, the fight every few frames) and write the
##                     texture audit (pixel size, file size, imported size, largest size drawn)
##   --seed S          RNG seed (default 7)
##   --pck PATH        also check the size of an exported .pck (tools/build.sh) against pck_mb
##   --no-fail         always exit 0 (just measure)
##   --orphans         print the orphan nodes (Node.print_orphan_nodes) at the town at the end
##   --state-sizes     print which autoload variables grew most over the expeditions (bytes)
## Timings depend on the machine: the budget's ms numbers have headroom for a busy cloud CPU
## (doc 13 §7). Counts, bytes and growth do not, and are what the budget really holds.

const BUDGET_PATH := "res://data/perf_budget.json"
const MainScene := "res://scenes/bootstrap/main.tscn"
## Frames to wait for a screen before giving up.
const WAIT_FRAMES := 900
## The bot (like scripts/bootstrap/smoke_check.gd): a hang is STALL_FRAMES frames without
## progress, MAX_FRAMES stops an expedition that never ends.
const BOT_TIME_SCALE := 20.0
const STALL_FRAMES := 900
const MAX_FRAMES := 40000
## Frames the town settles before it is counted (queued frees, deferred layout).
const SETTLE_FRAMES := 12
## Frames of the 4-vs-4 fight timed at normal speed.
const FIGHT_FRAMES := 240
## With --textures, the fight is sampled every this many frames.
const SAMPLE_EVERY := 15
## The symbols the game shows and its font lacks (see _load_symbol_fonts).
const SYMBOLS := "₡⚠✔✕✗←→↑↓↔▲▼▸▾◆◇○●"

var _opts := {"expeditions": -1, "warmup": -1, "skip-imports": false, "budget": BUDGET_PATH, "report": "", "json": "", "textures": "",
	"seed": 7, "pck": "", "no-fail": false, "orphans": false, "state-sizes": false}
var _budget: Dictionary = {}
var _res: Dictionary = {"load_ms": {}, "counts": {}, "frame_ms": {}, "leak": {}, "save": {}, "expeditions": []}
var _fails: Array = []
var _gs: Node
var _main: Node
## --textures: res path -> {"w", "h", "where"} of the largest draw seen.
var _drawn: Dictionary = {}
var _screen_name: String = ""
var _renderer: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _parse_args() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var k: int = 0
	while k < a.size():
		var flag: String = a[k]
		var val: String = a[k + 1] if k + 1 < a.size() else ""
		match flag:
			"--expeditions", "--seed", "--warmup":
				_opts[flag.trim_prefix("--")] = int(val)
				k += 1
			"--budget", "--report", "--json", "--textures", "--pck":
				_opts[flag.trim_prefix("--")] = val
				k += 1
			"--no-fail", "--orphans", "--state-sizes", "--skip-imports":
				_opts[flag.trim_prefix("--")] = true
			_:
				push_warning("perf_probe: unknown option %s" % flag)
		k += 1


func _run() -> void:
	_parse_args()
	_budget = _read_json(str(_opts["budget"]))
	if _budget.is_empty():
		printerr("perf_probe: cannot read %s" % _opts["budget"])
		quit(2)
		return
	if int(_opts["expeditions"]) < 0:
		_opts["expeditions"] = int(_budget.get("leak", {}).get("expeditions", 10))
	seed(int(_opts["seed"]))
	root.size = Vector2i(1280, 720)
	_renderer = RenderingServer.get_current_rendering_driver_name() if DisplayServer.get_name() != "headless" else "headless"
	print("perf_probe: Godot %s, %s, renderer %s, %d expeditions" % [Engine.get_version_info().get("string", "?"),
		OS.get_name(), _renderer, int(_opts["expeditions"])])
	await process_frame
	_load_symbol_fonts()
	_gs = root.get_node("GameState")
	_res["counts"]["boot"] = _snap()

	# --- Load times: the title (main.tscn preloads the town and the expedition scenes) ---
	var t0: int = Time.get_ticks_usec()
	_main = (load(MainScene) as PackedScene).instantiate()
	root.add_child(_main)
	current_scene = _main
	var title: Node = await _wait_child("title_screen.gd")
	await process_frame
	_res["load_ms"]["title"] = _ms(t0)
	if title == null:
		return _abort("the title screen never came up")
	await _settle()
	_res["counts"]["title"] = _snap()
	await _sample("Título")

	# --- The town ---
	_new_party(false)
	t0 = Time.get_ticks_usec()
	_main.call("_open_hub")
	var hub: Node = await _wait_child("hacienda_hub.gd")
	await process_frame
	_res["load_ms"]["hub"] = _ms(t0)
	if hub == null:
		return _abort("the town never came up")
	await _settle()
	_res["counts"]["hub"] = _snap()
	if _opts["textures"] != "":
		await _sample_hub(hub)

	# --- Expeditions: the first one holds the timed map and 4-vs-4 fight ---
	var n: int = int(_opts["expeditions"])
	for k in n:
		var row: Dictionary = await _expedition(k)
		_res["expeditions"].append(row)
		print("  expedition %d/%d: %s in %s, %d frames — at the town: %d nodes, %d objects, %d resources, %d orphans, %.1f MB static%s" % [
			k + 1, n, row["result"], row["region"], row["frames"], row["town"]["nodes"], row["town"]["objects"],
			row["town"]["resources"], row["town"]["orphans"], row["town"]["static_mb"],
			(", %.1f MB textures" % row["town"]["texture_mb"]) if row["town"]["texture_mb"] > 0.0 else ""])
		if row["result"] == "stuck":
			_fails.append("expedition %d did not finish (%s)" % [k + 1, row.get("note", "")])
			break
	_leak_check()
	if bool(_opts["state-sizes"]):
		var rows: Array = _res["expeditions"].filter(func(r): return r.has("state"))
		if rows.size() >= 2:
			var a: Dictionary = rows[0]["state"]
			var b: Dictionary = rows[-1]["state"]
			var grew: Array = []
			for key in b:
				var d: int = int(b[key]) - int(a.get(key, 0))
				if d != 0:
					grew.append([d, key, int(b[key])])
			grew.sort_custom(func(x, y): return absi(x[0]) > absi(y[0]))
			print("perf_probe: autoload variables that changed size (bytes, first -> last town):")
			for g in grew.slice(0, 25):
				print("  %+d  %s (%d)" % g)
	if bool(_opts["orphans"]):
		print("perf_probe: orphan nodes at the town:")
		Node.print_orphan_nodes()

	# --- A late-campaign save ---
	_save_check()
	if not bool(_opts["skip-imports"]):
		_import_check()

	_check_budget()
	if _opts["textures"] != "":
		_write_texture_audit(str(_opts["textures"]))
	if _opts["json"] != "":
		var f := FileAccess.open(str(_opts["json"]), FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(_res, "\t"))
	if _opts["report"] != "":
		_write_report(str(_opts["report"]))
	_print_summary()
	Engine.time_scale = 1.0
	_main.queue_free()
	await process_frame
	quit(0 if _fails.is_empty() or bool(_opts["no-fail"]) else 1)


## The game's font lacks these symbols, so the system lends its own fonts the first time one is
## drawn and keeps them (Windows: Segoe UI Emoji and Symbol, 17 MB, once). Loaded here, before
## any count, or the leak check takes them for growth when a symbol first shows late (P8-10).
func _load_symbol_fonts() -> void:
	var line := TextLine.new()
	line.add_string(SYMBOLS, root.get_theme_default_font() if root.get_theme_default_font() != null else ThemeDB.fallback_font, 16)
	line.get_size()


func _abort(why: String) -> void:
	printerr("perf_probe: FAIL %s" % why)
	quit(1)


# --- Measuring --------------------------------------------------------------------------

func _snap() -> Dictionary:
	return {
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"static_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"texture_mb": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
	}


func _ms(t0: int) -> float:
	return snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1)


func _settle(frames: int = SETTLE_FRAMES) -> void:
	for i in frames:
		await process_frame


## The child of main.gd whose script file is `script_file` once it is ready; null if it never comes.
func _wait_child(script_file: String) -> Node:
	for i in WAIT_FRAMES:
		for c in _main.get_children():
			var s: Script = c.get_script()
			if s != null and s.resource_path.get_file() == script_file and not c.is_queued_for_deletion() and c.is_node_ready():
				return c
		await process_frame
	return null


## A fresh party for the next expedition: the catalog party first, then random classes, so
## every expedition brings other heroes' art (a cache that never lets go shows up as growth).
func _new_party(random_classes: bool) -> void:
	_gs.reset_party_from_catalog(random_classes)
	_gs.reset_inventory_to_starter()
	_gs.colones = 5000


func _regions() -> Array:
	var out: Array = []
	for r in _read_json("res://data/regions.json").get("regions", []):
		if not bool(r.get("final", false)) and not bool(r.get("wip", false)):
			out.append(str(r.get("path", "")))
	return out


## One expedition from the town and back to it, through main.gd: start, play with the bot,
## the victory screen, the end of the week, the new town. Returns its row.
func _expedition(k: int) -> Dictionary:
	var regions: Array = _regions()
	var region: String = str(regions[k % regions.size()])
	_new_party(k > 0)
	_gs.selected_mission_region_path = region
	var row: Dictionary = {"region": region.get_file().get_basename(), "result": "", "frames": 0}
	var t0: int = Time.get_ticks_usec()
	_main.call("_on_start_expedition")
	var screen: Node = await _wait_child("expedition_screen.gd")
	await process_frame
	if screen == null:
		row["result"] = "stuck"
		row["note"] = "no expedition screen"
		return row
	if k == 0:
		_res["load_ms"]["map"] = _ms(t0)
		await _settle(4)
		_res["counts"]["map"] = _snap()
		await _sample("Mapa")
		if _opts["textures"] != "":
			screen.call("_show_page", true)
			await _sample("Mapa · alforja")
			screen.call("_show_page", false)
	var fight_room: String = _rig_four_vs_four(screen) if k == 0 else ""
	var result: Array = [""]
	screen.expedition_finished.connect(func(reason: String): result[0] = reason, CONNECT_ONE_SHOT)
	await _play(screen, result, row, fight_room)
	# main.gd: the victory screen after a won objective, then the town.
	var victory: Node = await _wait_child_quick("victory_screen.gd")
	if victory != null:
		if k == 0:
			await _settle(4)
			await _sample("Victoria · botín")
			victory.call("_on_next")
			await _sample("Victoria · héroes")
		victory.emit_signal("continue_pressed")
	var hub: Node = await _wait_child("hacienda_hub.gd")
	if hub == null:
		row["result"] = "stuck"
		row["note"] = "no town after the expedition"
		return row
	await _settle()
	if k == 0 and _opts["textures"] != "":
		await _sample("Pueblo (evento)")
	row["after"] = _snap()
	# The town differs after a win or a wipe (hero cards, the week's event card): for the leak
	# check it is opened again in one fixed state, the catalog party and no event.
	_new_party(false)
	_gs.active_event_id = ""
	_gs.event_seen = true
	_main.call("_open_hub")
	await process_frame
	hub = await _wait_child("hacienda_hub.gd")
	await _settle()
	row["town"] = _snap()
	if bool(_opts["state-sizes"]):
		row["state"] = _state_sizes()
	return row


## Bytes of every script variable of every autoload (--state-sizes).
func _state_sizes() -> Dictionary:
	var out: Dictionary = {}
	for n in root.get_children():
		if n == current_scene or n.get_script() == null:
			continue
		var links: int = 0
		for sig in n.get_signal_list():
			links += n.get_signal_connection_list(sig["name"]).size()
		out["%s (signal connections)" % n.name] = links
		for prop in n.get_property_list():
			if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
				continue
			var v = n.get(prop["name"])
			if v is Object:
				continue
			out["%s.%s" % [n.name, prop["name"]]] = var_to_bytes(v).size()
	return out


func _wait_child_quick(script_file: String) -> Node:
	for i in 30:
		for c in _main.get_children():
			var s: Script = c.get_script()
			if s != null and s.resource_path.get_file() == script_file and not c.is_queued_for_deletion() and c.is_node_ready():
				return c
		await process_frame
	return null


## The first fight on the way to the boss becomes 4 ordinary one-position enemies of the
## region (a full 4-vs-4 stage). Returns its room id ("" when there is none).
func _rig_four_vs_four(_screen: Node) -> String:
	var loader: Script = load("res://scripts/domain/expedition_loader.gd")
	var path: Array = _path(loader, _gs.current_node_id, _gs.objective_node_id)
	var pool: Array = []
	var gen: Dictionary = _gs.mission_region_data.get("generator", {})
	var enemies: Dictionary = _read_json("res://data/enemies.json")
	var by_id: Dictionary = {}
	var listed = enemies.get("enemies", [])
	if listed is Dictionary:
		by_id = listed
	else:
		for e in listed:
			by_id[str(e.get("id", ""))] = e
	for id in gen.get("enemy_pool", []):
		var e: Dictionary = by_id.get(str(id), {})
		if not e.is_empty() and int(e.get("size", 1)) == 1:
			pool.append(str(id))
	if pool.is_empty():
		pool = ["espanto"]
	for nid in path.slice(1, path.size() - 1):
		var nd: Dictionary = _gs.mission_nodes_index.get(str(nid), {})
		if str(nd.get("type", "")) == "combat":
			var ids: Array = []
			for i in 4:
				ids.append(pool[i % pool.size()])
			nd["enemy_ids"] = ids
			nd.erase("enemy_id")
			return str(nid)
	return ""


## Plays the expedition to its end (a short form of tests/smoke_expedition.gd): the shortest
## path to the boss, the first usable event option, the first usable skill. In the rigged
## 4-vs-4 fight it times FIGHT_FRAMES frames at normal speed first.
func _play(screen: Node, result: Array, row: Dictionary, fight_room: String) -> void:
	Engine.time_scale = BOT_TIME_SCALE
	var loader: Script = load("res://scripts/domain/expedition_loader.gd")
	var frames: int = 0
	var idle: int = 0
	var last_mark: Array = []
	var turns: int = 0
	var rooms: int = 0
	var fight_t0: int = -1
	var timed: Array = []
	var last_tick: int = Time.get_ticks_usec()
	var fight_done: bool = fight_room == ""
	while result[0] == "" and idle < STALL_FRAMES and frames < MAX_FRAMES:
		frames += 1
		await process_frame
		var now: int = Time.get_ticks_usec()
		if not is_instance_valid(screen) or screen.is_queued_for_deletion():
			break
		var mode: int = int(screen.get("_mode"))
		# --- the timed 4-vs-4 fight ---
		if not fight_done and mode == 2 and _gs.current_node_id == fight_room:
			if fight_t0 >= 0 and not screen._combat.active_hero().is_empty() and not _res["load_ms"].has("fight"):
				_res["load_ms"]["fight"] = _ms(fight_t0)
				Engine.time_scale = 1.0
				await _settle(2)
				_res["counts"]["fight"] = _snap()
				_res["counts"]["fight"]["enemies"] = screen._enemy_units.size()
				_res["counts"]["fight"]["heroes"] = screen._hero_units.size()
				await _sample_fight(screen)
				now = Time.get_ticks_usec()
			elif _res["load_ms"].has("fight"):
				timed.append((now - last_tick) / 1000.0)
				if timed.size() >= FIGHT_FRAMES:
					fight_done = true
					Engine.time_scale = BOT_TIME_SCALE
		elif not fight_done and _res["load_ms"].has("fight"):
			fight_done = true  # the fight ended before FIGHT_FRAMES
			Engine.time_scale = BOT_TIME_SCALE
		last_tick = now
		var mark: Array = [rooms, turns, mode, _gs.current_node_id]
		idle = idle + 1 if mark == last_mark else 0
		last_mark = mark
		match mode:
			0:  # EXPLORE
				var path: Array = _path(loader, _gs.current_node_id, _gs.objective_node_id)
				if path.size() >= 2:
					if str(path[1]) == fight_room and fight_t0 < 0:
						fight_t0 = Time.get_ticks_usec()
					screen.call("_on_room_clicked", str(path[1]))
					rooms += 1
			1, 3:  # EVENT, ENDED
				var actions: Array = screen._event_actions.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion() and not b.disabled)
				if not actions.is_empty():
					turns += 1
					actions[0].pressed.emit()
			2:  # COMBAT
				if screen._combat.active_hero().is_empty():
					continue
				var live: Array = screen._skills.get_children().filter(func(b): return not b.is_queued_for_deletion() and not b.disabled)
				if live.is_empty():
					continue
				turns += 1
				var skills: Array = screen._skills.get_children().slice(0, 4).filter(func(b): return not b.disabled and not b.is_queued_for_deletion())
				(skills[0] if not skills.is_empty() else live[-1]).pressed.emit()
				if not screen._pending.is_empty():
					var opts: Array = screen._living_units(str(screen._pending["side"]) == "ally")
					if not opts.is_empty():
						screen._on_unit_clicked(opts[-1])
				if _opts["textures"] != "" and frames % SAMPLE_EVERY == 0:
					_collect(root, "Combate")
	Engine.time_scale = 1.0
	if not timed.is_empty():
		timed.sort()
		_res["frame_ms"] = {"frames": timed.size(), "p50": snappedf(timed[timed.size() / 2], 0.01),
			"p95": snappedf(timed[int(timed.size() * 0.95)], 0.01), "max": snappedf(timed[-1], 0.01)}
	row["frames"] = frames
	row["result"] = result[0] if result[0] != "" else "stuck"
	if row["result"] == "stuck":
		row["note"] = "idle %d frames at mode %d" % [idle, int(screen.get("_mode")) if is_instance_valid(screen) else -1]


func _path(loader: Script, from_id: String, to_id: String) -> Array:
	var prev: Dictionary = {from_id: ""}
	var queue: Array = [from_id]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == to_id:
			break
		for nb in loader.neighbors(_gs.mission_region_data, cur):
			if not prev.has(str(nb)):
				prev[str(nb)] = cur
				queue.append(str(nb))
	if not prev.has(to_id):
		return []
	var p: Array = [to_id]
	while p[0] != from_id:
		p.push_front(prev[p[0]])
	return p


# --- Leaks ------------------------------------------------------------------------------

## Town counts after the warm-up expeditions vs after the last one.
func _leak_check() -> void:
	var rows: Array = _res["expeditions"].filter(func(r): return r.has("town"))
	var warm: int = int(_opts["warmup"]) if int(_opts["warmup"]) >= 1 else int(_budget.get("leak", {}).get("warmup", 2))
	if rows.size() <= warm:
		_res["leak"] = {"note": "fewer than %d expeditions: no leak check" % (warm + 1)}
		return
	var a: Dictionary = rows[warm - 1]["town"]
	var b: Dictionary = rows[-1]["town"]
	var span: int = rows.size() - warm
	var out: Dictionary = {"from_expedition": warm, "to_expedition": rows.size(), "expeditions": span}
	for key in ["nodes", "objects", "resources", "orphans", "static_mb", "texture_mb"]:
		out[key + "_growth"] = snappedf(float(b[key]) - float(a[key]), 0.1)
	out["max_orphans"] = rows.map(func(r): return int(r["town"]["orphans"])).max()
	_res["leak"] = out


# --- Save -------------------------------------------------------------------------------

## A late campaign: every building upgrade bought, the roster at its beds with seasoned heroes
## (all skills known and ranked, gear in every slot, quirks), the graveyard and the alforja
## full, every region cleared. Then saved and loaded back through SaveService.
func _save_check() -> void:
	var saved: Dictionary = _gs.to_save_dict()
	var ups: Dictionary = _read_json("res://data/upgrades.json").get("buildings", {})
	for b in ups:
		var levels: Dictionary = {}
		for track in ups[b]:
			levels[str(track.get("id", ""))] = (track.get("levels", []) as Array).size()
		_gs.building_levels[b] = levels
	var cap: int = _gs.roster_cap()
	var items: Dictionary = _read_json("res://data/items.json")
	var gear: Dictionary = {"weapon": [], "armor": [], "accessory": []}
	for it in items.get("items", []):
		var slot: String = str(it.get("slot", ""))
		if gear.has(slot):
			gear[slot].append(str(it.get("id", "")))
	var quirk_ids: Array = []
	for q in _read_json("res://data/quirks.json").get("quirks", []):
		quirk_ids.append(str(q.get("id", "")))
	var heroes: Array = _read_json("res://data/heroes.json").get("heroes", [])
	_gs.roster.clear()
	_gs.party.clear()
	_gs.graveyard.clear()
	var make := func(i: int) -> Dictionary:
		var t: Dictionary = heroes[i % heroes.size()]
		var h: Dictionary = _gs._instantiate_hero(t)
		h["uid"] = _gs._take_uid()
		h["resolve_level"] = 5
		h["resolve_xp"] = 9999
		var known: Array = (t.get("skill_ids", []) as Array) + (t.get("extra_skill_ids", []) as Array)
		h["skill_known"] = known.duplicate()
		var ranks: Dictionary = {}
		for s in known:
			ranks[str(s)] = 5
		h["skill_ranks"] = ranks
		h["equipment"] = {"weapon": gear["weapon"][i % gear["weapon"].size()], "armor": gear["armor"][i % gear["armor"].size()],
			"accessory1": gear["accessory"][i % gear["accessory"].size()], "accessory2": gear["accessory"][(i + 1) % gear["accessory"].size()]}
		var qs: Array = []
		for j in 6:
			qs.append({"id": quirk_ids[(i * 7 + j) % quirk_ids.size()], "locked": j == 0})
		h["quirks"] = qs
		h["stress"] = 60
		return h
	for i in cap:
		_gs.roster.append(make.call(i))
	for i in 4:
		_gs.party.append(_gs.roster[i])
	for i in _gs.graveyard_cap():
		var g: Dictionary = make.call(i + cap)
		g["dead"] = true
		_gs.graveyard.append(g)
	_gs.inventory.clear()
	var consumables: Array = items.get("items", []).filter(func(it): return str(it.get("slot", "")) == "")
	for i in _gs.inventory_slots():
		_gs.inventory.append({"id": str(consumables[i % consumables.size()].get("id", "")), "qty": 9})
	for r in _regions():
		var rid: String = r.get_file().get_basename()
		_gs.regions_cleared[rid] = {"aprendiz": true, "veterano": true, "campeon": true}
	_gs.week = 60
	_fill_records(items)
	var data: Dictionary = _gs.to_save_dict()
	var path: String = OS.get_user_data_dir().path_join("perf_probe_save.json")
	var ss: Node = root.get_node("SaveService")
	var t0: int = Time.get_ticks_usec()
	var ok: bool = ss.save_to(path, data)
	var save_ms: float = _ms(t0)
	var bytes: int = FileAccess.get_file_as_bytes(path).size() if ok else 0
	t0 = Time.get_ticks_usec()
	var loaded: bool = ss.load_from(path)
	var load_ms: float = _ms(t0)
	var compact: int = JSON.stringify(data).to_utf8_buffer().size()
	_res["save"] = {"roster": cap, "graveyard": _gs.graveyard.size(), "inventory": _gs.inventory.size(),
		"kb": snappedf(bytes / 1024.0, 0.1), "compact_kb": snappedf(compact / 1024.0, 0.1),
		"save_ms": save_ms, "load_ms": load_ms, "ok": ok and loaded and _gs.roster.size() == cap}
	if not _res["save"]["ok"]:
		_fails.append("the late-campaign save did not round-trip (saved %s, loaded %s, roster %d of %d)" % [ok, loaded, _gs.roster.size(), cap])
	for f in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	_gs.apply_save_data(saved)


## A full Bitácora (P9-83), limits.expedition_log rows of a full party with some loot, 60 graves (P9-40) and a full Bestiario (P9-60).
func _fill_records(items: Dictionary) -> void:
	var records = load("res://scripts/domain/records.gd")
	var ids: Array = items.get("items", []).map(func(it): return str(it["id"]))
	_gs.records = records.fresh()
	for i in int(load("res://scripts/domain/balance.gd").num("limits.expedition_log")):
		var loot: Dictionary = {}
		for j in 6:
			loot[ids[(i * 5 + j * 11) % ids.size()]] = 1 + j
		records.log_expedition(_gs.records, records.expedition_row({"week": i, "region": "ruinas_volcanicas", "difficulty": "veterano", "level": 3,
			"result": "objective", "rooms": 14, "rooms_total": 18}, {"loot_colones": 1450, "fights": 7, "elites": 1, "bosses": 1, "reliquias": 4, "items": loot}, _gs.party))
	var bestiary = load("res://scripts/domain/bestiary.gd")
	for id in _gs.enemy_catalog():
		var e: Dictionary = _gs.enemy_data(id)
		for r in ["sotanos", "bosque", "ruinas_volcanicas"]:
			bestiary.note(_gs.records, "seen", e, null, r)
		bestiary.note(_gs.records, "killed", e)
		for s in e["skills"]:
			bestiary.note(_gs.records, "skill", e, s["id"])
	for i in 60:
		var h: Dictionary = _gs.party[i % 4].duplicate()
		h["uid"] = 5000 + i
		h["death"] = {"kind": "enemy", "id": "capataz_de_ceniza", "skill": "rejazo_de_ceniza"}
		records.bury(_gs.records, h, i)


# --- Imported pictures ------------------------------------------------------------------

func _render_kind() -> String:
	return "headless" if _renderer == "headless" else "rendered"


## The weight of every imported picture under assets/ (what the .pck carries) and how many
## .import files differ from data/perf_budget.json `textures` (tools/texture_import.py).
func _import_check() -> void:
	var tex: Dictionary = _budget.get("textures", {})
	var pngs: Array = []
	_list_pngs("res://assets", pngs)
	var bytes: int = 0
	var drift: int = 0
	var example: String = ""
	for p in pngs:
		var imp := ConfigFile.new()
		if imp.load(p + ".import") != OK:
			continue
		var dest: String = str(imp.get_value("remap", "path", ""))
		var f := FileAccess.open(dest, FileAccess.READ) if dest != "" else null
		if f != null:
			bytes += f.get_length()
		var rule: Dictionary = tex.get("default", {})
		for r in tex.get("rules", []):
			if p.trim_prefix("res://").match(str(r.get("glob", ""))):
				rule = r
				break
		var want_mode: int = 1 if str(rule.get("compress", "lossless")) == "lossy" else 0
		var ok: bool = int(imp.get_value("params", "compress/mode", 0)) == want_mode \
			and bool(imp.get_value("params", "mipmaps/generate", false)) == bool(rule.get("mipmaps", false)) \
			and int(imp.get_value("params", "process/size_limit", 0)) == int(rule.get("size_limit", 0))
		if not ok:
			drift += 1
			if example == "":
				example = p.trim_prefix("res://")
	_res["textures"] = {"pictures": pngs.size(), "imported_mb": snappedf(bytes / 1048576.0, 0.1), "drift": drift, "drift_example": example}
	if str(_opts["pck"]) != "":
		var pf := FileAccess.open(str(_opts["pck"]), FileAccess.READ)
		if pf == null:
			_fails.append("cannot read the .pck %s" % _opts["pck"])
		else:
			_res["pck_mb"] = snappedf(pf.get_length() / 1048576.0, 0.1)


# --- Budget -----------------------------------------------------------------------------

func _over(what: String, value: float, limit, unit: String = "") -> void:
	if limit == null:
		return
	if value > float(limit):
		_fails.append("%s: %s%s over the budget of %s%s" % [what, str(value), unit, str(limit), unit])


func _check_budget() -> void:
	var lb: Dictionary = _budget.get("load_ms", {}).duplicate()
	if OS.get_name() == "Windows":
		lb.merge(_budget.get("load_ms_windows", {}), true)
	for k in ["title", "hub", "map", "fight"]:
		if not _res["load_ms"].has(k):
			_fails.append("no %s load time (the %s was never reached)" % [k, k])
			continue
		_over("load %s" % k, float(_res["load_ms"][k]), lb.get(k, null), " ms")
	var fb: Dictionary = _budget.get("frame_ms", {})
	if _res["frame_ms"].is_empty():
		_fails.append("no 4-vs-4 fight was timed")
	else:
		_over("fight frame p95 (%s)" % _render_kind(), float(_res["frame_ms"]["p95"]), fb.get(_render_kind(), {}).get("fight_p95", null), " ms")
	var cb: Dictionary = _budget.get("counts", {})
	for screen in cb:
		if not _res["counts"].has(screen):
			continue
		for key in cb[screen]:
			_over("%s %s" % [screen, key], float(_res["counts"][screen].get(key, 0)), cb[screen][key])
	if _res["counts"].has("fight") and int(_res["counts"]["fight"].get("enemies", 0)) < 4:
		_fails.append("the timed fight had %d enemies, not 4" % int(_res["counts"]["fight"].get("enemies", 0)))
	var leak: Dictionary = _res["leak"]
	var kb: Dictionary = _budget.get("leak", {})
	if leak.has("nodes_growth"):
		for key in ["nodes", "objects", "resources", "orphans", "static_mb", "texture_mb"]:
			_over("growth of %s over %d expeditions" % [key, int(leak["expeditions"])], float(leak[key + "_growth"]), kb.get("max_" + key + "_growth", null))
		_over("orphan nodes at the town", float(leak["max_orphans"]), kb.get("max_orphans", null))
	var tb: Dictionary = _budget.get("textures", {})
	if _res.has("textures"):
		_over("imported pictures", float(_res["textures"]["imported_mb"]), tb.get("imported_mb", null), " MB")
		if int(_res["textures"]["drift"]) > 0:
			_fails.append("%d pictures are not imported with the settings in data/perf_budget.json textures (e.g. %s): run python3 tools/texture_import.py, then godot --headless --path . --import" % [
				int(_res["textures"]["drift"]), str(_res["textures"]["drift_example"])])
	if _res.has("pck_mb"):
		_over("the .pck", float(_res["pck_mb"]), _budget.get("pck_mb", null), " MB")
	var sb: Dictionary = _budget.get("save", {})
	if not _res["save"].is_empty():
		_over("late-campaign save size", float(_res["save"]["kb"]), sb.get("max_kb", null), " KB")
		_over("late-campaign save time", float(_res["save"]["save_ms"]), sb.get("save_ms", null), " ms")
		_over("late-campaign load time", float(_res["save"]["load_ms"]), sb.get("load_ms", null), " ms")


# --- Texture audit (--textures) -----------------------------------------------------------

func _sample(screen: String) -> void:
	if _opts["textures"] == "":
		return
	await _settle(3)
	_collect(root, screen)


func _sample_hub(hub: Node) -> void:
	await _sample("Pueblo")
	for bid in hub.get("_buildings"):
		hub.call("open_building", bid)
		await _sample("Pueblo · %s" % bid)
		hub.call("close_building")
	if not _gs.roster.is_empty():
		hub.call("_show_hero_sheet", _gs.roster[0])
		await _sample("Ficha del héroe")
		await _close_windows(hub)
	var cards: Array = [
		["Tarjeta de héroe", load("res://scripts/ui/hero_card.gd").build(_gs.party[0], "")],
		["Tarjeta de artículo", load("res://scripts/ui/item_tooltip.gd").build("machete_cartago")],
	]
	for row in cards:
		var holder := Control.new()
		holder.position = Vector2(40, 60)
		holder.add_child(row[1])
		root.add_child(holder)
		await _sample(row[0])
		holder.queue_free()
	await _settle(2)


func _sample_fight(screen: Node) -> void:
	if _opts["textures"] == "":
		return
	_collect(root, "Combate")
	screen.call("_show_hero_info", _gs.party[0])
	await _sample("Combate · ficha de héroe")
	if not screen._combat.enemies.is_empty():
		screen.call("_show_enemy_info", screen._combat.enemies[0])
		await _sample("Combate · ficha de enemigo")
	screen.call("_hide_enemy_info")


func _close_windows(n: Node) -> void:
	for c in n.get_children():
		if c is Window and c.visible:
			c.hide()
			c.queue_free()
	await _settle(2)


## Every visible picture under `n` and the size it is drawn at (in the 1280×720 base view).
func _collect(n: Node, screen: String) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	if n is Window and not (n as Window).visible:
		return
	var tex: Texture2D = null
	var drawn := Vector2.ZERO
	if n is TextureRect:
		var tr := n as TextureRect
		tex = tr.texture
		if tex != null:
			drawn = _fit(tex.get_size(), tr.size, tr.stretch_mode) * _scale_of(tr)
	elif n is TextureButton:
		var tb := n as TextureButton
		tex = tb.texture_normal
		if tex != null:
			drawn = (tb.size if tb.ignore_texture_size else tex.get_size()) * _scale_of(tb)
	elif n is Sprite2D:
		var sp := n as Sprite2D
		tex = sp.texture
		if tex != null:
			drawn = tex.get_size() * sp.get_global_transform_with_canvas().get_scale().abs()
	elif n is NinePatchRect:
		var np := n as NinePatchRect
		tex = np.texture
		if tex != null:
			drawn = np.size * _scale_of(np)
	if tex != null and tex.resource_path.begins_with("res://assets/"):
		_note(tex.resource_path, drawn, screen)
	for c in n.get_children():
		_collect(c, screen)


func _scale_of(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas().get_scale().abs()


func _fit(tex: Vector2, box: Vector2, mode: int) -> Vector2:
	if tex.x <= 0.0 or tex.y <= 0.0:
		return Vector2.ZERO
	match mode:
		TextureRect.STRETCH_SCALE:
			return box
		TextureRect.STRETCH_TILE, TextureRect.STRETCH_KEEP, TextureRect.STRETCH_KEEP_CENTERED:
			return tex
		TextureRect.STRETCH_KEEP_ASPECT, TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
			return tex * minf(box.x / tex.x, box.y / tex.y)
		TextureRect.STRETCH_KEEP_ASPECT_COVERED:
			return tex * maxf(box.x / tex.x, box.y / tex.y)
	return box


func _note(path: String, drawn: Vector2, screen: String) -> void:
	if drawn.x <= 0.0 or drawn.y <= 0.0:
		return
	var cur: Dictionary = _drawn.get(path, {})
	if cur.is_empty() or drawn.x * drawn.y > float(cur["w"]) * float(cur["h"]):
		_drawn[path] = {"w": roundi(drawn.x), "h": roundi(drawn.y), "where": screen}


## PNG width and height from its header (the source file, before any import size limit).
static func _png_size(path: String) -> Vector2i:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 24:
		return Vector2i.ZERO
	f.seek(16)
	f.big_endian = true
	return Vector2i(f.get_32(), f.get_32())


static func _file_len(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else 0


static func _list_pngs(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".png"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_list_pngs(dir.path_join(d), out)


func _write_texture_audit(path: String) -> void:
	var pngs: Array = []
	_list_pngs("res://assets", pngs)
	pngs.sort()
	var rows: Array = []
	var folders: Dictionary = {}
	for p in pngs:
		var src: Vector2i = _png_size(p)
		var file_kb: float = _file_len(p) / 1024.0
		var imp := ConfigFile.new()
		var imported_kb: float = 0.0
		var params: String = "not imported"
		if imp.load(p + ".import") == OK:
			var dest: String = str(imp.get_value("remap", "path", ""))
			if dest != "":
				imported_kb = _file_len(dest) / 1024.0
			params = "%s%s%s" % [["lossless", "lossy", "vram", "uncompressed", "basis"][clampi(int(imp.get_value("params", "compress/mode", 0)), 0, 4)],
				", mips" if bool(imp.get_value("params", "mipmaps/generate", false)) else "",
				(", ≤%d" % int(imp.get_value("params", "process/size_limit", 0))) if int(imp.get_value("params", "process/size_limit", 0)) > 0 else ""]
		var d: Dictionary = _drawn.get(p, {})
		var side: int = maxi(src.x, src.y)
		var drawn_side: int = maxi(int(d.get("w", 0)), int(d.get("h", 0)))
		var folder: String = p.trim_prefix("res://assets/").get_slice("/", 0)
		var fr: Dictionary = folders.get(folder, {"n": 0, "seen": 0, "file_kb": 0.0, "imported_kb": 0.0, "max_side": 0, "max_drawn": 0, "where": ""})
		fr["n"] += 1
		fr["file_kb"] += file_kb
		fr["imported_kb"] += imported_kb
		fr["max_side"] = maxi(fr["max_side"], side)
		if not d.is_empty():
			fr["seen"] += 1
			if drawn_side > int(fr["max_drawn"]):
				fr["max_drawn"] = drawn_side
				fr["where"] = str(d["where"])
		folders[folder] = fr
		rows.append({"path": p.trim_prefix("res://"), "w": src.x, "h": src.y, "file_kb": file_kb, "imported_kb": imported_kb,
			"params": params, "drawn": ("%d×%d" % [d["w"], d["h"]]) if not d.is_empty() else "", "where": str(d.get("where", "")),
			"ratio": float(side) / float(drawn_side) if drawn_side > 0 else 0.0})
	var L: Array = []
	L.append("# Texture audit (P7-06)")
	L.append("")
	L.append("Generated by `tools/perf_probe.gd --textures` (renderer: %s, %s). \"Drawn\" is the largest size a picture was seen on screen in the 1280×720 base view (the window scales it up: ×1.5 at 1080p, ×2 at 1440p); a picture that was not on any sampled screen has no drawn size. \"Imported\" is the `.ctex` in `.godot/imported` that the `.pck` carries." % [_renderer, Time.get_date_string_from_system()])
	L.append("")
	L.append("## By folder")
	L.append("")
	L.append("| Folder | Files | Seen | Source px (largest side) | Largest drawn (side) | Where | PNG MB | Imported MB |")
	L.append("|---|---:|---:|---:|---:|---|---:|---:|")
	var tot_file: float = 0.0
	var tot_imp: float = 0.0
	var names: Array = folders.keys()
	names.sort()
	for f in names:
		var fr: Dictionary = folders[f]
		tot_file += fr["file_kb"]
		tot_imp += fr["imported_kb"]
		L.append("| %s | %d | %d | %d | %s | %s | %.1f | %.1f |" % [f, fr["n"], fr["seen"], fr["max_side"],
			str(fr["max_drawn"]) if int(fr["max_drawn"]) > 0 else "—", fr["where"], fr["file_kb"] / 1024.0, fr["imported_kb"] / 1024.0])
	L.append("| **all** | %d | %d | | | | %.1f | %.1f |" % [pngs.size(), _drawn.size(), tot_file / 1024.0, tot_imp / 1024.0])
	L.append("")
	L.append("## Every picture seen on screen, most oversized first")
	L.append("")
	L.append("| Picture | Source px | Drawn | × | Where | PNG KB | Imported KB | Import |")
	L.append("|---|---:|---:|---:|---|---:|---:|---|")
	var seen: Array = rows.filter(func(r): return float(r["ratio"]) > 0.0)
	seen.sort_custom(func(a, b): return float(a["ratio"]) > float(b["ratio"]))
	for r in seen:
		L.append("| `%s` | %d×%d | %s | %.1f | %s | %.0f | %.0f | %s |" % [r["path"], r["w"], r["h"], r["drawn"], r["ratio"], r["where"], r["file_kb"], r["imported_kb"], r["params"]])
	L.append("")
	L.append("## Not seen on a sampled screen")
	L.append("")
	L.append("| Picture | Source px | PNG KB | Imported KB | Import |")
	L.append("|---|---:|---:|---:|---|")
	for r in rows.filter(func(r): return float(r["ratio"]) <= 0.0):
		L.append("| `%s` | %d×%d | %.0f | %.0f | %s |" % [r["path"], r["w"], r["h"], r["file_kb"], r["imported_kb"], r["params"]])
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_fails.append("cannot write %s" % path)
		return
	f.store_string("\n".join(L) + "\n")
	print("perf_probe: texture audit -> %s (%d pictures, %d seen)" % [path, pngs.size(), _drawn.size()])


# --- Output -----------------------------------------------------------------------------

func _print_summary() -> void:
	print("perf_probe results (renderer %s; timings measured on this machine, under its load):" % _renderer)
	print("  load ms: %s" % JSON.stringify(_res["load_ms"]))
	print("  fight frame ms: %s" % JSON.stringify(_res["frame_ms"]))
	for s in _res["counts"]:
		print("  %s: %s" % [s, JSON.stringify(_res["counts"][s])])
	print("  leak: %s" % JSON.stringify(_res["leak"]))
	print("  save: %s" % JSON.stringify(_res["save"]))
	print("  pictures: %s%s" % [JSON.stringify(_res.get("textures", {})), ("; pck %.1f MB" % _res["pck_mb"]) if _res.has("pck_mb") else ""])
	if _fails.is_empty():
		print("perf_probe: PASS, every number within data/perf_budget.json")
	else:
		for l in _fails:
			print("  OVER %s" % l)
		print("perf_probe: FAIL, %d over budget" % _fails.size())


func _write_report(path: String) -> void:
	var L: Array = []
	L.append("# Performance probe (P7-06)")
	L.append("")
	L.append("`tools/perf_probe.gd`, %s, renderer `%s`, %d expeditions, seed %d. Timings were measured on a shared 4-core cloud machine that other jobs may be using, and with `opengl3` on xvfb the frames are rendered in software: read them as upper bounds. Counts, bytes and growth do not depend on the load." % [
		Time.get_date_string_from_system(), _renderer, int(_opts["expeditions"]), int(_opts["seed"])])
	L.append("")
	L.append("## Load (to the first frame drawn) and frame time")
	L.append("")
	L.append("| Screen | ms | Budget |")
	L.append("|---|---:|---:|")
	for k in ["title", "hub", "map", "fight"]:
		L.append("| %s | %s | %s |" % [k, str(_res["load_ms"].get(k, "—")), str(_budget.get("load_ms", {}).get(k, "—"))])
	if not _res["frame_ms"].is_empty():
		L.append("| 4-vs-4 fight frame, p50 / p95 / max (%d frames) | %s / %s / %s | p95 ≤ %s |" % [_res["frame_ms"]["frames"], _res["frame_ms"]["p50"],
			_res["frame_ms"]["p95"], _res["frame_ms"]["max"], str(_budget.get("frame_ms", {}).get(_render_kind(), {}).get("fight_p95", "—"))])
	L.append("")
	L.append("## Counts per screen")
	L.append("")
	L.append("| Screen | Nodes | Objects | Resources | Orphan nodes | Static MB | Texture MB | Video MB |")
	L.append("|---|---:|---:|---:|---:|---:|---:|---:|")
	for s in _res["counts"]:
		var c: Dictionary = _res["counts"][s]
		L.append("| %s | %d | %d | %d | %d | %.1f | %.1f | %.1f |" % [s, c["nodes"], c["objects"], c["resources"], c["orphans"], c["static_mb"], c["texture_mb"], c["video_mb"]])
	L.append("")
	L.append("## The town after each expedition (leaks)")
	L.append("")
	L.append("| # | Region | Result | Frames | Nodes | Objects | Resources | Orphans | Static MB | Texture MB |")
	L.append("|---:|---|---|---:|---:|---:|---:|---:|---:|---:|")
	var i: int = 0
	for r in _res["expeditions"]:
		i += 1
		var t: Dictionary = r.get("town", {})
		if t.is_empty():
			L.append("| %d | %s | %s | %d | | | | | | |" % [i, r["region"], r["result"], r["frames"]])
			continue
		L.append("| %d | %s | %s | %d | %d | %d | %d | %d | %.1f | %.1f |" % [i, r["region"], r["result"], r["frames"], t["nodes"], t["objects"], t["resources"], t["orphans"], t["static_mb"], t["texture_mb"]])
	L.append("")
	L.append("Growth from expedition %s to %s: %s" % [str(_res["leak"].get("from_expedition", "—")), str(_res["leak"].get("to_expedition", "—")), JSON.stringify(_res["leak"])])
	L.append("")
	L.append("## Late-campaign save")
	L.append("")
	L.append("| Roster | Graveyard | Alforja slots | Size KB (as saved) | Compact JSON KB | Save ms | Load ms |")
	L.append("|---:|---:|---:|---:|---:|---:|---:|")
	var sv: Dictionary = _res["save"]
	if not sv.is_empty():
		L.append("| %d | %d | %d | %.1f | %.1f | %s | %s |" % [sv["roster"], sv["graveyard"], sv["inventory"], sv["kb"], sv["compact_kb"], sv["save_ms"], sv["load_ms"]])
	L.append("")
	if _res.has("textures"):
		L.append("## Pictures")
		L.append("")
		L.append("%d pictures, %.1f MB imported (budget %s MB), %d with import settings other than data/perf_budget.json%s." % [_res["textures"]["pictures"],
			_res["textures"]["imported_mb"], str(_budget.get("textures", {}).get("imported_mb", "—")), _res["textures"]["drift"],
			(", .pck %.1f MB (budget %s MB)" % [_res["pck_mb"], str(_budget.get("pck_mb", "—"))]) if _res.has("pck_mb") else ""])
		L.append("")
	L.append("## Result")
	L.append("")
	if _fails.is_empty():
		L.append("Every number is within `data/perf_budget.json`.")
	else:
		for l in _fails:
			L.append("- OVER: %s" % l)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(L) + "\n")


static func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var v = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}
