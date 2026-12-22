extends SceneTree

## The town changes as you improve it (P9-42, doc 02 §1.1; data/town_growth.json,
## scripts/domain/town_growth.gd, scripts/hacienda/town_look.gd): the state of each building, its
## picture (a missing one falls back to the painting's own), the same place and clickable shape in every
## state, what region clears add, and the moment an upgrade is bought.
##   godot --headless --path . -s tests/test_town_look.gd

const Growth := preload("res://scripts/domain/town_growth.gd")
const Upgrades := preload("res://scripts/domain/building_upgrades.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")

var _fail: int = 0
var gs
var Look  # loaded once the autoloads are there
var Decor
var hub: Control = null


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	gs = root.get_node("GameState")
	Look = load("res://scripts/hacienda/town_look.gd")
	Decor = load("res://scripts/hacienda/town_decor.gd")
	gs.reset_party_from_catalog()
	gs.active_event_id = ""
	_rules()
	await _pictures()
	await _shapes()
	await _moment()
	await _regions()
	await _reduced()
	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)


## `n` levels bought at `bid`, spread over its tracks.
func _levels(bid: String, n: int) -> Dictionary:
	var out: Dictionary = {}
	for t in Upgrades.tracks(bid):
		var k: int = mini(n, Upgrades.max_level(t))
		out[str(t["id"])] = k
		n -= k
	return {bid: out}


func _cleared(n: int) -> Dictionary:
	var out: Dictionary = {}
	for id in Growth.regular_regions().slice(0, n):
		out[id] = {"aprendiz": 1}
	return out


func _rules() -> void:
	print("States")
	for bid in Upgrades.building_ids():
		var of: int = int(Growth.progress(bid, {}, {})["of"])
		var a: int = Growth.needed(Growth.REPAIRED, of)
		var b: int = Growth.needed(Growth.THRIVING, of)
		var got: Array = []
		for n in of + 1:
			got.append(Growth.state_of(bid, _levels(bid, n), {}))
		_check(1 <= a and a < b and b <= of and got[0] == Growth.RUNDOWN and got[a - 1] == Growth.RUNDOWN and got[a] == Growth.REPAIRED
			and got[b - 1] == Growth.REPAIRED and got[b] == Growth.THRIVING and got[of] == Growth.THRIVING,
			"%s: %d levels, repaired at %d, thriving at %d" % [bid, of, a, b])
	_check(Growth.needed(Growth.REPAIRED, 9) == ceili(9 * BalanceScript.num("town.repaired_share")), "the thresholds come from balance.json, rounded up")
	_check(Growth.state_of("cementerio", {}, {}) == Growth.RUNDOWN and Growth.state_of("cementerio", {}, _cleared(5)) == Growth.THRIVING,
		"a building without upgrades follows the regions cleared")
	_check(Growth.state_of("taller", {"taller": "basura"}, {}) == Growth.RUNDOWN, "a broken save entry counts as nothing bought")
	_check(not Growth.regular_regions().has("porton"), "the final region doesn't count")
	_check(Growth.regions_cleared({"sotanos": {"aprendiz": 1}, "porton": {"aprendiz": 1}, "bosque": {}}) == 1, "only regular regions really cleared count")
	var last: int = 0
	for n in range(1, Growth.regular_regions().size() + 1):
		_check(Growth.decor(n).size() > last, "%d region(s) cleared add something to the plaza" % n)
		last = Growth.decor(n).size()
	_check(Growth.decor(0).is_empty(), "nothing hangs before the first region")
	_check("2 mejoras" in Growth.progress_line("feria", _levels("feria", 1), {}), "the page says how much is missing: %s" % Growth.progress_line("feria", _levels("feria", 1), {}))
	_check(not ("mejora" in Growth.progress_line("feria", _levels("feria", 9), {})), "and nothing once it is at its best")


func _open(levels: Dictionary, cleared: Dictionary) -> void:
	gs.building_levels = levels
	gs.regions_cleared = cleared
	if hub != null:
		hub.queue_free()
		await process_frame
		await process_frame
	Look._seen = {}
	hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame


func _all_at(state: String) -> Dictionary:
	var out: Dictionary = {}
	for bid in Upgrades.building_ids():
		out.merge(_levels(bid, Growth.needed(state, int(Growth.progress(bid, {}, {})["of"]))))
	return out


func _pictures() -> void:
	print("Pictures")
	for state in Growth.STATES:
		await _open(_all_at(state), _cleared({Growth.RUNDOWN: 0, Growth.REPAIRED: 2, Growth.THRIVING: 5}[state]))
		var ok: bool = true
		for bid in hub._painted_rects:
			var want: String = Look.art_path(bid, state) if state != Growth.REPAIRED else "%s/%s.png" % [Look.ART_DIR, bid]
			ok = ok and hub._look.state_shown(bid) == state and hub._buildings[bid].texture.resource_path == want
		_check(ok, "%s: every painted building shows that picture" % state)
	# A picture that isn't there: the painting's own stays.
	var b = hub._buildings["cantina"]
	var base: Texture2D = hub._look._base["cantina"]
	hub._look._buildings["nada"] = b
	hub._look._base["nada"] = base
	hub._look._apply("nada", Growth.THRIVING, false)
	_check(b.texture == base, "a state without a picture shows the painting's own")
	hub._look._buildings.erase("nada")
	_check(Look.art_path("cantina", Growth.REPAIRED) == "", "the repaired state has no picture of its own")


## Same rect and same clickable pixels whatever the state, so nothing moves under the mouse.
func _shapes() -> void:
	print("Layout and clicks")
	var rects: Dictionary = {}
	var hits: Dictionary = {}
	for state in Growth.STATES:
		await _open(_all_at(state), {})
		for bid in hub._buildings:
			var b: Control = hub._buildings[bid]
			var map: String = ""
			for y in range(0, int(b.size.y), 9):
				for x in range(0, int(b.size.x), 9):
					map += "1" if b._has_point(Vector2(x, y)) else "0"
			if not rects.has(bid):
				rects[bid] = b.get_rect()
				hits[bid] = map
			elif rects[bid] != b.get_rect() or hits[bid] != map:
				_check(false, "%s keeps its place and its shape when %s" % [bid, state])
	_check(rects.size() == hub._buildings.size(), "%d buildings keep their place and clickable shape in every state" % rects.size())
	for bid in rects:
		_check(hits[bid].count("1") * 5 > hits[bid].length(), "%s can be clicked" % bid)
	# The edges of each state fit the painting: seen only where its own picture is, near its cut-out.
	for bid in hub._painted_rects:
		var a: Image = (hub._look._base[bid] as Texture2D).get_image()
		for state in [Growth.RUNDOWN, Growth.THRIVING]:
			var im: Image = (load(Look.art_path(bid, state)) as Texture2D).get_image()
			var far: int = 0
			for y in range(0, im.get_height(), 3):
				for x in range(0, im.get_width(), 3):
					if im.get_pixel(x, y).a > 0.5 and a.get_pixel(x, y).a < 0.1:
						var near: bool = false
						# (anywhere within 6 px, the reach of town_states.py plus its soft edge)
						for dy in range(-6, 7, 2):
							for dx in range(-6, 7, 2):
								var p: Vector2i = (Vector2i(x + dx, y + dy)).clamp(Vector2i.ZERO, im.get_size() - Vector2i.ONE)
								near = near or a.get_pixelv(p).a >= 0.1
						far += 0 if near else 1
			if far > 0:
				_check(false, "%s %s: %d pixels far outside its outline" % [bid, state, far])


func _moment() -> void:
	print("Buying an upgrade")
	await _open({}, {})
	_check(hub._look.get_node_or_null("Toast") == null, "opening the town announces nothing")
	gs.reliquias = 99
	gs.colones = 99999
	hub.open_building("cantina")
	for t in Upgrades.tracks("cantina"):
		gs.buy_upgrade("cantina", t["id"])
	hub._refresh()
	_check(hub._look.state_shown("cantina") == Growth.RUNDOWN, "with the window open the town waits")
	hub.close_building()
	await process_frame
	_check(hub._look.state_shown("cantina") == Growth.REPAIRED, "closing it shows the repaired Cantina")
	var toast: Control = hub._look.get_node_or_null("Toast")
	_check(toast != null, "with a line over the building")
	if toast != null:
		_check(toast.get_global_rect().end.x <= 900.0 and toast.get_global_rect().position.x >= 0.0, "inside the town, not under the roster")
		_check(toast.mouse_filter == Control.MOUSE_FILTER_IGNORE, "it doesn't take the mouse")
	_check(hub._buildings["cantina"].material.get_shader_parameter("fade") < 1.0, "the picture turns into the new one")
	# The next hub of the same session doesn't announce it again; a cleared region is news.
	gs.regions_cleared = _cleared(2)
	hub.queue_free()
	await process_frame
	hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	_check(hub._look._decor.rows.size() == Growth.decor(2).size() and hub._look._decor._fresh_from == 0, "back from an expedition, the plaza's new lights fade in")
	# Another campaign (earlier week): it just shows.
	gs.week = 0
	gs.building_levels = {}
	hub.queue_free()
	await process_frame
	hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	_check(hub._look.state_shown("cantina") == Growth.RUNDOWN and hub._look.get_node_or_null("Toast") == null, "another campaign shows its own town, without a word")
	gs.week = 1


func _regions() -> void:
	print("Region clears")
	for n in [0, 1, 5]:
		await _open({}, _cleared(n))
		_check(hub._look._decor.rows.size() == Growth.decor(n).size(), "%d cleared: %d things in the plaza" % [n, Growth.decor(n).size()])
	for row in Growth.decor(5):
		if row.has("art"):
			_check(hub._look._decor._art.get(row["art"]) != null, "%s is loaded" % str(row["art"]).get_file())
	var pts: PackedVector2Array = Decor.hang(Vector2(0, 0), Vector2(100, 0), 10.0, 4)
	_check(pts.size() == 5 and is_equal_approx(pts[2].y, 10.0) and pts[4] == Vector2(100, 0), "a string hangs lowest in the middle")
	hub.open_building("feria")
	_check(hub._window.visible, "the decor doesn't get in the way of the buildings")
	hub.close_building()


func _reduced() -> void:
	print("Reduced motion")
	var settings = root.get_node("Settings")
	settings.set_value("reduced_motion", true)
	await _open({}, _cleared(2))
	_check(not hub._look._decor.is_processing(), "lights and paper are still")
	gs.building_levels = _levels("iglesia", 9)
	hub._refresh()
	await process_frame
	_check(hub._buildings["iglesia"].material.get_shader_parameter("fade") == 1.0, "the new picture is there at once")
	_check(hub._look.get_node_or_null("Toast") != null, "and the line still says it")
	settings.set_value("reduced_motion", false)
	_check(hub._look._decor.is_processing(), "switching it off wakes them up")
