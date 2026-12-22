extends RefCounted

## Class combos (P9-20, doc 01 §2.6): one hero's skill leaves an opening (a status) on an
## enemy, and a companion's skill makes the most of it. Pure rules, no nodes.
## Data: data/combos.json [{id, name, text, opening, skill, effect}].
## State on the enemy: `_openings` {status: [uids of the heroes who left it]}. Using a combo
## spends the opening, not the status: it takes a new application to open again.

const DATA_PATH := "res://data/combos.json"
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "combos")
	return _data


static func all() -> Array:
	return data().get("combos", [])


## The combos a skill finishes.
static func for_skill(skill_id: String) -> Array:
	return all().filter(func(c): return str(c.get("skill", "")) == skill_id)


## Statuses some combo starts from.
static func opening_ids() -> Array:
	var out: Array = []
	for c in all():
		if not out.has(str(c["opening"])):
			out.append(str(c["opening"]))
	return out


## Remember that hero `uid` just left `status` on `enemy`. `fresh`: the enemy didn't have it
## before, so older openings of that status are gone.
static func note_opening(enemy: Dictionary, status: String, uid: int, fresh: bool) -> void:
	if not opening_ids().has(status) or not StatusEffectsScript.has(enemy, status):
		return
	if not enemy.get("_openings", null) is Dictionary:
		enemy["_openings"] = {}
	var who: Array = [] if fresh else enemy["_openings"].get(status, [])
	if not who.has(uid):
		who.append(uid)
	enemy["_openings"][status] = who


## The combo `skill` would do on `enemy` in this hero's hands now ({} if none is open).
static func ready(hero: Dictionary, skill: Dictionary, enemy: Dictionary) -> Dictionary:
	var open = enemy.get("_openings", null)
	if not open is Dictionary or bool(enemy.get("dead", false)):
		return {}
	for c in for_skill(str(skill.get("id", ""))):
		var st: String = str(c["opening"])
		if StatusEffectsScript.has(enemy, st) and (open.get(st, []) as Array).any(func(u): return int(u) != int(hero.get("uid", -1))):
			return c
	return {}


## Enemies of `targets` this skill has a combo ready on.
static func ready_targets(hero: Dictionary, skill: Dictionary, targets: Array) -> Array:
	return targets.filter(func(e): return not ready(hero, skill, e).is_empty())


## "¡Combo listo! Corriente con Sal contra Sirviente A, B" for the skill's button ("" none).
static func ready_note(hero: Dictionary, skill: Dictionary, targets: Array) -> String:
	var foes: Array = ready_targets(hero, skill, targets)
	if foes.is_empty():
		return ""
	return I18n.t("¡Combo listo! «%s» contra %s.") % [ready(hero, skill, foes[0]).get("name", "?"), ", ".join(foes.map(func(e): return str(e.get("name", "?"))))]


static func spend(enemy: Dictionary, combo: Dictionary) -> void:
	(enemy.get("_openings", {}) as Dictionary).erase(str(combo.get("opening", "")))


static func clear(enemy: Dictionary) -> void:
	enemy.erase("_openings")


## Whether a companion of the hero who left it could use `status` on this enemy with a
## skill they brought.
static func waiting(enemy: Dictionary, status: String, party: Array) -> bool:
	var who: Array = (enemy.get("_openings", {}) as Dictionary).get(status, [])
	if who.is_empty():
		return false
	var finishers: Array = all().filter(func(c): return str(c["opening"]) == status).map(func(c): return str(c["skill"]))
	return party.any(func(h): return not bool(h.get("dead", false)) and (h.get("skill_ids", []) as Array).any(func(s): return finishers.has(str(s))) \
		and who.any(func(u): return int(u) != int(h.get("uid", -1))))


## Damage with the combo's bonus.
static func boosted(dmg: int, combo: Dictionary) -> int:
	var pct: int = effect(combo, "dmg_pct")
	return dmg if pct == 0 else maxi(int(round(dmg * (1.0 + pct / 100.0))), 1)  # structural: percent


## The living hero with the smallest share of PV ({} when nobody is hurt).
static func worst_hurt(party: Array) -> Dictionary:
	var best: Dictionary = {}
	for h in party:
		if bool(h.get("dead", false)) or int(h.get("hp", 0)) >= int(h.get("hp_max", 1)):
			continue
		if best.is_empty() or float(h["hp"]) / float(h["hp_max"]) < float(best["hp"]) / float(best["hp_max"]):
			best = h
	return best


static func effect(combo: Dictionary, key: String) -> int:
	return int((combo.get("effect", {}) as Dictionary).get(key, 0))


## "+30% de daño, estrés -2 a la cuadrilla" for tooltips, the log and the Glosario.
static func effect_text(combo: Dictionary) -> String:
	var fx: Dictionary = combo.get("effect", {})
	var out: PackedStringArray = PackedStringArray()
	if fx.has("dmg_pct"):
		out.append(I18n.t("+%d%% de daño") % int(fx["dmg_pct"]))
	if fx.has("crit"):
		out.append(I18n.t("+%d%% de crítico") % int(fx["crit"]))
	if fx.has("heal_min"):
		out.append(I18n.t("cura %d–%d PV al más golpeado") % [int(fx["heal_min"]), int(fx["heal_max"])])
	if fx.has("party_relief"):
		out.append(I18n.t("alivia %d de estrés a la cuadrilla") % int(fx["party_relief"]))
	var ap = fx.get("applies", null)
	if ap is Dictionary:
		out.append(I18n.t("%d%% de dejarlo %s") % [int(round(float(ap.get("chance", 1.0)) * 100.0)), StatusEffectsScript.display_name(str(ap["status"])).to_lower()])
	return ", ".join(out)


## One line per combo of a skill, for its tooltip.
static func skill_lines(skill_id: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for c in for_skill(skill_id):
		out.append(I18n.t("Combo «%s», si otro héroe lo dejó %s: %s") % [c.get("name", "?"), StatusEffectsScript.display_name(str(c["opening"])), effect_text(c)])
	return out


## The statuses of a skill (rank data) that open a combo.
static func openings_of(skill: Dictionary) -> Array:
	var aps = skill.get("applies", null)
	var ids: Array = opening_ids()
	return (aps if aps is Array else [aps]).filter(func(a): return a is Dictionary and ids.has(str(a.get("status", "")))).map(func(a): return str(a["status"]))


## The Glosario's list: "Corriente con Sal — Corrientazo contra un Salado: +30% de daño".
static func glossary_lines(skill_name: Callable) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for c in all():
		out.append(I18n.t("%s — %s contra un %s: %s") % [c.get("name", "?"), skill_name.call(str(c["skill"])), StatusEffectsScript.display_name(str(c["opening"])), effect_text(c)])
	return out
