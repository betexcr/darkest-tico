extends RefCounted

## Bonds between heroes (P9-11c, doc 01 §3.5): two heroes who fight and camp together may
## become *compadres* or start a *pleito*. Pure rules on `bonds`, a dictionary GameState owns
## and saves: pair key "uidA:uidB" (the smaller uid first) -> kind. Numbers: balance.json
## "bonds". In a fight each bond changes a few stats while both stand (`arm`, read by
## StatusEffects.stat); a compadre's death hurts (`mourn`).
##   var made: Dictionary = BondsScript.form(GameState.bonds, GameState.party, "fight")
##   # {} or {a, b, kind, line}

const BalanceScript := preload("res://scripts/domain/balance.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const HubActivitiesScript := preload("res://scripts/domain/hub_activities.gd")

const COMPADRES := "compadres"
const PLEITO := "pleito"
const KINDS := [COMPADRES, PLEITO]
## Stats a bond may change (balance.json bonds.<kind>_<stat>).
const STATS := ["accuracy", "dodge", "stress_pct"]


# --- Pairs --------------------------------------------------------------------------------

static func uid_of(hero: Dictionary) -> int:
	return int(hero.get("uid", 0))


static func key(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


## The bond between two heroes: COMPADRES, PLEITO or "".
static func between(bonds: Dictionary, a: Dictionary, b: Dictionary) -> String:
	return str(bonds.get(key(uid_of(a), uid_of(b)), ""))


## Every bond of `hero` with somebody in `heroes`: [{hero, kind}], compadres first.
static func of(bonds: Dictionary, hero: Dictionary, heroes: Array) -> Array:
	var out: Array = []
	for kind in KINDS:
		for h in heroes:
			if h is Dictionary and not is_same(h, hero) and between(bonds, hero, h) == kind:
				out.append({"hero": h, "kind": kind})
	return out


## A loaded save's bonds: known kinds between two different heroes of `roster`, the rest out.
static func clean(raw, roster: Array) -> Dictionary:
	var out: Dictionary = {}
	if raw is Dictionary:
		for k in raw:
			var ids: PackedStringArray = str(k).split(":")
			if ids.size() == 2 and ids[0].is_valid_int() and ids[1].is_valid_int() and KINDS.has(str(raw[k])):  # structural: a pair
				out[key(int(ids[0]), int(ids[1]))] = str(raw[k])
	prune(out, roster)
	return out


## Bonds of heroes no longer in `roster` (fallen, dismissed) go away.
static func prune(bonds: Dictionary, roster: Array) -> void:
	var here: Dictionary = {}
	for h in roster:
		if h is Dictionary:
			here[str(uid_of(h))] = true
	for k in bonds.keys():
		var ids: PackedStringArray = str(k).split(":")
		if ids[0] == ids[1] or not here.has(ids[0]) or not here.has(ids[1]):
			bonds.erase(k)


# --- Texts --------------------------------------------------------------------------------

## "Compadres con Lalo" / "Comadres con…" (two women) / "Pleito con Lalo".
static func title(kind: String, hero: Dictionary, other: Dictionary) -> String:
	if kind == PLEITO:
		return I18n.t("Pleito con %s") % other.get("name", "?")
	return (I18n.t("Comadres con %s") if _both_women(hero, other) else I18n.t("Compadres con %s")) % other.get("name", "?")


static func _both_women(a: Dictionary, b: Dictionary) -> bool:
	return str(a.get("sex", "")) == "f" and str(b.get("sex", "")) == "f"


## "+1 precisión, +1 esquiva, -5 % estrés recibido" and what else it does.
static func effect_text(kind: String) -> String:
	var m: Dictionary = mods(kind)
	var parts: PackedStringArray = PackedStringArray()
	var labels: Dictionary = {"accuracy": I18n.t("precisión"), "dodge": I18n.t("esquiva"), "stress_pct": I18n.t("% estrés recibido")}
	for k in STATS:
		if int(m[k]) != 0:
			parts.append("%+d %s" % [int(m[k]), labels[k]])
	return ", ".join(parts)


# --- How they form ------------------------------------------------------------------------

## Heroes of `party` who could start a bond now: standing pairs with none yet, neither of
## them at bonds.max_per_hero.
static func open_pairs(bonds: Dictionary, party: Array) -> Array:
	var up: Array = party.filter(func(h): return h is Dictionary and not bool(h.get("dead", false)) and uid_of(h) > 0)
	var count: Dictionary = {}
	for k in bonds:
		for id in str(k).split(":"):
			count[id] = int(count.get(id, 0)) + 1
	var cap: int = BalanceScript.int_of("bonds.max_per_hero")
	var free: Array = up.filter(func(h): return int(count.get(str(uid_of(h)), 0)) < cap)
	var out: Array = []
	for i in free.size():
		for j in range(i + 1, free.size()):
			if between(bonds, free[i], free[j]) == "":
				out.append([free[i], free[j]])
	return out


## Whether nerves are on edge: a Quebranto, or bonds.tense_stress or more.
static func tense(hero: Dictionary) -> bool:
	return str(hero.get("affliction_id", "")) != "" or int(hero.get("stress", 0)) >= BalanceScript.int_of("bonds.tense_stress")


## After a won fight ("fight") or a quiet night at the fogata ("camp"): maybe one pair of the
## party bonds. A tense one is more likely to end in a pleito. {} or {a, b, kind, line}.
static func form(bonds: Dictionary, party: Array, where: String) -> Dictionary:
	if Dice.randf() >= (BalanceScript.num("bonds.camp_chance") if where == "camp" else BalanceScript.num("bonds.fight_chance")):
		return {}
	var pairs: Array = open_pairs(bonds, party)
	if pairs.is_empty():
		return {}
	var p: Array = pairs[Dice.randi() % pairs.size()]
	var sour: float = BalanceScript.num("bonds.pleito_chance_tense") if tense(p[0]) or tense(p[1]) else BalanceScript.num("bonds.pleito_chance")
	return _bind(bonds, p[0], p[1], PLEITO if Dice.randf() < sour else COMPADRES)


static func _bind(bonds: Dictionary, a: Dictionary, b: Dictionary, kind: String) -> Dictionary:
	bonds[key(uid_of(a), uid_of(b))] = kind
	var names: Array = [a.get("name", "?"), b.get("name", "?")]
	var line: String = ""
	if kind == PLEITO:
		line = ResultTone.bad(I18n.t("%s y %s se agarraron en un pleito.") % names)
	else:
		line = ResultTone.good((I18n.t("%s y %s se hicieron comadres.") if _both_women(a, b) else I18n.t("%s y %s se hicieron compadres.")) % names)
	return {"a": a, "b": b, "kind": kind, "line": line}


# --- In a fight ---------------------------------------------------------------------------

## The stat changes of one bond of `kind` ({accuracy, dodge, stress_pct}).
static func mods(kind: String) -> Dictionary:
	if kind == PLEITO:
		return {"accuracy": BalanceScript.int_of("bonds.pleito_accuracy"), "dodge": BalanceScript.int_of("bonds.pleito_dodge"),
			"stress_pct": BalanceScript.int_of("bonds.pleito_stress_pct")}
	return {"accuracy": BalanceScript.int_of("bonds.compadres_accuracy"), "dodge": BalanceScript.int_of("bonds.compadres_dodge"),
		"stress_pct": BalanceScript.int_of("bonds.compadres_stress_pct")}


## Gives every hero of the fight what their bonds with those still standing do, each kind
## once: two compadres help no more than one (hero["bond_mods"], read by StatusEffects.stat). Called again whenever somebody may have
## fallen; `disarm` when the fight ends.
static func arm(bonds: Dictionary, party: Array) -> void:
	disarm(party)
	if bonds.is_empty():
		return
	var up: Array = party.filter(func(h): return h is Dictionary and not bool(h.get("dead", false)))
	for h in up:
		var sum: Dictionary = {}
		var seen: Dictionary = {}
		for b in of(bonds, h, up):
			if seen.has(b["kind"]):
				continue
			seen[b["kind"]] = true
			var m: Dictionary = mods(str(b["kind"]))
			for k in m:
				sum[k] = int(sum.get(k, 0)) + int(m[k])
		if not sum.is_empty():
			h["bond_mods"] = sum


static func disarm(party: Array) -> void:
	for h in party:
		if h is Dictionary:
			h.erase("bond_mods")


## The newly fallen of `party` are mourned, once each: their standing compadres gain
## bonds.grief_stress (through `adjust`: func(hero, stress) -> stress). Log lines.
static func mourn(bonds: Dictionary, party: Array, adjust: Callable = Callable()) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for dead in party:
		if not dead is Dictionary or not bool(dead.get("dead", false)) or bool(dead.get("mourned", false)):
			continue
		dead["mourned"] = true
		for b in of(bonds, dead, party):
			var h: Dictionary = b["hero"]
			if bool(h.get("dead", false)) or str(b["kind"]) != COMPADRES:
				continue
			var amount: int = BalanceScript.int_of("bonds.grief_stress")
			if adjust.is_valid():
				amount = int(adjust.call(h, amount))
			out.append(ResultTone.bad(I18n.t("%s pierde a %s: estrés +%d.") % [h.get("name", "?"), dead.get("name", "?"), amount]))
			out.append_array(StressSystemScript.add_stress(h, amount))
	return out


# --- At the fogata and in town ------------------------------------------------------------

## A quiet night: compadres sleep a little better, rivals a little worse. Result lines.
static func night(bonds: Dictionary, party: Array) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var up: Array = party.filter(func(h): return h is Dictionary and not bool(h.get("dead", false)))
	for i in up.size():
		for j in range(i + 1, up.size()):
			var kind: String = between(bonds, up[i], up[j])
			if kind == "":
				continue
			var relief: int = BalanceScript.int_of("bonds.camp_relief")
			var sting: int = BalanceScript.int_of("bonds.camp_sting")
			var names: Array = [up[i].get("name", "?"), up[j].get("name", "?")]
			if kind == COMPADRES:
				out.append(ResultTone.good(I18n.t("%s y %s hablan hasta tarde: estrés -%d.") % (names + [relief])))
			else:
				out.append(ResultTone.bad(I18n.t("%s y %s duermen dándose la espalda: estrés +%d.") % (names + [sting])))
			for h in [up[i], up[j]]:
				out.append_array(StressSystemScript.add_stress(h, -relief if kind == COMPADRES else sting))
	return out


## One hero looked after another at the fogata: a pleito between them may end there. "" or
## the line that says so.
static func care(bonds: Dictionary, a: Dictionary, b: Dictionary) -> String:
	if a.is_empty() or b.is_empty() or between(bonds, a, b) != PLEITO or Dice.randf() >= BalanceScript.num("bonds.care_ease_chance"):
		return ""
	return _make_peace(bonds, a, b)


static func _make_peace(bonds: Dictionary, a: Dictionary, b: Dictionary) -> String:
	bonds.erase(key(uid_of(a), uid_of(b)))
	return ResultTone.good(I18n.t("%s y %s hicieron las paces.") % [a.get("name", "?"), b.get("name", "?")])


## Where `hero` is spending this week, unresolved yet ("cantina", "iglesia" or "").
static func _spending(hero: Dictionary) -> String:
	return str(hero["busy"].get("building", "")) if HubActivitiesScript.is_pending(hero) else ""


## The week ends (before the bookings are resolved): the fallen's bonds go; a pleito whose two
## heroes went to the Iglesia or the Cantina is over, with only one of them it may be; and two
## heroes who shared a week at the Cantina may come back compadres. Report lines.
static func week(bonds: Dictionary, roster: Array) -> PackedStringArray:
	prune(bonds, roster)
	var out: PackedStringArray = PackedStringArray()
	for i in roster.size():
		for j in range(i + 1, roster.size()):
			var a: Dictionary = roster[i]
			var b: Dictionary = roster[j]
			var where: Array = [_spending(a), _spending(b)]
			if between(bonds, a, b) != PLEITO:
				continue
			if (where[0] != "" and where[1] != "") or ((where[0] != "" or where[1] != "") and Dice.randf() < BalanceScript.num("bonds.ease_one_chance")):
				out.append(_make_peace(bonds, a, b))
	var drinkers: Array = open_pairs(bonds, roster.filter(func(h): return _spending(h) == "cantina"))
	if not drinkers.is_empty() and Dice.randf() < BalanceScript.num("bonds.cantina_chance"):
		var p: Array = drinkers[Dice.randi() % drinkers.size()]
		out.append(str(_bind(bonds, p[0], p[1], COMPADRES)["line"]))
	return out
