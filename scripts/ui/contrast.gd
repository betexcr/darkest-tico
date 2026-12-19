extends RefCounted

## WCAG 2 contrast (P7-10): the ratio between two colours (1–21) after alpha compositing,
## and helpers that keep text readable on the game's dark cards.
##   Contrast.ratio(TEXT, BG)              # 14.2
##   Contrast.readable(Color("aa4444"), BG) # lightened until it reaches 4.5:1
## Body text needs 4.5:1, large text (18 pt, or 14 pt bold) 3:1. tests/test_contrast.gd checks
## the theme and card colours with it.

const BODY := 4.5  # structural: WCAG AA for body text
const LARGE := 3.0  # structural: WCAG AA for large text and UI parts


## Relative luminance of an opaque colour (sRGB → linear, WCAG weights).
static func luminance(c: Color) -> float:
	return 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b)


static func _lin(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)


## `top` drawn over `under` (alpha compositing; the result is opaque when `under` is).
static func over(top: Color, under: Color) -> Color:
	var a: float = top.a
	return Color(top.r * a + under.r * (1.0 - a), top.g * a + under.g * (1.0 - a), top.b * a + under.b * (1.0 - a),
		a + under.a * (1.0 - a))


## Contrast ratio of `fg` on `bg`; a see-through `bg` is first laid over `base` (the card or
## screen behind it), a see-through `fg` over the result.
static func ratio(fg: Color, bg: Color, base: Color = Color.BLACK) -> float:
	var back: Color = over(bg, base)
	back.a = 1.0
	var front: Color = over(fg, back)
	var la: float = luminance(front)
	var lb: float = luminance(back)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## `fg` lightened (or darkened on a light `bg`) a step at a time until it reaches `want`
## against `bg`. Keeps the hue, so a red line stays red.
static func readable(fg: Color, bg: Color, want: float = BODY) -> Color:
	var c: Color = fg
	var light_bg: bool = luminance(bg) > 0.4  # structural: which way to push the text
	for i in 20:  # structural: 20 steps of 5% always reach white or black
		if ratio(c, bg) >= want:
			return c
		c = c.darkened(0.05) if light_bg else c.lightened(0.05)
	return c


## Black or white, whichever reads better on `bg` (a letter on a coloured badge).
static func ink(bg: Color) -> Color:
	return Color.BLACK if ratio(Color.BLACK, bg) >= ratio(Color.WHITE, bg) else Color.WHITE
