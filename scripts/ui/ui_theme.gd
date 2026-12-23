extends RefCounted

## One theme for the whole game in the item-card palette (P4-15, owner 2026-11-17: menus in
## the style of the item tooltips). Built in code from `tooltip_card.gd`'s colours so the
## cards, buttons and dialogs never drift apart. The TooltipStyler autoload sets it on the
## root window; every screen, dialog and dropdown inherits it.
##
## Covers: Button (and toggle/OptionButton/MenuButton through it), CheckBox, dialogs
## (Window frame and title, AcceptDialog panel), PopupMenu (dropdown lists), scroll bars.
## Scene-level overrides (the hub columns, the expedition cards) still win.

const C := preload("res://scripts/ui/tooltip_card.gd")

## Button fills: warm dark wood, a touch lighter on hover.
const FILL := Color(0.13, 0.1, 0.08, 0.96)
const FILL_HOVER := Color(0.2, 0.15, 0.11, 0.98)
const FILL_PRESSED := Color(0.27, 0.19, 0.11, 1.0)
const FILL_DISABLED := Color(0.09, 0.075, 0.065, 0.85)
const EDGE := Color(0.45, 0.35, 0.2, 1.0)
## P7-10: the keyboard focus ring, a bright 3 px border just outside the control (WCAG 3:1
## on the card and the buttons, tests/test_contrast.gd). Godot shows it only for keyboard focus.
const FOCUS := Color(1.0, 0.9, 0.55, 1.0)
const FOCUS_WIDTH := 3
## Godot's own default font size; "Tamaño del texto" scales it.
const DEFAULT_FONT_SIZE := 16
## P8-11: ₡, ✔, ⚠, the arrows… Godot's default font lacks them and would borrow each system's own.
## A new symbol goes in tools/build_symbol_font.py (tests/test_symbol_font.gd says which).
const SYMBOL_FONT := preload("res://assets/fonts/tico_symbols.ttf")
const EDGE_DISABLED := Color(0.28, 0.23, 0.17, 0.8)


## Puts the symbol font behind the default one, for every text: themes, bold card titles
## (a FontVariation of it) and code that draws with the default font.
static func add_symbols() -> void:
	var font: Font = ThemeDB.fallback_font
	if not font.fallbacks.has(SYMBOL_FONT):
		var list: Array[Font] = font.fallbacks
		list.append(SYMBOL_FONT)
		font.fallbacks = list


## `text_scale`: the "Tamaño del texto" setting (P7-01); it scales the default font size,
## which every control without its own size override uses.
static func build(text_scale: float = 1.0) -> Theme:
	var t := Theme.new()
	t.default_font_size = maxi(8, roundi(DEFAULT_FONT_SIZE * text_scale))
	_buttons(t, "Button")
	_buttons(t, "OptionButton")
	_buttons(t, "MenuButton")
	_check(t, "CheckBox")
	_check(t, "CheckButton")
	_dialogs(t, text_scale)
	_popup_menu(t)
	_scroll(t, "VScrollBar")
	_scroll(t, "HScrollBar")
	for type in ["HSlider", "LineEdit", "SpinBox", "ItemList", "TabBar", "TabContainer"]:
		t.set_stylebox("focus", type, focus_box())
	return t


## The focus ring (P7-10): no fill, a FOCUS border drawn a little outside the control.
static func focus_box(radius: int = 4) -> StyleBoxFlat:
	var sb := C.flat(Color(0, 0, 0, 0), FOCUS, FOCUS_WIDTH, radius, 0)
	sb.draw_center = false
	sb.set_expand_margin_all(3)
	return sb


static func button_box(fill: Color, edge: Color, width: int = 1) -> StyleBoxFlat:
	var sb := C.flat(fill, edge, width, 4, 0)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func _buttons(t: Theme, type: String) -> void:
	t.set_stylebox("normal", type, button_box(FILL, EDGE))
	t.set_stylebox("hover", type, button_box(FILL_HOVER, C.GOLD))
	t.set_stylebox("pressed", type, button_box(FILL_PRESSED, C.GOLD, 2))
	t.set_stylebox("hover_pressed", type, button_box(FILL_PRESSED, C.GOLD, 2))
	t.set_stylebox("disabled", type, button_box(FILL_DISABLED, EDGE_DISABLED))
	t.set_stylebox("focus", type, focus_box())
	t.set_color("font_color", type, C.TEXT)
	t.set_color("font_hover_color", type, C.GOLD)
	t.set_color("font_pressed_color", type, C.GOLD)
	t.set_color("font_hover_pressed_color", type, C.GOLD)
	t.set_color("font_focus_color", type, C.TEXT)
	t.set_color("font_disabled_color", type, Color(C.MUTED, 0.7))
	t.set_color("icon_normal_color", type, Color.WHITE)
	t.set_color("icon_disabled_color", type, Color(1, 1, 1, 0.45))


static func _check(t: Theme, type: String) -> void:
	for s in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		t.set_stylebox(s, type, StyleBoxEmpty.new())
	# P7-10: a check box had no focus look at all.
	t.set_stylebox("focus", type, focus_box())
	t.set_color("font_color", type, C.TEXT)
	t.set_color("font_hover_color", type, C.GOLD)
	t.set_color("font_pressed_color", type, C.GOLD)
	t.set_color("font_hover_pressed_color", type, C.GOLD)
	t.set_color("font_disabled_color", type, Color(C.MUTED, 0.6))
	# Godot's empty box is near-black and vanished on the dark cards (P7-01 screenshots).
	if type == "CheckBox":
		t.set_icon("unchecked", type, _box_icon(EDGE.lightened(0.25)))
		t.set_icon("unchecked_disabled", type, _box_icon(EDGE_DISABLED))


## An empty check box: a 16 px square with a warm border on the button fill.
static func _box_icon(edge: Color) -> ImageTexture:
	var n: int = 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(1, n - 1):
		for x in range(1, n - 1):
			var rim: bool = x <= 2 or y <= 2 or x >= n - 3 or y >= n - 3
			img.set_pixel(x, y, edge if rim else FILL)
	return ImageTexture.create_from_image(img)


## Dialogs: the card itself (opaque, warm border) with a gold title bar.
static func _dialogs(t: Theme, text_scale: float = 1.0) -> void:
	var frame := C.flat(C.BG, C.BORDER, 2, 6, 0)
	frame.expand_margin_left = 10
	frame.expand_margin_right = 10
	frame.expand_margin_bottom = 10
	frame.expand_margin_top = 34
	frame.shadow_color = Color(0, 0, 0, 0.55)
	frame.shadow_size = 14
	t.set_stylebox("embedded_border", "Window", frame)
	t.set_stylebox("embedded_unfocused_border", "Window", frame)
	t.set_color("title_color", "Window", C.GOLD)
	t.set_constant("title_height", "Window", 32)
	t.set_font_size("title_font_size", "Window", maxi(8, roundi(16 * text_scale)))
	t.set_color("title_outline_modulate", "Window", Color(0, 0, 0, 0.6))
	var panel := C.flat(C.BG, Color(0, 0, 0, 0), 0, 0, 0)
	panel.content_margin_left = 12
	panel.content_margin_right = 12
	panel.content_margin_top = 8
	panel.content_margin_bottom = 8
	for type in ["AcceptDialog", "ConfirmationDialog"]:
		t.set_stylebox("panel", type, panel)
		t.set_constant("buttons_separation", type, 10)
	t.set_color("font_color", "Label", C.TEXT)


static func _popup_menu(t: Theme) -> void:
	t.set_stylebox("panel", "PopupMenu", C.card_box(6))
	var hover := C.flat(FILL_HOVER, C.GOLD, 1, 3, 0)
	t.set_stylebox("hover", "PopupMenu", hover)
	t.set_color("font_color", "PopupMenu", C.TEXT)
	t.set_color("font_hover_color", "PopupMenu", C.GOLD)
	t.set_color("font_disabled_color", "PopupMenu", Color(C.MUTED, 0.6))
	t.set_color("font_separator_color", "PopupMenu", C.MUTED)


## Scroll bars are SCROLL_WIDTH px thick: a stylebox with no content margin draws a bar
## with no width, so lists scrolled with the wheel but showed no bar (owner 2026-11-19).
const SCROLL_WIDTH := 10.0


static func _scroll(t: Theme, type: String) -> void:
	var track := C.flat(Color(0.06, 0.05, 0.04, 0.85), Color(0, 0, 0, 0), 0, 4, 0)
	t.set_stylebox("scroll", type, _thick(track))
	t.set_stylebox("scroll_focus", type, _thick(track))
	t.set_stylebox("grabber", type, _thick(C.flat(Color(EDGE, 0.9), Color(0, 0, 0, 0), 0, 4, 0)))
	t.set_stylebox("grabber_highlight", type, _thick(C.flat(C.BORDER, Color(0, 0, 0, 0), 0, 4, 0)))
	t.set_stylebox("grabber_pressed", type, _thick(C.flat(C.GOLD, Color(0, 0, 0, 0), 0, 4, 0)))


static func _thick(sb: StyleBoxFlat) -> StyleBoxFlat:
	sb.set_content_margin_all(SCROLL_WIDTH / 2.0)
	return sb
