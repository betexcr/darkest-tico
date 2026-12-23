extends Control

## What the plaza gains with every region cleared (P9-42, data/town_growth.json `decor`):
## strings of bulbs, papel picado and neighbours out again. Everything is drawn in the town's
## 1280x720 design space and never takes the mouse. Lights twinkle and paper sways slowly;
## with reduced motion both are still.

const FxTextures := preload("res://scripts/ui/fx_textures.gd")
const FPS := 15.0  # structural: slow movement, no need to redraw every frame

## Night colours: the paper hangs in the dark, lit from below by the lamps.
const PAPERS: Array[Color] = [Color(0.62, 0.17, 0.22), Color(0.72, 0.46, 0.14), Color(0.13, 0.4, 0.42), Color(0.55, 0.52, 0.44), Color(0.45, 0.17, 0.4)]
const BULBS: Array[Color] = [Color(1.0, 0.8, 0.45), Color(1.0, 0.7, 0.36), Color(1.0, 0.86, 0.6)]
const WIRE := Color(0.05, 0.04, 0.04, 0.9)

var rows: Array = []
var _k: float = 1.0
var _time: float = 0.0
var _acc: float = 0.0
var _fresh_from: int = 0
var _glow: Control = null
var _art: Dictionary = {}  # path -> Texture2D: a texture only the canvas uses would be freed


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	# Bulbs add their light; the rest is drawn plainly.
	_glow = Control.new()
	_glow.name = "Glow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	set_process(false)
	Settings.changed.connect(func(key: String, _v): if key == "reduced_motion": _wake())
	_wake()


## `fade`: the rows that weren't there before come in softly.
func show_rows(p_rows: Array, fade: bool) -> void:
	_fresh_from = rows.size() if fade else p_rows.size()
	rows = p_rows
	_time = 0.0
	for r in rows:
		var path: String = str(r.get("art", ""))
		if path != "" and not _art.has(path) and ResourceLoader.exists(path):
			_art[path] = load(path)
	_wake()


func set_zoom(k: float) -> void:
	_k = k
	_redraw()


func _wake() -> void:
	set_process(not rows.is_empty() and not Settings.reduced_motion())
	if Settings.reduced_motion():
		_fresh_from = rows.size()
	_redraw()


func _redraw() -> void:
	queue_redraw()
	if _glow != null:
		_glow.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_acc += delta
	if _acc >= 1.0 / FPS and is_visible_in_tree():
		_acc = 0.0
		_redraw()


func _alpha(i: int) -> float:
	return 1.0 if i < _fresh_from else clampf(_time / 2.0, 0.0, 1.0)


## `n` + 1 points of a string hanging from a to b, `sag` pixels at its lowest.
static func hang(a: Vector2, b: Vector2, sag: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var t: float = float(i) / n
		out.append(a.lerp(b, t) + Vector2(0, sag * 4.0 * t * (1.0 - t)))
	return out


static func _pt(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_k, _k))
	for i in rows.size():
		var r: Dictionary = rows[i]
		var a: float = _alpha(i)
		match str(r.get("kind", "")):
			"people":
				var tex: Texture2D = _art.get(str(r["art"]))
				if tex == null:
					continue
				var h: float = float(r["height"])
				var w: float = h * tex.get_width() / tex.get_height()
				var foot := Vector2(float(r["x"]), float(r["bottom"]))
				draw_texture_rect(FxTextures.get_tex("soft"), Rect2(foot - Vector2(w * 0.75, h * 0.055), Vector2(w * 1.5, h * 0.11)), false, Color(0, 0, 0, 0.8 * a))
				var box := Rect2(foot - Vector2(w / 2.0, h), Vector2(-w if bool(r.get("flip", false)) else w, h))
				draw_texture_rect(tex, box, false, Color(1, 1, 1, a))
			"bulbs":
				draw_polyline(hang(_pt(r["from"]), _pt(r["to"]), float(r["sag"]), 24), Color(WIRE, WIRE.a * a), 0.9, true)
			"papel":
				_draw_papel(r, a, i)
	draw_set_transform(Vector2.ZERO)


func _draw_papel(r: Dictionary, a: float, seed_i: int) -> void:
	var n: int = int(r["n"])
	var pts: PackedVector2Array = hang(_pt(r["from"]), _pt(r["to"]), float(r["sag"]), n * 2)
	draw_polyline(pts, Color(WIRE, WIRE.a * a), 0.8, true)
	for j in n:
		var p0: Vector2 = pts[j * 2]
		var p1: Vector2 = pts[j * 2 + 1]
		var along: Vector2 = p1 - p0
		var tall: float = along.length() * 1.15
		var sway: float = (sin(_time * 1.1 + j * 0.7 + seed_i) + 0.5 * sin(_time * 2.3 + j * 1.9)) * tall * 0.10
		var down := Vector2(sway, tall)
		var col: Color = PAPERS[(j * 2 + seed_i) % PAPERS.size()]
		col = Color(col.lightened(0.05 * (j % 3)), 0.92 * a)
		# A sheet with a scalloped hem and cut-outs that show the night behind it.
		var q := PackedVector2Array([p0, p1, p1 + down * 0.82, p0 + along * 0.83 + down, p0 + along * 0.67 + down * 0.82,
			p0 + along * 0.5 + down, p0 + along * 0.33 + down * 0.82, p0 + along * 0.17 + down, p0 + down * 0.82])
		draw_colored_polygon(q, col)
		var hole := Color(0.05, 0.04, 0.05, 0.75 * a)
		for c in [[0.5, 0.42, 0.13], [0.24, 0.3, 0.07], [0.76, 0.3, 0.07], [0.27, 0.62, 0.07], [0.73, 0.62, 0.07]]:
			var m: Vector2 = p0 + along * float(c[0]) + down * float(c[1])
			var s: float = along.length() * float(c[2])
			draw_colored_polygon(PackedVector2Array([m + Vector2(0, -s), m + Vector2(s, 0), m + Vector2(0, s), m + Vector2(-s, 0)]), hole)


func _draw_glow() -> void:
	_glow.draw_set_transform(Vector2.ZERO, 0.0, Vector2(_k, _k))
	var soft: Texture2D = FxTextures.get_tex("soft")
	for i in rows.size():
		var r: Dictionary = rows[i]
		if str(r.get("kind", "")) != "bulbs":
			continue
		var a: float = _alpha(i)
		var n: int = int(r["n"])
		var pts: PackedVector2Array = hang(_pt(r["from"]), _pt(r["to"]), float(r["sag"]), n + 1)
		for j in range(1, n + 1):
			var p: Vector2 = pts[j] + Vector2(0, 2.0)
			var beat: float = 0.86 + 0.14 * sin(_time * 1.7 + j * 2.4 + i)
			var c: Color = BULBS[j % BULBS.size()]
			_glow.draw_texture_rect(soft, Rect2(p - Vector2(15, 15), Vector2(30, 30)), false, Color(c, 0.30 * beat * a))
			_glow.draw_texture_rect(soft, Rect2(p - Vector2(3.6, 3.6), Vector2(7.2, 7.2)), false, Color(c, beat * a))
	_glow.draw_set_transform(Vector2.ZERO)
