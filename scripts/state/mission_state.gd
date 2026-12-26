extends "res://scripts/state/expedition_state.gd"

## GameState, layer 4 of 9 (P9-10, doc 13 §3.9): what the party is sent to do. This week's offers and the one
## picked in the hub, and the running mission (`mission`, plain data): its goal, its rooms and what each choice
## there does. The rules and the numbers are data/missions.json and scripts/domain/missions.gd; the expedition
## screen's side is scripts/expedition/mission_flow.gd. A type hooks into an expedition by overriding a function
## of the layer below, so expedition_state.gd does not know the types.


const MissionsScript := preload("res://scripts/domain/missions.gd")
## The camp buff on whoever carries the neighbour, and a number of fights no expedition reaches.
const GUEST_BUFF := "vecino_a_cuestas"
const WHOLE_MISSION := 99

## The neighbour's PV or carrier changed (P9-10d): the tracker redraws, also in the middle of a fight.
signal guest_changed

## This week's offers (saved; MissionsScript.roll_offers) and the picked one's id ("" = the boss hunt of
## `selected_mission_region_path`).
var mission_offers: Array = []
var selected_mission_id: String = ""
## The offer start_mission is starting now ({} = the boss hunt).
var _starting_offer: Dictionary = {}


# --- The week's offers ------------------------------------------------------------------

## Open regions that take missions (ids): never the final one, whose expeditions are its acts.
func mission_regions() -> Array:
	return RegionProgressScript.entries().filter(func(e): return not bool(e.get("final", false)) and is_region_playable(str(e.get("path", "")))) \
		.map(func(e): return str(e.get("id", "")))


## New offers (every week, and on a new campaign). The dice are their own, seeded from the week's
## candidates and stock, so the same campaign always gets the same offers.
func refresh_mission_offers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([week, _next_uid, feria_stock, taller_stock, recruit_pool.map(func(h): return str(h.get("name", "")))])
	var gear: Array = _item_order.filter(func(id): return is_equipment(str(id)) and not is_cursed(str(id)) and not is_infernal(str(id)))
	mission_offers = MissionsScript.roll_offers(rng, week, mission_regions(), gear)
	selected_mission_id = ""


## From a save (campaign_save.gd): offers that no longer make sense are dropped.
func load_mission_offers(raw, picked: String) -> void:
	if not raw is Array:
		refresh_mission_offers()
		return
	mission_offers = []
	for o in raw:
		var ok: Dictionary = MissionsScript.clean_offer(o, mission_regions())
		if not ok.is_empty():
			if not is_equipment(str(ok["reward_item"])):
				ok["reward_item"] = ""
			mission_offers.append(ok)
	selected_mission_id = picked if not offer_by_id(picked).is_empty() else ""


func offer_by_id(id: String) -> Dictionary:
	for o in mission_offers:
		if str(o.get("id", "")) == id and id != "":
			return o
	return {}


## The offer the hub would start, or {} for the boss hunt. An offer for another region than the selected one
## (a test or tool set the path itself) does not count.
func selected_offer() -> Dictionary:
	var o: Dictionary = offer_by_id(selected_mission_id)
	return o if not o.is_empty() and region_path_of(str(o["region"])) == selected_mission_region_path else {}


func region_path_of(region_id: String) -> String:
	return str(RegionProgressScript.entry_by_id(region_id).get("path", ""))


## Picks an offer (its region comes with it) or, with offer_id "", the boss hunt of `region_path`.
func select_mission(offer_id: String, region_path: String = "") -> void:
	var o: Dictionary = offer_by_id(offer_id)
	selected_mission_id = str(o.get("id", ""))
	if not o.is_empty():
		selected_mission_region_path = region_path_of(str(o["region"]))
	elif region_path != "":
		selected_mission_region_path = region_path


func end_of_expedition_week(went_out: bool = true) -> void:
	super.end_of_expedition_week(went_out)
	refresh_mission_offers()


## P9-98b: the picked encargo's enemies (the hub's difficulty tooltip); with a path, that region's boss hunt.
func selected_expedition(diff_id: String = "", region_path: String = "") -> Dictionary:
	var diff: Dictionary = super.selected_expedition(diff_id, region_path)
	return diff if region_path != "" else MissionsScript.harden(diff, str(selected_offer().get("type", MissionsScript.BOSS)))


func _expedition_difficulty(r: Dictionary) -> Dictionary:
	return MissionsScript.harden(super._expedition_difficulty(r), str(mission.get("type", MissionsScript.BOSS)))


# --- What a mission is, for the hub card and the tracker --------------------------------

## The name (or other text) of this region for `kind` that the offer's `pick` points at: {} if it has none.
func mission_flavor(offer: Dictionary, kind: String) -> Dictionary:
	var own: Dictionary = MissionsScript.type_of(str(offer.get("type", ""))).get("flavors", {})  # P9-30: a story's own people
	var rows = own.get(kind, MissionsScript.data().get("regions", {}).get(str(offer.get("region", "")), {}).get(kind, []))
	return rows[int(offer.get("pick", 0)) % rows.size()] if rows is Array and not rows.is_empty() else {}


## Everything a card says about an offer at the hub's difficulty ({} offer = the boss hunt of `path`):
## {type, name, region, text, objective, length, rooms: [min, max], colones, xp, reliquias, fragmentos,
## reward_item, picture, clears}.
func mission_info(offer: Dictionary, path: String = "") -> Dictionary:
	var where: String = region_path_of(str(offer["region"])) if not offer.is_empty() else (path if path != "" else selected_mission_region_path)
	var r: Dictionary = ExpeditionLoaderScript.load_region(where)
	var diff: Dictionary = selected_expedition("", where)
	var type: Dictionary = MissionsScript.type_of(str(offer.get("type", MissionsScript.BOSS)))
	var length: Dictionary = MissionsScript.length_of(str(offer.get("length", "")))
	var out: Dictionary = {"type": str(type.get("id", "")), "name": str(type.get("name", "")), "text": str(type.get("text", "")),
		"region": str(r.get("name", "")), "path": where, "subject": _mission_subject(offer), "level": int(diff.get("level", 1)), "reward_item": str(offer.get("reward_item", "")),
		"picture": str(r.get("background", "res://assets/ui_bg/expedition_bg.png")), "clears": offer.is_empty()}
	var gen: Dictionary = r.get("generator", {})
	if offer.is_empty():
		var act: Dictionary = StoryScript.next_act(story_flags) if str(r.get("region_id", "")) == StoryScript.finale_region() else {}
		r = StoryScript.region_for_act(r, story_flags)
		gen = r.get("generator", {})
		var boss: String = str(r.get("boss_name", ""))
		out.merge({"objective": str(type.get("objective", "")) % boss, "length": "", "rooms": gen.get("rooms", [0, 0]),
			"colones": int(round(int(r.get("objective_reward_colones", 0)) * float(diff.get("reward", 1.0)) * pay_mult())), "xp": int(diff.get("xp", 0)),
			"reliquias": int(diff.get("reliquias", 0)), "fragmentos": int(diff.get("fragmentos", 0)),
			"boss": boss, "act": str(act.get("title", ""))})
		out["picture"] = "res://assets/enemies/%s.png" % str(gen.get("boss_enemy_id", ""))
		return out
	out["text"] = str(mission_flavor(offer, str(type.get("flavor", ""))).get("text", out["text"]))
	out.merge({"objective": mission_objective_text(offer), "length": str(length.get("name", "")), "rooms": length.get("rooms", [0, 0]),
		"colones": int(round(MissionsScript.pay(type, length, int(r.get("objective_reward_colones", 0))) * float(diff.get("reward", 1.0)) * pay_mult())),
		"xp": MissionsScript.xp(length, int(diff.get("xp", 1))), "reliquias": int(diff.get("reliquias", 0)) + int(length.get("reliquias", 0)),
		"fragmentos": 0})
	return out


## The objective in one sentence, with its number ("12 a 15" while the map does not exist yet).
func mission_objective_text(offer: Dictionary) -> String:
	var type: Dictionary = MissionsScript.type_of(str(offer.get("type", "")))
	var span: Array = MissionsScript.goal_range(type, str(offer.get("length", "")))
	var n: String = str(span[0]) if int(span[0]) == int(span[1]) else tr("%d a %d") % [int(span[0]), int(span[1])]
	return str(type.get("objective", "")).replace("%d", n).replace("%s", I18n.to_name(_mission_subject(offer)))


## Who the mission is about: the hunted one, the neighbour ("" for the types about nobody).
func _mission_subject(offer: Dictionary) -> String:
	return str(mission_flavor(offer, str(MissionsScript.type_of(str(offer.get("type", ""))).get("flavor", ""))).get("name", ""))


## The provision kit of the picked mission (hub, before leaving): scaled by its length.
func _mission_kit(region_kit: Dictionary, _kit: String) -> Dictionary:
	var o: Dictionary = selected_offer()
	return region_kit if o.is_empty() else MissionsScript.kit(region_kit, MissionsScript.type_of(str(o["type"])), str(o["length"]))


## The kit of any offer ({} = the boss hunt of `path`), for its card on the board.
func mission_provisions(offer: Dictionary, path: String = "", kit: String = "short") -> Dictionary:
	var where: String = region_path_of(str(offer["region"])) if not offer.is_empty() else path
	var base: Dictionary = ExpeditionLoaderScript.load_region(where).get("provisions", {}).get(kit, {})
	return kit_under_clauses(base if offer.is_empty() else MissionsScript.kit(base, MissionsScript.type_of(str(offer["type"])), str(offer["length"])))


func is_region_cleared(region_id: String) -> bool:
	return _region_is_cleared(region_id)


# --- Starting ---------------------------------------------------------------------------

## With no path: what the hub has picked. With a path (tests, sims, older callers): the boss hunt there.
func start_mission(region_path: String = "") -> bool:
	return _start_with(region_path, selected_offer() if region_path == "" else {})


## Starts any offer, also one the week did not draw (class quests, the descent, the dev menu, tests):
## {type, length, region, pick, reward_item}.
func start_offer(offer: Dictionary) -> bool:
	return _start_with(region_path_of(str(offer.get("region", ""))), offer)


func _start_with(region_path: String, offer: Dictionary) -> bool:
	_starting_offer = offer
	var ok: bool = super.start_mission(region_path)
	_starting_offer = {}
	return ok


## The region as the mission needs it: the length's map with the mission's rooms, and its pay.
func _mission_region(r: Dictionary) -> Dictionary:
	var o: Dictionary = _starting_offer
	mission = _new_mission(o, str(r.get("region_id", "")))
	if _mission_type().has("prey"):
		_prepare_prey(r.get("generator", {}))
	if o.is_empty():
		return r
	var type: Dictionary = _mission_type()
	var length: Dictionary = MissionsScript.length_of(str(mission["length"]))
	r["generator"] = MissionsScript.generator(r.get("generator", {}), type, str(mission["length"]), MissionsScript.labels(type, str(mission["region"])))
	r["objective_reward_colones"] = MissionsScript.pay(type, length, int(r.get("objective_reward_colones", 0)))
	r["firewood"] = int(length.get("firewood", 0))
	mission["reliquias"] = int(length.get("reliquias", 0))
	return r


## `mission` as an expedition starts it: plain data, whole after a trip through JSON.
func _new_mission(o: Dictionary, region_id: String) -> Dictionary:
	return {"id": str(o.get("id", "")), "type": str(o.get("type", MissionsScript.BOSS)), "length": str(o.get("length", "")),
		"region": region_id, "pick": int(o.get("pick", 0)), "reward_item": str(o.get("reward_item", "")),
		"reliquias": 0, "need": 1, "have": 0, "done": false, "failed": false, "stay": false, "pay_pct": 0, "tally": {}, "seen": [], "carried": 0, "chased": 0, "chase_moves": 0}


func _mission_started() -> void:
	if is_boss_hunt():
		return
	mission["need"] = MissionsScript.goal(_mission_type(), str(mission["length"]), mission_nodes_index.size())
	mission_difficulty["xp"] = MissionsScript.xp(MissionsScript.length_of(str(mission["length"])), int(mission_difficulty.get("xp", 1)))
	for s in _mission_type().get("spots", []):
		if bool(s.get("shown", false)):
			for id in mission_rooms(str(s.get("kind", ""))):
				if not scouted_node_ids.has(id):
					scouted_node_ids.append(id)
	mission_update()


# --- The running mission ----------------------------------------------------------------

func _mission_type() -> Dictionary:
	return MissionsScript.type_of(str(mission.get("type", MissionsScript.BOSS)))


## Ids of the mission's rooms of one kind ("" = any), cleared or not.
func mission_rooms(kind: String = "") -> Array:
	return mission_nodes_index.keys().filter(func(id):
		var nd: Dictionary = mission_nodes_index[id]
		return str(nd.get("type", "")) == "mission" and (kind == "" or str(nd.get("mission_kind", "")) == kind))


## {room id: [ids next to it]} of the running map.
func room_links() -> Dictionary:
	var out: Dictionary = {}
	for id in mission_nodes_index:
		out[str(id)] = ExpeditionLoaderScript.neighbors(mission_region_data, str(id))
	return out


## A room that counts for "Reconocer el terreno": despejado, a fogata someone stood at, or seen from a mirador.
func is_room_explored(id: String) -> bool:
	return cleared_node_ids.has(id) or mission.get("seen", []).has(id) \
		or (visited_node_ids.has(id) and str(mission_nodes_index.get(id, {}).get("type", "")) == "camp")


## The mission counts rooms (the map ticks the ones that count).
func mission_counts_rooms() -> bool:
	return _mission_type().has("goal_pct")


## Recounts the goal after something happened. True once, when the objective is met by it.
func mission_update() -> bool:
	if mission.is_empty() or bool(mission.get("done", false)) or bool(mission.get("failed", false)):
		return false
	if mission_counts_rooms():
		mission["have"] = mission_nodes_index.keys().filter(func(id): return is_room_explored(str(id))).size()
	_apply_light_tax()
	if guest_alive() and current_node_id == str(mission_region_data.get("start_node", "")):
		_guest_delivered()
	if int(mission["have"]) < int(mission["need"]):
		return false
	mission["done"] = true
	return true


## The boss of a boss hunt fell.
func mission_boss_down() -> void:
	mission["have"] = int(mission.get("need", 1))
	mission["done"] = true


## Rooms worth going to for the objective, for tests and the playtest bot: any of them helps, [] = go home
## (or nothing left to do).
func mission_goal_rooms() -> Array:
	if not mission_active or bool(mission.get("done", false)) or bool(mission.get("failed", false)):
		return []
	if is_boss_hunt():
		return [objective_node_id]
	if mission_counts_rooms():
		return mission_nodes_index.keys().filter(func(id): return not is_room_explored(str(id)))
	if mission.has("prey") and not mission_roaming.is_empty():
		var trails: Array = mission_rooms("rastro").filter(func(id): return not is_node_cleared(str(id)))
		return [roaming_node()] if bool(mission["prey"]["tracked"]) or trails.is_empty() else trails
	if guest_alive():
		return [str(mission_region_data.get("start_node", ""))]
	return mission_rooms().filter(func(id): return not is_node_cleared(str(id)))


## Whether there is anything left to see here once the objective is met. The final region's acts always go home.
func can_keep_exploring() -> bool:
	return str(mission.get("region", "")) != StoryScript.finale_region() \
		and mission_nodes_index.keys().any(func(id): return not is_node_cleared(str(id)))


## What the tracker on the expedition screen shows: {title, line, have, need, notes: [lines], done, failed}.
func mission_tracker() -> Dictionary:
	if mission.is_empty():
		return {}
	var type: Dictionary = _mission_type()
	var out: Dictionary = {"title": str(type.get("name", "")), "line": str(type.get("tracker", "")), "have": int(mission["have"]),
		"need": int(mission["need"]), "notes": [], "done": bool(mission["done"]), "failed": bool(mission["failed"])}
	if is_boss_hunt():
		var boss: String = str(mission_region_data.get("boss_name", ""))
		if boss == "":
			boss = str(_enemies_by_id.get(str(mission_region_data.get("generator", {}).get("boss_enemy_id", "")), {}).get("name", ""))
		out["line"] = str(type.get("tracker", "")).replace("%s", boss)
		return out
	out["line"] = str(out["line"]).replace("%s", I18n.to_name(_mission_subject(mission)))
	if guest_alive():
		out["line"] = str(type.get("tracker_back", "")).replace("%s", I18n.to_name(_mission_subject(mission)))
		out["guest"] = [int(mission["guest"]["hp"]), int(mission["guest"]["hp_max"])]
	if not bool(mission["done"]):
		out["notes"] = _mission_notes()
	return out


## The tracker's extra lines, each with its tone (ResultTone).
func _mission_notes() -> Array:
	var out: Array = []
	var tax: int = int(mission_params.get("light_tax", 0))
	if tax > 0:
		out.append(ResultTone.bad(str(_mission_type().get("tax_note", tr("Los altares en pie gastan %d de Luz más por paso."))) % tax))
	if mission_carry_slots() > 0:
		out.append(str(_mission_type().get("carry_note", tr("Los santos ocupan %d espacios de la alforja."))) % mission_carry_slots())
	if guest_alive():
		var who: Dictionary = _guest_carrier()
		out.append(tr("La carga: %s.") % who["name"] if not who.is_empty() else tr("Camina por su cuenta."))
	if mission.has("prey") and not mission_roaming.is_empty():
		var prey: Dictionary = mission["prey"]
		if bool(prey["tracked"]):
			out.append(ResultTone.good(tr("Está marcado en el mapa.")))
		else:
			out.append(tr("Rastros: %d de %d") % [int(prey["clues"]), int(prey["need"])])
			if str(prey["hint"]) != "":
				out.append(str(prey["hint"]))
		if int(prey["hurt"]) > 0:
			out.append(ResultTone.good(tr("Va herido: le falta el %d%% de los PV.") % int(prey["hurt"])))
	return out


# --- P9-10c: a named elite on the loose ("prey"), on the roaming mini-boss's rules -------

func _prepare_prey(gen: Dictionary) -> void:
	var p: Dictionary = _mission_type()["prey"]
	var pool: Array = gen.get("enemy_pool", ["espanto"])
	var escort: Array = []
	for _k in int(p["escort"].get(str(mission["length"]), 0)):
		escort.append(str(pool[Dice.randi() % pool.size()]))
	mission["prey"] = {"enemy_id": str(mission_flavor(mission, "presa").get("enemy_id", "")), "escort": escort, "clues": 0,
		"need": int(p["clues"].get(str(mission["length"]), 1)), "hint": "", "tracked": false, "alert": false, "lured": false, "called": false, "hurt": 0}


## In a hunt, the prey takes the place of the region's own roaming mini-boss.
func _roaming_cfg() -> Dictionary:
	if not mission.has("prey"):
		return super._roaming_cfg()
	var prey: Dictionary = mission["prey"]
	return {"enemy_id": prey["enemy_id"], "escort": prey["escort"], "move_every": _mission_type()["prey"]["move_every"],
		"encounter_text": tr("Ahí está: %s. Y ya los vio.") % _mission_subject(mission) if bool(prey["alert"]) else tr("Ahí está: %s.") % _mission_subject(mission)}


func roaming_enemy_name() -> String:
	return _mission_subject(mission) if mission.has("prey") else super.roaming_enemy_name()


## On a small map the usual rooms may all be taken: then any room that is not the entrance.
func _roaming_rooms() -> Array:
	var ok: Array = super._roaming_rooms()
	if ok.is_empty() and mission.has("prey"):
		return mission_nodes_index.keys().filter(func(id): return str(id) != str(mission_region_data.get("start_node", "")))
	return ok


func _place_roaming() -> void:
	if not mission.has("prey"):
		super._place_roaming()
		return
	mission_roaming = {"node": _far_prey_room(), "moves": 0}


## The prey's room farthest from the party.
func _far_prey_room() -> String:
	var dist: Dictionary = MissionsScript.distances(room_links(), current_node_id)
	var rooms: Array = _roaming_rooms().filter(func(id): return str(id) != current_node_id)
	rooms.sort_custom(func(a, b): return int(dist.get(str(a), 0)) > int(dist.get(str(b), 0)))
	return str(rooms[0]) if not rooms.is_empty() else roaming_node()


func roaming_seen_node() -> String:
	return roaming_node() if not mission.has("prey") or bool(mission["prey"]["tracked"]) else ""


func roaming_tick() -> void:
	super.roaming_tick()
	_show_prey()


## A tracked prey's room is on the map, wherever it goes.
func _show_prey() -> void:
	if mission.has("prey") and bool(mission["prey"]["tracked"]) and roaming_node() != "" and not scouted_node_ids.has(roaming_node()):
		scouted_node_ids.append(roaming_node())


## Tracked or baited, the party strikes first; with no trail at all, or after shouting for it, it does. Every
## time it has run it is more tired and holds out a round longer before the next one, so no party can chase it for ever.
func build_roaming_context(node_id: String) -> void:
	super.build_roaming_context(node_id)
	if not mission.has("prey"):
		return
	var prey: Dictionary = mission["prey"]
	var p: Dictionary = _mission_type()["prey"]
	var e: Dictionary = combat_context["enemy"]
	e["prey"] = true
	e["name"] = _mission_subject(mission)
	e["hp_max"] = int(ceil(int(e["hp_max"]) * int(p["hp_pct"]) / 100.0))
	e["hp"] = maxi(int(ceil(int(e["hp_max"]) * (100 - int(prey["hurt"])) / 100.0)), 1)
	e["flee_after"] = int(p["flee_after"]) + int(prey.get("escapes", 0))
	if bool(prey["called"]):
		combat_context["surprise"] = "party"
	elif not bool(prey["alert"]):
		combat_context["surprise"] = "enemies" if bool(prey["tracked"]) or bool(prey["lured"]) else ("party" if int(prey["clues"]) == 0 else "")
	prey["called"] = false
	prey["lured"] = false
	prey["alert"] = true
	prey["tracked"] = true


## Dead: the mission is done. If it ran, it goes far away, keeps its wounds and leaves a trail of them.
func finish_roaming(killed: bool) -> PackedStringArray:
	if not mission.has("prey"):
		return super.finish_roaming(killed)
	var out := PackedStringArray()
	var prey: Dictionary = mission["prey"]
	var left: Array = combat_context.get("enemies", []).filter(func(e): return bool(e.get("prey", false)) and bool(e.get("fled", false)))
	if not left.is_empty():
		var e: Dictionary = left[0]
		prey["hurt"] = clampi(100 - int(ceil(100.0 * int(e["hp"]) / maxi(int(e["hp_max"]), 1))), int(prey["hurt"]), maxi(int(_mission_type()["prey"]["hurt_max_pct"]), int(prey["hurt"])))
		prey["escapes"] = int(prey.get("escapes", 0)) + 1
		mission_roaming["node"] = _far_prey_room()
		_show_prey()
		out.append(ResultTone.bad(tr("%s se escapó, pero va dejando rastro: quedó marcado en el mapa.") % _mission_subject(mission)))
		return out
	mission_roaming = {}
	mission["have"] = int(mission["have"]) + 1
	ledger_add("elites")
	out.append(ResultTone.good(tr("¡Cayó %s!") % _mission_subject(mission)))
	var rel_line: String = roll_elite_reliquia()
	if rel_line != "":
		out.append(rel_line)
	var pay: Array = mission_region_data.get("generator", {}).get("elite_reward_colones", [0, 0])
	out.append_array(apply_event_outcome({"colones": pay}))
	return out


## One trail read: how far and which way it is, or, with enough of them, its room on the map.
func _add_clues(n: int) -> String:
	var prey: Dictionary = mission["prey"]
	prey["clues"] = int(prey["clues"]) + n
	if int(prey["clues"]) >= int(prey["need"]):
		prey["tracked"] = true
		_show_prey()
		return tr("Ya le tienen el paso medido: quedó marcado en el mapa.")
	var steps: int = int(MissionsScript.distances(room_links(), current_node_id).get(roaming_node(), 0))
	prey["hint"] = tr_n("Anda hacia el %s, a %d cuarto de aquí.", "Anda hacia el %s, a %d cuartos de aquí.", steps) % [_compass(node_pos(roaming_node()) - node_pos(current_node_id)), steps]
	return str(prey["hint"])


func _compass(d: Vector2i) -> String:
	if absi(d.x) > absi(d.y):
		return tr("este") if d.x > 0 else tr("oeste")
	return tr("sur") if d.y > 0 else tr("norte")


## The bait brings it to the room nearest the party that it can stand in.
func _lure_prey() -> void:
	var dist: Dictionary = MissionsScript.distances(room_links(), current_node_id)
	var rooms: Array = _roaming_rooms().filter(func(id): return str(id) != current_node_id)
	rooms.sort_custom(func(a, b): return int(dist.get(str(a), 0)) < int(dist.get(str(b), 0)))
	if not rooms.is_empty():
		mission_roaming["node"] = str(rooms[0])
	mission["prey"]["lured"] = true


# --- P9-10b: altars that eat the Luz, saints that fill the alforja ----------------------

## Each altar still standing takes some Luz on every move (type `light_tax`, by length).
func _apply_light_tax() -> void:
	var tax = _mission_type().get("light_tax", null)
	if tax is Dictionary:
		mission_params["light_tax"] = int(tax.get(str(mission["length"]), 0)) * maxi(int(mission["need"]) - int(mission["have"]), 0)


## Alforja spaces taken by what the mission has the party carry (type `carry_slots` each).
func mission_carry_slots() -> int:
	return int(mission.get("carried", 0)) * int(_mission_type().get("carry_slots", 0)) if mission_active else 0


func inventory_slots() -> int:
	return super.inventory_slots() - mission_carry_slots()


## Spaces missing to pick up what is in this room (0 = it fits, or there is nothing to carry).
func mission_slots_short() -> int:
	return maxi(int(_mission_type().get("carry_slots", 0)) - (inventory_slots() - inventory.size()), 0) if not current_node().is_empty() and _room_carries() else 0


## A step done in this room adds to the load (type `carry_slots`), unless the room says `no_carry` (P9-30).
func _room_carries() -> bool:
	return _mission_type().has("carry_slots") and str(current_node().get("type", "")) == "mission" \
		and not bool(MissionsScript.room(_mission_type(), str(current_node().get("mission_kind", ""))).get("no_carry", false))


## Stacks the party could leave behind to make room, the cheapest first: [{index, id, qty}].
func mission_leavable() -> Array:
	var out: Array = []
	for k in inventory.size():
		out.append({"index": k, "id": str(inventory[k]["id"]), "qty": int(inventory[k]["qty"])})
	out.sort_custom(func(a, b): return _stack_worth(a) < _stack_worth(b))
	return out


func _stack_worth(s: Dictionary) -> int:
	return int(get_item(str(s["id"])).get("price", 0)) * int(s["qty"])


## Leaves a whole stack on the ground, for good.
func mission_leave_stack(index: int) -> void:
	if index >= 0 and index < inventory.size():
		inventory.remove_at(index)


# --- P9-10d: a neighbour to bring back ("guest") ----------------------------------------
# mission["guest"] = {hp, hp_max, carrier}: carrier = a hero's uid, 0 = walks, -1 = not decided yet.

func guest_alive() -> bool:
	return mission.has("guest") and int(mission["guest"]["hp"]) > 0 and not bool(mission["guest"].get("home", false))


## The button for letting them go on their own.
func guest_walk_label() -> String:
	return str(_guest_rules().get("walk_label", tr("Que camine por su cuenta")))


func _guest_rules() -> Dictionary:
	return _mission_type().get("guest", {})


func guest_name() -> String:
	return _mission_subject(mission)


## Portrait of the neighbour, or "" while there is no art for them. A flavor with its own `art` (P9-30) has
## its own picture: assets/portraits/vecino_<art>.png.
func guest_picture() -> String:
	var who: Dictionary = mission_flavor(mission, "vecino")
	var path: String = "res://assets/portraits/vecino_%s.png" % str(who.get("art", who.get("sex", "m")))
	return path if ResourceLoader.exists(path) else ""


## Out of there, having lost `hurt_pct` of their PV on the way.
func _rescue(hurt_pct: int) -> String:
	var hp: int = int(ceil(int(_guest_rules()["hp"]) * float(mission_difficulty.get("enemy_dmg", 1.0))))
	mission["guest"] = {"hp": maxi(int(ceil(hp * (100 - hurt_pct) / 100.0)), 1), "hp_max": hp, "carrier": -1}
	mission["chase_moves"] = 0
	guest_changed.emit()
	return ResultTone.good(tr("%s va con la cuadrilla. Ahora, a la entrada.") % guest_name())


## The hero carrying the neighbour, {} if nobody (or if they fell).
func _guest_carrier() -> Dictionary:
	if not guest_alive():
		return {}
	for h in party:
		if int(h.get("uid", 0)) == int(mission["guest"]["carrier"]) and not bool(h.get("dead", false)):
			return h
	return {}


## Somebody has to say who carries: just rescued, or the one who did has fallen.
func guest_needs_carrier() -> bool:
	return guest_alive() and int(mission["guest"]["carrier"]) != 0 and _guest_carrier().is_empty()


## uid 0 = they walk. Carrying slows the hero down and halves what the neighbour takes.
func set_guest_carrier(uid: int) -> void:
	_drop_guest_buff()
	mission["guest"]["carrier"] = uid
	var h: Dictionary = _guest_carrier()
	if not h.is_empty():
		CampingSystemScript.add_buff(h, GUEST_BUFF, tr("Con alguien a cuestas"), _guest_rules()["carry_mods"], WHOLE_MISSION, guest_name())
	guest_changed.emit()


func _drop_guest_buff() -> void:
	for h in party:
		if h.get("camp_buffs", null) is Array:
			h["camp_buffs"] = h["camp_buffs"].filter(func(b): return str(b.get("source", "")) != GUEST_BUFF)


func guest_can_heal() -> bool:
	return guest_alive() and int(mission["guest"]["hp"]) < int(mission["guest"]["hp_max"]) and item_count(str(_guest_rules()["heal_item"])) > 0


func guest_heal_item() -> String:
	return str(_guest_rules().get("heal_item", ""))


## Spends one bandage on the neighbour.
func heal_guest_with_item() -> int:
	if not guest_can_heal():
		return 0
	remove_item(guest_heal_item(), 1)
	return _heal_guest(int(_guest_rules()["heal_pct"]))


func _heal_guest(pct: int) -> int:
	var g: Dictionary = mission["guest"]
	var before: int = int(g["hp"])
	g["hp"] = mini(before + int(ceil(int(g["hp_max"]) * pct / 100.0)), int(g["hp_max"]))
	guest_changed.emit()
	return int(g["hp"]) - before


## The party slept at a fogata. A log line, or "".
func mission_camped() -> String:
	if not guest_alive():
		return ""
	var up: int = _heal_guest(int(_guest_rules()["camp_heal_pct"]))
	return tr("%s descansa: +%d PV.") % [guest_name(), up] if up > 0 else ""


## In a fight: whether this single-target attack goes for the neighbour instead of a hero. No dice without one.
func guest_draws_attack() -> bool:
	return mission_active and guest_alive() and Dice.randi() % 100 < int(_guest_rules()["hit_pct"])


## The neighbour takes a hit (half of it if carried). {dmg, dead, lines}.
func hit_guest(dmg: int) -> Dictionary:
	var g: Dictionary = mission["guest"]
	var got: int = maxi(dmg, 0)
	if not _guest_carrier().is_empty():
		got = int(ceil(got * int(_guest_rules()["carried_dmg_pct"]) / 100.0))
	g["hp"] = maxi(int(g["hp"]) - got, 0)
	var lines := PackedStringArray()
	if int(g["hp"]) <= 0:
		_drop_guest_buff()
		mission["failed"] = true
		lines.append(str(_guest_rules().get("lost_text", tr("%s no aguantó. El encargo se perdió."))) % guest_name())
		lines.append_array(_whole_party_stress(int(_guest_rules()["death_stress"])))
	guest_changed.emit()
	return {"dmg": got, "dead": int(g["hp"]) <= 0, "lines": lines}


func _guest_delivered() -> void:
	mission["have"] = int(mission["have"]) + 1
	_guest_home()
	var r: Dictionary = _guest_rules()
	if int(mission["guest"]["hp"]) * 100 >= int(mission["guest"]["hp_max"]) * int(r["whole_min_pct"]):
		mission["pay_pct"] = int(mission.get("pay_pct", 0)) + int(r["whole_bonus_pct"])


## P9-30: when the mission goes on after bringing them back, they wait at the entrance, out of danger.
func _guest_home() -> void:
	_drop_guest_buff()
	if int(mission["have"]) < int(mission["need"]):
		mission["guest"]["home"] = true


## Going home without them, once found, weighs on everybody. Log lines.
func mission_abandoned() -> PackedStringArray:
	return _whole_party_stress(int(_guest_rules()["leave_stress"])) if _leaves_guest() else PackedStringArray()


func _leaves_guest() -> bool:
	return guest_alive() and not bool(mission["done"])


## What the screen says once the mission can't be met any more.
func mission_fail_text() -> String:
	return str(_mission_type().get("fail_text", tr("%s no va a volver a la hacienda."))).replace("%s", guest_name()) \
		+ " " + tr("Ya no hay paga que cobrar, pero lo que encuentren sigue siendo de ustedes.")


## What "Abandonar expedición" warns about, or "".
func mission_leave_warning() -> String:
	return tr("Dejar atrás a %s le pesa a toda la cuadrilla: +%d de estrés.") % [guest_name(), int(_guest_rules()["leave_stress"])] if _leaves_guest() else ""


func _whole_party_stress(amount: int) -> PackedStringArray:
	return apply_event_outcome({"stress_party": amount})


# --- Being followed (type `chase`) ------------------------------------------------------

func move_to_node(target_id: String) -> bool:
	if not super.move_to_node(target_id):
		return false
	if not mission.is_empty():
		mission["chase_moves"] = int(mission.get("chase_moves", 0)) + 1
	return true


## Chance in % that something catches up with the party in a room already cleared.
func mission_chase_pct() -> int:
	var c = _mission_type().get("chase", null)
	if not c is Dictionary or bool(mission.get("done", false)) or bool(mission.get("failed", false)) \
			or int(mission.get("chased", 0)) >= int(c.get("max", {}).get(str(mission.get("length", "")), 0)):
		return 0
	return int(c.get("per_carried", 0)) * int(mission.get("carried", 0)) \
		+ (int(c.get("per_move", 0)) * int(mission.get("chase_moves", 0)) if guest_alive() or bool(c.get("always", false)) else 0)


## Walking into a cleared room: rolls the chase. If it catches them, the fight is ready and this returns
## what the log says; "" otherwise.
func mission_chase() -> String:
	var pct: int = mission_chase_pct()
	if pct <= 0 or current_node_id == str(mission_region_data.get("start_node", "")) or Dice.randi() % 100 >= pct:
		return ""
	var c: Dictionary = _mission_type()["chase"]
	mission["chased"] = int(mission.get("chased", 0)) + 1
	mission["chase_moves"] = 0
	ledger_add("ambushes")
	build_ambush_context(current_node_id, c["count"])
	return str(c.get("text", ""))


# --- The mission's rooms ----------------------------------------------------------------

## The room the party stands in, when it is one of the mission's: {name, text, options}; {} otherwise.
func mission_room() -> Dictionary:
	var nd: Dictionary = current_node()
	return MissionsScript.room(_mission_type(), str(nd.get("mission_kind", ""))) if str(nd.get("type", "")) == "mission" else {}


## Its choices as the event panel shows them: [{id, label, enabled, reason}]. What a choice costs is in the
## label; what it may bring never is (owner 2026-11-22).
func mission_options() -> Array:
	return mission_room().get("options", []).map(func(o):
		var why: String = _option_block(o)
		return {"id": str(o.get("id", "")), "label": _option_label(o), "enabled": why == "", "reason": why})


func _option_label(o: Dictionary) -> String:
	var cost: PackedStringArray = PackedStringArray()
	var item: String = str(o.get("item", ""))
	if item != "":
		var qty: int = int(o.get("qty", 1))
		cost.append(tr("gasta %s") % (("%d × " % qty if qty > 1 else "") + str(get_item(item).get("name", item))))
	if int(o.get("light", 0)) > 0:
		cost.append(tr("-%d Luz") % int(o["light"]))
	if int(o.get("pay_pct", 0)) < 0:
		cost.append(tr("%d%% de la paga") % int(o["pay_pct"]))
	return str(o.get("label", "?")) + (" (%s)" % ", ".join(cost) if not cost.is_empty() else "")


## Why an option can't be taken now, or "".
func _option_block(o: Dictionary) -> String:
	var item: String = str(o.get("item", ""))
	if item != "" and item_count(item) < int(o.get("qty", 1)):
		return tr("No llevan %s.") % get_item(item).get("name", item)
	if mission_light < int(o.get("light", 0)):
		return tr("No les alcanza la Luz.")
	if bool(o.get("advance", false)) and mission_slots_short() > 0:
		return tr("No cabe en la alforja: ocupa %d espacios.") % int(_mission_type().get("carry_slots", 0))
	return ""


## Takes an option of the room: pays for it, then either starts its fight ({fight: true}: the context is ready,
## call mission_fight_won() after it) or resolves it. Returns {text, lines, fight}; {} if it can't be taken.
func mission_choose(option_id: String) -> Dictionary:
	var o: Dictionary = MissionsScript.option(_mission_type(), str(current_node().get("mission_kind", "")), option_id)
	if o.is_empty() or _option_block(o) != "":
		return {}
	var lines := PackedStringArray()
	if str(o.get("item", "")) != "":
		remove_item(str(o["item"]), int(o.get("qty", 1)))
	if int(o.get("light", 0)) > 0:
		mission_light = maxi(mission_light - int(o["light"]), 0)
		lines.append(ResultTone.bad(tr("Luz -%d") % int(o["light"])))
	if o.get("fight", null) is Dictionary:
		_build_mission_fight(o["fight"], option_id)
		return {"text": str(o["fight"].get("text", "")), "lines": lines, "fight": true}
	var out: Dictionary = _resolve_option(o)
	lines.append_array(out["lines"])
	out["lines"] = lines
	return out


## The option's fight is won: what the option does happens now. Same result as mission_choose.
func mission_fight_won() -> Dictionary:
	var id: String = str(combat_context.get("mission_option", ""))
	combat_context.erase("mission_option")
	return _resolve_option(MissionsScript.option(_mission_type(), str(current_node().get("mission_kind", "")), id))


## Text, effects, risk, tally and progress of an option. The room is done with, unless the option says `stay`.
func _resolve_option(o: Dictionary) -> Dictionary:
	var lines := PackedStringArray()
	var risk: Dictionary = o.get("risk", {})
	var wrong: bool = not risk.is_empty() and Dice.randi() % 100 < int(BalanceScript.req(risk, "pct", "mission option risk"))
	var src: Dictionary = o.duplicate()
	RecordsScript.blame("mission", str(mission.get("type", "")), str(current_node().get("mission_kind", "")))  # P9-40
	if wrong:
		src.merge(risk, true)
	if o.get("outcome", null) is Dictionary:
		lines.append_array(apply_event_outcome(o["outcome"]))
	if wrong and risk.get("outcome", null) is Dictionary:
		lines.append_array(apply_event_outcome(risk["outcome"]))
	var pct: int = int(src.get("pay_pct", 0))
	if pct != 0:
		mission["pay_pct"] = int(mission.get("pay_pct", 0)) + pct
		lines.append(ResultTone.by_sign(tr("La paga del encargo: %+d%%.") % pct, pct))
	lines.append_array(_option_effect(src.get("effect", {})))
	var id: String = str(o.get("id", ""))
	mission["tally"][id] = int(mission["tally"].get(id, 0)) + 1
	if bool(src.get("advance", false)):
		mission["have"] = int(mission["have"]) + 1
		if _room_carries():
			mission["carried"] = int(mission.get("carried", 0)) + 1
	if not bool(src.get("stay", false)):
		mark_node_cleared(current_node_id)
	var out: Dictionary = {"text": str(src.get("text", "")), "lines": lines, "fight": false}
	if wrong and risk.get("fight", null) is Dictionary:
		_build_mission_fight(risk["fight"], "")
		out["fight"] = true
	elif src.get("effect", {}).has("call"):
		mission["prey"]["called"] = true
		mission_roaming["node"] = current_node_id
		build_roaming_context(current_node_id)
		out["fight"] = true
	return out


## The option's special effect (data `effect`); returns result lines.
func _option_effect(fx: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	if fx.has("lure"):
		_lure_prey()
	if fx.has("rescue"):
		lines.append(_rescue(int(fx["rescue"])))
	if fx.has("clue"):
		lines.append(ResultTone.good(_add_clues(int(fx["clue"]))))
	if fx.has("survey"):
		var before: int = mission_nodes_index.keys().filter(func(id): return is_room_explored(str(id))).size()
		for id in MissionsScript.within(room_links(), current_node_id, int(fx["survey"])):
			if not mission["seen"].has(id):
				mission["seen"].append(id)
			if not scouted_node_ids.has(id):
				scouted_node_ids.append(id)
		var added: int = mission_nodes_index.keys().filter(func(id): return is_room_explored(str(id))).size() - before
		lines.append(ResultTone.good(tr_n("%d cuarto más en el mapa.", "%d cuartos más en el mapa.", added) % added))
	return lines


## A fight that belongs to the mission's room: {pool: enemy_pool | elite_pool, count, extra (more from the
## enemy pool), surprise}, or (P9-30) {enemy_ids: [exactly these], elite, name (what the first one is called)}.
## The room keeps the squad and, for an elite leader, the elite pay.
func _build_mission_fight(spec: Dictionary, option_id: String) -> void:
	var gen: Dictionary = mission_region_data.get("generator", {})
	var nd: Dictionary = current_node()
	var elite: bool = str(spec.get("pool", "")) == "elite_pool" or bool(spec.get("elite", false))
	var ids: Array = spec.get("enemy_ids", []).duplicate()
	var pool: Array = gen.get(str(spec.get("pool", "enemy_pool")), gen.get("enemy_pool", []))
	for _k in (int(spec.get("count", 1)) if ids.is_empty() else 0):
		ids.append(str(pool[Dice.randi() % pool.size()]))
	for _k in int(spec.get("extra", 0)):
		ids.append(str(gen["enemy_pool"][Dice.randi() % gen["enemy_pool"].size()]))
	nd["enemy_ids"] = ids
	nd.erase("people")
	if spec.has("enemy_ids"):
		nd["people"] = {}  # P10: the ones a story names have their own ending
	nd["is_elite"] = elite
	var pay: Array = gen.get("elite_reward_colones" if elite else "reward_colones", [0, 0])
	nd["reward_colones"] = Dice.randi_range(int(pay[0]), int(pay[1]))
	build_combat_context_for_node(current_node_id)
	combat_context["mission_option"] = option_id
	if spec.has("name"):
		combat_context["enemy"]["name"] = str(spec["name"])
	if spec.has("surprise"):
		combat_context["surprise"] = str(spec["surprise"])


# --- The end ----------------------------------------------------------------------------

func apply_objective_rewards() -> void:
	mission["carried"] = 0  # handed over: the alforja has its spaces back
	mission_params["objective_reward"] = int(round(int(mission_params.get("objective_reward", 0)) * maxf(100.0 + int(mission.get("pay_pct", 0)), 0.0) / 100.0))
	super.apply_objective_rewards()
	var item: String = str(mission.get("reward_item", ""))
	if item == "":
		return
	if add_item(item, 1) > 0:
		ledger_item(item, 1)
		return
	# No room in the alforja: the hacienda takes it at the shops' buying-back price.
	var worth: int = int(round(int(get_item(item).get("price", 0)) * BalanceScript.num("hub.sell_rate")))
	colones += worth
	ledger_add("objective_colones", worth)


func mission_summary() -> Dictionary:
	var type: Dictionary = _mission_type()
	var lines: PackedStringArray = MissionsScript.tally_lines(type, mission.get("tally", {}))
	if mission.has("guest") and int(mission["guest"]["hp"]) > 0:
		lines.append(tr("%s llegó con %d de %d PV") % [guest_name(), int(mission["guest"]["hp"]), int(mission["guest"]["hp_max"])])
	return {"type": str(type.get("id", "")), "name": str(type.get("name", "")), "clears": is_boss_hunt(),
		"length": str(MissionsScript.length_of(str(mission.get("length", ""))).get("name", "")),
		"done_text": str(type.get("done_text", "")), "have": int(mission.get("have", 0)), "need": int(mission.get("need", 0)),
		"rooms": mission_room_count()[0], "rooms_total": mission_room_count()[1], "pay_pct": int(mission.get("pay_pct", 0)),
		"reward_item": str(mission.get("reward_item", "")), "lines": lines}
