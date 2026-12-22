extends SceneTree

## Renders the P9 fight systems for review: an announced attack (P9-21).
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/fight_systems_screenshot.gd -- <out_dir>
## Saves <out_dir>/fight_announce.png (the danger sign and the enemy panel) and
## fight_announce_tip.png (the sign's tooltip).

var _out: String = "user://"
var gs


func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join(name))


## The expedition screen in the first room of `kind` ("combat" | "boss"), at the first hero's turn.
func _fight(region: String, kind: String) -> Node:
	seed(7)
	gs.reset_party_from_catalog()
	gs.start_mission(region)
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	for id in gs.mission_nodes_index:
		var nd: Dictionary = gs.mission_nodes_index[id]
		if (bool(nd.get("is_boss", false)) if kind == "boss" else (str(nd.get("type", "")) == "combat" and not bool(nd.get("is_elite", false)) and not bool(nd.get("is_boss", false)))):
			screen._start_combat(str(id))
			break
	for i in 1500:
		await process_frame
		if not screen._combat.active_hero().is_empty():
			break
	return screen


func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	await process_frame
	root.size = Vector2i(1280, 720)
	gs = root.get_node("GameState")
	var screen = await _fight("res://data/regions/sotanos.json", "boss")
	var cc = screen._combat
	cc._round = 3
	var boss: Dictionary = cc.enemies.filter(func(e): return str(e["id"]) == "mayordomo_hundido")[0]
	cc._announce_next(boss)
	screen._show_enemy_info(boss)
	await _shot("fight_announce.png")
	screen._hide_enemy_info()
	var badge: Control = cc._unit_for_enemy(boss)._status_row.get_child(0)
	var parts: PackedStringArray = badge.tooltip_text.split("\n")
	var card: Control = load("res://scripts/ui/tooltip_card.gd").text_card(parts[0], [], Array(parts.slice(1)))
	card.position = Vector2(420, 60)
	screen.add_child(card)
	await _shot("fight_announce_tip.png")
	screen.queue_free()
	await process_frame
	print("saved to ", _out)
	quit(0)
