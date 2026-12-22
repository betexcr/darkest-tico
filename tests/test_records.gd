extends SceneTree

## What the hacienda remembers (P9, scripts/domain/records.gd, GameState.records): the Bitácora
## (P9-83): a row per expedition, the last 100, the campaign's totals; saved, older saves start
## empty; its page in the Archivo Familiar (button and F2 in the hub) and the ending screen's lines.
## The Cementerio (P9-40): every death is stamped with what caused it and gets a grave; epitaphs;
## the week's flowers; who comes back; older saves keep their dead; its page in the town.
##   godot --headless --path . -s tests/test_records.gd

const RecordsScript := preload("res://scripts/domain/records.gd")
const REGION := "res://data/regions/sotanos.json"

var _fail: int = 0
var gs
var ui


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _reset() -> void:
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	gs.records = RecordsScript.fresh()
	gs.graveyard.clear()
	gs.week = 1


## An expedition on paper: the ledger is what the fights would have written.
func _expedition(result: String, ledger: Dictionary = {}, dead: Array = []) -> void:
	gs.start_mission(REGION)
	gs.mission_ledger.merge(ledger, true)
	for i in dead:
		gs.party[i]["dead"] = true
	gs.log_mission_end(result)
	gs.end_mission_abandon()
	gs.end_of_expedition_week()


func _key(code: Key, to: Viewport) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		to.push_input(e)
	await ui.settle(3)


func _texts(n: Node) -> String:
	var out: String = ""
	for c in n.find_children("*", "", true, false):
		if c is Label or c is Button:
			out += str(c.text) + "\n"
	return out


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	gs = root.get_node("GameState")
	ui = load("res://tests/screens_lib.gd").new(self)
	_bitacora()
	_saves()
	await _pages()
	_graves()
	_grave_saves()
	_epitaphs()
	await _cemetery_page()
	print("\n%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _bitacora() -> void:
	print("Bitácora: rows and totals")
	_reset()
	var names: Array = gs.party.map(func(h): return h["name"])
	_expedition("objective", {"loot_colones": 100, "objective_colones": 250, "treasure_colones": 50, "fights": 4, "bosses": 1, "reliquias": 2, "items": {"gallo_pinto": 3}}, [1])
	var log: Array = gs.records["log"]
	_check(log.size() == 1, "an expedition writes one row")
	var r: Dictionary = log[0]
	_check(r["week"] == 1 and r["region"] == "sotanos" and r["result"] == "objective" and r["difficulty"] == "aprendiz", "…with its week, region, result and difficulty")
	_check(r["colones"] == 400 and r["reliquias"] == 2 and r["items"] == {"gallo_pinto": 3}, "…its loot (three kinds of colones added up)")
	_check(r["party"].map(func(h): return h["name"]) == names and RecordsScript.deaths(r) == 1 and r["party"][1]["dead"], "…its party and who fell")
	_check(r["rooms"] >= 1 and r["rooms_total"] > r["rooms"], "…and how much of the map was seen (%d of %d)" % [r["rooms"], r["rooms_total"]])
	_check(r["mission"] == "jefe" and r.has("length"), "…and which mission it was (%s)" % r["mission"])
	_expedition("defeat", {"loot_colones": 10, "fights": 1}, [0])
	_expedition("flee", {"loot_colones": 5, "fights": 2})
	var rec: Dictionary = gs.records
	var t := func(k: String) -> int: return RecordsScript.total(rec, k)
	_check(t.call("expeditions") == 3 and t.call("objective") == 1 and t.call("defeat") == 1 and t.call("flee") == 1, "the totals count each result")
	_check(t.call("fights") == 7 and t.call("colones") == 415 and t.call("deaths") == 2 and t.call("bosses") == 1, "…and add up fights, colones, deaths and bosses")
	_check(log[0]["items"] == {"gallo_pinto": 3}, "later expeditions don't touch an older row")
	var cap: int = 100
	for i in cap + 5:
		RecordsScript.log_expedition(rec, {"week": 10 + i, "region": "bosque", "result": "flee", "party": [], "fights": 1})
	_check(rec["log"].size() == cap and rec["log"][-1]["week"] == 10 + cap + 4 and rec["log"][0]["week"] == 15, "the log keeps the last %d, oldest out first" % cap)
	_check(t.call("expeditions") == 3 + cap + 5 and t.call("fights") == 7 + cap + 5, "the totals keep the ones that fell off")


func _saves() -> void:
	print("Saves")
	_reset()
	_expedition("objective", {"loot_colones": 120, "fights": 3, "items": {"candela_sebo": 1}}, [2])
	var before: String = JSON.stringify(gs.records)
	var data = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.records = RecordsScript.fresh()
	gs.apply_save_data(data)
	_check(JSON.stringify(gs.records) == before, "the records come back from a save the same")
	_check(gs.records["log"][0]["week"] is int, "…with whole numbers")
	data.erase("records")
	data["week"] = 9
	gs.apply_save_data(data)
	_check(gs.records["log"].is_empty() and gs.records["since_week"] == 9, "a save from before them starts an empty Bitácora that week")
	data["records"] = {"log": "nada", "totals": {"fights": 2.0}, "since_week": 0}
	gs.apply_save_data(data)
	_check(gs.records["log"] == [] and gs.records["totals"]["fights"] == 2 and gs.records["since_week"] == 1, "a broken part is left empty, the rest is kept")


func _pages() -> void:
	print("Archivo Familiar")
	_reset()
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await ui.settle(6)
	await ui.close_windows(hub)
	var btn: Button = hub.find_child("ArchiveButton", true, false)
	_check(btn != null and btn.is_visible_in_tree(), "the hub's banner has the Archivo button")
	btn.pressed.emit()
	await ui.settle()
	var d: Array = ui.windows(hub)
	_check(d.size() == 1 and _texts(d[0]).contains("Todavía no hay expediciones"), "with no expeditions yet it says so")
	await ui.close_windows(hub)
	_expedition("objective", {"loot_colones": 120, "fights": 3, "items": {"gallo_pinto": 2}}, [2])
	_expedition("flee", {"loot_colones": 7, "fights": 1})
	var fallen: String = gs.records["log"][0]["party"][2]["name"]
	await _key(KEY_F2, root)
	d = ui.windows(hub)
	_check(d.size() == 1, "F2 opens it")
	if d.size() != 1:
		return
	var card = d[0].find_child("ArchiveCard", true, false)
	var page = card.page()
	_check(page.ids == ["totales", "1", "0"], "the Bitácora lists the totals, then the newest expedition first")
	_check(d[0].gui_get_focus_owner() != null, "the keyboard starts on the list")
	await _key(KEY_DOWN, d[0])
	_check(page.selected == "1", "the down arrow shows the next row")
	await _key(KEY_DOWN, d[0])
	var shown: String = _texts(page._detail)
	_check(page.selected == "0" and shown.contains("✝ " + fallen) and shown.contains("120 ₡") and shown.contains("Gallo pinto"), "a row shows who fell and the loot")
	var n: int = await ui.click_all(d[0], "Archivo", 0, Callable(), 40)
	_check(n >= 3, "pressed %d rows and tabs" % n)
	if is_instance_valid(d[0]) and d[0].visible:
		await _key(KEY_F2, d[0])
	_check(ui.windows(hub).is_empty(), "F2 closes it")
	hub.queue_free()
	await ui.settle()
	var lines: String = "\n".join(load("res://scripts/expedition/ending_screen.gd").stats_lines())
	_check(lines.contains("Expediciones: 2, cumplidas: 1") and lines.contains("Peleas ganadas: 4"), "the ending screen shows it in brief")


# --- Cementerio (P9-40) ---------------------------------------------------------------------

## Hits `h` until they die (the Golpe de gracia is a roll).
func _kill(h: Dictionary) -> void:
	h["golpe_de_gracia"] = 0
	for i in 200:
		if bool(h.get("dead", false)):
			return
		load("res://scripts/domain/hero_damage.gd").take(h, 999)


func _graves() -> void:
	print("Cementerio: graves")
	_reset()
	gs.start_mission(REGION)
	var p: Array = gs.party
	RecordsScript.blame("enemy", "cadejo_negro", "aullido")
	_kill(p[0])
	_check(p[0]["death"]["kind"] == "enemy" and p[0]["death"]["id"] == "cadejo_negro", "a hero killed by an enemy remembers which")
	load("res://scripts/domain/status_effects.gd").apply(p[1], "veneno", 3, 4, {"ignore_resist": true})
	load("res://scripts/domain/status_effects.gd").apply(p[1], "sangrado", 3, 9, {"ignore_resist": true})
	RecordsScript.blame("status", load("res://scripts/domain/status_effects.gd").worst_tick(p[1]))
	_kill(p[1])
	_check(p[1]["death"]["id"] == "sangrado", "…by its statuses, the worst one")
	RecordsScript.blame("enemy", "cadejo_negro")
	var stress = load("res://scripts/domain/stress_system.gd")
	for i in 400:
		if bool(p[2].get("dead", false)):
			break
		p[2]["al_borde"] = true
		p[2]["golpe_de_gracia"] = 0
		stress.add_stress(p[2], 300)
	_check(p[2].get("death", {}).get("kind", "") == "colapso" and p[2]["death"]["by"] == "cadejo_negro", "…or of a Colapso, and in front of whom")
	var gone: Array = [p[0]["uid"], p[1]["uid"], p[2]["uid"]]
	gs.log_mission_end("defeat")
	gs.end_mission_abandon()
	gs.end_of_expedition_week()
	var fallen: Array = gs.records["fallen"]
	_check(fallen.size() == 3 and fallen.all(func(f): return gone.has(f["uid"])), "every death of the expedition gets a grave")
	var g: Dictionary = RecordsScript.grave(gs.records, gone[0])
	_check(g["week"] == 1 and g["region"] == "sotanos" and g["difficulty"] == "aprendiz", "…with its week, region and difficulty")
	RecordsScript.blame()
	for i in 20:
		var h: Dictionary = gs.roster[0].duplicate(true)
		h["uid"] = 9000 + i
		h["dead"] = true
		gs.roster.append(h)
	gs.end_of_expedition_week()
	_check(gs.graveyard.size() == gs.graveyard_cap() and gs.records["fallen"].size() == 23, "the graves are not capped like the heroes kept for resurrection (%d, %d)" % [gs.records["fallen"].size(), gs.graveyard.size()])
	var last: Dictionary = gs.records["fallen"][-1]
	_check(last["region"] == "" and last["cause"].get("kind", "") == "", "a death nobody wrote down has no region or cause")

	print("Cementerio: flowers")
	var calm: int = int(load("res://scripts/domain/balance.gd").num("cemetery.flowers_stress"))
	for h in gs.roster:
		h["stress"] = 30
	var msg: String = gs.leave_flowers(gone[0])
	_check(gs.roster.all(func(h): return h["stress"] == 30 - calm) and msg.contains(g["name"]), "flowers calm everyone by %d" % calm)
	gs.leave_flowers(gone[1])
	_check(gs.roster.all(func(h): return h["stress"] == 30 - calm), "…only once a week")
	gs.week += 1
	gs.leave_flowers(-5)
	_check(gs.roster.all(func(h): return h["stress"] == 30 - calm) and RecordsScript.can_flower(gs.records, gs.week), "…and only on a grave")
	gs.leave_flowers(gone[1])
	_check(gs.roster.all(func(h): return h["stress"] == 30 - 2 * calm), "the next week there are flowers again")

	print("Cementerio: who comes back")
	_reset()
	_expedition("defeat", {}, [0, 1])
	var uid: int = gs.records["fallen"][0]["uid"]
	gs.active_event_id = gs.TownEventsScript.all().filter(func(e): return int(gs.TownEventsScript.effects(e).get("resurrect", 0)) > 0)[0]["id"]
	gs.event_flags = {}
	gs.resurrect(uid)
	_check(gs.roster.any(func(h): return h["uid"] == uid and not h.has("death")), "a resurrected hero forgets their death")
	_check(RecordsScript.grave(gs.records, uid)["back"] == gs.week and RecordsScript.dead_count(gs.records) == 1, "their grave stays, marked empty")
	for h in gs.roster:
		if h["uid"] == uid:
			h["dead"] = true
	gs.end_of_expedition_week()
	_check(gs.records["fallen"].filter(func(f): return f["uid"] == uid).size() == 1 and RecordsScript.dead_count(gs.records) == 2, "dying again gives them one new grave, not two")
	gs.active_event_id = ""


func _grave_saves() -> void:
	print("Cementerio: older saves")
	_reset()
	_expedition("defeat", {}, [0, 1])
	var data = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	var before: Array = gs.records["fallen"].duplicate(true)
	gs.apply_save_data(data)
	_check(JSON.stringify(gs.records["fallen"]) == JSON.stringify(before), "the graves come back from a save the same")
	data.erase("records")
	gs.apply_save_data(data)
	_check(gs.records["fallen"].size() == 2 and gs.records["fallen"][0]["name"] != "" and gs.records["fallen"][0]["week"] == 0, "a save from before them keeps its dead, with what is known")
	gs.apply_save_data(JSON.parse_string(JSON.stringify(gs.to_save_dict())))
	_check(gs.records["fallen"].size() == 2, "…once each")


func _epitaphs() -> void:
	print("Epitaphs")
	var ep = load("res://scripts/domain/epitaphs.gd")
	_check(ep.gendered("Se fue {solo|sola}, cans{ado|ada}", "f") == "Se fue sola, cansada" and ep.gendered("{lo|la}", "m") == "lo", "the word follows the hero's sex")
	var bad: Array = []
	var seen: Dictionary = {}
	for hid in gs._heroes_by_id:
		for region in ["sotanos", "porton", ""]:
			for cause in [{"kind": "enemy", "id": "rata_de_troje"}, {"kind": "enemy", "id": "segua_boss"}, {"kind": "status", "id": "quemado"}, {"kind": "trap", "id": "x"}, {"kind": "colapso"}, {}]:
				for uid in 8:
					var g: Dictionary = {"uid": uid, "hero_id": hid, "sex": "f" if uid % 2 else "m", "region": region, "cause": cause}
					var l: PackedStringArray = ep.of(g, "bestias")
					if l.size() != 2 or "".join(l).contains("{") or "".join(l).contains("|"):
						bad.append([hid, region, cause])
					seen[" ".join(l)] = true
	_check(bad.is_empty(), "every class, cause and region gives two clean lines %s" % [bad.slice(0, 3)])
	_check(seen.size() > 200, "%d different epitaphs" % seen.size())


func _cemetery_page() -> void:
	print("Cementerio: the page")
	_reset()
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await ui.settle(6)
	await ui.close_windows(hub)
	hub.open_building("cementerio")
	await ui.settle()
	var page = hub._pages.get_node("cementerio")
	_check(page.is_visible_in_tree() and page._buttons.is_empty() and not page._btn_flowers.visible, "with nobody dead the page says so, no flowers")
	hub.close_building()
	_expedition("defeat", {}, [0, 1])
	hub._refresh()
	hub._buildings["cementerio"].grab_focus()
	await _key(KEY_ENTER, root)
	_check(page.is_visible_in_tree() and page._buttons.size() == 2, "Enter on the building opens it: one gravestone each")
	_check(page._stones.is_ancestor_of(root.gui_get_focus_owner()), "the keyboard starts on the first stone")
	var name0: String = RecordsScript.grave(gs.records, page.selected)["name"]
	await _key(KEY_RIGHT, root)
	_check(RecordsScript.grave(gs.records, page.selected)["name"] != name0, "the arrows go from grave to grave")
	for h in gs.roster:
		h["stress"] = 50
	page._btn_flowers.pressed.emit()
	await ui.settle()
	_check(gs.roster.all(func(h): return h["stress"] < 50) and page._btn_flowers.disabled, "Dejar flores works from the page, once")
	_check(_texts(page).contains("✿") and hub._hub_status.text.begins_with("Flores para"), "the grave shows them and the town says it")
	hub.queue_free()
	await ui.settle()
