extends RefCounted

## Builds particle nodes from the look-only data (P9-70 data/combat_fx.json, P9-72
## data/atmosphere.json), so a layer means the same in a fight's effect and in the weather.
## The caller sets the timing (one_shot, preprocess, speed_scale) and the seed.

const FxTextures := preload("res://scripts/ui/fx_textures.gd")

static var _ramps: Dictionary = {}
static var _curves: Dictionary = {}
static var _add_mat: CanvasItemMaterial = null


## A layer {tex, n, life, burst, dir, spread, speed, grav, …} as a node, not yet emitting-timed.
## `key` names the layer: its colour ramp is built once per key and tint.
static func make(l: Dictionary, tint: Color, key: String) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = FxTextures.get_tex(str(l.get("tex", "soft")))
	p.position = pair(l.get("at"))
	p.amount = int(l.get("n", 8))
	p.lifetime = float(l.get("life", 0.5))
	p.lifetime_randomness = float(l.get("vary", 0.35))
	p.explosiveness = float(l.get("burst", 0.9))
	p.use_fixed_seed = true
	var area: Vector2 = pair(l.get("area"))
	if float(l.get("ring", 0.0)) > 0.0:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
		p.emission_sphere_radius = float(l["ring"])
	elif area != Vector2.ZERO:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = area / 2.0
	p.direction = Vector2.from_angle(deg_to_rad(float(l.get("dir", -90))))
	p.spread = float(l.get("spread", 180))
	var sp: Vector2 = pair(l.get("speed"))
	p.initial_velocity_min = sp.x
	p.initial_velocity_max = sp.y
	p.gravity = pair(l.get("grav"))
	p.damping_min = float(l.get("damp", 0.0))
	p.damping_max = p.damping_min * 1.4
	p.radial_accel_min = float(l.get("pull", 0.0))
	p.radial_accel_max = p.radial_accel_min
	p.tangential_accel_min = float(l.get("swirl", 0.0))
	p.tangential_accel_max = p.tangential_accel_min
	var spin: float = float(l.get("spin", 0.0))
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	if bool(l.get("align", false)):
		p.particle_flag_align_y = true
	elif spin > 0.0 or bool(l.get("turn", false)):
		p.angle_min = 0.0
		p.angle_max = 360.0
	var px: Vector2 = pair(l.get("size"), Vector2(8, 16)) / float(p.texture.get_height())
	p.scale_amount_min = px.x
	p.scale_amount_max = px.y
	p.scale_amount_curve = curve(str(l.get("grow", "shrink")))
	p.color_ramp = ramp(l.get("colors", ["@"]), key, tint)
	if bool(l.get("add", false)):
		p.material = additive()
	return p


static func additive() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat


## A colour from the data: html with optional alpha, or "@" (the tint), "@light", "@dark",
## each with an optional alpha ("@light:0.5").
static func paint(spec: String, tint: Color) -> Color:
	if not spec.begins_with("@"):
		return Color.html(spec)
	var parts: PackedStringArray = spec.split(":")
	var c: Color = tint
	match parts[0]:
		"@light":
			c = tint.lerp(Color.WHITE, 0.55)
		"@dark":
			c = tint.darkened(0.55)
	if parts.size() > 1:
		c.a = float(parts[1])
	return c


static func pair(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	return Vector2(float(value[0]), float(value[1])) if value is Array and value.size() == 2 else fallback


static func ramp(colors: Array, key: String, tint: Color) -> Gradient:
	var id: String = "%s %s" % [key, tint.to_html()]
	if _ramps.has(id):
		return _ramps[id]
	# Evenly spaced, then gone: the last colour always fades out.
	var cs: Array = colors.map(func(c): return paint(str(c), tint))
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for k in cs.size():
		offs.append(0.75 * k / maxf(1.0, cs.size() - 1.0))
		cols.append(cs[k])
	offs.append(1.0)
	cols.append(Color(cs[-1], 0.0))
	g.offsets = offs
	g.colors = cols
	_ramps[id] = g
	return g


## How a particle's size changes over its life.
static func curve(id: String) -> Curve:
	if _curves.has(id):
		return _curves[id]
	var pts: Array = {
		"shrink": [[0, 1], [0.6, 0.8], [1, 0.1]],
		"grow": [[0, 0.35], [0.4, 0.8], [1, 1]],
		"pop": [[0, 0], [0.18, 1], [0.7, 0.85], [1, 0]],
		"flat": [[0, 1], [1, 1]],
	}.get(id, [[0, 1], [1, 1]])
	var c := Curve.new()
	for p in pts:
		c.add_point(Vector2(p[0], p[1]))
	_curves[id] = c
	return c
