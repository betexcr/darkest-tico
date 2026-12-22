extends Node

## GameState, layer 1 of 7 (P9-02, doc 13 §1): the campaign and expedition state every layer shares,
## and the items, heroes, regions and ledger helpers the layers above call. Each layer extends the one
## below and may only call down; a helper that a lower layer needs moves down here.


const StoryScript := preload("res://scripts/domain/story.gd")
const ExpeditionLoaderScript := preload("res://scripts/domain/expedition_loader.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const TownEventsScript := preload("res://scripts/domain/town_events.gd")
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const BuildingUpgradesScript := preload("res://scripts/domain/building_upgrades.gd")
const GearRanksScript := preload("res://scripts/domain/gear_ranks.gd")
const ModifiersScript := preload("res://scripts/domain/modifiers.gd")
const ItemSetsScript := preload("res://scripts/domain/item_sets.gd")
const SpecializationsScript := preload("res://scripts/domain/specializations.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")
const ResidentsScript := preload("res://scripts/domain/residents.gd")
const CurseRulesScript := preload("res://scripts/domain/curse_rules.gd")
const BondsScript := preload("res://scripts/domain/bonds.gd")
const ClausesScript := preload("res://scripts/domain/clauses.gd")


const EQUIP_SLOTS := ["weapon", "armor", "accessory1", "accessory2"]
const PARTY_SIZE := 4
## EBAIS (hub clinic): colones per missing HP, with a minimum per visit.
## Items sell for half their buying price (owner, 2026-11-07).


## Colones gained / spent since the last week ended (P5-01 telemetry; saved).
var week_colones_in: int = 0
var week_colones_out: int = 0
## Every change goes through the setter, so the week's money in and out is counted without
## touching the many places that pay or charge.
var colones: int = BalanceScript.int_of("hub.start_colones"):
	set(v):
		if dev_infinite_money:
			colones = DEV_MONEY
			return
		if v > colones:
			week_colones_in += v - colones
		elif v < colones:
			week_colones_out += colones - v
		colones = v


# --- Balance limits and prices (data/balance.json, P1-06) ---------------------------

## Alforja slots: the base plus the Pulpería's Despensa Central (P6-50).
func inventory_slots() -> int:
	return BalanceScript.int_of("limits.inventory_slots") + int(upgrade_effect("pulperia", "extra_inventory"))


func light_max() -> int:
	return BalanceScript.int_of("light.max")


# --- Campaign state ---------------------------------------------------------------------

var week: int = 1
## P9-12a, Otra vuelta: ids of the clauses signed when this campaign started ([] = a first round;
## saved). Rules: scripts/domain/clauses.gd.
var clauses: Array = []


var _heroes_by_id: Dictionary = {}

var _skills_by_id: Dictionary = {}

var _enemies_by_id: Dictionary = {}


## Every hero the player owns (max roster_cap()).
var roster: Array = []
## Heroes going on the next/current expedition, in rank order (max PARTY_SIZE).
## Same dictionaries as in `roster`, so combat changes show up in both.
var party: Array = []
## Candidates at the Terminal de Buses, refreshed every week.
var recruit_pool: Array = []
var _next_uid: int = 1
## P9-11c: compadres and pleitos, "uidA:uidB" -> kind (scripts/domain/bonds.gd; saved).
var bonds: Dictionary = {}
## True while a fight is on: only `equip_turn_hero` may change equipment, and it costs
## their turn (owner 2026-11-08; before that gear was fully locked in combat).
var equip_locked: bool = false
## The hero waiting for orders during a fight ({} otherwise).
var equip_turn_hero: Dictionary = {}


# --- Expedition state (cleared on load) -------------------------------------------------

## Expedition: not persisted mid-mission (cleared on load).

var mission_active: bool = false


# --- Story and progress -----------------------------------------------------------------

## P6-01: region id -> {difficulty id: times its boss was beaten}. Opens the next regions.
var regions_cleared: Dictionary = {}
## P6-40: story flags (flag -> true), e.g. frag_<region> once that boss's memory is found.
## Later story beats (P6-41 portal key) add their own flags here.
var story_flags: Dictionary = {}
## P6-40: Diario del abuelo entries already opened (entry id -> true), for the "new" mark.
var journal_read: Dictionary = {}
## P7-02: tutorial hints already shown (ids from data/hints.json), so each shows once.
var hints_seen: Array = []
## P9: what the hacienda remembers (Bitácora, Cementerio, Bestiario); scripts/domain/records.gd.
var records: Dictionary = RecordsScript.fresh()
## P9-41: what the town's residents have told and been answered; scripts/domain/residents.gd.
var residents: Dictionary = ResidentsScript.fresh()


# --- Catalogs and inventory -------------------------------------------------------------

## Enemy family id -> Spanish name (data/enemies.json "families", P6-03).
var _family_names: Dictionary = {}

## Carried items, one entry per inventory slot: {"id": String, "qty": int} (P3-09).
var inventory: Array = []
var _items_by_id: Dictionary = {}
var _item_order: Array = []
var _starter_inventory: Array = []
## heroes.json `starter_party`: how many random warriors / supports a new campaign starts with.
var _starter_party: Dictionary = {}
var _curios_by_id: Dictionary = {}


# --- Expedition state (cleared on load) -------------------------------------------------

## What this expedition earned (victory screen): colones by source, items found, fights won.
var mission_ledger: Dictionary = {}


# --- Hacienda state ---------------------------------------------------------------------

## Town events (docs/02 §12, data/town_events.json): the event of this week ("" = none),
## whether the hub already showed it, the shuffled deck, once-only events already seen.
var active_event_id: String = ""
var event_seen: bool = true
var event_deck: Array = []
var events_done_once: Array = []
## Per-week flags: first discounted buy used, offer taken, resurrection done.
var event_flags: Dictionary = {}
## Reliquias del Abuelo (P3-16, doc 02 §11): the material building upgrades cost, with colones.
var reliquias: int = 0
## Fragmentos Infernales (P6-05, doc 04 §1.3): the late-game material, a hacienda counter like the Reliquias.
var fragmentos: int = 0
## Bought building-upgrade levels {building: {track: level}} (data/upgrades.json).
var building_levels: Dictionary = {}
## Fallen heroes (for Día de los Difuntos) and items taken by the Ladrón de gallinas.
var graveyard: Array = []
## What the drawn event did right away (shown on the hub's event card).
var event_report: PackedStringArray = PackedStringArray()


# --- Items and inventory (P3-09) ---------------------------------------------

func get_item(item_id: String) -> Dictionary:
	return _items_by_id.get(item_id, {})


## Item ids in data-file order (shop listing).
func all_item_ids() -> Array:
	return _item_order.duplicate()


func item_count(item_id: String) -> int:
	var n: int = 0
	for slot in inventory:
		if str(slot["id"]) == item_id:
			n += int(slot["qty"])
	return n


## Adds up to `qty`, filling existing stacks first. Returns how many fit.
func add_item(item_id: String, qty: int) -> int:
	var item: Dictionary = get_item(item_id)
	if item.is_empty() or qty <= 0:
		return 0
	var stack: int = maxi(int(item.get("max_stack", 1)), 1)
	var left: int = qty
	for slot in inventory:
		if left <= 0:
			break
		if str(slot["id"]) == item_id and int(slot["qty"]) < stack:
			var put: int = mini(stack - int(slot["qty"]), left)
			slot["qty"] = int(slot["qty"]) + put
			left -= put
	while left > 0 and inventory.size() < inventory_slots():
		var put2: int = mini(stack, left)
		inventory.append({"id": item_id, "qty": put2})
		left -= put2
	return qty - left


func remove_item(item_id: String, qty: int = 1) -> bool:
	if item_count(item_id) < qty:
		return false
	var left: int = qty
	for k in range(inventory.size() - 1, -1, -1):
		if left <= 0:
			break
		var slot: Dictionary = inventory[k]
		if str(slot["id"]) != item_id:
			continue
		var take: int = mini(int(slot["qty"]), left)
		slot["qty"] = int(slot["qty"]) - take
		left -= take
		if int(slot["qty"]) <= 0:
			inventory.remove_at(k)
	return true


## Shop price this week (town events: discounts, surcharges, first-buy deal; at the Feria
## Nocturna, less its Cadena de Comerciantes upgrade, P3-05b).
func item_price(item_id: String) -> int:
	var item: Dictionary = get_item(item_id)
	var ev: Dictionary = active_event()
	# P8-06: the season's price_pct adds to the town event's.
	var pct: int = TownEventsScript.price_pct(ev, item) + ModifiersScript.price_pct(active_modifier(), item)
	pct = ResidentsScript.with_sale(pct, ResidentsScript.sale_pct(residents, shop_of(item_id), week))  # P9-41
	var fb: int = TownEventsScript.first_buy_pct(ev, item)
	if fb != 0 and not bool(event_flags.get("first_buy_used", false)):
		pct += fb
	# Cadena de Comerciantes (Feria) / Cuenta en la Pulpería (P6-50); the Taller's
	# cost_discount is for ranks, not its shelf.
	var shop: String = shop_of(item_id)
	var up: float = 1.0 - upgrade_effect(shop, "cost_discount") if shop in ["feria", "pulperia"] else 1.0
	return maxi(int(round(int(item.get("price", 0)) * (1.0 + pct / 100.0) * up * ClausesScript.up(clauses, "cost_pct"))), 0)


## Which hub shop sells an item (P4-18, owner 2026-11-17; P3-05a, owner 2026-11-20): the
## Taller de Herrería y Carretas sells weapons and armor, the Feria Nocturna accessories
## (a few each week), the Pulpería everything else.
func shop_of(item_id: String) -> String:
	if not is_equipment(item_id):
		return "pulperia"
	return "feria" if is_accessory(item_id) else "taller"


func is_accessory(item_id: String) -> bool:
	return str(get_item(item_id).get("slot", "")) == "accessory"


## Cursed trinkets (P3-05b): a strong bonus and a real drawback; only the Feria sells them.
func is_cursed(item_id: String) -> bool:
	return bool(get_item(item_id).get("cursed", false))


# --- Skills -----------------------------------------------------------------------------

func get_skill(skill_id: String) -> Dictionary:
	return _skills_by_id.get(skill_id, {})


## The skill as this hero knows it at rank 1: the data, with their path's changes (P9-31).
func base_skill(hero: Dictionary, skill_id: String) -> Dictionary:
	return SpecializationsScript.changed(get_skill(skill_id), SpecializationsScript.of(hero))


# --- Heroes: catalog, creation, names, art ----------------------------------------------

func get_hero_template(hero_id: String) -> Dictionary:
	return _heroes_by_id.get(hero_id, {})


## The class's name for a man or a woman ("Campesino Machetero" / "Campesina Machetera").
static func class_name_for(template: Dictionary, sex: String) -> String:
	var cn = template.get("class_names", {})
	if cn is Dictionary and cn.has(sex):
		return str(cn[sex])
	return str(template.get("name", ""))


## Names of every hero the player has, has had (graveyard) or is offered right now.
func _names_in_use() -> Dictionary:
	var used: Dictionary = {}
	for list in [roster, recruit_pool, graveyard]:
		for h in list:
			if h is Dictionary:
				used[str(h.get("name", ""))] = true
	return used


## A name from the class list for that sex that nobody uses yet (any of them if all are taken).
func _fresh_name(template: Dictionary, sex: String) -> String:
	var names: Array = template.get("names_" + sex, template.get("names", []))
	if names.is_empty():
		return str(template.get("name", "???"))
	var used: Dictionary = _names_in_use()
	var free: Array = names.filter(func(n): return not used.has(str(n)))
	var pool: Array = free if not free.is_empty() else names
	return str(pool[randi() % pool.size()])


func _take_uid() -> int:
	_next_uid += 1
	return _next_uid - 1


## Heroes are men or women (owner 2026-11-19): `sex` "m" | "f", 50/50. The name comes from
## the class's names_m / names_f and skips names already in use; the class name, portrait and
## battle sprites follow the sex (see art_id).
func _instantiate_hero(template: Dictionary, sex: String = "") -> Dictionary:
	var hp_max: int = int(template.get("hp_max", 20))
	if sex != "m" and sex != "f":
		sex = "m" if randf() < 0.5 else "f"
	return {
		"uid": 0,
		"hero_id": template.get("id", ""),
		"sex": sex,
		"name": _fresh_name(template, sex),
		"class_name": class_name_for(template, sex),
		"class_id": template.get("class_id", ""),
		"hp_max": hp_max,
		"hp": hp_max,
		"stress_max": BalanceScript.int_of("stress.colapso"),
		"stress": 0,
		"speed": int(template.get("speed", 3)),
		"accuracy": int(template.get("accuracy", 5)),
		"dodge": int(template.get("dodge", 5)),
		"crit": int(template.get("crit", 5)),
		"resolve_level": int(template.get("resolve_level", 0)),
		"resolve_xp": ResolveSystemScript.xp_for_level(int(template.get("resolve_level", 0))),
		"skill_ids": template.get("skill_ids", []).duplicate(),
		# P3-17: a recruit knows the class's 4; the other 3 are learned at the Casa Comunal.
		"skill_known": template.get("skill_ids", []).duplicate(),
		"skill_ranks": {},
		"spec": "",  # P9-31: the path chosen at the Casa Comunal
		"camp_skill_ids": template.get("camp_skill_ids", []).duplicate(),
		# P3-13: 3 of the 6 class camp skills; the Guardabosques teaches the rest.
		"camp_known": CampingSystemScript.starting_known(str(template.get("class_id", ""))),
		"camp_fixed": "",
		"camp_buffs": [],
		"al_borde": false,
		"borde_checks": 0,
		"dead": false,
		"affliction_id": "",
		"virtud_id": "",
		"equipment": {},
		"prot": 0,
		"dmg_bonus": 0,
		"stress_resist": 0,
		"element": "",
		"resist": {},
		"immune": [],
		"status_resist": template.get("status_resist", {}).duplicate(),
	}


# --- Equipment (P3-11): 1 weapon, 1 armor, 2 accessories per hero -----------------

func is_equipment(item_id: String) -> bool:
	return str(get_item(item_id).get("usable", "")) == "equip"


## Item dictionaries a hero wears, one per filled slot.
func worn_items(hero: Dictionary) -> Array:
	var out: Array = []
	var eq = hero.get("equipment", {})
	if eq is Dictionary:
		for slot in eq:
			var it: Dictionary = get_item(str(eq[slot]))
			if not it.is_empty():
				out.append(it)
	return out


## Rebuilds a hero's combat stats from the class template plus equipment and path (P9-31).
## Sets accuracy, crit, dodge, speed, hp_max (HP clamped), prot (%), dmg_bonus,
## stress_resist (%), element (weapon), resist {element: mult}, immune [ailments].
func recompute_stats(hero: Dictionary) -> void:
	var t: Dictionary = get_hero_template(str(hero.get("hero_id", "")))
	if t.is_empty():
		return
	var stats: Dictionary = {
		"accuracy": int(t.get("accuracy", 5)), "crit": int(t.get("crit", 5)), "dodge": int(t.get("dodge", 5)),
		"speed": int(t.get("speed", 3)), "hp_max": int(t.get("hp_max", 20)),
		"prot": 0, "damage": 0, "stress_resist": 0,
	}
	var resist: Dictionary = {}
	var immune: Array = []
	# Status resistances in % (data/statuses.json resist_categories): class base + equipment.
	var sres: Dictionary = {}
	var base_res = t.get("status_resist", {})
	if base_res is Dictionary:
		for k in base_res:
			sres[k] = int(base_res[k])
	# Resolve level (docs/01 §6): + resistances per level.
	var lvl: int = int(hero.get("resolve_level", 0))
	for k in ResolveSystemScript.cfg().get("resist_per_level", {}):
		sres[k] = int(sres.get(k, 0)) + ResolveSystemScript.resist_bonus(lvl, str(k))
	var element: String = ""
	var scout: bool = false
	var on_hit: Array = []
	var start_status: Array = []
	var eq = hero.get("equipment", {})
	if eq is Dictionary:
		for slot in eq:
			var item: Dictionary = get_item(str(eq[slot]))
			for k in item.get("bonus", {}):
				stats[k] = int(stats.get(k, 0)) + int(item["bonus"][k])
			for e in item.get("resist", {}):
				resist[e] = float(resist.get(e, 1.0)) * float(item["resist"][e])
			for st in item.get("immune", []):
				if not immune.has(st):
					immune.append(st)
			for k in item.get("status_resist", {}):
				sres[k] = int(sres.get(k, 0)) + int(item["status_resist"][k])
			if str(slot) == "weapon":
				element = str(item.get("element", ""))
				if item.get("on_hit", null) is Dictionary:
					on_hit.append(item["on_hit"])
			if item.get("start_status", null) is Dictionary:
				start_status.append(item["start_status"])
			if bool(item.get("scout", false)):
				scout = true
		# P8-06: trinket sets, when enough pieces are worn (data/item_sets.json).
		for st_def in ItemSetsScript.active(worn_items(hero)):
			for k in st_def.get("bonus", {}):
				stats[k] = int(stats.get(k, 0)) + int(st_def["bonus"][k])
			for e in st_def.get("resist", {}):
				resist[e] = float(resist.get(e, 1.0)) * float(st_def["resist"][e])
			for k in st_def.get("status_resist", {}):
				sres[k] = int(sres.get(k, 0)) + int(st_def["status_resist"][k])
		# P3-05d: the Taller's weapon / armor rank, while something is worn in that slot.
		for kind in GearRanksScript.KINDS:
			if str(eq.get(kind, "")) != "":
				var gb: Dictionary = GearRanksScript.bonus(kind, GearRanksScript.rank(hero, kind))
				for k in gb:
					stats[k] = int(stats.get(k, 0)) + int(gb[k])
	# P9-31: the path the hero chose at the Casa Comunal.
	var spec: Dictionary = SpecializationsScript.of(hero)
	for k in spec.get("bonus", {}):
		stats[k] = int(stats.get(k, 0)) + int(spec["bonus"][k])
	for k in spec.get("status_resist", {}):
		sres[k] = int(sres.get(k, 0)) + int(spec["status_resist"][k])
	for k in ["accuracy", "crit", "dodge", "speed", "hp_max"]:
		hero[k] = stats[k]
	hero["hp_max"] = maxi(int(hero["hp_max"]), 1)
	hero["hp"] = mini(int(hero.get("hp", hero["hp_max"])), int(hero["hp_max"]))
	hero["prot"] = clampi(int(stats["prot"]), 0, BalanceScript.int_of("combat.prot_cap"))
	hero["dmg_bonus"] = int(stats["damage"])
	hero["stress_resist"] = clampi(int(stats["stress_resist"]), BalanceScript.int_of("stress.stress_resist_min"), BalanceScript.int_of("stress.stress_resist_max"))
	hero["element"] = element
	hero["resist"] = resist
	hero["immune"] = immune
	for k in sres:
		sres[k] = clampi(int(sres[k]), 0, BalanceScript.int_of("stress.status_resist_cap"))
	hero["status_resist"] = sres
	hero["on_hit"] = on_hit
	hero["curse"] = CurseRulesScript.merge(worn_items(hero))
	hero["start_status"] = start_status + CurseRulesScript.start_statuses(hero["curse"])
	hero["scout"] = scout


# --- Dev menu (debug builds only, owner 2026-11-19) -------------------------------------

## Infinite money: every price is paid and the bank stays at DEV_MONEY. Not saved.
const DEV_MONEY := 999999
var dev_infinite_money: bool = false


# --- Building upgrades + Reliquias del Abuelo (P3-14/P3-16/P3-18/P3-21) ----------------

## Current value of an upgrade effect at a building (0 when the building has no such track).
func upgrade_effect(building_id: String, effect: String) -> float:
	return BuildingUpgradesScript.effect_value(building_levels, building_id, effect)


# --- Mission ledger (victory screen) ----------------------------------------------------

## Victory-screen bookkeeping. kind: a counter in mission_ledger ("fights", "curios"…).
func ledger_add(kind: String, amount: int = 1) -> void:
	if mission_active:
		mission_ledger[kind] = int(mission_ledger.get(kind, 0)) + amount


func ledger_item(item_id: String, qty: int) -> void:
	if mission_active and qty > 0:
		var items: Dictionary = mission_ledger.get("items", {})
		items[item_id] = int(items.get(item_id, 0)) + qty
		mission_ledger["items"] = items


# --- Regions (P6-01) ----------------------------------------------------------------------

func _region_is_cleared(region_id: String) -> bool:
	return RegionProgressScript.is_cleared(regions_cleared, region_id)


func region_name(id: String) -> String:
	var e: Dictionary = RegionProgressScript.entry_by_id(id)
	return str(ExpeditionLoaderScript.load_region(str(e.get("path", ""))).get("name", id)) if not e.is_empty() else id


## The catalog row of an enemy ({} if unknown): name, family, skills… as in data/enemies.json.
func enemy_data(id: String) -> Dictionary:
	var e = _enemies_by_id.get(id, {})
	return e if e is Dictionary else {}


## Every enemy, in the catalog's order (don't write to it).
func enemy_catalog() -> Dictionary:
	return _enemies_by_id


func region_boss_name(id: String) -> String:
	var e: Dictionary = RegionProgressScript.entry_by_id(id)
	return str(ExpeditionLoaderScript.load_region(str(e.get("path", ""))).get("boss_name", tr("su jefe"))) if not e.is_empty() else tr("su jefe")


## A region the player may start an expedition in: listed, visible here and unlocked.
func is_region_playable(path: String) -> bool:
	var e: Dictionary = RegionProgressScript.entry_by_path(path)
	return not e.is_empty() and RegionProgressScript.visible(e, OS.is_debug_build()) \
		and RegionProgressScript.is_unlocked(e, regions_cleared, story_flags)


## Records a boss beaten in `region_id` at `difficulty_id`; returns the names of regions it opened.
func record_region_clear(region_id: String, difficulty_id: String) -> PackedStringArray:
	# P6-42: the final arc is not a regular clear: beating an act's boss moves the story on.
	if region_id != "" and region_id == StoryScript.finale_region():
		var act: Dictionary = StoryScript.next_act(story_flags)
		if not act.is_empty():
			story_flags[StoryScript.act_flag(str(act.get("id", "")))] = true
		if StoryScript.next_act(story_flags).is_empty():
			story_flags[StoryScript.FINALE_PENDING_FLAG] = true
		return PackedStringArray()
	var before: Array = RegionProgressScript.entries().filter(func(e): return RegionProgressScript.is_unlocked(e, regions_cleared, story_flags))
	var c: Dictionary = regions_cleared.get(region_id, {}) if regions_cleared.get(region_id, null) is Dictionary else {}
	c[difficulty_id] = int(c.get(difficulty_id, 0)) + 1
	regions_cleared[region_id] = c
	story_flags[StoryScript.fragment_flag(region_id)] = true
	# P6-41: ritual components for the Llave del Portón (Veterano or harder bosses).
	var diff_ids: Array = ResolveSystemScript.difficulties().map(func(d): return str(d.get("id", "")))
	for comp in StoryScript.components_for_clear(region_id, difficulty_id, diff_ids):
		story_flags[StoryScript.component_flag(str(comp.get("id", "")))] = true
	if StoryScript.key_complete(story_flags):
		story_flags["porton_key"] = true
	if StoryScript.final_arc_open(story_flags, RegionProgressScript.cleared_count(regions_cleared)):
		story_flags["final_arc_open"] = true
	var opened: PackedStringArray = PackedStringArray()
	for e in RegionProgressScript.entries():
		if not before.has(e) and RegionProgressScript.is_unlocked(e, regions_cleared, story_flags) \
				and RegionProgressScript.visible(e, OS.is_debug_build()):
			opened.append(region_name(str(e.get("id", ""))))
	return opened


# --- Diario del abuelo (P6-40) ----------------------------------------------------------

## The chapter the campaign is in ({id, title, text}).
func current_chapter() -> Dictionary:
	return StoryScript.chapter_for(RegionProgressScript.cleared_count(regions_cleared))


# --- Final arc (P6-42) -------------------------------------------------------------------

## Every act beaten and no ending chosen yet: main.gd shows the ending screen.
func finale_pending() -> bool:
	return bool(story_flags.get(StoryScript.FINALE_PENDING_FLAG, false))


# --- Modo Pura Vida + town events (docs/02 §12, data/town_events.json) ---------------

func active_event() -> Dictionary:
	return TownEventsScript.get_event(active_event_id)


## P8-06: the live-ops season of this campaign week ({} = none; data/modifiers.json). It
## follows `week` only, so it needs nothing in the save.
func active_modifier() -> Dictionary:
	return ModifiersScript.active(week)


## What a service of the town costs this week, as a multiplier: the town event times the clauses.
func service_mult(service: String) -> float:
	return TownEventsScript.service_mult(active_event(), service) * ClausesScript.up(clauses, "cost_pct")


# --- Bonds between heroes (P9-11c, scripts/domain/bonds.gd) ------------------------------

## The bond between two heroes: "compadres", "pleito" or "".
func bond_between(a: Dictionary, b: Dictionary) -> String:
	return BondsScript.between(bonds, a, b)


## Every bond of `hero` with somebody in the hacienda: [{hero, kind}].
func bonds_of(hero: Dictionary) -> Array:
	return BondsScript.of(bonds, hero, roster)
