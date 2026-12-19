extends SceneTree

## Tooltip and readability audit on a few key screens (P7-04): the town, two building pages,
## the map with the alforja and the first turn of a fight, at text size 1.0 and 1.3. Fails on
## any finding of tools/ui_audit_lib.gd: an icon or number with no tooltip, clipped text, a
## font size that ignores "Tamaño del texto". The full pass over every screen is
## tools/ui_audit.gd (report in docs/playtests/).
##   godot --headless --path . -s tests/test_ui_audit.gd

var _fail: int = 0
var _lib


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _settle(frames: int = 6) -> void:
	for i in frames:
		await process_frame


func _audit(screen: String) -> void:
	await _settle()
	var bad: Array = _lib.audit(root, screen).filter(func(f): return f["kind"] != "ok")
	for f in bad:
		print("       [%s] %s — %s" % [f["kind"], f["path"], f["detail"]])
	_check(bad.is_empty(), "%s: nothing to report" % screen)


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	_lib = load("res://tools/ui_audit_lib.gd")
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")
	var card = load("res://scripts/ui/tooltip_card.gd")

	print("The audit itself")
	var probe := Control.new()
	probe.size = Vector2(200, 100)
	var icon := TextureRect.new()
	icon.texture = PlaceholderTexture2D.new()
	icon.size = Vector2(24, 24)
	probe.add_child(icon)
	var raw := Label.new()
	raw.text = "Texto"
	raw.add_theme_font_size_override("font_size", 13)
	probe.add_child(raw)
	root.add_child(probe)
	await _settle(2)
	var kinds: Array = _lib.audit(probe, "probe").map(func(f): return f["kind"])
	_check(kinds.has("tooltip"), "an icon with no tooltip is reported")
	_check(kinds.has("font"), "a font size set without TooltipCard.set_font_size is reported")
	icon.tooltip_text = "Icono\nPara qué sirve."
	card.set_font_size(raw, 13)
	_check(_lib.audit(probe, "probe").is_empty(), "with a tooltip and set_font_size it is clean")
	st.set_value("text_scale", 1.3)
	_check(raw.get_theme_font_size("font_size") == card.scaled(13) and card.scaled(13) == 17, "a text size change rescales open controls (13 → 17)")
	st.set_value("text_scale", 1.0)
	_check(raw.get_theme_font_size("font_size") == 13, "and back")
	probe.queue_free()

	for s in [1.0, 1.3]:
		print("Text size %.1f" % s)
		st.set_value("text_scale", s)
		gs.reset_party_from_catalog()
		gs.reset_inventory_to_starter()
		gs.colones = 4200
		var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
		root.add_child(hub)
		await _audit("town @%.1f" % s)
		for bid in ["casa_comunal", "pulperia"]:
			hub.open_building(bid)
			await _audit("%s @%.1f" % [bid, s])
			hub.close_building()
		hub.queue_free()
		await _settle(2)
		gs.start_mission()
		var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
		root.add_child(ex)
		await _audit("map @%.1f" % s)
		ex._show_page(true)
		await _audit("alforja @%.1f" % s)
		ex._show_page(false)
		for id in gs.mission_nodes_index:
			if str(gs.mission_nodes_index[id].get("type", "")) == "combat":
				ex._start_combat(str(id))
				break
		for i in 900:
			await process_frame
			if not ex._combat.active_hero().is_empty():
				break
		await _audit("fight @%.1f" % s)
		ex.queue_free()
		await _settle(2)
		gs.end_mission_abandon()
	st.reset_to_defaults()

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)
