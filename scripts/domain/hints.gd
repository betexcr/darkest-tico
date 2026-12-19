extends RefCounted

## Tutorial hints (P7-02): which one-time hint a trigger shows, given the ids already seen.
## Data: data/hints.json (triggers + hints). Pure; no nodes. GameState keeps the seen ids
## (`hints_seen`, saved) and `take_hint(trigger)`; scripts/ui/hint_card.gd shows the card.
##   HintsScript.next_for("map", ["pueblo"])   # -> {id: "mapa", title, text, …} or {}

const DATA_PATH := "res://data/hints.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "hints")  # P7-05b: texts in the current language
	return _data


## Every hint, in data order.
static func hints() -> Array:
	var h = data().get("hints", [])
	return h if h is Array else []


## Trigger id -> where the game fires it.
static func triggers() -> Dictionary:
	var t = data().get("triggers", {})
	return t if t is Dictionary else {}


static func get_hint(id: String) -> Dictionary:
	for h in hints():
		if str(h.get("id", "")) == id:
			return h
	return {}


## Every hint `trigger` can show, in data order.
static func for_trigger(trigger: String, all: Array = []) -> Array:
	var src: Array = all if not all.is_empty() else hints()
	return src.filter(func(h): return h is Dictionary and str(h.get("trigger", "")) == trigger)


## The hint `trigger` shows now: its first one not in `seen`, or {} when all are seen.
static func next_for(trigger: String, seen: Array, all: Array = []) -> Dictionary:
	for h in for_trigger(trigger, all):
		if not seen.has(str(h.get("id", ""))):
			return h
	return {}


## Ids of `seen` that still name a hint (a save from a version with other hints).
static func known_ids(seen: Array) -> Array:
	var out: Array = []
	for id in seen:
		if not get_hint(str(id)).is_empty() and not out.has(str(id)):
			out.append(str(id))
	return out
