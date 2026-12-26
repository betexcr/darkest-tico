extends SceneTree

## Renders the action bar's cards in a fight (P8-30) and the skill icons (P8-31): the short card, the
## whole one, an item, a skill out of reach, and every icon with two colours.
##   godot --path . -s tools/screens/action_cards_screenshot.gd -- <out_dir> [text size]

var _out: String = "user://"
var gs


func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join(name))


func _hover(b) -> void:
	b.details.hovered = true
	b.details._show()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	await process_frame
	root.size = Vector2i(1280, 720)
	gs = root.get_node("GameState")
	if args.size() > 1:
		root.get_node("Settings").set_value("text_scale", float(args[1]))
	load("res://scripts/domain/balance.gd").override("arenas.chance", 0.0)
	seed(7)
	gs.reset_party_from_catalog()
	gs.reset_inventory_to_starter()
	gs.start_mission("res://data/regions/sotanos.json")
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	for id in gs.mission_nodes_index:
		var nd: Dictionary = gs.mission_nodes_index[id]
		if str(nd.get("type", "")) == "combat" and not bool(nd.get("is_elite", false)) and not bool(nd.get("is_boss", false)):
			screen._start_combat(str(id))
			break
	for i in 1500:
		await process_frame
		if not screen._combat.active_hero().is_empty():
			break
	var bar: Array = screen._bar_kids()
	_hover(bar[0])
	await _shot("cards_short.png")
	bar[0].details.toggle()
	await _shot("cards_full.png")
	bar[0].details.close()
	var off: Array = bar.filter(func(b): return b.disabled)
	if not off.is_empty():
		_hover(off[0])
		await _shot("cards_out_of_reach.png")
		off[0].details.close()
	screen._show_combat_items(screen._combat.active_hero())
	await _shot("items.png")
	_hover(screen._bar_kids()[0])
	await _shot("cards_item.png")
	screen._bar_kids()[0].details.close()
	screen.queue_free()
	await process_frame
	# The icons: green, blue, both.
	var S = load("res://scripts/ui/skill_button.gd")
	var grid := GridContainer.new()
	grid.columns = 8
	grid.position = Vector2(40, 40)
	grid.scale = Vector2(2, 2)
	root.add_child(grid)
	for id in ["triage_urbano", "regano_santo", "machetazo", "aguante_de_campo", "firewall_humano", "desfibrilar", "rezo_de_nicoya", "tamal_de_reserva",
			"suero_oral", "bendicion_del_cacao", "merienda_del_comedor", "agua_dulce_con_limon", "vacuna_de_refuerzo"]:
		var sk: Dictionary = gs.get_skill(id)
		var b = S.new()
		b.setup(id, S.SkillIconScript.kind_of(sk), str(sk["name"]), S.body_for(sk), 1, 5)
		b.set_hotkey("1")
		grid.add_child(b)
	await _shot("icons.png")
	print("saved to ", _out)
	quit(0)
