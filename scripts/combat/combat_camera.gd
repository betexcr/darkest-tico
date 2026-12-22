extends Node

## The camera on the big moments of a fight (P9-71): a crit, a hero falling to Al Borde and a
## boss changing phase. The scenery zooms toward the fighter, the fighter steps closer, the
## rest dims and everything holds still for a beat; then it all eases back while the fight
## goes on. Numbers: data/combat_fx.json `camera`.
##
## The fighters stay in their containers: they only get a Control offset transform, which moves
## picture and clicks together and leaves no trace once it is back to 1. A fighter near an edge
## slides inward (and grows less if it must), so nothing leaves the stage at any text size.
## "Velocidad de combate" shortens it, "Reducir movimiento" turns it off, `instant` sims have
## no camera at all.

const FxTextures := preload("res://scripts/ui/fx_textures.gd")
const CombatFxScript := preload("res://scripts/combat/combat_fx.gd")
## Pixels a fighter keeps from the edges of the stage while zoomed.
const MARGIN := 6.0

## Scenery that zooms (full-rect controls behind the fighters).
var backdrop: Array = []
## func() -> Array: every fighter on the stage.
var fighters: Callable
## func() -> Rect2: where the fighters may be drawn (global).
var stage_rect: Callable

var _veil: TextureRect
var _tween: Tween
var _focus = null


static func spec(id: String) -> Dictionary:
	return CombatFxScript.data().get("camera", {}).get(id, {})


## Seconds the fight waits for a moment at this combat speed (0 when it is off).
static func pause_of(id: String) -> float:
	var d: Dictionary = spec(id)
	if d.is_empty() or Settings.reduced_motion():
		return 0.0
	return (float(d["in"]) + float(d["hold"])) / Settings.combat_speed()


## `parent` gets the dark veil that closes in around the fighter, drawn above `backdrop[-1]`.
func setup(parent: Node, p_backdrop: Array, p_fighters: Callable, p_stage_rect: Callable) -> void:
	backdrop = p_backdrop
	fighters = p_fighters
	stage_rect = p_stage_rect
	_veil = TextureRect.new()
	_veil.name = "CameraVeil"
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.28, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.12), Color(1, 1, 1, 1)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 160
	t.height = 90
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.9)
	_veil.texture = t
	_veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_veil.stretch_mode = TextureRect.STRETCH_SCALE
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.z_index = backdrop[-1].z_index
	_veil.modulate.a = 0.0
	_veil.visible = false
	parent.add_child(_veil)
	parent.move_child(_veil, backdrop[-1].get_index() + 1)


func is_zoomed() -> bool:
	return _tween != null and _tween.is_valid()


## Zooms on `unit` and holds. Await it: it returns after the beat, while the zoom eases out.
func moment(id: String, unit) -> void:
	var d: Dictionary = spec(id)
	if unit == null or not is_inside_tree() or pause_of(id) <= 0.0 or not unit.is_visible_in_tree():
		return
	reset()
	_focus = unit
	if unit.has_method("hold_hit") and bool(d.get("hit", false)):
		unit.hold_hit()
	var at: Vector2 = unit.art_rect().get_center()
	for b in backdrop:
		b.pivot_offset = b.get_global_transform().affine_inverse() * at
	# The veil is twice the screen and centred on the fighter, so its edges never show.
	var screen: Vector2 = unit.get_viewport_rect().size
	_veil.size = screen * 2.0
	_veil.position = at - screen
	_veil.visible = true
	var col := Color.html(str(d.get("veil", "#000000")))
	_veil.modulate = Color(col, 0.0)
	var fit: Dictionary = fit_zoom(_picture_rect(unit), float(d.get("fighter", 1.1)), stage_rect.call())
	unit.offset_transform_enabled = true
	unit.offset_transform_visual_only = false
	unit.offset_transform_pivot_ratio = Vector2.ZERO
	unit.offset_transform_pivot = fit["pivot"] - unit.global_position
	var others: Array = fighters.call().filter(func(u): return is_instance_valid(u) and u != unit)
	var dim := Color(1, 1, 1).darkened(float(d.get("dim", 0.0)))
	_tween = create_tween().set_speed_scale(Settings.combat_speed())
	_tween.set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var t_in: float = float(d["in"])
	for b in backdrop:
		_tween.tween_property(b, "scale", Vector2.ONE * float(d.get("scene", 1.05)), t_in)
	_tween.tween_property(_veil, "modulate:a", col.a, t_in)
	_tween.tween_property(unit, "offset_transform_scale", Vector2.ONE * float(fit["scale"]), t_in)
	_tween.tween_property(unit, "offset_transform_position", fit["shift"], t_in)
	for u in others:
		_tween.tween_property(u, "modulate", dim, t_in)
	_tween.chain().tween_interval(float(d["hold"]))
	# The way back runs on its own while the hurt motion and the number play.
	var out: float = float(d["out"])
	_tween.chain().tween_property(_veil, "modulate:a", 0.0, out)
	for b in backdrop:
		_tween.tween_property(b, "scale", Vector2.ONE, out)
	_tween.tween_property(unit, "offset_transform_scale", Vector2.ONE, out)
	_tween.tween_property(unit, "offset_transform_position", Vector2.ZERO, out)
	for u in others:
		_tween.tween_property(u, "modulate", Color.WHITE, out)
	_tween.chain().tween_callback(reset)
	await get_tree().create_timer(pause_of(id)).timeout


## Everything back in its place at once (also when a new moment starts before the last ended).
func reset() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	for b in backdrop:
		if is_instance_valid(b):
			b.scale = Vector2.ONE
	if _veil != null:
		_veil.visible = false
	if fighters.is_valid():
		for u in fighters.call():
			if is_instance_valid(u):
				u.modulate = Color.WHITE
				u.offset_transform_enabled = false
				u.offset_transform_scale = Vector2.ONE
				u.offset_transform_position = Vector2.ZERO
	_focus = null


## What the fighter draws, from its status icons down to its name (a hero's box itself is as
## tall as the stage).
static func _picture_rect(unit) -> Rect2:
	var r: Rect2 = unit.art_rect()
	for c in unit.get_children():
		if c is Control and c.visible and c.size.y > 0.0 and not (c is Label and c.text == ""):
			r = r.merge(c.get_global_rect())
	return r


## How far a fighter whose picture is `r` can grow (up to `want`) and how far it must slide so
## it stays inside `room`: {scale, shift, pivot}. It grows from its feet. Pure.
static func fit_zoom(r: Rect2, want: float, room: Rect2) -> Dictionary:
	var inner: Rect2 = room.grow(-MARGIN)
	var k: float = want
	if r.size.x > 0.0 and r.size.y > 0.0:
		k = maxf(1.0, minf(want, minf(inner.size.x / r.size.x, inner.size.y / r.size.y)))
	var pivot := Vector2(r.get_center().x, r.end.y)
	var big := Rect2(pivot + (r.position - pivot) * k, r.size * k)
	var shift := Vector2.ZERO
	if k > 1.0:
		shift.x = maxf(inner.position.x - big.position.x, 0.0) - maxf(big.end.x - inner.end.x, 0.0)
		shift.y = maxf(inner.position.y - big.position.y, 0.0) - maxf(big.end.y - inner.end.y, 0.0)
	return {"scale": k, "shift": shift, "pivot": pivot}
