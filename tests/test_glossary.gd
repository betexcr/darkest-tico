extends SceneTree

## In-game glossary (P7-03): entries from data and data/glossary.json, search, every
## category filled, the card builds, and the "?" button / F1 open it from the hub and the
## expedition screen.
##   godot --headless --path . -s tests/test_glossary.gd

## Loaded at runtime: the card uses the GameState autoload, which a test script's own
## compile step can't see.
var GlossaryCardScript: GDScript = null
const BalanceScript := preload("res://scripts/domain/balance.gd")

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _glossary_dialog(host: Node) -> AcceptDialog:
	for c in host.get_children():
		if c is AcceptDialog and c.name == "Glosario" and not c.is_queued_for_deletion():
			return c
	return null


func _press_f1() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_F1
	ev.pressed = true
	root.push_input(ev)
	var up := InputEventKey.new()
	up.keycode = KEY_F1
	up.pressed = false
	root.push_input(up)


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	GlossaryCardScript = load("res://scripts/ui/glossary_card.gd")

	print("Entries")
	var all: Array = GlossaryCardScript.entries()
	_check(all.size() > 60, "the glossary has entries (%d)" % all.size())
	var ids: Dictionary = {}
	for e in all:
		ids[e["id"]] = true
	_check(ids.size() == all.size(), "entry ids are unique")
	var statuses: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/statuses.json")) as Dictionary)["statuses"]
	var missing: Array = statuses.keys().filter(func(s): return not ids.has("status_" + str(s)))
	_check(missing.is_empty(), "every status has an entry %s" % [missing])
	var no_el: Array = gs.ELEMENT_NAMES.keys().filter(func(el): return GlossaryCardScript.entry("element_" + str(el)).get("text", "") == "")
	_check(no_el.is_empty(), "every element has an entry with text %s" % [no_el])
	for c in GlossaryCardScript.categories():
		var n: int = GlossaryCardScript.in_category(str(c["id"])).size()
		_check(n > 0, "category %s has entries (%d)" % [c["id"], n])
	var broken: Array = []
	var empty: Array = []
	var unfilled: Array = []
	for e in all:
		for s in e["see"]:
			if GlossaryCardScript.entry(str(s)).is_empty():
				broken.append("%s→%s" % [e["id"], s])
		if str(e["title"]) == "" or str(e["text"]).strip_edges() == "":
			empty.append(e["id"])
		if str(e["text"]).contains("{") or GlossaryCardScript._body_text(e).contains("{"):
			unfilled.append(e["id"])
	_check(broken.is_empty(), "every 'see' link resolves %s" % [broken])
	_check(empty.is_empty(), "every entry has a title and a text %s" % [empty])
	_check(unfilled.is_empty(), "every {balance} placeholder is filled in %s" % [unfilled])

	print("Data-driven text")
	_check(GlossaryCardScript.entry("hambre")["text"].contains(str(BalanceScript.int_of("hunger.every_moves"))), "Hambre reads hunger.every_moves from balance.json")
	_check(GlossaryCardScript.entry("retirada")["text"].contains("%d%%" % int(round(BalanceScript.num("combat.retreat_chance") * 100.0))), "Retirada shows combat.retreat_chance as a percent")
	_check(GlossaryCardScript.number(1.5) == "1,5" and GlossaryCardScript.number(4.0) == "4", "numbers use the decimal comma")
	var borde: Dictionary = GlossaryCardScript.entry("status_al_borde")
	_check(borde["text"].contains("Golpe de gracia") and borde["see"].has("golpe_de_gracia"), "a hand entry adds to the generated Al Borde entry")
	_check(GlossaryCardScript.in_category("luz").size() == BalanceScript.arr("light.tiers").size() + 1, "one entry per Luz tier plus the Luz entry")
	_check(GlossaryCardScript.entry("building_taller")["bullets"].size() > 0, "building entries list their upgrade tracks")

	print("Search")
	var hits: Array = GlossaryCardScript.search("Sangrado")
	_check(not hits.is_empty() and str(hits[0]["id"]) == "status_sangrado", "search finds Sangrado first")
	_check(not GlossaryCardScript.search("sangrado").is_empty(), "search ignores case")
	_check(GlossaryCardScript.search("posicion").any(func(e): return e["id"] == "posicion"), "search ignores accents (posicion → Posición)")
	_check(GlossaryCardScript.search("Golpe de gracia").size() >= 2, "search looks into the text too")
	_check(GlossaryCardScript.search("zzzz").is_empty(), "no match gives no results")

	print("Card")
	var card = GlossaryCardScript.new()
	root.add_child(card)
	await process_frame
	_check(card.shown_ids.size() > 0 and card.selected_id() == str(card.shown_ids[0]), "the card opens on the first category with its first entry shown")
	card.search_text("Sangrado")
	_check(card.shown_ids.size() > 0 and str(card.shown_ids[0]) == "status_sangrado" and card.selected_id() == "status_sangrado", "typing Sangrado shows its entry")
	card.go_to("guardia")
	_check(card.selected_id() == "guardia" and card._search.text == "", "following a link opens that entry in its category")
	card.go_to("estados")
	_check(card.selected_id().begins_with("status_"), "a category id opens that category")
	card.search_text("zzzz")
	_check(card.shown_ids.is_empty(), "an empty search shows nothing (and no error)")
	card.queue_free()
	await process_frame

	print("Hub")
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	var btn = hub.find_child("GlossaryButton", true, false)
	_check(btn is Button, "the hub banner has the ? button")
	if btn is Button:
		btn.emit_signal("pressed")
		await process_frame
		var dlg := _glossary_dialog(hub)
		_check(dlg != null and dlg.visible, "the ? button opens the Glosario over the hub")
		btn.open()
		await process_frame
		await process_frame
		_check(_glossary_dialog(hub) == null, "a second press closes it")
		_press_f1()
		await process_frame
		await process_frame
		_check(_glossary_dialog(hub) != null, "F1 opens it from the hub")
		var d := _glossary_dialog(hub)
		if d != null:
			d.hide()
	hub.queue_free()
	await process_frame
	await process_frame

	print("Expedition (map and combat)")
	gs.start_mission()
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await process_frame
	var eb = ex.find_child("GlossaryButton", true, false)
	_check(eb is Button, "the expedition top bar has the ? button")
	if eb is Button:
		eb.open()
		await process_frame
		var ed := _glossary_dialog(ex)
		_check(ed != null, "it opens on the map")
		if ed != null:
			var c = ed.find_child("GlossaryCard", true, false)
			_check(c != null and not c.selected_id().begins_with("status_"), "on the map it opens on the first category")
			ed.hide()
			await process_frame
		ex._mode = ex.Mode.COMBAT
		eb.open()
		await process_frame
		ed = _glossary_dialog(ex)
		var cc = ed.find_child("GlossaryCard", true, false) if ed != null else null
		_check(cc != null and cc.selected_id().begins_with("status_"), "in a fight it opens on the statuses")
		if ed != null:
			ed.hide()
	ex.queue_free()
	await process_frame

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)
