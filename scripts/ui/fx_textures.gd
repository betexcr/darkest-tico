extends RefCounted

## Small white textures for particles and light (P9-70, P9-72), painted by code the first time
## each one is asked for and shared from then on: no art files, no imports. Every shape is
## white, so the colour comes from the particle or node that uses it.
##   FxTextures.get_tex("puff")
## Ids: soft, spark, ring, beam, puff, shard, drop, rock, star, leaf, flake, rain, ripple, mist (tiles).

const IDS := ["soft", "spark", "ring", "beam", "puff", "shard", "drop", "rock", "star", "leaf", "flake", "rain", "ripple", "mist"]

static var _cache: Dictionary = {}


static func get_tex(id: String) -> Texture2D:
	if not _cache.has(id):
		_cache[id] = _make(id)
	return _cache[id]


static func _make(id: String) -> Texture2D:
	match id:
		"soft":
			return _radial([[0.0, 1.0], [0.25, 0.62], [0.55, 0.2], [1.0, 0.0]], 64, 64)
		"spark":
			# A bright grain with a tail: narrow, tall, brightest in the middle.
			return _radial([[0.0, 1.0], [0.35, 0.75], [1.0, 0.0]], 12, 48)
		"ring":
			return _ring(128)
		"beam":
			return _painted(32, 64, _beam)
		"puff":
			return _puff(64)
		"shard":
			return _painted(20, 40, _shard)
		"drop":
			return _painted(14, 32, _drop)
		"rock":
			return _painted(26, 26, _rock)
		"star":
			return _painted(40, 40, _star)
		"leaf":
			return _painted(18, 32, _leaf)
		"flake":
			return _painted(14, 14, _flake)
		"rain":
			return _painted(5, 72, _rain)
		"ripple":
			return _painted(72, 24, _ripple)
		"mist":
			return _mist(256)
	push_error("FxTextures: unknown texture '%s'" % id)
	return _radial([[0.0, 1.0], [1.0, 0.0]], 16, 16)


## Radial gradient; `stops` is [[offset, alpha], …] from the centre to the edge.
static func _radial(stops: Array, w: int, h: int) -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(s): return float(s[0])))
	g.colors = PackedColorArray(stops.map(func(s): return Color(1, 1, 1, float(s[1]))))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = w
	t.height = h
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


## `alpha` is func(p: Vector2) -> float, p in -1..1 on both axes.
static func _painted(w: int, h: int, alpha: Callable) -> Texture2D:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			# Four samples a pixel: smooth edges on shapes this small.
			var a: float = 0.0
			for s in [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
				var p := Vector2((x + s.x) / w * 2.0 - 1.0, (y + s.y) / h * 2.0 - 1.0)
				a += clampf(float(alpha.call(p * 1.12)), 0.0, 1.0) / 4.0  # a clear margin around the shape
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## A ring brushed by hand: noise makes it thicker here and nearly gone there.
static func _ring(n: int) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 4  # structural
	noise.frequency = 0.035
	noise.fractal_octaves = 3
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var r: float = (Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE).length()
			if r < 0.55 or r > 1.0:
				continue
			var v: float = 0.5 + 0.5 * noise.get_noise_2d(x, y)
			var line: float = exp(-pow((r - 0.86) / (0.028 + 0.05 * v), 2.0))
			var haze: float = 0.28 * smoothstep(0.55, 0.86, r) * smoothstep(1.0, 0.88, r)
			img.set_pixel(x, y, Color(1, 1, 1, clampf((line * (0.25 + 1.0 * v) + haze * v) * smoothstep(1.0, 0.94, r), 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## A shaft of light: soft sides, fading out at both ends.
static func _beam(p: Vector2) -> float:
	var side: float = 1.0 - absf(p.x)
	var end: float = smoothstep(-1.0, -0.6, p.y) * smoothstep(1.0, 0.55, p.y)
	return side * side * end


static func _shard(p: Vector2) -> float:
	# A long uneven crystal, one face lighter than the other.
	var half: float = 0.75 * minf((p.y + 1.0) * 1.6, 1.0 - p.y)
	if absf(p.x) > half:
		return 0.0
	return 0.95 if p.x < half * 0.2 else 0.6


static func _drop(p: Vector2) -> float:
	# A tear: a round head (the way it flies, +y) and a tail that thins out.
	if p.y > 0.45:
		return 1.0 if Vector2(p.x, (p.y - 0.45) / 0.5).length() < 0.95 else 0.0
	var half: float = 0.95 * pow(clampf((p.y + 1.0) / 1.45, 0.0, 1.0), 1.6)
	return (0.35 + 0.65 * clampf((p.y + 1.0) / 1.45, 0.0, 1.0)) if absf(p.x) < half else 0.0


static func _rock(p: Vector2) -> float:
	# A five-sided chip with one shaded face.
	for c in [[0.3, 0.8], [1.45, 0.7], [2.5, 0.92], [3.75, 0.72], [5.0, 0.85]]:
		if p.dot(Vector2.from_angle(c[0])) > c[1]:
			return 0.0
	return 1.0 if p.x * 0.8 + p.y < 0.1 else 0.6


static func _star(p: Vector2) -> float:
	# A four-point glint.
	var arms: float = maxf(0.0, 1.0 - absf(p.x)) * exp(-absf(p.y) * 14.0) + maxf(0.0, 1.0 - absf(p.y)) * exp(-absf(p.x) * 14.0)
	return arms + 0.8 * exp(-p.length_squared() * 22.0)


static func _leaf(p: Vector2) -> float:
	var half: float = 0.8 * (1.0 - p.y * p.y)
	if absf(p.x) > half:
		return 0.0
	return 0.55 if absf(p.x) < 0.12 else 0.95


static func _flake(p: Vector2) -> float:
	# An uneven chip of ash.
	return smoothstep(1.0, 0.55, Vector2(p.x * 1.25 + p.y * 0.35, p.y * 1.7 - p.x * 0.2).length())


static func _rain(p: Vector2) -> float:
	# A thin streak, brighter toward the end it falls to.
	return smoothstep(1.0, 0.1, absf(p.x)) * smoothstep(-1.0, 0.7, p.y) * smoothstep(1.0, 0.85, p.y)


static func _ripple(p: Vector2) -> float:
	# A ring on wet ground, seen from the side (the texture is flat), nearer edge brighter.
	return exp(-pow((p.length() - 0.8) / 0.13, 2.0)) * lerpf(0.35, 1.0, smoothstep(-0.8, 0.8, p.y))


## A torn puff of smoke: noise eaten away toward the edge.
static func _puff(n: int) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 7  # structural: the same puff every run
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n * 2.0 - 1.0, (y + 0.5) / n * 2.0 - 1.0)
			var v: float = 0.5 + 0.5 * noise.get_noise_2d(x, y)
			var a: float = smoothstep(0.0, 0.7, (1.0 - p.length()) * 1.15 + (v - 0.5) * 0.9 - 0.12)
			img.set_pixel(x, y, Color(1, 1, 1, a * (0.55 + 0.45 * v) * smoothstep(1.0, 0.8, p.length())))
	return ImageTexture.create_from_image(img)


## Tileable fog in the red channel (the backdrop shader scrolls it).
static func _mist(n: int) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 21  # structural
	noise.frequency = 0.011
	noise.fractal_octaves = 4
	return ImageTexture.create_from_image(noise.get_seamless_image(n, n))
