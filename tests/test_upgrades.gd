extends SceneTree

## Building upgrades + Reliquias del Abuelo + level-tiered prices (P3-14 / P3-16 / P3-18 /
## P3-21): buying and refusing, every track's effect, tier prices, Reliquia sources, saves.
##   godot --headless --path . -s tests/test_upgrades.gd

const UpgradesScript := preload("res://scripts/domain/building_upgrades.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const HubActivitiesScript := preload("res://scripts/domain/hub_activities.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const GearRanksScript := preload("res://scripts/domain/gear_ranks.gd")

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.active_event_id = ""
	gs.building_levels = {}
	gs.reliquias = 0
	gs.colones = 50000

	# Data: every service building has tracks; a new campaign starts at the base values.
	for bid in ["casa_comunal", "iglesia", "cantina", "guardabosques"]:
		_check(not UpgradesScript.tracks(bid).is_empty(), "%s has upgrade tracks" % bid)
	_check(gs.skill_rank_cap() == 3, "a new campaign teaches up to rank 3")
	_check(gs.camp_class_skills_per_camp() == CampingSystemScript.class_skills_per_camp(), "no extra fogata skills yet")

	# Buying: Reliquias and colones both needed, levels in order, max level refused.
	_check(gs.buy_upgrade("casa_comunal", "maestria_oficio").contains("Reliquias"), "no Reliquias: refused")
	gs.reliquias = 20
	gs.colones = 100
	_check(gs.buy_upgrade("casa_comunal", "maestria_oficio").contains("No alcanza"), "no colones: refused")
	gs.colones = 50000
	var c0: int = gs.colones
	var cost: Dictionary = UpgradesScript.next_cost(gs.building_levels, "casa_comunal", "maestria_oficio")
	gs.buy_upgrade("casa_comunal", "maestria_oficio")
	_check(gs.upgrade_level("casa_comunal", "maestria_oficio") == 1 and gs.reliquias == 20 - int(cost["reliquias"]) \
		and gs.colones == c0 - int(cost["colones"]), "a level costs its Reliquias and colones")
	_check(gs.skill_rank_cap() == 4, "Maestría 1: rank cap 4")
	gs.fragmentos = 0
	_check(gs.buy_upgrade("casa_comunal", "maestria_oficio").contains("Fragmentos"), "Maestría 2 also needs a Fragmento Infernal (P6-05)")
	gs.fragmentos = 1
	gs.buy_upgrade("casa_comunal", "maestria_oficio")
	_check(gs.skill_rank_cap() == 5 and gs.fragmentos == 0, "Maestría 2: rank cap 5, the Fragmento spent")
	_check(gs.buy_upgrade("casa_comunal", "maestria_oficio").contains("máximo"), "max level: refused")

	# A town event that closes the building blocks its upgrades too.
	gs.active_event_id = _closing_event(gs, "iglesia")
	if gs.active_event_id != "":
		_check(gs.upgrade_block_reason("iglesia", "iglesia_limosna").contains("cerrado"), "closed building: no upgrades this week")
	gs.active_event_id = ""

	# Plan de Formación: rank prices down.
	var hero: Dictionary = gs.party[0]
	hero["resolve_level"] = 6
	var sid: String = str(hero["skill_ids"][0])
	var full: int = gs.skill_rank_cost(hero, sid)
	gs.building_levels["casa_comunal"]["plan_formacion"] = 3
	_check(gs.skill_rank_cost(hero, sid) == int(round(full * 0.5)), "Plan de Formación 3: ranks at half price (%d → %d)" % [full, gs.skill_rank_cost(hero, sid)])

	# P3-14: Iglesia / Cantina / EBAIS prices by resolve tier.
	var low: Dictionary = gs.party[1]
	var high: Dictionary = gs.party[2]
	low["resolve_level"] = 0
	high["resolve_level"] = 5
	var m: Array = BalanceScript.arr("hub.tier_price_mult")
	var base: int = gs.activity_cost("iglesia", "rezo")
	_check(gs.activity_cost("iglesia", "rezo", low) == base, "level 0 pays the base Iglesia price")
	_check(gs.activity_cost("iglesia", "rezo", high) == int(round(base * float(m[2]))), "level 5 pays ×%s" % m[2])
	low["hp"] = int(low["hp_max"]) - 10
	high["hp"] = int(high["hp_max"]) - 10
	_check(gs.heal_cost(high) == int(round(gs.heal_cost(low) * float(m[2]))), "EBAIS: the same wound costs ×%s at level 5" % m[2])

	# P3-18: cheaper, more relief, more slots.
	var base_slots: int = gs.activity_slots("cantina", "juegos_de_azar")
	var base_rel: Array = gs.activity_relief_range("cantina", "juegos_de_azar")
	gs.building_levels["cantina"] = {"cantina_fiado": 3, "cantina_alivio": 3, "cantina_corredor": 2}
	_check(gs.activity_cost("cantina", "juegos_de_azar", low) == int(round(HubActivitiesScript.activity("cantina", "juegos_de_azar")["cost"] * 0.7)), "Cuenta al Fiado 3: -30% at the Cantina")
	_check(gs.activity_slots("cantina", "juegos_de_azar") == base_slots + 2, "Corredor Techado 2: +2 slots")
	var rel: Array = gs.activity_relief_range("cantina", "juegos_de_azar")
	_check(int(rel[1]) > int(base_rel[1]), "Marimba de Planta 3: more relief (%s → %s)" % [base_rel, rel])
	_check(gs.activity_cost("iglesia", "rezo", low) == base, "Cantina upgrades don't touch the Iglesia")

	# P3-21: Guardabosques.
	var learn: int = gs.camp_price("learn")
	var swap: int = gs.camp_price("shared_swap")
	gs.building_levels["guardabosques"] = {"guia_supervivencia": 1, "entrenamiento_patrulla": 2}
	_check(gs.camp_price("learn") == int(round(learn * 0.5)) and gs.camp_price("shared_swap") == swap, "Patrulla 2: lessons half price, the shared swap unchanged")
	_check(gs.camp_class_skills_per_camp() == CampingSystemScript.class_skills_per_camp() + 1, "Guía: one more class skill per fogata")
	var camper: Dictionary = gs.party[3]
	camper["camp_known"] = CampingSystemScript.class_pool(camper).map(func(sk): return str(sk["id"]))
	camper["camp_fixed"] = ""
	_check(CampingSystemScript.deal_hand(camper, gs.camp_extra_class_skills()).size() == CampingSystemScript.deal_hand(camper).size() + 1, "the fogata hand grows by one")

	# Reliquias: objective by difficulty, curio outcome, elite chance.
	gs.reliquias = 0
	gs.selected_difficulty_id = "veterano"
	for h in gs.party:
		h["resolve_level"] = 3
	_check(gs.start_mission(), "a Veterano expedition starts")
	gs.apply_objective_rewards()
	_check(gs.reliquias == 2 and int(gs.mission_ledger.get("reliquias", 0)) == 2, "Veterano objective: +2 Reliquias (in the ledger)")
	gs.apply_event_outcome({"reliquias": 1})
	_check(gs.reliquias == 3, "a curio outcome gives a Reliquia")
	BalanceScript.override("upgrades.elite_reliquia_chance", 1.0)
	_check(gs.roll_elite_reliquia() != "" and gs.reliquias == 4, "elite win at chance 1: +1 Reliquia")
	BalanceScript.override("upgrades.elite_reliquia_chance", 0.0)
	_check(gs.roll_elite_reliquia() == "" and gs.reliquias == 4, "…at chance 0: none")
	BalanceScript.reset()
	gs.end_mission_abandon()
	gs.selected_difficulty_id = "aprendiz"

	# Save round trip, and v14 saves: Maestría from the best rank already bought.
	var d: Dictionary = gs.to_save_dict()
	var lv_before: Dictionary = gs.building_levels.duplicate(true)
	gs.building_levels = {}
	gs.reliquias = 0
	gs.apply_save_data(JSON.parse_string(JSON.stringify(d)))
	_check(gs.reliquias == 4 and gs.building_levels == lv_before, "Reliquias and upgrade levels survive a save")
	var old: Dictionary = JSON.parse_string(JSON.stringify(d))
	old.erase("reliquias")
	old.erase("building_levels")
	old["version"] = 14
	old["roster"][0]["skill_ranks"] = {str(old["roster"][0]["skill_ids"][0]): 5}
	gs.apply_save_data(old)
	_check(gs.skill_rank_cap() == 5 and gs.reliquias == 0, "v14 save with a rank-5 skill: Maestría maxed, no Reliquias")
	old["roster"][0]["skill_ranks"] = {}
	gs.apply_save_data(old)
	_check(gs.skill_rank_cap() == 3, "v14 save without high ranks: cap 3")

	# P3-05e: Bodega de Hierros, more weapons and armor in the Taller every week.
	gs.active_event_id = ""
	gs.building_levels = {}
	gs.reliquias = 10
	gs.colones = 50000
	var tw: int = BalanceScript.int_of("taller.stock_weapons")
	var ta: int = BalanceScript.int_of("taller.stock_armor")
	gs.refresh_taller()
	_check(gs.taller_stock.size() == tw + ta, "Taller without upgrade: %d weapons + %d armors" % [tw, ta])
	_check(gs.buy_upgrade("taller", "bodega_hierros").contains("nivel 1") and gs.taller_stock.size() == tw + ta + 2, "Bodega de Hierros 1: one more weapon and one more armor right away")
	_check(gs.taller_stock.size() == _unique(gs.taller_stock), "…nothing twice")
	gs.end_of_expedition_week()
	var weapons: int = gs.taller_stock.filter(func(i): return str(gs.get_item(str(i)).get("slot", "")) == "weapon").size()
	_check(weapons == tw + 1 and gs.taller_stock.size() == tw + ta + 2, "…and every week after (%d weapons)" % weapons)

	# P3-05b: the Feria Nocturna's two tracks and its cursed trinkets.
	gs.active_event_id = ""
	gs.building_levels = {}
	gs.reliquias = 10
	gs.colones = 50000
	var size0: int = BalanceScript.int_of("feria.stock_size")
	var ordinary := func(): return gs.feria_stock.filter(func(i): return not gs.is_cursed(str(i))).size()
	BalanceScript.override("feria.cursed_chance", 0.0)
	gs.refresh_feria()
	_check(ordinary.call() == size0 and gs.feria_stock.size() == size0, "no curse rolled: %d accessories, none cursed" % size0)
	_check(gs.buy_upgrade("feria", "feria_puestos").contains("nivel 1") and gs.feria_stock.size() == size0 + 1, "Tamaño de Puestos 1: one more accessory on the stall right away")
	_check(gs.feria_stock.size() == _unique(gs.feria_stock), "…no accessory twice")
	gs.end_of_expedition_week()
	_check(ordinary.call() == size0 + 1, "…and every week after (%d)" % ordinary.call())
	var acc: String = str(gs.feria_stock[0])
	var list_price: int = int(gs.get_item(acc)["price"])
	gs.buy_upgrade("feria", "feria_cadena")
	_check(gs.item_price(acc) == int(round(list_price * 0.9)), "Cadena de Comerciantes 1: Feria prices -10%")
	_check(gs.item_price("gallo_pinto") == int(gs.get_item("gallo_pinto")["price"]), "…the Pulpería's are not touched")
	_check(gs.sell_price(acc) == list_price / 2, "…selling back still pays half the list price")
	BalanceScript.override("feria.cursed_chance", 1.0)
	gs.refresh_feria()
	var cursed: Array = gs.feria_stock.filter(func(i): return gs.is_cursed(str(i)))
	_check(cursed.size() == 1 and ordinary.call() == size0 + 1, "a curse rolled: one cursed trinket on top of the stall")
	var cid: String = str(cursed[0]) if not cursed.is_empty() else ""
	_check(gs.shop_of(cid) == "feria", "…sold at the Feria")
	BalanceScript.reset()
	var h: Dictionary = gs.roster[0]
	for slot in ["accessory1", "accessory2"]:
		gs.unequip(h, slot)
	var hp0: int = int(h["hp_max"])
	gs.add_item("espuela_del_mandador", 1)
	gs.equip(h, "espuela_del_mandador", "accessory1")
	_check(int(h["hp_max"]) == hp0 - 6, "Espuela del Mandador: -6 PV máx. while worn (%d -> %d)" % [hp0, int(h["hp_max"])])
	gs.unequip(h, "accessory1")
	_check(int(h["hp_max"]) == hp0, "…back when taken off")
	var gifts: int = 0
	var infernal_gifts: int = 0
	for k in 60:
		gs.inventory.clear()
		gs.apply_event_outcome({"random_equipment": true})
		gifts += gs.inventory.filter(func(e): return gs.is_cursed(str(e["id"]))).size()
		infernal_gifts += gs.inventory.filter(func(e): return gs.is_infernal(str(e["id"]))).size()
	_check(gifts == 0, "curios never hand out a cursed trinket")
	# P7-08: a gift of infernal gear made "…paid with colones and Fragmentos" flaky (the piece
	# was already in the alforja when the Taller's one was bought).
	_check(infernal_gifts == 0, "…nor infernal gear (P6-50: only for Fragmentos)")

	# P3-05d: Taller weapon / armor ranks, capped by Forja de Machetes / Chapería de Armaduras.
	gs.active_event_id = ""
	gs.building_levels = {}
	gs.reliquias = 10
	gs.colones = 50000
	var w: Dictionary = gs.roster[0]
	w["gear_ranks"] = {}
	w["resolve_level"] = 6
	gs.add_item("machete_cartago", 1)
	gs.equip(w, "machete_cartago", "weapon")
	gs.recompute_stats(w)
	var dmg1: int = int(w["dmg_bonus"])
	var acc1: int = int(w["accuracy"])
	_check(gs.gear_rank_cap("weapon") == 2 and gs.gear_rank_cap("armor") == 2, "a new Taller works weapons and armor up to rank 2")
	var c2: int = gs.colones
	_check(gs.buy_gear_rank(w, "weapon").contains("rango 2") and c2 - gs.colones == 600, "Afilar: rank 2 for 600 ₡")
	_check(int(w["dmg_bonus"]) == dmg1 + 1 and int(w["accuracy"]) == acc1 + 1, "…+1 daño, +1 precisión while the weapon is worn")
	_check(gs.gear_rank_block_reason(w, "weapon").contains("Forja de Machetes"), "rank 3 needs the Forja de Machetes")
	gs.buy_upgrade("taller", "forja_machetes")
	_check(gs.gear_rank_cap("weapon") == 3 and gs.gear_rank_block_reason(w, "weapon") == "", "Forja 1: rank 3 open")
	gs.buy_upgrade("taller", "horno_eficiente")
	_check(gs.gear_rank_cost(w, "weapon") == int(round(1300 * 0.85)), "Horno Eficiente 1: -15%% (%d ₡)" % gs.gear_rank_cost(w, "weapon"))
	gs.buy_gear_rank(w, "weapon")
	gs.unequip(w, "weapon")
	_check(int(w["dmg_bonus"]) == dmg1 - int(gs.get_item("machete_cartago")["bonus"]["damage"]) and GearRanksScript.rank(w, "weapon") == 3,
		"without a weapon the rank doesn't count, but the hero keeps it (rank 3)")
	var young: Dictionary = gs.roster[1]
	young["gear_ranks"] = {}
	young["resolve_level"] = 0
	gs.building_levels["taller"]["chaperia_armaduras"] = 3
	young["gear_ranks"]["armor"] = 2
	_check(gs.gear_rank_block_reason(young, "armor").begins_with("Necesita resolución"), "rank 3 needs resolve, as skill ranks do")
	young["gear_ranks"]["armor"] = 4
	young["resolve_level"] = 6
	gs.fragmentos = 1
	_check(gs.gear_rank_block_reason(young, "armor").contains("Fragmento"), "rank 5 also costs Fragmentos Infernales (P6-05)")
	gs.fragmentos = 2
	gs.buy_gear_rank(young, "armor")
	_check(GearRanksScript.rank(young, "armor") == 5 and gs.fragmentos == 0, "…paid: rank 5")
	var gsave: Dictionary = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.apply_save_data(gsave)
	_check(GearRanksScript.rank(gs.roster[1], "armor") == 5 and GearRanksScript.rank(gs.roster[0], "weapon") == 3, "weapon / armor ranks survive a save")
	for e in gsave["roster"]:
		e.erase("gear_ranks")
	gsave["version"] = 16
	gs.apply_save_data(gsave)
	_check(GearRanksScript.rank(gs.roster[1], "armor") == 1, "v16 save: everyone at rank 1")

	_p650(gs)
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


## A town event id that closes `building` (or "" if none does).
func _unique(a: Array) -> int:
	var seen: Dictionary = {}
	for x in a:
		seen[x] = true
	return seen.size()


func _closing_event(gs, building: String) -> String:
	for e in gs.TownEventsScript.data().get("events", []):
		if (e.get("effects", {}).get("closed", []) as Array).has(building):
			return str(e["id"])
	return ""


## P6-50: the Terminal, the Clínica and the Pulpería tracks, the Fragmentos tiers and the
## infernal gear.
func _p650(gs) -> void:
	print("P6-50 full meta progression")
	gs.reset_party_from_catalog()
	gs.active_event_id = ""
	gs.building_levels = {}
	gs.reliquias = 100
	gs.fragmentos = 0
	gs.colones = 200000
	for bid in ["terminal", "clinica", "pulperia"]:
		_check(not UpgradesScript.tracks(bid).is_empty(), "%s has upgrade tracks" % bid)
	# Terminal.
	_check(gs.roster_cap() == 16, "a new campaign has 16 beds (owner 2026-12-17: start lower)")
	gs.buy_upgrade("terminal", "dormitorios_cuadrilla")
	_check(gs.roster_cap() == 22, "Dormitorios de Cuadrilla: 22 beds")
	gs.refresh_recruits()
	var pool0: int = gs.recruit_pool.size()
	gs.buy_upgrade("terminal", "rutas_regionales")
	_check(gs.recruit_pool_size() == pool0 + 1 and gs.recruit_pool.size() == pool0 + 1, "Rutas Regionales: one more candidate, at once")
	BalanceScript.override("upgrades.veteran_recruit_chance", 1.0)
	gs.refresh_recruits()
	_check(gs.recruit_pool.all(func(r): return int(r["resolve_level"]) == 0), "no veterans before Veteranos Recomendados")
	gs.buy_upgrade("terminal", "veteranos_recomendados")
	gs.buy_upgrade("terminal", "veteranos_recomendados")
	gs.refresh_recruits()
	_check(gs.recruit_pool.all(func(r): return int(r["resolve_level"]) in [1, 2]), "with it, candidates arrive at Resolución 1-2")
	var vet: Dictionary = gs.recruit_pool[0]
	var vr: int = gs.SkillRanksScript.default_rank_for_level(int(vet["resolve_level"]))
	_check((vet["skill_ids"] as Array).all(func(sid): return int(vet["skill_ranks"].get(str(sid), 1)) == vr), "…with their skills ranked to match")
	_check(gs.upgrade_block_reason("terminal", "veteranos_recomendados").contains("Fragmento"), "the last level costs Fragmentos Infernales")
	BalanceScript.override("upgrades.veteran_recruit_chance", 0.5)
	# Clínica + EBAIS.
	var h: Dictionary = gs.roster[0]
	h["hp"] = maxi(1, int(h["hp_max"]) - 20)
	var heal0: int = gs.heal_cost(h)
	gs.buy_upgrade("clinica", "equipo_medico_ritual")
	_check(gs.heal_cost(h) == int(round(heal0 * 0.85)), "Equipo Médico-Ritual: the EBAIS costs 15%% less (%d → %d)" % [heal0, gs.heal_cost(h)])
	gs.QuirksScript.add(h, "pachorra")
	gs.QuirksScript.add(h, "delicadito")
	var price0: int = _clinic_price(gs, h, "pachorra")
	gs.buy_upgrade("clinica", "archivo_costumbres")
	_check(_clinic_price(gs, h, "pachorra") == int(round(price0 * 0.85)), "Archivo de Costumbres: treatments cost 15% less")
	gs.clinic_treat(h, "pachorra", "remove")
	_check(gs.clinic_treat(h, "delicadito", "remove").contains("ya tuvo"), "one negative treatment a week")
	gs.buy_upgrade("clinica", "sala_pacientes")
	gs.clinic_treat(h, "delicadito", "remove")
	_check(not gs.QuirksScript.of(h).any(func(e): return str(e["id"]) == "delicadito"), "Sala de Pacientes: a second one the same week")
	var old: Dictionary = {"week": gs.week, "remove_negative": true}
	var oh: Dictionary = {"clinic": old}
	_check(gs.QuirksScript.used_this_week(oh, "remove_negative", gs.week, 1) and not gs.QuirksScript.used_this_week(oh, "remove_negative", gs.week, 2), "an old save's true counts as one")
	# Pulpería.
	var slots0: int = gs.inventory_slots()
	gs.buy_upgrade("pulperia", "despensa_central")
	_check(gs.inventory_slots() == slots0 + 4, "Despensa Central: +4 alforja slots")
	var cafe: String = "cafe_chorreado" if not gs.get_item("cafe_chorreado").is_empty() else ""
	if cafe != "":
		var p0: int = gs.item_price(cafe)
		gs.buy_upgrade("pulperia", "cuenta_pulperia")
		_check(gs.item_price(cafe) == int(round(p0 * 0.9)), "Cuenta en la Pulpería: consumables 10% cheaper")
	# Fragmentos tiers on older tracks.
	for t in [["iglesia", "iglesia_alivio"], ["cantina", "cantina_alivio"], ["feria", "feria_puestos"], ["taller", "bodega_hierros"], ["guardabosques", "guia_supervivencia"]]:
		var tr: Dictionary = UpgradesScript.track(t[0], t[1])
		_check(int((tr["levels"] as Array)[-1].get("fragmentos", 0)) > 0, "%s's last level costs Fragmentos" % t[1])
	# Infernal gear: never in the ordinary stock; on top of it once the Fragua is lit.
	var infernal: Array = gs.all_item_ids().filter(func(id): return gs.is_infernal(str(id)))
	_check(infernal.size() >= 9, "there is infernal gear (%d pieces)" % infernal.size())
	for _w in 5:
		gs.refresh_taller()
		gs.refresh_feria()
		_check(not (gs.taller_stock + gs.feria_stock).any(func(id): return gs.is_infernal(str(id))), "no infernal piece without the late-gear tracks")
	gs.fragmentos = 2
	gs.buy_upgrade("taller", "fragua_infernal")
	var late: Array = gs.taller_stock.filter(func(id): return gs.is_infernal(str(id)))
	_check(late.size() == 1, "Fragua Infernal: one infernal piece arrives at once")
	gs.refresh_taller()
	late = gs.taller_stock.filter(func(id): return gs.is_infernal(str(id)))
	_check(late.size() == 1, "…and one every week")
	var piece: String = str(late[0])
	gs.fragmentos = 0
	_check(gs.buy_item(piece).contains("Fragmento"), "buying it needs its Fragmentos")
	gs.fragmentos = 5
	var col0: int = gs.colones
	var n0: int = gs.item_count(piece)
	gs.buy_item(piece)
	_check(gs.item_count(piece) == n0 + 1 and gs.fragmentos == 5 - gs.item_fragmentos(piece) and gs.colones == col0 - gs.item_price(piece), "…paid with colones and Fragmentos")
	_check(gs.sell_price(piece) == int(floor(int(gs.get_item(piece)["price"]) * BalanceScript.num("hub.sell_rate"))), "selling pays half its colones")
	gs.fragmentos = 2
	gs.buy_upgrade("feria", "puesto_medianoche")
	_check(gs.feria_stock.filter(func(id): return gs.is_infernal(str(id))).size() == 1, "Puesto de Medianoche: one infernal accessory")
	# Saves keep the new buildings' levels.
	var sv: Dictionary = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.building_levels = {}
	gs.apply_save_data(sv)
	_check(gs.upgrade_level("terminal", "dormitorios_cuadrilla") == 1 and gs.upgrade_level("clinica", "sala_pacientes") == 1, "the new tracks survive a save")


func _clinic_price(gs, h: Dictionary, qid: String) -> int:
	for o in gs.clinic_options(h):
		if str(o["id"]) == qid:
			return int(o["actions"][0]["cost"])
	return -1
