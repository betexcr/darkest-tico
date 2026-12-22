extends PanelContainer

## The name of the place a fight happens in (P9-22), under the top bar while the fight lasts,
## with its rules in the tooltip. A small signpost before the name tells it from a status chip.
##   ArenaChip.show_on(stage, arena)   # {} hides it

const ArenaScript := preload("res://scripts/domain/arena.gd")
const TooltipCardScript := preload("res://scripts/ui/tooltip_card.gd")
const TINT := Color(0.42, 0.62, 0.74)
const TOP := 42.0


static func show_on(stage: Control, arena: Dictionary) -> void:
	var old: Node = stage.get_node_or_null("ArenaChip")
	if old != null:
		stage.remove_child(old)
		old.queue_free()
	if arena.is_empty():
		return
	var chip = load("res://scripts/ui/arena_chip.gd").new()
	chip.name = "ArenaChip"
	chip._fill(arena)
	stage.add_child(chip)


## Tooltip: name, what it is, one line per rule, how to use it.
static func tooltip_for(arena: Dictionary) -> String:
	var rules: PackedStringArray = ArenaScript.lines(arena, func(el): return I18n.t(str(GameState.ELEMENT_NAMES.get(el, el))))
	return "%s\n%s\n%s\n%s" % [arena.get("name", "?"), arena.get("text", ""), "\n".join(rules), arena.get("hint", "")]


func _fill(arena: Dictionary) -> void:
	var box := TooltipCardScript.flat(TooltipCardScript.chip_fill(TINT), TINT, 1, 6, 0)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	add_theme_stylebox_override("panel", box)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = tooltip_for(arena)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	var post := Control.new()
	post.custom_minimum_size = Vector2(14, 16)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post.draw.connect(func():
		var ink: Color = TooltipCardScript.chip_text_color(TINT)
		var y: float = (post.size.y - 16.0) / 2.0
		post.draw_rect(Rect2(5, y, 2, 16), ink)
		post.draw_colored_polygon(PackedVector2Array([Vector2(0, y + 2), Vector2(10, y + 2), Vector2(14, y + 5), Vector2(10, y + 8), Vector2(0, y + 8)]), ink))
	row.add_child(post)
	var l: Label = TooltipCardScript.label(str(arena.get("name", "?")), 14, TooltipCardScript.chip_text_color(TINT), false)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = TOP
