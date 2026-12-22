extends Control

## The danger sign over a boss or elite that announced its big attack (P9-21, doc 05 §2.8):
## a warning triangle with a "!", first in the fighter's row of status icons. The shape says
## it, not the colour; the tooltip names the attack, whom it is aimed at and how to stop it.
##   IntentBadge.for_enemy(enemy)   # null when nothing is announced

const TelegraphScript := preload("res://scripts/domain/telegraph.gd")
const FILL := Color(1.0, 0.72, 0.3)
const INK := Color(0.12, 0.05, 0.02)
const BOX := Vector2(28, 24)


static func for_enemy(enemy: Dictionary) -> Control:
	var prep: Dictionary = TelegraphScript.prepared(enemy)
	if prep.is_empty():
		return null
	var b = load("res://scripts/ui/intent_badge.gd").new()
	b.name = "Intent"
	b.custom_minimum_size = BOX
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.tooltip_text = "%s\n%s" % [TelegraphScript.title(prep), "\n".join(TelegraphScript.lines(enemy))]
	return b


func _draw() -> void:
	var w: float = BOX.x
	var h: float = BOX.y
	var tri := PackedVector2Array([Vector2(w / 2.0, 0), Vector2(w, h), Vector2(0, h)])
	var inner := PackedVector2Array([Vector2(w / 2.0, 4), Vector2(w - 3.5, h - 2), Vector2(3.5, h - 2)])
	draw_colored_polygon(tri, INK)
	draw_colored_polygon(inner, FILL)
	# The "!" is drawn, not written, so it stays inside the triangle at any text size.
	draw_colored_polygon(PackedVector2Array([Vector2(w / 2.0 - 2.2, 8), Vector2(w / 2.0 + 2.2, 8), Vector2(w / 2.0 + 1.2, 15.5), Vector2(w / 2.0 - 1.2, 15.5)]), INK)
	draw_circle(Vector2(w / 2.0, 19), 1.8, INK)
