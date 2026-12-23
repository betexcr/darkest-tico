extends RefCounted

## Readability checks for one screen's visible Control tree (P7-04). Used by
## tools/ui_audit.gd (every screen, written to a report) and tests/test_ui_audit.gd (a few
## key screens, fails on new findings). No autoloads are named here, so a `-s` script may
## load() it.
##   var lib = load("res://tools/ui_audit_lib.gd")
##   var found: Array = lib.audit(root, "hub")   # [{kind, screen, path, detail}]
## Meta "audit_card" on a hover card built outside its tooltip skips the tooltip check inside it.
## Kinds:
##   "tooltip"  an icon, picture button, icon-only / symbol button or a short number-only
##              label that the player can hover but that explains nothing (no tooltip_text,
##              no `_make_custom_tooltip`, on itself or on the control the mouse reaches).
##   "clipped"  a Label/Button whose text is cut (clip_text or an ellipsis) or that runs out
##              of its window / clipping parent.
##   "font"     a font size override that does not follow "Tamaño del texto" (not set with
##              TooltipCard.set_font_size / adopted by rescale_fonts).
## A control (or any of its parents) with meta "audit_ok" set to a reason is skipped; the
## reason is what the report shows as the justification (kind "ok" in the result).

## Pictures bigger than this (either side) are illustrations (portraits, backgrounds, the
## town), not icons that need a tooltip.
const ICON_MAX := 96.0
## A number-only label at most this long is "a number" (3/4, 12, ×2, 45%).
const NUMBER_MAX_LEN := 9
const FONT_KEYS := ["font_size", "normal_font_size", "bold_font_size", "italics_font_size",
	"bold_italics_font_size", "mono_font_size", "title_font_size"]

static var _num_re: RegEx = null


static func audit(root: Node, screen: String) -> Array:
	var out: Array = []
	_order = {}
	_covers = []
	_index(root)
	_walk(root, screen, out, true)
	return out


## Draw order (tree order) of every visible node, and the opaque panels that can hide what
## was drawn before them (meta "audit_overlay" marks a panel that covers the stage on
## purpose, like the enemy info card).
static var _order: Dictionary = {}
static var _covers: Array = []


static func _index(n: Node) -> void:
	if n is Window and (not (n as Window).visible or (n as Window).theme_type_variation == &"TooltipPanel" or n.name == "FocusCard"):
		return
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	_order[n] = _order.size()
	if (n is PanelContainer or n is Panel) and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP \
			and not n.has_meta("audit_overlay") and (n as Control).size.x > 0.0:
		_covers.append(n)
	for ch in n.get_children():
		_index(ch)


static func _walk(n: Node, screen: String, out: Array, shown: bool) -> void:
	if n is Window:
		var w := n as Window
		# The tooltip popup itself is not a screen.
		if w.theme_type_variation == &"TooltipPanel" or w.name == "FocusCard":
			return
		if not w.visible:
			return
		_check_window(w, screen, out)
	elif n is CanvasLayer:
		if not (n as CanvasLayer).visible:
			return
	elif n is CanvasItem:
		if not (n as CanvasItem).visible:
			return
	if n.has_meta("audit_ok"):
		_add(out, "ok", screen, n, str(n.get_meta("audit_ok")))
		return
	# A hover card (meta "audit_card") is a tooltip itself: the mouse never reaches inside it.
	var tips: bool = shown and not n.has_meta("audit_card")
	if n is Control:
		_check(n as Control, screen, out, tips)
	for ch in n.get_children():
		_walk(ch, screen, out, tips)


static func _add(out: Array, kind: String, screen: String, c: Node, detail: String) -> void:
	out.append({"kind": kind, "screen": screen, "path": short_path(c), "detail": detail})


## A readable path: the last few names, with Godot's "@Label@123" names shortened to the type.
static func short_path(c: Node) -> String:
	var parts: Array = []
	var n: Node = c
	while n != null and parts.size() < 5:
		if n is Window and n.get_parent() == null:
			break
		var nm: String = str(n.name)
		if nm.begins_with("@"):
			nm = n.get_class()
		parts.push_front(nm)
		if n is Window:
			break
		n = n.get_parent()
	return "/".join(parts)


static func _check_window(w: Window, screen: String, out: Array) -> void:
	if w.get_parent() == null:
		return
	var host := w.get_parent().get_viewport()
	if host == null:
		return
	var screen_rect: Rect2 = host.get_visible_rect()
	var r := Rect2(Vector2(w.position), Vector2(w.size))
	if r.size.x > screen_rect.size.x + 1.0 or r.size.y > screen_rect.size.y + 1.0:
		_add(out, "clipped", screen, w, "dialog %dx%d is bigger than the screen" % [r.size.x, r.size.y])


static func _check(c: Control, screen: String, out: Array, tips: bool = true) -> void:
	if c.size.x <= 0.0 or c.size.y <= 0.0:
		return
	_check_font(c, screen, out)
	if tips:
		_check_tooltip(c, screen, out)
	_check_clip(c, screen, out)
	_check_hidden(c, screen, out)


## (b) A label or button drawn under a panel that comes later in the tree (a growing bottom
## bar over the stage, the roster column over the banner).
static func _check_hidden(c: Control, screen: String, out: Array) -> void:
	var text: String = ""
	if c is Label:
		text = (c as Label).text
	elif c is Button:
		text = (c as Button).text if (c as Button).text != "" else "(icon)"
	else:
		return
	if text.strip_edges() == "" or not _order.has(c):
		return
	var r: Rect2 = c.get_global_rect()
	var mid: Vector2 = r.get_center()
	var vp := c.get_viewport()
	for p in _covers:
		if int(_order[p]) <= int(_order[c]) or p.get_viewport() != vp or p.is_ancestor_of(c) or c.is_ancestor_of(p):
			continue
		if _shown_rect(p as Control).has_point(mid):
			_add(out, "clipped", screen, c, "\"%s\" is hidden under %s" % [_snip(text), short_path(p)])
			return


# --- (c) font sizes --------------------------------------------------------------------

static func _check_font(c: Control, screen: String, out: Array) -> void:
	var bases: Dictionary = c.get_meta("font_base", {})
	for k in FONT_KEYS:
		if k == "font_size" and c.has_meta("font_fit"):
			continue
		if c.has_theme_font_size_override(k) and not bases.has(k):
			_add(out, "font", screen, c, "%s = %d set directly (does not follow Tamaño del texto)" % [k, c.get_theme_font_size(k)])


# --- (a) tooltips ----------------------------------------------------------------------

static func _is_number(text: String) -> bool:
	var t := text.strip_edges()
	return t != "" and t.length() <= NUMBER_MAX_LEN and _has_digit(t) and _number_re().search(t) != null


static func _has_digit(t: String) -> bool:
	for ch in t:
		if ch >= "0" and ch <= "9":
			return true
	return false


## What kind of "needs a tooltip" control this is, or "" for none.
static func _icon_kind(c: Control) -> String:
	if c is TextureButton:
		return "picture button"
	if c is TextureRect:
		var tr := c as TextureRect
		if tr.texture == null or c.size.x > ICON_MAX or c.size.y > ICON_MAX:
			return ""
		return "icon"
	if c is Button and not (c is OptionButton) and not (c is CheckBox) and not (c is CheckButton):
		var b := c as Button
		var t := b.text.strip_edges()
		if t == "" and b.icon != null:
			return "icon-only button"
		if t != "" and t.length() <= 2 and not _has_letter(t):
			return "symbol button (%s)" % t
		if _is_number(t):
			return "number button (%s)" % t
		return ""
	if c is Label:
		var t := (c as Label).text.strip_edges()
		if _is_number(t):
			return "number label (%s)" % t
	return ""


static func _number_re() -> RegEx:
	if _num_re == null:
		_num_re = RegEx.new()
		_num_re.compile("^[\\s\\d.,:/%+\\-−×x#()]+$")
	return _num_re


static func _has_letter(t: String) -> bool:
	return t.to_lower() != t.to_upper()


static func _has_tip(c: Control) -> bool:
	if c.tooltip_text.strip_edges() != "":
		return true
	# Cards built in code (_make_custom_tooltip) or a tooltip that depends on where the mouse is.
	return c.get_script() != null and (c.has_method("_make_custom_tooltip") or c.has_method("_get_tooltip"))


## Whether hovering `c` shows a tooltip: the control the mouse reaches (the first one up the
## tree that does not ignore the mouse) or one of its pass-through parents has one.
static func covered(c: Control) -> bool:
	var n: Node = c
	while n != null and n is Control:
		var k := n as Control
		if k.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			if _has_tip(k):
				return true
			if k.mouse_filter == Control.MOUSE_FILTER_STOP:
				return false
		n = n.get_parent()
	return false


static func _check_tooltip(c: Control, screen: String, out: Array) -> void:
	var kind := _icon_kind(c)
	if kind == "":
		return
	if covered(c):
		return
	_add(out, "tooltip", screen, c, kind)


# --- (b) clipped text ------------------------------------------------------------------

static func _text_width(c: Control, text: String) -> float:
	var font: Font = c.get_theme_font("font")
	var fs: int = c.get_theme_font_size("font_size")
	if font == null:
		return 0.0
	var w: float = 0.0
	for line in text.split("\n"):
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	return w


## The rect `c` is drawn inside: the nearest parent that clips its contents (not a scroll
## container, whose content may be larger on purpose), else its window.
static func _clip_rect(c: Control) -> Variant:
	var p: Node = c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return null
		if p is Control and (p as Control).clip_contents:
			return (p as Control).get_global_rect()
		if p is Window:
			return Rect2(Vector2.ZERO, Vector2((p as Window).size))
		p = p.get_parent()
	return c.get_viewport_rect()


static func _check_clip(c: Control, screen: String, out: Array) -> void:
	var text: String = ""
	var cut: bool = false
	var avail: float = c.size.x
	if c is Label:
		var l := c as Label
		text = l.text
		if l.autowrap_mode != TextServer.AUTOWRAP_OFF or text.strip_edges() == "" or l.visible_characters >= 0:
			return
		cut = l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
		var sb: StyleBox = l.get_theme_stylebox("normal")
		if sb != null:
			avail -= sb.get_minimum_size().x
	elif c is Button and not (c is OptionButton):
		var b := c as Button
		text = b.text
		if text.strip_edges() == "" or b.autowrap_mode != TextServer.AUTOWRAP_OFF:
			return
		cut = b.clip_text or b.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
		var sb: StyleBox = b.get_theme_stylebox("normal")
		if sb != null:
			avail -= sb.get_minimum_size().x
		if b.icon != null:
			if b.expand_icon:
				return  # icon tiles with a fallback caption; the card names the item
			avail -= b.icon.get_width() + b.get_theme_constant("h_separation")
	else:
		return
	var tw: float = _text_width(c, text)
	if cut and tw > avail + 1.0:
		_add(out, "clipped", screen, c, "text cut: \"%s\" needs %d px, has %d" % [_snip(text), tw, avail])
		return
	var clip = _clip_rect(c)
	if clip == null:
		return
	var r: Rect2 = c.get_global_rect()
	var cr: Rect2 = clip
	if r.position.x < cr.position.x - 2.0 or r.end.x > cr.end.x + 2.0 or r.end.y > cr.end.y + 2.0:
		_add(out, "clipped", screen, c, "\"%s\" runs out of its box (%s outside %s)" % [_snip(text), _r(r), _r(cr)])


## The part of `c` that is on screen: its rect cut by every parent that clips (scroll
## containers included).
static func _shown_rect(c: Control) -> Rect2:
	var r: Rect2 = c.get_global_rect()
	var p: Node = c.get_parent()
	while p != null and not (p is Window):
		if p is ScrollContainer or (p is Control and (p as Control).clip_contents):
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r


static func _snip(t: String) -> String:
	var s := t.replace("\n", " / ")
	return s if s.length() <= 40 else s.substr(0, 38) + "…"


static func _r(r: Rect2) -> String:
	return "%d,%d %dx%d" % [r.position.x, r.position.y, r.size.x, r.size.y]
