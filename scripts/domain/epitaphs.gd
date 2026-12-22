extends RefCounted

## What a grave in the Cementerio says (P9-40): two lines from data/epitaphs.json, always the
## same ones for the same hero. The first is the class's; the second is about what killed them
## or where they fell. `grave` is a row of GameState.records.fallen (scripts/domain/records.gd).

const DATA_PATH := "res://data/epitaphs.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = I18n.keep(parsed if parsed is Dictionary else {}, DATA_PATH, DATA_PATH)
	return _data


static func of(grave: Dictionary, family: String = "") -> PackedStringArray:
	var uid: int = int(grave.get("uid", 0))
	var out := PackedStringArray()
	var first: Array = data().get("class", {}).get(str(grave.get("hero_id", "")), [])
	if not first.is_empty():
		out.append(_line(first, uid, grave))
	var region: Array = data().get("region", {}).get(str(grave.get("region", "")), [])
	var cause: Array = data().get("cause", {}).get(cause_key(grave.get("cause", {}), family), [])
	# structural: every other hero is remembered by the place instead of by the cause.
	var second: Array = region if not region.is_empty() and (uid / 2) % 2 == 1 else cause  # structural
	if not second.is_empty():
		out.append(_line(second, uid / 4, grave))  # structural: another digit of the same uid
	return out


## The `cause` key for a death. `family`: the family of the enemy that did it.
static func cause_key(cause: Dictionary, family: String = "") -> String:
	var kind: String = str(cause.get("kind", ""))
	var id: String = str(cause.get("id", ""))
	match kind:
		"enemy":
			return "enemy_" + id if data().get("cause", {}).has("enemy_" + id) else "family_" + family
		"status":
			return "status_" + id
		"trap", "curio", "mission", "hazard", "ally", "colapso":
			return kind
	return "unknown"


static func _line(list: Array, pick: int, grave: Dictionary) -> String:
	return gendered(str((list[posmod(pick, list.size())] as Dictionary).get("text", "")), str(grave.get("sex", "m")))


## "Cans{ado|ada}" -> the first word for a man, the second for a woman.
static func gendered(s: String, sex: String) -> String:
	var re := RegEx.create_from_string("\\{([^{}|]*)\\|([^{}|]*)\\}")
	return re.sub(s, "$2" if sex == "f" else "$1", true)
