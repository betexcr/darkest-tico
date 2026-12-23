extends RefCounted

## Mission types and lengths (P9-10, doc 01 §5; data/missions.json). Pure rules: the weekly
## offers, what a mission asks of the map generator, what it pays, which room options can be
## taken. GameState (scripts/state/mission_state.gd) holds the running mission, a plain
## Dictionary (`GameState.mission`) that survives a JSON round trip, and applies the effects.
##
## An offer: {id, type, length, region (region id), pick (which name of the region's list),
## reward_item ("" or an equipment id)}. The boss hunt ("jefe") needs no offer: it is what a
## region starts with when none is picked. Class quests (P9-30) and the descent (P9-12b) can
## start any type with an offer of their own through GameState.start_offer().

const BalanceScript := preload("res://scripts/domain/balance.gd")
const ClassQuestsScript := preload("res://scripts/domain/class_quests.gd")
const DATA_PATH := "res://data/missions.json"
const BOSS := "jefe"

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var d = I18n.keep(JSON.parse_string(f.get_as_text()), DATA_PATH, "missions") if f != null else null
		_cache = d if d is Dictionary else {"types": [], "lengths": [], "regions": {}, "offers": {}}
	return _cache


static func _by_id(list: Array, id: String) -> Dictionary:
	for e in list:
		if str(e.get("id", "")) == id:
			return e
	return {}


## A type of data/missions.json, or the mission of a hero's story (P9-30, "historia_<class>").
static func type_of(id: String) -> Dictionary:
	var story: Dictionary = ClassQuestsScript.type_of(id)
	if not story.is_empty():
		return story
	var t: Dictionary = _by_id(data().get("types", []), id)
	return t if not t.is_empty() else _by_id(data().get("special", []), id)


## The names of a type's rooms: the region's, or its own (P9-30: a story's rooms are always the same place).
static func labels(type: Dictionary, region_id: String) -> Dictionary:
	return type["labels"] if type.has("labels") else data().get("regions", {}).get(region_id, {}).get("labels", {})


static func length_of(id: String) -> Dictionary:
	return _by_id(data().get("lengths", []), id)


## The types a weekly offer may have: all but the boss hunt and the `special` ones (the descent, P9-12b),
## which have their own way in.
static func offer_types() -> Array:
	return data().get("types", []).map(func(t): return str(t.get("id", ""))).filter(func(id): return id != BOSS)


## P9-98b: `diff` (a ResolveSystem.expedition) with the enemies of an encargo, `difficulty_mods` of its tier.
## The boss hunt, the stories and the descent are not encargos of the week and keep theirs.
static func harden(diff: Dictionary, type_id: String) -> Dictionary:
	var mods: Dictionary = data().get("difficulty_mods", {}).get(str(diff.get("id", "")), {})
	if mods.is_empty() or not offer_types().has(type_id):
		return diff
	var out: Dictionary = diff.duplicate()
	for k in mods:
		out[k] = float(out.get(k, 1.0)) * float(mods[k])
	return out


# --- Weekly offers ----------------------------------------------------------------------

## This week's offers: distinct types while there are enough, spread over the open regions.
## `regions` = ids of the open regions that take missions; `gear` = equipment ids that may be
## promised as part of the pay.
static func roll_offers(rng: RandomNumberGenerator, week: int, regions: Array, gear: Array) -> Array:
	var out: Array = []
	if regions.is_empty():
		return out
	var n: int = int(BalanceScript.req(data().get("offers", {}), "per_week", "missions.json offers"))
	var types: Array = []
	var where: Array = []
	for k in n:
		if types.is_empty():
			types = shuffled(offer_types(), rng)
		if where.is_empty():
			where = shuffled(regions, rng)
		var length: Dictionary = _roll_length(rng, week)
		var item: String = ""
		if not gear.is_empty() and rng.randi_range(1, 100) <= int(BalanceScript.req(length, "item_pct", "mission length")):  # structural: percent
			item = str(gear[rng.randi() % gear.size()])
		out.append({"id": "s%d_%d" % [week, k + 1], "type": str(types.pop_back()), "length": str(length.get("id", "")),
			"region": str(where.pop_back()), "pick": rng.randi_range(0, 999), "reward_item": item})  # structural: any index
	return out


static func _roll_length(rng: RandomNumberGenerator, week: int) -> Dictionary:
	var open: Array = data().get("lengths", []).filter(func(l): return week >= int(BalanceScript.req(l, "min_week", "mission length")))
	var total: int = 0
	for l in open:
		total += int(BalanceScript.req(l, "weight", "mission length"))
	var roll: int = rng.randi_range(1, maxi(total, 1))
	for l in open:
		roll -= int(l["weight"])
		if roll <= 0:
			return l
	return data().get("lengths", [{}])[0]


static func shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = list.duplicate()
	for k in range(out.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, k)
		var tmp = out[k]
		out[k] = out[j]
		out[j] = tmp
	return out


## A saved offer as plain, checked data; {} when its type, length or region is gone.
static func clean_offer(raw, regions: Array) -> Dictionary:
	if not raw is Dictionary or not offer_types().has(str(raw.get("type", ""))) or length_of(str(raw.get("length", ""))).is_empty() \
			or not regions.has(str(raw.get("region", ""))):
		return {}
	return {"id": str(raw.get("id", "")), "type": str(raw["type"]), "length": str(raw["length"]), "region": str(raw["region"]),
		"pick": int(raw.get("pick", 0)), "reward_item": str(raw.get("reward_item", ""))}


# --- What an offer is worth -------------------------------------------------------------

## Steps the objective needs: a fixed count by length, or a share of the map's rooms
## (`rooms` = how many the map has).
static func goal(type: Dictionary, length_id: String, rooms: int) -> int:
	var pct = type.get("goal_pct", null)
	if pct is Dictionary:
		return ceili(rooms * float(BalanceScript.req(pct, length_id, "mission goal_pct")) / 100.0)
	return int(type.get("goal", {}).get(length_id, 1))


## The least and most steps a hub card can promise before the map exists: [min, max].
static func goal_range(type: Dictionary, length_id: String) -> Array:
	var rooms: Array = BalanceScript.req(length_of(length_id), "rooms", "mission length")
	return [goal(type, length_id, int(rooms[0])), goal(type, length_id, int(rooms[1]))]


## Colones for the objective before the difficulty's multiplier.
static func pay(type: Dictionary, length: Dictionary, region_reward: int) -> int:
	return int(round(region_reward * float(BalanceScript.req(length, "reward_mult", "mission length")) * float(type.get("reward_mult", 1.0))))


static func xp(length: Dictionary, difficulty_xp: int) -> int:
	return maxi(int(round(difficulty_xp * float(BalanceScript.req(length, "xp_mult", "mission length")))), 1)


## The region's provision kit for this mission: scaled by length, plus what the type needs.
static func kit(region_kit: Dictionary, type: Dictionary, length_id: String) -> Dictionary:
	var out: Dictionary = {}
	var mult: float = float(BalanceScript.req(length_of(length_id), "provisions_mult", "mission length"))
	for id in region_kit:
		out[str(id)] = ceili(int(region_kit[id]) * mult)
	var extra: Dictionary = type.get("provisions", {})
	var steps: int = goal(type, length_id, 0) if type.has("goal") else 1
	for id in extra:
		out[str(id)] = int(out.get(str(id), 0)) + ceili(float(extra[id]) * steps)
	return out


# --- The map ----------------------------------------------------------------------------

## The region generator block for this mission: the length's size, no boss, and the rooms the
## mission needs (map_generator.gd places them).
static func generator(gen: Dictionary, type: Dictionary, length_id: String, labels: Dictionary) -> Dictionary:
	var out: Dictionary = gen.duplicate(true)
	var length: Dictionary = length_of(length_id)
	for k in ["rooms", "camps", "elites", "min_combat", "extra_links"]:
		out[k] = BalanceScript.req(length, k, "mission length")
	out["min_boss_distance"] = int(BalanceScript.req(length, "min_far", "mission length"))
	out["no_boss"] = true
	var spots: Array = []
	for s in type.get("spots", []):
		var cnt = s.get("count", "goal")
		var n: int = int(cnt.get(length_id, 0)) if cnt is Dictionary else goal(type, length_id, 0)
		spots.append({"kind": str(s.get("kind", "")), "count": n, "min_share": float(s.get("min_share", 0.0)),
			"far": bool(s.get("far", false)), "labels": labels.get(str(s.get("kind", "")), [])})
	out["mission_spots"] = spots
	return out


## Room ids within `steps` corridors of `from` (itself included). `adj` = {id: [ids]}.
static func within(adj: Dictionary, from: String, steps: int) -> Array:
	var dist: Dictionary = distances(adj, from)
	return dist.keys().filter(func(id): return int(dist[id]) <= steps)


## Steps from `from` to every room it can reach: {id: steps}.
static func distances(adj: Dictionary, from: String) -> Dictionary:
	var dist: Dictionary = {from: 0}
	var queue: Array = [from]
	while not queue.is_empty():
		var cur: String = str(queue.pop_front())
		for n in adj.get(cur, []):
			if not dist.has(str(n)):
				dist[str(n)] = int(dist[cur]) + 1
				queue.append(str(n))
	return dist


# --- Room options -----------------------------------------------------------------------

static func room(type: Dictionary, kind: String) -> Dictionary:
	return type.get("rooms", {}).get(kind, {})


static func option(type: Dictionary, kind: String, id: String) -> Dictionary:
	return _by_id(room(type, kind).get("options", []), id)


## Lines for the victory screen: what was done and how ({option id: times} against the
## options' `tally` texts, in data order).
static func tally_lines(type: Dictionary, tally: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for kind in type.get("rooms", {}):
		for o in type["rooms"][kind].get("options", []):
			var n: int = int(tally.get(str(o.get("id", "")), 0))
			if n > 0 and str(o.get("tally", "")) != "":
				out.append(str(o["tally"]) % n)
	return out
