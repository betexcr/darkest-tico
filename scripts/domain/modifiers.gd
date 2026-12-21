extends RefCounted

## Live-ops event modifiers (P8-06, doc 06 §5): a "season" that holds for whole campaign
## weeks. Data: data/modifiers.json (see its _doc). A modifier is off unless its `enabled`
## is true, so a content patch turns one on in data, without code. Which one is active
## follows only the campaign week (GameState.week), so nothing is saved.
## Not the town events (town_events.gd): those are drawn at random on every return.
## GameState reads the active modifier and applies its effects where the matching rule
## already lives (Luz drain, drops, colones found, stress, shop prices, town-event gold,
## Reliquias, enemy PV). Pure; no nodes.

const DATA_PATH := "res://data/modifiers.json"
const TownEventsScript := preload("res://scripts/domain/town_events.gd")

## Every effect key the rules understand (the validator keeps its own copy).
const EFFECT_KEYS := ["light_decay_pct", "drop_pct", "loot_pct", "stress_pct", "price_pct",
	"event_gold_pct", "reliquias_bonus", "enemy_hp_pct"]
const FAMILY_NAMES := {  # i18n (translated where shown)
	"espantos": "espantos", "culto": "el Culto del Portón", "bestias": "bestias",
	"penados": "penados", "infernales": "entes infernales"}

static var _data: Dictionary = {}
## Tests and screenshot tools: when set, exactly these ids count as enabled (the file's
## flags are ignored). Never saved; `clear_override()` goes back to the file.
static var _override: Array = []
static var _override_on: bool = false


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "modifiers")  # P7-05b: texts in the current language
	return _data


static func all() -> Array:
	return data().get("modifiers", [])


static func get_modifier(id: String) -> Dictionary:
	for m in all():
		if m is Dictionary and str(m.get("id", "")) == id:
			return m
	return {}


## "first_enabled" (default) or "rotation" (data/modifiers.json `selection`).
## The override (tests, screenshots) always counts from week 1, whatever the file rotates.
static func selection() -> String:
	if _override_on:
		return "first_enabled"
	return str(data().get("selection", "first_enabled"))


static func set_override(ids: Array) -> void:
	_override = ids.duplicate()
	_override_on = true


static func clear_override() -> void:
	_override = []
	_override_on = false


static func is_enabled(m: Dictionary) -> bool:
	if _override_on:
		return _override.has(str(m.get("id", "")))
	return bool(m.get("enabled", false))


## Enabled modifiers, in data order.
static func enabled() -> Array:
	return all().filter(func(m): return m is Dictionary and is_enabled(m))


## {modifier, left}: the modifier active in campaign `week` ({} if none) and how many weeks
## it still holds counting this one (-1 = to the end of the campaign).
static func active_slot(week: int) -> Dictionary:
	var on: Array = enabled()
	if selection() == "rotation":
		var start: int = int(data().get("rotation_start_week", 1))
		var gap: int = maxi(int(data().get("rotation_gap_weeks", 0)), 0)
		var total: int = 0
		for m in on:
			total += maxi(int(m.get("weeks", 1)), 1) + gap
		if total <= 0 or week < start:
			return {"modifier": {}, "left": 0}
		var pos: int = (week - start) % total
		for m in on:
			var w: int = maxi(int(m.get("weeks", 1)), 1)
			if pos < w:
				return {"modifier": m, "left": w - pos}
			pos -= w + gap
			if pos < 0:
				break  # P9-03: the normal weeks after this season
		return {"modifier": {}, "left": 0}
	for m in on:
		var s: int = int(m.get("start_week", 1))
		var w: int = int(m.get("weeks", 0))
		if week >= s and (w <= 0 or week < s + w):
			return {"modifier": m, "left": -1 if w <= 0 else s + w - week}
	return {"modifier": {}, "left": 0}


static func active(week: int) -> Dictionary:
	return active_slot(week)["modifier"]


static func effects(m: Dictionary) -> Dictionary:
	return m.get("effects", {})


## 1 + pct/100 for a plain % key (never below 0).
static func mult(m: Dictionary, key: String) -> float:
	return maxf(1.0 + float(effects(m).get(key, 0)) / 100.0, 0.0)


## Shop price change in % for an item: the town-event categories (consumable, healing,
## weapon, armor, accessory), so both read the same `price_pct` shape.
static func price_pct(m: Dictionary, item: Dictionary) -> int:
	return TownEventsScript.price_pct(m, item)


## Enemy PV multiplier for an enemy of `family`.
static func enemy_hp_mult(m: Dictionary, family: String) -> float:
	return maxf(1.0 + float(effects(m).get("enemy_hp_pct", {}).get(family, 0)) / 100.0, 0.0)


## Extra Reliquias on every grant (0 = none).
static func reliquias_bonus(m: Dictionary) -> int:
	return maxi(int(effects(m).get("reliquias_bonus", 0)), 0)


static func _more_less(pct: int) -> String:
	return I18n.t("%d%% más") % pct if pct >= 0 else I18n.t("%d%% menos") % -pct


## Plain-language lines for the banner chip's tooltip (Spanish).
static func effect_lines(m: Dictionary) -> PackedStringArray:
	var fx: Dictionary = effects(m)
	var out: PackedStringArray = PackedStringArray()
	if fx.has("light_decay_pct"):
		var p: int = int(fx["light_decay_pct"])
		out.append(I18n.t("La Luz se gasta un %s rápido") % _more_less(p) if p >= 0 else I18n.t("La Luz se gasta un %d%% más despacio") % -p)
	if fx.has("drop_pct"):
		out.append(I18n.t("Los enemigos sueltan botín un %s seguido") % _more_less(int(fx["drop_pct"])))
	if fx.has("loot_pct"):
		out.append(I18n.t("Colones encontrados en expedición: %s") % TownEventsScript._pct_text(int(fx["loot_pct"])))
	if fx.has("stress_pct"):
		out.append(I18n.t("Estrés en expedición: %s") % TownEventsScript._pct_text(int(fx["stress_pct"])))
	for k in fx.get("price_pct", {}):
		out.append("%s, %s: %s" % [I18n.t(TownEventsScript.CATEGORY_SHOP.get(k, "Pulpería")), I18n.t(str(TownEventsScript.CATEGORY_NAMES.get(k, k))), TownEventsScript._pct_text(int(fx["price_pct"][k]))])
	if fx.has("event_gold_pct"):
		out.append(I18n.t("Plata de los sucesos del pueblo: %s") % TownEventsScript._pct_text(int(fx["event_gold_pct"])))
	if fx.has("reliquias_bonus"):
		var r: int = int(fx["reliquias_bonus"])
		out.append(I18n.tn("+%d Reliquia del Abuelo cada vez que se gana alguna", "+%d Reliquias del Abuelo cada vez que se gana alguna", r) % r)
	for fam in fx.get("enemy_hp_pct", {}):
		out.append(I18n.t("PV de %s: %s") % [I18n.t(str(FAMILY_NAMES.get(fam, fam))), TownEventsScript._pct_text(int(fx["enemy_hp_pct"][fam]))])
	return out


## "Quedan N semanas" / "Toda la campaña" for the active slot.
static func left_text(left: int) -> String:
	if left < 0:
		return I18n.t("Toda la campaña")
	return I18n.t("Última semana") if left <= 1 else I18n.t("Quedan %d semanas") % left


## The chip's tooltip: "Title\nbody" (TooltipStyler draws it as a card).
static func tooltip(week: int) -> String:
	var slot: Dictionary = active_slot(week)
	var m: Dictionary = slot["modifier"]
	if m.is_empty():
		return ""
	var lines: PackedStringArray = PackedStringArray([I18n.t("Temporada: %s") % str(m.get("name", "")), str(m.get("desc", ""))])
	lines.append_array(effect_lines(m))
	lines.append(left_text(int(slot["left"])))
	return "\n".join(lines)
