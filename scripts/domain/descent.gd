extends RefCounted

## The descent, El Pozo sin Fondo (P9-12b, doc 05 §6): what floor n is like. Data: data/descent.json (see
## its _doc). Pure; no nodes and no dice but the ones it is given. GameState (scripts/state/descent_state.gd)
## runs it: the floor, its bank and its way down are in `GameState.mission`, plain data.

const BalanceScript := preload("res://scripts/domain/balance.gd")
const MissionsScript := preload("res://scripts/domain/missions.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")
const DATA_PATH := "res://data/descent.json"
## The mission type (missions.json `special`), also the id of its offer in the hub.
const TYPE := "pozo"
## The mission_kind of the stairs room.
const STAIRS := "bajada"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var d = I18n.keep(JSON.parse_string(f.get_as_text()), DATA_PATH, "descent") if f != null else null
		_data = d if d is Dictionary else {}
	return _data


static func _num(section: String, key: String) -> float:
	return float(BalanceScript.req(data()[section], key, "descent.json " + section))


## The row of `stages` that floor `n` belongs to.
static func stage(n: int) -> Dictionary:
	var out: Dictionary = data()["stages"][0]
	for s in data()["stages"]:
		if n >= int(s["from"]):
			out = s
	return out


static func has_camp(n: int) -> bool:
	return n % int(data()["camp_every"]) == 0


static func has_guardian(n: int) -> bool:
	return n % int(data()["guardian_every"]) == 0


## The next floor after `n` that has a fogata / a guardian.
static func next_camp(n: int) -> int:
	return n + int(data()["camp_every"]) - n % int(data()["camp_every"])


static func next_guardian(n: int) -> int:
	return n + int(data()["guardian_every"]) - n % int(data()["guardian_every"])


## base + step × (n - 1) + curve × (n - 1)² of a `growth` row.
static func grown(key: String, n: int) -> float:
	var g: Array = data()["growth"][key]
	var k: int = maxi(n - 1, 0)
	return float(g[0]) + float(g[1]) * k + float(g[2]) * k * k


## `base` (the stage's row of progression.json: names, boss variants, Reliquias) with floor n's numbers. Nobody
## is too green or too seasoned for the descent, so it has no level limits.
static func difficulty(base: Dictionary, n: int) -> Dictionary:
	var out: Dictionary = base.duplicate()
	out["level"] = n
	out["min_level"] = 0
	out["max_level"] = ResolveSystemScript.MAX_LEVEL
	for k in ["enemy_hp", "enemy_dmg", "enemy_stress", "reward"]:
		out[k] = grown(k, n)
	for k in ["enemy_accuracy", "enemy_resist"]:
		out[k] = int(round(grown(k, n)))
	out["xp"] = int(_num("pay", "xp"))
	return out


## What finishing floor n adds to the bank, before the season and the clauses: {colones, reliquias}.
static func pay(n: int) -> Dictionary:
	var out: Dictionary = {"colones": int(_num("pay", "colones") + _num("pay", "colones_step") * (n - 1)), "reliquias": int(_num("pay", "reliquias"))}
	if has_guardian(n):
		out["colones"] += int(_num("pay", "guardian_colones"))
		out["reliquias"] += int(_num("pay", "guardian_reliquias"))
	return out


## The order this descent goes through the regions, one per floor (region_at): ids shuffled by `pick`.
static func route(regions: Array, pick: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["pozo", pick])
	return MissionsScript.shuffled(regions, rng)


## The region of floor n. Every lap starts one further on, so the guardians are not always the same region's.
static func region_at(way: Array, n: int) -> String:
	if way.is_empty():
		return ""
	@warning_ignore("integer_division")
	return str(way[(n - 1 + (n - 1) / way.size()) % way.size()])


## The generator block of floor n: its region's, at the descent's size, with `strangers` from the pools of
## `others` (the generator blocks of the other regions) and of `final` (the last one's) and the stairs in the farthest dead end, or the
## region's boss there on a guardian floor.
static func generator(gen: Dictionary, others: Array, final: Dictionary, n: int, rng: RandomNumberGenerator) -> Dictionary:
	var out: Dictionary = gen.duplicate(true)
	var s: Dictionary = stage(n)
	var size: Dictionary = data()["floor"]
	out["rooms"] = size["rooms"]
	out["min_boss_distance"] = int(size["min_far"])
	out["extra_links"] = int(size["extra_links"])
	out["camps"] = 1 if has_camp(n) else 0
	for k in ["elites", "min_combat", "squad_size"]:
		out[k] = s[k]
	out.erase("roaming")
	if not has_guardian(n):
		out["no_boss"] = true
		out["mission_spots"] = [{"kind": STAIRS, "count": 1, "far": true, "labels": MissionsScript.shuffled(data()["labels"][STAIRS], rng)}]
	for more in [[others, int(s["strangers"])], [[final] if not final.is_empty() else [], int(s["porton"])]]:
		for pool in ["enemy_pool", "elite_pool"]:
			for _k in int(more[1]) if not more[0].is_empty() else 0:
				var from: Array = more[0][rng.randi() % more[0].size()].get(pool, [])
				if not from.is_empty():
					out[pool].append(str(from[rng.randi() % from.size()]))
	return out


## The line on the landing under floor n.
static func landing_text(n: int) -> String:
	var lines: Array = data()["landings"]
	return str(lines[(n - 1) % lines.size()])


static func supplies() -> Dictionary:
	return data()["supplies"]


static func kit(id: String) -> Dictionary:
	return data()["provisions"].get(id, {})


## Records key "pozo" (user://records.json), cleaned: {floor, week, condena, heroes: [{name, hero_id, sex, level}]}.
static func best(raw: Variant) -> Dictionary:
	return raw if raw is Dictionary and int(raw.get("floor", 0)) > 0 else {}
