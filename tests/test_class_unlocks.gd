extends SceneTree

## Class unlocks (P6-24, doc 03 "Unlock and Progression Notes"): 8 classes at the Terminal from
## the start; the rest come from boss clears and building upgrades; the starting party and the
## recruits only use open classes; the reports and the Terminal say what opened / what's missing;
## nothing new in the save (worked out from regions_cleared and building_levels).
##   godot --headless --path . -s tests/test_class_unlocks.gd

const ClassUnlocksScript := preload("res://scripts/domain/class_unlocks.gd")

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.reset_party_from_catalog()
	gs.active_event_id = ""
	gs.regions_cleared = {}
	gs.building_levels = {}

	# A new campaign: 8 open classes, the other 8 each say what brings them.
	var open: Array = gs.unlocked_class_ids()
	_check(open.size() == 8, "8 classes open at the start (got %d)" % open.size())
	for id in ["campesino", "montador", "guachiman", "abuela", "medica_josefina", "curandero", "exorcista", "tecnologo"]:
		_check(open.has(id), "%s is open from the start" % id)
	var locked: Array = gs.locked_classes()
	_check(locked.size() == gs._heroes_by_id.size() - 8, "every other class is locked")
	for c in locked:
		_check(str(c["reason"]).begins_with("Llega al "), "%s says what brings it: %s" % [c["name"], c["reason"]])

	# Recruits, the random starting party and random event heroes come only from open classes.
	for _k in 20:
		gs.refresh_recruits()
		for r in gs.recruit_pool:
			if not open.has(str(r.get("hero_id", ""))):
				_check(false, "recruit of a locked class: %s" % r.get("hero_id", ""))
	_check(true, "20 recruit draws: only open classes")
	for _k in 20:
		for id in gs.starter_class_ids_random():
			if not open.has(str(id)):
				_check(false, "starting party with a locked class: %s" % id)
		if not open.has(str(gs._random_template().get("id", ""))):
			_check(false, "random event hero of a locked class")
	_check(true, "20 starting parties and event heroes: only open classes")

	# A region clear opens its class; the expedition summary announces it.
	var cazadora: Dictionary = gs._heroes_by_id["cazadora_cerro"]
	_check(not gs.is_class_unlocked("cazadora_cerro"), "Cazadora de Cerro locked before the Sótanos boss")
	gs.regions_cleared = {"sotanos": {"aprendiz": 1}}
	_check(gs.is_class_unlocked("cazadora_cerro"), "beating the Sótanos boss brings the Cazadora de Cerro")
	_check(ClassUnlocksScript.lock_reason(cazadora, gs.regions_cleared, gs.building_levels, gs.region_name, gs.region_boss_name) == "",
		"no lock reason once open")
	gs.regions_cleared = {}
	var before: Array = gs.unlocked_class_ids()
	gs.record_region_clear("sotanos", "aprendiz")
	_check(Array(gs._classes_opened_since(before)).has(str(cazadora["name"])), "the clear reports the Cazadora as a new arrival")

	# cleared_count: the Pescador needs three regions.
	gs.regions_cleared = {"sotanos": {"aprendiz": 1}, "bosque": {"aprendiz": 1}}
	_check(not gs.is_class_unlocked("pescador_pacifico"), "Pescador locked with 2 regions cleared")
	gs.regions_cleared["canaverales"] = {"veterano": 1}
	_check(gs.is_class_unlocked("pescador_pacifico"), "Pescador open with 3 regions cleared")

	# A building upgrade brings its class, and buy_upgrade says so.
	gs.regions_cleared = {}
	_check(not gs.is_class_unlocked("artesano_sarchi"), "Artesano locked before the Feria grows")
	var art_reason: String = ""
	for c in gs.locked_classes():
		if c["id"] == "artesano_sarchi":
			art_reason = str(c["reason"])
	_check(art_reason.contains("Tamaño de Puestos"), "the Artesano's reason names the upgrade: " + art_reason)
	gs.reliquias = 50
	gs.colones = 100000
	gs.fragmentos = 5
	var msg: String = gs.buy_upgrade("feria", "feria_puestos")
	_check(gs.is_class_unlocked("artesano_sarchi"), "Tamaño de Puestos 1 brings the Artesano de Sarchí")
	_check(msg.contains("Llega a la Terminal de Buses") and msg.contains(str(gs._heroes_by_id["artesano_sarchi"]["name"])), "buy_upgrade announces the arrival: " + msg)

	# Heroes of a locked class already in the roster stay (old saves, town events).
	gs.building_levels = {}
	var h: Dictionary = gs._instantiate_hero(gs._heroes_by_id["cafetalera"])
	h["uid"] = gs._take_uid()
	gs.roster.append(h)
	var saved: Dictionary = gs.to_save_dict()
	gs.apply_save_data(saved)
	_check(gs.roster.any(func(x): return str(x.get("hero_id", "")) == "cafetalera"), "a Cafetalera already hired stays after a save/load")
	_check(not gs.is_class_unlocked("cafetalera"), "her class is still locked at the Terminal")

	# Unlocks survive a save: they come from regions_cleared + building_levels.
	gs.regions_cleared = {"bosque": {"aprendiz": 1}}
	gs.building_levels = {"cantina": {"cantina_alivio": 1}}
	var s2: Dictionary = gs.to_save_dict()
	gs.regions_cleared = {}
	gs.building_levels = {}
	gs.apply_save_data(s2)
	_check(gs.is_class_unlocked("chaman_bribri") and gs.is_class_unlocked("cafetalera"), "unlocks come back with the save")

	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
