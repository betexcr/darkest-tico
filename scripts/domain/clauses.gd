extends RefCounted

## New game+, "Otra vuelta" (P9-12a, doc 04 §10): the clauses signed when a new campaign starts
## after a win. Data: data/clauses.json (see its _doc). Each one makes the whole campaign harder
## and adds its `level` to the Condena. GameState.clauses holds the signed ids (saved) and applies
## the effects where the seasons (modifiers.gd) already apply theirs. Players never read "maldición"
## here: that word belongs to the cursed trinkets (curse_rules.gd). Pure; no nodes.

const DATA_PATH := "res://data/clauses.json"

## Every effect key the rules understand (the validator keeps its own copy).
const EFFECT_KEYS := ["foe_hp_pct", "foe_dmg_pct", "cost_pct", "light_decay_pct", "stress_pct", "beds",
	"reliquias_pct", "pay_pct", "hunger_moves", "death_pct"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "clauses")
	return _data


## Every clause, in data order (the easiest first).
static func all() -> Array:
	return data().get("clauses", [])


static func get_clause(id: String) -> Dictionary:
	for c in all():
		if str(c.get("id", "")) == id:
			return c
	return {}


## Known ids of `raw` (a save, the card), each once, in data order. Anything else: none.
static func clean(raw: Variant) -> Array:
	if not raw is Array:
		return []
	var ids: Array = (raw as Array).map(func(x): return str(x))
	return all().map(func(c): return str(c.get("id", ""))).filter(func(id): return ids.has(id))


## The Condena: the sum of the signed clauses' levels.
static func condena(ids: Array) -> int:
	var n: int = 0
	for id in ids:
		n += int(get_clause(str(id)).get("level", 0))
	return n


static func max_condena() -> int:
	return condena(all().map(func(c): return str(c.get("id", ""))))


## The sum of one effect over the signed clauses (0 = none signed has it).
static func total(ids: Array, key: String) -> int:
	var n: int = 0
	for id in ids:
		n += int(get_clause(str(id)).get("effects", {}).get(key, 0))
	return n


## 1 + % for what goes up (PV, damage, prices, Luz spent, stress).
static func up(ids: Array, key: String) -> float:
	return 1.0 + total(ids, key) / 100.0


## 1 - % for what goes down (pay, Reliquias); never below 0.
static func down(ids: Array, key: String) -> float:
	return maxf(1.0 - total(ids, key) / 100.0, 0.0)


## What one clause does, in plain words.
static func effect_text(clause: Dictionary) -> String:
	var out: PackedStringArray = PackedStringArray()
	var fx: Dictionary = clause.get("effects", {})
	for k in EFFECT_KEYS:
		var n: int = int(fx.get(k, 0))
		if n == 0:
			continue
		match k:
			"foe_hp_pct": out.append(I18n.t("Todos los enemigos: +%d%% PV") % n)
			"foe_dmg_pct": out.append(I18n.t("Todos los enemigos golpean un %d%% más duro") % n)
			"cost_pct": out.append(I18n.t("Tiendas y servicios del pueblo: +%d%% de precio") % n)
			"light_decay_pct": out.append(I18n.t("La Luz se gasta un %d%% más rápido") % n)
			"stress_pct": out.append(I18n.t("Estrés en expedición: +%d%%") % n)
			"beds": out.append(I18n.tn("%d cama menos en la hacienda", "%d camas menos en la hacienda", n) % n)
			"reliquias_pct": out.append(I18n.t("Reliquias del Abuelo: -%d%%") % n)
			"pay_pct": out.append(I18n.t("Colones encontrados y paga del encargo: -%d%%") % n)
			"hunger_moves": out.append(I18n.tn("El hambre llega %d paso antes", "El hambre llega %d pasos antes", n) % n)
			"death_pct": out.append(I18n.t("Golpe de gracia: -%d%% para todos los héroes") % n)
	return ". ".join(out)


## "Condena 7" and one line per signed clause: the tooltip of the hub's chip and the slot card's.
static func tooltip(ids: Array) -> String:
	var lines: PackedStringArray = PackedStringArray([I18n.t("Condena %d de %d") % [condena(ids), max_condena()],
		I18n.t("Las cláusulas firmadas para esta vuelta. No se cambian hasta el final.")])
	for id in ids:
		var c: Dictionary = get_clause(str(id))
		lines.append("%s (+%d): %s" % [c.get("name", id), int(c.get("level", 0)), effect_text(c)])
	return "\n".join(lines)


# --- Records ------------------------------------------------------------------------------

## The win with the highest Condena ({} = none yet); the earliest one among equals.
## `wins`: Records "wins", [{ending, condena, clauses, week, at}].
static func best_win(wins: Variant) -> Dictionary:
	var best: Dictionary = {}
	for w in (wins if wins is Array else []):
		if w is Dictionary and (best.is_empty() or int(w.get("condena", 0)) > int(best.get("condena", 0))):
			best = w
	return best
