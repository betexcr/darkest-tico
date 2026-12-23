extends HFlowContainer

## A row of "button: what it does" (P9-81), shown only while the gamepad is in use. `source` returns
## [[action, …], text] pairs (a PadHost's `prompts`); the row follows it.

const C := preload("res://scripts/ui/tooltip_card.gd")
const GlyphScript := preload("res://scripts/ui/pad_glyph.gd")

var source: Callable
var _shown: Array = []


func _init(p_source: Callable = Callable()) -> void:
	source = p_source
	name = "PromptBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("h_separation", 12)
	add_theme_constant_override("v_separation", 2)
	visible = false


func _process(_delta: float) -> void:
	var on: bool = Gamepad.active and source.is_valid()
	if visible != on:
		visible = on
	if not on:
		return
	var now: Array = source.call()
	if now != _shown:
		_shown = now.duplicate(true)
		_fill()


func _fill() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for p in _shown:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for a in p[0]:
			row.add_child(GlyphScript.new().setup(a, C.scaled(17)))
		row.add_child(C.label(str(p[1]), 12, C.TEXT, false))
		add_child(row)
