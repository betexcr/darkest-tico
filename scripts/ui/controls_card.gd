extends RefCounted

## "Controles" (P9-81): what every gamepad button and key does, from scripts/ui/controls.gd. Opened from
## Ajustes; the gamepad comes first when it is what the player holds.

const C := preload("res://scripts/ui/tooltip_card.gd")
const ControlsScript := preload("res://scripts/ui/controls.gd")
const GlyphScript := preload("res://scripts/ui/pad_glyph.gd")

const WIDTH := 600.0
const HEIGHT := 480.0


static func open(over: Node) -> AcceptDialog:
	var S = load("res://scripts/ui/settings_card.gd")
	var made: Array = S.card_dialog(I18n.t("Controles"), WIDTH)
	made[0].name = "ControlsCard"
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	made[1].add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scroll.add_child(col)
	for part in ([_pad, _keys] if Gamepad.active else [_keys, _pad]):
		part.call(col)
	over.add_child(made[0])
	S.popup(made[0])
	return made[0]


static func _pad(col: VBoxContainer) -> void:
	col.add_child(C.section(I18n.t("Mando")))
	for r in ControlsScript.PAD_ROWS:
		var keys := HBoxContainer.new()
		keys.add_theme_constant_override("separation", 4)
		for a in r[0]:
			keys.add_child(GlyphScript.new().setup(a, C.scaled(22)))
		_row(col, keys, I18n.t(str(r[1])))
	col.add_child(C.rule())


static func _keys(col: VBoxContainer) -> void:
	col.add_child(C.section(I18n.t("Teclado")))
	for r in ControlsScript.KEY_ROWS:
		_row(col, C.label(I18n.t(str(r[0])), 13, C.GOLD, false), I18n.t(str(r[1])))
	col.add_child(C.rule())


static func _row(col: VBoxContainer, keys: Control, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var left: float = 130.0 * C.text_scale
	keys.custom_minimum_size.x = left
	keys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(keys)
	row.add_child(C.label(text, 14, C.TEXT, true, WIDTH - left - 30.0))
	col.add_child(row)
