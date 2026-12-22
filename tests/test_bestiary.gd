extends SceneTree

## Bestiario (P9-60, scripts/domain/bestiary.gd, data/bestiary.json): what a fight reports
## (seen, killed, skills used, phases), what each number of kills opens, bosses keep their
## phases hidden, all enemies have lore and a page that opens, older saves start empty, and
## it opens from the hub (F2, 2) and from an enemy in a fight (B).
##   godot --headless --path . -s tests/test_bestiary.gd

const B := preload("res://scripts/domain/bestiary.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")

var _fail: int = 0
var gs
var ui


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _key(code: Key, to: Viewport) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		to.push_input(e)
	await ui.settle(3)


func _texts(n: Node) -> String:
	var out: String = ""
	for c in n.find_children("*", "", true, false):
		if c is Label or c is Button:
			out += str(c.text) + "\n"
	return out


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	gs = root.get_node("GameState")
	ui = load("res://tests/screens_lib.gd").new(self)
	gs.reset_party_from_catalog()
	gs.records = RecordsScript.fresh()

	print("What a fight reports")
	var rec: Dictionary = gs.records
	var rat: Dictionary = gs.enemy_data("rata_de_troje")
	_check(not B.seen(rec, "rata_de_troje") and not B.shows(rec, "rata_de_troje", "elements"), "nothing is known at the start")
	B.note(rec, "seen", rat, null, "sotanos")
	B.note(rec, "seen", rat, null, "sotanos")
	B.note(rec, "skill", rat, rat["skills"][0]["id"])
	B.note(rec, "skill", rat, rat["skills"][0]["id"])
	var row: Dictionary = B.row(rec, "rata_de_troje")
	_check(row["seen"] == 2 and row["regions"] == ["sotanos"] and row["skills"].size() == 1, "seen twice, one region, a skill noted once")
	var sk: Array = B.skills(rec, rat)
	_check(sk.size() == rat["skills"].size() and sk[0]["known"] and not sk[1]["known"], "a skill shows once used, the others wait")
	for i in B.needed("rata_de_troje", "elements"):
		_check(not B.shows(rec, "rata_de_troje", "elements"), "%d kills: elements hidden" % i)
		B.note(rec, "killed", rat)
	_check(B.shows(rec, "rata_de_troje", "elements") and not B.shows(rec, "rata_de_troje", "lore"), "then the elements open, the lore later")
	for i in 10:
		B.note(rec, "killed", rat)
	_check(B.shows(rec, "rata_de_troje", "lore") and B.shows(rec, "rata_de_troje", "drops"), "then the lore and the drops")
	var mirror: Dictionary = gs.enemy_data("segua_boss").duplicate()
	mirror["illusion"] = true
	B.note(rec, "seen", mirror)
	_check(not B.seen(rec, "segua_boss"), "mirror images don't count")

	print("Bosses")
	var segua: Dictionary = gs.enemy_data("segua_boss")
	B.note(rec, "seen", segua)
	_check(B.is_rare("segua_boss") and B.needed("segua_boss", "lore") < B.needed("rata_de_troje", "lore"), "a boss tells its secrets sooner")
	_check(B.phases(rec, segua).size() == 1 and not B.phases(rec, segua)[0]["known"], "…but hides its phase")
	B.note(rec, "phase", segua, 0)
	_check(B.phases(rec, segua)[0]["known"] and not B.complete(rec, segua), "…until it happens")
	var tiers = load("res://scripts/domain/boss_tiers.gd")
	B.note(rec, "seen", tiers.apply(segua, "campeon"))
	B.note(rec, "seen", tiers.apply(segua, "veterano"))
	_check(B.row(rec, "segua_boss")["tier"] == "campeon" and B.phases(rec, segua).size() == 2 and B.skills(rec, segua).any(func(s): return s["skill"]["id"] == "galope_de_niebla"),
		"the page follows the hardest variant met")

	print("All enemies")
	var all: Dictionary = gs.enemy_catalog()
	_check(all.size() >= 64 and all.keys().all(func(id): return B.lore(id) != ""), "lore for all %d" % all.size())

	print("Saves")
	var data = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	var before: String = JSON.stringify(gs.records["bestiary"])
	gs.apply_save_data(data)
	_check(JSON.stringify(gs.records["bestiary"]) == before and B.shows(gs.records, "rata_de_troje", "drops"), "the Bestiario comes back from a save the same")
	B.note(gs.records, "phase", segua, 0)
	_check(B.row(gs.records, "segua_boss")["phases"] == [0], "…and a phase isn't noted twice after loading")
	data.erase("records")
	gs.apply_save_data(data)
	_check(gs.records["bestiary"].is_empty(), "an older save starts empty")

	await _pages(all)
	await _fight()
	print("\n%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _pages(all: Dictionary) -> void:
	print("The page")
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await ui.settle(6)
	await ui.close_windows(hub)
	gs.records = RecordsScript.fresh()
	await _key(KEY_F2, root)
	var d: Array = ui.windows(hub)
	await _key(KEY_2, d[0])
	var card = d[0].find_child("ArchiveCard", true, false)
	var page = card.page()
	_check(card.tab == "bestiario" and page.ids.size() == all.size(), "2 shows the Bestiario, a row per enemy")
	_check(_texts(page).contains("Vistos: 0 de %d" % all.size()) and not _texts(page).contains("Cadejo"), "unseen ones are ???")
	await ui.close_windows(hub)
	for id in all:
		var e: Dictionary = all[id]
		B.note(gs.records, "seen", load("res://scripts/domain/boss_tiers.gd").apply(e, "campeon"), null, "sotanos")
		for i in 8:
			B.note(gs.records, "killed", e)
		for s in B.skills(gs.records, e):
			B.note(gs.records, "skill", e, s["skill"]["id"])
		for k in 6:
			B.note(gs.records, "phase", e, k)
	_check(all.values().all(func(e): return B.complete(gs.records, e)), "every page can be completed")
	load("res://scripts/ui/archive_card.gd").open(hub, "bestiario")
	await ui.settle()
	page = ui.windows(hub)[0].find_child("ArchiveCard", true, false).page()
	var bad: Array = []
	for id in all:
		page.show_row(id)
		var t: String = _texts(page._detail)
		if not t.contains(str(all[id]["name"])) or not t.contains(B.lore(id)) or t.contains("Se sabrá") or t.contains("por ver"):
			bad.append(id)
	_check(bad.is_empty(), "all %d pages show name and lore, nothing left closed %s" % [all.size(), bad.slice(0, 4)])
	var keep: Dictionary = B.data()["lore"]
	B.data()["lore"] = {}
	page.show_row("espanto")
	page.show_row("rata_de_troje")
	_check(_texts(page._detail).contains("nadie cuenta nada"), "an enemy with no lore yet says so instead of breaking")
	B.data()["lore"] = keep
	await ui.close_windows(hub)
	hub.queue_free()
	await ui.settle()


func _fight() -> void:
	print("In a fight")
	gs.reset_party_from_catalog()
	gs.records = RecordsScript.fresh()
	seed(3)
	_check(gs.start_mission("res://data/regions/sotanos.json"), "an expedition starts")
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await ui.settle(6)
	ex._combat.instant = true
	ex._start_combat(gs.objective_node_id)
	await ui.settle(6)
	var foes: Array = ex._combat.enemies
	_check(foes.size() > 0 and foes.all(func(e): return B.seen(gs.records, e["id"])), "the enemies of a real fight are noted")
	var foe: Dictionary = foes[0]
	ex._show_enemy_info(foe)
	await ui.settle()
	_check(ex._btn_bestiary.is_visible_in_tree(), "an enemy's panel has the Bestiario button")
	await _key(KEY_B, root)
	var d: Array = ui.windows(ex)
	_check(d.size() == 1 and d[0].find_child("ArchiveCard", true, false).page().selected == foe["id"], "B opens the Bestiario at that enemy")
	await ui.close_windows(ex)
	ex._show_hero_info(gs.party[0])
	_check(not ex._btn_bestiary.visible, "a hero's panel doesn't")
	ex._combat._apply_damage_to_enemy(foe, 99999)
	_check(B.killed(gs.records, foe["id"]) == 1, "a kill is counted")
	ex._combat._apply_damage_to_enemy(foe, 99999)
	_check(B.killed(gs.records, foe["id"]) == 1, "…once")
	for i in 40:
		if gs.records["bestiary"].values().any(func(r): return not r["skills"].is_empty()):
			break
		for e in ex._combat.enemies:
			if not e.get("dead", false) and gs.living_party_count() > 0:
				for h in gs.party:
					h["hp"] = h["hp_max"]
				await ex._combat._enemy_turn(e)
	_check(gs.records["bestiary"].values().any(func(r): return not r["skills"].is_empty()), "the skills enemies use are noted")
	ex.queue_free()
	await ui.settle()
