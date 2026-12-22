extends SceneTree

## The camera on the big moments (P9-71): the pause follows the combat speed, "Reducir
## movimiento" turns it off, `instant` fights never call it, every fighter stays on the stage
## while zoomed (text sizes normal and "Muy grande"), a click lands on the fighter it is over
## before, during and after the zoom, and everything is back in place at the end.
##   godot --headless --path . -s tests/test_combat_camera.gd

var _fail: int = 0
var Cam
var gs
var settings
var _clicked: Array = []


class Recorder extends RefCounted:
	var calls: Array = []
	func moment(id, unit): calls.append([id, unit])


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	Cam = load("res://scripts/combat/combat_camera.gd")
	gs = root.get_node("GameState")
	settings = root.get_node("Settings")
	settings.reset_to_defaults()
	_rules()
	for scale in [1.0, 1.3]:
		await _on_stage(scale)
	await _controller()
	settings.reset_to_defaults()
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _rules() -> void:
	print("Timing and framing")
	for id in ["crit", "al_borde", "phase"]:
		var p: float = Cam.pause_of(id)
		_check(p > 0.1 and p < 1.0, "%s holds the fight %.2f s" % [id, p])
	var one: float = Cam.pause_of("crit")
	settings.set_value("combat_speed", 2.0)
	_check(is_equal_approx(Cam.pause_of("crit"), one / 2.0), "half as long at combat speed ×2")
	settings.set_value("combat_speed", 1.0)
	settings.set_value("reduced_motion", true)
	_check(Cam.pause_of("crit") == 0.0, "no pause with Reducir movimiento")
	settings.set_value("reduced_motion", false)
	_check(Cam.pause_of("nothing") == 0.0, "no pause for an unknown moment")
	var room := Rect2(0, 0, 1000, 400)
	var f: Dictionary = Cam.fit_zoom(Rect2(400, 100, 100, 200), 1.2, room)
	_check(is_equal_approx(f["scale"], 1.2) and f["shift"] == Vector2.ZERO, "in the middle: full zoom, no slide")
	f = Cam.fit_zoom(Rect2(2, 100, 100, 200), 1.2, room)
	_check(is_equal_approx(f["scale"], 1.2) and f["shift"].x > 0.0, "at the left edge it slides right")
	f = Cam.fit_zoom(Rect2(400, 10, 100, 380), 1.2, room)
	_check(f["scale"] < 1.03 and f["scale"] >= 1.0, "as tall as the stage: hardly any zoom")


func _on_stage(text_scale: float) -> void:
	print("On the stage, text size %.1f" % text_scale)
	settings.set_value("text_scale", text_scale)
	gs.reset_party_from_catalog()
	gs.start_mission()
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	var squad: Array = []
	for k in 4:
		squad.append(gs.make_enemy("mandador_en_pena", k + 1))
	screen._spawn_enemies(squad)
	for i in 6:
		await process_frame
	var cam = screen._combat.camera
	var units: Array = screen._hero_units + screen._enemy_units
	for u in units:
		u.clicked.connect(func(x): _clicked.append(x))
	var stage := Rect2(0, 0, 1280, screen.get_node("Stage").size.y)
	var outside: Array = []
	var missed: Array = []
	for u in units:
		var was: Rect2 = Cam._picture_rect(u)
		cam.moment("al_borde", u)
		cam._tween.custom_step(float(Cam.spec("al_borde")["in"]) + 0.01)
		var now: Rect2 = Cam._picture_rect(u)
		if now.size.x < was.size.x or not stage.grow(1.0).encloses(now):
			outside.append("%s %s" % [u.data.get("name", "?"), now])
		# A click where the picture is now, near its edge.
		await _click(u.art_rect().position + u.art_rect().size * Vector2(0.5, 0.05))
		if _clicked != [u]:
			missed.append("during: %s" % u.data.get("name", "?"))
		cam.reset()
		# (Showing a hero's card may change the bottom panel's height, so the place is read again.)
		await _click(u.art_rect().get_center())
		if _clicked != [u] or u.offset_transform_enabled:
			missed.append("after: %s" % u.data.get("name", "?"))
	_check(outside.is_empty(), "zoomed fighters stay on the stage %s" % str(outside))
	_check(missed.is_empty(), "a click hits the fighter it is over, during and after %s" % str(missed))
	var bar: Rect2 = screen.get_node("Stage/TopBar").get_global_rect()
	cam.moment("phase", units[0])
	cam._tween.custom_step(0.3)
	_check(cam.is_zoomed() and screen._bg.scale.x > 1.05, "the scenery zooms")
	_check(screen.get_node("Stage/TopBar").get_global_rect() == bar, "the top bar stays where it was")
	cam._tween.custom_step(5.0)
	await process_frame
	_check(not cam.is_zoomed() and screen._bg.scale == Vector2.ONE and units.all(func(u): return u.modulate == Color.WHITE and not u.offset_transform_enabled),
		"everything is back in place")
	settings.set_value("reduced_motion", true)
	await cam.moment("crit", units[0])
	_check(not cam.is_zoomed() and screen._bg.scale == Vector2.ONE, "Reducir movimiento: nothing moves")
	settings.set_value("reduced_motion", false)
	screen.queue_free()
	await process_frame


func _click(at: Vector2) -> void:
	_clicked = []
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev)
	await process_frame


func _controller() -> void:
	print("What the controller asks for")
	gs.reset_party_from_catalog()
	gs.start_mission()
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	var combat = screen._combat
	var rec := Recorder.new()
	var foe: Dictionary = gs.make_enemy("mandador_en_pena", 1)
	foe["hp"] = 100
	foe["hp_max"] = 100
	foe["phases"] = [{"at_hp_pct": 50, "text": "x"}]
	screen._spawn_enemies([foe])
	combat.camera = rec
	combat.party = gs.party
	combat.enemies = [foe]
	combat.hero_units = screen._hero_units
	combat.enemy_units = screen._enemy_units
	var before: Array = combat._enemy_snapshot()
	foe["_crit_hit"] = true
	combat._apply_damage_to_enemy(foe, 60)
	await combat._animate_enemy_changes(before)
	_check(rec.calls.map(func(c): return c[0]) == ["crit", "phase"], "a crit that breaks a phase: %s" % str(rec.calls.map(func(c): return c[0])))
	rec.calls = []
	before = combat._enemy_snapshot()
	combat._apply_damage_to_enemy(foe, 1)
	await combat._animate_enemy_changes(before)
	_check(rec.calls.is_empty(), "an ordinary hit asks for nothing")
	var party_before: Array = combat._party_snapshot()
	combat._apply_damage_to_hero(gs.party[0], 999, false, false)
	await combat._animate_party_changes(party_before)
	_check(rec.calls.size() == 1 and rec.calls[0][0] == "al_borde" and rec.calls[0][1] == screen._hero_units[0], "a hero falling to Al Borde")
	rec.calls = []
	combat.instant = true
	await combat._moment("crit", screen._enemy_units[0])
	_check(rec.calls.is_empty(), "never in an instant fight")
	combat.instant = false
	combat.party = []
	combat.enemies = []
	screen.queue_free()
	await process_frame
