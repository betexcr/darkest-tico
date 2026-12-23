extends SceneTree

## Personal quests (P9-30, doc 13 §3.10). Every quest in data/class_quests.json is played at state level
## (fights are won on the spot) with a man and a woman of the class, over many seeds, to both endings, and
## failed: abandoned, the hero dead, dismissed. Also: who has a story and when, the wait before trying again,
## the reward (worn only by the class, one per hero, in no shop, drop or gift), and the saves.
##   godot --headless --path . -s tests/test_class_quests.gd

const MissionsScript := preload("res://scripts/domain/missions.gd")
const ClassQuestsScript := preload("res://scripts/domain/class_quests.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const SEEDS := 8

var _fail: int = 0
var gs


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	_who()
	for cls in ClassQuestsScript.all():
		_quest(cls)
	_neighbours()
	_retry()
	_ends_cleanly()
	_reward()
	_saved()
	print("\n%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


## A party whose first hero is of the class, seasoned, with every region open.
func _fresh(cls: String = "campesino", sex: String = "") -> Dictionary:
	gs.reset_party_from_catalog()
	gs.week = 9
	for r in MissionsScript.data()["regions"]:
		gs.regions_cleared[r] = {"aprendiz": 1}
	gs.selected_difficulty_id = "veterano"
	gs.inventory.clear()
	var h: Dictionary = gs._instantiate_hero(gs.get_hero_template(cls), sex)
	h["uid"] = gs._take_uid()
	h["resolve_level"] = ClassQuestsScript.min_level()
	gs.roster.erase(gs.party[0])
	gs.party[0] = h
	gs.roster.append(h)
	_heal()
	return h


func _heal() -> void:
	for h in gs.party:
		h["dead"] = false
		h["hp"] = int(h["hp_max"])
		h["stress"] = 0
	gs.mission_light = gs.light_max()


func _start(h: Dictionary) -> bool:
	return gs.start_offer(ClassQuestsScript.offer(h))


func _win_fight() -> void:
	if bool(gs.combat_context.get("is_roaming", false)):
		gs.finish_roaming(true)
	if str(gs.combat_context.get("mission_option", "")) != "":
		_settle(gs.mission_fight_won())


func _settle(res: Dictionary) -> void:
	if bool(res.get("fight", false)):
		_win_fight()


## The option with this ending when the room has it, else by turns.
func _choice(ending: String, turn: int) -> String:
	var opts: Array = gs.mission_options().filter(func(o): return bool(o["enabled"]))
	if opts.is_empty():
		return ""
	for o in gs.mission_room()["options"]:
		if str(o.get("ending", "")) == ending and opts.any(func(x): return x["id"] == o["id"]):
			return str(o["id"])
	return str(opts[turn % opts.size()]["id"])


## Plays the running quest to `ending`, `stop` steps at most. Returns the moves, or -1 when it got stuck.
func _play(ending: String, turn: int = 0, stop: int = 400) -> int:
	var moves: int = 0
	gs.mission_update()
	while not bool(gs.mission["done"]) and moves < stop:
		if bool(gs.mission["failed"]):
			return -1
		_heal()
		var goals: Array = gs.mission_goal_rooms().map(func(g): return str(g))
		if goals.is_empty():
			return -1
		moves += 1
		if not goals.has(gs.current_node_id):
			var step: String = _toward(goals)
			if step == "" or not gs.move_to_node(step):
				return -1
			gs.pending_hazards.clear()
		if gs.roaming_here():
			gs.build_roaming_context(gs.current_node_id)
			_win_fight()
		elif not gs.is_node_cleared(gs.current_node_id):
			if gs.mission_room().is_empty():
				gs.mark_node_cleared(gs.current_node_id)
			elif not goals.has(gs.current_node_id) and gs.mission_room()["options"].is_empty():
				pass  # sealed for now
			else:
				var id: String = _choice(ending, turn)
				if id == "":
					return -1
				_settle(gs.mission_choose(id))
				turn += 1
		if gs.guest_needs_carrier():
			gs.set_guest_carrier(0)
		gs.mission_update()
	return -1 if moves >= 400 else moves


func _toward(goals: Array) -> String:
	var links: Dictionary = gs.room_links()
	var best: String = ""
	var best_d: int = 9999
	for n in links[gs.current_node_id]:
		var dist: Dictionary = MissionsScript.distances(links, str(n))
		for g in goals:
			if dist.has(g) and int(dist[g]) < best_d:
				best_d = int(dist[g])
				best = str(n)
	return best


func _who() -> void:
	print("Who has something to tell")
	var h: Dictionary = _fresh()
	_check(ClassQuestsScript.has_story(h) and gs.quest_heroes().has(h) and is_same(gs.quest_news(), h), "a hero of level %d has a story, and the town says so" % ClassQuestsScript.min_level())
	h["resolve_level"] = ClassQuestsScript.min_level() - 1
	_check(not ClassQuestsScript.has_story(h) and gs.quest_news().is_empty() and gs.quest_block_reason(h) != "", "one level less: not yet")
	h["resolve_level"] = ClassQuestsScript.min_level()
	h["dead"] = true
	_check(not ClassQuestsScript.has_story(h), "nor the dead")
	h["dead"] = false
	h.erase("quest")
	_check(gs.quest_block_reason(h) == "", "a hero without the key (an old save) is fine")
	gs.refresh_mission_offers()
	_check(gs.mission_offers.all(func(o): return not str(o["type"]).begins_with(ClassQuestsScript.TYPE_PREFIX)), "the weekly offers never bring one")
	gs.regions_cleared = {}
	gs.refresh_mission_offers()
	var far: Dictionary = _far_hero()
	if not far.is_empty():
		gs.regions_cleared = {}
		_check(gs.quest_block_reason(far) != "" and gs.pick_quest(far) != "" and gs.selected_offer().is_empty(), "a story in a region still closed waits for it")
	h = _fresh()
	gs.set_in_party(h, false)
	_check(not gs.is_in_party(h) and gs.pick_quest(h) == "" and gs.is_in_party(h) and int(gs.selected_offer()["hero"]) == int(h["uid"]), "picking it puts the hero in the party")
	gs.selected_difficulty_id = "aprendiz"
	gs.pick_quest(h)
	_check(gs.selected_difficulty_id == "veterano" and not gs.party_refusals().has(h), "…and sets a difficulty the hero accepts")
	gs.set_in_party(h, false)
	_check(gs.expedition_block_reason() != "" and not gs.start_mission(), "without them it does not leave, and says why")


func _far_hero() -> Dictionary:
	for cls in ClassQuestsScript.all():
		if str(ClassQuestsScript.of_class(cls)["region"]) != "sotanos":
			return _fresh(cls)
	return {}


func _texts(v, out: Array) -> void:
	if v is String:
		out.append(v)
	elif v is Array:
		for x in v:
			_texts(x, out)
	elif v is Dictionary:
		for k in v:
			if k != "tally":  # counted when shown
				_texts(v[k], out)


func _quest(cls: String) -> void:
	var q: Dictionary = ClassQuestsScript.of_class(cls)
	print("%s: %s" % [cls, q["mission"]["name"]])
	var bad: Array = []
	var most: int = 0
	for ending in q["endings"]:
		for s in SEEDS:
			seed(hash([cls, ending, s]))
			var h: Dictionary = _fresh(cls, "m" if s % 2 == 0 else "f")
			var was: Dictionary = gs.regions_cleared.duplicate(true)
			if not _start(h):
				bad.append("%s/%d does not start" % [ending, s])
				continue
			var spots: int = 0
			for sp in q["mission"]["spots"]:
				spots += int(sp["count"].values()[0])
			if gs.mission_rooms().size() != spots:
				bad.append("%s/%d has %d of its %d rooms" % [ending, s, gs.mission_rooms().size(), spots])
			var shown: Array = []
			_texts([gs.mission_tracker(), gs.mission_info(ClassQuestsScript.offer(h))], shown)
			for id in gs.mission_rooms():
				var at: String = gs.current_node_id
				gs.current_node_id = id
				_texts(gs.mission_room(), shown)
				gs.current_node_id = at
			var moves: int = _play(ending, s)
			most = maxi(most, moves)
			if moves < 0 or str(gs.mission["ending"]) != ending:
				bad.append("%s/%d not finished (%s)" % [ending, s, JSON.stringify(gs.mission)])
				gs.end_mission_abandon()
				continue
			_heal()
			_texts(gs.mission_summary(), shown)
			var sum: Dictionary = gs.complete_mission()
			_texts(sum["mission"], shown)
			gs.end_mission_abandon()
			if shown.any(func(t): return t.contains("{") or t.contains("%s") or t.contains("%d")):
				bad.append("%s/%d shows a placeholder: %s" % [ending, s, shown.filter(func(t): return t.contains("{") or t.contains("%s") or t.contains("%d"))[0]])
			if str(sum["mission"]["done_text"]) != ClassQuestsScript.fill(q["endings"][ending]["after"], str(h["name"]), str(h["sex"])):
				bad.append("%s/%d does not tell its ending" % [ending, s])
			if not gs.worn_items(h).any(func(it): return it["id"] == q["endings"][ending]["item"]) or not ClassQuestsScript.is_told(h):
				bad.append("%s/%d gives no reward" % [ending, s])
			if gs.regions_cleared != was or gs.quest_block_reason(h) == "" or _start(h) and gs.offer_by_id("historia:%d" % int(h["uid"])) != {}:
				bad.append("%s/%d clears a region or can be done twice" % [ending, s])
			gs.end_mission_abandon()
	_check(bad.is_empty(), "both endings, %d seeds each, in at most %d steps%s" % [SEEDS, most, "" if bad.is_empty() else " — %s" % bad[0]])
	bad.clear()
	for s in SEEDS:
		seed(hash([cls, "fail", s]))
		var h: Dictionary = _fresh(cls)
		_start(h)
		_play("a", s, s)
		if bool(gs.mission["done"]):
			gs.end_mission_abandon()
			continue
		if s % 2 == 0:
			gs.mission_abandoned()
			gs.end_mission_abandon()
			gs.end_of_expedition_week()
			var left: int = ClassQuestsScript.wait(h, gs.week)
			if not ClassQuestsScript.has_story(h) or left != BalanceScript.int_of("quests.retry_weeks") or not gs.last_week_report.contains(str(h["name"])):
				bad.append("%d: abandoned, wait %d" % [s, left])
		else:
			h["dead"] = true
			gs.mission_update()
			if not bool(gs.mission["failed"]) or not gs.mission_goal_rooms().is_empty() or gs.mission_fail_text().contains("%"):
				bad.append("%d: the hero died and it goes on" % s)
			gs.end_mission_abandon()
			gs.end_of_expedition_week()
			if gs.roster.has(h) or gs.quest_heroes().any(func(x): return is_same(x, h)):
				bad.append("%d: the dead still have a story" % s)
	_check(bad.is_empty(), "abandoned at any step it can be tried again; the hero's death ends it%s" % ["" if bad.is_empty() else " — %s" % bad[0]])


## A guest of a story who is lost fails it; delivered, they are out of danger.
func _neighbours() -> void:
	for cls in ClassQuestsScript.all():
		var m: Dictionary = ClassQuestsScript.of_class(cls)["mission"]
		if not m.has("guest"):
			continue
		print("%s: the one they bring back" % cls)
		seed(5)
		var h: Dictionary = _fresh(cls)
		_start(h)
		for k in 200:
			if gs.mission.has("guest") or bool(gs.mission["done"]):
				break
			_play("a", k, 1)
		_check(gs.guest_alive() and gs.mission_tracker()["line"].contains(gs.guest_name()), "%s goes with the party" % gs.guest_name())
		var hit: Dictionary = gs.hit_guest(999)
		gs.mission_update()
		_check(bool(gs.mission["failed"]) and not "\n".join(hit["lines"]).contains("%s") and gs.mission_fail_text().contains(gs.guest_name()), "lost on the way, the story is left unfinished")
		gs.end_mission_abandon()
		_check(ClassQuestsScript.has_story(h), "…and can be tried again")


func _retry() -> void:
	print("Trying again")
	var h: Dictionary = _fresh()
	seed(3)
	_start(h)
	var weeks: int = BalanceScript.int_of("quests.retry_weeks")
	gs.end_mission_abandon()
	gs.end_of_expedition_week()
	_check(gs.quest_heroes().is_empty() and gs.quest_block_reason(h) != "" and gs.pick_quest(h) != "", "back without the ending: not this week")
	for k in weeks:
		gs.end_of_expedition_week(false)
	_check(gs.quest_block_reason(h) == "" and gs.last_week_report.contains(str(h["name"])), "%d weeks later the town says it can be tried" % weeks)
	seed(4)
	_check(_start(h) and _play("a") > 0 and int(ClassQuestsScript.state(h)["tries"]) == 2, "…and it can be finished")
	gs.complete_mission()
	gs.end_mission_abandon()
	_check(ClassQuestsScript.is_told(h), "the second try counts the same")


func _ends_cleanly() -> void:
	print("The hero leaves or dies")
	var h: Dictionary = _fresh()
	var other: Dictionary = gs._instantiate_hero(gs.get_hero_template("campesino"))
	other["uid"] = gs._take_uid()
	other["resolve_level"] = ClassQuestsScript.min_level()
	gs.roster.append(other)
	gs.pick_quest(h)
	gs.dismiss_hero(h)
	_check(gs.selected_offer().is_empty() and gs.hero_by_uid(int(h["uid"])).is_empty() and gs.expedition_block_reason() == "", "dismissed: the pick is gone and nothing blocks the next expedition")
	_check(gs.quest_heroes().size() == 1 and is_same(gs.quest_heroes()[0], other), "another hero of the class has their own story")
	h = _fresh()
	seed(8)
	_start(h)
	_play("b")
	h["dead"] = true
	var sum: Dictionary = gs.complete_mission()
	_check(not ClassQuestsScript.is_told(h) and str(sum["mission"]["done_text"]).contains(str(h["name"])), "done, but the hero died after: no reward, and the screen says so")
	gs.end_mission_abandon()
	h = _fresh()
	gs.party[1]["resolve_level"] = 0
	_start(h)
	gs.set_in_party(gs.party[1], true)
	for x in gs.party:
		x["dead"] = not is_same(x, h)
	_check(not gs.mission_update() and not bool(gs.mission["failed"]), "the others may fall: the story goes on")
	gs.end_mission_abandon()


func _reward() -> void:
	print("The reward")
	var ids: Array = []
	for cls in ClassQuestsScript.all():
		for e in ClassQuestsScript.of_class(cls)["endings"].values():
			ids.append(str(e["item"]))
	_check(ids.all(func(id): return gs.is_class_only(id) and not gs.all_item_ids().has(id) and not gs.item_tooltip(id).contains("{")), "%d accessories, in no list the shops, drops and gifts draw from" % ids.size())
	var h: Dictionary = _fresh()
	var own: Array = ClassQuestsScript.of_class("campesino")["endings"].values().map(func(e): return str(e["item"]))
	var alien: String = ids.filter(func(id): return not own.has(id))[0]
	gs.add_item(own[0], 1)
	gs.add_item(own[1], 1)
	gs.add_item(alien, 1)
	_check(gs.equip(h, alien) != "" and gs.item_count(alien) == 1, "another class's can't be worn")
	gs.equip(h, own[0])
	_check(gs.worn_items(h).any(func(it): return it["id"] == own[0]) and gs.equip(h, own[1], "accessory2") != "" and gs.item_count(own[1]) == 1, "their own can, one at a time")
	gs.equip(h, own[1], "accessory1")
	_check(gs.worn_items(h).any(func(it): return it["id"] == own[1]), "…and one takes the other's place")
	var money: int = gs.colones
	gs.sell_item(own[0])
	_check(gs.colones == money and gs.item_count(own[0]) == 1 and gs.mission_leavable().is_empty(), "it can't be sold nor left on the ground")
	h = _fresh()
	h["equipment"] = {"accessory1": "chonete", "accessory2": "cinta_roja"}
	while gs.add_item("mecate", 99) > 0:
		pass
	while gs.inventory.size() < gs.inventory_slots():
		gs.inventory.append({"id": "mecate", "qty": 1})
	ClassQuestsScript.state(h).merge({"ending": "a", "owed": own[0]}, true)
	_check(not gs.claim_quest_item(h) and str(h["quest"]["owed"]) == own[0], "no free place and a full alforja: it is kept for them")
	gs.inventory.clear()
	gs.end_of_expedition_week(false)
	_check(gs.item_count(own[0]) == 1 and str(h["quest"]["owed"]) == "", "…until there is room")
	h = _fresh()
	ClassQuestsScript.state(h).merge({"ending": "a", "owed": own[0]}, true)
	gs.claim_quest_item(h)
	gs.dismiss_hero(h)
	_check(gs.item_count(own[0]) == 1, "the hero gone, it stays in the hacienda for another of the class")


func _saved() -> void:
	print("Plain data and saves")
	for cls in ClassQuestsScript.all():
		seed(hash(cls))
		var h: Dictionary = _fresh(cls)
		_start(h)
		_play("b", 1, 7)
		if bool(gs.mission["done"]):
			gs.end_mission_abandon()
			continue
		var back = JSON.parse_string(JSON.stringify({"mission": gs.mission, "roaming": gs.mission_roaming, "params": gs.mission_params}))
		gs.mission = back["mission"]
		gs.mission_roaming = back["roaming"]
		gs.mission_params = back["params"]
		if _play("b", 2) < 0:
			_check(false, "%s can't be finished from its JSON (%s)" % [cls, JSON.stringify(gs.mission)])
		gs.end_mission_abandon()
	var hero: Dictionary = _fresh()
	var uid: int = int(hero["uid"])
	gs.pick_quest(hero)
	ClassQuestsScript.state(hero).merge({"tries": 2, "seen": true}, true)
	var data = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.reset_party_from_catalog()
	gs.apply_save_data(data)
	hero = gs.hero_by_uid(uid)
	_check(int(hero["quest"]["tries"]) == 2 and hero["quest"]["tries"] is int and int(gs.selected_offer().get("hero", 0)) == uid, "the story and the pick are saved")
	hero["quest"] = {"ending": "b", "owed": "machete", "retry": -4, "tries": 1}
	data = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.apply_save_data(data)
	hero = gs.hero_by_uid(uid)
	_check(hero["quest"] == {"retry": 0, "tries": 1, "ending": "b", "owed": "", "seen": false, "told": false} and gs.selected_offer().is_empty(), "nonsense is cleaned, and a told story is no longer a pick")
	for h in data["roster"]:
		h.erase("quest")
	gs.apply_save_data(data)
	_check(gs.roster.all(func(h): return h["quest"] == ClassQuestsScript.clean(null, "")), "heroes from before the stories have theirs still to tell")
