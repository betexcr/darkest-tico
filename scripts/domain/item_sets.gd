extends RefCounted

## Trinket sets (P8-06, doc 06 §5). Data: data/item_sets.json; an accessory joins a set
## with `set: "<id>"` in data/items.json. Wearing the set's `pieces` accessories adds the
## set's bonus (`bonus`, `status_resist`, `resist`), which GameState.recompute_stats sums
## with the gear's. Pure; no nodes: callers pass the worn item dictionaries.

const DATA_PATH := "res://data/item_sets.json"
const BalanceScript := preload("res://scripts/domain/balance.gd")

static var _data: Dictionary = {}
static var _by_id: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "item_sets")  # P7-05b: texts in the current language
				for s in _data.get("sets", []):
					if s is Dictionary:
						_by_id[str(s.get("id", ""))] = s
	return _data


static func all() -> Array:
	return data().get("sets", [])


static func get_set(id: String) -> Dictionary:
	data()
	return _by_id.get(id, {})


## Pieces needed for the bonus.
static func pieces(s: Dictionary) -> int:
	return int(BalanceScript.req(s, "pieces", "item_sets.json"))


## {set id: different pieces worn} for the worn items (two copies of one piece count once).
static func counts(worn: Array) -> Dictionary:
	var ids: Dictionary = {}
	for it in worn:
		if it is Dictionary and str(it.get("set", "")) != "" and not get_set(str(it["set"])).is_empty():
			var sid: String = str(it["set"])
			if not ids.has(sid):
				ids[sid] = {}
			ids[sid][str(it.get("id", ""))] = true
	var out: Dictionary = {}
	for sid in ids:
		out[sid] = ids[sid].size()
	return out


## Sets whose bonus is on for these worn items.
static func active(worn: Array) -> Array:
	var c: Dictionary = counts(worn)
	var out: Array = []
	for sid in c:
		var s: Dictionary = get_set(str(sid))
		if int(c[sid]) >= pieces(s):
			out.append(s)
	return out


## Names of the pieces of a set, from the item catalog (`items`: id → item dictionary).
static func piece_names(set_id: String, items: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for id in items:
		if str(items[id].get("set", "")) == set_id:
			out.append(str(items[id].get("name", id)))
	return out
