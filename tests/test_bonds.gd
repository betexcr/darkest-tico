extends SceneTree

## Compadres and pleitos (P9-11c): the pure rules (scripts/domain/bonds.gd: pairs, forming,
## effects, grief, the fogata, the week in town), a real fight (armed, mourned, disarmed), the
## save (v24 key, safe default, clean-up) and where the player sees them (hero card, hero
## sheet, the Cantina, the expedition's hero info, the glossary and the hint).
##   godot --headless --path . -s tests/test_bonds.gd

var B: GDScript
var Bal: GDScript
var _fail: int = 0


## Stand-in for BattleUnit (as in tools/sim_combat.gd).
class SimUnit extends RefCounted:
	const COLOR_STRESS := Color.WHITE
	var data: Dictionary

	func _init(d: Dictionary) -> void:
		data = d

	func play_action(_k: String = "") -> void:
		pass

	func play_hurt(_a: int = 0, _c: bool = false) -> void:
		pass

	func play_death(_a: int = 0, _c: bool = false) -> void:
		pass

	func play_heal(_h: int = 0, _s: int = 0) -> void:
		pass

	func float_text(_t: String = "", _c: Color = Color.WHITE) -> void:
		pass

	func is_dead() -> bool:
		return bool(data.get("dead", false))

	func refresh() -> void:
		pass

	func get_parent():
		return null

	func set_active(_v: bool) -> void:
		pass

	func set_targeted(_v: bool) -> void:
		pass


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _hero(uid: int, sex: String = "m", more: Dictionary = {}) -> Dictionary:
	var h: Dictionary = {"uid": uid, "hero_id": "campesino", "sex": sex, "name": "H%d" % uid, "dead": false, "stress": 0,
		"hp": 20, "hp_max": 20, "affliction_id": "", "virtud_id": ""}
	h.merge(more, true)
	return h


func _texts(n: Node, out: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	if n is Label:
		out.append((n as Label).text)
	for c in n.get_children(true):
		_texts(c, out)
	return out


func _run() -> void:
	await process_frame
	B = load("res://scripts/domain/bonds.gd")
	Bal = load("res://scripts/domain/balance.gd")
	var SE: GDScript = load("res://scripts/domain/status_effects.gd")
	var gs = root.get_node("GameState")
	seed(11)

	print("Pairs")
	var a: Dictionary = _hero(3)
	var b: Dictionary = _hero(1, "f")
	var c: Dictionary = _hero(2, "f")
	var d: Dictionary = _hero(4)
	var bonds: Dictionary = {B.key(3, 1): "compadres", B.key(1, 2): "pleito"}
	_check(bonds.has("1:3") and B.between(bonds, a, b) == "compadres" and B.between(bonds, b, a) == "compadres", "one key per pair, whoever comes first")
	_check(B.of(bonds, b, [a, b, c, d]).map(func(x): return x["kind"]) == ["compadres", "pleito"], "a hero's bonds, compadres first")
	_check(B.title("compadres", b, c).begins_with("Comadres") and B.title("compadres", a, b).begins_with("Compadres"), "two women are comadres")
	_check(B.open_pairs(bonds, [a, b, c, d]).size() == 3, "a hero with two bonds makes no more; pairs with one don't repeat")
	var raw: Dictionary = {"3:1": "compadres", "1:9": "pleito", "2:2": "pleito", "x": "pleito", "2:3": "amor", "2:4": "pleito"}
	_check(B.clean(raw, [a, b, c, d]) == {"1:3": "compadres", "2:4": "pleito"}, "a loaded save keeps only what makes sense")
	_check(B.clean(null, [a]).is_empty(), "…and an older save has none")

	print("Forming")
	var made: int = 0
	var sour: int = 0
	var sour_tense: int = 0
	var made_tense: int = 0
	for i in 4000:
		var none: Dictionary = {}
		var m: Dictionary = B.form(none, [a, b, c, d], "fight")
		if not m.is_empty():
			made += 1
			sour += 1 if m["kind"] == "pleito" else 0
			if none.size() != 1:
				_check(false, "one bond at a time")
		var tense: Array = [a, b, c, d].map(func(h): return _hero(int(h["uid"]), "m", {"affliction_id": "nervios"}))
		var mt: Dictionary = B.form({}, tense, "camp")
		if not mt.is_empty():
			made_tense += 1
			sour_tense += 1 if mt["kind"] == "pleito" else 0
	_check(absf(made / 4000.0 - Bal.num("bonds.fight_chance")) < 0.02, "a won fight: %.3f of them" % (made / 4000.0))
	_check(absf(made_tense / 4000.0 - Bal.num("bonds.camp_chance")) < 0.03, "a quiet night: %.3f of them" % (made_tense / 4000.0))
	_check(float(sour) / made < float(sour_tense) / made_tense - 0.15, "tense heroes quarrel more (%.2f, %.2f)" % [float(sour) / made, float(sour_tense) / made_tense])
	_check(B.form({}, [a, _hero(9, "m", {"dead": true})], "camp").is_empty(), "nobody bonds with the dead")

	print("Effects")
	var pair: Dictionary = {B.key(3, 1): "compadres", B.key(1, 2): "pleito"}
	B.arm(pair, [a, b, d])
	_check(SE.stat(a, "accuracy") == Bal.int_of("bonds.compadres_accuracy") and SE.stat(a, "stress_pct") == Bal.int_of("bonds.compadres_stress_pct"), "compadres: %s" % B.effect_text("compadres"))
	_check(SE.stat(b, "stress_pct") == Bal.int_of("bonds.compadres_stress_pct") and SE.stat(d, "accuracy") == 0, "only with those in the fight")
	B.arm(pair, [a, b, c])
	_check(SE.stat(b, "stress_pct") == Bal.int_of("bonds.compadres_stress_pct") + Bal.int_of("bonds.pleito_stress_pct"), "a compadre and a rival add up")
	B.arm({B.key(1, 2): "compadres", B.key(2, 3): "compadres"}, [a, b, c])
	_check(SE.stat(b, "accuracy") == Bal.int_of("bonds.compadres_accuracy"), "two compadres count once")
	B.arm(pair, [a, b, c])
	b["dead"] = true
	B.arm(pair, [a, b, c])
	_check(not a.has("bond_mods") and not c.has("bond_mods"), "the fallen no longer count")
	var lines: PackedStringArray = B.mourn(pair, [a, b, c])
	_check(int(a["stress"]) == Bal.int_of("bonds.grief_stress") and int(c["stress"]) == 0 and lines.size() == 1, "a compadre grieves, a rival doesn't (%s)" % [lines])
	_check(B.mourn(pair, [a, b, c]).is_empty() and int(a["stress"]) == Bal.int_of("bonds.grief_stress"), "…once")
	b["dead"] = false
	b.erase("mourned")
	a["stress"] = 50
	b["stress"] = 50
	c["stress"] = 50
	B.night(pair, [a, b, c])
	_check(int(a["stress"]) == 50 - Bal.int_of("bonds.camp_relief") and int(c["stress"]) == 50 + Bal.int_of("bonds.camp_sting"), "a night at the fogata: %d and %d" % [a["stress"], c["stress"]])

	print("Making peace")
	var eased: int = 0
	for i in 1000:
		var q: Dictionary = {B.key(1, 2): "pleito"}
		if B.care(q, b, c) != "":
			eased += 1
			if not q.is_empty():
				_check(false, "the pleito is gone")
	_check(absf(eased / 1000.0 - Bal.num("bonds.care_ease_chance")) < 0.05, "caring for a rival: %.2f" % (eased / 1000.0))
	_check(B.care({B.key(1, 2): "compadres"}, b, c) == "" and B.care({}, b, {}) == "", "…nothing to fix between others")
	var both: int = 0
	var one: int = 0
	var beers: int = 0
	for i in 1000:
		var bb: Dictionary = _hero(1, "f", {"busy": {"building": "iglesia", "activity": "x"}})
		var cc: Dictionary = _hero(2, "f", {"busy": {"building": "cantina", "activity": "x"}})
		var w1: Dictionary = {B.key(1, 2): "pleito"}
		B.week(w1, [bb, cc])
		both += 1 if w1.is_empty() else 0
		var w2: Dictionary = {B.key(1, 2): "pleito"}
		B.week(w2, [bb, _hero(2)])
		one += 1 if w2.is_empty() else 0
		var w3: Dictionary = {}
		B.week(w3, [cc, _hero(5, "m", {"busy": {"building": "cantina", "activity": "x"}}), _hero(6)])
		beers += 1 if w3 == {"2:5": "compadres"} else 0
	_check(both == 1000, "both in town: always")
	_check(absf(one / 1000.0 - Bal.num("bonds.ease_one_chance")) < 0.05, "only one: %.2f" % (one / 1000.0))
	_check(absf(beers / 1000.0 - Bal.num("bonds.cantina_chance")) < 0.05, "a shared week at the Cantina: %.2f compadres" % (beers / 1000.0))
	var home: Dictionary = {B.key(1, 2): "pleito"}
	B.week(home, [b, c])
	_check(home.size() == 1, "at home nothing changes")
	B.week(home, [b])
	_check(home.is_empty(), "a hero gone from the roster takes their bonds along")

	print("A fight")
	gs.reset_party_from_catalog()
	_check(gs.bonds.is_empty(), "a new campaign has none")
	gs.start_mission()
	var p: Array = gs.party
	gs.bonds = {B.key(p[0]["uid"], p[1]["uid"]): "compadres", B.key(p[2]["uid"], p[3]["uid"]): "pleito"}
	var cc2 = load("res://scripts/combat/combat_controller.gd").new()
	cc2.instant = true
	root.add_child(cc2)
	var log: Array = []
	cc2.logged.connect(func(t, _c): log.append(t))
	for id in gs.mission_nodes_index:
		if str(gs.mission_nodes_index[id].get("type", "")) == "combat":
			gs.build_combat_context_for_node(str(id))
			break
	var foes: Array = gs.combat_context["enemies"]
	for e in foes:
		e["hp"] = 9999
		e["hp_max"] = 9999
	cc2.start(p, foes, p.map(func(h): return SimUnit.new(h)), foes.map(func(e): return SimUnit.new(e)), false, false)
	_check(cc2.is_running() and p[0].has("bond_mods") and p[3].has("bond_mods"), "the fight arms the bonds")
	var fallen: Dictionary = gs.party.filter(func(h): return B.between(gs.bonds, h, h) == "" and gs.bonds_of(h).any(func(x): return x["kind"] == "compadres"))[0]
	var friend: Dictionary = gs.bonds_of(fallen)[0]["hero"]
	fallen["dead"] = true
	fallen["hp"] = 0
	var s0: int = int(friend["stress"])
	cc2._mourn()
	_check(int(friend["stress"]) > s0 and not friend.has("bond_mods") and bool(fallen.get("mourned", false)), "the friend grieves (+%d) and stands alone" % (int(friend["stress"]) - s0))
	_check(log.any(func(l): return str(l).contains("pierde a")), "…and the log says so")
	cc2._close_fight()
	_check(p.all(func(h): return not h.has("bond_mods")), "nothing left after the fight")
	cc2.queue_free()

	print("Save")
	var data: Dictionary = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	_check(int(data["version"]) >= 24 and data["bonds"].size() == 2, "saved per pair since v24")
	gs.bonds = {}
	gs.apply_save_data(data)
	_check(gs.bonds.size() == 2 and gs.bond_between(gs.roster[0], gs.roster[1]) != "", "and loaded back")
	data.erase("bonds")
	data.erase("run")  # an expedition is on: it keeps its own copy (P9-13)
	gs.apply_save_data(data)
	_check(gs.bonds.is_empty(), "a save without them loads with none")
	gs.reset_party_from_catalog()
	gs.bonds = {B.key(gs.roster[0]["uid"], gs.roster[1]["uid"]): "compadres"}
	gs.dismiss_hero(gs.roster[1])
	_check(gs.bonds.is_empty(), "a dismissed hero's bonds go")

	print("Where the player sees them")
	gs.reset_party_from_catalog()
	gs.colones = 9000
	gs.active_event_id = ""
	p = gs.party
	gs.bonds = {B.key(p[0]["uid"], p[1]["uid"]): "compadres", B.key(p[0]["uid"], p[2]["uid"]): "pleito"}
	var card: Control = load("res://scripts/ui/hero_card.gd").build(p[0])
	var t: String = "\n".join(_texts(card)).to_lower()
	_check(t.contains("▲ compadres con") and t.contains("▼ pleito con"), "the hero card has a chip for each, with its mark")
	card.free()
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	for i in 4:
		await process_frame
	hub._show_hero_sheet(p[0])
	for i in 4:
		await process_frame
	var sheet: Node = hub.find_child("Sheet", true, false)
	t = "\n".join(_texts(sheet)).to_lower() if sheet != null else ""
	_check(t.contains("vínculos") and t.contains("pleito con") and t.contains("cantina"), "the hero sheet lists them and says how a pleito ends")
	hub._selected = p[0]
	var box := VBoxContainer.new()
	hub.add_child(box)
	hub._fill_relief(box, load("res://scripts/domain/hub_activities.gd").building("cantina"))
	_check("\n".join(_texts(box)).contains("Pleito con"), "the Cantina says a pleito can end there")
	# A whole week through GameState: both rivals at the Cantina / Iglesia.
	gs.set_in_party(p[0], false)
	var r1: Dictionary = gs.roster[0]
	var r2: Dictionary = gs.roster[2]
	r1["stress"] = 60
	r2["stress"] = 60
	var acts: Array = load("res://scripts/domain/hub_activities.gd").building("cantina")["activities"]
	gs.send_to_activity(r1, "cantina", str(acts[0]["id"]))
	gs.send_to_activity(r2, "cantina", str(acts[1]["id"]))
	_check(gs.hero_busy(r1) and gs.hero_busy(r2), "both booked")
	Bal.override("bonds.cantina_chance", 0.0)  # or they may leave as compadres
	gs.end_of_expedition_week(false)
	Bal.reset()
	_check(gs.bond_between(r1, r2) == "" and str(gs.last_week_report).contains("hicieron las paces"), "the week's report says they made peace")
	hub.queue_free()
	await process_frame
	gs.reset_party_from_catalog()
	gs.start_mission()
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	for i in 4:
		await process_frame
	p = gs.party
	gs.bonds = {B.key(p[0]["uid"], p[1]["uid"]): "pleito"}
	screen._show_hero_info(p[0])
	_check(screen._enemy_info_body.text.contains("▼ Pleito con"), "the expedition's hero info too")
	Bal.override("bonds.camp_chance", 1.0)
	Bal.override("bonds.pleito_chance", 0.0)
	Bal.override("bonds.pleito_chance_tense", 0.0)
	var line: String = screen._maybe_bond("camp")
	_check(line.contains("compadres") or line.contains("comadres"), "a night forms a bond (%s)" % line)
	_check(str(screen._barks._waiting.get("trigger", "")) == "bond_compadres" and not str(screen._barks._waiting.get("text", "")).contains("{"), "…and one of them says something: %s" % screen._barks._waiting.get("text", ""))
	Bal.reset()
	screen.queue_free()
	await process_frame
	_check(load("res://scripts/domain/hints.gd").for_trigger("bond").size() == 1, "a hint the first time")

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)
