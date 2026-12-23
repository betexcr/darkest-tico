extends "res://scripts/state/run_state.gd"

## Party, currencies, JSON catalogs, expedition mission (in-memory only during play).
## P9-02 (doc 13 §1): this autoload is the top of a chain of scripts, one per part of the game, so every
## caller keeps using `GameState.x`:
##   scripts/state/state_core.gd → hacienda_state.gd → expedition_state.gd → mission_state.gd → quest_state.gd →
##   descent_state.gd → campaign_save.gd → run_state.gd → this file.
## Here: boot, item and hero cards, equipment, story, hints, the dev menu.


const DataLoaderScript := preload("res://scripts/data/data_loader.gd")


const HEROES_PATH := "res://data/heroes.json"

const SKILLS_PATH := "res://data/skills.json"
const ENEMIES_PATH := "res://data/enemies.json"
const ITEMS_PATH := "res://data/items.json"
const CURIOS_PATH := "res://data/curios.json"
const ELEMENT_NAMES := {  # i18n (translated where shown)
	"fuego": "Fuego", "hielo": "Hielo", "rayo": "Rayo", "agua": "Agua",
	"tierra": "Tierra", "viento": "Viento", "sagrado": "Sagrado", "oscuridad": "Oscuridad",
}


# --- Textures ---------------------------------------------------------------------------

## load_texture's cache of pictures read straight from a PNG (not imported yet): path ->
## WeakRef, so one stays only while a node still shows it (P7-06: a strong cache of every
## texture kept each portrait, sprite and enemy ever drawn in memory for the whole session).
## Imported textures need none: ResourceLoader shares a loaded resource while it is in use.
var _tex_cache: Dictionary = {}


# --- Boot -------------------------------------------------------------------------------

func _ready() -> void:
	_load_registries()
	reset_inventory_to_starter()
	StressSystemScript.spike_hook = _on_stress_spike


# --- Telemetry (P5-01; scripts/autoload/telemetry.gd) ----------------------------------------

func _on_stress_spike(hero: Dictionary, result: String) -> void:
	Telemetry.log_event("stress_spike", {"hero": str(hero.get("hero_id", "")), "level": int(hero.get("resolve_level", 0)),
		"result": result, "stress": int(hero.get("stress", 0)), "in_mission": mission_active,
		"light": mission_light if mission_active else -1, "difficulty": str(mission_difficulty.get("id", "")) if mission_active else ""})


## Loading a save or starting over is not income: zero the week's counters.
func reset_week_counters() -> void:
	week_colones_in = 0
	week_colones_out = 0


# --- Boot -------------------------------------------------------------------------------

func _load_registries() -> void:
	var h_data = DataLoaderScript.load_json(HEROES_PATH)
	var s_data = DataLoaderScript.load_json(SKILLS_PATH)
	var e_data = DataLoaderScript.load_json(ENEMIES_PATH)
	if h_data is Dictionary:
		_heroes_by_id = DataLoaderScript.heroes_catalog(h_data)
		_starter_party = h_data.get("starter_party", {})
	if s_data is Dictionary:
		_skills_by_id = DataLoaderScript.skills_catalog(s_data)
	if e_data is Dictionary and e_data.get("enemies") is Dictionary:
		_enemies_by_id = e_data["enemies"] as Dictionary
		_family_names = e_data.get("families", {}) if e_data.get("families", null) is Dictionary else {}
	var i_data = DataLoaderScript.load_json(ITEMS_PATH)
	if i_data is Dictionary:
		for it in i_data.get("items", []):
			if it is Dictionary and it.has("id"):
				_items_by_id[str(it["id"])] = it
				if not it.has("class_only"):  # P9-30: a story's reward is in nobody's shop, loot or gifts
					_item_order.append(str(it["id"]))
		_starter_inventory = i_data.get("starter_inventory", [])
	var c_data = DataLoaderScript.load_json(CURIOS_PATH)
	if c_data is Dictionary:
		for c in c_data.get("curios", []):
			if c is Dictionary and c.has("id"):
				_curios_by_id[str(c["id"])] = c


# --- Items and inventory (P3-09) ---------------------------------------------

func reset_inventory_to_starter() -> void:
	inventory.clear()
	for e in _starter_inventory:
		if e is Dictionary:
			add_item(str(e.get("id", "")), int(e.get("qty", 0)))


# --- Skills -----------------------------------------------------------------------------

## The skill as this hero uses it: data from skills.json, their path's changes (P9-31) and
## their Casa Comunal rank.
## Combat and the action bar read skills through this, never get_skill() directly.
func hero_skill(hero: Dictionary, skill_id: String) -> Dictionary:
	return SkillRanksScript.ranked(base_skill(hero, skill_id), SkillRanksScript.rank(hero, skill_id))


# --- Heroes: catalog, creation, names, art ----------------------------------------------

## New game: four starter heroes, all in the party, plus a fresh recruit pool.
## `random_classes` (a real new campaign, owner 2026-11-20): random classes, always
## `starter_party.warrior` warriors and `starter_party.support` supports, warriors in front.
## Without it (tests, sims) the fixed `starter_party.fixed` classes, so runs stay comparable.
func reset_party_from_catalog(random_classes: bool = false) -> void:
	roster.clear()
	party.clear()
	bonds.clear()
	# Formation order (P1-03a): each starting hero stands in one of their class's positions.
	for id in (starter_class_ids_random() if random_classes else _starter_party.get("fixed", [])):
		var t: Dictionary = _heroes_by_id.get(id, {})
		if not t.is_empty():
			var h: Dictionary = _instantiate_hero(t)
			h["uid"] = _take_uid()
			roster.append(h)
			party.append(h)
	refresh_recruits()
	refresh_feria()
	refresh_taller()
	refresh_mission_offers()
	reset_week_counters()


## Random starting classes: the warriors first (front), then the supports, no class twice.
## Each group is ordered so a hero stands in one of their class's positions where possible.
func starter_class_ids_random() -> Array:
	var out: Array = []
	for role in ["warrior", "support"]:
		var pool: Array = unlocked_class_ids().filter(func(k): return str(_heroes_by_id[k].get("role", "")) == role)
		pool.shuffle()
		var pick: Array = pool.slice(0, int(_starter_party.get(role, 0)))
		# Front-most preferred position first (e.g. Médica Josefina [3, 4] behind a [2, 3, 4]).
		pick.sort_custom(func(a, b): return _front_rank(a) < _front_rank(b))
		out.append_array(pick)
	return out


func _front_rank(class_id: String) -> int:
	var r: Array = _heroes_by_id.get(class_id, {}).get("ranks", [])
	return int(r.min()) if not r.is_empty() else PARTY_SIZE


## P7-05b: after a language change (Settings) the data texts are already re-translated in
## place; a hero's class name is a copy, so it follows here.
func refresh_class_names() -> void:
	for list in [roster, party, recruit_pool, graveyard]:
		for h in list:
			if h is Dictionary and h.has("hero_id") and h.has("sex"):
				var t: Dictionary = get_hero_template(str(h["hero_id"]))
				if not t.is_empty():
					h["class_name"] = class_name_for(t, str(h["sex"]))


## Which art set a hero uses: the class's own (`hero_id`) for its base_sex, `<hero_id>_<sex>`
## for the other one (owner 2026-11-19). Falls back to the base art if that set is missing.
func art_id(h: Dictionary) -> String:
	var hid: String = str(h.get("hero_id", ""))
	var sex: String = str(h.get("sex", ""))
	var base: String = str(get_hero_template(hid).get("base_sex", sex))
	if sex == "" or sex == base:
		return hid
	return "%s_%s" % [hid, sex]


## Loads a texture, imported or not. Art added since the editor last ran (e.g. the P4-24
## other-sex portraits) is a plain PNG with no import yet: ResourceLoader can't see it, so it
## is read straight from the file. Returns null when the file is missing.
func load_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if _tex_cache.has(path):
		var cached = (_tex_cache[path] as WeakRef).get_ref()
		if cached != null:
			return cached
		_tex_cache.erase(path)
	var tex: Texture2D = null
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex != null:
		_tex_cache[path] = weakref(tex)
	return tex


func texture_exists(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


func portrait_path(h: Dictionary) -> String:
	var p: String = "res://assets/portraits/%s.png" % art_id(h)
	if ResourceLoader.exists(p) or FileAccess.file_exists(p):
		return p
	return "res://assets/portraits/%s.png" % str(h.get("hero_id", ""))


## Folder under res://assets/sprites/ with the hero's battle sprites.
func sprite_id(h: Dictionary) -> String:
	var a: String = art_id(h)
	var p: String = "res://assets/sprites/%s/idle.png" % a
	if ResourceLoader.exists(p) or FileAccess.file_exists(p):
		return a
	return str(h.get("hero_id", ""))


# --- Item cards -------------------------------------------------------------------------

## Plain-text tooltip for any item: name, description, and what it does. The item cards
## (`scripts/ui/item_tooltip.gd`) draw the same facts from `item_tooltip_parts`.
func item_tooltip(item_id: String) -> String:
	var p: Dictionary = item_tooltip_parts(item_id)
	if p.is_empty():
		return item_id
	var lines: PackedStringArray = PackedStringArray([str(p["name"]), str(p["description"])])
	var parts: PackedStringArray = PackedStringArray()
	if str(p["slot"]) != "":
		parts.append(str(p["kind"]))
	parts.append_array(PackedStringArray(p["stats"]))
	if not parts.is_empty():
		lines.append(" · ".join(parts))
	lines.append(str(p["where"]))
	lines.append(tr("Compra %d ₡ · Venta %d ₡") % [int(p["price"]), int(p["sell"])])
	return "\n".join(lines)


## The facts an item tooltip shows, split so the UI can lay them out:
## {name, description, kind, slot, stats: Array[String], where, price (list price),
## now (this week's price, town events included), sell}.
const GEAR_STAT_LABELS := {"damage": "Daño", "accuracy": "Precisión", "crit": "Crítico", "dodge": "Esquiva",  # i18n
	"speed": "Velocidad", "hp_max": "PV máx.", "prot": "Protección %", "stress_resist": "Resist. estrés %"}


func item_tooltip_parts(item_id: String) -> Dictionary:
	var it: Dictionary = get_item(item_id)
	if it.is_empty():
		return {}
	var labels: Dictionary = GEAR_STAT_LABELS
	var parts: PackedStringArray = PackedStringArray()
	if bool(it.get("cursed", false)):
		parts.append(tr("Maldito: mucho poder, con su precio"))
	if it.get("curse", null) is Dictionary:  # P9-51: drawbacks that change a rule
		parts.append_array(CurseRulesScript.lines(it["curse"]))
	if is_class_only(item_id):  # P9-30
		parts.append(tr("Solo para: %s") % class_only_name(item_id))
	if is_infernal(item_id):
		parts.append(tr_n("Infernal: cuesta también %d Fragmento Infernal", "Infernal: cuesta también %d Fragmentos Infernales", item_fragmentos(item_id)) % item_fragmentos(item_id))
	var slot_names := {"weapon": tr("Arma"), "armor": tr("Armadura"), "accessory": tr("Accesorio")}
	for k in it.get("bonus", {}):
		parts.append("%s %+d" % [tr(str(labels.get(k, k))), int(it["bonus"][k])])
	if str(it.get("element", "")) != "":
		parts.append(tr("Elemento: %s") % I18n.t(str(ELEMENT_NAMES.get(str(it["element"]), it["element"]))))
	for e in it.get("resist", {}):
		var m: float = float(it["resist"][e])
		parts.append("%s %s" % [tr("Inmune a") if m == 0.0 else (tr("Débil a") if m > 1.0 else tr("Resiste")), I18n.t(str(ELEMENT_NAMES.get(str(e), e)))])
	var SE = load("res://scripts/domain/status_effects.gd")
	for st in it.get("immune", []):
		parts.append(tr("Inmune: %s") % SE.display_name(str(st)))
	var cats: Dictionary = {}
	for c in SE.resist_categories():
		cats[str(c["id"])] = str(c["name"])
	for k in it.get("status_resist", {}):
		parts.append(tr("Resist. %s %+d%%") % [cats.get(k, k), int(it["status_resist"][k])])
	# P8-06: a trinket set piece names its set and what the full set adds.
	var set_def: Dictionary = ItemSetsScript.get_set(str(it.get("set", "")))
	if not set_def.is_empty():
		parts.append(tr("Juego: %s (%s)") % [set_def.get("name", ""), " + ".join(ItemSetsScript.piece_names(str(set_def["id"]), _items_by_id))])
		parts.append(tr("Con %d piezas: %s") % [ItemSetsScript.pieces(set_def), ", ".join(set_bonus_lines(set_def))])
	var oh = it.get("on_hit", null)
	if oh is Dictionary:
		parts.append(tr("Al golpear: %d%% %s") % [int(round(float(oh.get("chance", 1.0)) * 100)), SE.display_name(str(oh.get("status", ""))).to_lower()])
	var ss = it.get("start_status", null)
	if ss is Dictionary:
		parts.append(tr("Empieza cada pelea: %s") % SE.display_name(str(ss.get("status", ""))).to_lower())
	var fx: Dictionary = it.get("effects", {})
	# What a consumable does, in the order the rules apply it (item_effects.gd; owner
	# 2026-11-19: every item says what it does). The validator rejects effect keys not
	# described here (ITEM_EFFECT_KEYS in tools/validate_data.py).
	var who: String = {"ally": tr("un aliado"), "party": tr("toda la cuadrilla"), "enemy": tr("un enemigo")}.get(str(it.get("target", "")), "")
	if fx.has("heal"):
		parts.append(tr("Cura %d PV%s") % [int(fx["heal"]), tr(" a %s") % who if who != "" and str(it.get("target", "")) != "ally" else ""])
	if fx.has("stress"):
		var st: int = int(fx["stress"])
		parts.append((tr("Quita %d de estrés") % -st) if st < 0 else (tr("Suma %d de estrés") % st))
	if fx.has("damage"):
		var dmg: Array = fx["damage"]
		var el: String = str(fx.get("element", ""))
		parts.append(tr("Daño %d–%d%s a %s") % [int(dmg[0]), int(dmg[1]), (tr(" de %s") % [str(I18n.t(str(ELEMENT_NAMES.get(el, el)))).to_lower()]) if el != "" else "", who if who != "" else tr("un enemigo")])
	if fx.has("light"):
		parts.append(tr("Luz %+d") % int(fx["light"]))
	var risk = fx.get("hp_risk", null)
	if risk is Dictionary:
		parts.append(tr("%d%% de que le dé la goma: −%d PV") % [int(round(float(risk.get("chance", 0)) * 100)), int(risk.get("amount", 0))])
	if bool(fx.get("cure_all", false)):
		parts.append(tr("Quita TODOS los males"))
	elif not fx.get("cure", []).is_empty():
		var cn: PackedStringArray = PackedStringArray()
		for c in fx["cure"]:
			cn.append(SE.display_name(str(c)).to_lower())
		parts.append(tr("Quita: %s") % [", ".join(cn)])
	var ap = it.get("effects", {}).get("applies", null)
	if ap is Dictionary:
		var line: String = SE.display_name(str(ap.get("status", "")))
		if float(ap.get("chance", 1.0)) < 1.0:
			line = tr("%d%% de %s") % [int(round(float(ap["chance"]) * 100)), line.to_lower()]
		if int(ap.get("turns", 0)) > 0:
			line += tr_n(" (%d turno)", " (%d turnos)", int(ap["turns"])) % int(ap["turns"])
		var mods: PackedStringArray = PackedStringArray()
		if ap.get("mods") is Dictionary:
			for m in ap["mods"]:
				mods.append(I18n.percents("%+d %s" % [int(ap["mods"][m]), I18n.t(str(SkillRanksScript.MOD_NAMES.get(str(m), str(m))))]))
		parts.append((tr("Al enemigo: ") if str(it.get("target", "")) == "enemy" else tr("Deja ")) + line + (": " + ", ".join(mods) if not mods.is_empty() else ""))
	var keys: Array = it.get("curio_keys", [])
	if not keys.is_empty():
		parts.append(tr("Sirve en: %s") % [", ".join(keys.map(func(c): return str(get_curio(str(c)).get("name", c))))])
	if bool(it.get("scout", false)):
		parts.append(tr("Muestra la vida exacta, los ataques y las debilidades de los enemigos"))
	if who != "" and not fx.is_empty():
		parts.append(tr("Se usa en %s") % who)
	var where: String = {
		"explore": tr("Fuera de combate"), "combat": tr("Solo en combate (gasta el turno)"), "both": tr("Dentro y fuera de combate (en combate gasta el turno)"),
		"curio": tr("Se usa en lugares extraños"), "equip": tr("Arrástralo a un héroe para equiparlo"),
	}.get(str(it.get("usable", "")), "")
	if str(it.get("usable", "")) in ["explore", "both"]:
		where += tr(" · %d uso(s) por héroe en cada lugar") % int(it.get("uses_per_node", 1))
	return {
		"name": str(it.get("name", item_id)),
		"description": str(it.get("description", "")),
		"kind": str(slot_names.get(str(it.get("slot", "")), it.get("slot", ""))) if it.has("slot") else tr("Consumible"),
		"slot": str(it.get("slot", "")),
		"stats": Array(parts),
		"where": where,
		"price": int(it.get("price", 0)),
		"now": item_price(item_id),
		"sell": sell_price(item_id),
	}


# --- Equipment (P3-11): 1 weapon, 1 armor, 2 accessories per hero -----------------

## Which hero slots can hold this item.
func slots_for(item_id: String) -> Array:
	match str(get_item(item_id).get("slot", "")):
		"weapon":
			return ["weapon"]
		"armor":
			return ["armor"]
		"accessory":
			return ["accessory1", "accessory2"]
	return []


## Out of combat anyone may change gear. In combat only the hero whose turn it is
## (equip_turn_hero), and doing so spends that turn (owner 2026-11-08).
func can_change_equipment(hero: Dictionary) -> bool:
	return not equip_locked or (not hero.is_empty() and is_same(hero, equip_turn_hero))


## Equip from the inventory. `slot` "" picks the right (or first free accessory) slot.
## Whatever was in the slot goes back to the inventory. Returns an error, or "".
func equip(hero: Dictionary, item_id: String, slot: String = "") -> String:
	if not can_change_equipment(hero):
		return tr("En combate solo el héroe en turno cambia su equipo (le cuesta el turno).")
	var allowed: Array = slots_for(item_id)
	if allowed.is_empty():
		return tr("Eso no se puede equipar.")
	if item_count(item_id) <= 0:
		return tr("No tienes ese artículo.")
	if bool(hero.get("dead", false)):
		return tr("%s ya no puede equiparse.") % hero.get("name", "?")
	if is_class_only(item_id):
		if str(get_item(item_id)["class_only"]) != str(hero.get("hero_id", "")):
			return tr("Es de la historia de otro oficio: solo %s puede llevarlo.") % class_only_name(item_id)
		for s in EQUIP_SLOTS:
			if s != slot and is_class_only(str(hero.get("equipment", {}).get(s, ""))):
				return tr("%s ya lleva el recuerdo de una historia. Uno pesa bastante.") % hero.get("name", "?")
	if not hero.get("equipment") is Dictionary:
		hero["equipment"] = {}
	var eq: Dictionary = hero["equipment"]
	if slot == "":
		slot = allowed[0]
		for s in allowed:
			if str(eq.get(s, "")) == "":
				slot = s
				break
	if not allowed.has(slot):
		return tr("%s no va en ese espacio.") % get_item(item_id).get("name", item_id)
	remove_item(item_id, 1)
	var old: String = str(eq.get(slot, ""))
	if old != "" and add_item(old, 1) == 0:
		add_item(item_id, 1)
		return tr("No hay espacio en la alforja para guardar %s.") % get_item(old).get("name", old)
	eq[slot] = item_id
	recompute_stats(hero)
	return ""


func unequip(hero: Dictionary, slot: String) -> String:
	if not can_change_equipment(hero):
		return tr("En combate solo el héroe en turno cambia su equipo (le cuesta el turno).")
	var eq = hero.get("equipment", {})
	if not eq is Dictionary or str(eq.get(slot, "")) == "":
		return ""
	var id: String = str(eq[slot])
	if add_item(id, 1) == 0:
		return tr("La alforja está llena.")
	eq.erase(slot)
	recompute_stats(hero)
	return ""


## Trinket sets a hero wears at least one piece of (P8-06), for the hero card:
## [{id, name, worn, pieces, on}].
func hero_sets(hero: Dictionary) -> Array:
	var c: Dictionary = ItemSetsScript.counts(worn_items(hero))
	var out: Array = []
	for sid in c:
		var sd: Dictionary = ItemSetsScript.get_set(str(sid))
		out.append({"id": str(sid), "name": str(sd.get("name", sid)), "worn": int(c[sid]),
			"pieces": ItemSetsScript.pieces(sd), "on": int(c[sid]) >= ItemSetsScript.pieces(sd)})
	return out


## What a full set adds, one short phrase per mod (Spanish).
func set_bonus_lines(set_def: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k in set_def.get("bonus", {}):
		out.append("%s %+d" % [I18n.t(str(GEAR_STAT_LABELS.get(k, k))), int(set_def["bonus"][k])])
	for e in set_def.get("resist", {}):
		var m: float = float(set_def["resist"][e])
		out.append("%s %s" % [tr("inmune a") if m == 0.0 else (tr("débil a") if m > 1.0 else tr("resiste")), I18n.t(str(ELEMENT_NAMES.get(str(e), e)))])
	var cats: Dictionary = {}
	for c in StatusEffectsScript.resist_categories():
		cats[str(c["id"])] = str(c["name"])
	for k in set_def.get("status_resist", {}):
		out.append(tr("Resist. %s %+d%%") % [cats.get(k, k), int(set_def["status_resist"][k])])
	return out


# --- Dev menu (debug builds only, owner 2026-11-19) -------------------------------------

func dev_set_infinite_money(on: bool) -> void:
	dev_infinite_money = on
	if on:
		colones = DEV_MONEY


## Next week without an expedition: the full week change (rest at home, Iglesia/Cantina and
## Clínica stays end, recruits, the town event) as when a party comes back.
func dev_skip_week() -> void:
	end_of_expedition_week(false)
	draw_town_event()


## Puts exactly `n` colones in the bag (turns infinite money off; not counted as the
## week's income or spending).
func dev_set_colones(n: int) -> void:
	dev_infinite_money = false
	var w_in: int = week_colones_in
	var w_out: int = week_colones_out
	colones = maxi(0, n)
	week_colones_in = w_in
	week_colones_out = w_out


## A brand-new campaign, as on the very first run (catalogs, starter alforja, the four starter
## heroes, recruits). The caller takes care of the save.
func dev_reset_campaign() -> void:
	clear_campaign()
	reset_party_from_catalog(true)
	# P7-09: where a campaign starts in the log (telemetry_report.py --targets counts campaigns).
	Telemetry.log_event("campaign_start", {"colones": colones, "roster": roster.size()})


## P9-12a, Otra vuelta: signs `ids` on the campaign that has just started (main.gd saves it).
## Whoever is here has won once, so the tutorial hints count as seen, except the clauses' own.
func sign_clauses(ids: Array) -> void:
	clauses = ClausesScript.clean(ids)
	hints_seen = HintsScript.hints().filter(func(h): return not str(h.get("trigger", "")) in ROUND_HINTS).map(func(h): return str(h.get("id", "")))


## The hint triggers an experienced player has not met yet (P9-12).
const ROUND_HINTS := ["clauses", "descent"]


## GameState as it boots: every variable back to its default (read from a fresh, unattached
## GameState), catalogs loaded, the starter alforja, nobody in the roster. SaveService calls it
## before loading a slot, so nothing stays from another campaign (P9-80).
func clear_campaign() -> void:
	var fresh: Object = get_script().new()
	for p in get_script().get_script_property_list():
		if int(p.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			set(str(p["name"]), fresh.get(str(p["name"])))
	fresh.free()
	Dice.stop()
	_load_registries()
	reset_inventory_to_starter()


## One more resolve level (its XP, as on the victory screen). Returns a message.
func dev_add_resolve(h: Dictionary) -> String:
	var lvl: int = int(h.get("resolve_level", 0))
	if lvl >= ResolveSystemScript.MAX_LEVEL:
		return tr("%s ya está en la resolución máxima.") % h.get("name", "?")
	ResolveSystemScript.grant_xp(h, ResolveSystemScript.xp_for_level(lvl + 1) - int(h.get("resolve_xp", 0)))
	recompute_stats(h)
	return tr("%s sube a resolución %d.") % [h.get("name", "?"), int(h["resolve_level"])]


# --- Regions (P6-01) ----------------------------------------------------------------------

## The regions the hub lists, in campaign order: [{id, path, name, level, unlocked, reason, wip}].
## Regions still being built (wip) are listed only in debug builds.
func region_rows() -> Array:
	var out: Array = []
	for e in RegionProgressScript.entries():
		if not RegionProgressScript.visible(e, OS.is_debug_build()):
			continue
		var path: String = str(e.get("path", ""))
		# P6-42: the Portón names the act its next expedition ends at.
		var rname: String = region_name(str(e.get("id", "")))
		if str(e.get("id", "")) == StoryScript.finale_region() and not next_act().is_empty():
			rname += " — " + str(next_act().get("title", ""))
		out.append({"id": str(e.get("id", "")), "path": path, "name": rname, "act_intro": str(next_act().get("intro", "")) if bool(e.get("final", false)) else "",
			"level": region_level(path), "unlocked": region_unlocked(path), "reason": region_lock_reason(path),
			"wip": bool(e.get("wip", false))})
	return out


func region_unlocked(path: String) -> bool:
	var e: Dictionary = RegionProgressScript.entry_by_path(path)
	return not e.is_empty() and RegionProgressScript.is_unlocked(e, regions_cleared, story_flags)


## Why a region is still closed ("" when open).
func region_lock_reason(path: String) -> String:
	var e: Dictionary = RegionProgressScript.entry_by_path(path)
	if e.is_empty():
		return tr("Esa región no existe.")
	return RegionProgressScript.lock_reason(e, regions_cleared, region_name, region_boss_name, story_flags, _region_story_texts())


## Reasons for story locks (P6-42): the Portón before the key, and after the ending.
func _region_story_texts() -> Dictionary:
	return {
		"final_arc_open": tr("Se abre con la %s completa y %d jefes vencidos.") % [str(StoryScript.portal().get("key_name", tr("llave"))), int(StoryScript.portal().get("clears_needed", 0))],
		StoryScript.CAMPAIGN_WON_FLAG: str(StoryScript.finale().get("sealed_text", "")),
	}


# --- Tutorial hints (P7-02; data/hints.json, scripts/domain/hints.gd) ------------------

## Whether hint cards may show: "Mostrar consejos" on, and not in a `-s` run (Settings).
func hints_enabled() -> bool:
	var st: Node = get_node_or_null("/root/Settings")
	return st != null and st.hints_active()


## The hint `trigger` shows now, marked seen; {} when hints are off or all of its are seen.
func take_hint(trigger: String) -> Dictionary:
	if not hints_enabled():
		return {}
	var h: Dictionary = HintsScript.next_for(trigger, hints_seen)
	if not h.is_empty():
		hints_seen.append(str(h["id"]))
	return h


## A hint that was taken but never shown (its screen closed first) can show again.
func unsee_hint(id: String) -> void:
	hints_seen.erase(id)


## "Reiniciar consejos" (Ajustes): every hint shows again.
func reset_hints() -> void:
	hints_seen.clear()


# --- Diario del abuelo (P6-40) ----------------------------------------------------------

## Diary entries: [{id, title, date, text, region, found, read}].
func journal_entries() -> Array:
	var out: Array = StoryScript.entries(story_flags)
	for e in out:
		e["read"] = bool(journal_read.get(str(e.get("id", "")), false))
	return out


func journal_unread_count() -> int:
	return journal_entries().filter(func(e): return bool(e["found"]) and not bool(e["read"])).size()


func mark_journal_read() -> void:
	for e in journal_entries():
		if bool(e["found"]):
			journal_read[str(e["id"])] = true


## P6-41: the three ritual components, each {id, name, text, regions, min_difficulty, found}.
func portal_components() -> Array:
	var out: Array = []
	for c in StoryScript.components():
		var e: Dictionary = (c as Dictionary).duplicate()
		e["found"] = bool(story_flags.get(StoryScript.component_flag(str(c.get("id", ""))), false))
		out.append(e)
	return out


func portal_key_complete() -> bool:
	return StoryScript.key_complete(story_flags)


## The final arc can start (P6-42 builds it): the key plus enough region bosses beaten.
func final_arc_open() -> bool:
	return StoryScript.final_arc_open(story_flags, RegionProgressScript.cleared_count(regions_cleared))


# --- Final arc (P6-42) -------------------------------------------------------------------

## The next act of the final arc ({} when they are all beaten).
func next_act() -> Dictionary:
	return StoryScript.next_act(story_flags)


## The endings with whether each can be chosen (some need every memory of the abuelo).
func available_endings() -> Array:
	return StoryScript.endings(story_flags)


## The heir's choice at the end of the final arc. Applies its effects and closes the Portón.
## Returns the ending ({} if it can't be chosen now).
func choose_ending(ending_id: String) -> Dictionary:
	if not finale_pending():
		return {}
	var pick: Dictionary = {}
	for e in available_endings():
		if str(e.get("id", "")) == ending_id and bool(e.get("available", false)):
			pick = e
	if pick.is_empty():
		return {}
	colones = maxi(0, colones + int(pick.get("colones", 0)))
	colones = maxi(0, int(round(colones * (1.0 + float(pick.get("colones_pct", 0)) / 100.0))))
	if bool(pick.get("end_mutations", false)):
		story_flags[StoryScript.PACT_ENDED_FLAG] = true
	story_flags[StoryScript.ending_flag(ending_id)] = true
	story_flags[StoryScript.CAMPAIGN_WON_FLAG] = true
	story_flags.erase(StoryScript.FINALE_PENDING_FLAG)
	_record_win(ending_id)
	return pick


## P9-12a: the win goes in the records with its Condena, where it outlives this campaign.
func _record_win(ending_id: String) -> void:
	var wins: Array = Records.get_record("wins", [])
	wins.append({"ending": ending_id, "condena": ClausesScript.condena(clauses), "clauses": clauses.duplicate(),
		"week": week, "at": int(Time.get_unix_time_from_system())})
	Records.set_record("wins", wins)


## Mutations in force in a region (none until it is cleared), for the hub and the map.
func region_mutations(region_id: String) -> Array:
	return StoryScript.active_mutations(region_id, _region_is_cleared, story_flags)
