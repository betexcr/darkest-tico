extends RefCounted

## Bestiario (P9-60): what the hacienda knows of each enemy. Pure functions on
## GameState.records.bestiary: {enemy id: {seen, killed, skills: [ids], phases: [indexes],
## regions: [ids], tier: ""|veterano|campeon}}. Counts are per enemy, not per fight; mirror
## images don't count, and one that flees was seen, not killed. The combat controller reports
## through GameState.bestiary_note. How much a page shows: data/bestiary.json `reveal`.

const BossTiersScript := preload("res://scripts/domain/boss_tiers.gd")
const DATA_PATH := "res://data/bestiary.json"
## Parts of a page that open with kills, in the order of `reveal`.
const PARTS := ["elements", "lore", "drops"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = I18n.keep(parsed if parsed is Dictionary else {}, DATA_PATH, "bestiary")
	return _data


## `what`: seen | killed | settled | heard | skill (detail = its id) | phase (detail = its index in the enemy's phases).
static func note(rec: Dictionary, what: String, enemy: Dictionary, detail: Variant = null, region: String = "") -> void:
	var id: String = str(enemy.get("id", ""))
	if id == "" or bool(enemy.get("illusion", false)):
		return
	var all: Dictionary = rec["bestiary"]
	if not all.has(id):
		all[id] = {"seen": 0, "killed": 0, "skills": [], "phases": [], "regions": [], "tier": ""}
	var row: Dictionary = all[id]
	match what:
		"seen", "killed":
			row[what] = int(row.get(what, 0)) + 1
			if region != "":
				_add_once(row, "regions", region)
			if what == "seen":
				_note_tier(row, enemy)
		"heard":  # P10: it told the party what it wants
			row["heard"] = true
		"settled":  # P10: gone in peace; for the page it counts like a kill
			row["killed"] = int(row.get("killed", 0)) + 1
			row["settled"] = int(row.get("settled", 0)) + 1
		"skill":
			_add_once(row, "skills", str(detail))
		"phase":
			_add_once(row, "phases", int(detail))


static func _add_once(row: Dictionary, key: String, v: Variant) -> void:
	if not row.get(key, null) is Array:
		row[key] = []
	if not (row[key] as Array).has(v):
		row[key].append(v)


## The hardest variant met (P6-06): the page shows that one's skills and phases.
static func _note_tier(row: Dictionary, enemy: Dictionary) -> void:
	var tier: String = str(enemy.get("tier_id", ""))
	if BossTiersScript.ORDER.find(tier) > BossTiersScript.ORDER.find(str(row.get("tier", ""))):
		row["tier"] = tier


static func row(rec: Dictionary, id: String) -> Dictionary:
	var r = (rec.get("bestiary", {}) as Dictionary).get(id, {})
	return r if r is Dictionary else {}


static func seen(rec: Dictionary, id: String) -> bool:
	return not row(rec, id).is_empty()


static func killed(rec: Dictionary, id: String) -> int:
	return int(row(rec, id).get("killed", 0))


static func is_rare(id: String) -> bool:
	return (data().get("rare", []) as Array).has(id)


## Kills it takes to open `part` (elements | lore | drops) of this enemy's page.
static func needed(id: String, part: String) -> int:
	var reveal: Dictionary = data().get("reveal", {}).get("rare" if is_rare(id) else "normal", {})
	return maxi(int(reveal.get(part, 1)), 1)


static func shows(rec: Dictionary, id: String, part: String) -> bool:
	if part == "lore" and bool(row(rec, id).get("heard", false)):
		return true
	return killed(rec, id) >= needed(id, part)


## Everything known: every part open, and every skill and phase seen.
static func complete(rec: Dictionary, enemy: Dictionary) -> bool:
	var id: String = str(enemy.get("id", ""))
	return PARTS.all(func(p): return shows(rec, id, p)) \
		and skills(rec, enemy).all(func(s): return bool(s["known"])) and phases(rec, enemy).all(func(p): return bool(p["known"]))


## "" for an enemy whose text is missing (the page says so).
static func lore(id: String) -> String:
	var l = data().get("lore", {}).get(id, {})
	return str(l.get("text", "")) if l is Dictionary else ""


## Every skill of the variant met: [{skill, known}].
static func skills(rec: Dictionary, enemy: Dictionary) -> Array:
	var known: Array = row(rec, str(enemy.get("id", ""))).get("skills", [])
	return (_variant(rec, enemy).get("skills", []) as Array).map(func(s): return {"skill": s, "known": known.has(str(s.get("id", "")))})


## Every phase that says something: [{text, at, known}].
static func phases(rec: Dictionary, enemy: Dictionary) -> Array:
	var known: Array = row(rec, str(enemy.get("id", ""))).get("phases", [])
	var out: Array = []
	var list = _variant(rec, enemy).get("phases", [])
	for k in (list as Array).size() if list is Array else 0:
		if str(list[k].get("text", "")) != "":
			out.append({"text": str(list[k]["text"]), "at": int(list[k].get("at_hp_pct", 0)), "known": known.has(k)})
	return out


static func _variant(rec: Dictionary, enemy: Dictionary) -> Dictionary:
	return BossTiersScript.apply(enemy, str(row(rec, str(enemy.get("id", ""))).get("tier", "")))
