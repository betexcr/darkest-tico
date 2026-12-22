extends SceneTree

## The two paths of each class (P9-31, doc 03 "Los caminos"): the data, when one can be chosen,
## what it changes (skills under the rank bonus, stats), that it is for good, the save, the
## Casa Comunal box with its confirmation, the chips, and the bot's choice.
##   godot --headless --path . -s tests/test_specializations.gd

const Specs := preload("res://scripts/domain/specializations.gd")
const Ranks := preload("res://scripts/domain/skill_ranks.gd")
const Loadout := preload("res://scripts/domain/skill_loadout.gd")
const Policy := preload("res://tools/sim_policy.gd")

var _fail: int = 0
var _classes: Array = []


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _settle(frames: int = 6) -> void:
	for i in frames:
		await process_frame


func _find(node_name: String) -> Node:
	for c in root.find_children(node_name, "", true, false):
		if not c.is_queued_for_deletion():
			return c
	return null


func _texts(n: Node) -> String:
	var out: String = ""
	for c in n.find_children("*", "", true, false):
		if c is Label or c is Button or c is RichTextLabel:
			out += str(c.text) + "\n"
	return out


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.mission_active = false
	gs.active_event_id = ""
	_classes = JSON.parse_string(FileAccess.get_file_as_string("res://data/heroes.json"))["heroes"]

	_data_checks(gs)
	_choosing(gs)
	_effects(gs)
	_saving(gs)
	_bot(gs)
	await _screens(gs)

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)


func _hero(gs, cls: String, level: int) -> Dictionary:
	var h: Dictionary = gs._instantiate_hero(gs.get_hero_template(cls))
	h["resolve_level"] = level
	gs.recompute_stats(h)
	return h


func _data_checks(gs) -> void:
	print("Data")
	var names: Dictionary = {}
	for t in _classes:
		var cls: String = str(t["id"])
		var paths: Array = Specs.paths_for(cls)
		var ok: bool = paths.size() == 2
		for p in paths:
			names[str(p["name"])] = true
			var ids: Array = Specs.skill_ids(p)
			ok = ok and ids.size() in [1, 2] and not (p.get("bonus", {}) as Dictionary).is_empty()
			for sid in ids:
				ok = ok and Loadout.class_skills(t).has(sid) and Specs.changed(gs.get_skill(sid), p) != gs.get_skill(sid)
		_check(ok, "%s: two paths, each with 1-2 skills of the class changed and a bonus" % cls)
	_check(names.size() == _classes.size() * 2, "no two paths share a name")


func _choosing(gs) -> void:
	print("Choosing")
	var h: Dictionary = _hero(gs, "abuela", Specs.min_level() - 1)
	_check(gs.spec_block_reason(h, "la_olla_grande") != "", "too green: %s" % gs.spec_block_reason(h, "la_olla_grande"))
	h["resolve_level"] = Specs.min_level()
	_check(Specs.can_choose(h) and gs.spec_block_reason(h, "la_olla_grande") == "", "at the resolve it opens")
	_check(gs.spec_block_reason(h, "toro_suelto") != "" and gs.spec_block_reason(h, "nada") != "", "not another class's path, nor an unknown one")
	gs.mission_active = true
	_check(gs.spec_block_reason(h, "la_olla_grande") != "", "not on an expedition")
	gs.mission_active = false
	var money: int = gs.colones
	h["hp"] = h["hp_max"]
	var msg: String = gs.choose_spec(h, "la_olla_grande")
	_check(h["spec"] == "la_olla_grande" and msg.contains("La olla grande") and gs.colones == money, "chosen, for free: %s" % msg)
	_check(int(h["hp"]) == int(h["hp_max"]), "the new PV come filled")
	gs.choose_spec(h, "la_chancleta")
	_check(h["spec"] == "la_olla_grande" and not Specs.can_choose(h), "for good: the other path is closed")


func _effects(gs) -> void:
	print("Effects")
	for t in _classes:
		var cls: String = str(t["id"])
		var bad: Array = []
		for p in Specs.paths_for(cls):
			var h: Dictionary = _hero(gs, cls, 4)
			var stats: Dictionary = {}
			for k in h:
				if h[k] is int or h[k] is float:
					stats[k] = h[k]
			var known: Array = (h["skill_known"] as Array).duplicate()
			gs.choose_spec(h, str(p["id"]))
			if h["skill_known"] != known:
				bad.append("%s adds a skill" % p["id"])
			if not stats.keys().any(func(k): return h[k] != stats[k]) and not p.has("status_resist"):
				bad.append("%s changes no stat" % p["id"])
			for sid in Loadout.class_skills(t):
				h["skill_ranks"][sid] = 3
				var want: Dictionary = Ranks.ranked(Specs.changed(gs.get_skill(sid), p), 3)
				if gs.hero_skill(h, sid) != want:
					bad.append("%s/%s" % [p["id"], sid])
		_check(bad.is_empty(), "%s: the changes sit under the rank bonus, no new skill %s" % [cls, bad])
	var raw: Dictionary = {"id": "x", "damage_min": 2, "cure": ["susto"], "applies": {"status": "salado"}}
	var out: Dictionary = Specs.changed(raw, {"skills": {"x": {"cure": null, "damage_min": 5}}})
	_check(not out.has("cure") and out["damage_min"] == 5 and raw["damage_min"] == 2 and raw.has("cure"), "null takes a field out; the original stays")
	var a: Dictionary = _hero(gs, "abuela", 4)
	var hp: int = int(a["hp_max"])
	gs.choose_spec(a, "la_olla_grande")
	_check(int(a["hp_max"]) == hp + int(Specs.path("la_olla_grande")["bonus"].get("hp_max", 0)), "PV bonus counts")
	gs.recompute_stats(a)
	gs.recompute_stats(a)
	_check(int(a["hp_max"]) == hp + int(Specs.path("la_olla_grande")["bonus"].get("hp_max", 0)), "and doesn't pile up")
	a["spec"] = "toro_suelto"
	gs.recompute_stats(a)
	_check(int(a["hp_max"]) == hp, "another class's path does nothing")


func _saving(gs) -> void:
	print("Save")
	var h: Dictionary = gs.roster[0]
	var p: Dictionary = Specs.paths_for(str(h["hero_id"]))[1]
	h["resolve_level"] = 4
	gs.choose_spec(h, str(p["id"]))
	gs.roster[1]["spec"] = "camino_viejo"
	gs.roster[2].erase("spec")
	var d: Dictionary = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.apply_save_data(d)
	_check(gs.roster[0]["spec"] == str(p["id"]), "the path is saved")
	_check(gs.roster[1]["spec"] == "", "an unknown path loads as none")
	_check(gs.roster[2]["spec"] == "", "a save without the key loads as none")


func _bot(gs) -> void:
	print("Bot")
	var bad: Array = []
	for t in _classes:
		var h: Dictionary = _hero(gs, str(t["id"]), 4)
		var first: String = Policy.best_path(gs, h, [h])
		h["spec"] = first
		var second: Dictionary = _hero(gs, str(t["id"]), 4)
		var other: String = Policy.best_path(gs, second, [h, second])
		if Specs.path(first).get("class", "") != str(t["id"]) or other == first or other == "":
			bad.append(t["id"])
	_check(bad.is_empty(), "takes a path of the class, and the other one for the second hero %s" % [bad])


func _screens(gs) -> void:
	print("Screens")
	gs.reset_party_from_catalog()
	var h: Dictionary = gs.roster[0]
	h["resolve_level"] = 0
	var paths: Array = Specs.paths_for(str(h["hero_id"]))
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	hub._selected = h
	hub.open_building("casa_comunal")
	hub._refresh()
	await _settle()
	var box = _find("SpecBox")
	_check(_buttons(box).size() == 2 and _buttons(box).all(func(b): return b.disabled), "a new hero sees both paths, closed")
	h["resolve_level"] = 4
	gs.recompute_stats(h)
	hub._refresh()
	await _settle()
	box = _find("SpecBox")
	_check(_buttons(box).size() == 2 and _buttons(box).all(func(b): return not b.disabled), "at resolve 4 both open")
	_buttons(box)[0].pressed.emit()
	await _settle()
	var dlg = _find("SpecConfirm")
	_check(dlg != null and _texts(dlg).contains(str(paths[0]["name"])) and h["spec"] == "", "a click only asks")
	dlg.canceled.emit()
	dlg.hide()
	await _settle()
	_check(h["spec"] == "", "Cancelar leaves it")
	_buttons(_find("SpecBox"))[0].pressed.emit()
	await _settle()
	_find("SpecConfirm").confirmed.emit()
	_find("SpecConfirm").hide()
	await _settle()
	_check(h["spec"] == str(paths[0]["id"]), "confirming takes it")
	box = _find("SpecBox")
	_check(_buttons(box).is_empty() and _texts(box).contains(str(paths[0]["name"])) and not _texts(box).contains(str(paths[1]["name"])), "then only that path shows")
	hub.close_building()
	hub._show_hero_sheet(h)
	await _settle()
	_check(_texts(root).to_lower().contains((tr("Camino: %s") % paths[0]["name"]).to_lower()), "the sheet shows the path")
	hub.queue_free()
	await _settle(2)
	var card: Control = load("res://scripts/ui/hero_card.gd").build(h)
	root.add_child(card)
	_check(_texts(card).to_lower().contains((tr("Camino: %s") % paths[0]["name"]).to_lower()), "and the hero card")
	card.queue_free()


func _buttons(box: Node) -> Array:
	return box.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("path"))
