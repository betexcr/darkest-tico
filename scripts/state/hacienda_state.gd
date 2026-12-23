extends "res://scripts/state/state_core.gd"

## GameState, layer 2 of 9 (P9-02, doc 13 §1): the hacienda between expeditions. Shops and their weekly
## stock, skills and gear ranks, recruits, the party, EBAIS, bookings, building upgrades, the week, town events.


const ClassUnlocksScript := preload("res://scripts/domain/class_unlocks.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const SkillRanksScript := preload("res://scripts/domain/skill_ranks.gd")
const SkillLoadoutScript := preload("res://scripts/domain/skill_loadout.gd")
const HubActivitiesScript := preload("res://scripts/domain/hub_activities.gd")
const QuirksScript := preload("res://scripts/domain/quirks.gd")
const FeriaScript := preload("res://scripts/domain/feria.gd")
const HeroNamesScript := preload("res://scripts/domain/hero_names.gd")


# --- Balance limits and prices (data/balance.json, P1-06) ---------------------------

## The hacienda's beds: the Terminal's Dormitorios de Cuadrilla (P6-50, data/upgrades.json).
func roster_cap() -> int:
	return maxi(int(upgrade_effect("terminal", "roster_cap")) - ClausesScript.total(clauses, "beds"), PARTY_SIZE)


## Weekly candidates at the Terminal: the base plus Rutas Regionales (P6-50).
func recruit_pool_size() -> int:
	return BalanceScript.int_of("limits.recruit_pool") + int(upgrade_effect("terminal", "extra_recruits"))


func graveyard_cap() -> int:
	return BalanceScript.int_of("limits.graveyard_cap")


# --- Campaign state ---------------------------------------------------------------------

## Feria Nocturna (P3-05a): this week's accessories on the stall (ids, one of each).
var feria_stock: Array = []
## The Taller's weapons and armor this week (P3-05e, owner 2026-11-22): ids, one of each.
var taller_stock: Array = []
## Short report of what happened at the end of the last expedition (hub status line).
var last_week_report: String = ""


# --- Hacienda state ---------------------------------------------------------------------

## Modo Pura Vida (Darkest Dungeon's Radiant mode): faster XP, heroes accept easier expeditions.
var radiant_mode: bool = false
var stolen_items: Array = []


# --- Telemetry (P5-01; scripts/autoload/telemetry.gd) ----------------------------------------

## Money in and out during the week that just ended; the counters start again.
func _log_week(fallen: int, busy: int) -> void:
	Telemetry.log_event("week", {"colones": colones, "colones_in": week_colones_in, "colones_out": week_colones_out,
		"roster": roster.size(), "fallen": fallen, "busy": busy, "event": active_event_id})
	week_colones_in = 0
	week_colones_out = 0


# --- Items and inventory (P3-09) ---------------------------------------------

const SHOP_NAMES := {"pulperia": "La pulpería", "taller": "El taller", "feria": "La Feria Nocturna"}  # i18n
## What each shop buys back, for the "wrong shop" message.
const SHOP_BUYS := {"pulperia": "consumibles", "taller": "armas y armaduras", "feria": "accesorios"}  # i18n


## Why its shop won't sell this now ("" if it will).
func buy_block_reason(item_id: String) -> String:
	var ev: Dictionary = active_event()
	var shop: String = shop_of(item_id)
	if TownEventsScript.is_closed(ev, shop + "_compra"):
		return (tr("%s está cerrado esta semana (%s).") if shop == "taller" else tr("%s está cerrada esta semana (%s).")) % [I18n.t(str(SHOP_NAMES[shop])), ev.get("name", "")]
	if shop == "feria" and not feria_stock.has(item_id):
		return tr("La Feria Nocturna no trae %s esta semana.") % get_item(item_id).get("name", item_id)
	if shop == "taller" and not taller_stock.has(item_id):
		return tr("El taller no tiene %s esta semana.") % get_item(item_id).get("name", item_id)
	if TownEventsScript.is_blocked(ev, item_id):
		return tr("Esta semana no se vende %s (%s).") % [get_item(item_id).get("name", item_id), ev.get("name", "")]
	return ""


## Buys one at its shop (Pulpería or Taller). Returns a message for the hub status line.
func buy_item(item_id: String) -> String:
	var item: Dictionary = get_item(item_id)
	if item.is_empty():
		return tr("Ese artículo no existe.")
	var why: String = buy_block_reason(item_id)
	if why != "":
		return why
	var price: int = item_price(item_id)
	if colones < price:
		return tr("No alcanza: %s cuesta %d ₡.") % [item.get("name", item_id), price]
	var frag: int = item_fragmentos(item_id)
	if fragmentos < frag:
		return tr("Faltan Fragmentos Infernales: %s cuesta %d (hay %d).") % [item.get("name", item_id), frag, fragmentos]
	if add_item(item_id, 1) == 0:
		return tr("No cabe más en la alforja.")
	colones -= price
	fragmentos -= frag
	if shop_of(item_id) == "feria":
		feria_stock.erase(item_id)
	elif shop_of(item_id) == "taller":
		taller_stock.erase(item_id)
	if TownEventsScript.first_buy_pct(active_event(), item) != 0:
		event_flags["first_buy_used"] = true
	return tr("Compraste %s (-%d ₡).") % [item.get("name", item_id), price]


## Fragmentos Infernales an infernal piece costs on top of its colones (P6-50; 0 for the rest).
func item_fragmentos(item_id: String) -> int:
	return int(get_item(item_id)["fragmentos"]) if get_item(item_id).has("fragmentos") else 0  # structural: none unless listed


func is_infernal(item_id: String) -> bool:
	return item_fragmentos(item_id) > 0


## P6-50 late gear: `n` infernal pieces from `pool` not already in `stock` (no repeats).
func _late_gear(pool: Array, stock: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var rest: Array = pool.filter(func(it): return not stock.has(str(it["id"])))
	var out: Array = []
	for _k in mini(n, rest.size()):
		var it: Dictionary = rest.pop_at(rng.randi() % rest.size())
		out.append(str(it["id"]))
	return out


## Infernal equipment of a shop (`slot` "" = any of its slots).
func _infernal_pool(shop: String) -> Array:
	var out: Array = []
	for id in all_item_ids():
		if is_equipment(str(id)) and is_infernal(str(id)) and shop_of(str(id)) == shop:
			out.append(get_item(str(id)))
	return out


## A new stall for the week (P3-05a): accessories drawn by data/balance.json `feria.*`, plus
## the Tamaño de Puestos upgrade, and maybe one cursed trinket on top (P3-05b).
func refresh_feria() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	feria_stock = FeriaScript.roll_stock(_feria_pool(false), week, rng, feria_stock_size())
	var cursed: Array = _feria_pool(true)
	if not cursed.is_empty() and rng.randf() < BalanceScript.num("feria.cursed_chance"):
		feria_stock.append(str(cursed[rng.randi() % cursed.size()]["id"]))
	feria_stock.append_array(_late_gear(_infernal_pool("feria"), feria_stock, int(upgrade_effect("feria", "late_gear")), rng))


## The Taller's weapons and armor for the week (P3-05e, owner 2026-11-22): data/balance.json
## `taller.stock_weapons` / `stock_armor`, drawn like the Feria's stall (dearer ones rarer early).
func refresh_taller() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	taller_stock = []
	for slot in ["weapon", "armor"]:
		taller_stock.append_array(FeriaScript.roll_stock(_taller_pool(slot), week, rng, taller_stock_size(slot), "taller"))
	taller_stock.append_array(_late_gear(_infernal_pool("taller"), taller_stock, int(upgrade_effect("taller", "late_gear")), rng))


## How many weapons (or armors) the Taller brings each week: the base plus *Bodega de Hierros*.
func taller_stock_size(slot: String) -> int:
	return BalanceScript.int_of("taller.stock_" + ("weapons" if slot == "weapon" else "armor")) \
		+ int(upgrade_effect("taller", "extra_gear_stock"))


## The weapons or armors the Taller can bring.
func _taller_pool(slot: String) -> Array:
	var pool: Array = []
	for id in all_item_ids():
		if is_equipment(str(id)) and str(get_item(str(id)).get("slot", "")) == slot and not is_infernal(str(id)):
			pool.append(get_item(str(id)))
	return pool


## *Bodega de Hierros* bought mid-week: `n` more weapons and `n` more armors arrive at once.
func _top_up_taller(n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	for slot in ["weapon", "armor"]:
		var rest: Array = _taller_pool(slot).filter(func(it): return not taller_stock.has(str(it["id"])))
		taller_stock.append_array(FeriaScript.roll_stock(rest, week, rng, n, "taller"))


## How many ordinary accessories the stall brings each week.
func feria_stock_size() -> int:
	return BalanceScript.int_of("feria.stock_size") + int(upgrade_effect("feria", "extra_stock"))


## The accessories the Feria can bring: the ordinary ones, or the cursed ones.
func _feria_pool(cursed: bool) -> Array:
	var out: Array = []
	for id in all_item_ids():
		if is_equipment(str(id)) and is_accessory(str(id)) and is_cursed(str(id)) == cursed and not is_infernal(str(id)):
			out.append(get_item(str(id)))
	return out


## Tamaño de Puestos bought mid-week: the new places are filled right away with accessories
## not already on the stall.
func _top_up_feria(n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	var rest: Array = _feria_pool(false).filter(func(it): return not feria_stock.has(str(it["id"])))
	feria_stock.append_array(FeriaScript.roll_stock(rest, week, rng, n))


func sell_price(item_id: String) -> int:
	var rate: float = TownEventsScript.sell_rate(active_event(), get_item(item_id))
	return int(floor(int(get_item(item_id).get("price", 0)) * (rate if rate >= 0.0 else BalanceScript.num("hub.sell_rate"))))


## Buys back one unit at half price, at the shop that sells it (P4-18, owner 2026-11-17;
## P3-05a): the Pulpería buys consumables, the Taller weapons and armor, the Feria Nocturna
## accessories (they don't go back on its stall). `shop` = "" sells at the item's own shop.
## Returns a message for the hub.
func sell_item(item_id: String, shop: String = "") -> String:
	if item_count(item_id) <= 0:
		return tr("No tienes ese artículo.")
	if shop == "":
		shop = shop_of(item_id)
	var own: String = shop_of(item_id)
	if shop != own:
		if shop == "pulperia":
			return tr("La pulpería no compra equipo; %s se venden en %s.") % [tr("los accesorios") if own == "feria" else tr("las armas y armaduras"), tr("la Feria Nocturna") if own == "feria" else tr("el taller")]
		return tr("%s solo compra %s; esto se vende en %s.") % [I18n.t(str(SHOP_NAMES.get(shop, shop))), I18n.t(str(SHOP_BUYS.get(shop, ""))), str(I18n.t(str(SHOP_NAMES.get(own, own)))).to_lower()]
	if TownEventsScript.is_closed(active_event(), shop + "_venta"):
		return tr("%s no compra nada esta semana (%s).") % [I18n.t(str(SHOP_NAMES.get(shop, shop))), active_event().get("name", "")]
	var price: int = sell_price(item_id)
	remove_item(item_id, 1)
	colones += price
	return tr("Vendiste %s (+%d ₡).") % [get_item(item_id).get("name", item_id), price]


# --- Casa Comunal de Oficios (skill ranks, doc 02 §4) --------------------------------

## Price of the hero's next rank in `skill_id` this week (0 at max rank).
func skill_rank_cost(hero: Dictionary, skill_id: String) -> int:
	var base: int = SkillRanksScript.next_cost(hero, skill_id)
	var plan: float = 1.0 - upgrade_effect("casa_comunal", "rank_discount")
	return int(round(base * plan * service_mult("casa_comunal")))


## "" when the next rank can be bought now; otherwise the reason (Spanish).
func skill_rank_block_reason(hero: Dictionary, skill_id: String) -> String:
	if TownEventsScript.is_closed(active_event(), "casa_comunal"):
		return tr("La Casa Comunal está cerrada esta semana (%s).") % active_event().get("name", "")
	return SkillRanksScript.block_reason(hero, skill_id, colones, skill_rank_cost(hero, skill_id), skill_rank_cap())


func buy_skill_rank(hero: Dictionary, skill_id: String) -> String:
	var why: String = skill_rank_block_reason(hero, skill_id)
	var sk_name: String = str(get_skill(skill_id).get("name", skill_id))
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), sk_name, why]
	var cost: int = skill_rank_cost(hero, skill_id)
	colones -= cost
	if not hero.get("skill_ranks") is Dictionary:
		hero["skill_ranks"] = {}
	var r: int = SkillRanksScript.rank(hero, skill_id) + 1
	hero["skill_ranks"][skill_id] = r
	return tr("En la Casa Comunal, %s practica %s: ahora es rango %d (-%d ₡).") % [hero.get("name", "?"), sk_name, r, cost]


# --- Casa Comunal: learning skills and the 4 brought (P3-17, owner 2026-11-23) ------------

## The class template of a hero (data/heroes.json).
func hero_template(hero: Dictionary) -> Dictionary:
	return get_hero_template(str(hero.get("hero_id", "")))


## Price of learning one more class skill this week: hub.skill_learn_cost × the hero's
## resolve-tier price × Plan de Formación × the town event's Casa Comunal price.
func skill_learn_cost(hero: Dictionary) -> int:
	var plan: float = 1.0 - upgrade_effect("casa_comunal", "rank_discount")
	return int(round(BalanceScript.int_of("hub.skill_learn_cost") * tier_price_mult(hero) * plan
		* service_mult("casa_comunal")))


func skill_learn_block_reason(hero: Dictionary, skill_id: String) -> String:
	if TownEventsScript.is_closed(active_event(), "casa_comunal"):
		return tr("La Casa Comunal está cerrada esta semana (%s).") % active_event().get("name", "")
	return SkillLoadoutScript.learn_block_reason(hero, hero_template(hero), skill_id, colones, skill_learn_cost(hero))


func learn_skill(hero: Dictionary, skill_id: String) -> String:
	var why: String = skill_learn_block_reason(hero, skill_id)
	var sk_name: String = str(get_skill(skill_id).get("name", skill_id))
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), sk_name, why]
	var cost: int = skill_learn_cost(hero)
	colones -= cost
	var k: Array = SkillLoadoutScript.known(hero)
	k.append(skill_id)
	hero["skill_known"] = k
	return tr("En la Casa Comunal, %s aprende %s (-%d ₡). Puede llevarla en vez de otra.") % [hero.get("name", "?"), sk_name, cost]


## "" when `skill_id` can go in loadout slot `slot` now (free, in town only).
func skill_slot_block_reason(hero: Dictionary, slot: int, skill_id: String) -> String:
	return SkillLoadoutScript.swap_block_reason(hero, hero_template(hero), slot, skill_id, mission_active,
		func(sid): return base_skill(hero, str(sid)))


## Puts a known skill in slot 1–3 of the 4 brought; one already brought swaps places with it.
func set_skill_slot(hero: Dictionary, slot: int, skill_id: String) -> String:
	var why: String = skill_slot_block_reason(hero, slot, skill_id)
	var sk_name: String = str(get_skill(skill_id).get("name", skill_id))
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), sk_name, why]
	var old: String = str(hero["skill_ids"][slot])
	hero["skill_ids"] = SkillLoadoutScript.swapped(hero, slot, skill_id)
	if not (hero["skill_ids"] as Array).has(old):
		return tr("%s lleva %s en vez de %s.") % [hero.get("name", "?"), sk_name, get_skill(old).get("name", old)]
	return tr("%s cambia de lugar %s y %s.") % [hero.get("name", "?"), sk_name, get_skill(old).get("name", old)]


# --- Casa Comunal: the two paths of each class (P9-31, doc 03) ---------------------------

## "" when the hero can take path `path_id` this week; otherwise the reason (Spanish).
func spec_block_reason(hero: Dictionary, path_id: String) -> String:
	if mission_active:
		return tr("En plena expedición no se escoge camino.")
	if TownEventsScript.is_closed(active_event(), "casa_comunal"):
		return tr("La Casa Comunal está cerrada esta semana (%s).") % active_event().get("name", "")
	return SpecializationsScript.block_reason(hero, path_id)


## The hero takes one of their class's two paths, for good and for free: getting to that
## resolve is the price.
func choose_spec(hero: Dictionary, path_id: String) -> String:
	var why: String = spec_block_reason(hero, path_id)
	if why != "":
		return "%s: %s" % [hero.get("name", "?"), why]
	var before: int = int(hero.get("hp_max", 0))
	hero["spec"] = path_id
	recompute_stats(hero)
	hero["hp"] = clampi(int(hero.get("hp", 0)) + int(hero["hp_max"]) - before, 1, int(hero["hp_max"]))
	return tr("%s escoge su camino: %s.") % [hero.get("name", "?"), SpecializationsScript.path(path_id).get("name", path_id)]


# --- Taller: weapon and armor ranks (P3-05d, doc 04 §3.4) ---------------------------------

## Highest weapon / armor rank the Taller works now (Forja de Machetes / Chapería de Armaduras).
func gear_rank_cap(kind: String) -> int:
	return int(upgrade_effect("taller", "%s_rank_cap" % kind))


## Colones for the hero's next weapon / armor rank (Horno Eficiente off; 0 at max).
func gear_rank_cost(hero: Dictionary, kind: String) -> int:
	var r: int = GearRanksScript.rank(hero, kind)
	if r >= GearRanksScript.max_rank():
		return 0
	return int(round(GearRanksScript.cost_for(r + 1) * (1.0 - upgrade_effect("taller", "cost_discount")) * ClausesScript.up(clauses, "cost_pct")))


func gear_rank_block_reason(hero: Dictionary, kind: String) -> String:
	if TownEventsScript.is_closed(active_event(), "taller_compra"):
		return tr("El taller está cerrado esta semana (%s).") % active_event().get("name", "")
	return GearRanksScript.block_reason(hero, kind, gear_rank_cap(kind), colones, gear_rank_cost(hero, kind), fragmentos)


## Afilar el arma / Reforzar la armadura. Returns a message for the hub.
func buy_gear_rank(hero: Dictionary, kind: String) -> String:
	var why: String = gear_rank_block_reason(hero, kind)
	var what: String = tr("el arma") if kind == "weapon" else tr("la armadura")
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), what, why]
	var r: int = GearRanksScript.rank(hero, kind) + 1
	var cost: int = gear_rank_cost(hero, kind)
	var frag: int = GearRanksScript.fragmentos_for(r)
	colones -= cost
	fragmentos -= frag
	if not hero.get("gear_ranks") is Dictionary:
		hero["gear_ranks"] = {}
	hero["gear_ranks"][kind] = r
	recompute_stats(hero)
	return tr("En el taller %s %s de %s: rango %d, %s (-%d ₡%s).") % [tr("afilan") if kind == "weapon" else tr("refuerzan"), what,
		hero.get("name", "?"), r, GearRanksScript.bonus_text(kind, r), cost, (tr_n(", -%d Fragmento Infernal", ", -%d Fragmentos Infernales", frag) % frag) if frag > 0 else ""]


# --- Guardabosques del Arenal (camp skills, P3-13, doc 02 §9) ------------------------------

## This week's price of a Guardabosques service: learn | fix | shared_swap (balance.json
## camp.<kind>_price, times the town event's guardabosques service_pct).
func camp_price(kind: String) -> int:
	# Entrenamiento de Patrulla (P3-21) makes lessons and fixing cheaper; the shared swap is not a lesson.
	var patrol: float = 1.0 if kind == "shared_swap" else 1.0 - upgrade_effect("guardabosques", "lesson_discount")
	return int(round(BalanceScript.int_of("camp.%s_price" % kind) * patrol * service_mult("guardabosques")))


## Class camp skills dealt at each fogata: camp_skills.json plus Guía de Supervivencia (P3-21).
func camp_class_skills_per_camp() -> int:
	return CampingSystemScript.class_skills_per_camp() + camp_extra_class_skills()


func camp_extra_class_skills() -> int:
	return int(upgrade_effect("guardabosques", "camp_extra_class_skills"))


## "" when the Guardabosques is open this week; otherwise the reason.
func camp_closed_reason() -> String:
	if TownEventsScript.is_closed(active_event(), "guardabosques"):
		return tr("El Guardabosques está cerrado esta semana (%s).") % active_event().get("name", "")
	return ""


## "" when `sid` can be taught to the hero now; otherwise the reason (Spanish).
func camp_learn_block_reason(hero: Dictionary, sid: String) -> String:
	if camp_closed_reason() != "":
		return camp_closed_reason()
	if not CampingSystemScript.class_pool(hero).any(func(sk): return str(sk["id"]) == sid):
		return tr("No es de su oficio.")
	if CampingSystemScript.knows(hero, sid):
		return tr("Ya la conoce.")
	if colones < camp_price("learn"):
		return tr("No alcanza la plata.")
	return ""


func learn_camp_skill(hero: Dictionary, sid: String) -> String:
	var nm: String = str(CampingSystemScript.skill(sid).get("name", sid))
	var why: String = camp_learn_block_reason(hero, sid)
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), nm, why]
	var cost: int = camp_price("learn")
	colones -= cost
	hero["camp_known"] = CampingSystemScript.known_ids(hero) + [sid]
	return tr("El guardabosques le enseña a %s: %s (-%d ₡).") % [hero.get("name", "?"), nm, cost]


## "" when `sid` can be made the hero's fixed camp skill now; otherwise the reason.
func camp_fix_block_reason(hero: Dictionary, sid: String) -> String:
	if camp_closed_reason() != "":
		return camp_closed_reason()
	if not CampingSystemScript.knows(hero, sid):
		return tr("Primero tiene que aprenderla.")
	if CampingSystemScript.fixed_id(hero) == sid:
		return tr("Ya es la fija.")
	if colones < camp_price("fix"):
		return tr("No alcanza la plata.")
	return ""


## Makes `sid` come up at every fogata (replaces the old fixed one). "" sid lets it go, free.
func fix_camp_skill(hero: Dictionary, sid: String) -> String:
	if sid == "":
		var old: String = CampingSystemScript.fixed_id(hero)
		hero["camp_fixed"] = ""
		return tr("%s ya no lleva %s fija.") % [hero.get("name", "?"), CampingSystemScript.skill(old).get("name", old)] if old != "" else ""
	var nm: String = str(CampingSystemScript.skill(sid).get("name", sid))
	var why: String = camp_fix_block_reason(hero, sid)
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), nm, why]
	var cost: int = camp_price("fix")
	colones -= cost
	hero["camp_fixed"] = sid
	return tr("%s va a usar %s en cada fogata (-%d ₡).") % [hero.get("name", "?"), nm, cost]


## The shared camp skills the hero could switch to (the one of the 3 they don't carry).
func camp_shared_options(hero: Dictionary) -> Array:
	var carried: Array = CampingSystemScript.shared_skills(hero).map(func(sk): return str(sk["id"]))
	return CampingSystemScript.data().get("skills", []).filter(func(sk): return sk is Dictionary \
		and "*" in sk.get("classes", []) and not carried.has(str(sk["id"]))).map(func(sk): return str(sk["id"]))


func camp_swap_block_reason(hero: Dictionary, old_id: String, new_id: String) -> String:
	if camp_closed_reason() != "":
		return camp_closed_reason()
	if not hero.get("camp_skill_ids", []).has(old_id) or not camp_shared_options(hero).has(new_id):
		return tr("No se puede cambiar.")
	if colones < camp_price("shared_swap"):
		return tr("No alcanza la plata.")
	return ""


func swap_shared_camp_skill(hero: Dictionary, old_id: String, new_id: String) -> String:
	var why: String = camp_swap_block_reason(hero, old_id, new_id)
	var nm: String = str(CampingSystemScript.skill(new_id).get("name", new_id))
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), nm, why]
	var cost: int = camp_price("shared_swap")
	colones -= cost
	var ids: Array = hero["camp_skill_ids"].duplicate()
	ids[ids.find(old_id)] = new_id
	hero["camp_skill_ids"] = ids
	return tr("%s cambia %s por %s (-%d ₡).") % [hero.get("name", "?"), CampingSystemScript.skill(old_id).get("name", old_id), nm, cost]


# --- Roster, recruiting, party (P3-01 / P3-02) ------------------------------------

## Recruits are free, as in Darkest Dungeon (owner 2026-11-15): only the beds limit hiring.
## The one exception is a hero a town event offers at a price (hire_veteran sets hire_price).
func hire_cost(hero: Dictionary) -> int:
	return int(hero.get("hire_price", 0))


# --- Class unlocks (P6-24) ---------------------------------------------------------------

## Catalog ids of the classes the Terminal de Buses offers now (data/heroes.json `unlock`).
func unlocked_class_ids() -> Array:
	return _heroes_by_id.keys().filter(func(k): return is_class_unlocked(str(k)))


func is_class_unlocked(hero_id: String) -> bool:
	return ClassUnlocksScript.is_unlocked(_heroes_by_id.get(hero_id, {}), regions_cleared, building_levels)


## The classes still to come, in catalog order: [{id, name, reason}] (Spanish reason).
func locked_classes() -> Array:
	var out: Array = []
	for k in _heroes_by_id:
		var row: Dictionary = _heroes_by_id[k]
		var why: String = ClassUnlocksScript.lock_reason(row, regions_cleared, building_levels, region_name, region_boss_name)
		if why != "":
			out.append({"id": str(k), "name": str(row.get("name", k)), "reason": why})
	return out


## Names of the classes that opened since `before` (a list of unlocked ids), for the reports.
func _classes_opened_since(before: Array) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k in unlocked_class_ids():
		if not before.has(k):
			out.append(str(_heroes_by_id[k].get("name", k)))
	return out


func refresh_recruits() -> void:
	recruit_pool.clear()
	var ids: Array = unlocked_class_ids()
	for _k in recruit_pool_size():
		if ids.is_empty():
			break
		var r: Dictionary = _instantiate_hero(_heroes_by_id[ids[randi() % ids.size()]])
		QuirksScript.roll_recruit(r)
		# P6-50 Veteranos Recomendados: some candidates come with Resolución and ranks.
		var top: int = int(upgrade_effect("terminal", "recruit_level"))
		if top > 0 and randf() < BalanceScript.num("upgrades.veteran_recruit_chance"):
			_season_recruit(r, 1 + randi() % top)
		recruit_pool.append(r)


## A recruit who arrives at Resolución `level`, skills already trained as far as that allows
## (as Darkest Dungeon's experienced recruits; the town event's veteran and the Terminal's
## Veteranos Recomendados).
func _season_recruit(h: Dictionary, level: int) -> void:
	h["resolve_level"] = clampi(level, 0, ResolveSystemScript.MAX_LEVEL)
	h["resolve_xp"] = ResolveSystemScript.xp_for_level(int(h["resolve_level"]))
	var vr: int = SkillRanksScript.default_rank_for_level(int(h["resolve_level"]))
	for sid in h.get("skill_ids", []):
		h["skill_ranks"][str(sid)] = vr
	recompute_stats(h)


## Terminal de Buses de Sarchí. Returns a message for the hub.
func hire_recruit(index: int) -> String:
	if index < 0 or index >= recruit_pool.size():
		return tr("Ese candidato ya se fue en el bus.")
	if TownEventsScript.is_closed(active_event(), "terminal"):
		return tr("La terminal está cerrada esta semana (%s).") % active_event().get("name", "")
	if roster.size() >= roster_cap():
		return tr("La hacienda no tiene más camas (máximo %d héroes).") % roster_cap()
	var h: Dictionary = recruit_pool[index]
	var cost: int = hire_cost(h)
	if colones < cost:
		return tr("No alcanza: contratar a %s cuesta %d ₡.") % [h.get("name", "?"), cost]
	colones -= cost
	h["uid"] = _take_uid()
	h.erase("hire_price")
	roster.append(h)
	recruit_pool.remove_at(index)
	if party.size() < PARTY_SIZE:
		party.append(h)
	return tr("%s (%s) se baja del bus y se une a la hacienda%s.") % [h.get("name", "?"), h.get("class_name", ""), (" (-%d ₡)" % cost) if cost > 0 else ""]


# --- Renaming heroes (P9-32) --------------------------------------------------------------

## "" when `hero` can take this name now; otherwise the reason (Spanish). Only in town.
func rename_block_reason(hero: Dictionary, raw: String) -> String:
	if mission_active:
		return tr("En plena expedición no se cambian los nombres.")
	return HeroNamesScript.block_reason(HeroNamesScript.clean(raw),
		(roster + recruit_pool).filter(func(h): return not is_same(h, hero)))


## Gives the hero another name. Everything reads it from the hero, so bookings follow by
## themselves; the reports of the week already written change with it.
func rename_hero(hero: Dictionary, raw: String) -> String:
	var why: String = rename_block_reason(hero, raw)
	var old: String = str(hero.get("name", "?"))
	if why != "":
		return "%s: %s" % [old, why]
	var fresh: String = HeroNamesScript.clean(raw)
	if fresh == old:
		return ""
	hero["name"] = fresh
	last_week_report = HeroNamesScript.replaced(last_week_report, old, fresh)
	RecordsScript.rename(records, int(hero.get("uid", 0)), fresh)
	for k in event_report.size():
		event_report[k] = HeroNamesScript.replaced(event_report[k], old, fresh)
	return tr("%s ahora se llama %s.") % [old, fresh]


## Dismiss a hero for good: equipment goes back to the inventory first (refused if it
## doesn't fit, so nothing is lost). The last hero can't be dismissed.
func dismiss_hero(hero: Dictionary) -> String:
	if roster.size() <= 1:
		return tr("La hacienda no puede quedarse sin nadie.")
	var eq = hero.get("equipment", {})
	var gear: Array = eq.values() if eq is Dictionary else []
	if inventory.size() + gear.size() > inventory_slots():
		return tr("No hay espacio en la alforja para guardar el equipo de %s.") % hero.get("name", "?")
	for id in gear:
		add_item(str(id), 1)
	set_in_party(hero, false)
	for k in roster.size():
		if is_same(roster[k], hero):
			roster.remove_at(k)
			break
	BondsScript.prune(bonds, roster)
	var msg: String = tr("%s se despide de la hacienda y se va en el bus.") % hero.get("name", "?")
	if not gear.is_empty():
		msg += tr(" Su equipo quedó en la alforja.")
	return msg


func is_in_party(hero: Dictionary) -> bool:
	for p in party:
		if is_same(p, hero):
			return true
	return false


func set_in_party(hero: Dictionary, on: bool) -> String:
	if on:
		if is_in_party(hero):
			return ""
		if party.size() >= PARTY_SIZE:
			return tr("La cuadrilla ya tiene %d héroes.") % PARTY_SIZE
		if bool(hero.get("dead", false)):
			return tr("%s ya no puede salir.") % hero.get("name", "?")
		if hero_busy(hero):
			return tr("%s está ocupado en %s esta semana.") % [hero.get("name", "?"), busy_place(hero)]
		party.append(hero)
		return ""
	for k in party.size():
		if is_same(party[k], hero):
			party.remove_at(k)
			break
	return ""


## Moves a party member one rank forward (-1) or back (+1).
func move_in_party(hero: Dictionary, delta: int) -> void:
	for k in party.size():
		if is_same(party[k], hero):
			var j: int = clampi(k + delta, 0, party.size() - 1)
			if j != k:
				party[k] = party[j]
				party[j] = hero
			return


func living_party_count() -> int:
	var n: int = 0
	for h in party:
		if h is Dictionary and not h.get("dead", false):
			n += 1
	return n


# --- EBAIS and the end of the week ------------------------------------------------------

## EBAIS: price to bring a hero back to full HP (0 if already full).
func heal_cost(hero: Dictionary) -> int:
	var missing: int = int(hero.get("hp_max", 0)) - int(hero.get("hp", 0))
	if missing <= 0 or bool(hero.get("dead", false)):
		return 0
	var base: int = maxi(missing * BalanceScript.int_of("hub.heal_cost_per_hp"), BalanceScript.int_of("hub.heal_min_cost"))
	return int(round(base * tier_price_mult(hero) * service_mult("ebais")
		* (1.0 - upgrade_effect("clinica", "heal_discount")) * ResidentsScript.sale_mult(residents, "clinica", week)))


func heal_hero(hero: Dictionary) -> String:
	if TownEventsScript.is_closed(active_event(), "ebais"):
		return tr("El EBAIS está cerrado esta semana (%s).") % active_event().get("name", "")
	var cost: int = heal_cost(hero)
	if cost <= 0 and int(hero.get("hp", 0)) >= int(hero.get("hp_max", 0)):
		return tr("%s no necesita el EBAIS.") % hero.get("name", "?")
	if colones < cost:
		return tr("No alcanza: curar a %s cuesta %d ₡.") % [hero.get("name", "?"), cost]
	colones -= cost
	hero["hp"] = int(hero["hp_max"])
	hero["al_borde"] = false
	return tr("En el EBAIS atienden a %s: PV al máximo (-%d ₡).") % [hero.get("name", "?"), cost]


## The fallen (dead in `died_week`) go to the graveyard; survivors shake off what the expedition put on them.
## Returns the fallen's names.
func _party_comes_home(died_week: int) -> PackedStringArray:
	var fallen: PackedStringArray = PackedStringArray()
	for k in range(roster.size() - 1, -1, -1):
		var h: Dictionary = roster[k]
		if bool(h.get("dead", false)):
			fallen.append(str(h.get("name", "?")))
			graveyard.append(h)
			RecordsScript.bury(records, h, died_week)
			if graveyard.size() > graveyard_cap():
				graveyard.remove_at(0)
			roster.remove_at(k)
		else:
			h["al_borde"] = false
			h.erase("convaleciente")
			h["borde_checks"] = 0
			h["hp"] = maxi(int(h.get("hp", 0)), 1)
			h.erase("guarding")
			h.erase("statuses")
	for k in range(party.size() - 1, -1, -1):
		if bool(party[k].get("dead", false)):
			party.remove_at(k)
	return fallen


## One week passes after every expedition (doc 02 §1): the fallen leave the roster,
## survivors leave Al Borde, recruits rotate.
## `went_out` false: the dev menu's "next week" with no expedition (everyone stayed home, no
## expedition quirks); everything else is the same week change.
func end_of_expedition_week(went_out: bool = true) -> void:
	# P5-02: who stayed home this week without a booking (decided before the week turns).
	var rested: Array = roster.filter(func(h): return h is Dictionary and not h.get("dead", false) and (not went_out or not is_in_party(h)) and not hero_busy(h))
	week += 1
	var fallen: PackedStringArray = _party_comes_home(week - 1)
	var quirk_lines: PackedStringArray = _roll_expedition_quirks() if went_out else PackedStringArray()
	# P5-02: a week at home without a booking takes the edge off (no money needed, so a
	# broke hacienda can still recover). The Iglesia/Cantina do much more.
	var rest: int = BalanceScript.int_of("hub.idle_stress_relief")
	var rested_names: PackedStringArray = PackedStringArray()
	# P6-52: and some PV comes back, so a broke hacienda's wounded don't go out at 1 PV.
	var rest_hp_pct: int = BalanceScript.int_of("hub.idle_hp_relief_pct")
	for h in rested:
		var rested_one: bool = false
		if rest > 0 and int(h.get("stress", 0)) > 0:
			StressSystemScript.add_stress(h, -rest)
			rested_one = true
		var hp_max: int = int(h.get("hp_max", 0))
		if rest_hp_pct > 0 and int(h.get("hp", 0)) < hp_max:
			h["hp"] = mini(int(h.get("hp", 0)) + ceili(hp_max * rest_hp_pct / 100.0), hp_max)
			rested_one = true
		if rested_one:
			rested_names.append(str(h.get("name", "?")))
	if not rested_names.is_empty():
		quirk_lines.append(tr("Descansaron en la hacienda (-%d estrés, +%d%% PV): %s.") % [rest, rest_hp_pct, ", ".join(rested_names)])
	# P9-11c: before the bookings are resolved, so it knows who went to the Iglesia or the Cantina.
	var bond_lines: PackedStringArray = BondsScript.week(bonds, roster)
	var activity_lines: PackedStringArray = _resolve_hub_activities()
	activity_lines.append_array(bond_lines)
	_log_week(fallen.size(), roster.filter(func(h): return hero_busy(h)).size())
	refresh_recruits()
	refresh_feria()
	refresh_taller()
	last_week_report = tr("Semana %d.") % week
	if not fallen.is_empty():
		last_week_report += tr(" Descansen en paz: %s.") % ", ".join(fallen)
	last_week_report += tr(" Llegaron candidatos nuevos a la terminal, la Feria Nocturna trae otros accesorios y el taller otras armas y armaduras.")
	if not quirk_lines.is_empty():
		last_week_report += "\n" + "\n".join(quirk_lines)
	if not activity_lines.is_empty():
		last_week_report += "\n" + "\n".join(activity_lines)


# --- Quirks and the Clínica de Espantos (P3-06, doc 02 §6; data/quirks.json) ------------

## Week end: everyone who went on the expedition (and lived) may pick up quirks. Report lines.
func _roll_expedition_quirks() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for h in party:
		if not h is Dictionary or bool(h.get("dead", false)):
			continue
		for id in QuirksScript.roll_after_expedition(h):
			var q: Dictionary = QuirksScript.get_quirk(str(id))
			var what: String = {"positive": tr("ganó"), "negative": tr("se le pegó"), "disease": tr("se enfermó de")}.get(str(q.get("kind", "")), tr("ganó"))
			out.append("%s %s %s (%s)." % [h.get("name", "?"), what, q.get("name", id), QuirksScript.mods_text(str(id))])
	return out


## P3-19 (owner 2026-11-17): a Clínica treatment keeps the hero home for the rest of the
## week, like the Iglesia and the Cantina. hero["clinic"] = {week, stay, remove_negative, positive}.
func in_clinic(hero: Dictionary) -> bool:
	var c = hero.get("clinic", null)
	return c is Dictionary and bool(c.get("stay", false)) and int(c.get("week", -1)) == week


## Out of the cuadrilla this week: booked at the Iglesia/Cantina, or staying at the Clínica.
func hero_busy(hero: Dictionary) -> bool:
	return HubActivitiesScript.is_busy(hero) or in_clinic(hero)


## Where a busy hero is ("la Clínica de Espantos", "Cantina del Centro"…), "" if free.
func busy_place(hero: Dictionary) -> String:
	if in_clinic(hero):
		return tr("la Clínica de Espantos")
	if HubActivitiesScript.is_busy(hero):
		return HubActivitiesScript.building_name(str(hero["busy"].get("building", "")))
	return ""


## What the Clínica can do for `hero`: one entry per quirk {id, name, kind, desc, effects,
## locked, actions: [{action, label, cost, enabled, reason}]}. action: remove | lock.
func clinic_options(hero: Dictionary) -> Array:
	var out: Array = []
	var closed: bool = TownEventsScript.is_closed(active_event(), "clinica")
	for e in QuirksScript.of(hero):
		var id: String = str(e["id"])
		var q: Dictionary = QuirksScript.get_quirk(id)
		var op: String = QuirksScript.op_for(id)
		var price: int = int(round(QuirksScript.cost(op, hero) * service_mult("clinica")
			* (1.0 - upgrade_effect("clinica", "cost_discount")) * ResidentsScript.sale_mult(residents, "clinica", week)))
		var acts: Array = []
		var wanted: Array = [["remove", tr("Quitar") if op != "disease" else tr("Curar")]]
		if op == "positive" and not bool(e.get("locked", false)):
			wanted.push_front(["lock", tr("Fijar")])
		for w in wanted:
			var why: String = ""
			if closed:
				why = tr("La Clínica está cerrada esta semana.")
			elif HubActivitiesScript.is_busy(hero):
				why = tr("%s pasa la semana en %s.") % [hero.get("name", "?"), busy_place(hero)]
			elif not in_clinic(hero) and _free_heroes().size() <= 1:
				why = tr("Alguien tiene que salir de expedición: %s es el único libre.") % hero.get("name", "?")
			elif bool(e.get("locked", false)) and w[0] == "remove":
				why = tr("Está fijado: ya no se quita.")
			elif QuirksScript.used_this_week(hero, op, week, 1 + int(upgrade_effect("clinica", "extra_treatments"))):
				why = tr("%s ya tuvo su tratamiento %s esta semana.") % [hero.get("name", "?"), tr("de rasgos buenos") if op == "positive" else tr("de rasgos malos")]
			elif colones < price:
				why = tr("No alcanza: cuesta %d ₡.") % price
			acts.append({"action": w[0], "label": "%s — %d ₡" % [w[1], price], "cost": price, "enabled": why == "", "reason": why})
		out.append({"id": id, "name": str(q.get("name", id)), "kind": str(q.get("kind", "")), "desc": str(q.get("desc", "")),
			"effects": QuirksScript.mods_text(id), "locked": bool(e.get("locked", false)), "actions": acts})
	return out


## Pays and treats: removes a quirk / cures a disease, or locks a positive quirk (a full
## roster of positives then keeps it). Returns a message for the hub.
func clinic_treat(hero: Dictionary, quirk_id: String, action: String) -> String:
	for opt in clinic_options(hero):
		if str(opt["id"]) != quirk_id:
			continue
		for a in opt["actions"]:
			if str(a["action"]) != action:
				continue
			if not bool(a["enabled"]):
				return str(a["reason"])
			colones -= int(a["cost"])
			var op: String = QuirksScript.op_for(quirk_id)
			QuirksScript.mark_used(hero, op, week)
			# P3-19: the treatment keeps them home this week.
			hero["clinic"]["stay"] = true
			set_in_party(hero, false)
			if action == "lock":
				QuirksScript.set_locked(hero, quirk_id, true)
				return tr("En la Clínica le fijan a %s lo de %s: ya no se le quita (-%d ₡). Se queda la semana en la Clínica.") % [hero.get("name", "?"), opt["name"], int(a["cost"])]
			QuirksScript.remove(hero, quirk_id)
			if op == "disease":
				return tr("En la Clínica curan a %s del %s (-%d ₡). Se queda la semana en la Clínica.") % [hero.get("name", "?"), opt["name"], int(a["cost"])]
			return tr("En la Clínica le quitan a %s lo de %s (-%d ₡). Se queda la semana en la Clínica.") % [hero.get("name", "?"), opt["name"], int(a["cost"])]
	return tr("Eso no se trata aquí.")


# --- Building upgrades + Reliquias del Abuelo (P3-14/P3-16/P3-18/P3-21) ----------------

## P3-14: EBAIS and Iglesia/Cantina prices × this by the hero's resolve tier (levels 0–2,
## 3–4, 5–6, the Clínica's tiers). An empty hero pays the base tier.
func tier_price_mult(hero: Dictionary) -> float:
	var m: Array = BalanceScript.arr("hub.tier_price_mult")
	if hero.is_empty() or m.is_empty():
		return 1.0
	return float(m[mini(QuirksScript.tier(hero), m.size() - 1)])


func upgrade_level(building_id: String, track_id: String) -> int:
	return BuildingUpgradesScript.level(building_levels, building_id, track_id)


## Highest Casa Comunal rank a skill can be trained to now (Maestría de Oficio).
func skill_rank_cap() -> int:
	return int(upgrade_effect("casa_comunal", "rank_cap"))


## "" when the next level of the track can be bought now; otherwise why not (Spanish).
func upgrade_block_reason(building_id: String, track_id: String) -> String:
	if TownEventsScript.is_closed(active_event(), building_id):
		return tr("Está cerrado esta semana (%s).") % active_event().get("name", "")
	return BuildingUpgradesScript.block_reason(building_levels, building_id, track_id, reliquias, colones, fragmentos)


func buy_upgrade(building_id: String, track_id: String) -> String:
	var t: Dictionary = BuildingUpgradesScript.track(building_id, track_id)
	var why: String = upgrade_block_reason(building_id, track_id)
	if why != "":
		return "%s: %s" % [t.get("name", track_id), why]
	var c: Dictionary = BuildingUpgradesScript.next_cost(building_levels, building_id, track_id)
	reliquias -= int(c["reliquias"])
	colones -= int(c["colones"])
	fragmentos -= int(c["fragmentos"])
	if not building_levels.get(building_id, null) is Dictionary:
		building_levels[building_id] = {}
	var lv: int = upgrade_level(building_id, track_id) + 1
	var extra_before: int = int(upgrade_effect(building_id, "extra_stock"))
	var gear_before: int = int(upgrade_effect(building_id, "extra_gear_stock"))
	var late_before: int = int(upgrade_effect(building_id, "late_gear"))
	var classes_before: Array = unlocked_class_ids()
	building_levels[building_id][track_id] = lv
	if building_id == "feria":
		_top_up_feria(int(upgrade_effect("feria", "extra_stock")) - extra_before)
	elif building_id == "taller":
		_top_up_taller(int(upgrade_effect("taller", "extra_gear_stock")) - gear_before)
	# P6-50: a new late-gear level brings its infernal pieces at once.
	var late_new: int = int(upgrade_effect(building_id, "late_gear")) - late_before
	if late_new > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = randi()
		var stock: Array = feria_stock if building_id == "feria" else taller_stock
		stock.append_array(_late_gear(_infernal_pool(building_id), stock, late_new, rng))
	# Rutas Regionales: the new candidates step off the bus right away.
	if building_id == "terminal" and str(t.get("effect", "")) == "extra_recruits":
		var ids: Array = unlocked_class_ids()
		while recruit_pool.size() < recruit_pool_size() and not ids.is_empty():
			var r: Dictionary = _instantiate_hero(_heroes_by_id[ids[randi() % ids.size()]])
			QuirksScript.roll_recruit(r)
			recruit_pool.append(r)
	var arrivals: PackedStringArray = _classes_opened_since(classes_before)
	var arrive_txt: String = (tr(" Llega a la Terminal de Buses: %s.") % ", ".join(arrivals)) if not arrivals.is_empty() else ""
	return tr("%s sube a nivel %d: %s (-%d Reliquias%s, -%d ₡).%s") % [t.get("name", track_id), lv,
		BuildingUpgradesScript.effect_text(str(t.get("effect", "")), BuildingUpgradesScript.value_at(t, lv)),
		int(c["reliquias"]), (tr_n(", -%d Fragmento Infernal", ", -%d Fragmentos Infernales", int(c["fragmentos"])) % int(c["fragmentos"])) if int(c["fragmentos"]) > 0 else "", int(c["colones"]), arrive_txt]


## Adds Reliquias (counted in the expedition ledger when one is running). Returns a log line.
func grant_reliquias(n: int) -> String:
	if n <= 0:
		return ""
	# P8-06: a season may add Reliquias to every grant (reliquias_bonus).
	n += ModifiersScript.reliquias_bonus(active_modifier())
	# P9-12a: a clause keeps a share. Grants are small, so the part of a Reliquia is rolled for.
	if ClausesScript.total(clauses, "reliquias_pct") > 0:
		var share: float = n * ClausesScript.down(clauses, "reliquias_pct")
		n = floori(share) + (1 if Dice.randf() < share - floorf(share) else 0)
		if n <= 0:
			return ResultTone.bad(tr("Había una Reliquia, pero quedó en custodia."))
	reliquias += n
	ledger_add("reliquias", n)
	return ResultTone.good(tr_n("+%d Reliquia del Abuelo.", "+%d Reliquias del Abuelo.", n) % n)


## Adds Fragmentos Infernales (P6-05; counted in the expedition ledger). Returns a log line.
func grant_fragmentos(n: int) -> String:
	if n <= 0:
		return ""
	fragmentos += n
	ledger_add("fragmentos", n)
	return ResultTone.good(tr_n("+%d Fragmento Infernal.", "+%d Fragmentos Infernales.", n) % n)


## An elite fight won or a roaming mini-boss killed: maybe one Reliquia. "" if none.
func roll_elite_reliquia() -> String:
	if Dice.randf() < BalanceScript.num("upgrades.elite_reliquia_chance"):
		return grant_reliquias(1)
	return ""


# --- Iglesia Vieja + Cantina del Centro: stress activities (doc 02 §7, P3-03) ---------

## Price for `hero` (P3-14: × their resolve tier; no hero = the base tier), less the building's
## cost upgrade (P3-18), × the town event.
func activity_cost(building_id: String, activity_id: String, hero: Dictionary = {}) -> int:
	var mult: float = tier_price_mult(hero) * (1.0 - upgrade_effect(building_id, "cost_discount")) \
		* service_mult(building_id) * ResidentsScript.sale_mult(residents, building_id, week)
	return HubActivitiesScript.cost(HubActivitiesScript.activity(building_id, activity_id), mult)


## Relief multiplier: the building's relief upgrade (P3-18); town events' relief_pct only
## touches the Iglesia Vieja.
func activity_relief_mult(building_id: String) -> float:
	var ev: float = TownEventsScript.relief_mult(active_event()) if building_id == "iglesia" else 1.0
	return ev * (1.0 + upgrade_effect(building_id, "relief_bonus"))


## Slots of one activity this week: the data plus the building's slot upgrade (P3-18).
func activity_slots(building_id: String, activity_id: String) -> int:
	return HubActivitiesScript.slots(HubActivitiesScript.activity(building_id, activity_id)) \
		+ int(upgrade_effect(building_id, "extra_slots"))


func activity_relief_range(building_id: String, activity_id: String) -> Array:
	return HubActivitiesScript.relief_range(HubActivitiesScript.activity(building_id, activity_id), activity_relief_mult(building_id))


func activity_slots_used(building_id: String, activity_id: String) -> int:
	return HubActivitiesScript.slots_used(roster, building_id, activity_id)


func _free_heroes() -> Array:
	return roster.filter(func(h): return h is Dictionary and not h.get("dead", false) and not hero_busy(h))


## "" when `hero` can be sent to the activity now, else why not (Spanish, for the hub).
func activity_block_reason(hero: Dictionary, building_id: String, activity_id: String) -> String:
	var act: Dictionary = HubActivitiesScript.activity(building_id, activity_id)
	if act.is_empty() or hero.is_empty():
		return tr("Esa actividad no existe.")
	var bname: String = HubActivitiesScript.building_name(building_id)
	if TownEventsScript.is_closed(active_event(), building_id):
		return tr("%s está cerrada esta semana (%s).") % [bname, active_event().get("name", "")]
	if bool(hero.get("dead", false)):
		return tr("%s ya no está con nosotros.") % hero.get("name", "?")
	if hero_busy(hero):
		return tr("%s ya está ocupado esta semana (%s).") % [hero.get("name", "?"), busy_place(hero)]
	if int(hero.get("stress", 0)) <= 0:
		return tr("%s no tiene estrés que quitarse.") % hero.get("name", "?")
	# Quirks (P3-06): some heroes won't set foot in one of the two.
	var refusal: Dictionary = QuirksScript.refusal(hero, building_id)
	if not refusal.is_empty():
		return tr("%s (%s) no pone un pie en %s.") % [hero.get("name", "?"), refusal.get("name", ""), bname]
	if activity_slots_used(building_id, activity_id) >= activity_slots(building_id, activity_id):
		return tr("%s: no quedan cupos esta semana.") % act.get("name", "?")
	# Someone has to go on the expedition, or the week never ends.
	if _free_heroes().size() <= 1:
		return tr("Alguien tiene que salir de expedición: %s es el único libre.") % hero.get("name", "?")
	var price: int = activity_cost(building_id, activity_id, hero)
	if colones < price:
		return tr("No alcanza: %s cuesta %d ₡.") % [act.get("name", "?"), price]
	return ""


## Books the hero for the week: pays, takes a slot, leaves the cuadrilla.
func send_to_activity(hero: Dictionary, building_id: String, activity_id: String) -> String:
	var why: String = activity_block_reason(hero, building_id, activity_id)
	if why != "":
		return why
	var act: Dictionary = HubActivitiesScript.activity(building_id, activity_id)
	var price: int = activity_cost(building_id, activity_id, hero)
	colones -= price
	set_in_party(hero, false)
	hero["busy"] = {"building": building_id, "activity": activity_id, "cost": price, "weeks_left": 1, "resolved": false}
	return tr("%s se va a %s (%s) esta semana (-%d ₡). No sale de expedición.") % [
		hero.get("name", "?"), act.get("name", "?"), HubActivitiesScript.building_name(building_id), price]


## Cancels a booking that hasn't happened yet and refunds what was paid.
func cancel_activity(hero: Dictionary) -> String:
	if not HubActivitiesScript.is_pending(hero):
		return tr("%s no tiene nada que cancelar.") % hero.get("name", "?")
	var refund: int = int(hero["busy"].get("cost", 0))
	var act: Dictionary = HubActivitiesScript.booked(hero)
	colones += refund
	hero.erase("busy")
	return tr("%s ya no va a %s (+%d ₡ de vuelta).") % [hero.get("name", "?"), act.get("name", "?"), refund]


## Week end: booked heroes lose stress (and their Quebranto) and may get a side effect;
## heroes kept an extra week count it down. Returns report lines.
func _resolve_hub_activities() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for h in roster:
		if not h is Dictionary or not HubActivitiesScript.is_busy(h):
			continue
		var b: Dictionary = h["busy"]
		var bid: String = str(b.get("building", ""))
		var act: Dictionary = HubActivitiesScript.booked(h)
		if bool(h.get("dead", false)) or act.is_empty():
			h.erase("busy")
			continue
		var who: String = str(h.get("name", "?"))
		if not bool(b.get("resolved", false)):
			b["resolved"] = true
			var relief: int = HubActivitiesScript.roll_relief(act, activity_relief_mult(bid))
			StressSystemScript.add_stress(h, -relief)
			var line: String = tr("%s: %s (-%d estrés).") % [who, act.get("name", "?"), relief]
			if str(h.get("affliction_id", "")) != "":
				line += tr(" Se le quitó el %s.") % StressSystemScript.affliction_name(str(h["affliction_id"]))
				h["affliction_id"] = ""
			out.append(line)
			var side: Dictionary = HubActivitiesScript.roll_side_effect(act)
			if not side.is_empty():
				out.append_array(_apply_activity_side_effect(h, bid, side))
		b["weeks_left"] = int(b.get("weeks_left", 1)) - 1
		if int(b["weeks_left"]) <= 0:
			h.erase("busy")
	# Never leave the hacienda with nobody to send out (a lone free hero may have died).
	if _free_heroes().is_empty():
		for h in roster:
			if h is Dictionary and HubActivitiesScript.is_busy(h):
				h.erase("busy")
				out.append(tr("%s vuelve antes de tiempo: la hacienda lo necesita.") % h.get("name", "?"))
	return out


func _apply_activity_side_effect(h: Dictionary, building_id: String, side: Dictionary) -> PackedStringArray:
	var who: String = str(h.get("name", "?"))
	var text: String = str(side.get("text", "%s"))
	var out: PackedStringArray = PackedStringArray()
	match str(side.get("kind", "")):
		"buff", "debuff":
			if not h.get("town_buffs", null) is Array:
				h["town_buffs"] = []
			h["town_buffs"].append({"source": building_id, "from": HubActivitiesScript.building_name(building_id),
				"name": str(side.get("name", "")), "mods": (side.get("mods", {}) as Dictionary).duplicate(),
				"fights": int(BalanceScript.req(side, "fights", "hub_activities.json side effect"))})
			out.append(tr("  %s %s: %s por %d peleas.") % [text % who, side.get("name", ""), CampingSystemScript.mods_text(side.get("mods", {})), int(side.get("fights", 0))])
		"lose_colones":
			var n: int = mini(HubActivitiesScript.roll_amount(side), colones)
			colones -= n
			out.append("  " + text % [who, n])
		"gain_colones":
			var n: int = HubActivitiesScript.roll_amount(side)
			colones += n
			out.append("  " + text % [who, n])
		"lose_item":
			var pool: Array = inventory.filter(func(e): return not is_equipment(str(e.get("id", ""))))
			if not pool.is_empty():
				var id: String = str(pool[randi() % pool.size()].get("id", ""))
				remove_item(id, 1)
				out.append("  " + text % [who, str(get_item(id).get("name", id))])
		"extra_week":
			h["busy"]["weeks_left"] = int(h["busy"].get("weeks_left", 1)) + 1
			out.append("  " + text % who)
		"stress":
			var n: int = HubActivitiesScript.roll_amount(side)
			out.append("  " + text % [who, n])
			for l in StressSystemScript.add_stress(h, n):
				out.append("  " + l)
	return out


# --- Modo Pura Vida + town events (docs/02 §12, data/town_events.json) ---------------

func set_radiant_mode(on: bool) -> void:
	radiant_mode = on
	ResolveSystemScript.radiant = on


## Called when the party is back (main.gd, after end_of_expedition_week). Ends the old
## event, maybe draws a new one (or `force_id`) and applies its immediate effects.
## `idle` = roster heroes who did not go. Returns the report lines.
func draw_town_event(force_id: String = "") -> PackedStringArray:
	active_event_id = ""
	event_flags = {}
	event_report = PackedStringArray()
	var ctx: Dictionary = {
		"week": week,
		"done_once": events_done_once,
		"graveyard": graveyard.size(),
		"inventory": inventory.size(),
		"quebrantos": roster.filter(func(h): return str(h.get("affliction_id", "")) != "").size(),
		"quebrantos_in_party": party.filter(func(h): return str(h.get("affliction_id", "")) != "").size(),
		"cleared": regions_cleared.keys().filter(func(r): return _region_is_cleared(str(r))),
	}
	var id: String = force_id if force_id != "" else TownEventsScript.draw(event_deck, ctx, randi() % 100)
	if id == "" or TownEventsScript.get_event(id).is_empty():
		event_seen = true
		return PackedStringArray()
	active_event_id = id
	event_seen = false
	var ev: Dictionary = active_event()
	if bool(ev.get("once", false)) and not events_done_once.has(id):
		events_done_once.append(id)
	event_report = _apply_event_now(ev)
	return event_report


func _idle_heroes() -> Array:
	return roster.filter(func(h): return not is_in_party(h) and not h.get("dead", false))


## A random catalog row: of `class_id` when given (a town event naming a class), else of an
## unlocked class (P6-24).
func _random_template(class_id: String = "") -> Dictionary:
	var ids: Array = (_heroes_by_id.keys() if class_id != "" else unlocked_class_ids()).filter(func(k): return class_id == "" or str(_heroes_by_id[k].get("class_id", "")) == class_id)
	return _heroes_by_id[ids[randi() % ids.size()]] if not ids.is_empty() else {}


## Effects that happen the moment the event is drawn. Returns report lines.
func _apply_event_now(ev: Dictionary) -> PackedStringArray:
	var fx: Dictionary = TownEventsScript.effects(ev)
	var out: PackedStringArray = PackedStringArray()
	if fx.has("gift_colones"):
		# P8-06: the season's event_gold_pct.
		var gift: int = int(round(int(fx["gift_colones"]) * ModifiersScript.mult(active_modifier(), "event_gold_pct")))
		colones += gift
		out.append(tr("+%d ₡ para la hacienda.") % gift)
	if fx.has("gift_item"):
		var slot: String = str(fx["gift_item"])
		var pool: Array = _item_order.filter(func(i): return str(get_item(str(i)).get("slot", "")) == slot and not is_cursed(str(i)))
		if not pool.is_empty():
			var pick: String = str(pool[randi() % pool.size()])
			if add_item(pick, 1) > 0:
				out.append(tr("Regalo: %s (en la alforja).") % get_item(pick).get("name", pick))
			else:
				out.append(tr("Regalaban %s, pero no cabía en la alforja.") % get_item(pick).get("name", pick))
	if fx.has("idle_stress"):
		for h in _idle_heroes():
			StressSystemScript.add_stress(h, int(fx["idle_stress"]))
		out.append(tr("Héroes que se quedaron: %+d estrés.") % int(fx["idle_stress"]))
	if bool(fx.get("idle_cure_quebranto", false)):
		for h in _idle_heroes():
			if str(h.get("affliction_id", "")) != "":
				out.append(tr("%s sale de su quebranto.") % h.get("name", "?"))
				h["affliction_id"] = ""
	if bool(fx.get("all_cure_quebranto", false)):
		for h in roster:
			if str(h.get("affliction_id", "")) != "":
				out.append(tr("%s sale de su quebranto.") % h.get("name", "?"))
				h["affliction_id"] = ""
	if fx.has("idle_class_level"):
		for h in _idle_heroes():
			if str(h.get("class_id", "")) == str(fx["idle_class_level"]) and int(h.get("resolve_level", 0)) < ResolveSystemScript.MAX_LEVEL:
				h["resolve_level"] = int(h["resolve_level"]) + 1
				h["resolve_xp"] = maxi(int(h.get("resolve_xp", 0)), ResolveSystemScript.xp_for_level(int(h["resolve_level"])))
				recompute_stats(h)
				out.append(tr("%s sube a Resolución %d.") % [h.get("name", "?"), int(h["resolve_level"])])
	if fx.get("add_recruits", null) is Dictionary:
		var ar: Dictionary = fx["add_recruits"]
		for _k in int(ar.get("count", 1)):
			var t: Dictionary = _random_template(str(ar.get("class", "")))
			if not t.is_empty():
				recruit_pool.append(_instantiate_hero(t))
		out.append(tr("Nuevos candidatos en la terminal."))
	if fx.has("extra_recruits"):
		for _k in int(fx["extra_recruits"]):
			recruit_pool.append(_instantiate_hero(_random_template()))
		out.append(tr("+%d candidatos en la terminal.") % int(fx["extra_recruits"]))
	if fx.get("hire_veteran", null) is Dictionary:
		var hv: Dictionary = fx["hire_veteran"]
		var vet: Dictionary = _instantiate_hero(_random_template())
		# Like DD's experienced recruits: skills already trained as far as their level allows.
		_season_recruit(vet, int(hv.get("level", 6)))
		vet["hire_price"] = int(hv.get("price", 6000))
		recruit_pool.append(vet)
		out.append(tr("%s (%s, Resolución %d) espera en la terminal.") % [vet.get("name", "?"), vet.get("class_name", ""), int(vet["resolve_level"])])
	for _k in int(fx.get("add_roster_free", 0)):
		if roster.size() >= roster_cap():
			out.append(tr("No hay camas libres para el forastero."))
			break
		var fr: Dictionary = _instantiate_hero(_random_template())
		fr["uid"] = _take_uid()
		roster.append(fr)
		out.append(tr("%s (%s) se une a la hacienda.") % [fr.get("name", "?"), fr.get("class_name", "")])
	var steal: int = int(fx.get("steal_items", 0))
	for _k in steal:
		var loose: Array = inventory.filter(func(s): return not get_item(str(s["id"])).has("class_only"))  # P9-30: nobody steals a story
		if loose.is_empty():
			break
		var slot_d: Dictionary = loose[randi() % loose.size()]
		var sid: String = str(slot_d["id"])
		remove_item(sid, 1)
		stolen_items.append(sid)
		out.append(tr("Se robaron: %s.") % get_item(sid).get("name", sid))
	return out


## Día de los Difuntos: up to N fallen heroes to choose from (stable while the event lasts).
func resurrect_candidates() -> Array:
	var n: int = int(TownEventsScript.effects(active_event()).get("resurrect", 0))
	if n <= 0 or bool(event_flags.get("resurrected", false)):
		return []
	# Most recent first, one per hero.
	var out: Array = []
	var seen: Dictionary = {}
	for k in range(graveyard.size() - 1, -1, -1):
		var uid: int = int(graveyard[k].get("uid", 0))
		if not seen.has(uid):
			seen[uid] = true
			out.append(graveyard[k])
		if out.size() >= n:
			break
	return out


## Cementerio (P9-40): flowers on a grave, once a week, calm everyone at home a little.
func leave_flowers(uid: int) -> String:
	var g: Dictionary = RecordsScript.grave(records, uid)
	if g.is_empty():
		return tr("Aquí no hay nadie enterrado.")
	if not RecordsScript.flower(records, uid, week):
		return tr("Las flores de esta semana ya están puestas.")
	var calm: int = BalanceScript.int_of("cemetery.flowers_stress")
	for h in roster:
		if h is Dictionary and not bool(h.get("dead", false)):
			StressSystemScript.add_stress(h, -calm)
	return tr("Flores para %s. En la hacienda se habla más bajito esa tarde: estrés -%d a cada héroe.") % [g.get("name", "?"), calm]


# --- Town residents (P9-41, doc 02 §12.3; data/residents.json) -----------------------------

## What the residents know about the campaign (scripts/domain/residents.gd `met`).
func resident_ctx() -> Dictionary:
	var fallen: Array = records["fallen"].filter(func(g): return int(g.get("back", 0)) == 0)
	return {"week": week, "clears": RegionProgressScript.cleared_count(regions_cleared), "colones": colones,
		"cleared": regions_cleared.keys().filter(func(r): return _region_is_cleared(str(r))),
		"story": story_flags.keys().filter(func(k): return bool(story_flags[k])),
		"deaths": RecordsScript.dead_count(records), "event": active_event_id,
		"fallen_last_week": not fallen.is_empty() and int(fallen[-1].get("week", 0)) == week - 1}


## Closed by the week's town event (`closed_by`): nobody to talk to.
func resident_away(r: Dictionary) -> bool:
	return r.get("closed_by", []).any(func(c): return TownEventsScript.is_closed(active_event(), str(c)))


## Ids of the residents with something new to say this week (drawn the first time it is asked).
func resident_offers() -> Array:
	if int(residents["offers"].get("week", -1)) != week:
		var away: Array = ResidentsScript.all().filter(resident_away).map(func(r): return str(r["building"]))
		residents["offers"] = {"week": week, "ids": ResidentsScript.draw(residents, resident_ctx(), away)}
	return residents["offers"]["ids"]


## The new conversation of `resident_id` ({} if they have nothing new this week).
func resident_step(resident_id: String) -> Dictionary:
	if not resident_offers().has(resident_id):
		return {}
	return ResidentsScript.next_step(ResidentsScript.get_resident(resident_id), residents, resident_ctx())


## Why a choice can't be taken now ("" if it can).
func resident_choice_block(choice: Dictionary) -> String:
	var fx: Dictionary = choice.get("effects", {})
	if colones < -int(fx.get("colones", 0)):
		return tr("No alcanza: cuesta %d ₡.") % -int(fx["colones"])
	if fx.has("give") and item_count(str(fx["give"])) <= 0:
		return tr("Hace falta llevar: %s.") % get_item(str(fx["give"])).get("name", "?")
	if fx.has("item") and inventory.size() >= inventory_slots() and item_count(str(fx["item"])) <= 0:
		return tr("No cabe en la alforja: haga campo primero.")
	return ""


## What a choice does, one short line per effect, for its button.
func resident_effect_lines(choice: Dictionary) -> PackedStringArray:
	var fx: Dictionary = choice.get("effects", {})
	var out := PackedStringArray()
	if fx.has("colones"):
		out.append(tr("%+d ₡") % int(fx["colones"]))
	if fx.has("reliquias"):
		out.append(tr_n("+%d Reliquia", "+%d Reliquias", int(fx["reliquias"])) % int(fx["reliquias"]))
	if fx.has("give"):
		out.append(tr("Entrega: %s") % get_item(str(fx["give"])).get("name", "?"))
	if fx.has("item"):
		out.append(tr("Recibe: %s") % get_item(str(fx["item"])).get("name", "?"))
	if fx.has("stress"):
		out.append(tr("%+d de estrés a cada héroe") % int(fx["stress"]))
	if fx.has("sale"):
		out.append(tr("%s: %d%% esta semana") % [ResidentsScript.place_name(str(fx["sale"]["at"])), int(fx["sale"]["pct"])])
	return out


## Answers a resident: the conversation is over and the choice does what it says. "" or why not.
func resident_answer(resident_id: String, choice_id: String) -> String:
	var step: Dictionary = resident_step(resident_id)
	for c in step.get("choices", []):
		if str(c["id"]) != choice_id:
			continue
		var why: String = resident_choice_block(c)
		if why != "":
			return why
		var fx: Dictionary = c.get("effects", {})
		colones += int(fx.get("colones", 0))
		reliquias += int(fx.get("reliquias", 0))
		if fx.has("give"):
			remove_item(str(fx["give"]), 1)
		if fx.has("item"):
			add_item(str(fx["item"]), 1)
		if fx.has("stress"):
			for h in roster:
				if not bool(h.get("dead", false)):
					StressSystemScript.add_stress(h, int(fx["stress"]))
		if fx.has("sale"):
			residents["sales"][str(fx["sale"]["at"])] = {"week": week, "pct": int(fx["sale"]["pct"])}
		ResidentsScript.hear(residents, resident_id, str(step["id"]), choice_id, week)
		return ""
	return tr("Ya no se puede.")


func resurrect(uid: int) -> String:
	if resurrect_candidates().filter(func(h): return int(h.get("uid", 0)) == uid).is_empty():
		return tr("Ya no se puede.")
	if roster.size() >= roster_cap():
		return tr("No hay camas libres en la hacienda.")
	for k in graveyard.size():
		var h: Dictionary = graveyard[k]
		if int(h.get("uid", 0)) == uid:
			graveyard.remove_at(k)
			h["dead"] = false
			h.erase("death")
			RecordsScript.came_back(records, uid, week)
			h.erase("mourned")
			h["al_borde"] = false
			h.erase("convaleciente")
			h["equipment"] = {}
			h["stress"] = 0
			h["affliction_id"] = ""
			recompute_stats(h)
			h["hp"] = int(h["hp_max"])
			roster.append(h)
			event_flags["resurrected"] = true
			return tr("%s vuelve del más allá (Resolución %d, sin equipo).") % [h.get("name", "?"), int(h.get("resolve_level", 0))]
	return tr("No se encontró.")


## Paid offers (Limpia general, Agua de coco). Returns a message.
func event_offer() -> Dictionary:
	var o = TownEventsScript.effects(active_event()).get("offer", null)
	return o if o is Dictionary and not bool(event_flags.get("offer_taken", false)) else {}


func take_event_offer() -> String:
	var o: Dictionary = event_offer()
	if o.is_empty():
		return tr("Esa oferta ya no está.")
	var cost: int = int(o.get("cost", 0))
	if colones < cost:
		return tr("No alcanza: cuesta %d ₡.") % cost
	colones -= cost
	event_flags["offer_taken"] = true
	for h in roster:
		if h.get("dead", false):
			continue
		if o.has("all_stress"):
			StressSystemScript.add_stress(h, int(o["all_stress"]))
		if bool(o.get("all_heal", false)):
			h["hp"] = int(h["hp_max"])
			h["al_borde"] = false
	return "%s (-%d ₡)." % [str(o.get("label", tr("Hecho"))), cost]
