extends RefCounted

## Specializations (P9-31, doc 03 "Los caminos"): at `specializations.min_level` a hero picks
## one of the two paths of their class at the Casa Comunal, for good. A path changes one or two
## of the class's 7 skills (fields written over data/skills.json, before the rank bonus) and
## adds a small stat bonus; it never adds a skill. Data: data/specializations.json. `hero.spec`
## holds the path id ("" = none yet). Pure rules; GameState applies them.
##
## paths[]: {id, class (hero id), name, desc, bonus {stat: n}, status_resist {category: n},
##   skills {skill id: {field: value, …}}}. A field set to null is taken out of the skill.

const DATA_PATH := "res://data/specializations.json"
const BalanceScript := preload("res://scripts/domain/balance.gd")

static var _data: Dictionary = {}
static var _by_id: Dictionary = {}
static var _by_class: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "specializations")  # texts in the current language
				for p in _data.get("paths", []):
					var cls: String = str(p.get("class", ""))
					_by_id[str(p.get("id", ""))] = p
					_by_class[cls] = _by_class.get(cls, []) + [p]
	return _data


static func min_level() -> int:
	return BalanceScript.int_of("specializations.min_level")


## The paths of a class (hero id in data/heroes.json), in data order.
static func paths_for(hero_id: String) -> Array:
	data()
	return _by_class.get(hero_id, [])


static func path(id: String) -> Dictionary:
	data()
	return _by_id.get(id, {})


## The path this hero took ({} if none, or if it is not one of their class's).
static func of(hero: Dictionary) -> Dictionary:
	var p: Dictionary = path(str(hero.get("spec", "")))
	return p if str(p.get("class", "")) == str(hero.get("hero_id", "")) else {}


## True when the hero may choose now: seasoned enough and no path yet.
static func can_choose(hero: Dictionary) -> bool:
	return of(hero).is_empty() and not bool(hero.get("dead", false)) \
		and int(hero.get("resolve_level", 0)) >= min_level() and not paths_for(str(hero.get("hero_id", ""))).is_empty()


## "" when the hero can take path `id` now; otherwise why not (Spanish, for the UI).
static func block_reason(hero: Dictionary, id: String) -> String:
	if path(id).is_empty() or str(path(id).get("class", "")) != str(hero.get("hero_id", "")):
		return I18n.t("Ese camino no es de su oficio.")
	if not of(hero).is_empty():
		return I18n.t("Ya escogió su camino, y es para siempre.")
	if bool(hero.get("dead", false)):
		return I18n.t("Ya no está entre los vivos.")
	if int(hero.get("resolve_level", 0)) < min_level():
		return I18n.t("El camino se escoge con Resolución %d.") % min_level()
	return ""


## `skill` (as in data/skills.json) with a path's changes written over it. The skill itself
## when the path doesn't touch it.
static func changed(skill: Dictionary, p: Dictionary) -> Dictionary:
	var over = p.get("skills", {}).get(str(skill.get("id", "")), null)
	if not over is Dictionary:
		return skill
	var out: Dictionary = skill.duplicate(true)
	for k in over:
		if over[k] == null:
			out.erase(k)
		else:
			out[k] = over[k].duplicate(true) if (over[k] is Dictionary or over[k] is Array) else over[k]
	return out


## Ids of the skills a path changes.
static func skill_ids(p: Dictionary) -> Array:
	return p.get("skills", {}).keys()
