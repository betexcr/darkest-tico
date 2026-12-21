extends SceneTree

## What the hacienda remembers (P9, scripts/domain/records.gd, GameState.records): the Bitácora
## (P9-83): a row per expedition, the last 100, the campaign's totals; saved, older saves start
## empty; its page in the Archivo Familiar (button and F2 in the hub) and the ending screen's lines.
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
