extends SceneTree

## The cards of a fight's action bar (P8-30): hovering shows a short one under the button, a right click
## or T the whole one, R3 with a gamepad; and the colours of the icons (P8-31).
##   godot --headless --path . -s tests/test_action_cards.gd

var SB
var Icon
var gs: Node
var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _settle(frames: int = 4) -> void:
	for i in frames:
		await process_frame


## Long enough for the hover card to open.
func _wait() -> void:
	await create_timer(float(ProjectSettings.get_setting("gui/timers/tooltip_delay_sec")) + 0.15).timeout
	await _settle()


func _mouse(at: Vector2) -> void:
	for p in [at + Vector2(6, 0), at]:
		var e := InputEventMouseMotion.new()
		e.position = p
		e.global_position = p
		e.relative = Vector2(-6, 0)
		root.push_input(e)
		await process_frame


func _click(at: Vector2, button: int) -> void:
	for on in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.global_position = at
		e.button_index = button
		e.pressed = on
		root.push_input(e)
		await process_frame
	await _settle()


func _key(code: int) -> void:
	for on in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = on
		root.push_input(e)
		await process_frame
	await _settle()


func _pad(button: int) -> void:
	for on in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = on
		e.pressure = 1.0 if on else 0.0
		Input.parse_input_event(e)
		await process_frame
	await _settle()


func _texts(w: Window) -> String:
	if w == null or not is_instance_valid(w):
		return ""
	return "\n".join(PackedStringArray(w.find_children("*", "Label", true, false).filter(func(l): return l.visible).map(func(l): return l.text)))


func _rect(w: Window) -> Rect2:
	return Rect2(Vector2(w.position), Vector2(w.size))


func _run() -> void:
	await process_frame
	SB = load("res://scripts/ui/skill_button.gd")
	Icon = load("res://scripts/ui/skill_icon.gd")
	gs = root.get_node("GameState")
	var pad: Node = root.get_node("Gamepad")
	root.size = Vector2i(1280, 720)

	print("Colours")
	for id in ["aguante_de_campo", "desfibrilar", "rezo_de_nicoya", "firewall_humano"]:
		_check(Icon.kind_of(gs.get_skill(id)) == Icon.BOTH, "%s heals PV and stress: both colours" % id)
	for sk in _all_skills():
		var pv: bool = int(sk.get("heal_max", 0)) > 0
		var st: bool = int(sk.get("stress_relief", 0)) > 0
		var k: String = Icon.kind_of(sk)
		if str(sk["kind"]) != "attack" and ((pv and st and k != Icon.BOTH) or (pv and k == "buff") or (not pv and k == Icon.BOTH) or (st and k == "heal")):
			_check(false, "%s: %s does not say what it heals" % [sk["id"], k])
	_check(Icon.kind_of(gs.get_skill("triage_urbano")) == "heal", "PV only stays green")
	_check(Icon.kind_of(gs.get_skill("regano_santo")) == "buff", "stress only stays blue")
	_check(Icon.kind_of(gs.get_skill("machetazo")) == "attack", "an attack stays red")

	print("Short text")
	_check(SB.brief_for(gs.get_skill("deuda_espiritual")) == "5–9 de daño · Salado 60%", "damage and status: %s" % SB.brief_for(gs.get_skill("deuda_espiritual")))
	_check(SB.brief_for(gs.get_skill("rezo_de_nicoya")).contains("PV") and SB.brief_for(gs.get_skill("rezo_de_nicoya")).contains("estrés"), "both heals are named: %s" % SB.brief_for(gs.get_skill("rezo_de_nicoya")))
	for sk in _all_skills():
		var s: String = SB.brief_for(sk)
		if s == "" or s.length() > 78:
			_check(false, "%s: short line is %d long: %s" % [sk["id"], s.length(), s])
	var body: String = SB.body_for(gs.get_skill("deuda_espiritual"))
	_check(body.contains("Le cuesta 4 de estrés"), "the whole card says what it costs the hero")
	_check(body.count("Salado") == 1, "one row per status: %s" % body.get_slice("\n", 1))

	print("Fight")
	root.get_node("Settings").set_value("reduced_motion", true)
	load("res://scripts/domain/balance.gd").override("arenas.chance", 0.0)
	seed(7)
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	gs.start_mission("res://data/regions/sotanos.json")
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _settle(6)
	for id in gs.mission_nodes_index:
		var nd: Dictionary = gs.mission_nodes_index[id]
		if str(nd.get("type", "")) == "combat" and not bool(nd.get("is_elite", false)) and not bool(nd.get("is_boss", false)):
			ex._start_combat(str(id))
			break
	for i in 3000:
		await process_frame
		if not ex._combat.active_hero().is_empty():
			break
	await _settle(6)
	var b = ex._bar_kids()[0]
	var at: Vector2 = b.get_global_rect().get_center()
	await _mouse(at)
	await _wait()
	var w: Window = b.details.window()
	_check(w != null, "hovering a skill shows a card")
	_check(_texts(w).split("\n").size() <= 3 and _texts(w).begins_with(b.brief_title), "of a few words: %s" % _texts(w).replace("\n", " / "))
	_check(b.get_tooltip(Vector2.ZERO) == "", "and Godot's own tooltip stays away")
	_check(w != null and w.position.y >= b.get_global_rect().end.y, "under the button, off the fighters")
	_check(w != null and not ex._bar_kids().any(func(k): return _rect(w).intersects(k.get_global_rect())), "over none of the other actions")
	await _click(at, MOUSE_BUTTON_RIGHT)
	w = b.details.window()
	_check(ex._pending.is_empty() and w != null and _texts(w).contains(b.title) and _texts(w).length() > 60, "a right click shows the whole card and uses nothing")
	_check(w != null and root.get_visible_rect().encloses(_rect(w)), "all of it on the screen")
	await _click(at, MOUSE_BUTTON_RIGHT)
	_check(_texts(b.details.window()).begins_with(b.brief_title) and not b.details.shows_full(), "another goes back to the short one")
	await _key(KEY_T)
	_check(b.details.shows_full(), "T does the same")
	ex._on_hero_turn(ex._combat.active_hero())
	await _settle()
	_check(b.details.is_open(), "the card stays when the bar is filled again (P4-16)")
	await _mouse(Vector2(640, 200))
	await _settle()
	_check(not b.details.is_open() and not b.details.shows_full(), "leaving the button closes it")
	# A skill out of reach still tells what it does.
	b.disabled = true
	await _mouse(at)
	await _wait()
	await _click(at, MOUSE_BUTTON_RIGHT)
	_check(b.details.shows_full(), "also on an action that can't be used now")
	b.disabled = false
	await _mouse(Vector2(640, 200))
	# Keyboard only: T on the focused action.
	b.grab_focus()
	await _key(KEY_T)
	_check(b.details.is_open() and b.details.shows_full(), "T on the action with the focus")
	await _key(KEY_T)
	_check(not b.details.is_open(), "and T again closes it")

	# Every button of every turn and bag has one: it has to go with its button.
	var gone = SB.new()
	root.add_child(gone)
	gone.setup("machetazo", "attack", "Machetazo", "")
	gone.set_brief("Machetazo", [])
	var held: WeakRef = weakref(gone.details)
	gone.free()
	_check(held.get_ref() == null, "a button that goes takes its card's object along")

	print("Alforja")
	ex._show_combat_items(ex._combat.active_hero())
	await _settle(4)
	var it = ex._bar_kids()[0]
	at = it.get_global_rect().get_center()
	await _mouse(at)
	await _wait()
	var short: String = _texts(it.details.window())
	_check(short != "" and not short.contains("₡"), "an item shows its name and effect: %s" % short.replace("\n", " / "))
	await _click(at, MOUSE_BUTTON_RIGHT)
	_check(_texts(it.details.window()).contains("₡"), "and its whole card with a right click")
	await _mouse(Vector2(640, 200))
	ex._on_hero_turn(ex._combat.active_hero())
	await _settle(4)
	_check(root.find_children("FocusCard*", "Window", true, false).filter(func(x): return not x.is_queued_for_deletion()).is_empty(), "no card is left behind")

	print("Gamepad")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await create_timer(0.5).timeout
	await _settle()
	var f: Control = pad.focus_owner(root)
	_check(f != null and "details" in f and pad.shown_card() != null and _texts(pad.shown_card()).begins_with(f.brief_title), "the marked action shows the short card")
	var small: String = _texts(pad.shown_card())
	await _pad(JOY_BUTTON_RIGHT_STICK)
	await create_timer(0.5).timeout
	await _settle()
	_check(pad.shown_card() != null and _texts(pad.shown_card()).length() > small.length(), "R3 shows the whole one")
	await _pad(JOY_BUTTON_RIGHT_STICK)
	await create_timer(0.5).timeout
	_check(pad.shown_card() == null, "R3 again hides it")
	await _pad(JOY_BUTTON_RIGHT_STICK)
	await create_timer(0.5).timeout
	await _settle()
	_check(_texts(pad.shown_card()) == small, "and once more: the short one")
	ex.queue_free()
	await _settle(4)
	gs.end_mission_abandon()
	root.get_node("Settings").reset_to_defaults()
	load("res://scripts/domain/balance.gd").reset()

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)


func _all_skills() -> Array:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills.json"))
	var s = d.get("skills", d) if d is Dictionary else d
	return s if s is Array else s.values().filter(func(x): return x is Dictionary)
