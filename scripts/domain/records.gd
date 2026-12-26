extends RefCounted

## What the hacienda remembers (P9): one plain dictionary, GameState.records, saved whole under
## "records". Pure functions on that dictionary; the state scripts call them in one line each.
##   since_week  the week these records start (1, or the week an older save was loaded)
##   log         Bitácora (P9-83): one row per expedition, newest last, the last limits.expedition_log
##   totals      campaign counters since since_week; they keep counting after the log is trimmed
##   fallen      Cementerio (P9-40): one short row per dead hero, oldest first, never trimmed
##   flowers     {week, uid}: the last flowers left on a grave
##   bestiary    {enemy id: what is known}; Bestiario (P9-60), scripts/domain/bestiary.gd
##   accounts    who has been heard, killed and settled; Cuentas (P10), scripts/domain/accounts.gd
## Older saves: sanitize() fills whatever is missing.

const BalanceScript := preload("res://scripts/domain/balance.gd")
const AccountsScript := preload("res://scripts/domain/accounts.gd")

## How an expedition may end (expedition_screen.gd _end_expedition).
const RESULTS := ["objective", "defeat", "flee"]
## Totals added up from each row, besides "expeditions", one per result, and "deaths".
const ROW_SUMS := ["fights", "elites", "bosses", "colones", "reliquias", "fragmentos"]


static func fresh() -> Dictionary:
	return {"since_week": 1, "log": [], "totals": {}, "fallen": [], "flowers": {}, "bestiary": {}, "accounts": AccountsScript.fresh()}


## The saved records with today's shape: whole numbers as ints (JSON gives floats), wrong or
## missing parts empty. `week` is the campaign's week, for a save from before the records.
static func sanitize(raw: Variant, week: int) -> Dictionary:
	var out: Dictionary = fresh()
	if not raw is Dictionary:
		out["since_week"] = week
		return out
	var clean: Dictionary = _ints(raw)
	out["since_week"] = maxi(int(clean.get("since_week", week)), 1)
	for k in out:
		if k != "since_week" and typeof(clean.get(k)) == typeof(out[k]):
			out[k] = clean[k]
	out["accounts"] = AccountsScript.sanitize(clean.get("accounts", null))  # v26
	for k in ["log", "fallen"]:
		out[k] = (out[k] as Array).filter(func(r): return r is Dictionary)
	return out


static func _ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)):
		return int(v)
	if v is Dictionary:
		var d: Dictionary = {}
		for k in v:
			d[str(k)] = _ints(v[k])
		return d
	if v is Array:
		return v.map(func(x): return _ints(x))
	return v


# --- Bitácora (P9-83) -------------------------------------------------------------------

## One expedition's row, from what the running mission knows when it ends.
##   m: {week, region, difficulty, level, result, mission, length, rooms, rooms_total}
static func expedition_row(m: Dictionary, ledger: Dictionary, party: Array) -> Dictionary:
	var row: Dictionary = m.duplicate()
	row["colones"] = int(ledger.get("loot_colones", 0)) + int(ledger.get("objective_colones", 0)) + int(ledger.get("treasure_colones", 0))
	for k in ["fights", "elites", "bosses", "reliquias", "fragmentos"]:
		row[k] = int(ledger.get(k, 0))
	row["items"] = (ledger.get("items", {}) as Dictionary).duplicate()
	row["party"] = party.filter(func(h): return h is Dictionary).map(func(h): return {
		"uid": int(h.get("uid", 0)), "name": str(h.get("name", "?")), "hero_id": str(h.get("hero_id", "")), "sex": str(h.get("sex", "")),
		"level": int(h.get("resolve_level", 0)), "dead": bool(h.get("dead", false))})
	return row


static func deaths(row: Dictionary) -> int:
	return (row.get("party", []) as Array).filter(func(h): return bool(h.get("dead", false))).size()


## Adds a row to the log (dropping the oldest past the limit) and to the totals.
static func log_expedition(rec: Dictionary, row: Dictionary) -> void:
	var log: Array = rec["log"]
	log.append(row)
	while log.size() > BalanceScript.int_of("limits.expedition_log"):
		log.remove_at(0)
	_add(rec, "expeditions", 1)
	_add(rec, str(row.get("result", "")), 1)
	_add(rec, "deaths", deaths(row))
	for k in ROW_SUMS:
		_add(rec, k, int(row.get(k, 0)))


## A hero has a new name (P9-32): their rows in the log and their old grave, if they came back.
static func rename(rec: Dictionary, uid: int, fresh_name: String) -> void:
	var rows: Array = (rec["fallen"] as Array).duplicate()
	for row in rec["log"]:
		rows.append_array(row.get("party", []))
	for r in rows:
		if uid > 0 and int(r.get("uid", 0)) == uid:
			r["name"] = fresh_name


static func total(rec: Dictionary, key: String) -> int:
	return int((rec.get("totals", {}) as Dictionary).get(key, 0))


static func _add(rec: Dictionary, key: String, n: int) -> void:
	rec["totals"][key] = total(rec, key) + n


static func result_name(result: String) -> String:
	match result:
		"objective":
			return I18n.t("Cumplida")
		"defeat":
			return I18n.t("Derrota")
		"flee":
			return I18n.t("Abandonada")
	return result


# --- Cementerio (P9-40) -------------------------------------------------------------------

## What is hurting the heroes right now: {kind, id, skill}. kind: enemy | status | trap | curio |
## mission | hazard | ally ("" = nothing in particular). Whoever hurts them says so just before (one
## line, blame()), and a death copies it.
static var _harm: Dictionary = {}


static func blame(kind: String = "", id: String = "", skill: String = "") -> void:
	_harm = {} if kind == "" or (id == "" and kind != "ally") else {"kind": kind, "id": id, "skill": skill}


## A hero just died: `hero.death` says of what. `collapse`: of stress (its `by` is the enemy that
## was at them, if any).
static func stamp_death(hero: Dictionary, collapse: bool = false) -> void:
	var cause: Dictionary = _harm.duplicate()
	if collapse:
		cause = {"kind": "colapso", "id": "", "skill": "", "by": str(_harm.get("id", "")) if str(_harm.get("kind", "")) == "enemy" else ""}
	hero["death"] = cause if not cause.is_empty() else {"kind": "", "id": "", "skill": ""}


## A grave for `hero`. The place is the last row of the Bitácora when it is this week's (every
## expedition writes one before the fallen are buried). A hero who came back and died again
## keeps one grave, the new one.
static func bury(rec: Dictionary, hero: Dictionary, week: int) -> void:
	var log: Array = rec["log"]
	var row: Dictionary = log[-1] if not log.is_empty() and int(log[-1].get("week", -1)) == week else {}
	rec["fallen"] = (rec["fallen"] as Array).filter(func(f): return int(f.get("uid", 0)) != int(hero.get("uid", 0)))
	var g: Dictionary = _grave(hero)
	g["week"] = week
	g["region"] = str(row.get("region", ""))
	g["difficulty"] = str(row.get("difficulty", ""))
	if row.has("floor"):  # P9-12b: how deep in the descent
		g["floor"] = int(row["floor"])
	var death = hero.get("death", {})
	g["cause"] = (death as Dictionary).duplicate() if death is Dictionary else {}
	rec["fallen"].append(g)


## Older saves: the heroes in the graveyard who have no grave yet get one with what is known.
static func adopt_graveyard(rec: Dictionary, graveyard: Array) -> void:
	var known: Dictionary = {}
	for f in rec["fallen"]:
		known[int(f.get("uid", 0))] = true
	for h in graveyard:
		if h is Dictionary and not known.has(int(h.get("uid", 0))):
			rec["fallen"].append(_grave(h))


static func _grave(hero: Dictionary) -> Dictionary:
	return {"uid": int(hero.get("uid", 0)), "name": str(hero.get("name", "?")), "hero_id": str(hero.get("hero_id", "")),
		"sex": str(hero.get("sex", "")), "level": int(hero.get("resolve_level", 0)), "week": 0, "region": "", "difficulty": "", "cause": {}}


## The heroes who are still dead (a town event may bring one back; their grave stays, empty).
static func dead_count(rec: Dictionary) -> int:
	return (rec["fallen"] as Array).filter(func(f): return int(f.get("back", 0)) <= 0).size()


static func grave(rec: Dictionary, uid: int) -> Dictionary:
	for f in rec["fallen"]:
		if int(f.get("uid", 0)) == uid:
			return f
	return {}


static func came_back(rec: Dictionary, uid: int, week: int) -> void:
	var g: Dictionary = grave(rec, uid)
	if not g.is_empty():
		g["back"] = week


## Flowers: once a week, on one grave.
static func can_flower(rec: Dictionary, week: int) -> bool:
	return not (rec["fallen"] as Array).is_empty() and int((rec["flowers"] as Dictionary).get("week", 0)) != week


static func flower(rec: Dictionary, uid: int, week: int) -> bool:
	var g: Dictionary = grave(rec, uid)
	if g.is_empty() or not can_flower(rec, week):
		return false
	g["flowers"] = week
	rec["flowers"] = {"week": week, "uid": uid}
	return true
