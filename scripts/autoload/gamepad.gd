extends Node

## Playing with a gamepad (P9-81, doc 10 "Gamepad"). Every screen and dialog gets this for free:
##   - who played last: `active` (true = a gamepad), `device_changed`; the prompts follow it;
##   - the d-pad and left stick move the focus (scripts/ui/pad_nav.gd), with repeat; the focus is never
##     lost: when its control goes away, the nearest one takes it;
##   - the focused control shows its hover card (scripts/ui/focus_card.gd) and an A;
##   - LB / RB call `pad_tab(step)` on the card in group "pad_tabs"; LT / RT jump between the screen's
##     zones or turn the page of a long card; the right stick scrolls; A on a text field opens the letters.
## The keyboard and the mouse never come through here. Bindings: scripts/ui/controls.gd. What a screen
## does its own way: scripts/ui/pad_host.gd.

signal device_changed(pad: bool)

const ControlsScript := preload("res://scripts/ui/controls.gd")
const NavScript := preload("res://scripts/ui/pad_nav.gd")
const GlyphScript := preload("res://scripts/ui/pad_glyph.gd")
const FocusCardScript := preload("res://scripts/ui/focus_card.gd")
const LetterGridScript := preload("res://scripts/ui/letter_grid.gd")
const UiThemeScript := preload("res://scripts/ui/ui_theme.gd")

const REPEAT_FIRST_MS := 380
const REPEAT_NEXT_MS := 110
const SCROLL_SPEED := 900.0
const PRESS := 0.5
## A new page needs this many frames before its controls have a place on the screen.
const SETTLE_FRAMES := 2

## True while the player uses a gamepad.
var active: bool = false
var tips_on: bool = true
## P8-30: R3 on a button of a fight: the short card, the whole one, none.
var tips_full: bool = false

var _held: Dictionary = {}  # source -> direction held
var _dir := Vector2i.ZERO
var _repeat_at: int = 0
var _down: Dictionary = {}
var _scroll: float = 0.0
## Window id -> where its focus was: {at, text, script, root}.
var _memory: Dictionary = {}
var _zone_memory: Dictionary = {}
var _lost: int = 0
var _last_frame: int = 0
var _mark: Control = null
var _card := FocusCardScript.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	# A Deck that sleeps loses its pad with the stick still held, and never hears it let go.
	Input.joy_connection_changed.connect(func(_device, _on): _release_all())
	# Godot closes a dialog with an action of its own, which has no gamepad button and differs per system.
	var b := InputEventJoypadButton.new()
	b.device = -1
	b.button_index = JOY_BUTTON_B
	InputMap.action_add_event("ui_close_dialog", b)


## `keys` for the keyboard and mouse, `pad` for the gamepad (both already translated).
func say(keys: String, pad: String) -> String:
	return pad if active else keys


# --- Events ---------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	handle(event, get_tree().root)


## Each dialog is its own window with its own input: a listener in it calls `handle` too.
class Listener extends Node:
	func _input(event: InputEvent) -> void:
		Gamepad.handle(event, get_window())


func _on_node_added(node: Node) -> void:
	var w := node as Window
	if w == null or w == get_tree().root or w.has_meta("pad_window") or w.theme_type_variation == &"TooltipPanel":
		return
	w.set_meta("pad_window", true)
	if w.unfocusable:
		return
	var l := Listener.new()
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	w.add_child(l, false, Node.INTERNAL_MODE_BACK)
	if w is AcceptDialog:
		badge.call_deferred(w.get_cancel_button() if w is ConfirmationDialog else w.get_ok_button(), "ui_cancel")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_all()


func _release_all() -> void:
	_held.clear()
	_down.clear()
	_dir = Vector2i.ZERO
	_scroll = 0.0


func handle(event: InputEvent, win: Window) -> void:
	_watch_device(event)
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	# Menus have Godot's own gamepad handling; only what was let go counts there.
	var menu: bool = win is PopupMenu
	var used: bool = false
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_RIGHT_Y:
		_scroll = event.axis_value if absf(event.axis_value) > 0.25 else 0.0
		used = true
	var source: String = "stick" if event is InputEventJoypadMotion else "cross"
	for a in ControlsScript.DIRS:
		if event.is_action(a):
			used = true
			_hold(source + a, ControlsScript.DIRS[a], event.is_action_pressed(a, true) and not menu, win)
	for a in ControlsScript.PAD_ACTIONS + ["ui_accept", "ui_cancel"]:
		if not event.is_action(a):
			continue
		var on: bool = event.get_action_strength(a) > PRESS
		if on and not menu and not _down.get(a, false):
			_down[a] = true
			used = _press(a, win) or used or a.begins_with("pad_")
		elif not on:
			_down.erase(a)
	if used and not menu:
		win.set_input_as_handled()


func _watch_device(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		if event.pressed:
			set_active(true)
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > PRESS:
			set_active(true)
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.is_pressed():
			set_active(false)
	elif event is InputEventMouseMotion and event.relative.length() > 2.0:
		set_active(false)


func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	if not on:
		_release_all()
		_card.close()
		_drop_mark()
		_forget_cards()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if on else Input.MOUSE_MODE_VISIBLE
	for b in get_tree().get_nodes_in_group("pad_badge"):
		b.visible = on
	device_changed.emit(on)


func _hold(key: String, dir: Vector2i, on: bool, win: Window) -> void:
	if not on:
		_held.erase(key)
		if not _held.values().has(_dir):
			_dir = Vector2i.ZERO if _held.is_empty() else _held.values()[-1]
		return
	if _held.has(key):
		return
	_held[key] = dir
	_dir = dir
	_repeat_at = Time.get_ticks_msec() + REPEAT_FIRST_MS
	_step(dir, win)


# --- What the buttons do ----------------------------------------------------------------------

## The screen's own helper (null in a dialog).
func host(win: Window) -> Node:
	if win != get_tree().root:
		return null
	var out: Node = null
	for h in get_tree().get_nodes_in_group("pad_host"):
		if is_instance_valid(h.screen) and h.screen.is_visible_in_tree() and not h.screen.is_queued_for_deletion():
			out = h
	return out


## The parts of `win` that can take the focus.
func roots(win: Window) -> Array:
	var h: Node = host(win)
	var out: Array = h.roots() if h != null else []
	if out.is_empty():
		# (Internal children too: a dialog's own buttons.)
		return win.get_children(true).filter(func(n): return not n is Window)
	return out + _extras()


## Cards over the screen that belong to nobody's page (the hints).
func _extras() -> Array:
	return get_tree().get_nodes_in_group("pad_extra").filter(func(c): return c.is_visible_in_tree() and not c.is_queued_for_deletion())


func _step(dir: Vector2i, win: Window) -> void:
	var h: Node = host(win)
	if h != null and h.step(dir):
		return
	var cur: Control = focus_owner(win)
	if cur == null:
		if h == null or not h.walks():
			focus_somewhere(win)
		return
	if cur is Range and dir.x != 0:
		cur.value += dir.x * maxf(cur.step, (cur.max_value - cur.min_value) / 20.0)
		return
	if cur is ScrollContainer and _scroll_by(cur, dir.y * 60.0):
		return
	# Scrolled out of sight with the right stick: start again from what is shown.
	var box: ScrollContainer = NavScript.scroll_of(cur)
	if box != null and NavScript.shown_rect(cur).size.y < 2.0:
		focus(NavScript.nearest(box.get_global_rect().get_center(), "", cur.get_script(), [box]))
		return
	var nxt: Control = NavScript.next(cur, dir, roots(win))
	if nxt != null:
		focus(nxt)
	elif dir.y != 0:
		_scroll_by(_scroll_target(win), dir.y * 80.0)


func _press(action: String, win: Window) -> bool:
	var h: Node = host(win)
	if h != null and h.press(action):
		return true
	# A card with uses of its own for the buttons (the letters).
	for t in get_tree().get_nodes_in_group("pad_press"):
		if t.get_window() == win and t.is_visible_in_tree() and t.pad_press(action):
			return true
	var cur: Control = focus_owner(win)
	match action:
		"ui_accept":
			if cur is LineEdit and cur.editable:
				LetterGridScript.open(cur)
				return true
			# An article that A does nothing with here: its choices.
			if cur != null and cur.has_method("pad_menu") and h != null and h.accept_opens_menu(cur):
				cur.pad_menu(h)
				return true
			# Nothing was marked: the first press only shows where the focus is.
			if cur == null and (h == null or not h.walks()):
				return focus_somewhere(win)
			return false
		"pad_x":
			if cur != null and cur.has_method("pad_menu"):
				cur.pad_menu(h if h != null else host(get_tree().root))
		"pad_tab_prev", "pad_tab_next":
			for t in get_tree().get_nodes_in_group("pad_tabs"):
				if t.get_window() == win and t.is_visible_in_tree():
					t.pad_tab(1 if action == "pad_tab_next" else -1)
					return true
		"pad_zone_prev", "pad_zone_next":
			_jump(1 if action == "pad_zone_next" else -1, win, h)
		"pad_menu":
			if h != null:
				open_menu(h.screen)
		"pad_help":
			_help(win, h)
		"pad_tips":
			if tips_on and not tips_full and cur != null and "details" in cur and cur.details != null:
				tips_full = true
			else:
				tips_on = not tips_on
				tips_full = false
			_card.close()
	return false


## Start: the screen's pause card, or Ajustes where there is none.
func open_menu(screen: Node) -> void:
	if screen.has_method("show_pause_card"):
		screen.show_pause_card()
		return
	var S = load("res://scripts/ui/settings_card.gd")
	var made: Array = S.card_dialog(tr("Ajustes"), 420.0)
	S.build_settings(made[1])
	screen.add_child(made[0])
	S.popup(made[0])


func _help(win: Window, h: Node) -> void:
	for c in _extras():
		if c.has_meta("pad_dismiss"):
			c.get_meta("pad_dismiss").call()
			return
	if win.name == "Glosario":
		win.hide()
	elif win == get_tree().root:
		var G = load("res://scripts/ui/glossary_card.gd")
		var over: Node = h.screen if h != null else get_tree().root.get_child(-1)
		if over is Control:
			G.open(over, str(h.glossary_start()) if h != null and h.has_method("glossary_start") else "mando")


func _jump(step: int, win: Window, h: Node) -> void:
	var zones: Array = []
	if h != null:
		for z in h.zones() + _extras():
			if is_instance_valid(z) and z.is_visible_in_tree() and not NavScript.stops([z], false).is_empty():
				zones.append(z)
	if zones.is_empty():
		var box: Control = _scroll_target(win)
		if box != null:
			_scroll_by(box, step * box.size.y * 0.85)
		return
	var cur: Control = focus_owner(win)
	var at: int = -1
	for i in zones.size():
		if cur != null and (zones[i] == cur or zones[i].is_ancestor_of(cur)):
			at = i
			_zone_memory[zones[i].get_instance_id()] = {"at": cur.get_global_rect().get_center(), "text": str(cur.get("text")), "script": cur.get_script()}
	var z: Control = zones[posmod(at + step, zones.size()) if at >= 0 else (0 if step > 0 else zones.size() - 1)]
	var m: Dictionary = _zone_memory.get(z.get_instance_id(), {})
	focus(NavScript.nearest(m["at"], m["text"], m["script"], [z]) if not m.is_empty() else first_in([z]))


# --- Focus ------------------------------------------------------------------------------------

## The window that gets the input now: the top dialog or menu, else the game.
func top_window() -> Window:
	var subs: Array = get_tree().root.get_embedded_subwindows()
	for i in range(subs.size() - 1, -1, -1):
		var w: Window = subs[i]
		if is_instance_valid(w) and w.visible and not w.unfocusable and w.theme_type_variation != &"TooltipPanel":
			return w
	return get_tree().root


## The focused control if it can still be used, else null.
func focus_owner(win: Window) -> Control:
	var c: Control = win.gui_get_focus_owner()
	return c if c != null and NavScript.usable(c) else null


## The first stop in reading order, one that can be pressed if there is any.
static func first_in(p_roots: Array) -> Control:
	var list: Array = NavScript.stops(p_roots, false).filter(func(c): return NavScript.shown_rect(c).size.y > 4.0)
	for c in list:
		if not (c is BaseButton and c.disabled):
			return c
	return list[0] if not list.is_empty() else null


func focus(c: Control) -> void:
	if c == null:
		return
	if c.focus_mode != Control.FOCUS_ALL:
		c.focus_mode = Control.FOCUS_ALL
		c.set_meta("pad_card", true)
		c.add_to_group("pad_card")
		if not c.draw.is_connected(_draw_ring.bind(c)):
			c.draw.connect(_draw_ring.bind(c))
			c.focus_entered.connect(c.queue_redraw)
			c.focus_exited.connect(c.queue_redraw)
	c.grab_focus()
	_show_in_scroll.call_deferred(c)


## The focus ring on something that is not a button.
func _draw_ring(c: Control) -> void:
	if active and c.has_focus():
		c.draw_style_box(UiThemeScript.focus_box(), Rect2(Vector2.ZERO, c.size))


## Back to the mouse: what only the pad stops on takes no focus again.
func _forget_cards() -> void:
	for c in get_tree().get_nodes_in_group("pad_card"):
		c.remove_from_group("pad_card")
		c.remove_meta("pad_card")
		c.focus_mode = Control.FOCUS_NONE
		c.queue_redraw()


func _show_in_scroll(c) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	var s: ScrollContainer = NavScript.scroll_of(c)
	while s != null:
		if c.size.y < s.size.y:
			s.ensure_control_visible(c)
		s = NavScript.scroll_of(s)


## Gives the focus back to about where it was, else to where the screen or the card starts.
func focus_somewhere(win: Window) -> bool:
	var h: Node = host(win)
	var rs: Array = roots(win)
	var m: Dictionary = _memory.get(win.get_instance_id(), {})
	var c: Control = null
	if not m.is_empty() and rs.any(func(r): return is_instance_valid(r) and r.get_instance_id() == m["root"]):
		c = NavScript.nearest(m["at"], m["text"], m["script"], rs)
	if c == null and h != null:
		c = h.first()
	if c == null:
		c = first_in(rs)
	focus(c)
	return c != null


func _remember(win: Window, c: Control) -> void:
	var root_id: int = 0
	for r in roots(win):
		if r == c or r.is_ancestor_of(c):
			root_id = r.get_instance_id()
	_memory[win.get_instance_id()] = {"at": c.get_global_rect().get_center(), "text": str(c.get("text")), "script": c.get_script(), "root": root_id}


func _process(delta: float) -> void:
	if not active:
		return
	var now: int = Time.get_ticks_msec()
	if delta > 1.0 or now - _last_frame > 1000:
		_release_all()  # back from a pause of the whole machine: nothing is held any more
	_last_frame = now
	var win: Window = top_window()
	if win is PopupMenu:
		_card.close()
		return
	var h: Node = host(win)
	var cur: Control = focus_owner(win)
	if cur != null and h != null and not NavScript.within(cur, roots(win)):
		cur.release_focus()
		cur = null
	if cur == null:
		_card.close()
		_drop_mark()
		_lost += 1
		if _lost > SETTLE_FRAMES and (h == null or not h.walks()):
			_lost = 0
			focus_somewhere(win)
	else:
		_lost = 0
		if not cur.has_focus(true):
			cur.grab_focus()  # taken after a click, so without its ring
		_remember(win, cur)
		_put_mark(cur)
		_card.follow(cur, tips_on)
	if _dir != Vector2i.ZERO and Time.get_ticks_msec() >= _repeat_at:
		_repeat_at = Time.get_ticks_msec() + REPEAT_NEXT_MS
		_step(_dir, win)
	if _scroll != 0.0:
		_scroll_by(_scroll_target(win), _scroll * SCROLL_SPEED * delta)


# --- Scrolling --------------------------------------------------------------------------------

func _scroll_target(win: Window) -> Control:
	var h: Node = host(win)
	if h != null and h.scroll_target() != null:
		return h.scroll_target()
	var cur: Control = focus_owner(win)
	if cur != null and _bar(cur) != null:
		return cur
	var s: ScrollContainer = NavScript.scroll_of(cur) if cur != null else null
	if s != null and _bar(s) != null and not s.follow_focus:
		return s
	# The biggest box with something out of sight: in a card with a list and a text, the text.
	var best: Control = null
	for r in roots(win):
		for c in r.find_children("*", "ScrollContainer", true, false) + r.find_children("*", "RichTextLabel", true, false):
			if c.is_visible_in_tree() and _bar(c) != null and (best == null or c.size.x * c.size.y > best.size.x * best.size.y):
				best = c
	return best if best != null else s


static func _bar(c: Control) -> VScrollBar:
	var b: VScrollBar = c.get_v_scroll_bar() if c is ScrollContainer or c is RichTextLabel else null
	return b if b != null and b.max_value - b.page > 1.0 else null


static func _scroll_by(c: Control, by: float) -> bool:
	var b: VScrollBar = _bar(c) if c != null else null
	if b == null:
		return false
	var before: float = b.value
	b.value += by
	return b.value != before


# --- Buttons drawn on the controls --------------------------------------------------------------

## Draws `action`'s button on a corner of `c` while the pad is in use ("this one also answers to B").
func badge(c: Control, action: String) -> void:
	if not is_instance_valid(c) or c.has_meta("pad_badge"):
		return
	c.set_meta("pad_badge", action)
	var g: Control = _corner(c, action, true)
	g.add_to_group("pad_badge")
	g.visible = active


## A small button on the left or right top corner of `c`; `c` must not be a Container.
func _corner(c: Control, action: String, left: bool) -> Control:
	var g: Control = GlyphScript.new().setup(action, 18.0)
	c.add_child(g, false, Node.INTERNAL_MODE_BACK)
	g.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if left else Control.PRESET_BOTTOM_RIGHT)
	var w: float = g.custom_minimum_size.x
	g.position = Vector2(-w * 0.4, -7.0) if left else c.size - Vector2(w * 0.7, 12.0)
	return g


## The A on the focused control.
func _put_mark(c: Control) -> void:
	var presses: bool = (c is BaseButton and not c.disabled) or c is LineEdit
	if is_instance_valid(_mark):
		if _mark.get_parent() == c and presses:
			return
		_drop_mark()
	if presses:
		_mark = _corner(c, "ui_accept", false)
		_mark.z_index = 5


func _drop_mark() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()
	_mark = null


## The hover card on screen (tests and screenshot tools), or null.
func shown_card() -> Window:
	return _card.window
