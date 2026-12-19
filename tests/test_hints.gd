extends SceneTree

## Tutorial hints (P7-02): data/hints.json, the pure rules (scripts/domain/hints.gd),
## GameState.take_hint / hints_seen (each hint once, off with "Mostrar consejos" and in `-s`
## runs by default), "Reiniciar consejos" in Ajustes, the save round trip and the v22 → v23
## migration, the corner card (queue, "Entendido", Glosario link, its screen closing) and the
## hooks in the hub and the expedition screen.
##   godot --headless --path . -s tests/test_hints.gd

# Loaded in _run: these scripts name autoloads, which a -s script can't see at compile time.
var HintsScript: GDScript
var HintCardScript: GDScript
var SettingsCardScript: GDScript

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	Engine.time_scale = 20.0
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await process_frame
	HintsScript = load("res://scripts/domain/hints.gd")
	HintCardScript = load("res://scripts/ui/hint_card.gd")
	SettingsCardScript = load("res://scripts/ui/settings_card.gd")
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")

	print("Data and rules")
	var all: Array = HintsScript.hints()
	var trig: Dictionary = HintsScript.triggers()
	_check(all.size() >= 15, "at least 15 hints (%d)" % all.size())
	_check(trig.keys().all(func(t): return not HintsScript.for_trigger(str(t)).is_empty()), "every trigger has a hint")
	for need in ["town", "building_terminal", "provisions", "map", "trap", "curio", "fight_start", "hero_turn", "stress",
			"light_drop", "hunger", "camp", "al_borde", "quebranto", "week", "reliquias", "building_casa_comunal", "building_taller", "building_feria"]:
		_check(trig.has(need), "trigger '%s' exists" % need)
	var fake: Array = [{"id": "a", "trigger": "t"}, {"id": "b", "trigger": "t"}, {"id": "c", "trigger": "u"}]
	_check(str(HintsScript.next_for("t", [], fake).get("id", "")) == "a", "a trigger shows its first hint")
	_check(str(HintsScript.next_for("t", ["a"], fake).get("id", "")) == "b", "…then the next one not seen")
	_check(HintsScript.next_for("t", ["a", "b"], fake).is_empty(), "…then nothing")
	_check(HintsScript.next_for("nope", [], fake).is_empty(), "an unknown trigger shows nothing")
	_check(HintsScript.known_ids(["pueblo", "gone", "pueblo"]) == ["pueblo"], "known_ids drops unknown and repeated ids")
	for h in all:
		var txt: String = HintCardScript.text_of(h)
		if txt.contains("{"):
			_check(false, "'%s' text has every number filled in" % h["id"])

	print("Off by default in a -s run")
	gs.reset_hints()
	_check(not st.hints_in_script_runs and not gs.hints_enabled(), "a -s run (tests, sims, the campaign bot) shows no hints")
	_check(gs.take_hint("town").is_empty() and gs.hints_seen.is_empty(), "…take_hint gives nothing and marks nothing")

	print("Each trigger fires once")
	st.hints_in_script_runs = true
	_check(gs.hints_enabled(), "turned on for this test")
	var shown: Array = []
	for t in trig:
		for i in HintsScript.for_trigger(str(t)).size():
			var h: Dictionary = gs.take_hint(str(t))
			_check(not h.is_empty() and str(h["trigger"]) == str(t), "'%s' shows '%s'" % [t, h.get("id", "?")])
			shown.append(str(h.get("id", "")))
		_check(gs.take_hint(str(t)).is_empty(), "'%s' fired again shows nothing" % t)
	_check(shown.size() == all.size() and gs.hints_seen.size() == all.size(), "every hint shown exactly once (%d)" % shown.size())

	print("Mostrar consejos off")
	gs.reset_hints()
	st.set_value("show_hints", false)
	var none: bool = true
	for t in trig:
		none = none and gs.take_hint(str(t)).is_empty()
	_check(none and gs.hints_seen.is_empty(), "with \"Mostrar consejos\" off no trigger fires")
	st.set_value("show_hints", true)

	print("Reiniciar consejos (Ajustes)")
	gs.take_hint("town")
	gs.take_hint("map")
	var col := VBoxContainer.new()
	SettingsCardScript.build_settings(col)
	root.add_child(col)
	var reset: Button = col.find_child("ResetHints", true, false)
	_check(reset != null and not reset.disabled, "Ajustes has \"Reiniciar consejos\"")
	if reset != null:
		reset.pressed.emit()
		_check(gs.hints_seen.is_empty() and reset.disabled, "pressing it clears the seen list")
	_check(str(gs.take_hint("town").get("id", "")) == "pueblo", "…and the town hint shows again")
	col.queue_free()
	await _frames()

	print("Save")
	gs.reset_hints()
	gs.take_hint("town")
	gs.take_hint("trap")
	var d: Dictionary = gs.to_save_dict()
	_check(int(d["version"]) >= 23 and d.get("hints_seen", []) == ["pueblo", "trampa"], "the save holds the seen ids (v23+)")
	gs.reset_hints()
	var raw: Dictionary = JSON.parse_string(JSON.stringify(d))
	raw["hints_seen"].append("ya_no_existe")
	gs.apply_save_data(raw)
	_check(gs.hints_seen == ["pueblo", "trampa"], "they load back (an unknown id is dropped)")
	_check(gs.take_hint("town").is_empty(), "…and a loaded hint stays seen")
	var old = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v22.json"))
	_check(old is Dictionary and int(old["version"]) == 22 and not old.has("hints_seen"), "the v22 fixture has no hints_seen")
	gs.take_hint("map")
	gs.apply_save_data(old)
	_check(gs.hints_seen.size() == HintsScript.hints().size() and int(gs.to_save_dict()["version"]) == gs.SAVE_VERSION, "a v22 save (a player who knows the game) loads with every hint seen and saves as today's version")

	print("Corner card")
	gs.reset_hints()
	var host := Control.new()
	root.add_child(host)
	var h1: Dictionary = HintCardScript.fire(host, "town")
	var h2: Dictionary = HintCardScript.fire(host, "map")
	_check(str(h1.get("id", "")) == "pueblo" and str(h2.get("id", "")) == "mapa", "two triggers fire")
	await _frames(3)
	var layer = root.get_node_or_null("HintLayer")
	_check(layer != null and layer.current_card() != null and str(layer.current_hint().get("id", "")) == "pueblo", "the first card shows in the hint layer")
	_check(layer != null and layer.queued() == 1, "…the second one waits")
	if layer != null and layer.current_card() != null:
		var card: Control = layer.current_card()
		var labels: Array = card.find_children("*", "Label", true, false).map(func(l): return l.text)
		_check(labels.has("La hacienda del abuelo"), "the card shows the hint's title")
		_check(card.find_child("Glossary", true, false) is Button, "it has \"Ver en el Glosario\"")
		_check(card.mouse_filter == Control.MOUSE_FILTER_STOP and card.size.x <= 420.0, "a small card; only it takes clicks (%d px wide)" % card.size.x)
		var vp: Vector2 = card.get_viewport_rect().size
		_check(card.position.x < vp.x * 0.5 and card.position.y < vp.y * 0.5 and card.position.y + card.size.y <= vp.y, "in the top-left corner, on screen")
		(card.find_child("Glossary", true, false) as Button).pressed.emit()
		await _frames()
		var gl = host.find_child("Glosario", true, false)
		_check(gl is AcceptDialog and gl.visible, "\"Ver en el Glosario\" opens the Glosario")
		if gl != null:
			gl.hide()
		(card.find_child("Ok", true, false) as Button).pressed.emit()
		await _frames(3)
		_check(str(layer.current_hint().get("id", "")) == "mapa" and layer.queued() == 0, "\"Entendido\" shows the next hint")
		layer.current_card().find_child("Ok", true, false).pressed.emit()
		await _frames(3)
		_check(layer.current_card() == null, "…and the last one closes")
	# A screen that closes before its queued hints show gives them back.
	HintCardScript.fire(host, "trap")
	HintCardScript.fire(host, "curio")
	await _frames(3)
	_check(layer.current_card() != null and layer.queued() == 1, "a card up, one waiting")
	host.queue_free()
	await _frames(3)
	_check(layer.current_card() == null and layer.queued() == 0, "the screen closing takes its cards along")
	_check(gs.hints_seen.has("trampa") and not gs.hints_seen.has("curiosidad"), "the shown hint stays seen, the waiting one is unseen again")
	# Switching hints off clears the card.
	var host2 := Control.new()
	root.add_child(host2)
	HintCardScript.fire(host2, "curio")
	await _frames(3)
	st.set_value("show_hints", false)
	await _frames(2)
	_check(layer.current_card() == null, "turning \"Mostrar consejos\" off closes the card")
	st.set_value("show_hints", true)
	host2.queue_free()
	await _frames()
	# Inline (the provisions card).
	var box := VBoxContainer.new()
	var inl = HintCardScript.inline(box, "provisions", 400.0)
	_check(inl != null and box.get_child_count() == 1 and gs.hints_seen.has("provisiones"), "inline puts the hint inside a card")
	_check(HintCardScript.inline(box, "provisions", 400.0) == null, "…once")
	box.free()

	print("Hooks")
	gs.reset_hints()
	gs.reset_party_from_catalog()
	gs.last_week_report = "Pasó la semana."
	gs.reliquias = 2
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _frames(3)
	_check(gs.hints_seen.has("pueblo") and gs.hints_seen.has("semana") and gs.hints_seen.has("reliquias"), "the hub fires the town, week and Reliquias hints")
	hub.open_building("terminal")
	hub.open_building("feria")
	hub.open_building("terminal")
	_check(gs.hints_seen.has("terminal") and gs.hints_seen.has("feria"), "opening a building fires its hint")
	var seen_n: int = gs.hints_seen.size()
	hub.open_building("iglesia")
	_check(gs.hints_seen.size() == seen_n, "a building without a hint fires nothing")
	hub._confirm_provisions()
	await _frames()
	_check(gs.hints_seen.has("provisiones") and hub.find_child("HintInline", true, false) != null, "the provisions card carries its hint inline")
	hub.queue_free()
	await _frames(3)
	gs.last_week_report = ""
	_check(gs.start_mission(), "an expedition starts")
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _frames(4)
	_check(gs.hints_seen.has("mapa"), "the expedition screen fires the map hint")
	ex.queue_free()
	await _frames(3)
	gs.mission_active = false

	st.hints_in_script_runs = false
	gs.reset_hints()
	print("test_hints: %s (%d failed)" % ["OK" if _fail == 0 else "FAILED", _fail])
	quit(1 if _fail > 0 else 0)
