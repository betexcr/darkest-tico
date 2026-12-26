extends "res://scripts/state/campaign_save.gd"

## GameState, layer 8 of 9 (P9-13, doc 13 §2.2): the expedition in progress, in the save. `run_point` says
## where the expedition screen is (scripts/expedition/run_keeper.gd marks it and comes back to it); the rest is
## the running mission's variables (RUN_VARS), the party exactly as it is, and the dice.
## - The state is kept byte for byte (var_to_bytes, compressed), not as JSON: a fight that starts over must
##   find the same whole numbers, decimals and order to roll the same. `tools/show_run.gd` prints it.
## - A run that is damaged, or that names something this build doesn't have, is not resumed: the party is
##   back in the hacienda with what the campaign's save says (`run_lost`).


## A new variable of an expedition goes here, or in NOT_IN_RUN with the reason: tests/test_resume.gd fails
## for one that is in neither. Plain data only (numbers, texts, arrays, dictionaries), and
## `end_mission_abandon` or `start_mission` must reset it.
const RUN_VARS := ["current_region_id", "mission_region_data", "mission_light", "moves_since_meal", "rooms_since_fight",
	"current_node_id", "visited_node_ids", "previous_node_id", "cleared_node_ids", "objective_node_id", "mission_params",
	"combat_context", "pending_hazards", "pending_scout_note", "node_item_uses", "scouted_node_ids", "mission_difficulty",
	"mission_firewood", "camped_node_ids", "mission_roaming", "mission", "mission_start_snapshot", "mission_event",
	"mission_ledger", "mission_accounts", "inventory",
	# Also a key of the campaign's save, but JSON sorts it, and a new bond is drawn in its order.
	"bonds"]
## Variables of expedition_state.gd and mission_state.gd that the run leaves out.
const NOT_IN_RUN := {
	"mission_nodes_index": "the rooms of mission_region_data by id: built again on load",
	"mission_start_logs": "log lines, shown once on the way in",
	"last_expedition_summary": "the expedition is over: saved on its own (to_save_dict)",
	"combat_return_victory": "legacy, unused", "combat_return_node_id": "legacy, unused",
	"selected_mission_region_path": "saved with the campaign", "selected_difficulty_id": "saved with the campaign",
	"mission_offers": "saved with the campaign", "selected_mission_id": "saved with the campaign",
	"_starting_offer": "only while start_mission runs",
	"_region_levels": "cache", "_region_mods": "cache",
}
## What _sanitize_runtime_hero takes off a hero because it only means something during an expedition.
const RUN_HERO_KEYS := ["camp_buffs", "underlevel_stress_pct"]
## Where the screen can be; run_keeper.gd says what each one holds.
const RUN_POINTS := ["enter", "entered", "idle", "result", "fight", "battle", "camp", "landing", "done", "failed", "end"]

## Where the expedition screen is: {at: one of RUN_POINTS, …what that place needs}.
var run_point: Dictionary = {}
## This expedition was loaded from a save (the screen goes back to `run_point`), not just started.
var run_resumed: bool = false
## True from the first round of a fight to its end: the save on disk is the fight's start, and nothing
## writes over it (SaveService.save_game).
var saves_held: bool = false
## The save had an expedition that could not be resumed; the hub says so once.
var run_lost: bool = false


# --- The expedition's dice and its beginning and end --------------------------------------

func _start_with(region_path: String, offer: Dictionary) -> bool:
	Dice.start(randi())
	run_point = {"at": "enter"}
	run_resumed = false
	saves_held = false
	var ok: bool = super._start_with(region_path, offer)
	if not ok:
		Dice.stop()
	return ok


func end_mission_abandon() -> void:
	super.end_mission_abandon()
	run_point = {}
	saves_held = false
	Dice.stop()


# --- Saving -------------------------------------------------------------------------------

func to_save_dict() -> Dictionary:
	var out: Dictionary = super.to_save_dict()
	if mission_active:
		out["run"] = _run_to_save()
	elif not last_expedition_summary.is_empty():
		# The victory screen is open: the pay is in the bag, the week has not turned yet.
		out["run_over"] = _pack(last_expedition_summary)
	return out


static func _build() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


## {region, mission, at: plain, for the title screen; build: the game's version; size, state, check: everything else}.
func _run_to_save() -> Dictionary:
	var vars: Dictionary = {}
	for v in RUN_VARS:
		vars[v] = get(v)
	var out: Dictionary = _pack({"vars": vars, "heroes": party, "dice": Dice.save(), "point": run_point,
		"tones": _tones_in([run_point, pending_hazards], {})})
	out.merge({"build": _build(), "region": current_region_id, "mission": str(mission.get("type", "")), "at": str(run_point.get("at", ""))})
	return out


static func _check_code(size: int, text: String) -> String:
	return ("%d:%s" % [size, text]).sha256_text()


static func _pack(state: Dictionary) -> Dictionary:
	var bytes: PackedByteArray = var_to_bytes(state)
	var text: String = Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_ZSTD))
	return {"size": bytes.size(), "state": text, "check": _check_code(bytes.size(), text)}


## The state `_pack` made, or {} when it is not whole.
static func unpack(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("state", null) is String or _check_code(int(raw.get("size", 0)), raw["state"]) != str(raw.get("check", "")):
		return {}
	var bytes: PackedByteArray = Marshalls.base64_to_raw(raw["state"]).decompress(int(raw.get("size", 0)), FileAccess.COMPRESSION_ZSTD)
	var state: Variant = bytes_to_var(bytes) if not bytes.is_empty() else null
	return state if state is Dictionary else {}


## Result lines are good or bad news by what ResultTone remembers, not by their words: {line: tone}.
static func _tones_in(what: Variant, out: Dictionary) -> Dictionary:
	if what is String:
		if ResultTone.has(what):
			out[what] = ResultTone.of(what)
	elif what is Dictionary:
		for k in what:
			_tones_in(what[k], out)
	elif what is Array or what is PackedStringArray:
		for x in what:
			_tones_in(x, out)
	return out


# --- Loading ------------------------------------------------------------------------------

func apply_save_data(data: Dictionary) -> void:
	super.apply_save_data(data)
	run_lost = false
	last_expedition_summary = unpack(data.get("run_over", null))
	var raw: Variant = data.get("run", null)
	if raw == null or _load_run(raw):
		return
	push_warning("GameState: the expedition in the save can't be resumed; the party is back in the hacienda")
	run_lost = true
	_party_comes_home(week)


## Puts a saved expedition back as it was. False, with nothing changed, when it can't be.
func _load_run(raw: Variant) -> bool:
	var state: Dictionary = unpack(raw)
	var why: String = _run_problem(state)
	if why != "":
		push_warning("GameState: saved expedition: %s" % why)
		return false
	var vars: Dictionary = state["vars"]
	for v in RUN_VARS:
		set(v, vars.get(v, get(v)))
	mission_nodes_index = ExpeditionLoaderScript.node_by_id(mission_region_data)
	# The squad's leader is one of its enemies, not a copy (build_combat_context_for_node).
	for e in combat_context.get("enemies", []):
		if e == combat_context.get("enemy", {}):
			combat_context["enemy"] = e
			break
	party = []
	for e in state["heroes"]:
		# The same build: the hero as they were, to the last detail (the order of what they know decides
		# what the fogata deals). Another one: brought up to date first, like the roster.
		var h: Dictionary = e
		if str(raw.get("build", "")) != _build():
			h = _sanitize_runtime_hero(e)
			for k in RUN_HERO_KEYS:
				if e.has(k):
					h[k] = e[k]
		for k in roster.size():
			if int(roster[k].get("uid", 0)) == int(h["uid"]):
				roster[k] = h
		party.append(h)
	for line in state["tones"]:
		ResultTone.tag(line, int(state["tones"][line]))
	run_point = state["point"]
	Dice.restore(state["dice"])
	mission_active = true
	run_resumed = true
	_arm_stress_rules()
	return true


## Why this build can't go on with a saved expedition, or "". The check code has already caught damage; what
## is left is a region, room, item, enemy or hero that a different build no longer has.
func _run_problem(state: Dictionary) -> String:
	for k in ["vars", "point", "tones"]:
		if not state.get(k, null) is Dictionary:
			return "damaged"
	if not state.get("heroes", null) is Array or not state.get("dice", null) is Array or state["dice"].size() != 2:
		return "damaged"
	var vars: Dictionary = state["vars"]
	for v in vars:
		if RUN_VARS.has(v) and typeof(vars[v]) != typeof(get(v)):
			return "%s is not what it should be" % v
	if not RUN_POINTS.has(str(state["point"].get("at", ""))):
		return "unknown point '%s'" % state["point"].get("at", "")
	var region: Dictionary = vars.get("mission_region_data", {})
	if region_path_of(str(vars.get("current_region_id", ""))) == "" or str(region.get("region_id", "")) != str(vars["current_region_id"]):
		return "unknown region '%s'" % vars.get("current_region_id", "")
	if MissionsScript.type_of(str(vars.get("mission", {}).get("type", ""))).is_empty():
		return "unknown mission '%s'" % vars.get("mission", {}).get("type", "")
	if str(state["point"]["at"]) == "fight" and vars.get("combat_context", {}).get("enemies", []).is_empty():
		return "a fight against nobody"
	return _map_problem(vars, region) + _party_problem(state["heroes"], str(state["point"]["at"])) + _bag_problem(vars.get("inventory", []))


func _map_problem(vars: Dictionary, region: Dictionary) -> String:
	var nodes: Dictionary = ExpeditionLoaderScript.node_by_id(region)
	var rooms: Array = [vars.get("current_node_id", "")]
	for v in ["visited_node_ids", "cleared_node_ids", "scouted_node_ids", "camped_node_ids"]:
		rooms.append_array(vars.get(v, []))
	for e in region.get("edges", []):
		rooms.append_array([e.get("from", ""), e.get("to", "")] if e is Dictionary else [""])
	for k in ["previous_node_id", "objective_node_id"]:
		if str(vars.get(k, "")) != "":
			rooms.append(vars[k])
	if vars.get("mission_roaming", {}).has("node"):
		rooms.append(vars["mission_roaming"]["node"])
	for id in rooms:
		if not nodes.has(str(id)):
			return "missing room '%s'. " % id
	var foes: Array = vars.get("combat_context", {}).get("enemies", []).map(func(e): return str(e.get("id", "")))
	for id in nodes:
		foes.append_array(nodes[id].get("enemy_ids", []))
		if nodes[id].has("curio_id") and get_curio(str(nodes[id]["curio_id"])).is_empty():
			return "unknown curio '%s'. " % nodes[id]["curio_id"]
		if nodes[id].has("trap_id") and TrapRulesScript.get_trap(str(nodes[id]["trap_id"])).is_empty():
			return "unknown trap '%s'. " % nodes[id]["trap_id"]
	if vars.get("mission", {}).has("prey"):
		foes.append(vars["mission"]["prey"].get("enemy_id", ""))
	for id in foes:
		if not _enemies_by_id.has(str(id)):
			return "unknown enemy '%s'. " % id
	return ""


func _party_problem(heroes: Array, at: String) -> String:
	if heroes.is_empty() or heroes.size() > PARTY_SIZE:
		return "a party of %d. " % heroes.size()
	var uids: Array = roster.map(func(h): return int(h.get("uid", 0)))
	for h in heroes:
		if not h is Dictionary or get_hero_template(str(h.get("hero_id", ""))).is_empty() or not uids.has(int(h.get("uid", 0))):
			return "unknown hero. "
		if h.get("skill_ids", []).any(func(s): return get_skill(str(s)).is_empty()):
			return "unknown skill. "
		uids.erase(int(h["uid"]))
	if at != "end" and heroes.all(func(h): return bool(h.get("dead", false))):
		return "nobody left alive. "
	return ""


func _bag_problem(bag: Array) -> String:
	for s in bag:
		if not s is Dictionary or get_item(str(s.get("id", ""))).is_empty() or int(s.get("qty", 0)) <= 0:
			return "unknown item '%s'. " % (s.get("id", "") if s is Dictionary else s)
	return ""
