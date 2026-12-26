extends RefCounted

## Combat status effects (P1-04; owner 2026-11-08: all Darkest Dungeon status effects with
## Tico names). Definitions: data/statuses.json. Pure rules, no nodes.
##
## Stored on a unit dictionary as
##   unit["statuses"][id] = {"stacks": [{"turns": int, "value": int, "mods": {stat: delta}}], "by_uid": int}
## Stacking effects (sangrado, veneno, quemado, susto, salado, chiva, sobado, espabilado) keep one stack per
## application, each expiring on its own; the rest keep a single stack that a new application refreshes.
## Cleared when a fight ends (Convaleciente is a hero flag that lasts the whole expedition).
##
##   sangrado / veneno / quemado  lose the stacks' total value in HP at the start of each turn (ignores protection)
##   sobado             heal its total value at the start of each turn, before bleed/blight
##   susto              heroes gain its total value in stress at the start of each turn
##   aturdido           skip the next turn, then gain Espabilado (+50% stun resist per stack) until a normal turn
##   salado / chiva     stat changes in "mods" (accuracy, dodge, speed, crit, prot, dmg_pct, stress_pct)
##   encarrerado        crit buff: +15% damage, +5 crit for 2 turns
##   fichado            marked: enemies prefer the unit; "vs_marked_pct" skills deal extra damage
##   cuidado / cuidando ally guard: the guardian (by_uid) takes single-target attacks; ends if it is stunned
##   respondon          counter-attacks whoever attacks it
##   santiguado         blocks the damage of the next N direct attacks (value = blocks, max 2)
##   agazapado          can't be picked by single-target attacks while other targets exist; lost when attacking

const DATA_PATH := "res://data/statuses.json"
const BalanceScript := preload("res://scripts/domain/balance.gd")
const QuirksScript := preload("res://scripts/domain/quirks.gd")

## The statuses whose value is damage at the start of the unit's turn.
const TICK_DAMAGE := ["sangrado", "veneno", "quemado"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "status_effects")  # P7-05b: texts in the current language
	return _data


static func defs() -> Dictionary:
	return data().get("statuses", {})


static func def(id: String) -> Dictionary:
	return defs().get(id, {})


static func display_name(id: String) -> String:
	return str(def(id).get("name", id))


## Whether `shown` is the shown name of a negative status ("Salado", "Sangrado"…).
static func names_harm(shown: String) -> bool:
	return defs().keys().any(func(id): return is_negative(str(id)) and display_name(str(id)) == shown)


static func is_negative(id: String) -> bool:
	return str(def(id).get("kind", "negative")) == "negative"


static func _stacks(unit: Dictionary, id: String) -> Array:
	var st = unit.get("statuses", {})
	if st is Dictionary and st.has(id):
		var e = st[id]
		if e is Dictionary:
			if e.has("stacks"):
				return e["stacks"]
			# Old single-entry shape {"turns", "value"}: migrate in place.
			var stack: Dictionary = {"turns": int(e.get("turns", 1)), "value": int(e.get("value", 0))}
			st[id] = {"stacks": [stack]}
			return st[id]["stacks"]
	return []


static func has(unit: Dictionary, status: String) -> bool:
	return not _stacks(unit, status).is_empty()


static func any(unit: Dictionary) -> bool:
	var st = unit.get("statuses", {})
	if not st is Dictionary:
		return false
	for id in st:
		if has(unit, str(id)) and is_negative(str(id)):
			return true
	return false


static func total_value(unit: Dictionary, id: String) -> int:
	var n: int = 0
	for s in _stacks(unit, id):
		n += int(s.get("value", 0))
	return n


static func turns_left(unit: Dictionary, id: String) -> int:
	var n: int = 0
	for s in _stacks(unit, id):
		n = maxi(n, int(s.get("turns", 0)))
	return n


static func stack_count(unit: Dictionary, id: String) -> int:
	return _stacks(unit, id).size()


static func labels(unit: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var st = unit.get("statuses", {})
	if st is Dictionary:
		for k in st:
			if has(unit, str(k)):
				out.append(display_name(str(k)))
	return out


## Active effects for the UI: [{id, turns, value, stacks}] (plus the hero states Al Borde / Convaleciente).
static func entries(unit: Dictionary) -> Array:
	var out: Array = []
	if bool(unit.get("al_borde", false)):
		out.append({"id": "al_borde", "turns": 0, "value": 0, "stacks": 1})
	if bool(unit.get("convaleciente", false)) and not bool(unit.get("al_borde", false)):
		out.append({"id": "convaleciente", "turns": 0, "value": 0, "stacks": 1})
	var st = unit.get("statuses", {})
	if st is Dictionary:
		for k in st:
			var id := str(k)
			if has(unit, id):
				out.append({"id": id, "turns": turns_left(unit, id), "value": total_value(unit, id), "stacks": stack_count(unit, id)})
	if bool(unit.get("guarding", false)):
		out.append({"id": "guardia", "turns": 0, "value": 0, "stacks": 1})
	return out


## Chance (0-100) that `unit` resists `status`.
static func resist_chance(unit: Dictionary, status: String) -> int:
	var r: int = 0
	var table = unit.get("status_resist", {})
	# A status may be resisted with another category's value (statuses.json "resist"),
	# e.g. Amarrado with "movimiento" (Empujones).
	var key: String = str(def(status).get("resist", status)) if defs().has(status) else status
	if table is Dictionary:
		r = int(table.get(key, 0))
	if status == "aturdido":
		r += stack_count(unit, "espabilado") * int(BalanceScript.req(data(), "espabilado_stun_resist", "statuses.json"))
	return clampi(r, 0, 100)


## Resistance categories shown in the UI: [{id, name, icon, heroes_only}].
static func resist_categories() -> Array:
	return data().get("resist_categories", [])


## Resistance in % for one category, as the UI shows it (immunity = 100).
static func resist_value(unit: Dictionary, id: String) -> int:
	if unit.get("immune", []).has(id):
		return 100
	if id == "golpe_de_gracia":
		return int(round(deathblow_chance(unit) * 100))
	var table = unit.get("status_resist", {})
	return int(table.get(id, 0)) if table is Dictionary else 0


## Chance 0-1 that a hero survives a hit while Al Borde.
static func deathblow_chance(unit: Dictionary) -> float:
	var table = unit.get("status_resist", {})
	var base: int = BalanceScript.int_of("death.base")
	var v: int = int(table.get("golpe_de_gracia", base)) if table is Dictionary else base
	v += mental_mod(unit, "deathblow")
	return clampi(v, 0, int(BalanceScript.req(data(), "deathblow_cap", "statuses.json"))) / 100.0


## Applies one status. Returns a log line ("" if nothing happened).
## opts: "mods" (stat deltas for salado/chiva), "by_uid" (guardian for cuidado), "crit" (DoTs last 5),
## "ignore_resist" (bool).
static func apply(unit: Dictionary, status: String, turns: int, value: int, opts: Dictionary = {}) -> String:
	if not defs().has(status) or bool(unit.get("dead", false)):
		return ""
	var who: String = str(unit.get("name", "?"))
	if unit.get("immune", []).has(status):
		return ResultTone.good(I18n.t("%s es inmune a %s.") % [who, display_name(status).to_lower()])
	var d: Dictionary = def(status)
	if is_negative(status) and not bool(d.get("irresistible", false)) and not bool(opts.get("ignore_resist", false)):
		var r: int = resist_chance(unit, status)
		if r > 0 and Dice.randi() % 100 < r:
			return ResultTone.good(I18n.t("%s resiste: no queda %s.") % [who, display_name(status).to_lower()])
	if turns <= 0:
		turns = int(BalanceScript.req(data(), "default_turns", "statuses.json"))
	if bool(opts.get("crit", false)) and status in ["sangrado", "veneno", "quemado"]:
		turns = maxi(turns, int(BalanceScript.req(data(), "crit_dot_turns", "statuses.json")))
	if not unit.get("statuses") is Dictionary:
		unit["statuses"] = {}
	var st: Dictionary = unit["statuses"]
	var stack: Dictionary = {"turns": turns, "value": value}
	if opts.has("mods"):
		stack["mods"] = opts["mods"]
	match status:
		"santiguado":
			var blocks: int = mini(total_value(unit, status) + maxi(value, 1), int(BalanceScript.req(data(), "santiguado_max", "statuses.json")))
			st[status] = {"stacks": [{"turns": 99, "value": blocks}]}
			return ResultTone.good(I18n.tn("%s se santigua: bloquea %d golpe.", "%s se santigua: bloquea %d golpes.", blocks) % [who, blocks])
		"aturdido":
			st[status] = {"stacks": [{"turns": 1, "value": 0}]}
			# A stunned guardian stops guarding.
			if has(unit, "cuidando"):
				st.erase("cuidando")
				return ResultTone.bad(I18n.t("%s queda %s y deja de cuidar.") % [who, display_name(status).to_lower()])
		_:
			if bool(d.get("stacks", false)):
				var cur: Array = _stacks(unit, status)
				cur.append(stack)
				st[status] = {"stacks": cur}
			else:
				var old: Array = _stacks(unit, status)
				if not old.is_empty():
					stack["turns"] = maxi(stack["turns"], int(old[0].get("turns", 0)))
					stack["value"] = maxi(stack["value"], int(old[0].get("value", 0)))
				st[status] = {"stacks": [stack]}
	if opts.has("by_uid"):
		st[status]["by_uid"] = int(opts["by_uid"])
	return ResultTone.tag("%s: %s." % [who, display_name(status)], -1 if is_negative(status) else 1)


## Removes every negative effect (Sangrado, Envenenado, Atarantado, Salado, Fichado, Susto).
## Returns the display names removed.
static func remove_all_negative(unit: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var st = unit.get("statuses", {})
	if st is Dictionary:
		for k in st.keys():
			if is_negative(str(k)) and has(unit, str(k)):
				out.append(display_name(str(k)).to_lower())
				st.erase(k)
	return out


static func remove(unit: Dictionary, status: String) -> bool:
	var st = unit.get("statuses", {})
	if st is Dictionary and st.has(status):
		st.erase(status)
		return true
	return false


## Sum of one stat's changes from salado/chiva/encarrerado stacks, the Al Borde / Convaleciente
## states, the hero's Quebranto/Virtud ("mental_mods"), quirks (hero["quirks"], P3-06), bonds
## (hero["bond_mods"], P9-11c) and
## camp buffs (hero["camp_buffs"]).
## Stats: accuracy, dodge, speed, crit, prot, dmg_pct, stress_pct.
static func stat(unit: Dictionary, key: String) -> int:
	var n: int = 0
	for id in ["salado", "chiva"]:
		for s in _stacks(unit, id):
			var m = s.get("mods", {})
			if m is Dictionary:
				n += int(m.get(key, 0))
	if has(unit, "encarrerado"):
		n += int(data().get("encarrerado_mods", {}).get(key, 0))
	var sm: Dictionary = data().get("state_mods", {})
	if bool(unit.get("al_borde", false)):
		n += int(sm.get("al_borde", {}).get(key, 0))
	elif bool(unit.get("convaleciente", false)):
		n += int(sm.get("convaleciente", {}).get(key, 0))
	n += mental_mod(unit, key)
	# Quirks and diseases (P3-06): always on.
	n += QuirksScript.mod(unit, key)
	# Compadres and pleitos with those standing in this fight (P9-11c, bonds.gd `arm`).
	n += int(unit.get("bond_mods", {}).get(key, 0))
	for b in unit.get("camp_buffs", []):
		if b is Dictionary and b.get("mods", null) is Dictionary:
			n += int(b["mods"].get(key, 0))
	# P9-22: where they stand in this fight (scripts/domain/arena.gd).
	n += int((unit.get("_arena_mods", {}) as Dictionary).get(key, 0))
	return n


## Stat change from the hero's Quebranto (affliction_id) and Virtud (virtud_id).
static func mental_mod(unit: Dictionary, key: String) -> int:
	var mm: Dictionary = data().get("mental_mods", {})
	var n: int = 0
	for f in ["affliction_id", "virtud_id"]:
		var id: String = str(unit.get(f, ""))
		if id != "" and mm.get(id, null) is Dictionary:
			n += int(mm[id].get(key, 0))
	return n


## The status that hurts the unit most at the start of its turn ("" = none); P9-40.
static func worst_tick(unit: Dictionary) -> String:
	var worst: String = ""
	for id in TICK_DAMAGE:
		if total_value(unit, id) > (total_value(unit, worst) if worst != "" else 0):
			worst = id
	return worst


## Start of the unit's turn. Returns {"damage", "heal", "stress", "skip", "logs"}.
## Values are returned, not applied, so the caller can run Al Borde / death / stress rules.
## Timed stacks lose a turn here; Espabilado drops at the start of a normal (not stunned) turn.
static func tick(unit: Dictionary) -> Dictionary:
	var res: Dictionary = {"damage": 0, "heal": 0, "stress": 0, "skip": false, "logs": PackedStringArray()}
	var st = unit.get("statuses", {})
	if not st is Dictionary or st.is_empty():
		return res
	var who: String = str(unit.get("name", "?"))
	var stunned: bool = has(unit, "aturdido")
	if not stunned and has(unit, "espabilado"):
		st.erase("espabilado")
	var heal: int = total_value(unit, "sobado")
	if heal > 0:
		res["heal"] = heal
		res["logs"].append(I18n.t("%s recupera %d PV (sobado).") % [who, heal])
	for id in TICK_DAMAGE:
		var v: int = total_value(unit, id)
		if v > 0:
			res["damage"] = int(res["damage"]) + v
			res["logs"].append(I18n.t("%s pierde %d PV (%s).") % [who, v, display_name(id).to_lower()])
	var fright: int = total_value(unit, "susto")
	if fright > 0 and unit.has("stress"):
		res["stress"] = fright
		res["logs"].append(I18n.t("%s tiene susto: estrés +%d.") % [who, fright])
	if stunned:
		res["skip"] = true
		res["logs"].append(I18n.t("%s está atarantado y pierde el turno.") % who)
		st.erase("aturdido")
		var cur: Array = _stacks(unit, "espabilado")
		cur.append({"turns": 99, "value": 0})
		st["espabilado"] = {"stacks": cur}
	# Count down every timed stack (santiguado/espabilado use 99 = until spent / next normal turn).
	for k in st.keys():
		var id := str(k)
		if id in ["espabilado", "santiguado"]:
			continue
		var keep: Array = []
		for s in _stacks(unit, id):
			s["turns"] = int(s.get("turns", 1)) - 1
			if int(s["turns"]) > 0:
				keep.append(s)
		if keep.is_empty():
			st.erase(id)
		else:
			st[id]["stacks"] = keep
	return res


## Uses one Santiguado block if the unit has one. Returns true if the hit is blocked.
static func use_aegis(unit: Dictionary) -> bool:
	var s: Array = _stacks(unit, "santiguado")
	if s.is_empty() or int(s[0].get("value", 0)) <= 0:
		return false
	s[0]["value"] = int(s[0]["value"]) - 1
	if int(s[0]["value"]) <= 0:
		remove(unit, "santiguado")
	return true


## Units that single-target attacks may pick: hidden (agazapado) ones only if nobody else is left.
static func targetable(units: Array) -> Array:
	var alive: Array = units.filter(func(u): return u is Dictionary and not bool(u.get("dead", false)))
	var open: Array = alive.filter(func(u): return not has(u, "agazapado"))
	return open if not open.is_empty() else alive


## Enemy AI target pick: marked (fichado) units are chosen most of the time.
static func pick_target(units: Array) -> Dictionary:
	var pool: Array = targetable(units)
	if pool.is_empty():
		return {}
	var marked: Array = pool.filter(func(u): return has(u, "fichado"))
	if not marked.is_empty() and Dice.randf() < float(BalanceScript.req(data(), "marked_target_chance", "statuses.json")):
		return marked[Dice.randi() % marked.size()]
	return pool[Dice.randi() % pool.size()]


## The guardian protecting `unit` (Al cuido) among `allies`, if it is still able to guard.
static func guardian_of(unit: Dictionary, allies: Array) -> Dictionary:
	if not has(unit, "cuidado"):
		return {}
	var uid: int = int(unit["statuses"]["cuidado"].get("by_uid", -1))
	for a in allies:
		if a is Dictionary and int(a.get("uid", -2)) == uid and not bool(a.get("dead", false)) and has(a, "cuidando") and not has(a, "aturdido"):  # structural: "no uid" sentinel
			return a
	return {}


static func clear(unit: Dictionary) -> void:
	unit.erase("statuses")
