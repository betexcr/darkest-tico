extends SceneTree

## Renders the P9 fight systems for review: an announced attack (P9-21),
## a combo ready on the action bar (P9-20), a fight in a special place (P9-22).
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/fight_systems_screenshot.gd -- <out_dir>
## Saves <out_dir>/fight_announce.png (the danger sign and the enemy panel) and
## fight_announce_tip.png (the sign's tooltip), fight_combo.png (the marked skill and its tooltip),
## fight_arena.png (the place's sign and its tooltip).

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
	screen = await _fight("res://data/regions/sotanos.json", "combat")
	cc = screen._combat
	var statuses = load("res://scripts/domain/status_effects.gd")
	for st in ["salado", "fichado", "aturdido", "sangrado", "amarrado"]:
		statuses.apply(cc.enemies[0], st, 3, 1, {"ignore_resist": true})
		load("res://scripts/domain/combos.gd").note_opening(cc.enemies[0], st, 99999, true)
	cc._unit_for_enemy(cc.enemies[0]).refresh()
	screen._on_hero_turn(cc.active_hero())
	for b in screen._bar_kids():
		if str(b.combo_note) != "":
			card = b._make_custom_tooltip("")
			card.position = Vector2(300, 200)
			screen.add_child(card)
			break
	await _shot("fight_combo.png")
	screen.queue_free()
	await process_frame
	load("res://scripts/domain/balance.gd").override("arenas.chance", 1.0)
	screen = await _fight("res://data/regions/canaverales.json", "combat")
	var chip: Control = screen.get_node("Stage/ArenaChip")
	parts = chip.tooltip_text.split("\n")
	card = load("res://scripts/ui/tooltip_card.gd").text_card(parts[0], Array(parts.slice(1)))
	card.position = Vector2(490, 74)
	screen.add_child(card)
	await _shot("fight_arena.png")
	screen.queue_free()
	await process_frame
	print("saved to ", _out)
	quit(0)
