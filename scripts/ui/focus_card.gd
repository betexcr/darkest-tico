extends RefCounted

## The hover card of the control the gamepad is on (P9-81): the same card the mouse gets, in a window of
## its own beside the control, so it shows over dialogs too. It takes no input. The mouse uses it too for
## the short cards of a fight (scripts/ui/detail_card.gd).

const C := preload("res://scripts/ui/tooltip_card.gd")

const DELAY_MS := 300
const GAP := 10.0  # structural
const SHORT_GAP := 5.0  # structural

var window: Window = null
var _of: Control = null
var _text: String = ""
var _since: int = 0


func close() -> void:
	if is_instance_valid(window):
		window.queue_free()
	window = null
	_of = null


## Called every frame with the focused control.
func follow(c: Control, on: bool) -> void:
	var text: String = text_of(c)
	if c != _of or text != _text:
		var refresh: bool = c == _of and window != null
		close()
		_of = c
		_text = text
		_since = Time.get_ticks_msec() - (DELAY_MS if refresh else 0)
	if not on or text == "":
		return
	if window == null and Time.get_ticks_msec() - _since >= DELAY_MS:
		_open(c)
	if window != null:
		_place(c)


## The control's own text, then the one of the card it is in (a mission's dangers).
static func text_of(c: Control) -> String:
	var out: PackedStringArray = PackedStringArray()
	# (A tooltip that only repeats the caption, there for when it is cut, says nothing here.)
	if c.tooltip_text.strip_edges() != "" and c.tooltip_text != str(c.get("text")):
		out.append(c.tooltip_text)
	var up: Node = c.get_parent()
	while up is Container:
		if up is PanelContainer and up.tooltip_text.strip_edges() != "":
			out.append(up.tooltip_text)
			break
		up = up.get_parent()
	if c.has_method("pad_hint") and c.pad_hint() != "":
		out.append(c.pad_hint())
	return "\n".join(out)


func _open(c: Control) -> void:
	var card: Control = null
	if c.has_method("_make_custom_tooltip") and c.tooltip_text.strip_edges() != "":
		card = c._make_custom_tooltip(c.tooltip_text)
		if card != null and Gamepad.active and c.has_method("pad_hint") and c.pad_hint() != "":
			var col: Node = card.get_child(0)
			col.add_child(C.label(c.pad_hint(), 12, C.HINT))
	if card == null:
		card = C.from_text(_text)
	for l in card.find_children("*", "Label", true, false):
		l.text = for_pad(l.text) if Gamepad.active else l.text
		l.visible = l.text != ""
	window = Window.new()
	window.name = "FocusCard"
	window.unfocusable = true
	window.borderless = true
	window.transparent = true
	window.transparent_bg = true
	window.mouse_passthrough = true
	window.wrap_controls = true
	window.visible = false
	window.set_meta("audit_overlay", true)
	window.add_child(card)
	c.get_window().add_child(window)
	window.size = Vector2i(card.get_combined_minimum_size().ceil())
	_place(c)
	window.show()


## "Clic para comprar." is for the mouse: with the pad it is A. Dragging and the keys are not for it.
static func for_pad(text: String) -> String:
	var click: String = I18n.t("Clic ")
	var out: PackedStringArray = PackedStringArray()
	for line in text.split("\n"):
		if line.begins_with(I18n.t("Arrastra")) or line.begins_with(I18n.t("Arrástra")):
			continue
		if line.begins_with(click):
			line = "A " + line.substr(click.length())
		out.append(line.replace(". " + click, ". A ").replace(" (Esc)", ""))
	return "\n".join(out)


## The control's place on the whole screen (a dialog's controls count from the dialog).
static func screen_rect(c: Control) -> Rect2:
	var r: Rect2 = c.get_global_rect()
	var w: Window = c.get_window()
	if w != null and w != c.get_tree().root:
		r.position += Vector2(w.position)
	return r


## Beside the control: right, left, under or over it, wherever the card fits. Low on the screen it goes
## over the control, so the row the player is walking along (the actions, the alforja) stays in sight.
func _place(c: Control) -> void:
	if window == null:
		return
	var card: Control = window.get_child(0)
	var want: Vector2 = card.get_combined_minimum_size().ceil()
	if Vector2(window.size) != want:
		window.size = Vector2i(want)
	var area: Rect2 = c.get_tree().root.get_visible_rect()
	var r: Rect2 = screen_rect(c)
	var top: float = clampf(r.position.y, 4.0, maxf(4.0, area.size.y - want.y - 4.0))
	var left: float = clampf(r.position.x, 4.0, maxf(4.0, area.size.x - want.x - 4.0))
	# The short card of a fight (P8-30) goes under its button: over the log, never over the fighters.
	if "details" in c and c.details != null and not c.details.shows_full() and r.end.y + SHORT_GAP + want.y <= area.size.y - 4.0:
		window.position = Vector2i(Vector2(left, r.end.y + SHORT_GAP).round())
		return
	var at := Vector2(r.end.x + GAP, top)
	if r.position.y > area.size.y * 0.55 and r.position.y - GAP - want.y >= 4.0:
		window.position = Vector2i(Vector2(left, r.position.y - GAP - want.y).round())
		return
	if at.x + want.x > area.size.x - 4.0:
		at.x = r.position.x - GAP - want.x
	if at.x < 4.0 or r.size.x > area.size.x * 0.4:
		at = Vector2(left, r.end.y + GAP)
		if at.y + want.y > area.size.y - 4.0:
			at.y = r.position.y - GAP - want.y
		if at.y < 4.0:
			at.y = top
	window.position = Vector2i(at.round())
