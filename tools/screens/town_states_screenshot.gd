extends SceneTree

## Renders the town in its three states and mixed (P9-42), for review.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/town_states_screenshot.gd -- <out_dir> [--size 1920x1080] [--text 1.3]
## Saves rundown, repaired, thriving, mixed (thriving beside run-down), mixed_hover, rain (the
## Temporada de lluvias over the mixed town) and moment (an upgrade just bought) as town_<name>.png.

const Growth := preload("res://scripts/domain/town_growth.gd")
const Upgrades := preload("res://scripts/domain/building_upgrades.gd")

var out_dir: String = "user://"
var hub: Control = null


func _initialize() -> void:
	_run.call_deferred()


func _snap(file: String, frames: int = 12) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join("town_%s.png" % file))


func _move(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	root.push_input(ev)


## Every building of `states` at that state, with `regions` regions cleared.
func _put(gs: Node, states: Dictionary, regions: int) -> void:
	gs.building_levels = {}
	for bid in Upgrades.building_ids():
		var of: int = int(Growth.progress(bid, {}, {})["of"])
		var left: int = Growth.needed(str(states.get(bid, states.get("*", "rundown"))), of)
		gs.building_levels[bid] = {}
		for t in Upgrades.tracks(bid):
			var n: int = mini(left, Upgrades.max_level(t))
			gs.building_levels[bid][t["id"]] = n
			left -= n
	gs.regions_cleared = {}
	for id in Growth.regular_regions().slice(0, regions):
		gs.regions_cleared[id] = {"aprendiz": 1}


func _open(gs: Node) -> void:
	if hub != null:
		hub.queue_free()
		await process_frame
	load("res://scripts/hacienda/town_look.gd")._seen = {}
	hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	_move(Vector2(440, 85))


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0]
	await process_frame
	root.size = Vector2i(1280, 720)
	var i: int = args.find("--size")
	if i >= 0:
		root.size = Vector2i(int(args[i + 1].split("x")[0]), int(args[i + 1].split("x")[1]))
	i = args.find("--text")
	if i >= 0:
		root.get_node("Settings").set_value("text_scale", float(args[i + 1]))
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.active_event_id = ""
	gs.colones = 9000
	gs.reliquias = 40
	var mixed: Dictionary = {"pulperia": "thriving", "iglesia": "thriving", "guardabosques": "thriving", "terminal": "repaired", "clinica": "repaired", "*": "rundown"}
	for row in [["rundown", {"*": "rundown"}, 0], ["repaired", {"*": "repaired"}, 2], ["thriving", {"*": "thriving"}, 5], ["mixed", mixed, 3]]:
		_put(gs, row[1], row[2])
		await _open(gs)
		await _snap(row[0])
	_move(hub._buildings["taller"].get_global_rect().get_center())
	await create_timer(0.3).timeout
	await _snap("mixed_hover")
	_move(Vector2(440, 85))
	gs.reliquias = 40
	hub.open_building("cantina")
	for n in 3:
		for t in Upgrades.tracks("cantina"):
			gs.buy_upgrade("cantina", t["id"])
	hub._refresh()
	hub.close_building()
	await create_timer(1.2).timeout
	await _snap("moment", 1)
	_put(gs, mixed, 3)
	await _open(gs)
	hub.get_node("TownWeather").show_season({"id": "temporada_de_lluvias"})
	await create_timer(1.0).timeout
	await _snap("rain")
	print("saved to ", out_dir)
	quit(0)
