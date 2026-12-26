extends Control

## The little ledger over a ghost with an account (P10-05, docs/17): it can be settled instead of killed.
## While a hero hears it out, a speech bubble takes its place. Shape says it, not colour; the tooltip says
## what the ghost wants (once its kind was heard) and what being killed before earned it.
##   AccountBadge.for_enemy(enemy)   # null on whoever has no account

const AccountsScript := preload("res://scripts/domain/accounts.gd")
const PAPER := Color(0.93, 0.88, 0.74)
const INK := Color(0.12, 0.07, 0.04)
const BOX := Vector2(26, 24)

var listening: bool = false


static func for_enemy(enemy: Dictionary) -> Control:
	if not AccountsScript.has_account(enemy):
		return null
	var b = load("res://scripts/ui/account_badge.gd").new()
	b.name = "Account"
	b.listening = not AccountsScript.listener(enemy, GameState.party).is_empty()
	b.custom_minimum_size = BOX
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.tooltip_text = "%s\n%s" % [AccountsScript.title(enemy, GameState.party),
		"\n".join(AccountsScript.lines(enemy, GameState.party, GameState.account_known(enemy)))]
	return b


func _draw() -> void:
	if listening:
		draw_style_box(_box(PAPER), Rect2(1, 2, 24, 14))
		draw_colored_polygon(PackedVector2Array([Vector2(7, 14), Vector2(14, 14), Vector2(6, 22)]), PAPER)
		for x in [7.5, 13.0, 18.5]:
			draw_circle(Vector2(x, 9), 1.7, INK)
		return
	# An open book: two pages, a spine and the lines of an account.
	draw_style_box(_box(PAPER), Rect2(1, 4, 24, 17))
	draw_line(Vector2(13, 4), Vector2(13, 21), INK, 1.5)
	for y in [8.5, 12.5, 16.5]:
		draw_line(Vector2(4, y), Vector2(10.5, y), INK, 1.4)
		draw_line(Vector2(15.5, y), Vector2(22, y), INK, 1.4)


static func _box(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.border_color = INK
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	return sb
