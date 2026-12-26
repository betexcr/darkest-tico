extends RefCounted

## Shared look of every tooltip in the game: an opaque dark card with a warm border, a
## gold title, a thin rule and wrapped body text.
##
## - Plain `tooltip_text` tooltips are restyled automatically by the `TooltipStyler`
##   autoload, which calls `from_text`. Write them as "Title\nbody…" or "Title — body".
## - Controls that build their own tooltip (`_make_custom_tooltip`) call `clear_frame(self)`
##   once and return `text_card(...)` or `scripts/ui/item_tooltip.gd`'s card.
##
## No autoloads are used here, so any script may preload this file.

const WIDTH := 300.0
## Width inside the card's border and padding. Wrapped labels get an explicit width:
## Godot sizes the tooltip popup before layout, when an autowrap label still reports the
## height of its narrowest form, which would leave a tall empty card.
const INNER := WIDTH - 24.0
## Lines up to this many characters are not wrapped (short tooltips stay compact).
const WRAP_CHARS := 42
const BG := Color(0.075, 0.058, 0.048, 1.0)
const BORDER := Color(0.72, 0.56, 0.3, 1.0)
const GOLD := Color(0.96, 0.84, 0.56)
const TEXT := Color(0.93, 0.9, 0.84)
const MUTED := Color(0.66, 0.61, 0.54)
const GOOD := Color(0.62, 0.86, 0.52)
const BAD := Color(0.93, 0.47, 0.4)
const HINT := Color(0.75, 0.8, 0.9)
## Body lines that start like this are instructions and get the hint colour.
const HINT_PREFIXES := ["Clic ", "Arrastra", "Arrástra", "Esc "]  # i18n
## "Tamaño del texto" (P7-01): every card label's font size is multiplied by this. The
## Settings autoload sets it; cards built before a change keep their old size until rebuilt.
static var text_scale: float = 1.0


## Godot draws its own see-through frame (TooltipPanel) around a custom tooltip; blank it
## for `control` so only the opaque card shows.
static func clear_frame(control: Control) -> void:
	var th := Theme.new()
	th.set_stylebox("panel", "TooltipPanel", StyleBoxEmpty.new())
	control.theme = th


## Empty card: a PanelContainer with a VBoxContainer inside (returned as [card, column]).
static func new_card(wide: bool = true) -> Array:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", card_box() if wide else card_box(8))
	if wide:
		card.custom_minimum_size = Vector2(WIDTH, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	return [card, col]


## Card for a plain tooltip string.
##   "Title\nline\nline"  -> title, rule, body lines
##   "Title — body"       -> title, rule, body
##   "Just a sentence."   -> body only
static func from_text(text: String) -> Control:
	var lines: PackedStringArray = text.strip_edges().split("\n", false)
	var title: String = ""
	if lines.size() > 1:
		title = lines[0]
		lines.remove_at(0)
	elif lines.size() == 1 and lines[0].contains(" — "):
		var cut: int = lines[0].find(" — ")
		title = lines[0].substr(0, cut)
		var rest: String = lines[0].substr(cut + 3)
		lines[0] = rest.substr(0, 1).to_upper() + rest.substr(1)
	return text_card(title, lines)


## Generic card: optional gold `title`, body `lines`, `bullets` (one effect per row) and
## a `hint` at the bottom. Short content keeps its natural width; long content wraps.
## `good` = the bullets that are good news whatever `is_bad_line` says.
static func text_card(title: String, lines: Array, bullets: Array = [], hint: String = "", good: Array = []) -> Control:
	var longest: int = title.length() + 4
	for l in lines:
		longest = maxi(longest, str(l).length())
	for b in bullets:
		longest = maxi(longest, str(b).length() + 3)
	longest = maxi(longest, hint.length())
	var wide: bool = longest > WRAP_CHARS
	var made: Array = new_card(wide)
	var col: VBoxContainer = made[1]
	col.add_theme_constant_override("separation", 5)
	var inner: float = INNER if wide else 0.0
	if title != "":
		col.add_child(title_label(title, 15, inner))
		if not lines.is_empty() or not bullets.is_empty() or hint != "":
			col.add_child(rule())
	for l in lines:
		var s: String = str(l)
		var is_hint: bool = HINT_PREFIXES.any(func(p): return s.begins_with(I18n.t(p)))
		col.add_child(label(s, 12 if is_hint else 13, HINT if is_hint else TEXT, wide, inner))
	if not bullets.is_empty():
		col.add_child(bullet_list(bullets, wide, good))
	if hint != "":
		col.add_child(label(hint, 12, HINT, wide, inner))
	return made[0]


## The smallest card (P8-30, a fight's action bar): the name, one or two short lines and, in gold,
## `call_out` ("¡Combo listo!").
static func brief_card(title: String, lines: Array, call_out: String = "") -> Control:
	var made: Array = new_card(false)
	var col: VBoxContainer = made[1]
	(made[0] as PanelContainer).add_theme_stylebox_override("panel", card_box(5))
	col.add_theme_constant_override("separation", 1)
	col.add_child(title_label(title, 13, 0.0))
	if call_out != "":
		col.add_child(label(call_out, 12, GOLD, false))
	for l in lines:
		col.add_child(label(str(l), 12, TEXT, false))
	return made[0]


## Whether a bullet line is bad news: a negative number ("-5 precisión", "daño -10%"),
## except for stress taken, where more is worse ("+5 % estrés recibido").
static func is_bad_line(s: String) -> bool:
	var t: String = s.strip_edges()
	# "no va a la Iglesia Vieja": a refusal (quirks) is a drawback too.
	# So is what settling an account costs, and what is still missing (P10).
	if ["no ", "Le cuesta ", "Cuesta: ", "Falta: "].any(func(p): return t.begins_with(I18n.t(p))):  # i18n
		return true
	# A curse, a weakness or a lower resistance ("Resist. estrés % -15") is bad news too.
	if t.begins_with(I18n.t("Maldito")) or t.begins_with(I18n.t("Maldición")) or t.begins_with(I18n.t("Débil a")):
		return true
	var negative: bool = t.begins_with("-") or t.contains(" -")
	if negative and t.begins_with(I18n.t("Resist.")):
		return true
	if t.contains(I18n.t("estrés recibido")):
		return not negative
	# Less stress is good ("-50 estrés a todos").
	if negative and t.contains(I18n.t("estrés")):
		return false
	return negative


## One row per entry with a small diamond; bad entries (is_bad_line) are red.
static func bullet_list(entries: Array, wrap: bool = true, good: Array = []) -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	for s in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var negative: bool = is_bad_line(str(s)) and not good.has(s)
		# P7-10: a bad line has a down triangle, not only a red diamond (colour-blind safe).
		row.add_child(label(MARK_BAD if negative else "◆", 9, BAD if negative else GOOD, false))
		var l := label(str(s), 14, BAD if negative else TEXT, wrap, INNER - 20.0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		list.add_child(row)
	return list


static func title_label(text: String, size: int, width: float = INNER) -> Label:
	var l := label(text, size, GOLD, width > 0.0, width)
	var bold := FontVariation.new()
	bold.variation_embolden = 0.7
	l.add_theme_font_override("font", bold)
	return l


## A font size after the "Tamaño del texto" setting.
static func scaled(size: int) -> int:
	return maxi(1, roundi(size * text_scale))


## Theme keys a control may override a font size under (Label/Button, RichTextLabel, Window).
const FONT_SIZE_KEYS := ["font_size", "normal_font_size", "bold_font_size", "italics_font_size",
	"bold_italics_font_size", "mono_font_size", "title_font_size"]


## P7-04: the one way to give a control its own font size. `base` is the size at text size
## "Normal"; the control keeps it (meta "font_base"), so `rescale_fonts` can redo the size
## when "Tamaño del texto" changes, and tools/ui_audit.gd can tell it follows the setting.
static func set_font_size(c: Control, base: int, key: String = "font_size") -> void:
	var bases: Dictionary = c.get_meta("font_base", {})
	bases[key] = base
	c.set_meta("font_base", bases)
	c.add_theme_font_size_override(key, scaled(base))


## Re-applies every font size override under `node` at the current text size. Overrides set
## in a scene file (`theme_override_font_sizes/…` in a .tscn) are taken as their base the
## first time, so a screen calls this once in `_ready`; the Settings autoload calls it on the
## whole tree when the text size changes, which resizes cards that are already open.
static func rescale_fonts(node: Node) -> void:
	var c := node as Control
	if c != null:
		var bases: Dictionary = c.get_meta("font_base", {})
		if c.has_meta("font_fit"):
			var fit: Array = c.get_meta("font_fit")
			fit_font_size(c, int(fit[0]), int(fit[1]))
		for k in FONT_SIZE_KEYS:
			if c.has_meta("font_fit") and k == "font_size":
				continue
			if bases.has(k):
				c.add_theme_font_size_override(k, scaled(int(bases[k])))
			elif c.has_theme_font_size_override(k):
				set_font_size(c, c.get_theme_font_size(k), k)
	for ch in node.get_children(true):
		rescale_fonts(ch)


## A caption that must stay inside a small fixed box (a name under a fighter, an empty
## equipment slot): `base` at the current text size, shrunk a point at a time down to
## `smallest` until the text fits. The control remembers both (meta "font_fit"), so a text
## size change or new text refits it; call it again after changing the text.
static func fit_font_size(c: Control, base: int, smallest: int) -> void:
	c.set_meta("font_fit", [base, smallest])
	var text: String = str(c.get("text")) if c.get("text") != null else ""
	var room: float = c.size.x if c.size.x > 0.0 else c.custom_minimum_size.x
	var sb: StyleBox = c.get_theme_stylebox("normal")
	if sb != null:
		room -= sb.get_minimum_size().x
	var font: Font = c.get_theme_font("font")
	var fs: int = scaled(base)
	while fs > smallest and font != null and room > 0.0 and _widest_line(font, text, fs) > room:
		fs -= 1
	c.add_theme_font_size_override("font_size", fs)


static func _widest_line(font: Font, text: String, fs: int) -> float:
	var w: float = 0.0
	for line in text.split("\n"):
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	return w


static func label(text: String, size: int, color: Color, wrap: bool = true, width: float = INNER) -> Label:
	var l := Label.new()
	l.text = text
	set_font_size(l, size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(width, 0)
	return l


## Small rounded tag ("BUENO", "Resolución 2"): `color` is the tag's hue. `mark` (P7-10,
## colour-blind safe) goes in front of the text: MARK_GOOD / MARK_BAD where only the hue
## would tell good news from bad (quirks, buffs and curses).
static func chip(text: String, color: Color, size: int = 10, mark: String = "") -> Control:
	var c := PanelContainer.new()
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box := flat(chip_fill(color), color, 1, 8, 0)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	c.add_theme_stylebox_override("panel", box)
	c.add_child(label((mark + " " if mark != "" else "") + text.to_upper(), size, chip_text_color(color), false))
	return c


## A chip's fill and text for its hue (tests/test_contrast.gd checks every hue in use).
static func chip_fill(color: Color) -> Color:
	return color.darkened(0.55)


static func chip_text_color(color: Color) -> Color:
	return color.lightened(0.55)


## P7-10: shapes that say good or bad news without the colour (a triangle up or down).
const MARK_GOOD := "▲"
const MARK_BAD := "▼"


static func tone_mark(good: bool) -> String:
	return MARK_GOOD if good else MARK_BAD


## Framed square picture (portrait, item icon); empty frame if the file doesn't exist.
static func picture(path: String, side: float = 52.0) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", flat(Color(0.14, 0.11, 0.09), BORDER.darkened(0.3), 1, 4, 3))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tex := TextureRect.new()
	tex.texture = GameState.load_texture(path)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.custom_minimum_size = Vector2(side, side)
	small_picture(tex)
	frame.add_child(tex)
	return frame


## P7-10: a picture drawn far below its size (a 512 px portrait at 44-69 px) is sampled from its
## mipmaps, so it doesn't shimmer; the portraits and item icons are imported with mipmaps
## (data/perf_budget.json textures). Harmless on a picture without them (plain linear).
static func small_picture(c: CanvasItem) -> void:
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Wide framed picture (town-event art): `size` is the picture area; `hue` tints the frame.
## Empty dark frame if the file doesn't exist.
static func banner(path: String, size: Vector2, hue: Color = BORDER) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", flat(Color(0.05, 0.04, 0.035), hue.lerp(BORDER, 0.5), 2, 4, 3))
	var tex := TextureRect.new()
	tex.name = "Picture"
	if ResourceLoader.exists(path):
		tex.texture = load(path) as Texture2D
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.custom_minimum_size = size - Vector2(6, 6)
	frame.add_child(tex)
	return frame


## Section heading inside a card: small gold capitals.
static func section(text: String) -> Label:
	var l := label(text.to_upper(), 11, Color(GOLD, 0.85), false)
	return l


static func rule() -> Control:
	var r := ColorRect.new()
	r.color = Color(BORDER, 0.35)
	r.custom_minimum_size = Vector2(0, 1)
	return r


static func flat(bg: Color, border: Color, width: int, radius: int, margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


static func card_box(margin: int = 12) -> StyleBoxFlat:
	var sb := flat(BG, BORDER, 2, 6, margin)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	return sb
