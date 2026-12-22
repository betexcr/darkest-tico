extends Control

## The season over the town (P9-72): during the Temporada de lluvias the plaza goes cool and
## wet, with rain, ripples on the ground and low mist. What a season does is data
## (data/atmosphere.json `town.seasons`); any other week this node is empty. It sits between
## the town and the menus, never over them, and never takes the mouse.
##   var w = TownWeather.new(); hub.add_child(w); w.show_season(GameState.active_modifier())

const AtmosphereScript := preload("res://scripts/ui/atmosphere.gd")
const FxParticles := preload("res://scripts/ui/fx_particles.gd")
const FxTextures := preload("res://scripts/ui/fx_textures.gd")
const WeatherLayer := preload("res://scripts/ui/weather_layer.gd")

const MIST := """
shader_type canvas_item;
uniform vec4 color : source_color = vec4(1.0);
uniform vec2 speed = vec2(0.0);
uniform float low = 0.0;
void fragment() {
	float fog = texture(TEXTURE, UV * vec2(1.6, 0.9) + speed * TIME).r * 0.6
		+ texture(TEXTURE, UV * vec2(3.1, 1.7) - speed * TIME * 0.7 + 0.37).r * 0.4;
	fog = smoothstep(0.3, 0.85, fog) * mix(1.0, smoothstep(0.3, 0.9, UV.y), low);
	COLOR = vec4(color.rgb, color.a * fog);
}
"""

var season: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	Settings.changed.connect(func(k: String, _v): if k == "reduced_motion": _build())


func show_season(modifier: Dictionary) -> void:
	season = str(modifier.get("id", ""))
	_build()


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var d: Dictionary = AtmosphereScript.season_def(season)
	if d.is_empty():
		return
	# The painted buildings have their own shader and ignore modulate, so the cold light is
	# multiplied over the whole town.
	var tint := ColorRect.new()
	tint.name = "Tint"
	tint.color = Color.html(str(d.get("tint", "#ffffff")))
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	tint.material = mul
	_fill(tint)
	var m: Dictionary = d.get("mist", {})
	if not m.is_empty():
		var mist := TextureRect.new()
		mist.name = "Mist"
		mist.texture = FxTextures.get_tex("mist")
		mist.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mist.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var sh := Shader.new()
		sh.code = MIST
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("color", Color.html(str(m["color"])))
		mat.set_shader_parameter("low", float(m.get("low", 0.0)))
		mat.set_shader_parameter("speed", Vector2.ZERO if Settings.reduced_motion() else FxParticles.pair(m.get("speed")))
		mist.material = mat
		_fill(mist)
	var rain := WeatherLayer.new()
	rain.name = "Weather"
	rain.ground = 0.16
	_fill(rain)
	rain.set_layers(d.get("weather", []))


func _fill(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
