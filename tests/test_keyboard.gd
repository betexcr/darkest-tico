extends SceneTree

## Keyboard-only play (P7-10): the hub's buildings open with Tab + Enter and close with Esc
## (the focus comes back), Esc opens and closes the pause card; on the map the arrows walk
## into a fight; the fight is played to the end with key presses only (1–4 skills, 5 Alforja
## and Esc back, 7 Guardia, ← → target, arrows + Enter to pick a target). Every input below is
## a simulated InputEventKey pushed into the root viewport.
##   godot --headless --path . -s tests/test_keyboard.gd

const MapWalk := preload("res://tests/map_walk.gd")
var TownBuildingScript

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _settle(frames: int = 3) -> void:
	for i in frames:
		await process_frame


func _key(code: int, shift: bool = false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	e.shift_pressed = shift
	root.push_input(e)
	var up: InputEventKey = e.duplicate()
	up.pressed = false
	root.push_input(up)
	await process_frame


func _focus() -> Control:
	return root.gui_get_focus_owner()


## Tab until a town building has the focus (or give up).
func _tab_to_building(skip: Control = null) -> Control:
	for i in 80:
		await _key(KEY_TAB)
		var f: Control = _focus()
		if f != null and f.get_script() == TownBuildingScript and f != skip:
			return f
	return null


func _run() -> void:
	await process_frame
	TownBuildingScript = load("res://scripts/hacienda/town_building.gd")
	root.size = Vector2i(1280, 720)
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	gs.active_event_id = ""

	print("Hub")
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _settle(6)
	var b1: Control = await _tab_to_building()
	_check(b1 != null, "Tab reaches a building of the town")
	if b1 != null:
		_check(b1.is_hovered(), "the focused building lights up and shows its plate")
		await _key(KEY_ENTER)
		await _settle()
		_check(hub._open_building == b1.id and hub._window.visible, "Enter opens it (%s)" % b1.id)
		var f: Control = _focus()
		_check(f != null and hub._window.is_ancestor_of(f), "the focus moves into its window (%s)" % (f.name if f != null else "none"))
		await _key(KEY_ESCAPE)
		await _settle()
		_check(not hub._window.visible and hub._open_building == "", "Esc closes it")
		_check(_focus() == b1, "the focus goes back to the building")
		var b2: Control = await _tab_to_building(b1)
		_check(b2 != null and b2 != b1, "Tab goes on to another building (%s)" % (b2.id if b2 != null else "none"))
		if b2 != null:
			await _key(KEY_SPACE)
			await _settle()
			_check(hub._open_building == b2.id, "Space opens it too")
			await _key(KEY_ESCAPE)
			await _settle()
			_check(not hub._window.visible, "and Esc closes it")
	# Esc with no building open: the pause card; Esc again closes it.
	root.gui_release_focus()
	await _key(KEY_ESCAPE)
	await _settle(4)
	var dialogs: Array = hub.find_children("*", "AcceptDialog", true, false).filter(func(d): return d.visible)
	_check(not dialogs.is_empty(), "Esc in the town opens the pause card")
	await _key(KEY_ESCAPE)
	await _settle(4)
	dialogs = hub.find_children("*", "AcceptDialog", true, false).filter(func(d): return is_instance_valid(d) and d.visible)
	_check(dialogs.is_empty(), "Esc closes the pause card")
	hub.queue_free()
	await _settle(4)

	print("Map")
	st.set_value("combat_speed", 3.0)
	st.set_value("reduced_motion", true)
	gs.reset_party_from_catalog()
	gs.selected_difficulty_id = "aprendiz"
	_check(gs.start_mission(), "start an expedition")
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _settle(6)
	# A first choice that can't be taken (it asks for an item nobody carries) must not hold the focus (P8-17).
	var taken: Array = [""]
	ex._open_event("Prueba", "")
	ex._event_button("Con algo que no llevan", func(): taken[0] = "first")
	ex._event_actions.get_child(ex._event_actions.get_child_count() - 1).disabled = true
	ex._event_button("Seguir", func(): taken[0] = "second")
	await _settle(2)
	await _key(KEY_ENTER)
	_check(taken[0] == "second", "Enter takes the first choice that can be taken")
	ex._close_event()
	ex._mode = 0  # Mode.EXPLORE
	await _settle(2)
	var dirs := {KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT}
	var walked: bool = false
	for step in 40:
		if int(ex._mode) == 2:  # Mode.COMBAT
			break
		if int(ex._mode) == 1:  # an event (curio, trap, hunger): Enter takes the focused first choice
			# The camp's skills page focuses nothing by itself (P8-18): Tab goes there from the top bar.
			for i in 20:
				var f: Control = root.gui_get_focus_owner()
				if f != null and ex._event_actions.is_ancestor_of(f):
					break
				await _key(KEY_TAB)
			await _key(KEY_ENTER)
			await _settle(4)
			continue
		var pick: int = -1
		var goal: String = MapWalk.next_room(gs)
		for k in dirs:
			if goal != "" and gs.neighbor_in_direction(dirs[k]) == goal:
				pick = k
		if pick < 0:
			break  # no fight left to walk to: the check below fails
		var before: String = gs.current_node_id
		await _key(pick)
		await _settle(4)
		walked = walked or gs.current_node_id != before
	_check(walked, "the arrow keys walk the map")
	_check(int(ex._mode) == 2, "and into a fight")

	print("Fight")
	var turns: int = 0
	var tried_items: bool = false
	var tried_target: bool = false
	var picked: bool = false
	var pending_seen: bool = false
	var SB = load("res://scripts/ui/skill_button.gd")
	var until: int = Time.get_ticks_msec() + 240000
	while int(ex._mode) == 2 and Time.get_ticks_msec() < until:
		var hero: Dictionary = ex._combat.active_hero()
		var bar: Array = ex._bar_kids()
		if hero.is_empty() or not bar.any(func(b): return b is BaseButton and not b.disabled):
			await process_frame
			continue
		if not ex._pending.is_empty():
			# Picking a target: move the cursor once, then confirm.
			pending_seen = true
			picked = picked or ex._cursor != null
			await _key(KEY_RIGHT)
			await _key(KEY_ENTER)
			await _settle(2)
			continue
		turns += 1
		if not tried_items:
			tried_items = true
			await _key(KEY_5)
			var items_open: bool = not ex._bar_kids().all(func(c): return c.get_script() == SB)
			await _key(KEY_ESCAPE)
			await _settle(2)
			_check(items_open and ex._bar_kids().all(func(c): return c.get_script() == SB), "5 opens the Alforja and Esc goes back to the skills")
			continue
		if not tried_target and ex._combat.targetable_enemies().size() > 1:
			tried_target = true
			var t0: Dictionary = ex._combat.current_target()
			await _key(KEY_LEFT)
			_check(not is_same(ex._combat.current_target(), t0), "← picks another target")
		# The first skill that can be used now (its key is on the button), else Guardia (7).
		var key: String = "7"
		for b in ex._bar_kids():
			if b.get_script() == SB and not b.disabled and b.hotkey in ["1", "2", "3", "4"]:
				key = b.hotkey
				break
		await _key(KEY_0 + int(key))
		await _settle(2)
	_check(int(ex._mode) != 2, "the fight ends, played with the keyboard only (%d hero turns)" % turns)
	_check(turns > 0, "at least one hero turn was played")
	if pending_seen:
		_check(picked, "the target cursor came up when a skill needed a pick")
	ex.queue_free()
	await _settle(4)
	gs.end_mission_abandon()
	st.reset_to_defaults()

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)
