extends RefCounted

## Personal quests (P9-30, doc 03 "Las historias"): from `quests.min_level` a hero has a story of their
## class to tell. A card in town, one mission of its own (a mission type like those of data/missions.json,
## with the class's rooms), a choice at the end with two endings, and an accessory per ending that only that
## class can wear. Data: data/class_quests.json. Pure rules; scripts/state/quest_state.gd holds the state and
## runs them, scripts/ui/quest_card.gd shows them.
##
## Once per hero, not per campaign: two heroes of a class each live the story and each keep what they chose.
## `hero.quest` = {retry: first week it can be started (again), tries, ending: "" until it is told, owed: item
## still to be handed over, seen: the card was read, told: the week report announced it}. It lives and dies with
## the hero, so a death or a dismissal ends the story with nothing left to clean up.

const BalanceScript := preload("res://scripts/domain/balance.gd")
const EpitaphsScript := preload("res://scripts/domain/epitaphs.gd")
const DATA_PATH := "res://data/class_quests.json"
const TYPE_PREFIX := "historia_"
const OFFER_PREFIX := "historia:"

static var _quests: Dictionary = {}


## {class (hero id): quest}. The missions come out in the shape of data/missions.json types: a quest has one
## length, so its data writes plain numbers.
static func all() -> Dictionary:
	if _quests.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var d = I18n.keep(JSON.parse_string(f.get_as_text()), DATA_PATH, "class_quests") if f != null else null
		for q in (d.get("quests", []) if d is Dictionary else []):
			_quests[str(q["id"])] = q
			var m: Dictionary = q["mission"]
			var length: String = str(q["length"])
			m["id"] = TYPE_PREFIX + str(q["id"])
			for k in ["goal", "light_tax"]:
				if m.has(k):
					m[k] = {length: int(m[k])}
			for s in m["spots"]:
				s["count"] = {length: int(s["count"]) if s.has("count") else 1}  # structural: one room
			if m.has("chase"):
				m["chase"]["max"] = {length: int(m["chase"]["max"])}
			if m.has("prey"):
				for k in ["clues", "escort"]:
					m["prey"][k] = {length: int(m["prey"][k])}
	return _quests


static func of_class(hero_id: String) -> Dictionary:
	return all().get(hero_id, {})


## The mission type of a quest ("historia_<class>"), {} for any other id.
static func type_of(type_id: String) -> Dictionary:
	return of_class(type_id.trim_prefix(TYPE_PREFIX)).get("mission", {}) if type_id.begins_with(TYPE_PREFIX) else {}


static func min_level() -> int:
	return BalanceScript.int_of("quests.min_level")


# --- A hero's story ---------------------------------------------------------------------

## `hero.quest` as whole, checked data; a hero (or a save) from before the quests has a fresh one.
static func clean(raw, hero_id: String) -> Dictionary:
	var out: Dictionary = {"retry": 0, "tries": 0, "ending": "", "owed": "", "seen": false, "told": false}
	if not raw is Dictionary:
		return out
	for k in ["retry", "tries"]:
		out[k] = maxi(int(raw[k]), 0) if raw.has(k) else 0
	for k in ["seen", "told"]:
		out[k] = bool(raw.get(k, false))
	if not ending(hero_id, str(raw.get("ending", ""))).is_empty():
		out["ending"] = str(raw["ending"])
		if str(raw.get("owed", "")) == str(ending(hero_id, str(out["ending"]))["item"]):
			out["owed"] = str(raw["owed"])
	return out


## The hero's own state (created on first use).
static func state(hero: Dictionary) -> Dictionary:
	if not hero.get("quest", null) is Dictionary:
		hero["quest"] = clean(null, str(hero.get("hero_id", "")))
	return hero["quest"]


## Has something to tell: seasoned enough, alive, and the story has no ending yet.
static func has_story(hero: Dictionary) -> bool:
	return not of_class(str(hero.get("hero_id", ""))).is_empty() and not bool(hero.get("dead", false)) \
		and int(hero.get("resolve_level", 0)) >= min_level() and str(state(hero)["ending"]) == ""


## Weeks left before the hero tries again (0 = now).
static func wait(hero: Dictionary, week: int) -> int:
	return maxi(int(state(hero)["retry"]) - week, 0)


static func is_told(hero: Dictionary) -> bool:
	return str(state(hero)["ending"]) != ""


static func ending(hero_id: String, id: String) -> Dictionary:
	return of_class(hero_id).get("endings", {}).get(id, {})


# --- Its mission ------------------------------------------------------------------------

## The hero's offer, as GameState.start_offer takes it. `hero` is the uid of who the story is about.
static func offer(hero: Dictionary) -> Dictionary:
	var q: Dictionary = of_class(str(hero.get("hero_id", "")))
	return {} if q.is_empty() else {"id": OFFER_PREFIX + str(int(hero.get("uid", 0))), "type": TYPE_PREFIX + str(q["id"]), "length": str(q["length"]),
		"region": str(q["region"]), "pick": 0, "reward_item": "", "hero": int(hero.get("uid", 0))}


## uid of the hero an offer id is about, 0 when it is not a quest's.
static func offer_uid(id: String) -> int:
	return int(id.trim_prefix(OFFER_PREFIX)) if id.begins_with(OFFER_PREFIX) else 0


## Room choices that depend on what was chosen before: `if_took` / `if_not` name another option of the quest.
static func option_open(o: Dictionary, tally: Dictionary) -> bool:
	return (not o.has("if_took") or tally.has(str(o["if_took"]))) and (not o.has("if_not") or not tally.has(str(o["if_not"])))


## Every text of `v` (a string, or a tree of them) with the hero's name in it. "{he|she}" is the
## word for a man or a woman, as in the epitaphs: the Spanish needs none, a translation may.
static func fill(v: Variant, hero_name: String, sex: String = "m") -> Variant:
	if v is String:
		return EpitaphsScript.gendered(v, sex).replace("{name}", hero_name) if v.contains("{") else v
	if v is Dictionary:
		var d: Dictionary = {}
		for k in v:
			d[k] = fill(v[k], hero_name, sex)
		return d
	if v is Array:
		return v.map(func(x): return fill(x, hero_name, sex))
	return v
