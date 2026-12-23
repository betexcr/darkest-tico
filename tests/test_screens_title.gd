extends SceneTree

## UI smoke test, title screen and report cards (P7-08): the title screen with and without a
## campaign (Continuar, the slot cards with Borrar and its confirm card, Ajustes with every control
## pressed, Créditos), the crash card, the "reporte guardado" cards and the newer-save card
## (P8-02), the ending screen (P6-42: choose an ending, back to the hacienda). Each one is
## opened, its buttons pressed (tests/screens_lib.gd), closed, and no orphan node is left.
## A SCRIPT ERROR fails it through tests/run_tests.gd.
##   godot --headless --path . -s tests/test_screens_title.gd

var _fail: int = 0
var ui


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


## Frees `node`, waits, and checks nothing it made is left floating outside the tree.
func _gone(node: Node, what: String, base: int) -> void:
	if is_instance_valid(node):
		node.queue_free()
	await ui.close_windows(root)
	await ui.settle(4)
	var now: int = ui.orphans()
	if now > base:
		Node.print_orphan_nodes()
	_check(now <= base, "%s: closed, no orphan nodes left (%d → %d)" % [what, base, now])


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	ui = load("res://tests/screens_lib.gd").new(self)
	var gs = root.get_node("GameState")
	var ss = root.get_node("SaveService")
	var br = root.get_node("BugReport")
	var TitleScene: PackedScene = load("res://scenes/bootstrap/title_screen.tscn")
	var ReportCard = load("res://scripts/ui/report_card.gd")
	gs.reset_party_from_catalog()
	var base: int = ui.orphans()

	print("Title screen, first run")
	var title = TitleScene.instantiate()
	title.save_override = false
	var asked: Array = []
	title.new_campaign_requested.connect(func(slot): asked.append("new %d" % slot))
	title.continue_requested.connect(func(slot): asked.append("continue %d" % slot))
	root.add_child(title)
	await ui.settle()
	_check(title.button("continue") == null and title.button("new") != null, "no Continuar without a campaign")
	title.button("new").pressed.emit()
	await ui.settle()
	_check(asked == ["new 1"] and ui.windows(title).is_empty(), "Nueva campaña starts at once in slot 1 (no card)")
	title.button("new_3").pressed.emit()
	_check(asked == ["new 1", "new 3"], "an empty slot's own button starts there")
	await _gone(title, "title (first run)", base)

	print("Title screen, with a campaign")
	title = TitleScene.instantiate()
	title.slots_override = [
		{"slot": 1, "state": "ok", "week": 31, "colones": 18250, "regions_cleared": 5, "regions_total": 5, "won": true, "opened": 4, "saved_at": 1766300000},
		{"slot": 2, "state": "broken"},
		{"slot": 3, "state": "ok", "week": 6, "colones": 4200, "regions_cleared": 2, "regions_total": 5, "opened": 7, "saved_at": 1766200000}]
	asked = []
	title.new_campaign_requested.connect(func(slot): asked.append("new %d" % slot))
	title.continue_requested.connect(func(slot): asked.append("continue %d" % slot))
	root.add_child(title)
	await ui.settle()
	title.button("continue").pressed.emit()
	title.button("open_1").pressed.emit()
	_check(asked == ["continue 3", "continue 1"], "Continuar asks for the slot opened last, a card for its own")
	title.button("new").pressed.emit()
	await ui.settle()
	var full: Window = title.get_node_or_null("SlotsFull")
	_check(full != null and full.visible and asked.size() == 2, "with the three slots taken, Nueva campaña explains and starts nothing")
	await ui.close_windows(title)
	title.button("delete_1").pressed.emit()
	await ui.settle()
	var confirm: ConfirmationDialog = title.get_node_or_null("ConfirmDelete")
	_check(confirm != null and confirm.visible, "Borrar asks first")
	if confirm != null:
		_check(confirm.get_cancel_button().has_focus(), "…with Cancelar focused")
		confirm.get_cancel_button().pressed.emit()
		await ui.settle()
	_check(title.button("open_1") != null, "…Cancelar keeps the campaign")
	title.button("delete_2").pressed.emit()
	await ui.settle()
	confirm = title.get_node_or_null("ConfirmDelete")
	if confirm != null:
		confirm.get_ok_button().pressed.emit()
		await ui.settle()
	_check(title.button("delete_2") == null and title.button("new_2") != null and title.button("open_1") != null and title.button("open_3") != null,
		"…Borrar frees that slot only")
	title.button("new").pressed.emit()
	_check(asked.back() == "new 2", "and Nueva campaña takes it")
	await ui.close_windows(title)

	print("Ajustes (every control)")
	var st = root.get_node("Settings")
	title.button("settings").pressed.emit()
	await ui.settle()
	var cards: Array = ui.windows(title)
	_check(cards.size() == 1 and str(cards[0].name) == "SettingsCard", "Ajustes opens its card")
	if cards.size() == 1:
		var n: int = await ui.click_all(cards[0], "Ajustes")
		_check(n >= 4, "pressed %d controls in Ajustes" % n)
	await ui.close_windows(title)
	st.reset_to_defaults()
	title.button("credits").pressed.emit()
	await ui.settle()
	cards = ui.windows(title)
	_check(cards.size() == 1 and str(cards[0].name) == "CreditsCard", "Créditos opens its card")
	await ui.close_windows(title)

	print("Report cards (P8-02)")
	br.crash_detected = true
	var card: Window = title.show_start_card()
	await ui.settle()
	_check(card != null and card.name == "CrashCard" and card.visible, "after a crash the title screen shows the crash card")
	if card != null:
		(card as ConfirmationDialog).get_cancel_button().pressed.emit()
		await ui.settle()
	_check(ui.windows(title).is_empty(), "…Ahora no closes it")
	var saved: AcceptDialog = ReportCard.saved_card(title, {"path": "user://reports/x.zip", "desktop": ""})
	await ui.settle()
	_check(saved != null and saved.visible, "the 'reporte guardado' card opens")
	await ui.close_windows(title)
	saved = ReportCard.saved_card(title, {})
	await ui.settle()
	_check(saved != null and saved.visible, "…and its 'no se pudo' form")
	await ui.close_windows(title)
	var newer: ConfirmationDialog = ReportCard.newer_save_card(title, 2, 999, func(): asked.append("quit"))
	await ui.settle()
	_check(newer != null and newer.visible, "the newer-save card opens")
	if newer != null:
		newer.get_ok_button().pressed.emit()
		await ui.settle()
	_check(not asked.has("quit") and ui.windows(title).is_empty(), "…Entendido goes back to the slots")
	await _gone(title, "title (with a campaign) and its cards", base)

	print("Ending screen (P6-42)")
	_reach_finale(gs)
	_check(gs.finale_pending(), "the finale is pending after the Portón's last act")
	var ending = load("res://scripts/expedition/ending_screen.gd").new()
	var done: Array = []
	ending.finished.connect(func(): done.append(true))
	root.add_child(ending)
	await ui.settle()
	var choices: Array = ui.buttons(ending)
	_check(not choices.is_empty(), "the contract offers %d ending(s) to choose" % choices.size())
	if not choices.is_empty():
		choices[0].pressed.emit()
		await ui.settle()
	_check(gs.campaign_won() and not gs.finale_pending(), "choosing one wins the campaign")
	var texts: Array = ui.buttons(ending).map(func(b): return str(b.text))
	_check(texts.size() == 2 and texts.has("Otra vuelta…"), "page 2: back to the hacienda, or Otra vuelta (P9-12a): %s" % [texts])
	var back: Array = ui.buttons(ending).filter(func(b): return str(b.text) == "Volver a la hacienda")
	if back.size() == 1:
		back[0].pressed.emit()
	_check(done == [true], "…which ends the screen")
	await _gone(ending, "ending screen", base)

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


## Clears the four bosses and plays the Portón's three acts (as tests/test_final_arc.gd).
func _reach_finale(gs) -> void:
	gs.regions_cleared = {}
	gs.story_flags = {}
	for r in ["sotanos", "bosque", "pueblo_fantasma", "ruinas_volcanicas"]:
		gs.record_region_clear(r, "veterano")
	for k in load("res://scripts/domain/story.gd").acts().size():
		gs.start_mission("res://data/regions/porton.json")
		gs.complete_mission()
		gs.end_mission_abandon()
