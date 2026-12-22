extends Control

## The heroes' speech bubbles on the expedition's stage (P9-11, text only, no sound). One
## bubble at a time, over the head of whoever speaks, inside the heroes' half of the stage:
## between the top bar and the fighters, so in a fight it never covers a fighter (they are the
## targets), their bars, the event and info cards or the action bar. It takes no clicks and nothing
## waits for it. Every line also goes to the log ("Chepe: «…»").
##   var barks = BarkLayer.attach($Stage, func(): return _hero_units, _combat, _log, [_event_panel])
##   barks.say("crit_dealt", hero)       # what is said, and whether: scripts/domain/barks.gd
##   barks.watch(fighting)               # from the screen's refresh: Luz, traps and curios
## Silent with "Frases de los héroes" off (Settings "hero_barks") and in `instant` fights
## (sims, the campaign bot). With "Reducir movimiento" the bubble just appears.

const BarksScript := preload("res://scripts/domain/barks.gd")
const LightSystemScript := preload("res://scripts/domain/light_system.gd")
const CardScript := preload("res://scripts/ui/tooltip_card.gd")

## Dark ink on old paper, unlike every card of the interface (tests/test_contrast.gd).
const PAPER := Color(0.93, 0.88, 0.76)
const INK := Color(0.13, 0.09, 0.06)
const EDGE := Color(0.36, 0.25, 0.14)
const LOG_COLOR := "d8c9a0"
const FONT_SIZE := 14
## Widths tried (at text size 1.0) until the bubble fits over the fighters.
const WIDTHS := [220.0, 260.0, 310.0, 360.0, 430.0, 486.0]
const PAD := Vector2(10, 6)
const TAIL := 9.0
const SIDE_GAP := 8.0
## Empty space over the head inside a hero's picture box (tests/test_barks.gd).
const HEADROOM := 8.0

## func() -> Array of the heroes' battle units.
var _units_of: Callable
var _combat: Node
var _log: RichTextLabel
## Controls the bubble steps aside for (the event card, the info card).
var _avoid: Array = []

var _rules = BarksScript.new()
var _clock: float = 0.0
## The best line offered in the last moments, shown when `_gather` runs out.
var _waiting: Dictionary = {}
var _gather: float = 0.0
var _now_said: Dictionary = {}
var _left: float = 0.0
## The bubble's rectangle (empty = hidden) and what it says; `_draw` paints both.
var _bubble: Rect2 = Rect2()
var _text: String = ""
var _box: StyleBoxFlat
## Where the tail points (layer coordinates); INF when the bubble isn't over the hero.
var _tail_x: float = INF
var _place_key: Array = []
## watch(): the party as last seen (uid -> [dead, al_borde, affliction, virtud]) and the Luz tier.
var _seen: Dictionary = {}
var _seen_luz: int = -1
var _was_fighting: bool = false


static func attach(stage: Control, units_of: Callable, combat: Node, log: RichTextLabel, avoid: Array) -> Control:
	var l = (load("res://scripts/ui/bark_layer.gd") as GDScript).new()
	l.name = "BarkLayer"
	l._units_of = units_of
	l._combat = combat
	l._log = log
	l._avoid = avoid
	stage.add_child(l)
	return l


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = CardScript.flat(PAPER, EDGE, 2, 8, 0)


## Whether anybody may speak now.
func active() -> bool:
	return is_inside_tree() and bool(Settings.get_value("hero_barks")) and not (_combat != null and _combat.instant)


## The line on screen ({} = none; tests and screenshot tools).
func current() -> Dictionary:
	return _now_said


func bubble_rect() -> Rect2:
	return _bubble


# --- Saying -------------------------------------------------------------------------------

## Something happened (`trigger` of data/barks.json) to `about` ({} for the whole party);
## `other`: the second hero of a pair. Maybe somebody says something: the most important line
## of the moment, never over a more important one.
func say(trigger: String, about: Dictionary = {}, other: Dictionary = {}) -> void:
	if not active():
		return
	var priority: int = int(BarksScript.trigger(trigger).get("priority", 0))
	if priority <= maxi(int(_now_said.get("priority", -1)), int(_waiting.get("priority", -1))):
		return
	var b: Dictionary = _rules.offer(trigger, about, _on_stage(), _clock, _bond_of(), other)
	if b.is_empty():
		return
	if _waiting.is_empty():
		_gather = BarksScript.setting("gather_s")
	_waiting = b


## func(a, b) -> String: the bond between two heroes (P9-11c).
func _bond_of() -> Callable:
	return GameState.bond_between


## The heroes standing on the stage.
func _on_stage() -> Array:
	var out: Array = []
	for u in _units_of.call():
		if is_instance_valid(u) and u.visible and BarksScript.can_speak(u.data):
			out.append(u.data)
	return out


## The party as it is now, from the screen's refresh: says what nobody announced (the Luz fell
## into a low tier; a trap or a curio left a hero dead, Al Borde, broken or inspired). In a
## fight the controller announces those as they happen, so there it only takes note.
func watch(fighting: bool) -> void:
	var tier: Dictionary = LightSystemScript.tier(GameState.mission_light)
	var luz: int = int(tier.get("min", 0))
	if _seen_luz >= 0 and luz < _seen_luz and bool(tier.get("low", false)):
		say("light_low")
	_seen_luz = luz
	var quiet: bool = fighting or _was_fighting or _seen.is_empty()
	_was_fighting = fighting
	for h in GameState.party:
		if not (h is Dictionary):
			continue
		var uid: int = int(h.get("uid", 0))
		var now: Array = [bool(h.get("dead", false)), bool(h.get("al_borde", false)), str(h.get("affliction_id", "")), str(h.get("virtud_id", ""))]
		var was: Array = _seen.get(uid, now)
		_seen[uid] = now
		if quiet or now == was:
			continue
		if now[0] and not was[0]:
			say("ally_dead", h)
		elif not now[0]:
			if now[1] and not was[1]:
				say("al_borde", h)
			if now[2] != "" and now[2] != was[2]:
				say("quebranto", h)
			if now[3] != "" and now[3] != was[3]:
				say("virtud", h)


func _process(delta: float) -> void:
	_clock += delta
	if not _waiting.is_empty():
		_gather -= delta
		if _gather <= 0.0:
			_show_line(_waiting)
			_waiting = {}
	if _now_said.is_empty():
		return
	_left -= delta
	if _left <= 0.0 or not active() or not BarksScript.can_speak(_now_said["hero"]):
		_hide_line()
		return
	_place()


func _show_line(b: Dictionary) -> void:
	# They may have died in the meantime, or been lost in the fog.
	if not active() or not _on_stage().any(func(h): return is_same(h, b["hero"])):
		return
	var secs: float = BarksScript.read_seconds(b["text"], Settings.combat_speed())
	_rules.said(b, _clock, secs)
	_now_said = b
	_left = secs
	if _log != null:
		_log.append_text("[color=#%s]%s[/color]\n" % [LOG_COLOR, tr("%s: «%s»") % [b["hero"].get("name", "?"), b["text"]]])
	_place_key = []
	_place()
	if _bubble.has_area() and not Settings.reduced_motion():
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.12)
	else:
		modulate.a = 1.0


func _hide_line() -> void:
	_now_said = {}
	_bubble = Rect2()
	_tail_x = INF
	queue_redraw()


# --- Where --------------------------------------------------------------------------------

func _fighting() -> bool:
	return _combat != null and _combat.is_running()


func _unit_of(hero: Dictionary):
	for u in _units_of.call():
		if is_instance_valid(u) and is_same(u.data, hero):
			return u
	return null


## Puts the bubble over the speaker; hidden while there is no free room for it.
func _place() -> void:
	var unit = _unit_of(_now_said["hero"])
	if unit == null or not unit.is_visible_in_tree():
		_bubble = Rect2()
		queue_redraw()
		return
	var blocked: Array = []
	for c in _avoid:
		if is_instance_valid(c) and c.is_visible_in_tree():
			blocked.append(Rect2(c.global_position - global_position, c.size).grow(SIDE_GAP))
	var key: Array = [unit.global_position, unit.size, _floor(0.0, size.x, true), _floor(0.0, size.x, false), size, blocked, CardScript.text_scale, _fighting()]
	if key == _place_key:
		return
	_place_key = key
	var hero_x: float = unit.global_position.x + unit.size.x / 2.0 - global_position.x
	var said: String = str(_now_said["text"])
	var spot: Rect2 = _spot(said, hero_x, blocked)
	_tail_x = hero_x
	if spot.size.x > 0.0 and (hero_x < spot.position.x + TAIL * 2.0 or hero_x > spot.end.x - TAIL * 2.0):
		# Pushed aside by a card: no tail, so the name says who speaks.
		_tail_x = INF
		said = tr("%s: %s") % [_now_said["hero"].get("name", "?"), said]
		spot = _spot(said, hero_x, blocked)
	_bubble = spot
	_text = said
	queue_redraw()


## The top of what a fighter shows: the status text or icons if there are any (`icons`), else
## the picture, less the empty space over the head.
static func head_y(unit, icons: bool = true) -> float:
	if icons and unit._status_label.text != "":
		return unit._status_label.global_position.y
	if icons and unit._status_row.get_child_count() > 0:
		return unit._status_row.global_position.y
	return unit._holder.global_position.y + HEADROOM


## How low a bubble from `x0` to `x1` may reach: over every fighter it passes.
func _floor(x0: float, x1: float, icons: bool) -> float:
	var y: float = size.y
	for u in _units_of.call():
		if is_instance_valid(u) and u.visible:
			var ux: float = u.global_position.x - global_position.x
			if ux < x1 and ux + u.size.x > x0:
				y = minf(y, head_y(u, icons) - global_position.y)
	return y - TAIL


func _top_edge() -> float:
	var bar := get_parent().get_node_or_null("TopBar") as Control
	return bar.position.y + bar.size.y + 4.0 if bar != null else SIDE_GAP


## The bubble's rectangle for `said` (empty = no room), as near over `x` as the `blocked` cards
## allow: over the fighters and their status icons; with large text and no room there, over the
## icons for a moment; and out of a fight, when nobody is a target, over the heroes themselves.
func _spot(said: String, x: float, blocked: Array) -> Rect2:
	for icons in [true, false]:
		var over: Rect2 = _spot_above(said, x, blocked, func(x0, x1): return _floor(x0, x1, icons), false)
		if over.has_area():
			return over
	if _fighting():
		return Rect2()
	return _spot_above(said, x, blocked, func(_x0, _x1): return size.y / 2.0, true)


## The narrowest of WIDTHS that fits between the top bar and `floor_of` (x0, x1), inside the
## heroes' half; hanging from the top bar (`hang`) or standing on the floor.
func _spot_above(said: String, x: float, blocked: Array, floor_of: Callable, hang: bool) -> Rect2:
	var font: Font = get_theme_default_font()
	var fs: int = CardScript.scaled(FONT_SIZE)
	var top: float = _top_edge()
	for w0 in WIDTHS:
		var w: float = minf(roundf(w0 * CardScript.text_scale), size.x / 2.0 - SIDE_GAP)
		var text_size: Vector2 = font.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_CENTER, w - PAD.x * 2.0, fs)
		w = minf(w, ceilf(text_size.x) + PAD.x * 2.0 + 6.0)
		text_size = font.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_CENTER, w - PAD.x * 2.0, fs)
		var h: float = ceilf(text_size.y) + PAD.y * 2.0
		var lo: float = size.x / 2.0
		var hi: float = size.x - SIDE_GAP - w
		var tries: Array = [x - w / 2.0]
		for r in blocked:
			tries.append(r.end.x)
			tries.append(r.position.x - w)
		var best: Rect2 = Rect2()
		for t in tries:
			var x0: float = clampf(t, lo, hi)
			var bottom: float = floor_of.call(x0, x0 + w)
			if h > bottom - top:
				continue
			var spot := Rect2(x0, top if hang else bottom - h, w, h)
			if blocked.any(func(r): return r.intersects(spot)):
				continue
			if not best.has_area() or absf(spot.get_center().x - x) < absf(best.get_center().x - x):
				best = spot
		if best.has_area():
			return best
	return Rect2()


func _draw() -> void:
	if not _bubble.has_area():
		return
	draw_style_box(_box, _bubble)
	if _tail_x != INF:
		var y: float = _bubble.end.y - 2.0
		var pts := PackedVector2Array([Vector2(_tail_x - 8.0, y), Vector2(_tail_x + 8.0, y), Vector2(_tail_x + 1.0, y + TAIL)])
		draw_colored_polygon(pts, EDGE)
		draw_colored_polygon(PackedVector2Array([pts[0] + Vector2(3, -1), pts[1] + Vector2(-3, -1), pts[2] + Vector2(0, -3)]), PAPER)
	var font: Font = get_theme_default_font()
	var fs: int = CardScript.scaled(FONT_SIZE)
	draw_multiline_string(font, _bubble.position + PAD + Vector2(0, font.get_ascent(fs)), _text,
		HORIZONTAL_ALIGNMENT_CENTER, _bubble.size.x - PAD.x * 2.0, fs, -1, INK)
