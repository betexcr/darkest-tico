extends Control

## A gamepad button drawn in the game's style (P9-81): dark face, warm edge, Xbox letters; no art and
## no symbol font. As a node it shows one button (`setup`); `paint` draws one on any CanvasItem.

const C := preload("res://scripts/ui/tooltip_card.gd")
const ControlsScript := preload("res://scripts/ui/controls.gd")

const FACE := Color(0.13, 0.1, 0.08)
const EDGE := Color(1.0, 0.9, 0.55)
const INK := Color(1.0, 0.95, 0.82)
const SIDE := 20.0  # structural: a round button at text size "Normal"

var action: String = ""
var side: float = SIDE


func setup(p_action: String, p_side: float = SIDE) -> Control:
	action = p_action
	side = p_side
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(width_of(action, side), side)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	queue_redraw()
	return self


static func width_of(p_action: String, h: float) -> float:
	return h * (1.5 if ControlsScript.GLYPHS[p_action][0] in ["bumper", "trigger"] else 1.0)  # structural


func _draw() -> void:
	paint(self, action, Rect2(Vector2(0, (size.y - side) / 2.0), Vector2(width_of(action, side), side)), get_theme_default_font())


static func paint(on: CanvasItem, p_action: String, r: Rect2, font: Font) -> void:
	var shape: String = ControlsScript.GLYPHS[p_action][0]
	var text: String = ControlsScript.GLYPHS[p_action][1]
	var c: Vector2 = r.get_center()
	var u: float = r.size.y / SIDE
	var rad: float = r.size.y / 2.0 - u
	match shape:
		"round", "menu", "view", "stick":
			on.draw_circle(c, rad + 1.5 * u, Color(0, 0, 0, 0.85))
			on.draw_circle(c, rad, FACE)
			on.draw_arc(c, rad - 0.6 * u, 0.0, TAU, 32, EDGE, 1.6 * u, true)
		"bumper", "trigger":
			var box := StyleBoxFlat.new()
			box.bg_color = FACE
			box.border_color = EDGE
			box.set_border_width_all(maxi(1, roundi(1.6 * u)))
			box.set_corner_radius_all(roundi(4 * u))
			# A bumper is flat and wide; a trigger has a round belly at the bottom.
			if shape == "trigger":
				box.corner_radius_bottom_left = roundi(9 * u)
				box.corner_radius_bottom_right = roundi(9 * u)
			on.draw_style_box(box, r.grow_individual(0, -1.5 * u, 0, -1.5 * u) if shape == "bumper" else r)
		"cross":
			var arm: float = 3.4 * u
			for box in [Rect2(c - Vector2(rad, arm), Vector2(rad, arm) * 2.0), Rect2(c - Vector2(arm, rad), Vector2(arm, rad) * 2.0)]:
				on.draw_rect(box.grow(1.4 * u), EDGE)
			for box in [Rect2(c - Vector2(rad, arm), Vector2(rad, arm) * 2.0), Rect2(c - Vector2(arm, rad), Vector2(arm, rad) * 2.0)]:
				on.draw_rect(box, FACE)
	match shape:
		"menu":
			for y in [-3.4, 0.0, 3.4]:
				on.draw_line(c + Vector2(-4.5, y) * u, c + Vector2(4.5, y) * u, INK, 1.7 * u)
		"view":
			on.draw_rect(Rect2(c + Vector2(-4.5, -4.0) * u, Vector2(6, 5) * u), INK, false, 1.4 * u)
			on.draw_rect(Rect2(c + Vector2(-1.5, -1.0) * u, Vector2(6, 5) * u), FACE)
			on.draw_rect(Rect2(c + Vector2(-1.5, -1.0) * u, Vector2(6, 5) * u), INK, false, 1.4 * u)
	if text != "" and font != null:
		var fs: int = maxi(8, roundi((13.0 if text.length() == 1 else 11.0) * u))
		if shape == "stick" and text.length() > 1:
			fs = maxi(8, roundi(9.0 * u))
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base: float = c.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
		on.draw_string(font, Vector2(c.x - w / 2.0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
