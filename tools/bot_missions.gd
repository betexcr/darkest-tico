extends RefCounted

## How the campaign bot (tools/playtest_campaign.gd) chooses and plays missions (P9-10e, doc 01 §5): which
## encargo it takes, where it walks, what it picks in the mission's rooms and when it goes home. It plays
## like a careful player who reads the card and the buttons, and never uses what the game doesn't show
## (a room option's risk, where the prey is before it is tracked).
##
##   Week:   a boss hunt that moves the campaign on (a new region, a portal component, the Portón) comes
##           first, unless the party is tense or the same boss threw a party like this one out. Otherwise
##           what pays best for its danger among the week's encargos and the bosses already beaten, with a
##           length that suits the party: short for a tired or under-levelled one, long for a fresh one.
##   Rooms:  the objective first (the nearest room that helps), then the rest of the map while the party is
##           fit (`route` "full") or straight home ("direct"). With a neighbour to bring back it is the other
##           way round: explores first, then takes them straight to the entrance.
##   Home:   once the objective is met and the party is not fit or nothing is left; after a Retirada, after
##           a death (unless the entrance is close with the neighbour), or when no way to the goal is left.

const MissionsScript := preload("res://scripts/domain/missions.gd")
const ExpeditionLoaderScript := preload("res://scripts/domain/expedition_loader.gd")

## Fit to look for more trouble than the mission asks for: every hero with this share of their PV…
const FIT_HP := 0.5
## …and less stress than this.
const FIT_STRESS := 55
## Worn out: a fogata comes before anything else when it is on the map.
const REST_HP := 0.55
const REST_STRESS := 45
## Luz the party keeps after paying a room option with it.
const KEEP_LIGHT := 40
## With a neighbour to bring back and somebody dead, still finishes from this many rooms away.
const CLOSE_TO_HOME := 3
## Lets the prey go after it has run this many times, if the party is worn.
const MAX_ESCAPES := 3
## The neighbour gets a bandage under this share of their PV.
const GUEST_HURT := 0.6
## An average stress above which a party takes no boss and no long mission.
const TENSE := 35
## A boss that threw the party out is tried again when they are stronger, or after this many weeks (a party
## at the top level can't get much stronger).
const RETRY_WEEKS := 3
## Worth in colones of what an encargo gives besides colones, to compare them.
const RELIQUIA_WORTH := 400
const FRAGMENTO_WORTH := 800
const XP_WORTH := 60
## A type not played in the last weeks is worth this much more (nobody wants four of the same).
const VARIETY := 1.15
const VARIETY_WEEKS := 2

var gs
## "full" | "direct".
var route: String = "full"
## Rooms the party left for later on this mission (no option it wanted): not a goal any more.
var _left: Array = []
## Types played, latest last (the whole campaign).
var _played: Array = []
## "region|difficulty" -> {strength (the party's), week} when that boss last beat them.
var _lost_at: Dictionary = {}


func _init(p_gs) -> void:
	gs = p_gs


func new_campaign() -> void:
	_played.clear()
	_lost_at.clear()


# --- Choosing the week's mission --------------------------------------------------------

## Puts an encargo of this type and length on the board and picks it (--mission / --length), as if the week
## had drawn it. "jefe" = the boss hunt.
func force(type: String, length: String, region_path: String, region_id: String) -> void:
	gs.selected_mission_region_path = region_path
	if type == MissionsScript.BOSS:
		gs.select_mission("", region_path)
		return
	var item: String = ""
	if randi() % 100 < int(MissionsScript.length_of(length).get("item_pct", 0)):
		var gear: Array = gs.all_item_ids().filter(func(id): return gs.is_equipment(str(id)) and not gs.is_cursed(str(id)) and not gs.is_infernal(str(id)))
		item = str(gear[randi() % gear.size()])
	gs.mission_offers.append({"id": "bot", "type": type, "length": length, "region": region_id, "pick": randi() % 1000, "reward_item": item})
	gs.select_mission("bot")


## Sort key of one choice for the week (lower is better), after the party's size and missing levels: first
## what moves the campaign on, then the worth for its danger. `progress` = playtest_campaign._goal of the
## boss hunt there (3 = nothing new); `offer` {} = that boss hunt.
func key(offer: Dictionary, path: String, expedition: Dictionary, progress: int, party: Array, danger: float) -> Array:
	var boss: bool = offer.is_empty()
	if boss and progress < 3 and _ready_for(path, expedition, party):  # structural: 3 = nothing new to win
		return [progress, 0, danger]
	return [3, 2 if boss and progress < 3 else _length_misfit(offer, expedition, party), -_worth(offer, path, expedition) / maxf(danger, 0.1)]


func _ready_for(path: String, expedition: Dictionary, party: Array) -> bool:
	if _avg_stress(party) >= TENSE:
		return false
	var lost: Dictionary = _lost_at.get("%s|%s" % [path, expedition.get("id", "")], {})
	return lost.is_empty() or strength(party) > float(lost["strength"]) or gs.week - int(lost["week"]) >= RETRY_WEEKS


## Levels, ranks and gear ranks of a party: what grows between two tries at a boss.
func strength(party: Array) -> float:
	var s: float = 0.0
	for h in party:
		s += 2.0 * int(h.get("resolve_level", 0))
		for r in h.get("skill_ranks", {}).values():
			s += 0.5 * (int(r) - 1)
		s += h.get("equipment", {}).values().filter(func(x): return str(x) != "").size()
	return s


func _avg_stress(party: Array) -> float:
	return party.reduce(func(m, h): return m + int(h.get("stress", 0)), 0) / maxf(party.size(), 1.0)


## 0 = this length suits the party, 1 = not quite, 2 = no.
func _length_misfit(offer: Dictionary, expedition: Dictionary, party: Array) -> int:
	var over: float = party.reduce(func(m, h): return m + int(h.get("resolve_level", 0)), 0) / maxf(party.size(), 1.0) - int(expedition.get("min_level", 0))
	var tense: bool = _avg_stress(party) >= TENSE
	match str(offer.get("length", "")):
		"corta":
			return 0 if tense or party.size() < 4 else 1  # structural: a full party
		"larga":
			return 2 if tense or over < 0.0 else (0 if over >= 0.5 else 1)  # structural: half a level to spare
	return 1 if tense else 0


## What the card promises, in colones.
func _worth(offer: Dictionary, path: String, expedition: Dictionary) -> float:
	var was: String = gs.selected_difficulty_id
	gs.selected_difficulty_id = str(expedition.get("id", was))
	var info: Dictionary = gs.mission_info(offer, path)
	gs.selected_difficulty_id = was
	var v: float = float(info["colones"]) + RELIQUIA_WORTH * int(info["reliquias"]) + XP_WORTH * int(info["xp"])
	if str(info["reward_item"]) != "":
		v += gs.item_price(str(info["reward_item"])) * 0.5
	if offer.is_empty():
		v += int(ExpeditionLoaderScript.load_region(path).get("generator", {}).get("boss_reward_colones", 0)) * float(expedition.get("reward", 1.0)) \
			+ FRAGMENTO_WORTH * int(expedition.get("fragmentos", 0))
	var type: String = str(offer.get("type", MissionsScript.BOSS))
	return v * (VARIETY if not _played.slice(-VARIETY_WEEKS).has(type) else 1.0)


## After an expedition: remembers what was played and which boss threw them out.
func note_result(path: String, difficulty: String, party: Array, type: String, won: bool) -> void:
	_played.append(type)
	var k: String = "%s|%s" % [path, difficulty]
	if type != MissionsScript.BOSS:
		return
	if won:
		_lost_at.erase(k)
	else:
		_lost_at[k] = {"strength": strength(party) + 1.0, "week": gs.week}


# --- On the map -------------------------------------------------------------------------

func start() -> void:
	_left.clear()


func living() -> Array:
	return gs.party.filter(func(h): return not h.get("dead", false))


func fit() -> bool:
	return gs.party.size() == living().size() \
		and living().all(func(h): return hp_share(h) >= FIT_HP and int(h.get("stress", 0)) < FIT_STRESS)


func worn_out() -> bool:
	return living().any(func(h): return hp_share(h) < REST_HP or int(h.get("stress", 0)) >= REST_STRESS)


static func hp_share(h: Dictionary) -> float:
	return float(h.get("hp", 0)) / maxf(float(h.get("hp_max", 1)), 1.0)


## The objective is met and nothing is worth staying for.
func should_go_home() -> bool:
	return bool(gs.mission.get("failed", false)) or (bool(gs.mission.get("done", false)) and not _wants_more())


func _wants_more() -> bool:
	return route == "full" and fit() and not _nearest(_unseen()).is_empty()


## With somebody dead: whether to finish all the same (the neighbour is almost out).
func almost_there() -> bool:
	return gs.guest_alive() and int(MissionsScript.distances(gs.room_links(), gs.current_node_id).get(str(gs.mission_region_data.get("start_node", "")), 99)) <= CLOSE_TO_HOME


## The next steps, [here, next, …]; [] = nothing left to walk to: go home. (Not for the boss hunt, whose
## route is playtest_campaign._next_path.)
func next_path() -> Array:
	if should_go_home() or (int(gs.mission.get("prey", {}).get("escapes", 0)) >= MAX_ESCAPES and not fit()):
		return []
	if worn_out() and not bool(gs.mission.get("done", false)):
		var rest: Array = _nearest(gs.mission_nodes_index.keys().filter(func(id): return id != gs.current_node_id \
			and str(gs.mission_nodes_index[id].get("type", "")) == "camp" and gs.can_camp_at(str(id))))
		if not rest.is_empty():
			return rest
	if bool(gs.mission.get("done", false)):
		return _nearest(_unseen())
	var goals: Array = gs.mission_goal_rooms().filter(func(id): return str(id) != "" and not _left.has(str(id)))
	# Before the neighbour is out, the rest of the map: with them along, only the way back.
	if route == "full" and not gs.mission_rooms("cautivo").is_empty() and not gs.guest_alive() and fit():
		var side: Array = _nearest(_unseen(), goals)
		if not side.is_empty():
			return side
	var way: Array = _nearest(goals)
	# Nothing left that says where the prey is: look for it room by room.
	return _nearest(_unseen()) if way.is_empty() and gs.mission.has("prey") and fit() else way


func _unseen() -> Array:
	return gs.mission_nodes_index.keys().filter(func(id): return not gs.visited_node_ids.has(id))


## Shortest way from here to the nearest of `rooms` (never through `avoid`): [here, …, room], [] if none.
func _nearest(rooms: Array, avoid: Array = []) -> Array:
	var links: Dictionary = gs.room_links()
	var start_id: String = gs.current_node_id
	var prev: Dictionary = {start_id: ""}
	var queue: Array = [start_id]
	while not queue.is_empty():
		var cur: String = str(queue.pop_front())
		if cur != start_id and rooms.has(cur):
			var path: Array = [cur]
			while str(prev[path[0]]) != "":
				path.push_front(prev[path[0]])
			return path
		for n in links.get(cur, []):
			if not prev.has(str(n)) and not avoid.has(str(n)):
				prev[str(n)] = cur
				queue.append(str(n))
	return []


## A bandage for the neighbour before walking on.
func should_treat_guest() -> bool:
	return gs.guest_can_heal() and float(gs.mission["guest"]["hp"]) < GUEST_HURT * float(gs.mission["guest"]["hp_max"])


# --- The mission's panels ---------------------------------------------------------------

## The button to press on a panel that belongs to the mission, from its buttons {text: Button}; null when
## the panel is not one of them.
func pick_button(by: Dictionary):
	if by.has("Mejor no"):
		return _leave_something(by)
	if by.has("Dejarlo para después"):
		return _room_option(by)
	if by.has("Seguir explorando"):
		return by["Seguir explorando"] if not bool(gs.mission.get("failed", false)) and _wants_more() else by.get("Volver a la hacienda", null)
	if by.has("Acampar") and not gs.is_boss_hunt():
		return by["Acampar"] if worn_out() or gs.guest_alive() else by.get("Seguir sin acampar", null)
	if gs.guest_alive() and by.keys().any(func(t): return str(t).begins_with("Que cargue ")):
		return _guest_panel(by)
	return null


## What to do in the mission's room, by its options' ids.
func _room_option(by: Dictionary):
	var opt: Dictionary = {}
	for o in gs.mission_options():
		if bool(o["enabled"]) and by.has(str(o["label"])):
			opt[str(o["id"])] = by[str(o["label"])]
	var lux: int = int(gs.mission_light)
	var bright := func(cost: int) -> bool: return lux - cost >= KEEP_LIGHT
	var want: Array = []
	match str(gs.current_node().get("mission_kind", "")):
		"mirador":
			want = (["dibujar"] if bright.call(15) else []) + (["trepar"] if fit() else []) + ["ojear"]
		"altar":
			want = ["agua"] + (["quebrar"] if fit() else []) + ["desrezar", "quebrar"]
		"santo":
			if gs.mission_slots_short() > 0 and by.has("Hacer campo en la alforja"):
				return by["Hacer campo en la alforja"]
			want = (["envolver"] if bright.call(12) else []) + (["vendar"] if gs.item_count("venda_manta") >= 3 else []) + ["al_hombro"]
		"rastro":
			var food: bool = gs.item_count("gallo_pinto") >= 2 + 2 * living().size()
			want = (["seguir"] if bright.call(12) else []) + (["cebo"] if food else []) + (["gritar"] if fit() else [])
		"cautivo":
			want = (["pelear"] if fit() else []) + (["escondidas"] if bright.call(20) else []) + ["vale"]
	for id in want:
		if opt.has(id):
			return opt[id]
	if not _left.has(gs.current_node_id):
		_left.append(gs.current_node_id)
	return by["Dejarlo para después"]


## "Hacer campo en la alforja": the cheapest stack that isn't food or candles, else the cheapest.
func _leave_something(by: Dictionary):
	var keep: PackedStringArray = PackedStringArray()
	for id in ["gallo_pinto", "candela_sebo"]:
		keep.append(str(gs.get_item(id).get("name", id)))
	var first = null
	for t in by:
		if not str(t).begins_with("Dejar "):
			continue
		if first == null:
			first = by[t]
		if not Array(keep).any(func(n): return str(t).contains(n)):
			return by[t]
	return first if first != null else by["Mejor no"]


## Somebody carries the neighbour: whoever has the most PV left.
func _guest_panel(by: Dictionary):
	if should_treat_guest():
		for t in by:
			if str(t).begins_with("Curar"):
				return by[t]
	if by.has("Seguir"):
		return by["Seguir"]
	var best: Dictionary = {}
	for h in living():
		if by.has("Que cargue %s" % h.get("name", "?")) and (best.is_empty() or int(h["hp"]) > int(best["hp"])):
			best = h
	return by["Que cargue %s" % best["name"]] if not best.is_empty() else by.get("Que camine por su cuenta", null)
