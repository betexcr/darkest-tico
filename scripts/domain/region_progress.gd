extends RefCounted

## Region progression (P6-01, doc 05 §4): which regions exist, in campaign order, and which
## are open. Data: data/regions.json (id, path, unlock, wip). A region is "cleared" once its
## boss is beaten at any difficulty (GameState.regions_cleared: id -> {difficulty: count}).
## Pure rules; GameState owns the clears and the selected region.

const DATA_PATH := "res://data/regions.json"

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f != null else null
		_cache = d if d is Dictionary else {"regions": []}
	return _cache


## Every region row, in campaign order.
static func entries() -> Array:
	return data().get("regions", [])


static func entry_by_path(path: String) -> Dictionary:
	for e in entries():
		if str(e.get("path", "")) == path:
			return e
	return {}


static func entry_by_id(id: String) -> Dictionary:
	for e in entries():
		if str(e.get("id", "")) == id:
			return e
	return {}


## Regions the hub lists: everything but regions still being built, which only debug builds show.
static func visible(e: Dictionary, debug: bool) -> bool:
	return debug or not bool(e.get("wip", false))


static func is_cleared(cleared: Dictionary, id: String) -> bool:
	var c = cleared.get(id, {})
	if not c is Dictionary:
		return false
	for k in c:
		if int(c[k]) > 0:
			return true
	return false


static func cleared_count(cleared: Dictionary) -> int:
	var n: int = 0
	for id in cleared:
		if is_cleared(cleared, str(id)):
			n += 1
	return n


## `flags` = GameState.story_flags: unlock.story needs that flag set, unlock.closed_by closes the
## region again once its flag is set (P6-42: the Portón opens with the key and closes after the
## ending).
static func is_unlocked(e: Dictionary, cleared: Dictionary, flags: Dictionary = {}) -> bool:
	var u = e.get("unlock", {})
	if not u is Dictionary or u.is_empty():
		return true
	if u.has("story") and not bool(flags.get(str(u["story"]), false)):
		return false
	if u.has("closed_by") and bool(flags.get(str(u["closed_by"]), false)):
		return false
	for id in u.get("cleared", []):
		if not is_cleared(cleared, str(id)):
			return false
	var any: Array = u.get("cleared_any", [])
	if not any.is_empty() and not any.any(func(id): return is_cleared(cleared, str(id))):
		return false
	if cleared_count(cleared) < int(u.get("cleared_count", 0)):
		return false
	return true


## Why a region is still closed (Spanish, for the hub); "" when it is open.
## `boss_of` maps a region id to its boss's name, `name_of` to the region's name.
## `story_texts` maps an unlock.story / closed_by flag to its Spanish reason (P6-42).
static func lock_reason(e: Dictionary, cleared: Dictionary, name_of: Callable, boss_of: Callable, flags: Dictionary = {}, story_texts: Dictionary = {}) -> String:
	if is_unlocked(e, cleared, flags):
		return ""
	var u: Dictionary = e.get("unlock", {})
	if u.has("closed_by") and bool(flags.get(str(u["closed_by"]), false)):
		return str(story_texts.get(str(u["closed_by"]), I18n.t("Esta región está cerrada.")))
	if u.has("story") and not bool(flags.get(str(u["story"]), false)):
		return str(story_texts.get(str(u["story"]), I18n.t("Todavía no se puede llegar.")))
	return I18n.t("Se abre al %s.") % [I18n.t(" y ").join(lock_parts(e, cleared, name_of, boss_of))]


## The region clears still missing, one phrase each ("vencer al Mayordomo Hundido (Sótanos de
## la Hacienda)"), for a sentence ("Se abre al …", ClassUnlocks' "Llega al …"; P7-05b).
static func lock_parts(e: Dictionary, cleared: Dictionary, name_of: Callable, boss_of: Callable) -> PackedStringArray:
	var u: Dictionary = e.get("unlock", {})
	var parts: PackedStringArray = PackedStringArray()
	for id in u.get("cleared", []):
		if not is_cleared(cleared, str(id)):
			parts.append(I18n.t("vencer %s (%s)") % [_a(str(boss_of.call(str(id)))), name_of.call(str(id))])
	var any: Array = u.get("cleared_any", [])
	if not any.is_empty() and not any.any(func(id): return is_cleared(cleared, str(id))):
		parts.append(I18n.t("vencer al jefe de %s") % [I18n.t(" o de ").join(PackedStringArray(any.map(func(id): return str(name_of.call(str(id))))))])
	var need: int = int(u.get("cleared_count", 0))
	if cleared_count(cleared) < need:
		parts.append(I18n.t("vencer a los jefes de %d regiones (van %d)") % [need, cleared_count(cleared)])
	return parts


## "a" + a name, with the language's contractions: "El Mayordomo" -> "al Mayordomo" (P7-05b:
## the rule is in the catalog, I18n.to_name).
static func _a(name: String) -> String:
	return I18n.to_name(name)
