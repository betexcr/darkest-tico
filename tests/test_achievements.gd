extends SceneTree

## Logros (P9-82): every achievement in data/achievements.json is unlocked here from the state or
## the moment that earns it (the validator checks that each id is in this file), secret ones hide
## their text, they are kept in the records file and not in the campaign, and nothing happens in
## `-s` runs unless a test switches it on.
##   godot --headless --path . -s tests/test_achievements.gd

const A := preload("res://scripts/domain/achievements.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")

var _fail: int = 0
var gs
var ach
var recs
var ui
var Toast: GDScript
var _unlocked: Array = []


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _fresh() -> void:
	gs.reset_party_from_catalog()
	gs.records = RecordsScript.fresh()
	gs.regions_cleared = {}
	gs.story_flags = {}
	gs.building_levels = {}
	gs.week = 1
	gs.colones = 100


## Unlocks `id` from a fresh campaign that doesn't have it, then only after `earn`.
func _earns(id: String, earn: Callable, moment: String = "town", facts: Dictionary = {}, near: Dictionary = {}) -> void:
	recs.set_record("achievements", {})
	_fresh()
	if not near.is_empty():
		ach.check(moment, near)
	else:
		ach.check("town")
	var early: bool = ach.done().has(id)
	earn.call()
	var got: Array = ach.check(moment, facts)
	_check(not early and got.has(id) and ach.done().has(id), "%s (%s)" % [id, A.by_id(id).get("name", "?")])
	if not _unlocked.has(id):
		_unlocked.append(id)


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
	ach = root.get_node("Achievements")
	recs = root.get_node("Records")
	ui = load("res://tests/screens_lib.gd").new(self)
	Toast = load("res://scripts/ui/achievement_toast.gd")

	print("Off in -s runs")
	_fresh()
	gs.colones = 99999
	_check(not ach.enabled and ach.check("town").is_empty() and ach.done().is_empty(), "no check does anything until a test switches it on")
	ach.enabled = true
	gs.dev_infinite_money = true
	_check(ach.check("town").is_empty(), "nor while the dev menu's endless money is on")
	gs.dev_infinite_money = false

	print("The campaign")
	var none := func(): pass
	_earns("cuadrilla_de_confianza", func(): gs.records["totals"]["objective"] = 10)
	_earns("quince_semanas", func(): gs.week = 15)
	for r in [["carta_de_despido", "sotanos"], ["no_era_yegua", "bosque"], ["fin_de_zafra", "canaverales"], ["ultima_misa", "pueblo_fantasma"],
			["se_apago_la_fragua", "ruinas_volcanicas"]]:
		_earns(r[0], func(): gs.record_region_clear(r[1], "aprendiz"))
	_earns("comarca_en_paz", _clear_all.bind("campeon"))
	_earns("la_llave", func():
		for c in load("res://scripts/domain/story.gd").components():
			gs.story_flags[load("res://scripts/domain/story.gd").component_flag(str(c["id"]))] = true)
	_earns("las_memorias", _clear_all.bind("aprendiz"))
	_earns("planilla_completa", func():
		_clear_all("aprendiz")
		_build_all())
	_earns("mil_sustos", func(): gs.roster[0]["resolve_level"] = 6)
	_earns("siete_manas", func():
		var h: Dictionary = gs.roster[0]
		var t: Dictionary = gs._heroes_by_id[h["hero_id"]]
		h["skill_known"] = t["skill_ids"] + t["extra_skill_ids"])
	_earns("filo_que_canta", func(): gs.roster[0]["gear_ranks"] = {"weapon": 5})
	_earns("botija_llena", func(): gs.colones = 10000)
	_earns("obra_terminada", func(): _build("cantina"))
	_earns("hacienda_de_antes", _build_all)
	_earns("bien_vestido", func():
		var pair: Array = gs._items_by_id.values().filter(func(i): return str(i.get("set", "")) == "sabanero").slice(0, 2).map(func(i): return str(i["id"]))
		var h: Dictionary = gs.roster[0]
		for i in 2:
			h["equipment"]["accessory%d" % (i + 1)] = pair[i])
	_earns("flores_en_la_tumba", func():
		gs.graveyard = []
		var h: Dictionary = gs.roster[3]
		h["dead"] = true
		RecordsScript.bury(gs.records, h, 1)
		gs.leave_flowers(int(h["uid"])))
	_earns("cuaderno_de_campo", func(): _meet(40, 0))
	_earns("los_conocemos", func(): _meet(15, 8))
	_earns("se_acabo_el_pacto", _end.bind("romper"))
	_earns("cuentas_claras", _end.bind("cerrar"))
	_earns("de_tal_palo", _end.bind("firmar"))
	_earns("todos_a_la_mesa", _end.bind("romper"))
	recs.set_record("achievements", {})
	_fresh()
	_end("romper")
	for i in 4:
		RecordsScript.bury(gs.records, {"uid": 900 + i, "name": "X", "hero_id": "campesino_machetero"}, 1)
	_check(not ach.check("town").has("todos_a_la_mesa"), "…and not with four graves")

	print("A fight")
	var win := {"boss": false, "roaming": false, "rounds": 5, "light": 60, "living": 4, "at_borde": 0}
	var with := func(more: Dictionary) -> Dictionary:
		var f: Dictionary = win.duplicate()
		f.merge(more, true)
		return f
	_earns("el_que_andaba_suelto", none, "fight", with.call({"roaming": true}), win)
	_earns("ni_tiempo_de_asustarse", none, "fight", with.call({"boss": true, "rounds": 4}), with.call({"boss": true}))
	_earns("con_la_luz_apagada", none, "fight", with.call({"light": 0}), with.call({"light": 1}))
	_earns("ultimo_en_pie", none, "fight", with.call({"boss": true, "living": 1}), with.call({"living": 1}))
	_earns("a_un_pelo", none, "fight", with.call({"at_borde": 2}), with.call({"at_borde": 1}))
	_earns("pleito_largo", none, "fight", with.call({"rounds": 12}), with.call({"rounds": 11}))

	print("An expedition")
	var trip := {"result": "objective", "difficulty": "aprendiz", "rooms": 6, "camps": 1, "deaths": 1, "virtues": 0}
	var trip_with := func(more: Dictionary) -> Dictionary:
		var f: Dictionary = trip.duplicate()
		f.merge(more, true)
		return f
	_earns("primer_regreso", none, "expedition", trip, trip_with.call({"result": "flee"}))
	_earns("grado_campeon", none, "expedition", trip_with.call({"difficulty": "campeon"}), trip)
	_earns("de_un_tiron", none, "expedition", trip_with.call({"camps": 0, "rooms": 8}), trip_with.call({"rooms": 8}))
	_earns("se_crecio", none, "expedition", trip_with.call({"virtues": 1}), trip)
	_earns("correr_es_vivir", none, "expedition", trip_with.call({"result": "flee", "deaths": 0}), trip_with.call({"result": "flee"}))
	_earns("nadie_volvio", none, "expedition", trip_with.call({"result": "defeat", "deaths": 4}), trip)
	_check(_unlocked.size() == A.all().size(), "all %d were unlocked here" % A.all().size())

	await _screens()
	await _notice_and_page()
	_store()
	print("\n%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _clear_all(difficulty: String) -> void:
	for r in ["sotanos", "bosque", "canaverales", "pueblo_fantasma", "ruinas_volcanicas"]:
		gs.record_region_clear(r, difficulty)


func _build(b: String) -> void:
	var up = load("res://scripts/domain/building_upgrades.gd")
	gs.building_levels[b] = {}
	for t in up.tracks(b):
		gs.building_levels[b][str(t["id"])] = up.max_level(t)


func _build_all() -> void:
	for b in load("res://scripts/domain/building_upgrades.gd").building_ids():
		_build(b)


func _meet(n: int, kills: int) -> void:
	var b = load("res://scripts/domain/bestiary.gd")
	for id in gs.enemy_catalog().keys().slice(0, n):
		var e: Dictionary = gs.enemy_data(id)
		b.note(gs.records, "seen", e, null, "sotanos")
		for i in kills:
			b.note(gs.records, "killed", e)
		for s in e["skills"]:
			b.note(gs.records, "skill", e, s["id"])
		for k in 6:
			b.note(gs.records, "phase", e, k)


func _end(ending: String) -> void:
	_clear_all("aprendiz")
	gs.story_flags["finale_pending"] = true
	gs.choose_ending(ending)


## The real screens report the moments: a boss fight won and the expedition it ends.
func _screens() -> void:
	print("From the real screens")
	recs.set_record("achievements", {})
	_fresh()
	seed(5)
	gs.start_mission("res://data/regions/sotanos.json")
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await ui.settle(6)
	ex._combat.instant = true
	ex._start_combat(gs.objective_node_id)
	await ui.settle(4)
	gs.mission_light = 0
	for e in ex._combat.enemies:
		ex._combat._apply_damage_to_enemy(e, 99999)
	ex._on_combat_over(true)
	await ui.settle(4)
	if gs.mission_active:
		ex._mission.go_home()
	var d: Dictionary = ach.done()
	_check(d.has("con_la_luz_apagada") and d.has("ni_tiempo_de_asustarse"), "a won boss fight is checked (%s)" % ", ".join(d.keys()))
	_check(d.has("primer_regreso"), "so is the expedition it ends")
	ex.queue_free()
	gs.end_mission_abandon()
	await ui.settle()


func _notice_and_page() -> void:
	print("The notice and the page")
	recs.set_record("achievements", {})
	_fresh()
	if Toast._layer != null:
		Toast._layer._queue.clear()
		Toast._layer._done()
	await ui.settle(4)
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await ui.settle(6)
	await ui.close_windows(hub)
	_check(ach.done().is_empty() and Toast.current() == null, "a new campaign unlocks nothing")
	gs.colones = 10000
	hub._refresh()
	hub._refresh()
	await ui.settle(4)
	_check(ach.done().keys() == ["botija_llena"], "the town checks itself when it changes")
	var card: Control = Toast.current()
	_check(card != null and _texts(card).contains("Botija llena"), "the notice names it")
	_check(card.mouse_filter == Control.MOUSE_FILTER_IGNORE and card.find_children("*", "BaseButton", true, false).is_empty(), "and takes no clicks or focus")
	gs.colones = 0
	hub._refresh()
	await ui.settle(4)
	_check(ach.done().has("botija_llena"), "spending the colones doesn't take it away")
	load("res://scripts/ui/archive_card.gd").open(hub, "logros")
	await ui.settle()
	var page = ui.windows(hub)[0].find_child("ArchiveCard", true, false).page()
	_check(page.ids.size() == A.all().size() and page.ids[0] == "botija_llena", "the page lists them all, unlocked first")
	var secrets: Array = A.all().filter(func(a): return a.get("secret", false))
	var all_text: String = _texts(page)
	for a in secrets:
		page.show_row(a["id"])
		all_text += _texts(page._detail)
	_check(secrets.size() >= 5 and secrets.all(func(a): return not all_text.contains(a["name"]) and not all_text.contains(a["text"])), "secret ones hide name and text")
	await ui.close_windows(hub)
	ach.check("fight", {"light": 0})
	load("res://scripts/ui/archive_card.gd").open(hub, "logros", "con_la_luz_apagada")
	await ui.settle()
	page = ui.windows(hub)[0].find_child("ArchiveCard", true, false).page()
	_check(_texts(page._detail).contains("Con la luz apagada"), "until they are unlocked")
	await ui.close_windows(hub)
	hub.queue_free()
	await ui.settle()


func _store() -> void:
	print("Where they are kept")
	_check(not JSON.stringify(gs.to_save_dict()).contains("botija_llena"), "not in the campaign's save")
	var ids: Array = []
	ach.unlocked.connect(func(id, store): ids.append([id, store]))
	ach.sync()
	_check(ids.has(["botija_llena", "ACH_BOTIJA_LLENA"]), "sync() tells a store about the ones already unlocked")
	recs.path = "user://test_achievements_records.json"
	recs.enabled = true
	recs.set_record("achievements", ach.done())
	recs._records = {}
	recs.load_records()
	_check(ach.done().has("botija_llena") and ach.done()["botija_llena"].has("date"), "they come back from the records file")
	gs.reset_party_from_catalog()
	_check(ach.done().has("botija_llena"), "a new campaign keeps them")
	recs.enabled = false
	for f in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(recs.path + f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(recs.path + f))
