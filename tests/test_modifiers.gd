extends SceneTree

## Live-ops content framework (P8-06): event modifiers (data/modifiers.json, seasons that
## follow the campaign week) and trinket sets (data/item_sets.json, a 2-piece bonus).
##   godot --headless --path . -s tests/test_modifiers.gd

const ModifiersScript := preload("res://scripts/domain/modifiers.gd")
const ItemSetsScript := preload("res://scripts/domain/item_sets.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const LightSystemScript := preload("res://scripts/domain/light_system.gd")

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _fresh(gs) -> void:
	gs.end_mission_abandon()
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	gs.colones = 20000
	gs.week = 1
	gs.reliquias = 0
	gs.active_event_id = ""
	gs.event_flags = {}
	gs.building_levels = {}
	gs.selected_difficulty_id = "aprendiz"


## Luz drain, drop multiplier, enemy PV, price, gift, Reliquias and stress, as the game
## computes them right now (a fresh state, one mission started and abandoned).
func _measure(gs) -> Dictionary:
	_fresh(gs)
	var out: Dictionary = {}
	gs.start_mission()
	out["decay"] = int(gs.mission_params["light_decay"])
	out["drop"] = gs.drop_mult()
	out["loot"] = gs.loot_mult()
	out["espanto_hp"] = int(gs.make_enemy("espanto", 0)["hp_max"])
	out["penado_hp"] = int(gs.make_enemy("peon_penado", 0)["hp_max"])
	var h: Dictionary = gs.party[0]
	h["stress"] = 0
	StressSystemScript.add_stress(h, 20)
	out["stress"] = int(h["stress"])
	gs.grant_reliquias(1)
	out["reliquias"] = gs.reliquias
	gs.end_mission_abandon()
	out["stress_mult_after"] = StressSystemScript.season_mult
	out["accessory_price"] = gs.item_price("escapulario")
	out["weapon_price"] = gs.item_price(_first_weapon(gs))
	var c0: int = gs.colones
	gs.draw_town_event("bono_municipal")
	out["gift"] = gs.colones - c0
	gs.active_event_id = ""
	return out


func _first_weapon(gs) -> String:
	for id in gs._item_order:
		if str(gs.get_item(str(id)).get("slot", "")) == "weapon":
			return str(id)
	return ""


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")

	print("Data: the three seasons take turns, with normal weeks between (P9-03)")
	ModifiersScript.clear_override()
	var ids: Array = ModifiersScript.all().map(func(m): return str(m.get("id", "")))
	for want in ["temporada_de_lluvias", "feria_de_la_calle", "mes_de_los_difuntos"]:
		_check(ids.has(want), "%s is in data/modifiers.json" % want)
	_check(ModifiersScript.enabled().size() == 3 and ModifiersScript.selection() == "rotation", "all three are on, in rotation")
	var start: int = int(ModifiersScript.data()["rotation_start_week"])
	var gap: int = int(ModifiersScript.data()["rotation_gap_weeks"])
	_check(start >= 8 and gap >= 1, "none before week 8, and normal weeks between (from week %d, %d normal)" % [start, gap])
	var runs: Array = []  # [id, weeks] in a row over two whole turns
	for w in range(1, start + 6 * (gap + 4)):
		var id: String = str(ModifiersScript.active(w).get("id", ""))
		if runs.is_empty() or str(runs[-1][0]) != id:
			runs.append([id, 0])
		runs[-1][1] += 1
	var want_runs: Array = [["", start - 1]]
	for turn in 2:
		for id in ["temporada_de_lluvias", "feria_de_la_calle", "mes_de_los_difuntos"]:
			want_runs.append([id, 4])
			want_runs.append(["", gap])
	_check(runs == want_runs, "rain, fair, difuntos, normal weeks after each, and again (got %s)" % str(runs))
	_check(int(ModifiersScript.active_slot(start)["left"]) == 4 and int(ModifiersScript.active_slot(start + 3)["left"]) == 1, "the weeks left count down from 4 to 1")
	_fresh(gs)
	_check(gs.active_modifier().is_empty() and ModifiersScript.tooltip(gs.week) == "", "a new campaign starts without a season")
	var base: Dictionary = _measure(gs)

	print("Temporada de lluvias: more Luz drain, more drops")
	ModifiersScript.set_override(["temporada_de_lluvias"])
	_check(str(ModifiersScript.active(1).get("id", "")) == "temporada_de_lluvias", "active in week 1")
	_check(ModifiersScript.active(4).is_empty() == false and ModifiersScript.active(5).is_empty(), "lasts its 4 weeks, then ends")
	_check(int(ModifiersScript.active_slot(2)["left"]) == 3, "week 2: 3 weeks left")
	var rain: Dictionary = _measure(gs)
	_check(rain["decay"] > base["decay"], "Luz drains faster (%d -> %d per move)" % [base["decay"], rain["decay"]])
	_check(is_equal_approx(rain["drop"], base["drop"] * 1.15), "drop chance ×1.15 (%.3f -> %.3f)" % [base["drop"], rain["drop"]])
	_check(rain["espanto_hp"] == base["espanto_hp"] and rain["accessory_price"] == base["accessory_price"] and rain["reliquias"] == base["reliquias"],
		"nothing else changes (enemy PV, prices, Reliquias)")
	_check(ModifiersScript.tooltip(1).begins_with("Temporada: Temporada de lluvias"), "banner tooltip names it")
	_check(ModifiersScript.tooltip(1).contains("Quedan 4 semanas"), "…and says how long it lasts")

	print("Feria de la calle: cheaper Feria, more town-event gold")
	ModifiersScript.set_override(["feria_de_la_calle"])
	var feria: Dictionary = _measure(gs)
	_check(feria["accessory_price"] == int(round(base["accessory_price"] * 0.8)), "accessories −20%% (%d -> %d ₡)" % [base["accessory_price"], feria["accessory_price"]])
	_check(feria["weapon_price"] == base["weapon_price"], "the Taller's prices stay")
	_check(base["gift"] == 1500 and feria["gift"] == 2250, "Partida municipal pays 1500 -> 2250 ₡ (+50%%; got %d)" % feria["gift"])
	_check(feria["decay"] == base["decay"] and is_equal_approx(feria["drop"], base["drop"]), "Luz and drops unchanged")

	print("Mes de los difuntos: tougher espantos, more Reliquias, more stress")
	ModifiersScript.set_override(["mes_de_los_difuntos"])
	var dif: Dictionary = _measure(gs)
	_check(dif["espanto_hp"] > base["espanto_hp"] and dif["espanto_hp"] <= int(ceil(base["espanto_hp"] * 1.15)) + 1,
		"espantos have more PV (%d -> %d)" % [base["espanto_hp"], dif["espanto_hp"]])
	_check(dif["penado_hp"] == base["penado_hp"], "other families keep their PV")
	_check(base["reliquias"] == 1 and dif["reliquias"] == 2, "a Reliquia grant gives one more (1 -> 2)")
	_check(base["stress"] == 20 and dif["stress"] == 22, "stress in an expedition +10%% (20 -> %d)" % dif["stress"])
	_check(is_equal_approx(dif["stress_mult_after"], 1.0), "…and back to normal after the expedition")

	print("Selection: first enabled wins; rotation takes turns; start_week")
	ModifiersScript.set_override(["feria_de_la_calle", "temporada_de_lluvias"])
	_check(str(ModifiersScript.active(1).get("id", "")) == "temporada_de_lluvias", "first_enabled: the first enabled in data order")
	var saved: Dictionary = ModifiersScript._data
	ModifiersScript.clear_override()
	ModifiersScript._data = {"selection": "rotation", "rotation_start_week": 3, "modifiers": [
		{"id": "a", "name": "A", "desc": "a", "enabled": true, "weeks": 2, "effects": {"loot_pct": 50}},
		{"id": "b", "name": "B", "desc": "b", "enabled": false, "weeks": 1, "effects": {"loot_pct": 10}},
		{"id": "c", "name": "C", "desc": "c", "enabled": true, "weeks": 1, "effects": {"drop_pct": 10}}]}
	var seq: PackedStringArray = PackedStringArray()
	for w in range(1, 10):
		seq.append(str(ModifiersScript.active(w).get("id", "-")))
	_check(",".join(seq) == "-,-,a,a,c,a,a,c,a", "rotation from week 3: a a c a a c… (got %s)" % ",".join(seq))
	gs.week = 3
	gs.mission_light = gs.light_max()
	_check(is_equal_approx(gs.loot_mult(), 1.5 * LightSystemScript.loot_mult(gs.mission_light)), "loot_pct: colones found ×1.5")
	ModifiersScript._data = {"selection": "first_enabled", "modifiers": [
		{"id": "late", "name": "L", "desc": "l", "enabled": true, "start_week": 4, "weeks": 0, "effects": {"drop_pct": 5}}]}
	_check(ModifiersScript.active(3).is_empty() and str(ModifiersScript.active(40).get("id", "")) == "late", "start_week 4, weeks 0: from week 4 to the end")
	_check(int(ModifiersScript.active_slot(9)["left"]) == -1 and ModifiersScript.left_text(-1) == "Toda la campaña", "…shown as 'Toda la campaña'")
	ModifiersScript._data = saved
	ModifiersScript.clear_override()
	_check(ModifiersScript.selection() == "rotation" and ModifiersScript.active(1).is_empty(), "override cleared: back to the shipped data")

	print("Trinket set: Atuendo de sabanero")
	_fresh(gs)
	var sd: Dictionary = ItemSetsScript.get_set("sabanero")
	_check(not sd.is_empty() and ItemSetsScript.pieces(sd) == 2, "set 'sabanero' needs 2 pieces")
	_check(str(gs.get_item("faja_de_sabanero").get("set", "")) == "sabanero" and str(gs.get_item("panuelo_de_sabanero").get("set", "")) == "sabanero",
		"Faja de sabanero and Pañuelo rojo de sabanero are its pieces")
	var h: Dictionary = gs.party[0]
	h["equipment"] = {}
	gs.recompute_stats(h)
	var spd0: int = int(h["speed"])
	var acc0: int = int(h["accuracy"])
	var stun0: int = int(h["status_resist"].get("aturdido", 0))
	gs.add_item("faja_de_sabanero", 1)
	gs.add_item("panuelo_de_sabanero", 1)
	_check(gs.equip(h, "faja_de_sabanero", "accessory1") == "", "equip the faja")
	_check(int(h["speed"]) == spd0 and int(h["accuracy"]) == acc0 and int(h["status_resist"].get("aturdido", 0)) == stun0, "1 piece: no set bonus")
	var hs: Array = gs.hero_sets(h)
	_check(hs.size() == 1 and int(hs[0]["worn"]) == 1 and not bool(hs[0]["on"]), "hero card: Juego (1/2), off")
	_check(gs.equip(h, "panuelo_de_sabanero", "accessory2") == "", "equip the pañuelo")
	_check(int(h["speed"]) == spd0 + 1 and int(h["accuracy"]) == acc0 + 2, "2 pieces: +1 Velocidad, +2 Precisión (on top of each piece)")
	_check(int(h["status_resist"].get("aturdido", 0)) == stun0 + 10, "2 pieces: +10% Resist. aturdimiento")
	hs = gs.hero_sets(h)
	_check(hs.size() == 1 and int(hs[0]["worn"]) == 2 and bool(hs[0]["on"]), "hero card: Juego (2/2), on")
	_check(gs.unequip(h, "accessory1") == "", "take the faja off")
	_check(int(h["speed"]) == spd0 and int(h["accuracy"]) == acc0 and int(h["status_resist"].get("aturdido", 0)) == stun0, "unequipped: the set bonus goes away")
	_check(ItemSetsScript.active([gs.get_item("faja_de_sabanero"), gs.get_item("faja_de_sabanero")]).is_empty(), "two copies of one piece are not a set")
	var tip: Array = gs.item_tooltip_parts("faja_de_sabanero")["stats"]
	_check(tip.any(func(l): return str(l).begins_with("Juego: Atuendo de sabanero")) and tip.any(func(l): return str(l).begins_with("Con 2 piezas:")),
		"item tooltip names the set and its 2-piece bonus")
	_check(gs.shop_of("faja_de_sabanero") == "feria" and gs.shop_of("panuelo_de_sabanero") == "feria", "set pieces are sold at the Feria Nocturna")

	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
