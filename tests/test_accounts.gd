extends SceneTree

## Cuentas pendientes (P10, docs/17): hearing ghosts out and settling them, what each one needs, what
## breaks it, who turns up on a map, interest, and what is left in the campaign's records.
##   godot --headless --path . -s tests/test_accounts.gd

const A := preload("res://scripts/domain/accounts.gd")
const B := preload("res://scripts/domain/bestiary.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")
const SOTANOS := "res://data/regions/sotanos.json"

var _fail: int = 0
var gs
var cc
var won: Array = []
var log_lines: PackedStringArray = PackedStringArray()


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


class StubUnit extends RefCounted:
	const COLOR_STRESS := Color.WHITE
	var data: Dictionary
	var settled: int = 0
	var died: int = 0

	func _init(d: Dictionary) -> void:
		data = d

	func play_action(_k: String = "") -> void:
		pass

	func play_hurt(_a: int = 0, _c: bool = false) -> void:
		pass

	func play_death(_a: int = 0, _c: bool = false) -> void:
		died += 1

	func play_settled() -> void:
		settled += 1

	func play_heal(_a: int = 0, _s: int = 0) -> void:
		pass

	func float_text(_t: String = "", _c: Color = Color.WHITE) -> void:
		pass

	func refresh() -> void:
		pass

	func set_active(_on: bool = false) -> void:
		pass

	func set_targeted(_on: bool = false) -> void:
		pass

	func is_dead() -> bool:
		return bool(data.get("dead", false))

	func get_parent():
		return null


## A fight of the given kinds in the Sótanos, everyone fresh; enemies can't hurt anybody.
func _fight(ids: Array, opts: Dictionary = {}) -> void:
	if cc != null:
		cc.queue_free()
	won = []
	log_lines.clear()
	gs.mission_accounts = {"ledger": false, "met": []}
	gs.mission_light = 100
	gs.mission_nodes_index["t"] = {"type": "combat", "enemy_ids": ids.duplicate(), "enemy_id": ids[0], "is_boss": bool(opts.get("boss", false)), "is_elite": bool(opts.get("elite", false))}
	gs.build_combat_context_for_node("t")
	for h in gs.party:
		h["hp"] = h["hp_max"]
		h["dead"] = false
		h["al_borde"] = false
		h["statuses"] = {}
		h["stress"] = 0
	cc = load("res://scripts/combat/combat_controller.gd").new()
	cc.instant = true
	root.add_child(cc)
	cc.combat_over.connect(func(v): won.append(v))
	cc.logged.connect(func(t, _c): log_lines.append(t))
	cc.enemy_spawner = func(e: Dictionary): return StubUnit.new(e)
	var foes: Array = gs.combat_context["enemies"]
	for e in foes:
		_calm(e)
	cc.start(gs.party, foes, gs.party.map(func(h): return StubUnit.new(h)), foes.map(func(e): return StubUnit.new(e)),
		bool(opts.get("elite", false)), bool(opts.get("boss", false)), false, true)


func _calm(e: Dictionary) -> void:
	e["skills"] = [{"id": "nada", "name": "Nada", "basic": true, "damage": [0, 0], "accuracy": -200, "target": "single"}]
	for k in ["summon", "cycle", "telegraph", "grudge", "riposte_when_marked", "phases"]:
		e.erase(k)


func _foe(id: String, nth: int = 0) -> Dictionary:
	return cc.enemies.filter(func(e): return str(e["id"]) == id)[nth]


## Passes turns until `hero` is up.
func _until(hero: Dictionary) -> void:
	for _k in 12:
		if is_same(cc.active_hero(), hero) or not cc.is_running():
			return
		cc.pass_turn()


func _listen(e: Dictionary) -> Dictionary:
	var h: Dictionary = cc.active_hero()
	cc.listen(e)
	return h


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	seed(5)
	BalanceScript.override("arenas.chance", 0.0)
	gs.reset_party_from_catalog()
	_check(gs.start_mission(SOTANOS), "an expedition starts in the Sótanos")
	_peon()
	_espanto()
	_sombra()
	_servants_and_boss()
	_breaking()
	_retreat()
	_interest()
	_maps()
	_clues()
	_records()
	_images()
	await _screen(false)
	await _screen(true)
	BalanceScript.reset()
	print("FAILED: %d" % _fail if _fail else "all ok")
	quit(1 if _fail else 0)


func _fresh_book() -> void:
	gs.records["accounts"] = A.fresh()
	gs.records["bestiary"] = {}


func _peon() -> void:
	print("Peón penado")
	_fresh_book()
	_fight(["peon_penado"])
	var p: Dictionary = _foe("peon_penado")
	_check(str(p.get("person", "")) != "" and p["name"] == "Peón penado", "somebody from the list, not named until heard")
	var o: Dictionary = cc.account_option(p)
	_check(o["action"] == "listen" and o["ok"] and "8" in str(o["price"][0]), "first he has to be heard: %s" % str(o["price"]))
	cc.settle(p)
	_check(cc.is_running() and not p["dead"], "nobody can settle before hearing him")
	var h: Dictionary = _listen(p)
	_check(int(h["stress"]) == A.listen_stress(), "hearing him costs %d stress" % A.listen_stress())
	_check(gs.account_known(p) and B.shows(gs.records, "peon_penado", "lore"), "what he wants is written down, and his page's story is open")
	_check(cc.account_option(p)["action"] == "listen" and not cc.account_option(p)["ok"], "another hero can't settle what this one heard")
	_until(h)
	gs.colones = 50
	o = cc.account_option(p)
	_check(o["action"] == "settle" and not o["ok"] and "120" in str(o["missing"]), "without the colones he stays: %s" % str(o["missing"]))
	gs.colones = 500
	cc.settle(p)
	_check(gs.colones == 380 and p["settled"] and won == [true], "120 colones, he leaves and the fight is won")
	_check(gs.mission_nodes_index["t"]["enemy_ids"] == ["peon_penado"], "the room still says who was in it")
	_check(cc.enemy_units[0].settled == 1 and cc.enemy_units[0].died == 0, "he goes in peace, with no death on the stage")
	_check(log_lines.has(tr("Se acabó la pelea: el último se fue en paz.")), "the last line says so")
	_check(gs.roll_drops(cc.enemies)["got"].is_empty(), "and he drops nothing")
	_check(int(B.row(gs.records, "peon_penado")["killed"]) == 1, "his Bestiario page counts him")
	# The ledger.
	_fresh_book()
	gs.colones = 0
	_fight(["peon_penado", "mandador_en_pena", "peon_penado"])
	var m: Dictionary = _foe("mandador_en_pena")
	_check(cc.account_option(m)["action"] == "", "the Mandador keeps the books: he can only be fought")
	cc._apply_damage_to_enemy(m, 999)
	_check(bool(gs.mission_accounts["ledger"]), "his ledger falls with him")
	o = cc.account_option(_foe("peon_penado"))
	_check(o["action"] == "settle" and o["ok"], "with it nobody has to be heard: %s" % str(o["price"]))
	cc.settle(_foe("peon_penado"))
	_check(won == [true] and cc.enemies.filter(func(e): return bool(e.get("settled", false))).size() == 2 and gs.colones == 0, "every peón leaves at once, for free")


func _espanto() -> void:
	print("Espanto del Sótano")
	_fresh_book()
	_fight(["espanto"])
	var e: Dictionary = _foe("espanto")
	var h: Dictionary = _listen(e)
	_until(h)
	var o: Dictionary = cc.account_option(e)
	_check(o["action"] == "settle" and not o["ok"] and str(o["missing"][0]) == str(A.kind("espanto")["missing_text"]), "without his name he stays, and the button says where to look")
	gs.records["accounts"]["names"].append(e["person"])
	var before: int = int(h["stress"])
	cc.settle(e)
	_check(won == [true] and int(h["stress"]) == before + 6, "with it he leaves; saying it costs 6 stress")


func _sombra() -> void:
	print("Sombra de cuadrilla")
	_fresh_book()
	_fight(["sombra_cuadrilla"], {"elite": true})
	var s: Dictionary = _foe("sombra_cuadrilla")
	_until(gs.party[2])
	_check(not cc.account_option(s)["ok"], "only position 1 can hear them: %s" % str(cc.account_option(s)["missing"]))
	_until(gs.party[0])
	_listen(s)
	gs.mission_light = 50
	_until(gs.party[0])
	_check(not cc.account_option(s)["ok"] and "51" in str(cc.account_option(s)["missing"]), "in the dark they don't come up")
	gs.mission_light = 60
	cc.settle(s)
	_check(won == [true] and gs.mission_light == 50, "with light they do, for 10 Luz")


func _servants_and_boss() -> void:
	print("Sirvientes y Mayordomo")
	_fresh_book()
	gs.colones = 1000
	var squad := ["mayordomo_hundido", "sirviente_ahogado", "sirviente_ahogado"]
	_fight(squad, {"boss": true})
	var boss: Dictionary = _foe("mayordomo_hundido")
	var s1: Dictionary = _foe("sirviente_ahogado", 0)
	var s2: Dictionary = _foe("sirviente_ahogado", 1)
	_check(str(s1.get("account", "")) != "" and str(s1.get("person", "")) == "", "his servants have an account and no name in the list")
	var h: Dictionary = _listen(s1)
	_check(cc.account_option(s2)["action"] == "settle", "once one was heard, the other needs no hearing")
	var tier: String = gs.mission_difficulty["id"]
	gs.mission_difficulty["id"] = "campeon"
	_check(cc.account_option(s2)["action"] == "listen", "but at Campeón each one has to be heard")
	gs.mission_difficulty["id"] = tier
	var other: Dictionary = cc.active_hero()
	cc.settle(s2)
	_check(s2["settled"] and (other["statuses"].has("veneno") or int(other["hp"]) < int(other["hp_max"])), "whoever takes the bottle drinks it")
	_until(h)
	cc.settle(s1)
	h = _listen(boss)
	_until(h)
	_check(not cc.account_option(boss)["ok"], "still in one piece, he won't go: %s" % str(cc.account_option(boss)["missing"]))
	boss["hp"] = int(int(boss["hp_max"]) * 0.3)
	cc.settle(boss)
	_check(won == [true] and gs.colones == 600, "worn down, with nobody left to serve and 400 colones, he retires")
	var row: Dictionary = gs.account_row(boss)
	_check(row["settled"] == ["aprendiz"] and not A.is_closed(gs.records["accounts"], "sotanos", "mayordomo_hundido", boss["person"]), "one payment of three: he is back on the next hunt")
	_fight(squad, {"boss": true})
	_check(bool(_foe("mayordomo_hundido")["paid_before"]) and A.price(_foe("mayordomo_hundido"), false).is_empty(), "but this difficulty is already paid")
	cc._apply_damage_to_enemy(_foe("sirviente_ahogado"), 999)
	_check(str(cc.account_option(_foe("mayordomo_hundido"))) != "" and A.missing(cc.active_hero(), _foe("mayordomo_hundido"), cc.party, cc.enemies, gs.account_ctx()).size() >= 3, "kill a servant and he won't be dismissed in this fight")


func _breaking() -> void:
	print("What breaks it")
	_fresh_book()
	gs.colones = 1000
	_fight(["peon_penado"])
	var p: Dictionary = _foe("peon_penado")
	var h: Dictionary = _listen(p)
	cc._apply_damage_to_enemy(p, 3)
	_until(h)
	_check(cc.account_option(p)["action"] == "listen" and cc.account_option(p)["ok"], "a blow ends the talk; he can be heard again")
	cc.listen(p)
	p["statuses"] = {"sangrado": {"turns": 3, "value": 2}}
	_until(h)
	_check(cc.account_option(p)["action"] == "listen", "bleeding ends it too")
	p["statuses"] = {}
	cc.listen(p)
	h["al_borde"] = true
	_check(A.listener(p, cc.party).is_empty(), "so does the listener falling Al Borde")
	_until(h)
	_check(not cc.account_option(p)["ok"], "and nobody listens Al Borde")
	h["al_borde"] = false
	h["dead"] = true
	_check(A.listener(p, cc.party).is_empty(), "or dying")
	h["dead"] = false


func _retreat() -> void:
	print("Leaving the room")
	_fresh_book()
	gs.colones = 1000
	_fight(["peon_penado", "vigia_porton"], {"elite": true})
	var p: Dictionary = _foe("peon_penado")
	var h: Dictionary = _listen(p)
	_until(h)
	cc.settle(p)
	_check(cc.is_running(), "the rest of the squad fights on")
	gs.build_combat_context_for_node("t")
	var ids: Array = gs.combat_context["enemies"].map(func(e): return str(e["id"]))
	_check(ids == ["vigia_porton"], "back in the room, the settled one is not there: %s" % str(ids))
	_check(gs.leader_hp_mult(gs.mission_nodes_index["t"]) == 1.0, "and nobody inherits the elite's PV")


func _interest() -> void:
	print("Interest")
	_fresh_book()
	_fight(["peon_penado"])
	var p: Dictionary = _foe("peon_penado")
	var hp0: int = int(p["hp_max"])
	var dmg0: float = float(gs.mission_difficulty["enemy_dmg"])
	var who: String = p["person"]
	cc._apply_damage_to_enemy(p, 999)
	cc._check_end()
	_check(int(gs.account_row(p)["kills"]) == 1, "killing him leaves the account open, with one death on it")
	for q in A.region("sotanos")["peon_penado"]:
		if q != who:
			A.row_of(gs.records["accounts"], "sotanos", "peon_penado", q, true)["settled"].append("aprendiz")
	gs.account_row(p)["kills"] = 2
	gs.account_row(p)["heard"] = true
	_fight(["peon_penado"])
	p = _foe("peon_penado")
	_check(p["person"] == who and int(p["hp_max"]) == int(ceil(hp0 * 1.08)) and is_equal_approx(float(p["dmg_mult"]), dmg0 * 1.08), "the same man comes back 8% tougher after two deaths")
	_check(p["name"] == who, "and now they know who he is: %s" % p["name"])
	_check("8%" in "\n".join(A.lines(p, cc.party, true)), "his card says so")
	_check(A.interest("peon_penado", 99) == BalanceScript.int_of("accounts.interest_max"), "with a ceiling")
	_check(A.interest("mayordomo_hundido", 99) == 0, "a boss earns none: his difficulties already do that")
	gs.account_row(p)["settled"].append("aprendiz")
	_fight(["peon_penado"])
	_check(not cc.enemies.any(func(e): return str(e["id"]) == "peon_penado"), "with every peón settled, something else is in the room")


func _maps() -> void:
	print("Who turns up")
	_fresh_book()
	var doubles: int = 0
	var unnamed: int = 0
	var ghosts: int = 0
	var clue_maps: int = 0
	var lost_maps: int = 0
	for k in 150:
		gs.end_mission_abandon()
		seed(k)
		gs.start_mission(SOTANOS)
		var seen: Array = []
		var lost: bool = false
		for id in gs.mission_nodes_index:
			var nd: Dictionary = gs.mission_nodes_index[id]
			for kd in nd.get("people", {}):
				lost = lost or kd == "espanto"
				for p in nd["people"][kd]:
					ghosts += 1
					doubles += 1 if seen.has(p) else 0
					seen.append(p)
			for kd in ["espanto", "peon_penado", "sombra_cuadrilla", "mayordomo_hundido"]:
				unnamed += maxi(Array(nd.get("enemy_ids", [])).count(kd) - Array(nd.get("people", {}).get(kd, [])).size(), 0)
		if lost:
			lost_maps += 1
			clue_maps += 1 if gs.mission_nodes_index.values().any(func(n): return A.data()["name_curios"].has(str(n.get("curio_id", "")))) else 0
	_check(doubles == 0 and unnamed == 0 and ghosts > 200, "%d ghosts on 150 maps: each has a name and nobody is there twice" % ghosts)
	_check(clue_maps * 2 > lost_maps, "over half the maps with an espanto can tell his name (%d of %d)" % [clue_maps, lost_maps])
	for kd in A.region("sotanos"):
		for p in A.region("sotanos")[kd]:
			A.row_of(gs.records["accounts"], "sotanos", kd, p, true)["settled"] = A.DIFFICULTIES.duplicate()
	var empty: int = 0
	var back: int = 0
	for k in 40:
		gs.end_mission_abandon()
		gs.start_mission(SOTANOS)
		for id in gs.mission_nodes_index:
			var nd: Dictionary = gs.mission_nodes_index[id]
			if ["combat", "elite", "boss"].has(str(nd.get("type", ""))):
				empty += 1 if Array(nd.get("enemy_ids", [])).is_empty() else 0
				for kd in ["espanto", "peon_penado", "sombra_cuadrilla"]:
					back += Array(nd["enemy_ids"]).count(kd)
	_check(empty == 0 and back == 0, "with every account closed the rooms still have enemies, and none of them")
	_check(A.tally(gs.records["accounts"], "sotanos") == [7, 7], "7 of 7 accounts closed")


func _clues() -> void:
	print("Names and the ledger on the map")
	_fresh_book()
	gs.end_mission_abandon()
	gs.start_mission(SOTANOS)
	var nd: Dictionary = gs.current_node()
	nd["curio_id"] = "retrato_del_abuelo"
	var out: Dictionary = gs.pick_curio_option(gs.curio_options(gs.get_curio("retrato_del_abuelo"))[0])
	var names: Array = gs.records["accounts"]["names"]
	_check(names.size() == 1 and names[0] in "\n".join(gs.apply_event_outcome(out)), "the portrait has a name on the back: %s" % str(names))
	nd["curio_id"] = "libreta_de_deudas"
	gs.pick_curio_option(gs.curio_options(gs.get_curio("libreta_de_deudas")).back())
	_check(names.size() == 2 and bool(gs.mission_accounts["ledger"]), "the ledger has another, and goes with the party")
	nd["curio_id"] = "caja_abuelo"
	out = gs.pick_curio_option(gs.curio_options(gs.get_curio("caja_abuelo")).back())
	_check(not out.has("clue"), "with every name known, a curio is only a curio")


func _records() -> void:
	print("Saved")
	gs.records["accounts"] = {"names": ["Práxedes Mena"], "people": {"sotanos": {"peon_penado": {"Peón Nolasco": {"heard": true, "kills": 3, "settled": []}}}}}
	var clean: Dictionary = RecordsScript.sanitize(JSON.parse_string(JSON.stringify(gs.records)), 1)
	_check(JSON.stringify(clean["accounts"]) == JSON.stringify(gs.records["accounts"]), "the accounts come back from a save the same")
	_check(A.sanitize({"people": {"sotanos": 4, "x": {"y": {"z": "no"}}}, "names": 3}) == {"names": [], "people": {}}, "damaged ones are dropped")
	_check(RecordsScript.sanitize({"log": []}, 3)["accounts"] == A.fresh(), "an older save starts with none")


## The whole thing on the real screen, from the keyboard (0 hears, 0 settles) or with a gamepad alone (P10-05).
func _screen(pad: bool) -> void:
	print("On screen, with %s" % ("a gamepad" if pad else "the keyboard"))
	_fresh_book()
	if cc != null:
		cc.queue_free()
		cc = null
	gs.end_mission_abandon()
	gs.start_mission(SOTANOS)
	gs.colones = 500
	gs.mission_light = 100
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await process_frame
	ex._combat.instant = true
	gs.mission_nodes_index["t"] = {"type": "combat", "enemy_ids": ["peon_penado", "vigia_porton"], "enemy_id": "peon_penado", "label": "t"}
	ex._start_combat("t")
	for e in ex._combat.enemies:
		_calm(e)
	for h in gs.party:
		h["stress"] = 0
	var hero: Dictionary = await _screen_turn(ex, {})
	var ghost: Dictionary = ex._combat.enemies[0]
	var b = ex._bar_kids().back()
	_check(b.hotkey == "0" and not b.disabled and "Escuchar" in b.brief_title, "the last action is about the ghost: %s" % b.brief_title)
	_check(b.focus_mode != Control.FOCUS_NONE and ex._bar_kids().size() == hero["skill_ids"].size() + 6, "and it can be reached like the others")
	_check(ex._enemy_units[0].get_node_or_null("%Account") != null or not ex._enemy_units[0].find_children("Account", "", true, false).is_empty(), "the ghost carries its ledger")
	await _ask(ex, pad)
	var until: int = Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < until and not ex._combat.enemies[0].has("_listener"):
		await process_frame
	await process_frame
	_check(int(hero["stress"]) >= A.listen_stress() and not A.listener(ex._combat.enemies[0], gs.party).is_empty(), "%s hears it out" % ("A" if pad else "0"))
	await _screen_turn(ex, hero)
	b = ex._bar_kids().back()
	_check("Saldar" in b.brief_title and "120" in str(b.brief_lines), "on that hero's next turn it is for settling: %s" % str(b.brief_lines))
	ex._select_enemy(ex._combat.enemies[1])
	_check("Saldar" in ex._bar_kids().back().brief_title, "picking an enemy with no account changes nothing")
	await _ask(ex, pad)
	await process_frame
	await _screen_turn(ex, {})
	_check(bool(ghost.get("settled", false)) and gs.colones == 380, "%s closes the account" % ("A" if pad else "0"))
	_check(ex._bar_kids().back().hotkey == "9", "with no ghosts left the button is gone")
	ex._combat._apply_damage_to_enemy(ex._combat.enemies[0], 999)  # the settled one moved to the back
	ex._combat._check_end()
	await create_timer(1.0).timeout
	ex.queue_free()


## The last action of the bar: its key, or walked to with the d-pad and A.
func _ask(ex, pad: bool) -> void:
	if not pad:
		_key(KEY_0)
		return
	for i in 14:
		if root.gui_get_focus_owner() == ex._bar_kids().back():
			break
		await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(root.gui_get_focus_owner() == ex._bar_kids().back(), "the d-pad reaches the last action")
	await _pad(JOY_BUTTON_A)


func _pad(button: int) -> void:
	for on in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		ev.pressed = on
		ev.pressure = 1.0 if on else 0.0
		Input.parse_input_event(ev)
		await process_frame
	for i in 4:
		await process_frame


func _screen_turn(ex, hero: Dictionary) -> Dictionary:
	var until: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < until:
		var up: Dictionary = ex._combat.active_hero()
		if not up.is_empty() and ex._combat._awaiting_hero:
			if hero.is_empty() or is_same(up, hero):
				return up
			ex._combat.pass_turn()
		await process_frame
	return {}


func _key(code: int) -> void:
	for on in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = on
		root.push_input(ev)


func _images() -> void:
	print("Mirror images")
	_fresh_book()
	_fight(["peon_penado"])
	cc._spawn_clones(_foe("peon_penado"), {"count": 1})
	_check(cc.enemies.size() == 2 and not A.has_account(cc.enemies[1]), "a reflection has no account of its own")
