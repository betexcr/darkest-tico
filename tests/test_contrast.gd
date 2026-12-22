extends SceneTree

## Contrast check (P7-10, WCAG 2 AA): the theme's text colours on the cards, buttons, chips,
## skill icons, the map legend, and every hex colour the combat log and the info panels use
## ([color=#…] bbcode, `_log(…, "rrggbb")`). Body text needs 4.5:1, large text 3:1 (window
## titles, building names), disabled buttons 3:1 (WCAG exempts them; we keep them legible).
## Prints the ratio of every pair.
##   godot --headless --path . -s tests/test_contrast.gd

const Contrast := preload("res://scripts/ui/contrast.gd")
# The rest use the GameState autoload, which a -s script's preloads don't see yet: load() them.
var C
var T
var SkillIcon
var MapView
var HeroCard
var ItemTooltip

## The dark card the log, the hero card and the enemy panel sit on (expedition_screen.tscn
## StyleBoxFlat_panel, the lightest of them, so the worst case for light text).
const LOG_BG := Color(0.06, 0.045, 0.035, 0.96)
## Where the scan looks for hex colours.
const SCAN_DIRS := ["res://scripts/combat", "res://scripts/expedition", "res://scripts/hacienda", "res://scripts/ui"]

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _pair(name: String, fg: Color, bg: Color, want: float = Contrast.BODY) -> void:
	var r: float = Contrast.ratio(fg, bg, C.BG)
	_check(r >= want, "%s: %.2f:1 (needs %.1f)" % [name, r, want])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	C = load("res://scripts/ui/tooltip_card.gd")
	T = load("res://scripts/ui/ui_theme.gd")
	SkillIcon = load("res://scripts/ui/skill_icon.gd")
	MapView = load("res://scripts/expedition/map_view.gd")
	HeroCard = load("res://scripts/ui/hero_card.gd")
	ItemTooltip = load("res://scripts/ui/item_tooltip.gd")
	print("The formula")
	_check(absf(Contrast.ratio(Color.WHITE, Color.BLACK) - 21.0) < 0.01, "white on black is 21:1")
	_check(absf(Contrast.ratio(Color.WHITE, Color.WHITE) - 1.0) < 0.01, "a colour on itself is 1:1")
	_check(Contrast.ratio(Contrast.readable(Color(0.4, 0.1, 0.1), C.BG), C.BG) >= Contrast.BODY, "readable() lifts a dark red to 4.5:1")
	_check(Contrast.ink(Color("e8dc8a")) == Color.BLACK and Contrast.ink(Color("4b3a5c")) == Color.WHITE, "ink(): black on light badges, white on dark ones")

	print("Card text (tooltip_card.gd)")
	for p in [["TEXT", C.TEXT], ["MUTED", C.MUTED], ["GOLD", C.GOLD], ["GOOD", C.GOOD], ["BAD", C.BAD], ["HINT", C.HINT]]:
		_pair("%s on the card" % p[0], p[1], C.BG)
	_pair("section heading (GOLD 85%)", Color(C.GOLD, 0.85), C.BG)

	print("Buttons and menus (ui_theme.gd)")
	_pair("button text", C.TEXT, T.FILL)
	_pair("button text, hovered", C.GOLD, T.FILL_HOVER)
	_pair("button text, pressed", C.GOLD, T.FILL_PRESSED)
	_pair("button text, disabled", Color(C.MUTED, 0.7), T.FILL_DISABLED, Contrast.LARGE)
	_pair("dropdown item, hovered", C.GOLD, T.FILL_HOVER)
	_pair("dropdown item, disabled", Color(C.MUTED, 0.6), C.BG, Contrast.LARGE)
	_pair("check box, disabled", Color(C.MUTED, 0.6), C.BG, Contrast.LARGE)
	_pair("window title", C.GOLD, C.BG, Contrast.LARGE)
	_pair("focus ring on the card", T.FOCUS, C.BG, Contrast.LARGE)
	_pair("focus ring on a button", T.FOCUS, T.FILL, Contrast.LARGE)

	print("Chips (text on the chip's own dark fill)")
	var hues: Array = [["GOOD", C.GOOD], ["BAD", C.BAD], ["MUTED", C.MUTED], ["HINT", C.HINT], ["GOLD", C.GOLD], ["BORDER", C.BORDER]]
	for k in HeroCard.QUIRK_COLORS:
		hues.append(["quirk " + str(k), HeroCard.QUIRK_COLORS[k]])
	for k in ItemTooltip.KIND_COLORS:
		hues.append(["item kind '%s'" % str(k), ItemTooltip.KIND_COLORS[k]])
	var statuses: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/statuses.json")) as Dictionary)["statuses"]
	for id in statuses:
		hues.append(["status " + str(id), Color.html(str(statuses[id].get("color", "#777777")))])
	for h in hues:
		_pair("chip %s" % h[0], C.chip_text_color(h[1]), C.chip_fill(h[1]))
	print("Status badges (a letter on the status colour)")
	for id in statuses:
		var col: Color = Color.html(str(statuses[id].get("color", "#777777")))
		_pair("badge %s" % id, Contrast.ink(col), col, Contrast.LARGE)

	print("Speech bubbles (bark_layer.gd)")
	var Bark: GDScript = load("res://scripts/ui/bark_layer.gd")
	_pair("bubble text", Bark.INK, Bark.PAPER)
	_pair("line in the log", Color.html(Bark.LOG_COLOR), LOG_BG)

	print("Skill icons and the map")
	for k in SkillIcon.BG:
		_pair("skill icon glyph on '%s'" % k, SkillIcon.INK, SkillIcon.BG[k], Contrast.LARGE)
	_pair("map legend", MapView.LEGEND_TEXT, MapView.COLOR_BG)
	for t in MapView.TYPE_COLORS:
		_pair("map room letter on '%s'" % t, MapView.letter_ink(MapView.TYPE_COLORS[t]), MapView.TYPE_COLORS[t], Contrast.LARGE)

	print("Hex colours in the log and the info panels (on the bottom panel)")
	var seen: Dictionary = {}
	var re := RegEx.new()
	# [color=#rrggbb] in bbcode, and the "rrggbb" colour argument of a log call.
	re.compile("\\[color=#([0-9a-fA-F]{6})\\]|_log(?:_line|_all)?\\(.*,\\s*\"([0-9a-fA-F]{6})\"\\)")
	for dir in SCAN_DIRS:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var src: String = FileAccess.get_file_as_string(dir + "/" + f)
			for m in re.search_all(src):
				var hex: String = (m.get_string(1) if m.get_string(1) != "" else m.get_string(2)).to_lower()
				if not seen.has(hex):
					seen[hex] = f
	var keys: Array = seen.keys()
	keys.sort()
	for hex in keys:
		_pair("#%s (%s)" % [hex, seen[hex]], Color.html(hex), LOG_BG)
	_check(keys.size() > 20, "the scan found the log colours (%d)" % keys.size())

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)
