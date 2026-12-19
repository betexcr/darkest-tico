extends SceneTree

## UI smoke test, the town (P7-08): every building page from data/town.json is opened, every
## button a player can press on it is pressed (tests/screens_lib.gd: buy, sell mode, filters,
## activities, ranks, learn, hire, upgrades, the dialogs they open), and it is closed again.
## The main actions are also checked one by one through their real buttons: Pulpería buy and
## sell, EBAIS, Iglesia, Terminal hire, an upgrade, the Taller's rank, the provisions card
## (buy a kit), the pause card, the hero sheet, the Glosario, the Diario and the town-event
## card. At the end the town is freed and no orphan node is left. A SCRIPT ERROR fails it
## through tests/run_tests.gd.
##   godot --headless --path . -s tests/test_screens_hub.gd

var _fail: int = 0
var ui
var gs
var hub


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _buttons_named(scope: Node, prefix: String) -> Array:
	return ui.buttons(scope).filter(func(b): return b is Button and str(b.text).begins_with(prefix))


func _shop_slot(grid: Node, id: String) -> BaseButton:
	for c in grid.get_children():
		if c is BaseButton and str(c.get("item_id")) == id and not c.is_queued_for_deletion():
			return c
	return null


func _levels() -> int:
	var n: int = 0
	for b in gs.building_levels.values():
		for v in (b as Dictionary).values():
			n += int(v)
	return n


func _rich(g) -> void:
	g.reset_party_from_catalog()
	g.reset_inventory_to_starter()
	g.active_event_id = ""
	g.colones = 60000
	g.reliquias = 40
	g.fragmentos = 6
	for h in g.roster:
		h["resolve_level"] = 4
		h["stress"] = 40
	g.party[1]["hp"] = int(g.party[1]["hp_max"]) - 9
	g.party[2]["stress"] = 64
	g.refresh_recruits()
	g.refresh_taller()
	g.refresh_feria()


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	ui = load("res://tests/screens_lib.gd").new(self)
	gs = root.get_node("GameState")
	_rich(gs)
	var base: int = ui.orphans()
	var t0: int = Time.get_ticks_msec()
	hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	var asked: Array = []
	hub.start_mission_requested.connect(func(): asked.append("start"))
	hub.title_requested.connect(func(): asked.append("title"))
	root.add_child(hub)
	await ui.settle(6)
	await ui.close_windows(hub)

	print("Pulpería: buy and sell")
	hub.open_building("pulperia")
	await ui.settle()
	var n0: int = gs.item_count("gallo_pinto")
	var c0: int = gs.colones
	var slot: BaseButton = _shop_slot(hub._shop_grid, "gallo_pinto")
	_check(slot != null, "the Pulpería shows gallo pinto")
	if slot != null:
		slot.pressed.emit()
		await ui.settle()
	_check(gs.item_count("gallo_pinto") == n0 + 1 and gs.colones == c0 - gs.item_price("gallo_pinto"), "a click buys one (%d → %d)" % [n0, gs.item_count("gallo_pinto")])
	hub._btn_sell.button_pressed = true
	await ui.settle()
	_check(hub._selling(), "Vender turns sell mode on")
	c0 = gs.colones
	hub._drop_sell(Vector2.ZERO, {"id": "gallo_pinto"}, "pulperia")
	await ui.settle()
	_check(gs.item_count("gallo_pinto") == n0 and gs.colones == c0 + gs.sell_price("gallo_pinto"), "dropping one on the shop sells it at half price")
	hub._btn_sell.button_pressed = false
	hub.close_building()

	print("EBAIS")
	var hurt: Dictionary = gs.party[1]
	var heal: Array = _buttons_named(hub._roster_list, "EBAIS")
	_check(not heal.is_empty(), "the hurt hero's row has an EBAIS button")
	if not heal.is_empty():
		heal[0].pressed.emit()
		await ui.settle()
	_check(int(hurt["hp"]) == int(hurt["hp_max"]), "…which heals every PV")

	print("Iglesia")
	hub._selected = gs.party[2]
	hub._refresh()
	hub.open_building("iglesia")
	await ui.settle()
	var acts: Array = ui.buttons(hub._relief_boxes["iglesia"]).filter(func(b): return b.get("card") != null)
	_check(not acts.is_empty(), "the Iglesia lists its activities")
	if not acts.is_empty():
		acts[0].pressed.emit()
		await ui.settle()
	_check(str(gs.party[2].get("busy", "")) != "" or gs.roster.any(func(h): return str(h.get("busy", "")) != ""), "an activity takes the selected hero for the week")
	hub.close_building()

	print("Terminal: hire")
	hub.open_building("terminal")
	await ui.settle()
	var r0: int = gs.roster.size()
	var hires: Array = hub._recruit_box.get_children().filter(func(r): return r.has_meta("hire") and not (r.get_meta("hire") as Button).disabled)
	_check(not hires.is_empty(), "a candidate can be hired")
	if not hires.is_empty():
		(hires[0].get_meta("hire") as Button).pressed.emit()
		await ui.settle()
	_check(gs.roster.size() == r0 + 1, "Contratar adds the hero to the roster (%d → %d)" % [r0, gs.roster.size()])
	hub.close_building()

	print("Upgrades and the Taller's ranks")
	var l0: int = _levels()
	hub.open_building("casa_comunal")
	await ui.settle()
	var fold: Array = ui.buttons(hub.get_node("Building")).filter(func(b): return str(b.get("text")).contains("Mejoras del edificio"))
	_check(fold.size() == 1, "the Casa Comunal has its Mejoras del edificio fold")
	if fold.size() == 1:
		fold[0].pressed.emit()
		await ui.settle()
	var ups: Array = _buttons_named(hub.get_node("Building"), "Mejorar")
	_check(not ups.is_empty(), "…which opens on the upgrades")
	if not ups.is_empty():
		ups[0].pressed.emit()
		await ui.settle()
	_check(_levels() == l0 + 1, "buying it raises one track a level (%s)" % hub._hub_status.text)
	hub.close_building()

	print("Every building page, every button")
	var town: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town.json"))
	var ids: Array = (town.get("buildings", []) as Array).map(func(b): return str(b["id"]))
	_check(ids.size() >= 9, "data/town.json lists %d buildings" % ids.size())
	for bid in ids:
		_rich_money()
		gs.reset_inventory_to_starter()
		print("  · %s" % bid)
		# The pages that work on one hero work on a free one with stress to lose.
		var free: Array = gs.roster.filter(func(h): return not gs.hero_busy(h) and not bool(h.get("dead", false)))
		for h in free:
			h["stress"] = maxi(int(h["stress"]), 40)
		if bid in ["iglesia", "cantina"]:
			# One a quirk lets in (No le entra el guaro keeps a hero out of the Cantina).
			var acts_of: Array = load("res://scripts/domain/hub_activities.gd").building(bid).get("activities", [])
			free = free.filter(func(h): return acts_of.any(func(a): return gs.activity_block_reason(h, bid, str(a["id"])) == ""))
		if not free.is_empty():
			hub._selected = free[-1]
			hub._refresh()
		ui.verbose = OS.get_cmdline_user_args().has("--verbose")
		# Whether any press changed the hacienda (a booking cancelled again nets to nothing).
		var changed: Array = [false, hub._state_sig()]
		ui.after_press = func(_k):
			var now_sig: String = hub._state_sig()
			if now_sig != str(changed[1]):
				changed[0] = true
				changed[1] = now_sig
			if ui.verbose:
				print("        → %s" % hub._hub_status.text)
		hub.open_building(bid)
		await ui.settle()
		if ui.verbose and bid in ["iglesia", "cantina"]:
			for a in load("res://scripts/domain/hub_activities.gd").building(bid).get("activities", []):
				print("      %s %s: %s" % [hub._selected.get("name", "?"), a["id"], gs.activity_block_reason(hub._selected, bid, str(a["id"]))])
		var page: Node = hub._pages.get_node_or_null(bid)
		_check(page != null and page.visible and hub._window.visible, "%s: its page opens" % bid)
		var pressed: int = await ui.click_all(hub.get_node("Building"), bid, 1, func():
			if not hub._window.visible or hub._open_building != bid:
				hub.open_building(bid))
		_check(pressed > 0, "%s: %d buttons pressed" % [bid, pressed])
		if bid in ["pulperia", "taller", "feria", "casa_comunal", "iglesia", "cantina", "terminal", "guardabosques"]:
			_check(bool(changed[0]), "%s: the buttons did something to the hacienda" % bid)
		hub._btn_sell.button_pressed = false
		hub.close_building()
		await ui.close_windows(hub)
		_check(not hub._window.visible and ui.windows(hub).is_empty(), "%s: closed, no dialog left open" % bid)

	print("Provisions card")
	gs.inventory.clear()
	hub._confirm_provisions()
	await ui.settle()
	var d: Array = ui.windows(hub)
	_check(d.size() == 1 and d[0] is ConfirmationDialog, "the provisions card opens")
	if d.size() == 1:
		d[0].custom_action.emit(&"full")
		await ui.settle()
	_check(gs.item_count("gallo_pinto") > 0 and gs.item_count("candela_sebo") > 0, "Explorar todo buys the full kit")
	await ui.close_windows(hub)
	hub._confirm_provisions()
	await ui.settle()
	d = ui.windows(hub)
	if d.size() == 1:
		(d[0] as ConfirmationDialog).get_ok_button().pressed.emit()
		await ui.settle()
	_check(asked.has("start"), "Salir así starts the expedition")
	await ui.close_windows(hub)

	print("Pause card")
	var pause: AcceptDialog = hub.show_pause_card()
	await ui.settle()
	_check(pause != null and pause.visible and pause.find_child("Quit", true, false) != null, "Menú: Ajustes / Volver al título / Salir del juego")
	(pause.find_child("Settings", true, false) as Button).pressed.emit()
	await ui.settle()
	d = ui.windows(hub)
	_check((not is_instance_valid(pause) or not pause.visible) and d.size() == 1 and d[0] != pause, "Ajustes swaps the pause card for the settings card")
	if d.size() == 1:
		await ui.click_all(d[0], "Ajustes", 0)
	await ui.close_windows(hub)
	root.get_node("Settings").reset_to_defaults()
	pause = hub.show_pause_card()
	await ui.settle()
	(pause.find_child("Title", true, false) as Button).pressed.emit()
	await ui.settle()
	_check(asked.has("title") and (not is_instance_valid(pause) or not pause.visible), "Volver al título asks main.gd for the title screen (Salir del juego is not pressed)")
	await ui.close_windows(hub)

	print("Hero sheet, Glosario, Diario, town event")
	hub._show_hero_sheet(gs.party[0])
	await ui.settle()
	d = ui.windows(hub)
	_check(d.size() == 1, "the hero sheet opens")
	if d.size() == 1:
		await ui.click_all(d[0], "ficha", 1)
	await ui.close_windows(hub)
	load("res://scripts/ui/glossary_card.gd").open(hub, "")
	await ui.settle()
	d = ui.windows(hub)
	_check(d.size() == 1, "the Glosario opens")
	if d.size() == 1:
		var n: int = await ui.click_all(d[0], "Glosario", 0, Callable(), 30)
		_check(n > 5, "pressed %d entries and categories in the Glosario" % n)
	await ui.close_windows(hub)
	hub._show_journal()
	await ui.settle()
	_check(ui.windows(hub).size() == 1, "the Diario del abuelo opens")
	await ui.close_windows(hub)
	var events: Array = gs.TownEventsScript.all()
	for ev in [events[0], events[events.size() / 2], events[-1]]:
		gs.active_event_id = str(ev["id"])
		gs.event_report = PackedStringArray()
		hub._show_event_card()
		await ui.settle()
		d = ui.windows(hub)
		_check(d.size() == 1 and str(d[0].get_meta("event_id", "")) == str(ev["id"]), "the town-event card opens (%s)" % ev["id"])
		if d.size() == 1:
			await ui.click_all(d[0], "evento", 0)
		await ui.close_windows(hub)
	gs.active_event_id = ""

	print("Close the town")
	hub.queue_free()
	await ui.settle(6)
	var now: int = ui.orphans()
	if now > base:
		Node.print_orphan_nodes()
	_check(now <= base, "the town is freed with no orphan nodes left (%d → %d)" % [base, now])
	print("  (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


## Money and Reliquias back up between pages, so every page has something it can sell or buy.
func _rich_money() -> void:
	gs.colones = maxi(gs.colones, 60000)
	gs.reliquias = maxi(gs.reliquias, 40)
	gs.fragmentos = maxi(gs.fragmentos, 6)
