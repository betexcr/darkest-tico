extends Node

## Candlelight and weather on the expedition (P9-72). The backdrop picture gets one shader:
## the region's colour, drifting mist, light from the ground, and a candle that flickers and
## closes in as the Luz drops (one look per tier). The fighters' pictures darken with their
## distance to the candle; names, bars and texts never do. Rain, ash and sparks are two
## WeatherLayers, one behind the fighters and a sparse one in front. Everything is data
## (data/atmosphere.json) and nothing here changes a rule or takes the mouse.
##   atmosphere.setup(screen, bg, behind_after, front_parent, front_after, fighters, stage_height)
##   atmosphere.set_region(id); atmosphere.set_luz(lux); atmosphere.set_fight(true)

const FxParticles := preload("res://scripts/ui/fx_particles.gd")
const FxTextures := preload("res://scripts/ui/fx_textures.gd")
const WeatherLayer := preload("res://scripts/ui/weather_layer.gd")
const LightSystemScript := preload("res://scripts/domain/light_system.gd")
const DATA_PATH := "res://data/atmosphere.json"
## Seconds the light takes to change (a tier crossed, the fight's start).
const CHANGE := 0.9
## The scenery behind the top bar and behind the names and the narration never gets brighter
## than this, so the text on it always reads (tests/test_atmosphere.gd). Dark pictures are
## left as they are.
const TEXT_CAP := 0.4

const SHADER := """
shader_type canvas_item;
uniform vec2 candle = vec2(0.6, 0.6);
uniform float stage = 0.68;
uniform float aspect = 1.78;
uniform float reach = 1.5;
uniform float glow = 0.5;
uniform float dark = 0.6;
uniform float flicker = 0.4;
uniform float moving = 1.0;
uniform float text_cap = 0.4;
uniform vec4 warm : source_color = vec4(1.0, 0.7, 0.35, 1.0);
uniform vec4 grade : source_color = vec4(1.0);
uniform vec4 floor_light : source_color = vec4(0.0);
uniform vec4 mist_color : source_color = vec4(0.0);
uniform float mist_low = 0.0;
uniform vec2 mist_speed = vec2(0.0);
uniform sampler2D mist : repeat_enable, filter_linear;

// The same for the whole picture, so it is worked out once a corner.
varying flat float gust;
varying flat vec2 flame;
varying flat vec2 drift;

void vertex() {
	float t = TIME * moving;
	gust = (sin(t * 7.3) * 0.45 + sin(t * 12.1 + 1.7) * 0.3 + sin(t * 2.3 + 0.6) * 0.25) * flicker;
	flame = candle + vec2(sin(t * 3.1), cos(t * 4.3)) * 0.006 * flicker;
	drift = mist_speed * t;
}

void fragment() {
	vec2 uv = vec2(SCREEN_UV.x, SCREEN_UV.y / stage);
	if (uv.y > 1.02) {
		// Behind the bottom panel: nothing to see, nothing to work out.
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec2 from = (uv - flame) * vec2(aspect / stage, 1.0);
		float d = length(from * vec2(0.62, 0.9)) / (reach * (1.0 + 0.045 * gust));
		float light = 1.0 - smoothstep(0.0, 1.0, d);
		vec3 c = COLOR.rgb * grade.rgb;
		c *= mix(dark, 1.0, light);
		c *= 1.0 + warm.rgb * glow * 1.6 * light * light * (1.0 + 0.16 * gust);
		c += warm.rgb * 0.085 * glow * light * light * (1.0 + 0.16 * gust);
		c += floor_light.rgb * floor_light.a * uv.y * uv.y * uv.y * (0.35 + c * 3.0);
		float fog = texture(mist, uv * vec2(1.1, 0.62) + drift).r * 0.62
			+ texture(mist, uv * vec2(2.3, 1.3) - drift * 0.7 + 0.37).r * 0.38;
		fog = smoothstep(0.28, 0.85, fog) * mix(1.0, smoothstep(0.25, 1.0, uv.y), mist_low);
		// Mist is only seen where there is light to catch it.
		vec3 lit = mist_color.rgb * mix(dark, 1.0, light) * mix(vec3(1.0), 0.6 + warm.rgb * 0.7, light * light * glow);
		c = mix(c, lit, fog * mist_color.a);
		float strip = 1.0 - smoothstep(0.09, 0.24, uv.y) * smoothstep(0.9, 0.72, uv.y);
		float over = sqrt(dot(c * c, vec3(0.2126, 0.7152, 0.0722))) / text_cap;
		COLOR = vec4(c * mix(1.0, 1.0 / sqrt(sqrt(1.0 + over * over * over * over)), strip), COLOR.a);
	}
}
"""

static var _data: Dictionary = {}
static var _shader: Shader = null

var _bg: TextureRect
var _mat: ShaderMaterial
var _back: Control
var _front: Control
var _fighters: Callable
var _stage_height: Callable
## The light now (tweened toward the tier's): reach, glow, dark, fighters, flicker, warm, x, y.
var _now: Dictionary = {}
var _from: Dictionary = {}
var _to: Dictionary = {}
var _tween: Tween
var _luz: int = -1
var _fight: bool = false
var _time: float = 0.0


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


static func region_def(id: String) -> Dictionary:
	return data().get("regions", {}).get(id, {})


static func season_def(id: String) -> Dictionary:
	return data().get("town", {}).get("seasons", {}).get(id, {})


## The candle at this Luz: the tier's row, a little smaller toward the end of the tier.
static func light_at(luz: int, fight: bool) -> Dictionary:
	var light: Dictionary = data()["light"]
	var tier: Dictionary = LightSystemScript.tier(luz)
	var row: Dictionary = light["tiers"].get(str(tier.get("id", "")), light["tiers"]["radiante"])
	var top: int = GameState.light_max()
	for t in LightSystemScript.tiers():
		if int(t["min"]) > int(tier.get("min", 0)):
			top = mini(top, int(t["min"]))
	var left: float = clampf(float(luz - int(tier.get("min", 0))) / maxf(1.0, top - int(tier.get("min", 0))), 0.0, 1.0)
	var at: Array = light["candle"]["fight" if fight else "map"]
	return {"reach": float(row["reach"]) * lerpf(0.9, 1.0, left), "glow": float(row["glow"]), "dark": float(row["dark"]),
		"fighters": maxf(float(row["fighters"]), float(light["min_fighters"])), "flicker": float(row["flicker"]),
		"warm": Color.html(str(row["warm"])), "x": float(at[0]), "y": float(at[1])}


func setup(screen: Control, bg: TextureRect, back_after: Node, front_parent: Control, front_after: Node, fighters: Callable, stage_height: Callable) -> void:
	_bg = bg
	_fighters = fighters
	_stage_height = stage_height
	_mat = make_material()
	bg.material = _mat
	_back = _layer(screen, back_after)
	_back.z_index = bg.z_index
	_front = _layer(front_parent, front_after)
	Settings.changed.connect(func(k: String, _v): if k == "reduced_motion": _still())
	_still()


static func make_material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("mist", FxTextures.get_tex("mist"))
	m.set_shader_parameter("text_cap", TEXT_CAP)
	return m


func _layer(parent: Control, after: Node) -> Control:
	var w := WeatherLayer.new()
	w.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(w)
	parent.move_child(w, after.get_index() + 1)
	return w


## The things that fall in front of and behind the fighters, for the camera's zoom.
func scenery() -> Array:
	return [_back]


func set_region(id: String) -> void:
	var r: Dictionary = region_def(id)
	paint_region(_mat, r)
	var all: Array = r.get("weather", [])
	_back.name = "WeatherBack"
	_front.name = "WeatherFront"
	_back.set_layers(all.filter(func(l): return not bool(l.get("front", false))))
	_front.set_layers(all.filter(func(l): return bool(l.get("front", false))))


static func paint_region(mat: ShaderMaterial, r: Dictionary) -> void:
	var m: Dictionary = r.get("mist", {})
	mat.set_shader_parameter("grade", Color.html(str(r.get("grade", "#ffffff"))))
	mat.set_shader_parameter("floor_light", Color.html(str(r.get("floor", "#00000000"))))
	mat.set_shader_parameter("mist_color", Color.html(str(m.get("color", "#00000000"))))
	mat.set_shader_parameter("mist_low", float(m.get("low", 0.0)))
	mat.set_shader_parameter("mist_speed", FxParticles.pair(m.get("speed")))


func set_luz(luz: int) -> void:
	if luz != _luz:
		_luz = luz
		_aim()


func set_fight(on: bool) -> void:
	if on != _fight:
		_fight = on
		_aim()


## Eases the light toward what the Luz and the scene ask for (at once the first time and with
## "Reducir movimiento").
func _aim() -> void:
	if _luz < 0:
		return
	_to = light_at(_luz, _fight)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _now.is_empty() or Settings.reduced_motion() or not is_inside_tree():
		_blend(1.0)
		return
	_from = _now.duplicate()
	_tween = create_tween()
	_tween.tween_method(_blend, 0.0, 1.0, CHANGE).set_trans(Tween.TRANS_SINE)


func _blend(t: float) -> void:
	if t >= 1.0 or _from.is_empty():
		_now = _to.duplicate()
	else:
		for k in _to:
			_now[k] = lerp(_from[k], _to[k], t)
	for k in ["reach", "glow", "dark", "flicker", "warm"]:
		_mat.set_shader_parameter(k, _now[k])
	_mat.set_shader_parameter("candle", Vector2(_now["x"], _now["y"]))
	_light_fighters()


func _still() -> void:
	_mat.set_shader_parameter("moving", 0.0 if Settings.reduced_motion() else 1.0)


func _process(delta: float) -> void:
	if _now.is_empty() or not _bg.is_visible_in_tree():
		return
	_time += delta
	var h: float = float(_stage_height.call())
	var screen: Vector2 = _bg.get_viewport_rect().size
	_mat.set_shader_parameter("stage", h / screen.y)
	_mat.set_shader_parameter("aspect", screen.x / screen.y)
	if absf(_back.offset_bottom - (h - screen.y)) > 0.5:
		_back.offset_bottom = h - screen.y
	_light_fighters()


## Each fighter's picture: full light beside the candle, the tier's `fighters` far from it.
func _light_fighters() -> void:
	var width: float = _bg.get_viewport_rect().size.x
	var gust: float = 0.0
	if not Settings.reduced_motion():
		gust = (sin(_time * 7.3) * 0.6 + sin(_time * 2.3 + 0.6) * 0.4) * float(_now["flicker"])
	for u in _fighters.call():
		if is_instance_valid(u) and u.is_inside_tree():
			var d: float = absf(u.art_rect().get_center().x / width - float(_now["x"])) / 0.55
			u.set_ambient(fighter_light(_now, d, gust))


## The colour a fighter's picture is multiplied by, `d` = 0 beside the candle, 1 = the far side.
static func fighter_light(light: Dictionary, d: float, gust: float = 0.0) -> Color:
	var near: float = 1.0 - smoothstep(0.0, 1.0, d / maxf(float(light["reach"]), 0.1))
	var v: float = lerpf(float(light["fighters"]), 1.0, near) * (1.0 + 0.025 * gust)
	var warm: Color = Color.WHITE.lerp(light["warm"], 0.16 * near * float(light["glow"]))
	return Color(warm.r * v, warm.g * v, warm.b * v, 1.0)


## What the shader makes of a scenery colour at `uv` of the stage (no flicker, mist at its
## thickest): the same formula in script, for the contrast test.
static func shade(c: Color, uv: Vector2, light: Dictionary, region: Dictionary, aspect: float, stage: float) -> Color:
	var from: Vector2 = (uv - Vector2(light["x"], light["y"])) * Vector2(aspect / stage, 1.0)
	var l: float = 1.0 - smoothstep(0.0, 1.0, (from * Vector2(0.62, 0.9)).length() / float(light["reach"]))
	var grade := Color.html(str(region.get("grade", "#ffffff")))
	var warm: Color = light["warm"]
	var fl := Color.html(str(region.get("floor", "#00000000")))
	var m: Dictionary = region.get("mist", {})
	var mc := Color.html(str(m.get("color", "#00000000")))
	var fog: float = lerpf(1.0, smoothstep(0.25, 1.0, uv.y), float(m.get("low", 0.0))) * mc.a
	var glow: float = float(light["glow"])
	var strip: float = 1.0 - smoothstep(0.09, 0.24, uv.y) * smoothstep(0.9, 0.72, uv.y)
	var out := Color.BLACK
	for k in 3:
		var v: float = c[k] * grade[k] * lerpf(float(light["dark"]), 1.0, l)
		v *= 1.0 + warm[k] * glow * 1.6 * l * l
		v += warm[k] * 0.085 * glow * l * l
		v += fl[k] * fl.a * pow(clampf(uv.y, 0.0, 1.0), 3.0) * (0.35 + v * 3.0)
		var lit: float = mc[k] * lerpf(float(light["dark"]), 1.0, l) * lerpf(1.0, 0.6 + warm[k] * 0.7, l * l * glow)
		out[k] = lerpf(v, lit, fog)
	var over: float = sqrt(out.r * out.r * 0.2126 + out.g * out.g * 0.7152 + out.b * out.b * 0.0722) / TEXT_CAP
	out = out * lerpf(1.0, 1.0 / pow(1.0 + pow(over, 4.0), 0.25), strip)
	return Color(minf(out.r, 1.0), minf(out.g, 1.0), minf(out.b, 1.0))
