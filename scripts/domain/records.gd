extends RefCounted

## What the hacienda remembers (P9): one plain dictionary, GameState.records, saved whole under
## "records". Pure functions on that dictionary; the state scripts call them in one line each.
##   since_week  the week these records start (1, or the week an older save was loaded)
##   log         Bitácora (P9-83): one row per expedition, newest last, the last limits.expedition_log
##   totals      campaign counters since since_week; they keep counting after the log is trimmed
## Older saves: sanitize() fills whatever is missing.

const BalanceScript := preload("res://scripts/domain/balance.gd")

## How an expedition may end (expedition_screen.gd _end_expedition).
const RESULTS := ["objective", "defeat", "flee"]
## Totals added up from each row, besides "expeditions", one per result, and "deaths".
const ROW_SUMS := ["fights", "elites", "bosses", "colones", "reliquias", "fragmentos"]


static func fresh() -> Dictionary:
	return {"since_week": 1, "log": [], "totals": {}}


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
	out["log"] = (out["log"] as Array).filter(func(r): return r is Dictionary)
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
##   m: {week, region, difficulty, level, result, rooms, rooms_total}
static func expedition_row(m: Dictionary, ledger: Dictionary, party: Array) -> Dictionary:
	var row: Dictionary = m.duplicate()
	row["colones"] = int(ledger.get("loot_colones", 0)) + int(ledger.get("objective_colones", 0)) + int(ledger.get("treasure_colones", 0))
	for k in ["fights", "elites", "bosses", "reliquias", "fragmentos"]:
		row[k] = int(ledger.get(k, 0))
	row["items"] = (ledger.get("items", {}) as Dictionary).duplicate()
	row["party"] = party.filter(func(h): return h is Dictionary).map(func(h): return {
		"name": str(h.get("name", "?")), "hero_id": str(h.get("hero_id", "")), "sex": str(h.get("sex", "")),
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
