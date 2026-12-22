extends RefCounted

## Announced attacks (P9-21, doc 05 §2.9): bosses and elites prepare their strongest special
## one turn ahead. Pure rules, no nodes; the combat controller calls them.
## Data: `telegraph` on an enemy in data/enemies.json: {skill, text, power_pct?} (a boss tier
## may override keys). `power_pct` defaults to balance.json telegraph.power_pct.
## State on the enemy dictionary while a fight lasts:
##   _announces: it is a boss or the elite of the room (ordinary enemies never announce)
##   _prepared: {skill, target_uid (-1 = whole party), target_name} for its next turn
##
## The announced skill comes out as often as before: at the end of its turn the enemy rolls
## its next skill, and only that roll can pick the announced one (the turn's own roll skips it).

const BalanceScript := preload("res://scripts/domain/balance.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")


## Marks who announces in this fight: every enemy with a `telegraph` in a boss room, only the
## elite itself (the one with the most PV) in an elite room, nobody in an ordinary fight.
static func arm(enemies: Array, is_elite: bool, is_boss: bool) -> void:
	var lead: Dictionary = {}
	for e in enemies:
		e.erase("_prepared")
		e["_announces"] = is_boss and not skill_of(e).is_empty()
		if not is_boss and is_elite and not skill_of(e).is_empty() and (lead.is_empty() or int(e.get("hp_max", 0)) > int(lead.get("hp_max", 0))):
			lead = e
	if not lead.is_empty():
		lead["_announces"] = true


## The enemy's own announced skill ({} without one).
static func skill_of(enemy: Dictionary) -> Dictionary:
	var spec = enemy.get("telegraph", null)
	if not spec is Dictionary:
		return {}
	for s in enemy.get("skills", []):
		if str(s.get("id", "")) == str(spec.get("skill", "")):
			return s
	return {}


## Id of the skill this enemy only uses announced ("" for one that doesn't announce).
static func reserved_id(enemy: Dictionary) -> String:
	return str(skill_of(enemy).get("id", "")) if bool(enemy.get("_announces", false)) else ""


## `target`: the hero it is aimed at ({} = the whole party).
static func prepare(enemy: Dictionary, skill: Dictionary, target: Dictionary = {}) -> void:
	enemy["_prepared"] = {"skill": skill, "target_uid": int(target.get("uid", -1)), "target_name": str(target.get("name", ""))}


static func prepared(enemy: Dictionary) -> Dictionary:
	var p = enemy.get("_prepared", null)
	return p if p is Dictionary and not bool(enemy.get("dead", false)) else {}


static func clear(enemy: Dictionary) -> void:
	enemy.erase("_prepared")


static func is_party_wide(prep: Dictionary) -> bool:
	return str(prep.get("skill", {}).get("target", "single")) == "party"


## Extra damage of the announced attack, in %.
static func power_pct(enemy: Dictionary) -> int:
	var spec = enemy.get("telegraph", null)
	if spec is Dictionary and spec.has("power_pct"):
		return int(spec["power_pct"])
	return BalanceScript.int_of("telegraph.power_pct")


## What a hero on guard takes from an announced attack (damage or stress, even if magical).
static func guarded(amount: int) -> int:
	return int(ceil(amount * BalanceScript.num("combat.guard_mult"))) if amount > 0 else amount


## Whether the aimed attack still finds its hero: {hero, whiff}. A dead target frees the
## aim ({hero: {}, whiff: false}: pick again); one who left the skill's reach or hid makes it miss.
static func resolve_target(prep: Dictionary, party: Array) -> Dictionary:
	var uid: int = int(prep.get("target_uid", -1))
	for h in FormationScript.living(party):
		if int(h.get("uid", -1)) != uid:
			continue
		var reach: Array = FormationScript.at_positions(party, FormationScript.target_ranks(prep["skill"]))
		var there: bool = reach.any(func(x): return is_same(x, h))
		var hidden: bool = StatusEffectsScript.has(h, "agazapado") and FormationScript.living(party).size() > 1
		return {"hero": h if there and not hidden else {}, "whiff": not there or hidden}
	return {"hero": {}, "whiff": false}


## The round's queue with every aimed enemy placed after the hero it aims at, so that hero
## always gets a turn to answer. Blows on the whole party keep their initiative.
static func order_queue(entries: Array) -> Array:
	var out: Array = entries.duplicate()
	for x in entries:
		if str(x["kind"]) != "enemy" or is_party_wide(prepared(x["actor"])):
			continue
		var uid: int = int(prepared(x["actor"]).get("target_uid", -1))
		var from: int = out.find_custom(func(y): return is_same(y, x))
		var aim: int = out.find_custom(func(y): return str(y["kind"]) == "hero" and int(y["actor"].get("uid", -2)) == uid)  # structural: no uid
		if uid >= 0 and aim > from:
			out.remove_at(from)
			out.insert(aim, x)
	return out


## Rough damage of a prepared attack on one hero (the sim policy uses it).
static func expected_damage(enemy: Dictionary) -> float:
	var p: Dictionary = prepared(enemy)
	if p.is_empty():
		return 0.0
	var d: Array = p["skill"].get("damage", [0, 0])  # structural: no damage
	return (float(d[0]) + float(d[1])) / 2.0 * float(enemy.get("dmg_mult", 1.0)) * (1.0 + power_pct(enemy) / 100.0)


## Tooltip of the "¡!" badge and the enemy panel: title + body lines.
static func title(prep: Dictionary) -> String:
	return I18n.t("Viene: %s") % str(prep.get("skill", {}).get("name", "?"))


static func lines(enemy: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var p: Dictionary = prepared(enemy)
	if p.is_empty():
		return out
	if is_party_wide(p):
		out.append(I18n.t("Le cae a toda la cuadrilla en su próximo turno (+%d%% de daño).") % power_pct(enemy))
	else:
		out.append(I18n.t("Va para %s en su próximo turno (+%d%% de daño); %s siempre juega antes.") % [p.get("target_name", "?"), power_pct(enemy), p.get("target_name", "?")])
	out.append(I18n.t("Guardia: mitad de daño y de estrés, aunque sea magia."))
	if not is_party_wide(p):
		var ranks: Array = FormationScript.target_ranks(p["skill"])
		if ranks.size() < FormationScript.ALL.size():
			out.append(I18n.t("Moverse: solo alcanza la posición %s; si %s sale de ahí, falla.") % [FormationScript.ranks_text(ranks), p.get("target_name", "?")])
	out.append(I18n.t("Atarantarlo o tumbarlo lo cancela."))
	return out
