extends RefCounted

## Logros (P9-82), the pure part: the list (data/achievements.json) and which ones a set of facts
## unlocks. Who gathers the facts and keeps the result: the Achievements autoload.

const PATH := "res://data/achievements.json"

static var _cache: Array = []


static func all() -> Array:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		var data: Dictionary = parsed if parsed is Dictionary else {}
		_cache = I18n.keep(data, PATH, "achievements").get("achievements", [])
	return _cache


static func by_id(id: String) -> Dictionary:
	for a in all():
		if str(a.get("id", "")) == id:
			return a
	return {}


## Whether every row of `when` holds. A fact that isn't there fails.
static func met(when: Dictionary, facts: Dictionary) -> bool:
	for k in when:
		if not facts.has(k) or not _holds(when[k], facts[k]):
			return false
	return not when.is_empty()


static func _holds(want: Variant, have: Variant) -> bool:
	if want is Dictionary:
		return float(have) <= float(want.get("max", have))
	if want is float or want is int:
		return float(have) >= float(want)
	return typeof(want) == typeof(have) and want == have


## Ids that `facts` unlock now and `done` ({id: …}) doesn't have yet, in list order.
static func newly(done: Dictionary, facts: Dictionary) -> Array:
	return all().filter(func(a): return not done.has(str(a["id"])) and met(a.get("when", {}), facts)) \
		.map(func(a): return str(a["id"]))
