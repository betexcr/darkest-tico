extends "res://tests/test_resume.gd"

## P9-30 with P9-13: a personal quest survives closing the game at any point, on the real screen: its rooms,
## the choice at the end, the news and the reward, once. Helpers and bot: tests/test_resume.gd.
##   godot --headless --path . -s tests/test_quest_resume.gd

const ClassQuestsScript := preload("res://scripts/domain/class_quests.gd")
## Played from door to door, closed at every kind of moment: a guest to bring home, a prey, a chase.
const WHOLE := ["abuela", "montador", "guachiman"]


func _tests() -> void:
	await _test_whole()
	await _test_endings()


func _start(type: String, _length: String = "", _region: String = "") -> bool:
	gs.end_mission_abandon()
	gs.last_expedition_summary = {}
	gs.reset_party_from_catalog()
	gs.week = 9
	for r in load("res://scripts/domain/missions.gd").data()["regions"]:
		gs.regions_cleared[r] = {"aprendiz": 1}
	gs.selected_difficulty_id = "veterano"
	gs.inventory.clear()
	for id in ["gallo_pinto", "candela_sebo", "venda", "venda_manta"]:
		gs.add_item(id, 6)
	var h: Dictionary = gs._instantiate_hero(gs.get_hero_template(type), "f")
	h["uid"] = gs._take_uid()
	h["resolve_level"] = ClassQuestsScript.min_level()
	gs.roster.erase(gs.party[0])
	gs.party[0] = h
	gs.roster.append(h)
	for p in gs.party:
		p["resolve_level"] = maxi(int(p.get("resolve_level", 0)), 3)
	return gs.start_offer(ClassQuestsScript.offer(h))


func _test_whole() -> void:
	print("Played on the screen, closed at every kind of moment")
	for cls in WHOLE:
		seed(hash(cls))
		_closed_at = {}
		_check(_start(cls), "%s's story starts" % cls)
		var bad: String = await _play(12)
		_check(bad == "", "…and gets to its end (%s), the same place every time (%s)%s" % [_finished, _closed_at.keys(), bad.replace("\n", " ")])


## Every quest, both endings: the last room, its card, the news and the pay, with the game closed at each.
func _test_endings() -> void:
	print("The choice at the end")
	for cls in ClassQuestsScript.all():
		for ending in ["a", "b"]:
			var bad: String = await _ending(cls, ending)
			_check(bad == "", "%s, %s: chosen once, told once, given once%s" % [cls, ending, bad.replace("\n", " ")])


func _ending(cls: String, ending: String) -> String:
	seed(hash([cls, ending]))
	if not _start(cls):
		return ": does not start"
	var q: Dictionary = ClassQuestsScript.of_class(cls)
	var uid: int = int(gs.mission["hero"])
	var last: Array = gs.mission_rooms().filter(func(id): return (q["mission"]["rooms"][gs.mission_nodes_index[id]["mission_kind"]]["options"] as Array).any(func(o): return o.has("ending")))
	gs.current_node_id = str(last[0])
	gs.mission["have"] = int(gs.mission["need"]) - 1
	gs.mission["prey"] = {"dead": true}.merged(gs.mission["prey"]) if gs.mission.has("prey") else {}
	if (gs.mission["prey"] as Dictionary).is_empty():
		gs.mission.erase("prey")
	gs.mission_roaming = {}
	gs.pending_hazards.clear()
	gs.run_point = {"at": "entered"}
	svc.save_game()
	await _open_screen()
	await ui.settle(2)
	if not ex._event_panel.visible:
		return ": the last room is not open"
	var bad: String = await _close_and_compare()
	var label: String = ""
	for o in gs.mission_room()["options"]:
		if str(o.get("ending", "")) == ending:
			label = str(o["label"])
	var b: Array = _buttons(ex._event_actions).filter(func(x): return x.text.begins_with(label))
	if b.is_empty():
		return bad + ": no button '%s'" % label
	b[0].pressed.emit()
	await ui.settle(2)
	# Its card (and its fight, won on the spot), then the news.
	for i in 6000:
		if _finished_choice():
			break
		if _carded():
			bad += await _close_and_compare()
			ex._result_dialog.hide()
		elif ex._mode == Mode.COMBAT:
			if _my_turn():
				for e in ex._combat.enemies:
					e["hp"] = mini(int(e["hp"]), 1)
				_act()
		elif gs.guest_needs_carrier() and ex._mode == Mode.EVENT:
			_buttons(ex._event_actions)[0].pressed.emit()
		await process_frame
	if str(gs.mission["ending"]) != ending:
		return bad + ": the ending was not kept (%s)" % [gs.run_point]
	bad += await _close_and_compare()
	if not gs.guest_alive():
		if str(gs.run_point["at"]) != "done":
			return bad + ": no news (%s)" % [gs.run_point]
		ex._mission.go_home()
	else:
		gs.mission_update()
		ex._mission.go_home()
	var item: String = str(q["endings"][ending]["item"])
	_reopen()
	var h: Dictionary = gs.hero_by_uid(uid)
	if gs.mission_active or gs.last_expedition_summary.is_empty() or str(h["quest"]["ending"]) != ending:
		bad += ": paid, but the save says otherwise"
	if gs.worn_items(h).filter(func(it): return it["id"] == item).size() != 1:
		bad += ": %s not given once" % item
	await _close_screen()
	return bad


func _finished_choice() -> bool:
	return not _carded() and ex._mode != Mode.COMBAT and (str(gs.run_point.get("at", "")) == "done" or gs.guest_alive() and str(gs.run_point.get("at", "")) == "idle" and not gs.guest_needs_carrier())
