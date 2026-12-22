extends RefCounted

## Curses that change a rule (P9-51, doc 02 §8): the `curse` block of a cursed accessory in
## data/items.json. GameState.recompute_stats merges what a hero wears into hero["curse"]
## (never saved as truth: it is rebuilt from the equipment); the systems that own each rule
## ask here. Pure; no nodes. A new key goes in KEYS, `lines`, its hook, a test and
## CURSE_RULE_KEYS in tools/validate_data.py.

const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")

## Yes/no rules.
const FLAGS := ["no_guard", "no_support", "no_retreat", "pull_front"]
## Numbers (two curses add up).
const NUMBERS := ["extra_rations", "light_per_fight", "colones_per_fight", "party_stress", "heal_pct", "marked_turns"]


static func of(hero: Dictionary) -> Dictionary:
	var c = hero.get("curse", null)
	return c if c is Dictionary else {}


static func flag(hero: Dictionary, key: String) -> bool:
	return bool(of(hero).get(key, false))


static func num(hero: Dictionary, key: String) -> int:
	return int(of(hero).get(key, 0))


## The curses of the worn items together: flags are or-ed, numbers added.
static func merge(worn: Array) -> Dictionary:
	var out: Dictionary = {}
	for it in worn:
		var c = it.get("curse", null) if it is Dictionary else null
		if not c is Dictionary:
			continue
		for k in c:
			if FLAGS.has(str(k)):
				out[k] = bool(c[k]) or bool(out.get(k, false))
			elif NUMBERS.has(str(k)):
				out[k] = int(out.get(k, 0)) + int(c[k])
	return out


## Effects to add to hero["start_status"] (every fight starts with them).
static func start_statuses(curse: Dictionary) -> Array:
	var t: int = int(curse.get("marked_turns", 0))
	return [{"status": "fichado", "turns": t}] if t > 0 else []


## Gallo pinto this hero eats at a meal.
static func rations(hero: Dictionary) -> int:
	return 1 + maxi(num(hero, "extra_rations"), 0)


## PV a heal of `amount` really gives this hero (heal_pct; at least 1).
static func healed(hero: Dictionary, amount: int) -> int:
	var pct: int = num(hero, "heal_pct")
	return amount if pct == 0 or amount <= 0 else maxi(int(round(amount * (100 + pct) / 100.0)), 1)  # structural: percent


static func can_guard(hero: Dictionary) -> bool:
	return not flag(hero, "no_guard")


## A curse that only knows how to attack leaves every other skill out of reach.
static func blocks_skill(hero: Dictionary, skill: Dictionary) -> bool:
	return flag(hero, "no_support") and str(skill.get("kind", "")) != "attack"


## The living hero whose curse keeps the party in the fight ({} = the way out is open).
static func retreat_blocker(party: Array) -> Dictionary:
	for h in party:
		if h is Dictionary and not h.get("dead", false) and flag(h, "no_retreat"):
			return h
	return {}


## What this hero's curse takes when a fight starts: {logs, light, colones, front}. The
## stress goes on the companions here; the caller pays the Luz and the colones and moves
## the hero one position forward if `front`.
static func fight_start(hero: Dictionary, party: Array) -> Dictionary:
	var logs: PackedStringArray = PackedStringArray()
	var who: String = str(hero.get("name", "?"))
	var stress: int = num(hero, "party_stress")
	if stress > 0:
		logs.append(I18n.t("La maldición de %s inquieta a los demás: estrés +%d.") % [who, stress])
		for h in party:
			if h is Dictionary and not is_same(h, hero) and not h.get("dead", false):
				logs.append_array(StressSystemScript.add_stress(h, stress))
	var light: int = num(hero, "light_per_fight")
	if light > 0:
		logs.append(I18n.t("La maldición de %s se bebe la luz: -%d.") % [who, light])
	var colones: int = num(hero, "colones_per_fight")
	if colones > 0:
		logs.append(I18n.t("La maldición de %s cobra lo suyo: -%d ₡.") % [who, colones])
	var front: bool = flag(hero, "pull_front") and FormationScript.position_of(hero, party) > 1
	if front:
		logs.append(I18n.t("La maldición empuja a %s una posición adelante.") % who)
	return {"logs": logs, "light": light, "colones": colones, "front": front}


## What a curse does, one line per rule, for the item card and the hero card.
static func lines(curse: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if bool(curse.get("no_guard", false)):
		out.append(I18n.t("Maldición: no puede ponerse en guardia"))
	if bool(curse.get("no_support", false)):
		out.append(I18n.t("Maldición: en pelea solo puede usar habilidades de ataque"))
	if bool(curse.get("no_retreat", false)):
		out.append(I18n.t("Maldición: mientras viva, la cuadrilla no puede retirarse de una pelea"))
	if bool(curse.get("pull_front", false)):
		out.append(I18n.t("Maldición: empieza cada pelea una posición más adelante"))
	var n: int = int(curse.get("extra_rations", 0))
	if n > 0:
		out.append(I18n.t("Maldición: come por %d") % (n + 1))
	n = int(curse.get("light_per_fight", 0))
	if n > 0:
		out.append(I18n.t("Maldición: cada pelea empieza con Luz -%d") % n)
	n = int(curse.get("colones_per_fight", 0))
	if n > 0:
		out.append(I18n.t("Maldición: cada pelea cuesta %d ₡") % n)
	n = int(curse.get("party_stress", 0))
	if n > 0:
		out.append(I18n.t("Maldición: al empezar cada pelea, los demás ganan %d de estrés") % n)
	n = int(curse.get("heal_pct", 0))
	if n != 0:
		out.append(I18n.t("Maldición: en expedición, lo que lo cura le da %d%% menos PV") % -n)
	n = int(curse.get("marked_turns", 0))
	if n > 0:
		out.append(I18n.tn("Maldición: empieza cada pelea fichado (%d turno)", "Maldición: empieza cada pelea fichado (%d turnos)", n) % n)
	return out
