extends RefCounted

## Camping (Fogata de Trocha): meal -> respite (camp skills) -> night ambush roll.
## Data: data/camp_skills.json. Spec: docs/01 §4.4, doc 07 §6.
## Camp buffs live on hero["camp_buffs"] = [{source, name, mods, fights}] and are read by
## StatusEffects.stat(); they count down once per fight (tick_fight) and end with the mission.

const CurseRulesScript := preload("res://scripts/domain/curse_rules.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")

const DATA_PATH := "res://data/camp_skills.json"
const BalanceScript := preload("res://scripts/domain/balance.gd")
const LightSystemScript := preload("res://scripts/domain/light_system.gd")

static var _data: Dictionary = {}
static var _by_id: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "camping_system")  # P7-05b: texts in the current language
				for sk in _data.get("skills", []):
					if sk is Dictionary:
						_by_id[str(sk.get("id", ""))] = sk
	return _data


static func skill(id: String) -> Dictionary:
	data()
	return _by_id.get(id, {})


static func respite_points() -> int:
	return int(BalanceScript.req(data(), "respite_points", "camp_skills.json"))


static func meals() -> Array:
	return data().get("meals", [])


static func living(party: Array) -> Array:
	return party.filter(func(h): return h is Dictionary and not h.get("dead", false))


# --- Meal ---------------------------------------------------------------------------

## Food listed is for 4 heroes; it shrinks with fewer living heroes (rounded up).
static func meal_cost(meal: Dictionary, party: Array) -> int:
	return int(ceil(float(meal.get("food", 0)) * float(travel_meal_cost(party)) / 4.0))  # structural: meal food is written for a party of 4


static func meal_summary(meal: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var hp: int = int(meal.get("heal_pct", 0))
	if hp != 0:
		parts.append(I18n.t("%+d%% PV") % hp)
	var st: int = int(meal.get("stress", 0))
	if st != 0:
		parts.append(I18n.t("%+d estrés") % st)
	return ", ".join(parts) if not parts.is_empty() else I18n.t("sin efecto")


static func apply_meal(meal: Dictionary, party: Array) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	for h in living(party):
		heal_pct(h, int(meal.get("heal_pct", 0)))
		if int(meal.get("stress", 0)) != 0:
			logs.append_array(StressSystemScript.add_stress(h, int(meal["stress"])))
	return logs


## +pct of max PV (at least 1); negative hurts but hunger never kills or knocks to Al Borde.
static func heal_pct(hero: Dictionary, pct: int) -> int:
	if pct == 0 or hero.get("dead", false):
		return 0
	var hm: int = int(hero.get("hp_max", 1))
	var before: int = int(hero.get("hp", 0))
	if pct > 0:
		hero["hp"] = mini(before + CurseRulesScript.healed(hero, maxi(int(round(hm * pct / 100.0)), 1)), hm)
		if bool(hero.get("al_borde", false)):
			hero["al_borde"] = false
			hero["convaleciente"] = true
	else:
		hero["hp"] = maxi(before - int(round(hm * -pct / 100.0)), mini(before, 1))
	return int(hero["hp"]) - before


# --- Travel hunger (P1-18) -------------------------------------------------------------

## Food a travel meal needs: one gallo pinto per living hero (more for a cursed eater, P9-51).
static func travel_meal_cost(party: Array) -> int:
	var n: int = 0
	for h in living(party):
		n += CurseRulesScript.rations(h)
	return n


## Who eats when `fed` gallo pinto are shared: the lowest share of PV first; a hero whose
## portion no longer fits goes hungry and the food passes to the next one.
static func _hunger_order(party: Array, fed: int) -> Dictionary:
	var alive: Array = living(party)
	alive.sort_custom(func(a, b): return float(a["hp"]) / maxf(float(a["hp_max"]), 1.0) < float(b["hp"]) / maxf(float(b["hp_max"]), 1.0))
	var hungry: Array = []
	var left: int = fed
	for h in alive:
		var need: int = CurseRulesScript.rations(h)
		if need <= left:
			left -= need
		else:
			hungry.append(h)
	return {"hungry": hungry, "used": fed - left}


## Gallo pinto really eaten out of `fed`.
static func travel_rations_eaten(party: Array, fed: int) -> int:
	return int(_hunger_order(party, fed)["used"])


## A hunger stop: `fed` gallo pinto go to the heroes with the lowest share of PV; everyone else
## goes hungry (balance.json "hunger": −hp_pct of max PV, never below 1, and +stress).
static func travel_meal(party: Array, fed: int) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	for h in _hunger_order(party, fed)["hungry"]:
		var lost: int = -heal_pct(h, -BalanceScript.int_of("hunger.hp_pct"))
		logs.append(I18n.t("%s pasa hambre: -%d PV.") % [h.get("name", "?"), lost])
		logs.append_array(StressSystemScript.add_stress(h, BalanceScript.int_of("hunger.stress")))
		logs.append(I18n.t("%s: estrés +%d (hambre).") % [h.get("name", "?"), BalanceScript.int_of("hunger.stress")])
	return logs


# --- Respite (camp skills) ------------------------------------------------------------

## The shared camp skills a hero always brings (heroes.json camp_skill_ids, classes "*").
## Older saves also listed class skills there; those now come from the class pool.
static func shared_skills(hero: Dictionary) -> Array:
	var out: Array = []
	for sid in hero.get("camp_skill_ids", []):
		var sk: Dictionary = skill(str(sid))
		if not sk.is_empty() and "*" in sk.get("classes", []):
			out.append(sk)
	return out


## Every camp skill of the hero's class (6 per class); a few are drawn at each fogata.
static func class_pool(hero: Dictionary) -> Array:
	data()
	var cid: String = str(hero.get("class_id", ""))
	return data().get("skills", []).filter(func(sk): return sk is Dictionary and cid in sk.get("classes", []))


## How many class skills each hero gets at a fogata (camp_skills.json).
static func class_skills_per_camp() -> int:
	return int(BalanceScript.req(data(), "class_skills_per_camp", "camp_skills.json"))


## Everything the hero could bring to a fogata: shared skills, then the whole class pool.
static func hero_skills(hero: Dictionary) -> Array:
	return shared_skills(hero) + class_pool(hero)


# --- Guardabosques (P3-13): which class skills a hero knows, and the fixed one ------------

## Class skills a new hero knows (owner 2026-11-19: 3 of the 6, at random); the
## Guardabosques teaches the rest.
static func starting_known(class_id: String) -> Array:
	var pool: Array = class_pool({"class_id": class_id}).map(func(sk): return str(sk["id"]))
	Dice.shuffle(pool)
	return pool.slice(0, BalanceScript.int_of("camp.known_at_hire"))


## Ids of the class skills this hero knows. A hero without the field (an old save) knows
## the whole class pool.
static func known_ids(hero: Dictionary) -> Array:
	var pool: Array = class_pool(hero).map(func(sk): return str(sk["id"]))
	if not hero.get("camp_known") is Array:
		return pool
	return pool.filter(func(sid): return (hero["camp_known"] as Array).has(sid))


static func knows(hero: Dictionary, sid: String) -> bool:
	return known_ids(hero).has(sid)


## The fixed class skill (comes up at every fogata), "" for none.
static func fixed_id(hero: Dictionary) -> String:
	var f: String = str(hero.get("camp_fixed", ""))
	return f if knows(hero, f) else ""


## The skills this hero has tonight: their shared skills, the fixed class skill if any, and
## known class skills drawn at random up to class_skills_per_camp (owner 2026-11-19: a new
## draw at every fogata). `extra`: more class skills (Guía de Supervivencia, P3-21). Returns ids.
static func deal_hand(hero: Dictionary, extra: int = 0) -> Array:
	var ids: Array = shared_skills(hero).map(func(sk): return str(sk["id"]))
	var want: int = class_skills_per_camp() + extra
	var fixed: String = fixed_id(hero)
	if fixed != "":
		ids.append(fixed)
		want -= 1
	var pool: Array = known_ids(hero).filter(func(sid): return sid != fixed)
	Dice.shuffle(pool)
	ids.append_array(pool.slice(0, maxi(want, 0)))
	return ids


## A dealt hand (ids) back to skill dictionaries.
static func hand_skills(ids: Array) -> Array:
	return ids.map(func(sid): return skill(str(sid))).filter(func(sk): return not sk.is_empty())


static func _use_key(user: Dictionary, sk: Dictionary) -> String:
	return "%d:%s" % [int(user.get("uid", 0)), str(sk.get("id", ""))]


## Each hero may use each of their camp skills once per camp.
static func can_use(user: Dictionary, sk: Dictionary, party: Array, respite_left: int, used: Array) -> bool:
	if user.get("dead", false) or used.has(_use_key(user, sk)):
		return false
	if int(sk.get("cost", 0)) > respite_left:
		return false
	if str(sk.get("target", "self")) in ["ally", "others"]:
		return living(party).size() > 1
	return true


static func mark_used(user: Dictionary, sk: Dictionary, used: Array) -> void:
	used.append(_use_key(user, sk))


static func targets(user: Dictionary, sk: Dictionary, party: Array, ally: Dictionary = {}) -> Array:
	match str(sk.get("target", "self")):
		"ally":
			return [ally] if not ally.is_empty() and not is_same(ally, user) else []
		"others":
			return living(party).filter(func(h): return not is_same(h, user))
		"party":
			return living(party)
	return [user]


## Applies a camp skill. Returns {"logs": PackedStringArray, "prevent_ambush": bool}.
static func use_skill(user: Dictionary, sk: Dictionary, party: Array, ally: Dictionary = {}) -> Dictionary:
	var logs: PackedStringArray = PackedStringArray()
	logs.append(I18n.t("%s usa %s.") % [user.get("name", "?"), sk.get("name", "?")])
	for t in targets(user, sk, party, ally):
		# Paranoia (doc 01 §3.3): may refuse a companion's care.
		if not is_same(t, user) and StressSystemScript.refuses_support(t):
			logs.append(I18n.t("  %s (paranoia) no se deja ayudar.") % t.get("name", "?"))
			continue
		logs.append_array(_apply_effects(t, sk.get("effects", {}), sk))
	var se = sk.get("self_effects", {})
	if se is Dictionary and not se.is_empty():
		logs.append_array(_apply_effects(user, se, sk))
	return {"logs": logs, "prevent_ambush": bool(sk.get("prevent_ambush", false))}


static func _apply_effects(hero: Dictionary, eff: Dictionary, sk: Dictionary) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	var who: String = str(hero.get("name", "?"))
	if eff.has("heal_pct"):
		logs.append(I18n.t("  %s %+d PV.") % [who, heal_pct(hero, int(eff["heal_pct"]))])
	for st in eff.get("cure", []):
		if str(st) == "all_negative":
			var gone: PackedStringArray = StatusEffectsScript.remove_all_negative(hero)
			if not gone.is_empty():
				logs.append(I18n.t("  %s queda limpio: %s.") % [who, ", ".join(gone)])
		elif StatusEffectsScript.remove(hero, str(st)):
			logs.append(I18n.t("  %s ya no está %s.") % [who, StatusEffectsScript.display_name(str(st)).to_lower()])
	if eff.has("stress"):
		logs.append(I18n.t("  %s %+d estrés.") % [who, int(eff["stress"])])
		logs.append_array(StressSystemScript.add_stress(hero, int(eff["stress"])))
	var b = eff.get("buff", null)
	if b is Dictionary:
		add_buff(hero, str(sk.get("id", "")), str(sk.get("name", "")), b.get("mods", {}), int(BalanceScript.req(b, "fights", "camp_skills.json buff")))
		logs.append(I18n.t("  %s: %s por %d peleas.") % [who, mods_text(b.get("mods", {})), int(BalanceScript.req(b, "fights", "camp_skills.json buff"))])
	return logs


# --- Camp buffs -------------------------------------------------------------------------

## `from`: where it came from, shown on the hero card ("fogata", "lugar extraño", "trampa"…).
static func add_buff(hero: Dictionary, source: String, name: String, mods: Dictionary, fights: int, from: String = "fogata") -> void:
	if not hero.get("camp_buffs", null) is Array:
		hero["camp_buffs"] = []
	hero["camp_buffs"].append({"source": source, "from": from, "name": name, "mods": mods.duplicate(), "fights": fights})


## A curse rather than a blessing: the mods hurt more than they help (stress_pct counts
## the other way round: more stress taken is bad).
static func is_debuff(mods: Dictionary) -> bool:
	var score: int = 0
	for k in mods:
		score += -int(mods[k]) if str(k) == "stress_pct" else int(mods[k])
	return score < 0


## One fight is over: every camp buff loses a fight; spent ones are removed.
static func tick_fight(hero: Dictionary) -> void:
	var kept: Array = []
	for b in hero.get("camp_buffs", []):
		if b is Dictionary and int(b.get("fights", 0)) > 1:
			var nb: Dictionary = b.duplicate(true)
			nb["fights"] = int(b["fights"]) - 1
			kept.append(nb)
	hero["camp_buffs"] = kept


const MOD_LABELS := {  # i18n (translated where shown)
	"accuracy": "precisión", "dodge": "esquiva", "speed": "velocidad", "crit": "crítico",
	"prot": "% protección", "dmg_pct": "% daño", "stress_pct": "% estrés recibido",
	"trap_pct": "% desarmar trampas", "loot_pct": "% botín", "scout_pct": "% explorar salas",
}


static func mods_text(mods: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for k in mods:
		parts.append("%+d %s" % [int(mods[k]), I18n.t(str(MOD_LABELS.get(str(k), str(k))))])
	return I18n.percents(", ".join(parts))


# --- Night ambush -------------------------------------------------------------------------

## Chance in % (doc 07 §6): base, + low_light_pct in low light (Luz tier Penumbra or
## darker), + exhausted_pct when the living party's average stress reaches exhausted_stress;
## 0 if a camp skill keeps watch.
## `region_bonus`: extra points from the region's camp hazards (P6-02).
static func ambush_chance(light: int, prevented: bool, party: Array = [], region_bonus: int = 0) -> int:
	if prevented:
		return 0
	var a: Dictionary = data().get("ambush", {})
	var c: int = int(BalanceScript.req(a, "base_pct", "camp_skills.json ambush"))
	if LightSystemScript.is_low(light):
		c += int(BalanceScript.req(a, "low_light_pct", "camp_skills.json ambush"))
	var alive: Array = living(party)
	if not alive.is_empty():
		var total: int = 0
		for h in alive:
			total += int(h.get("stress", 0))
		if total >= int(BalanceScript.req(a, "exhausted_stress", "camp_skills.json ambush")) * alive.size():
			c += int(BalanceScript.req(a, "exhausted_pct", "camp_skills.json ambush"))
	return c + region_bonus
