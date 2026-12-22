extends RefCounted

## Fights where the place matters (P9-22, doc 05 §1): a share of a region's ordinary fights
## happens somewhere with its own rule (Neblina, Cañal en llamas…), the same for both sides.
## Pure rules, no nodes. Data: data/arenas.json, each
##   {id, name, region, text, hint, mods?, elements?, round?, on_move?}
##   mods: [{positions?, mods}]  stats (accuracy, dodge, speed, crit, prot, dmg_pct) of whoever
##     stands there; `positions` is a list of 1-4, "last" (the rearmost standing) or absent (all)
##   elements: {element: multiplier} on every hit of that element
##   round: {every, positions?, damage?, element?, stress?, applies?, text} at the start of round
##     FIRST_ROUND and every `every` rounds after; a hero on Guard is spared
##   on_move: {damage?, element?, applies?, text} on whoever is pushed, pulled or shuffled
## The place never drops a hero below 1 PV; an enemy it can kill.

const DATA_PATH := "res://data/arenas.json"
const FormationScript := preload("res://scripts/domain/formation.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const FIRST_ROUND := 2  # structural: never before the players have acted

static var _data: Dictionary = {}


static func all() -> Array:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "arenas")
	return _data.get("arenas", [])


static func get_arena(id: String) -> Dictionary:
	for a in all():
		if str(a.get("id", "")) == id:
			return a
	return {}


static func for_region(region_id: String) -> Array:
	return all().filter(func(a): return str(a.get("region", "")) == region_id)


## The place of a new ordinary fight, or {} (most fights). `roll` and `pick` are in [0, 1).
static func draw(region_id: String, roll: float, pick: float) -> Dictionary:
	var pool: Array = for_region(region_id)
	if pool.is_empty() or roll >= BalanceScript.num("arenas.chance"):
		return {}
	return pool[mini(int(pick * pool.size()), pool.size() - 1)]


## The living of `side` a rule touches.
static func affected(side: Array, spec: Dictionary) -> Array:
	var pos = spec.get("positions", null)
	var living: Array = FormationScript.living(side)
	if pos is Array:
		return FormationScript.at_positions(side, pos.map(func(p): return int(p)))
	if str(pos) == "last":
		return living.slice(-1)
	return living


## Sets every fighter's `_arena_mods` (read by StatusEffects.stat) for where they stand now.
static func refresh(arena: Dictionary, sides: Array) -> void:
	for side in sides:
		for u in side:
			if u is Dictionary:
				u.erase("_arena_mods")
		for spec in arena.get("mods", []):
			for u in affected(side, spec):
				var sum: Dictionary = u.get("_arena_mods", {})
				for k in spec["mods"]:
					sum[k] = int(sum.get(k, 0)) + int(spec["mods"][k])
				u["_arena_mods"] = sum


static func element_mult(arena: Dictionary, element: String) -> float:
	return float((arena.get("elements", {}) as Dictionary).get(element, 1.0))


## The arena's `round` rule if it goes off this round, else {}.
static func round_rule(arena: Dictionary, rnd: int) -> Dictionary:
	var r = arena.get("round", null)
	if not r is Dictionary or rnd < FIRST_ROUND or (rnd - FIRST_ROUND) % maxi(int(r.get("every", 1)), 1) != 0:
		return {}
	return r


static func roll_damage(rule: Dictionary) -> int:
	var d = rule.get("damage", null)
	return Dice.randi_range(int(d[0]), int(d[1])) if d is Array else 0


static func _where(spec: Dictionary) -> String:
	var pos = spec.get("positions", null)
	if pos is Array:
		return I18n.tn("Posición %s", "Posiciones %s", pos.size()) % FormationScript.ranks_text(pos)
	return I18n.t("El último de cada fila") if str(pos) == "last" else I18n.t("Todos")


static func _harm(rule: Dictionary, element_name: Callable) -> String:
	var bits: PackedStringArray = PackedStringArray()
	if rule.has("damage"):
		var el: String = str(rule.get("element", ""))
		var n: String = "%d–%d" % [int(rule["damage"][0]), int(rule["damage"][1])]
		bits.append(I18n.t("%s de daño (%s)") % [n, element_name.call(el)] if el != "" else I18n.t("%s de daño") % n)
	if rule.has("stress"):
		bits.append(I18n.t("+%d de estrés a los héroes") % int(rule["stress"]))
	var ap = rule.get("applies", null)
	if ap is Dictionary:
		bits.append(I18n.t("%d%% de quedar %s") % [int(round(float(ap.get("chance", 1.0)) * 100.0)), StatusEffectsScript.display_name(str(ap["status"])).to_lower()])
	return ", ".join(bits)


## The rules as short lines, for the chip's tooltip and the Glosario.
static func lines(arena: Dictionary, element_name: Callable) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for spec in arena.get("mods", []):
		out.append("%s: %s" % [_where(spec), CampingSystemScript.mods_text(spec["mods"])])
	var r = arena.get("round", null)
	if r is Dictionary:
		out.append(I18n.t("%s, desde la ronda %d y cada %d rondas: %s. La Guardia libra al héroe.") % [_where(r), FIRST_ROUND, int(r["every"]), _harm(r, element_name)]
			if int(r["every"]) > 1 else I18n.t("%s, cada ronda desde la %d: %s. La Guardia libra al héroe.") % [_where(r), FIRST_ROUND, _harm(r, element_name)])
	var m = arena.get("on_move", null)
	if m is Dictionary:
		out.append(I18n.t("A quien empujen, jalen o revuelvan: %s.") % _harm(m, element_name))
	for el in arena.get("elements", {}):
		var pct: int = int(round((float(arena["elements"][el]) - 1.0) * 100.0))
		out.append(I18n.t("Golpes de %s: %+d%% de daño") % [element_name.call(str(el)), pct])
	return out
