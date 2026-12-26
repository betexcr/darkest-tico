extends SceneTree

## A week in town and an expedition with a gamepad only (P9-81): every input is a simulated
## InputEventJoypadButton / InputEventJoypadMotion pushed into the root viewport; no key, no mouse.
## The game starts at its title screen. Also: every button of every page can be reached with the d-pad,
## the focus is never lost, the prompts follow the last device and the keyboard loses nothing.
##   godot --headless --path . -s tests/test_gamepad.gd

const BUTTONS := {Vector2i.UP: JOY_BUTTON_DPAD_UP, Vector2i.DOWN: JOY_BUTTON_DPAD_DOWN,
	Vector2i.LEFT: JOY_BUTTON_DPAD_LEFT, Vector2i.RIGHT: JOY_BUTTON_DPAD_RIGHT}

var Nav
var pad: Node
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


# --- The pad ----------------------------------------------------------------------------------

func _button(button: int, on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = on
	e.pressure = 1.0 if on else 0.0
	Input.parse_input_event(e)  # as a real one: Godot's menus ask the Input singleton
	await process_frame


func _press(button: int) -> void:
	await _button(button, true)
	await _button(button, false)
	await _settle()


func _axis(axis: int, value: float) -> void:
	for v in [value * 0.3, value, value * 0.3, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = v
		Input.parse_input_event(e)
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


# --- Where the focus is -------------------------------------------------------------------------

func _win() -> Window:
	return pad.top_window()


func _focus() -> Control:
	return pad.focus_owner(_win())


func _where() -> String:
	var c: Control = _focus()
	return "%s: %s '%s'" % [_win().name, c.name if c != null else "none", str(c.get("text")).left(30) if c != null else ""]


## d-pad presses from `from` to `to`, or [] with `ok` false.
func _path(from: Control, to: Control, rs: Array) -> Dictionary:
	var seen: Dictionary = {from: []}
	var queue: Array = [from]
	while not queue.is_empty():
		var c: Control = queue.pop_front()
		if c == to:
			return {"ok": true, "steps": seen[c]}
		for d in BUTTONS:
			var n: Control = Nav.next(c, d, rs)
			if n != null and not seen.has(n):
				seen[n] = seen[c] + [d]
				queue.append(n)
	return {"ok": false, "seen": seen}


## Walks the focus to `to` with the d-pad (scrolling as it goes) and says whether it got there.
func _go(to: Control) -> bool:
	for i in 60:
		var cur: Control = _focus()
		if to == null or cur == null:
			return false
		if cur == to:
			return true
		var p: Dictionary = _path(cur, to, pad.roots(_win()))
		if not p["ok"]:
			return false
		await _press(BUTTONS[p["steps"][0]])
	return false


func _go_press(to: Control, what: String) -> bool:
	var ok: bool = await _go(to)
	if not ok:
		_check(false, "%s: reached with the d-pad (now %s)" % [what, _where()])
		return false
	await _press(JOY_BUTTON_A)
	return true


func _button_with(text: String, under: Node = null) -> BaseButton:
	for b in (under if under != null else _win()).find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and str(b.text).contains(text):
			return b
	return null


## Every button and field on the screen can be reached with the d-pad and the triggers.
func _all_reachable(what: String) -> void:
	await _settle(4)
	var rs: Array = pad.roots(_win())
	var from: Array = [_focus()]
	var h: Node = pad.host(_win())
	if h != null:
		for z in h.zones():
			var f: Control = pad.first_in([z])
			if f != null:
				from.append(f)
	var seen: Dictionary = {}
	for f in from:
		if f != null:
			seen.merge(_path(f, null, rs)["seen"])
	var missing: PackedStringArray = PackedStringArray()
	for c in Nav.stops(rs, false):
		if not seen.has(c) and not c is ScrollContainer:
			missing.append("%s '%s'" % [c.name, str(c.get("text")).left(20)])
	_check(from[0] != null and missing.is_empty(), "%s: all %d controls reached%s" % [what, seen.size(), "" if missing.is_empty() else " but " + ", ".join(missing)])


## P8-17: a hero with only armor on: down from its chip went to the button under the sheet, past
## the skills that were further down in the scroll box and off to the left.
func _scroll_box_first() -> void:
	var page := Control.new()
	root.add_child(page)
	var box := ScrollContainer.new()
	box.size = Vector2(400, 200)
	page.add_child(box)
	var inside := Control.new()
	inside.custom_minimum_size = Vector2(380, 600)
	box.add_child(inside)
	var made: Array = []
	for at in [[inside, Rect2(160, 120, 140, 46)], [inside, Rect2(10, 260, 52, 52)], [page, Rect2(290, 210, 70, 31)]]:
		var b := Button.new()
		at[0].add_child(b)
		b.position = at[1].position
		b.size = at[1].size
		made.append(b)
	await _settle(3)
	_check(Nav.next(made[0], Vector2i.DOWN, [page]) == made[1], "down stays in a scroll box while there is more below")
	_check(Nav.next(made[1], Vector2i.DOWN, [page]) == null and Nav.next(made[1], Vector2i.RIGHT, [page]) == made[2], "and its last stop still leads out")
	page.queue_free()
	await _settle(2)


## Closes dialogs with B until the game's own window is back.
func _back_to_screen() -> void:
	for i in 8:
		if _win() == root:
			return
		await _press(JOY_BUTTON_B)


# --- The test -------------------------------------------------------------------------------------

func _run() -> void:
	await process_frame
	Nav = load("res://scripts/ui/pad_nav.gd")
	pad = root.get_node("Gamepad")
	gs = root.get_node("GameState")
	root.size = Vector2i(1280, 720)
	var st = root.get_node("Settings")
	st.set_value("combat_speed", 3.0)
	st.set_value("reduced_motion", true)
	gs.active_event_id = ""

	await _scroll_box_first()
	print("Title")
	var main = load("res://scenes/bootstrap/main.tscn").instantiate()
	root.add_child(main)
	await _settle(8)
	_check(not pad.active, "the game starts with the keyboard's prompts")
	await _press(JOY_BUTTON_DPAD_DOWN)
	_check(pad.active and _focus() != null, "a gamepad button turns the pad on (%s)" % _where())
	await _all_reachable("title")
	await _go_press(_button_with("Ajustes"), "Ajustes")
	_check(_win() != root, "A opens Ajustes")
	await _all_reachable("Ajustes")
	var slider: Range = null
	for r in _win().find_children("*", "HSlider", true, false):
		slider = r if slider == null else slider
	if await _go(slider):
		var v0: float = slider.value
		await _press(JOY_BUTTON_DPAD_LEFT)
		_check(slider.value != v0, "left and right move a slider (%.2f to %.2f)" % [v0, slider.value])
		await _press(JOY_BUTTON_DPAD_RIGHT)
	await _go_press(_win().find_child("Controls", true, false), "Controles")
	_check(_win().name == "ControlsCard", "Controles opens the list of buttons")
	var scroll: ScrollContainer = _win().find_child("Scroll", true, false)
	await _press(JOY_BUTTON_DPAD_UP)
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_check(scroll.scroll_vertical > 0, "RT turns its page (%d px)" % scroll.scroll_vertical)
	await _back_to_screen()
	_check(_win() == root and _focus() != null, "B closes the cards and the focus is back (%s)" % _where())
	await _go_press(_button_with("Nueva campaña"), "Nueva campaña")
	for i in 6:
		if main.find_child("HaciendaHub", true, false) != null:
			break
		await _press(JOY_BUTTON_A)
	await _settle(8)

	print("Town")
	var hub: Control = main.find_child("HaciendaHub", true, false)
	_check(hub != null, "the town opens")
	if hub == null:
		_end()
		return
	for i in 6:  # the letter, the week's news
		if _win() == root:
			break
		await _press(JOY_BUTTON_B)
	gs.colones = 9000
	gs.reliquias = 20
	_check(_focus() != null, "with the focus on something (%s)" % _where())
	hub._quest_notice.visible = true  # P9-30: a note over the town, outside its buildings
	hub._quest_notice.text = "Una historia"
	hub._quest_notice.size = Vector2(200, 48)
	await _all_reachable("town, with a story to read")
	_check(pad.roots(root).has(hub._quest_notice), "the note takes the focus too")
	hub._quest_notice.refresh()
	await _town(hub)

	print("Leaving")
	var leave: Button = hub.get_node("BottomBar/Row").find_child("BtnStart*", true, false)
	leave = leave if leave != null else _button_with("Salir de expedición", hub)
	await _go_press(leave, "Salir de expedición")
	var ex: Control = null
	for i in 8:
		ex = main.find_child("ExpeditionScreen", true, false)
		if ex != null:
			break
		# The kit prompt: its confirm button.
		if _win() is ConfirmationDialog:
			await _go(_win().get_ok_button())
		await _press(JOY_BUTTON_A)
	_check(ex != null, "the expedition starts")
	if ex != null:
		await _settle(6)
		await _expedition(ex, main)

	print("Devices")
	await _press(JOY_BUTTON_DPAD_DOWN)
	_check(pad.active, "the pad is in use")
	await _key(KEY_TAB)
	_check(not pad.active and pad.shown_card() == null, "one key and the prompts are the keyboard's again")
	_check(get_nodes_in_group("pad_badge").all(func(b): return not b.visible), "no pad button is drawn on the controls")
	_check(get_nodes_in_group("pad_card").is_empty(), "what only the pad stops on takes no focus")
	await _axis(JOY_AXIS_LEFT_X, 0.2)
	_check(not pad.active, "a stick that drifts a little does not switch")
	await _axis(JOY_AXIS_LEFT_X, 1.0)
	_check(pad.active, "moving it does")
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(9, 0)
	root.push_input(mm)
	await process_frame
	_check(not pad.active, "and the mouse switches back")
	await _sleep_and_deck(st)
	st.reset_to_defaults()
	main.queue_free()
	await _settle(4)
	await _after_the_ending()
	_end()


## P9-12: the clauses of an Otra vuelta, and the descent's row, landing and bar.
func _after_the_ending() -> void:
	print("After the ending")
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var started: Array = []
	load("res://scripts/ui/round_card.gd").open(host, 2, func(ids): started.append(ids))
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _all_reachable("Otra vuelta")
	await _go_press(_win().find_child("sin_apelacion", true, false), "a clause")
	await _go_press(_win().get_ok_button(), "Empezar")
	_check(started == [["sin_apelacion"]], "signed and started with the pad: %s" % [started])
	host.queue_free()
	gs.reset_party_from_catalog()
	for r in gs.MissionsScript.data()["regions"]:
		gs.regions_cleared[r] = {"aprendiz": 1}
	gs.story_flags = {"campaign_won": true}
	gs.select_mission("pozo")
	gs.start_mission()
	var ex: Control = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _settle(6)
	gs.current_node_id = gs.descent_stairs()
	gs.visited_node_ids.append(gs.current_node_id)
	ex._mission.descent.open_landing("La Segua")
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _all_reachable("landing")
	await _go_press(_button_with("Quedarse", ex), "Quedarse")
	await _settle(4)
	_check(_focus() == null, "back on the map the d-pad walks")
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _all_reachable("map, on the landing")
	await _go_press(ex.find_child("GoDown", true, false), "Bajar")
	_check(gs.descent_floor() == 2, "down to floor 2 with the pad")
	ex.queue_free()
	gs.end_mission_abandon()
	await _settle(4)


## P9-91: a Deck that goes to sleep with the stick held, and the text it starts with.
func _sleep_and_deck(st: Node) -> void:
	print("Steam Deck")
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_Y
	e.axis_value = 1.0
	Input.parse_input_event(e)
	await _settle(2)
	_check(not pad._held.is_empty(), "the stick is held")
	OS.delay_msec(1300)  # the whole game stops, as when the machine sleeps
	await _settle(3)
	_check(pad._held.is_empty() and pad._dir == Vector2i.ZERO, "after a long pause nothing is held: the focus does not run away")
	var back: InputEventJoypadMotion = e.duplicate()
	back.axis_value = 0.0
	Input.parse_input_event(back)
	await _settle(2)
	var path: String = st.settings_path
	st.settings_path = "user://test_deck_settings.cfg"
	st.persist = true
	OS.set_environment("SteamDeck", "1")
	st._values = st.DEFAULTS.duplicate()
	st.load_settings()
	_check(is_equal_approx(st.text_scale(), st.DECK_TEXT_SCALE), "a Deck starts with the bigger text")
	st.set_value("text_scale", 1.0)
	st._values = st.DEFAULTS.duplicate()
	st.load_settings()
	_check(is_equal_approx(st.text_scale(), 1.0), "and keeps the size the player picks")
	OS.set_environment("SteamDeck", "0")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_deck_settings.cfg"))
	st.persist = false
	st.settings_path = path


func _end() -> void:
	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)


func _town(hub: Control) -> void:
	# Reordering the cuadrilla without dragging.
	var first: String = str(gs.party[0]["name"])
	var down: Button = _button_with("↓", hub._roster_list)
	await _go_press(down, "the first hero's ↓")
	_check(str(gs.party[1]["name"]) == first, "↓ moves the hero down the line")
	_check(_focus() != null and str(_focus().get("text")) == "↓", "the list rebuilt and the focus stayed on a ↓ (%s)" % _where())
	# Every building: open it with LB / RB, reach everything, close it with B.
	await _press(JOY_BUTTON_B)
	_check(hub._town.is_ancestor_of(_focus()), "B goes back to the town")
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	await _press(JOY_BUTTON_A)
	_check(hub._window.visible, "A opens a building")
	var visited: Dictionary = {}
	for i in hub._buildings.size():
		var bid: String = hub._open_building
		visited[bid] = true
		_check(hub._window.is_ancestor_of(_focus()), "%s: the focus is inside" % bid)
		await _all_reachable(bid)
		await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(visited.size() == hub._buildings.size(), "RB goes through all %d buildings" % hub._buildings.size())

	# Buying, then the card of the focused article.
	await _to_building(hub, "taller")
	var money: int = gs.colones
	var slot: Control = null
	for s in hub._pages.get_node("taller").find_children("*", "Button", true, false):
		if s.is_visible_in_tree() and s.get_script() == load("res://scripts/ui/shop_slot.gd") and slot == null and not s.disabled:
			slot = s
	var bought: String = slot.item_id
	await _go(slot)
	await create_timer(0.5).timeout
	_check(pad.shown_card() != null and pad.shown_card().visible, "the focused article shows its card")
	await _press(JOY_BUTTON_A)
	_check(gs.colones < money and gs.inventory.any(func(it): return str(it["id"]) == bought), "A buys it")
	_check(_focus() != null, "the shop rebuilt and the focus is still there (%s)" % _where())
	# Equipping without dragging: X goes to the alforja, X on the piece opens its menu.
	await _press(JOY_BUTTON_X)
	_check(hub._pack_grid.is_ancestor_of(_focus()), "X goes to the alforja")
	var cell: Control = null
	for c in hub._pack_grid.get_children():
		if not c.is_queued_for_deletion() and str(c.get("item_id")) == bought:
			cell = c
	await _go(cell)
	await _press(JOY_BUTTON_X)
	_check(_win() is PopupMenu, "X on the piece opens its menu")
	var menu: PopupMenu = _win() as PopupMenu
	if menu != null:
		for i in menu.item_count:
			if menu.get_item_text(menu.get_focused_item()).contains(str(gs.party[0]["name"])):
				break
			await _press(JOY_BUTTON_DPAD_DOWN)
		await _press(JOY_BUTTON_A)
	_check(gs.party[0].get("equipment", {}).values().has(bought), "and puts it on a hero (%s)" % bought)
	_check(_win() == root and _focus() != null, "the menu is gone and the focus is back (%s)" % _where())

	# The sheet, renaming with the letters.
	await _press(JOY_BUTTON_Y)
	_check(_win() is AcceptDialog, "Y opens the hero's sheet")
	await _all_reachable("hero sheet")
	await _go_press(_win().find_child("Rename", true, false), "the pencil")
	await _go(_win().find_child("Name", true, false))
	await _press(JOY_BUTTON_A)
	_check(_win().name == "LetterGrid", "A on the name opens the letters")
	await _all_reachable("letters")
	for i in 40:  # (names are at most 24 letters)
		await _press(JOY_BUTTON_X)
	await _go_press(_button_with("T"), "T")
	await _go_press(_button_with("i"), "i")
	await _go_press(_button_with("t"), "t")
	await _go_press(_button_with("a"), "a")
	await _press(JOY_BUTTON_START)
	_check(_win().name != "LetterGrid", "Start accepts")
	await _go_press(_win().find_child("Save", true, false), "Guardar")
	_check(gs.roster.any(func(h): return str(h["name"]) == "Tita"), "the hero is called Tita now")
	await _press(JOY_BUTTON_B)
	_check(_win() == root, "B closes the sheet")

	# The other cards.
	var A = load("res://scripts/ui/archive_card.gd")
	await _press(JOY_BUTTON_B)
	await _go_press(_button_with("Archivo", hub.get_node("Banner")), "Archivo")
	var arch: Control = _win().find_child("ArchiveCard", true, false)
	arch = arch if arch != null else _win().find_children("*", "", true, false).filter(func(n): return n.get_script() == A)[0]
	var tabs: Dictionary = {}
	for i in A.TABS.size():
		tabs[arch.tab] = true
		await _all_reachable("Archivo, %s" % arch.tab)
		await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(tabs.size() == A.TABS.size(), "RB goes through the Archivo's tabs")
	await _press(JOY_BUTTON_B)
	await _press(JOY_BUTTON_BACK)
	_check(_win().name == "Glosario", "Vista opens the Glosario")
	await _all_reachable("Glosario")
	await _press(JOY_BUTTON_BACK)
	_check(_win() == root, "and closes it")
	await _go_press(hub.get_node("BottomBar/Row").get_children().filter(func(c): return c is Button and c.name.contains("Mission") or c.name.contains("Region"))[0], "the mission board")
	if _win() != root:
		await _all_reachable("mission board")
	await _back_to_screen()
	await _press(JOY_BUTTON_START)
	_check(_win() is AcceptDialog, "Start opens the pause card")
	await _all_reachable("pause card")
	await _press(JOY_BUTTON_B)
	# A resident and the camp-free rest of the town.
	await _to_building(hub, "cantina")
	var talk: Button = _button_with("Conversar", hub._window)
	if talk != null:
		await _go_press(talk, "the resident")
		_check(_win() != root, "the resident talks")
		await _all_reachable("resident")
		await _back_to_screen()
	await _press(JOY_BUTTON_B)
	_check(not hub._window.visible and _focus() != null, "B closes the building (%s)" % _where())


func _to_building(hub: Control, bid: String) -> void:
	if not hub._window.visible:
		if not hub._town.is_ancestor_of(_focus()):
			await _press(JOY_BUTTON_B)
		await _press(JOY_BUTTON_A)
	for i in hub._buildings.size():
		if hub._open_building == bid:
			return
		await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(false, "RB reaches %s" % bid)


# --- The expedition -------------------------------------------------------------------------------

## The way to the nearest room that is not cleared (the boss last), as map steps.
func _map_step() -> Vector2i:
	var from: String = gs.current_node_id
	var seen: Dictionary = {from: []}
	var queue: Array = [from]
	var fallback: Array = []
	while not queue.is_empty():
		var id: String = queue.pop_front()
		if id != from and not gs.is_node_cleared(id) and not gs.visited_node_ids.has(id):
			if str(gs.mission_nodes_index[id].get("type", "")) == "boss":
				return seen[id][0]
			if fallback.is_empty():
				fallback = seen[id]
		gs.current_node_id = id
		for d in BUTTONS:
			var n: String = gs.neighbor_in_direction(d)
			if n != "" and not seen.has(n):
				seen[n] = seen[id] + [d]
				queue.append(n)
		gs.current_node_id = from
	return fallback[0] if not fallback.is_empty() else Vector2i.ZERO


func _expedition(ex: Control, main: Node) -> void:
	_check(_focus() == null and pad.host(root).walks(), "on the map nothing has the focus: the d-pad walks")
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_check(_focus() != null, "RT goes to the buttons (%s)" % _where())
	await _all_reachable("map")
	await _press(JOY_BUTTON_B)
	_check(_focus() == null, "B goes back to the map")
	await _press(JOY_BUTTON_X)
	_check(ex._inventory.visible and ex._inventory.is_ancestor_of(_focus()), "X opens the alforja")
	await _press(JOY_BUTTON_B)
	_check(not ex._inventory.visible, "B closes it")
	var v0: Dictionary = ex._viewed_hero
	await _press(JOY_BUTTON_START)
	_check(_win().name == "ExpeditionMenu", "Start opens the expedition's menu")
	await _all_reachable("expedition menu")
	await _press(JOY_BUTTON_B)
	_check(_win() == root and _focus() == null, "B closes it and the d-pad walks again")
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(not is_same(v0, ex._viewed_hero), "RB shows the next hero")
	await _press(JOY_BUTTON_Y)
	_check(ex._enemy_info.visible, "Y shows their sheet")
	await _press(JOY_BUTTON_Y)
	_check(not ex._enemy_info.visible, "and hides it")

	await _camp(ex)
	var stats := {"moves": 0, "events": 0, "turns": 0, "picks": 0, "dialogs": 0, "lost": 0}
	var tried: Dictionary = {}
	var until: int = Time.get_ticks_msec() + 200000
	while is_instance_valid(ex) and ex.is_inside_tree() and not ex.is_queued_for_deletion() and Time.get_ticks_msec() < until:
		if _win() != root:
			stats["dialogs"] += 1
			await _press(JOY_BUTTON_A)
			continue
		match int(ex._mode):
			2:
				await _fight_turn(ex, stats, tried)
			0:
				if ex._event_panel.visible:
					await _press(JOY_BUTTON_A)
					continue
				# Enough seen: home by the button, as a player would.
				if stats["turns"] > 20 and stats["moves"] > 3:
					if _focus() == null:
						await _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
					await _go_press(_button_with("Abandonar expedición", ex), "Abandonar expedición")
					if _win() is ConfirmationDialog:
						await _go_press(_win().get_ok_button(), "its confirmation")
					continue
				var d: Vector2i = _map_step()
				if d == Vector2i.ZERO:
					break
				stats["moves"] += 1
				# The stick walks as the d-pad does.
				if stats["moves"] % 2 == 0:
					await _press(BUTTONS[d])
				else:
					await _axis(JOY_AXIS_LEFT_X if d.x != 0 else JOY_AXIS_LEFT_Y, float(d.x + d.y))
			_:
				await _settle(3)
				if not is_instance_valid(ex) or not ex._event_panel.visible:
					continue
				stats["events"] += 1
				if _focus() == null:
					stats["lost"] += 1
					await _settle(6)
					continue
				if not tried.has("event"):
					tried["event"] = true
					await _all_reachable("event")
				if _focus() is BaseButton and _focus().disabled:
					await _press(JOY_BUTTON_DPAD_DOWN)
				await _press(JOY_BUTTON_A)
	print("  played: ", stats)
	# A party may die in its first fights: how many rooms it saw is luck.
	_check(stats["moves"] > 0 and stats["turns"] > 0 and stats["events"] > 0, "rooms, fights and events were played")
	_check(stats["lost"] == 0, "the focus was never lost in an event")
	await _settle(10)
	for i in 6:
		if main.find_child("HaciendaHub", true, false) != null:
			break
		await _press(JOY_BUTTON_A)
	_check(main.find_child("HaciendaHub", true, false) != null, "the expedition ends and the town is back")
	await _settle(8)
	_check(_focus() != null, "with the focus on something (%s)" % _where())
	_check(gs.week > 1, "a week went by (week %d)" % gs.week)


## The fogata: light it, the meal, the respite, back to the map.
func _camp(ex: Control) -> void:
	gs.mission_firewood = maxi(1, int(gs.mission_firewood))
	gs.add_item("gallo_pinto", 8)
	ex._open_camp()
	var pages: Dictionary = {}
	for i in 12:
		await _settle(6)
		if not ex._event_panel.visible or int(ex._mode) != 1:
			break
		var title: String = str(ex._event_title.text).get_slice(":", 0)
		if not pages.has(title):
			pages[title] = true
			await _all_reachable("camp, %s" % title)
		var f: Control = _focus()
		if f is BaseButton and f.disabled:
			await _press(JOY_BUTTON_DPAD_DOWN)
		# In the respite: one skill, then sleep. (Spending every point left the pad on a disabled skill.)
		if title.contains("respiro"):
			await _go(_last_button(ex._event_panel) if ex._camp_used.is_empty() else _button_with("Dormir", ex._event_panel))
		await _press(JOY_BUTTON_A)
	_check(pages.size() >= 3, "the camp was played: %s" % ", ".join(PackedStringArray(pages.keys())))


func _last_button(under: Control) -> BaseButton:
	var list: Array = Nav.stops([under], false).filter(func(c): return c is BaseButton and not c.disabled)
	return list[-1] if not list.is_empty() else null


func _fight_turn(ex: Control, stats: Dictionary, tried: Dictionary) -> void:
	var hero: Dictionary = ex._combat.active_hero()
	if not ex._pending.is_empty():
		stats["picks"] += 1
		var u0 = ex._cursor
		await _press(JOY_BUTTON_DPAD_RIGHT)
		if not tried.has("pick"):
			tried["pick"] = true
			_check(ex._cursor != null, "the cursor marks who (%s)" % (ex._cursor.data.get("name", "") if ex._cursor != null else "none"))
			await _press(JOY_BUTTON_B)
			_check(ex._pending.is_empty(), "B goes back to the skills")
			return
		await _press(JOY_BUTTON_A)
		return
	if hero.is_empty() or not ex._bar_kids().any(func(b): return b is BaseButton and not b.disabled):
		await process_frame
		return
	if _focus() == null:
		await _settle(4)
		return
	var SB = load("res://scripts/ui/skill_button.gd")
	if not tried.has("bag"):
		tried["bag"] = true
		_check(ex._skills.is_ancestor_of(_focus()), "a hero's turn puts the focus on the actions (%s)" % _where())
		await _all_reachable("fight")
		await _press(JOY_BUTTON_X)
		var open: bool = not ex._bar_kids().all(func(c): return c.get_script() == SB)
		_check(open and _focus() != null, "X opens the alforja in a fight")
		await _press(JOY_BUTTON_B)
		await _settle(3)
		_check(ex._bar_kids().all(func(c): return c.get_script() == SB), "B goes back to the skills")
		await _press(JOY_BUTTON_Y)
		_check(ex._enemy_info.visible, "Y shows the target's sheet")
		await _press(JOY_BUTTON_B)
		_check(not ex._enemy_info.visible, "B hides it")
		return
	if not tried.has("target") and ex._combat.targetable_enemies().size() > 1:
		tried["target"] = true
		var t0: Dictionary = ex._combat.current_target()
		await _press(JOY_BUTTON_RIGHT_SHOULDER)
		_check(not is_same(ex._combat.current_target(), t0), "RB picks another target")
		return
	# The first action that can be used, walked to with the d-pad. Not the Alforja (5): a hero whose
	# skills reach nothing from here moves or guards instead of staying in the bag.
	for b in ex._bar_kids():
		if b.get_script() == SB and not b.disabled and b.hotkey != "5":
			if await _go(b):
				await _press(JOY_BUTTON_A)
				stats["turns"] += 1
			else:
				_check(false, "the action %s is reached" % b.name)
			return
