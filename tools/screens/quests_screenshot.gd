extends SceneTree

## Personal quests (P9-30), for review: the note over the town, the card (waiting to be read, told, closed
## region), the hero sheet, the mission board and every room of every quest with its result, at text size
## 1.0 and 1.3.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/screens/quests_screenshot.gd -- <out_dir> [hub,class,class]
## Saves <what>_<100|130>.png in <out_dir>.

const ClassQuestsScript := preload("res://scripts/domain/class_quests.gd")

var _out: String = "user://"
var _only: Array = []
var _tag: String = "100"
var _gs


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int = 8) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _wait()
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [name, _tag]))
	print("  ", name, " ", _tag)


func _close(n: Node) -> void:
	for c in n.get_children():
		if c is Window and c.visible:
			c.hide()
		elif not (c is Window):
			_close(c)
	await _wait(3)


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	if args.size() > 1:
		_only = Array(args[1].split(","))
	await process_frame
	root.size = Vector2i(1280, 720)
	_gs = root.get_node("GameState")
	for scale in [1.0, 1.3]:
		_tag = str(int(scale * 100))
		root.get_node("Settings").set_value("text_scale", scale)
		seed(7)
		if _only.is_empty() or _only.has("hub"):
			_fresh("abuela")
			await _hub()
		for cls in ClassQuestsScript.all():
			if _only.is_empty() or _only.has(cls):
				await _quest(cls)
	quit()


func _fresh(cls: String) -> Dictionary:
	_gs.reset_party_from_catalog()
	_gs.reset_inventory_to_starter()
	_gs.week = 6
	_gs.selected_difficulty_id = "veterano"
	for r in ["sotanos", "bosque", "canaverales", "pueblo_fantasma", "ruinas_volcanicas"]:
		_gs.regions_cleared[r] = {"aprendiz": 1}
	_gs.refresh_mission_offers()
	for h in _gs.party:
		if str(h["hero_id"]) == cls:
			h["resolve_level"] = ClassQuestsScript.min_level()
			return h
	var hero: Dictionary = _gs._instantiate_hero(_gs.get_hero_template(cls))
	hero["uid"] = _gs._take_uid()
	hero["resolve_level"] = ClassQuestsScript.min_level()
	_gs.roster.append(hero)
	_gs.party[0] = hero
	return hero


func _hub() -> void:
	var h: Dictionary = _gs.quest_heroes()[0]
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _shot("hub_notice")
	hub.QuestCardScript.open(hub, h)
	await _shot("hub_card")
	await _close(hub)
	hub.QuestCardScript.pick(hub, h)
	hub.MissionBoardScript.open(hub)
	await _shot("hub_board")
	await _close(hub)
	hub._show_hero_sheet(h)
	await _shot("hub_sheet")
	await _close(hub)
	var q: Dictionary = ClassQuestsScript.of_class(str(h["hero_id"]))
	h["quest"] = {"retry": 0, "tries": 1, "ending": "a", "owed": str(q["endings"]["a"]["item"]), "seen": true, "told": true}
	_gs.claim_quest_item(h)
	hub.QuestCardScript.open(hub, h)
	await _shot("hub_told")
	hub.queue_free()
	await _wait(3)


func _quest(cls: String) -> void:
	var h: Dictionary = _fresh(cls)
	_gs.start_offer(ClassQuestsScript.offer(h))
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	await _wait()
	for kind in ClassQuestsScript.of_class(cls)["mission"]["rooms"]:
		var last: bool = ClassQuestsScript.of_class(cls)["mission"]["rooms"][kind].get("opens_at", 0) == int(_gs.mission["need"]) - 1
		if last:
			_gs.mission["have"] = int(_gs.mission["need"]) - 1
		_gs.current_node_id = _gs.mission_rooms(kind)[0]
		screen._mode = screen.Mode.EXPLORE
		screen._refresh_all()
		screen._mission.refresh()
		screen._mission.open_room()
		await _shot("%s_%s" % [cls, kind])
		screen._close_event()
	screen.queue_free()
	_gs.end_mission_abandon()
	await _wait(3)
