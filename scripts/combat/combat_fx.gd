extends Node2D

## Combat effects (P9-70): particles, flashes, slashes and bolts over the fighters. What each
## element, skill kind, weapon, status and moment looks like is data (data/combat_fx.json; see
## its _doc); this node only draws it, with white textures painted by code (fx_textures.gd).
##
## The expedition screen adds one to the stage and hands it to the combat controller
## (`_combat.fx`). The controller tells it what happens to which stage unit; in `instant` sims
## there is none, so nothing is created. Nothing here takes the mouse, waits or changes a rule.
##   fx.cast(unit, skill, actor)      # the actor gathers power (magic, heals, buffs)
##   fx.prime(unit, skill, actor)     # what the next impact on this unit is made of
##   fx.impact(unit, lost, crit, dead)
##   fx.support(unit, skill) / fx.status(unit, id) / fx.miss(unit) / fx.play("guardia", unit)
## "Velocidad de combate" speeds every effect up; "Reducir movimiento" replaces it with one
## soft, still glow in the effect's colour.

const FxTextures := preload("res://scripts/ui/fx_textures.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const DATA_PATH := "res://data/combat_fx.json"

## Sizes in the data are pixels on a fighter this tall; a bigger or smaller one scales them.
const REF_HEIGHT := 250.0
## Effects alive at once; past it the oldest goes (a party-wide attack plays about 8).
const MAX_ALIVE := 24

static var _data: Dictionary = {}
static var _ramps: Dictionary = {}
static var _curves: Dictionary = {}

## unit instance id -> what the next impact on it is made of ({hit, element}).
var _primed: Dictionary = {}
var _add_mat: CanvasItemMaterial
## Its own dice for angles, bolts and particle seeds: they don't disturb a seeded run.
var _rng := RandomNumberGenerator.new()


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


static func _map(section: String) -> Dictionary:
	return data().get(section, {})


# --- Which effect (pure, tested) ------------------------------------------------------------

## The look of a physical blow: the skill's own, else the hero class's weapon, else the enemy
## family's.
static func hit_id(skill: Dictionary, actor: Dictionary) -> String:
	var hits: Dictionary = _map("hits")
	var by_skill: Dictionary = hits.get("skills", {})
	if by_skill.has(str(skill.get("id", ""))):
		return str(by_skill[str(skill["id"])])
	var cls: String = str(actor.get("hero_id", ""))
	if hits.get("classes", {}).has(cls):
		return str(hits["classes"][cls])
	return str(hits.get("families", {}).get(str(actor.get("family", "")), hits.get("default", "golpe")))


## The element an attack carries: the skill's own, else the attacker's weapon's.
static func element_of(skill: Dictionary, actor: Dictionary) -> String:
	return str(skill.get("element", actor.get("element", "")))


## "attack" | "heal" | "buff" (heroes), "physical" | "magical" | "allies" (enemies).
static func kind_of(skill: Dictionary) -> String:
	var kind: String = str(skill.get("kind", ""))
	if kind != "":
		return kind
	if str(skill.get("target", "")) == "allies":
		return "allies"
	return str(skill.get("type", "physical"))


static func kind_def(skill: Dictionary) -> Dictionary:
	return _map("kinds").get(kind_of(skill), {})


static func element_def(id: String) -> Dictionary:
	return _map("elements").get(id, {})


## The effect and tint of a status: its own row, else the general good / bad one.
static func status_def(id: String) -> Dictionary:
	var rows: Dictionary = _map("statuses")
	if rows.has(id):
		return rows[id]
	return rows.get("_bad" if StatusEffectsScript.is_negative(id) else "_good", {})


static func effect_def(id: String) -> Dictionary:
	return _map("effects").get(id, {})


# --- What the controller reports ------------------------------------------------------------

func cast(unit, skill: Dictionary, actor: Dictionary) -> void:
	var el: Dictionary = element_def(element_of(skill, actor))
	var k: Dictionary = kind_def(skill)
	if str(k.get("cast", "")) == "":
		return
	play(str(k["cast"]), unit, str(el.get("color", k.get("color", ""))))


## Remembers what is about to hit `unit`; the picture waits for impact(), which the controller
## calls when the hurt motion plays.
func prime(unit, skill: Dictionary, actor: Dictionary, crit: bool = false) -> void:
	if unit == null:
		return
	var k: Dictionary = kind_def(skill)
	var element: String = element_of(skill, actor)
	var ids: Array = []
	if bool(k.get("weapon", false)):
		ids.append([hit_id(skill, actor), ""])
	if not element_def(element).is_empty():
		ids.append([str(element_def(element)["impact"]), str(element_def(element).get("color", ""))])
	elif str(k.get("impact", "")) != "":
		ids.append([str(k["impact"]), str(k.get("color", ""))])
	if crit:
		ids.append([str(_map("moments").get("crit", "")), ""])
	_primed[unit.get_instance_id()] = ids


## Damage from the statuses the unit carries (bleed, blight, burn) at the start of its turn.
func prime_statuses(unit) -> void:
	if unit == null:
		return
	var ids: Array = []
	for id in _map("ticks"):
		if StatusEffectsScript.has(unit.data, str(id)):
			ids.append([str(_map("ticks")[id]), str(status_def(str(id)).get("color", ""))])
	if not ids.is_empty():
		_primed[unit.get_instance_id()] = ids


func impact(unit, lost: int, crit: bool, dead: bool) -> void:
	if unit == null:
		return
	var ids: Array = _primed.get(unit.get_instance_id(), [])
	_primed.erase(unit.get_instance_id())
	var moments: Dictionary = _map("moments")
	if lost > 0:
		if ids.is_empty():
			ids = [[str(_map("hits").get("default", "")), ""]]
		for e in ids:
			play(str(e[0]), unit, str(e[1]))
		if crit:
			play(str(moments.get("crit", "")), unit)
	if dead:
		play(str(moments.get("death", "")), unit)


## A heal, buff or stress relief landing on `unit`.
func support(unit, skill: Dictionary) -> void:
	var k: Dictionary = kind_def(skill)
	if unit != null and str(k.get("impact", "")) != "":
		play(str(k["impact"]), unit, str(k.get("color", "")))


func status(unit, id: String) -> void:
	var d: Dictionary = status_def(id)
	if unit != null and not d.is_empty():
		play(str(d.get("effect", "")), unit, str(d.get("color", "")))


func moment(id: String, unit) -> void:
	if unit != null:
		play(str(_map("moments").get(id, "")), unit)


# --- Drawing ----------------------------------------------------------------------------------

## Plays effect `id` over `unit`, tinted `tint` (html; "" = the effect's own colour).
func play(id: String, unit, tint: String = "") -> void:
	var def: Dictionary = effect_def(id)
	if def.is_empty() or unit == null or not is_inside_tree() or not unit.is_visible_in_tree():
		return
	var col := Color.html(tint if tint != "" else str(def.get("color", "#ffffff")))
	var box: Rect2 = unit.art_rect() if unit.has_method("art_rect") else unit.get_global_rect()
	if box.size.y <= 0.0:
		return
	var holder := Node2D.new()
	holder.position = get_global_transform().affine_inverse() * box.get_center()
	# +x in the data is "away from whoever struck": right for a hero, left for an enemy.
	var s: float = box.size.y / REF_HEIGHT
	holder.scale = Vector2(s if bool(unit.is_hero) else -s, s)
	add_child(holder)
	while get_child_count() > MAX_ALIVE:
		var old: Node = get_child(0)
		remove_child(old)
		old.queue_free()
	var speed: float = Settings.combat_speed()
	var life: float = 0.0
	if Settings.reduced_motion():
		life = _still_glow(holder, col)
	else:
		for k in def.get("layers", []).size():
			life = maxf(life, _layer(holder, def["layers"][k], "%s/%d" % [id, k], col, speed))
	var t := holder.create_tween()
	t.tween_interval(life / speed + 0.05)
	t.tween_callback(holder.queue_free)


func alive() -> int:
	return get_child_count()


## "Reducir movimiento": no particles, only a dim glow that fades where it stands.
func _still_glow(holder: Node2D, col: Color) -> float:
	var s := _sprite("soft", holder, not _dark(col))
	s.modulate = Color(col, 0.34)
	s.scale = Vector2.ONE * (210.0 / s.texture.get_width())
	var t := s.create_tween()
	t.tween_property(s, "modulate:a", 0.0, 0.5 / Settings.combat_speed())
	return 0.5


static func _dark(col: Color) -> bool:
	return col.get_luminance() < 0.14


func _sprite(tex: String, parent: Node2D, add: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = FxTextures.get_tex(tex)
	if add:
		s.material = _additive()
	parent.add_child(s)
	return s


func _additive() -> CanvasItemMaterial:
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


static func _v(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	return Vector2(float(value[0]), float(value[1])) if value is Array and value.size() == 2 else fallback


## Adds one layer; returns when it is over (seconds at normal speed).
func _layer(holder: Node2D, l: Dictionary, key: String, tint: Color, speed: float) -> float:
	var delay: float = float(l.get("delay", 0.0))
	var life: float = float(l.get("life", 0.5))
	match str(l.get("type", "")):
		"particles":
			_particles(holder, l, key, tint, speed, delay, life)
			return delay + life * 2.0
		"glow":
			_glow(holder, l, tint, speed, delay, life)
		"slash", "bolt":
			var d := Stroke.new()
			d.setup(l, paint(str(l.get("color", "@")), tint), paint(str(l.get("core", "@light")), tint), _rng)
			d.position = _v(l.get("at"))
			d.modulate.a = 0.0 if delay > 0.0 else 1.0
			if bool(l.get("add", true)):
				d.material = _additive()
			holder.add_child(d)
			var t := d.create_tween().set_speed_scale(speed)
			if delay > 0.0:
				t.tween_interval(delay)
				t.tween_callback(func(): d.modulate.a = 1.0)
			t.tween_method(d.advance, 0.0, 1.0, life)
	return delay + life


func _particles(holder: Node2D, l: Dictionary, key: String, tint: Color, speed: float, delay: float, life: float) -> void:
	var p := CPUParticles2D.new()
	p.texture = FxTextures.get_tex(str(l.get("tex", "soft")))
	p.position = _v(l.get("at"))
	p.amount = int(l.get("n", 8))
	p.lifetime = life
	p.lifetime_randomness = float(l.get("vary", 0.35))
	p.one_shot = true
	p.explosiveness = float(l.get("burst", 0.9))
	p.speed_scale = speed
	p.use_fixed_seed = true
	p.seed = _rng.randi()
	var area: Vector2 = _v(l.get("area"))
	if float(l.get("ring", 0.0)) > 0.0:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
		p.emission_sphere_radius = float(l["ring"])
	elif area != Vector2.ZERO:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = area / 2.0
	p.direction = Vector2.from_angle(deg_to_rad(float(l.get("dir", -90))))
	p.spread = float(l.get("spread", 180))
	var sp: Vector2 = _v(l.get("speed"))
	p.initial_velocity_min = sp.x
	p.initial_velocity_max = sp.y
	p.gravity = _v(l.get("grav"))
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
	var px: Vector2 = _v(l.get("size"), Vector2(8, 16)) / float(p.texture.get_height())
	p.scale_amount_min = px.x
	p.scale_amount_max = px.y
	p.scale_amount_curve = _curve(str(l.get("grow", "shrink")))
	p.color_ramp = _ramp(l.get("colors", ["@"]), key, tint)
	if bool(l.get("add", false)):
		p.material = _additive()
	p.emitting = false
	holder.add_child(p)
	if delay <= 0.0:
		p.emitting = true
	else:
		var t := p.create_tween()
		t.tween_interval(delay / speed)
		t.tween_callback(func(): p.emitting = true)


func _glow(holder: Node2D, l: Dictionary, tint: Color, speed: float, delay: float, life: float) -> void:
	var s := _sprite(str(l.get("tex", "soft")), holder, bool(l.get("add", true)))
	s.position = _v(l.get("at"))
	s.rotation_degrees = float(l.get("rot", 0.0))
	var stretch: Vector2 = _v(l.get("stretch"), Vector2.ONE)
	var px: Vector2 = _v(l.get("size"), Vector2(60, 180)) / float(s.texture.get_width())
	var col: Color = paint(str(l.get("color", "@")), tint)
	s.scale = stretch * px.x
	s.modulate = Color(col, 0.0)
	var t := s.create_tween().set_speed_scale(speed)
	if delay > 0.0:
		t.tween_interval(delay)
	var rise: float = life * float(l.get("rise", 0.12))
	t.tween_property(s, "modulate:a", col.a, maxf(rise, 0.01))
	t.parallel().tween_property(s, "scale", stretch * px.y, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if l.has("move"):
		t.parallel().tween_property(s, "position", s.position + _v(l["move"]), life)
	if l.has("spin"):
		t.parallel().tween_property(s, "rotation_degrees", s.rotation_degrees + float(l["spin"]), life)
	t.parallel().tween_property(s, "modulate:a", 0.0, life - rise).set_delay(rise).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


static func _ramp(colors: Array, key: String, tint: Color) -> Gradient:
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
static func _curve(id: String) -> Curve:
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


## A drawn stroke: a crescent slash (or several, a claw), or a jagged bolt.
class Stroke extends Node2D:
	var _l: Dictionary
	var _col: Color
	var _core: Color
	var _rng: RandomNumberGenerator
	var _t: float = 0.0
	var _paths: Array = []
	var _jag: int = -1

	func setup(l: Dictionary, col: Color, core: Color, rng: RandomNumberGenerator) -> void:
		_l = l
		_rng = rng
		_col = col
		_core = core
		rotation_degrees = float(l.get("rot", 0.0)) + rng.randf_range(-6.0, 6.0)

	func advance(t: float) -> void:
		_t = t
		if str(_l.get("type", "")) == "bolt":
			# A new crooked path a few times over its life: the flicker of a real one.
			var j: int = int(t * float(_l.get("flicks", 4)))
			if j != _jag:
				_jag = j
				_crook()
		queue_redraw()

	func _crook() -> void:
		_paths = []
		var from: Vector2 = Vector2(float(_l.get("from", [0, -260])[0]), float(_l.get("from", [0, -260])[1]))
		var main: PackedVector2Array = _jagged(from, Vector2(_rng.randf_range(-14, 14), float(_l.get("to", 70))), 11, 26.0)
		_paths.append(main)
		for k in int(_l.get("branches", 3)):
			var a: Vector2 = main[_rng.randi_range(2, main.size() - 3)]
			_paths.append(_jagged(a, a + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(20, 80)), 5, 12.0))

	func _jagged(a: Vector2, b: Vector2, n: int, amp: float) -> PackedVector2Array:
		var out := PackedVector2Array([a])
		var side: Vector2 = (b - a).orthogonal().normalized()
		for k in range(1, n):
			out.append(a.lerp(b, float(k) / n) + side * _rng.randf_range(-amp, amp))
		out.append(b)
		return out

	func _draw() -> void:
		if str(_l.get("type", "")) == "bolt":
			_draw_bolt()
		else:
			_draw_slashes()

	func _draw_bolt() -> void:
		var fade: float = 1.0 - _t * _t
		for k in _paths.size():
			var w: float = float(_l.get("width", 5.0)) * (1.0 if k == 0 else 0.45)
			draw_polyline(_paths[k], Color(_col, _col.a * 0.16 * fade), w * 5.0, true)
			draw_polyline(_paths[k], Color(_col, _col.a * 0.45 * fade), w * 2.2, true)
			draw_polyline(_paths[k], Color(_core, fade), w * 0.8, true)

	## Each slash is a thin crescent that is drawn from one end to the other, then fades.
	func _draw_slashes() -> void:
		var n: int = int(_l.get("count", 1))
		var length: float = float(_l.get("len", 200.0))
		var width: float = float(_l.get("width", 16.0))
		var bend: float = float(_l.get("bend", 34.0))
		var gap: float = float(_l.get("gap", 26.0))
		for k in n:
			var t: float = clampf((_t - 0.06 * k) / (1.0 - 0.06 * k), 0.0, 1.0)
			var head: float = clampf(t / 0.35, 0.0, 1.0)
			var tail: float = clampf((t - 0.3) / 0.7, 0.0, 1.0)
			var fade: float = 1.0 - tail * tail
			var off := Vector2(0, (k - (n - 1) / 2.0) * gap)
			_crescent(off, length, width * 2.4, bend, tail * 0.8, head, Color(_col, _col.a * 0.75 * fade))
			_crescent(off, length, width * 0.6, bend, tail * 0.8, head, Color(_core, _core.a * fade))

	## One coat: opaque along the spine, fading out to both edges and to the tips.
	func _crescent(off: Vector2, length: float, width: float, bend: float, from: float, to: float, col: Color) -> void:
		if to - from < 0.04 or col.a < 0.01:
			return
		var steps: int = 16
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for i in steps + 1:
			var along: float = float(i) / steps
			var u: float = lerpf(from, to, along)
			var spine := off + Vector2((u - 0.5) * length, -bend * (1.0 - pow(2.0 * u - 1.0, 2.0)))
			var w: float = width * 0.5 * sin(PI * along) * (0.5 + 0.5 * along)
			points.append_array([spine - Vector2(0, w), spine, spine + Vector2(0, w)])
			colors.append_array([Color(col, 0.0), Color(col, col.a * sin(PI * clampf(along, 0.03, 0.97))), Color(col, 0.0)])
			if i > 0:
				var k: int = i * 3
				indices.append_array([k - 3, k - 2, k, k - 2, k + 1, k, k - 2, k - 1, k + 1, k - 1, k + 2, k + 1])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
