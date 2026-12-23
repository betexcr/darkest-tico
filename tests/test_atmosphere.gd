extends SceneTree

## Candlelight and weather (P9-72): every Luz tier and every region has its own look, the light
## follows the Luz, nothing takes the mouse, "Reducir movimiento" stops everything that moves,
## the town only rains in the Temporada de lluvias, and the text over the scenery reads in
## every region at every tier.
##   godot --headless --path . -s tests/test_atmosphere.gd

const Contrast := preload("res://scripts/ui/contrast.gd")
## Texts drawn straight on the scenery: the room and the Luz at the top, names at the bottom.
const TOP_TEXT := {"room": Color(0.95, 0.82, 0.55), "luz": Color(0.875, 0.875, 0.875)}
const LOW_TEXT := {"name": Color(0.9, 0.9, 0.9), "narration": Color(0.95, 0.85, 0.6)}
const STAGE := 0.68
const ASPECT := 1280.0 / 720.0

var _fail: int = 0
var A
var gs
var settings


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	A = load("res://scripts/ui/atmosphere.gd")
	gs = root.get_node("GameState")
	settings = root.get_node("Settings")
	settings.reset_to_defaults()
	_tiers()
	_text()
	await _expedition()
	await _town()
	settings.reset_to_defaults()
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _tiers() -> void:
	print("Luz tiers")
	var last: Dictionary = {}
	for luz in [100, 60, 40, 10, 0]:
		var l: Dictionary = A.light_at(luz, true)
		if not last.is_empty():
			_check(l["reach"] < last["reach"] and l["dark"] < last["dark"] and l["fighters"] < last["fighters"], "Luz %d is darker and closer than the tier above" % luz)
		last = l
	_check(A.light_at(76, true)["reach"] < A.light_at(100, true)["reach"], "the candle also shrinks inside a tier")
	var far: Color = A.fighter_light(A.light_at(0, true), 5.0, 1.0)
	_check(far.get_luminance() >= 0.5, "a fighter far from the candle in the dark keeps half the light (%.2f)" % far.get_luminance())
	var looks: Dictionary = {}
	for r in A.data()["regions"]:
		looks[JSON.stringify(A.region_def(r))] = r
	_check(looks.size() == A.data()["regions"].size(), "every region has its own weather (%d)" % looks.size())


## The brightest text-sized patch of the picture behind the texts, run through the shader's formula.
func _text() -> void:
	print("Text over the scenery")
	for r in A.data()["regions"]:
		var file = JSON.parse_string(FileAccess.get_file_as_string("res://data/regions/%s.json" % r))
		for key in ["background", "combat_background"]:
			var path: String = str(file.get(key, "res://assets/ui_bg/%s.png" % ("combat_bg" if key == "combat_background" else "expedition_bg")))
			if not ResourceLoader.exists(path):
				_check(false, "%s: no picture %s" % [r, path])
				continue
			var img: Image = (load(path) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGB8)
			img.resize(64, 36, Image.INTERPOLATE_BILINEAR)
			var worst: float = 99.0
			var where: String = ""
			for luz in [100, 60, 40, 10, 0]:
				var light: Dictionary = A.light_at(luz, key == "combat_background")
				for band in [[0.02, 0.09, TOP_TEXT], [0.9, 0.99, LOW_TEXT]]:
					for y in range(int(band[0] * STAGE * 36), int(band[1] * STAGE * 36) + 1):
						for x in 64:
							var uv := Vector2((x + 0.5) / 64.0, clampf((y + 0.5) / 36.0 / STAGE, band[0], band[1]))
							var bg: Color = A.shade(img.get_pixel(x, y), uv, light, A.region_def(r), ASPECT, STAGE).darkened(0.25)
							for t in band[2]:
								var c: float = Contrast.ratio(band[2][t], bg)
								if c < worst:
									worst = c
									where = "%s, Luz %d, x %.2f y %.2f" % [t, luz, uv.x, uv.y]
			_check(worst >= Contrast.BODY, "%s %s: %.1f:1 at worst (%s)" % [r, key, worst, where])


func _expedition() -> void:
	print("On an expedition")
	gs.reset_party_from_catalog()
	gs.start_mission("res://data/regions/bosque.json")
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	for k in 3:
		await process_frame
	var back: Control = screen.get_node("WeatherBack")
	var front: Control = screen.get_node("Stage/WeatherFront")
	_check(screen._bg.material is ShaderMaterial, "the scenery has the candle's shader")
	_check(back.get_child_count() == 2 and back.get_child(0).emitting, "drizzle and leaves fall in the forest")
	for c in [back, front]:
		_check(c.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s lets clicks through" % c.name)
	_check(absf(back.size.y - screen.get_node("Stage").size.y) < 2.0, "the weather stops at the panel's edge")
	_check(back.z_index < 0 and front.get_index() < screen._combat.fx.get_index(), "behind the fighters / under the hits")
	var was: float = screen._bg.material.get_shader_parameter("reach")
	gs.mission_light = 10
	screen._refresh_all()
	_check(is_equal_approx(screen._bg.material.get_shader_parameter("reach"), was), "a tier change eases in")
	await create_timer(1.3).timeout
	_check(is_equal_approx(screen._bg.material.get_shader_parameter("reach"), A.light_at(10, false)["reach"]), "and lands on the tier's light")
	var hero = screen._hero_units[0]
	_check(hero._sprite.self_modulate != Color.WHITE and hero._name_label.self_modulate == Color.WHITE and hero.modulate == Color.WHITE, "the picture darkens, the name and the bars don't")
	settings.set_value("reduced_motion", true)
	await process_frame
	_check(back.get_child_count() == 0 and front.get_child_count() == 0, "Reducir movimiento: no particles")
	_check(screen._bg.material.get_shader_parameter("moving") == 0.0, "Reducir movimiento: no flicker, still mist")
	gs.mission_light = 90
	screen._refresh_all()
	_check(is_equal_approx(screen._bg.material.get_shader_parameter("dark"), A.light_at(90, false)["dark"]), "Reducir movimiento: the light still follows the Luz, at once")
	settings.set_value("reduced_motion", false)
	await process_frame
	_check(back.get_child_count() == 2, "and it all comes back")
	screen.queue_free()
	await process_frame


func _town() -> void:
	print("In town")
	var modifiers = load("res://scripts/domain/modifiers.gd")
	for season in ["", "temporada_de_lluvias"]:
		if season == "":
			modifiers.clear_override()
		else:
			modifiers.set_override([season])
		var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
		root.add_child(hub)
		await process_frame
		var w: Control = hub.get_node("TownWeather")
		if season == "":
			_check(w.get_child_count() == 0, "an ordinary week is dry")
		else:
			_check(w.get_node("Weather").get_child_count() == 3, "the Temporada de lluvias rains")
			_check(w.get_index() == hub.get_node("Town").get_index() + 1, "over the town, under every menu")
			var all: Array = [w] + w.get_children()
			_check(all.all(func(c): return c.mouse_filter == Control.MOUSE_FILTER_IGNORE), "the buildings stay clickable")
			settings.set_value("reduced_motion", true)
			await process_frame
			_check(w.get_node("Weather").get_child_count() == 0 and w.has_node("Tint"), "Reducir movimiento: grey and still, no rain")
			settings.set_value("reduced_motion", false)
		hub.queue_free()
		await process_frame
	modifiers.clear_override()
