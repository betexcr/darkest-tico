extends SceneTree

## What the heroes say (P9-11): data/barks.json, the pure rules (scripts/domain/barks.gd: who
## speaks, line choice, no repeats, quiet time, priority, reading time) and the bubble on the
## expedition screen (scripts/ui/bark_layer.gd): hooks, place, setting, `instant`, reduced
## motion. Everything is text; no sound.
##   godot --headless --path . -s tests/test_barks.gd

const CLASSES_DATA := "res://data/heroes.json"

var Barks: GDScript
var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _hero(cls: String, sex: String = "m", more: Dictionary = {}) -> Dictionary:
	var h: Dictionary = {"uid": randi(), "hero_id": cls, "sex": sex, "name": "Prueba", "dead": false, "affliction_id": "", "virtud_id": ""}
	h.merge(more, true)
	return h


func _run() -> void:
	await process_frame
	Barks = load("res://scripts/domain/barks.gd")
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")

	print("Lines")
	var classes: Array = JSON.parse_string(FileAccess.get_file_as_string(CLASSES_DATA))["heroes"].map(func(h): return str(h["id"]))
	_check(classes.size() == 16, "16 classes")
	var fam: Dictionary = {}
	for c in classes:
		for sex in ["m", "f"]:
			for t in ["crit_dealt", "crit_taken", "al_borde", "ally_dead", "light_low", "hunger", "camp", "victory", "retreat", "boss", "fight_start", "signature"]:
				if Barks.pool(t, _hero(c, sex)).size() < 2:
					fam["%s %s %s" % [c, sex, t]] = true
	_check(fam.is_empty(), "every class, man or woman, has 2 lines or more per trigger %s" % [fam.keys()])
	var par: Dictionary = _hero("campesino", "f", {"affliction_id": "paranoia"})
	_check(Barks.pool("quebranto", par).all(func(l): return Array(l["affliction"] if l["affliction"] is Array else [l["affliction"]]).has("paranoia")), "a Quebranto's lines are its own")
	_check(Barks.pool("quebranto", _hero("campesino")).is_empty(), "…and nobody else says them")
	_check(not Barks.fits({"sex": "f"}, _hero("abuela", "m")) and Barks.fits({"sex": "f"}, _hero("abuela", "f")), "a line can be for one sex")
	_check(not Barks.fits({"class": "abuela"}, _hero("campesino")), "a class's line is only for that class")

	var few: Array = []
	for c in classes:
		for t in Barks.triggers():
			if Barks.lines().filter(func(l): return str(l.get("class", "")) == c and str(l["trigger"]) == t).size() < 5:
				few.append([c, t])
	_check(few.is_empty(), "5 lines or more of its own per class and moment %s" % [few.slice(0, 3)])
	# P4-04d: a class line for every moment, whatever the Quebranto.
	var mute: Array = []
	for c in classes:
		var moments: Array = Barks.triggers().keys().filter(func(t): return t != "quebranto" and t != "quebrado").map(func(t): return [t, ""])
		for a in load("res://scripts/domain/stress_system.gd").AFFLICTIONS:
			moments.append_array([["quebranto", a], ["quebrado", a]])
		for m in moments:
			if not Barks.pool(m[0], _hero(c, "f", {"affliction_id": m[1]})).any(func(l): return l.has("class")):
				mute.append([c, m])
	_check(mute.is_empty(), "every class has a line of its own for every moment %s" % [mute.slice(0, 3)])

	print("Choosing")
	var b = Barks.new()
	b.rng.seed = 7
	var h: Dictionary = _hero("campesino")
	var last: String = ""
	var twice: int = 0
	var said: Dictionary = {}
	for i in 300:
		var l: Dictionary = b.pick("crit_dealt", h)
		if str(l["id"]) == last:
			twice += 1
		last = str(l["id"])
		said[last] = true
		b.remember(last)
	_check(twice == 0, "no line twice in a row in 300 picks")
	var own: int = 0
	var pk = Barks.new()
	pk.rng.seed = 3
	for i in 300:
		own += 1 if pk.pick("camp", h).has("class") else 0
	_check(own > 190 and own < 260, "a class's own lines come up more than the shared ones (%d/300, 5 of 10)" % own)
	_check(said.size() == Barks.pool("crit_dealt", h).size(), "every line comes up (%d)" % said.size())
	var fresh = Barks.new()
	var seen: Array = []
	var n: int = Barks.pool("crit_dealt", h).size()
	for i in n:
		var l2: Dictionary = fresh.pick("crit_dealt", h)
		seen.append(str(l2["id"]))
		fresh.remember(str(l2["id"]))
	var uniq: Dictionary = {}
	for s in seen:
		uniq[s] = true
	_check(uniq.size() == n, "none comes back until all %d were said" % n)
	seed(99)
	var r1: int = randi()
	seed(99)
	for i in 20:
		fresh.offer("camp", {}, [h], 0.0)
	_check(randi() == r1, "the lines never touch the game's dice")

	print("Who speaks, when")
	var dead: Dictionary = _hero("abuela", "f", {"dead": true, "name": "Doña Flor"})
	var o: Dictionary = b.offer("ally_dead", dead, [dead, h], 0.0)
	_check(is_same(o.get("hero"), h), "a companion speaks for the fallen")
	var named: bool = false
	for i in 40:
		var x: Dictionary = b.offer("ally_dead", dead, [dead, h], 0.0)
		b.remember(str(x["id"]))
		_check(not str(x["text"]).contains("{"), "no placeholder left") if str(x["text"]).contains("{") else null
		named = named or str(x["text"]).contains("Doña Flor")
	_check(named, "…and names them")
	_check(b.offer("ally_dead", dead, [dead], 0.0).is_empty(), "nobody left, nobody speaks")
	_check(b.offer("al_borde", dead, [dead, h], 0.0).is_empty(), "the dead don't talk")
	b.said({"id": "x"}, 100.0, 3.0)
	_check(b.offer("retreat", {}, [h], 101.0).is_empty(), "quiet for a while after a line")
	_check(not b.offer("al_borde", h, [h], 101.0).is_empty(), "…but what is urgent is said")
	_check(not b.offer("retreat", {}, [h], 100.0 + 3.0 + Barks.setting("cooldown_s") + 0.1).is_empty(), "…and everything again later")
	var sad: Dictionary = _hero("campesino", "m", {"affliction_id": "desesperanza"})
	var moody: int = 0
	for i in 200:
		var m: Dictionary = b.offer("camp", {}, [sad], 999.0)
		moody += 1 if str(m["id"]).contains("quebrado") else 0
	_check(moody > 100 and moody < 180, "a broken hero mostly answers in their own way (%d/200)" % moody)
	var long: String = "x".repeat(70)
	_check(Barks.read_seconds(long) > Barks.read_seconds("Eso."), "long lines stay longer")
	_check(Barks.read_seconds(long, 3.0) < Barks.read_seconds(long), "a faster combat shortens them")
	_check(Barks.read_seconds(long, 3.0) >= 3.0, "…never under what it takes to read (%.1f s at ×3)" % Barks.read_seconds(long, 3.0))

	print("The bubble on the expedition screen")
	root.size = Vector2i(1280, 720)
	gs.reset_party_from_catalog()
	gs.start_mission()
	var screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(screen)
	for i in 5:
		await process_frame
	screen._close_event()
	var layer = screen._barks
	_check(layer != null and layer.mouse_filter == Control.MOUSE_FILTER_IGNORE, "it takes no clicks")
	for t in Barks.triggers():
		Barks.trigger(t)["chance"] = 1.0
	for i in gs.party.size():
		await _say(layer, "al_borde", gs.party[i])
		var r: Rect2 = layer.bubble_rect()
		var free: bool = r.size.x > 0.0 and r.position.x >= layer.size.x / 2.0 - 1.0 and r.end.x <= layer.size.x and r.position.y >= screen.get_node("Stage/TopBar").get_rect().end.y
		free = free and r.end.y <= layer._floor(r.position.x, r.end.x, true) + 0.5
		_check(free, "over hero %d: inside the heroes' half, above every fighter (%s)" % [i + 1, r])
		_check(layer._tail_x != INF, "  its tail points at them")
	_check(screen._log.get_parsed_text().contains("«"), "the line is in the log too")

	# The event card covers the first heroes: the bubble moves aside and says the name.
	screen._open_event("Prueba", "Una carta en medio del escenario.")
	for i in 3:
		await process_frame
	await _say(layer, "al_borde", gs.party[0])
	var card: Rect2 = screen._event_panel.get_global_rect()
	_check(layer.bubble_rect().size.x > 0.0 and not layer.bubble_rect().intersects(card), "it steps aside for the event card (%s, card %s)" % [layer.bubble_rect(), card])
	screen._close_event()

	print("Priority")
	await _say(layer, "camp")
	var was: String = str(layer.current().get("trigger", ""))
	layer.say("crit_dealt", gs.party[0])
	_check(was == "camp" and layer._waiting.is_empty(), "a smaller thing doesn't interrupt")
	layer.say("al_borde", gs.party[0])
	await _until(layer, "al_borde")
	_check(layer.current().get("trigger", "") == "al_borde", "a bigger one takes its place")
	layer._hide_line()
	layer._rules.quiet_until = 0.0
	layer.say("crit_dealt", gs.party[0])
	layer.say("al_borde", gs.party[0])
	layer.say("crit_taken", gs.party[0])
	await _until(layer, "al_borde")
	_check(layer.current().get("trigger", "") == "al_borde", "of several at once, the most important")

	print("Out of a fight: Luz, traps and curios")
	layer._hide_line()
	layer._rules.quiet_until = 0.0
	layer.watch(false)
	gs.mission_light = 30
	layer.watch(false)
	_check(str(layer._waiting.get("trigger", "")) == "light_low", "the Luz falls to Penumbra")
	layer._waiting = {}
	layer.watch(false)
	_check(layer._waiting.is_empty(), "…said once")
	gs.party[1]["al_borde"] = true
	layer.watch(false)
	_check(str(layer._waiting.get("trigger", "")) == "al_borde", "a trap leaves a hero Al Borde")
	layer._waiting = {}
	gs.party[1]["al_borde"] = false
	layer.watch(false)
	gs.party[2]["affliction_id"] = "nervios"
	layer.watch(true)
	layer.watch(false)
	_check(layer._waiting.is_empty(), "in a fight it only takes note (the controller says it)")
	gs.party[2]["affliction_id"] = ""

	print("Fight start and signature skills (P4-04d)")
	await _test_fight(gs)

	print("Setting, sims, reduced motion")
	st.set_value("hero_barks", false)
	layer.say("al_borde", gs.party[0])
	_check(layer._waiting.is_empty(), "nobody speaks with \"Frases de los héroes\" off")
	st.set_value("hero_barks", true)
	screen._combat.instant = true
	layer.say("al_borde", gs.party[0])
	_check(layer._waiting.is_empty(), "nor in an instant fight")
	var fired: Array = []
	screen._combat.barked.connect(func(t, _h): fired.append(t))
	screen._combat._bark("al_borde", gs.party[0])
	_check(fired.is_empty(), "…where the controller doesn't even ask")
	screen._combat.instant = false
	st.set_value("reduced_motion", true)
	await _say(layer, "al_borde", gs.party[0], false)
	_check(layer.bubble_rect().has_area() and layer.modulate.a == 1.0, "with \"Reducir movimiento\" it just appears")
	st.set_value("reduced_motion", false)
	# In a fight (over the heads only, with statuses or without) and out of it (event card open).
	var longest: String = ""
	for l3 in Barks.lines():
		if str(l3["text"]).length() > longest.length():
			longest = str(l3["text"])
	for scale in [0.9, 1.0, 1.15, 1.3]:
		st.set_value("text_scale", scale)
		for i in 4:
			await process_frame
		for iconed in [false, true]:
			for hh in gs.party:
				load("res://scripts/domain/status_effects.gd").clear(hh)
				if iconed:
					load("res://scripts/domain/status_effects.gd").apply(hh, "sangrado", 3, 1)
			for u in screen._hero_units:
				u.refresh()
			for i in 3:
				await process_frame
			screen._combat._ended = false
			var bad: Array = []
			for hh in gs.party:
				for text in [longest, "¡Diay, salió!"]:
					_put(layer, hh, text)
					var rr: Rect2 = layer.bubble_rect()
					if not rr.has_area() or rr.end.y > layer._floor(rr.position.x, rr.end.x, false) + 0.5 or rr.position.y < layer._top_edge() - 0.5:
						bad.append([hh["name"], text, rr])
			_check(bad.is_empty(), "text %.2f, %s: over the heads, under the top bar %s" % [scale, "with statuses" if iconed else "no statuses", bad.slice(0, 2)])
			screen._combat._ended = true
		screen._open_camp()
		for i in 4:
			await process_frame
		var hidden: Array = []
		for hh in gs.party:
			_put(layer, hh, longest)
			if not layer.bubble_rect().has_area() or layer.bubble_rect().intersects(screen._event_panel.get_rect()):
				hidden.append(hh["name"])
		_check(hidden.is_empty(), "text %.2f: beside an event card %s" % [scale, hidden])
		screen._close_event()
	for hh in gs.party:
		load("res://scripts/domain/status_effects.gd").clear(hh)
	st.set_value("text_scale", 1.0)
	screen.queue_free()
	await process_frame

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)


## A real fight tells when it starts (against several, not a boss) and when a hero uses the
## skill their class is known for.
func _test_fight(gs) -> void:
	var Unit: GDScript = load("res://tests/test_expedition_systems.gd").StubUnit
	# A controller that tells even in `instant` fights (built here: it needs the autoloads).
	var Loud := GDScript.new()
	Loud.source_code = "extends \"res://scripts/combat/combat_controller.gd\"\nfunc _bark(trigger: String, hero: Dictionary = {}) -> void:\n\tbarked.emit(trigger, hero)\n"
	Loud.reload()
	var bal = load("res://scripts/domain/balance.gd")
	bal.override("arenas.chance", 0.0)
	var foe := func(): return {"id": "x", "name": "Bicho", "hp": 900, "hp_max": 900, "speed": -50, "dodge": 0, "accuracy": 0, "ranks": [1, 2, 3, 4],
		"skills": [{"name": "Nada", "basic": true, "damage": [0, 0], "target_ranks": [1, 2, 3, 4]}]}
	for how in ["several", "one", "boss"]:
		var con = Loud.new()
		con.instant = true
		root.add_child(con)
		var heard: Array = []
		con.barked.connect(func(t, _h): heard.append(t))
		var foes: Array = [foe.call()] if how == "one" else [foe.call(), foe.call()]
		var party: Array = [gs.party[0]]
		con.start(party, foes, [Unit.new(party[0])], foes.map(func(e): return Unit.new(e)), false, how == "boss", false, true)
		_check(heard.has("fight_start") == (how == "several") and heard.has("boss") == (how == "boss"), "%s: %s" % [how, heard])
		if how == "several":
			var me: Dictionary = con.active_hero()
			var sign: String = Barks.signature(str(me.get("hero_id", "")))
			heard.clear()
			con.use_skill(gs.hero_skill(me, str(me["skill_ids"][0])))
			_check(not heard.has("signature"), "the basic attack isn't a signature")
			for i in 20:
				if not con.active_hero().is_empty():
					break
				await process_frame
			var it: Array = []
			con.barked.connect(func(t, h): it.append([t, h]))
			con.use_skill(gs.hero_skill(me, sign))
			_check(it.any(func(x): return x[0] == "signature" and is_same(x[1], me)), "%s uses %s and may say something" % [me.get("hero_id", "?"), sign])
		con._ended = true
		con.queue_free()
	bal.reset()


## Says `trigger` with nothing in the way and waits until its bubble is up.
func _say(layer, trigger: String, about: Dictionary = {}, settle: bool = true) -> void:
	layer._hide_line()
	layer._waiting = {}
	layer._rules.quiet_until = 0.0
	layer.say(trigger, about)
	await _until(layer, trigger)
	if settle:
		await process_frame


func _until(layer, trigger: String) -> void:
	for i in 2000:
		if str(layer.current().get("trigger", "")) == trigger:
			return
		await process_frame


## Puts `text` in `hero`'s mouth and places the bubble.
func _put(layer, hero: Dictionary, text: String) -> void:
	layer._now_said = {"hero": hero, "text": text, "priority": 99}
	layer._left = 99.0
	layer._place_key = []
	layer._place()
