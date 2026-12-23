extends SceneTree

## The people of the town (P9-41, doc 02 §12.3; data/residents.json, scripts/domain/residents.gd): who has
## something new each week, conditions, what an answer does, saves (an older one starts every
## story from the beginning), every story told to its end whatever is answered, and the card.
##   godot --headless --path . -s tests/test_residents.gd

const R := preload("res://scripts/domain/residents.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const REGIONS := ["sotanos", "bosque", "canaverales", "pueblo_fantasma", "ruinas_volcanicas"]

var _fail: int = 0
var gs
var ui


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _reset() -> void:
	gs.clear_campaign()
	gs.reset_party_from_catalog()
	gs.colones = 3000


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	gs = root.get_node("GameState")
	ui = load("res://tests/screens_lib.gd").new(self)
	_conditions()
	_weeks()
	_answers()
	_saves()
	for first in [true, false]:
		for dead in [false, true]:
			_whole_campaign(first, dead)
	await _town()
	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)


func _conditions() -> void:
	print("Conditions")
	var st: Dictionary = R.fresh()
	st["heard"] = ["a.b"]
	st["chose"] = {"a.b": "x"}
	var ctx: Dictionary = {"week": 5, "clears": 2, "cleared": ["sotanos"], "story": ["campaign_won"], "deaths": 0, "colones": 100, "event": "romeria", "fallen_last_week": false}
	for t in [[{}, true], [{"week": 5}, true], [{"week": 6}, false], [{"clears": 3}, false], [{"cleared": ["sotanos"]}, true], [{"cleared": ["bosque"]}, false],
			[{"not_cleared": ["bosque"]}, true], [{"story": ["campaign_won"]}, true], [{"not_story": ["campaign_won"]}, false], [{"no_deaths": true}, true],
			[{"deaths": 1}, false], [{"fallen_last_week": true}, false], [{"colones_under": 200}, true], [{"event": ["romeria", "zafra"]}, true],
			[{"heard": ["a.b"]}, true], [{"not_heard": ["a.b"]}, false], [{"chose": {"a.b": "x"}}, true], [{"chose": {"a.b": ["y", "z"]}}, false],
			[{"week": 5, "clears": 3}, false], [{"nonsense": 1}, false]]:
		_check(R.met(t[0], st, ctx) == t[1], "%s is %s" % [t[0], t[1]])


func _weeks() -> void:
	print("Who speaks each week")
	_reset()
	_check(gs.resident_offers().is_empty(), "nobody in week 1: there is enough to learn")
	gs.week = 30
	var max_new: int = BalanceScript.int_of("residents.new_per_week")
	var offers: Array = gs.resident_offers().duplicate()
	_check(offers.size() == max_new, "week 30 with nothing heard (an older save): only %d, not everybody" % max_new)
	_check(gs.resident_step(offers[0])["id"] == R.get_resident(offers[0])["steps"][0]["id"], "and from the first step")
	gs.week = 31
	_check(gs.resident_offers() == offers, "whoever wasn't heard goes on waiting")
	var step: Dictionary = gs.resident_step(offers[0])
	_check(gs.resident_answer(offers[0], str(step["choices"][-1]["id"])) == "", "one is heard")
	_check(gs.resident_offers() == [offers[1]], "nobody takes their place the same week")
	gs.week = 32
	_check(gs.resident_offers().size() == max_new and not gs.resident_offers().has(offers[0]), "next week someone else does; the one heard waits %d weeks" % BalanceScript.int_of("residents.wait_weeks"))
	_reset()
	gs.week = 30
	gs.active_event_id = "el_padre_de_gira"
	_check(not gs.resident_offers().has("padre_abarca") and gs.resident_away(R.get_resident("padre_abarca")), "the padre on tour has nothing to say")


func _answers() -> void:
	print("Answers")
	_reset()
	gs.week = 10
	gs.residents["offers"] = {"week": 10, "ids": ["padre_abarca"]}
	_check(gs.resident_answer("nury", "ronda") != "", "nobody answers someone with nothing new")
	gs.colones = 100
	_check(gs.resident_answer("padre_abarca", "techo") != "" and gs.colones == 100, "an answer that can't be paid isn't taken")
	gs.colones = 1000
	var full: int = gs.activity_cost("iglesia", "rezo")
	_check(gs.resident_answer("padre_abarca", "techo") == "" and gs.colones == 800, "it costs what it says")
	_check(gs.activity_cost("iglesia", "rezo") == int(round(full * 0.8)), "and the church is cheaper this week")
	_check(gs.residents["chose"]["padre_abarca.goteras"] == "techo" and not gs.resident_offers().has("padre_abarca"), "the answer is kept")
	gs.week = 11
	_check(gs.activity_cost("iglesia", "rezo") == full, "the discount ends with the week")
	gs.residents["sales"] = {"taller": {"week": 11, "pct": -10}}
	var gun: String = str(gs.taller_stock[0])
	_check(gs.item_price(gun) == int(round(int(gs.get_item(gun)["price"]) * 0.9)), "a discount at the Taller")
	_check(R.with_sale(-30, -10) == -30 and R.with_sale(20, -10) == 10 and R.with_sale(0, -10) == -10, "discounts don't pile up")
	var hero: Dictionary = gs.roster[0]
	hero["stress"] = 20
	hero["hp"] = 1
	var heal: int = gs.heal_cost(hero)
	gs.residents["sales"] = {"clinica": {"week": 11, "pct": -20}}
	_check(gs.heal_cost(hero) < heal, "a discount at the EBAIS")
	for t in [["stress", -3], ["reliquias", 1], ["item", "tamal_de_cerdo"], ["give", "gallo_pinto"]]:
		_reset()
		gs.week = 10
		gs.roster[0]["stress"] = 20
		var found: Array = _choice_with(t[0])
		if found.is_empty():
			continue
		var r: Dictionary = found[0]
		var c: Dictionary = found[2]
		for s in r["steps"]:
			if s == found[1]:
				break
			gs.residents["heard"].append(R.key(r["id"], s["id"]))
		gs.regions_cleared = {}
		for id in REGIONS:
			gs.regions_cleared[id] = {"aprendiz": 1}
		for s in (found[1].get("requires", {}) as Dictionary).get("chose", {}):
			gs.residents["chose"][s] = str(found[1]["requires"]["chose"][s])
		gs.week = 40
		gs.residents["offers"] = {"week": 40, "ids": [r["id"]]}
		var fx: Dictionary = c["effects"]
		if fx.has("give"):
			gs.add_item(str(fx["give"]), 1)
		var before: Array = [gs.roster[0]["stress"], gs.reliquias, gs.item_count(str(fx.get("item", ""))), gs.item_count(str(fx.get("give", "")))]
		_check(gs.resident_answer(r["id"], c["id"]) == "", "%s.%s.%s" % [r["id"], found[1]["id"], c["id"]])
		_check(gs.roster[0]["stress"] == before[0] + int(fx.get("stress", 0)) and gs.reliquias == before[1] + int(fx.get("reliquias", 0))
			and gs.item_count(str(fx.get("item", ""))) == before[2] + (1 if fx.has("item") else 0)
			and gs.item_count(str(fx.get("give", ""))) == before[3] - (1 if fx.has("give") else 0), "does what it says: %s" % fx)


func _choice_with(effect: String) -> Array:
	for r in R.all():
		for s in r["steps"]:
			for c in s["choices"]:
				if c.get("effects", {}).has(effect):
					return [r, s, c]
	return []


func _saves() -> void:
	print("Saves")
	_reset()
	gs.week = 4
	var who: String = gs.resident_offers()[0]
	gs.resident_answer(who, str(gs.resident_step(who)["choices"][-1]["id"]))
	gs.residents["sales"] = {"cantina": {"week": 4, "pct": -20}}
	var had: Dictionary = gs.residents.duplicate(true)
	var text: String = JSON.stringify(gs.to_save_dict())
	_reset()
	gs.apply_save_data(JSON.parse_string(text))
	_check(gs.residents == had, "conversations, answers, this week's offers and discounts are saved")
	var old = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_v24.json"))
	gs.clear_campaign()
	gs.apply_save_data(old)
	_check(gs.residents == R.fresh(), "a save from before the residents starts their stories from the beginning")
	_check(R.sanitize({"heard": 3, "chose": [], "offers": {"week": 2, "ids": ["nobody"]}, "sales": {"x": 1}}) == \
		{"heard": [], "chose": {}, "last": {}, "offers": {"week": 2, "ids": []}, "sales": {}}, "a damaged one is cleaned")


## Plays everybody's story with the first or the last possible answer each time, clearing a region
## every five weeks, with or without deaths. Nobody may be left waiting for ever.
func _whole_campaign(first: bool, dead: bool) -> void:
	print("A whole campaign (%s answers, %s)" % ["first" if first else "last", "with deaths" if dead else "nobody dies"])
	_reset()
	var start: int = gs.colones
	var most: int = 0
	var crossed: Dictionary = {}
	var ended: int = 0
	var stress: int = 0
	while gs.week < 120:
		gs.week += 1
		var k: int = gs.week / 5 - 1
		if gs.week % 5 == 0 and k < REGIONS.size():
			gs.regions_cleared[REGIONS[k]] = {"aprendiz": 1}
		if dead and gs.week == 6:
			gs.records["fallen"] = [{"uid": 9, "name": "Chela", "sex": "f", "week": 5}]
			gs.records["totals"]["deaths"] = 1
		most = maxi(most, gs.resident_offers().size())
		for id in gs.resident_offers().duplicate():
			var step: Dictionary = gs.resident_step(id)
			var said: PackedStringArray = R.lines(step["lines"], gs.residents, gs.resident_ctx())
			if said.is_empty() or "\n".join(said).contains("{fallen}") != ("\n".join(said).contains("{")) or (not dead and "\n".join(said).contains("{")):
				_check(false, "%s.%s says %s" % [id, step["id"], said])
			var able: Array = step["choices"].filter(func(c): return gs.resident_choice_block(c) == "")
			if able.is_empty():
				_check(false, "%s.%s can always be answered" % [id, step["id"]])
				return
			var c: Dictionary = able[0] if first else able[-1]
			stress += int(c.get("effects", {}).get("stress", 0))
			gs.resident_answer(id, c["id"])
			crossed[id] = int(crossed.get(id, 0)) + 1
			if c.get("effects", {}).has("item"):  # used on the road
				gs.remove_item(str(c["effects"]["item"]), 1)
		for r in R.all():
			if R.idle_line(r, gs.residents, gs.resident_ctx()) == "":
				_check(false, "%s has something to say in week %d" % [r["id"], gs.week])
		if ended == 0 and R.all().all(func(r): return R.told(r, gs.residents)):
			ended = gs.week
	_check(most <= BalanceScript.int_of("residents.new_per_week"), "never more than %d a week" % most)
	_check(ended > 0, "every story ends (all told by week %d)" % ended)
	_check(crossed.values().all(func(n): return n >= 4), "each took at least 4 conversations: %s" % crossed)
	_check(absi(gs.colones - start) <= 2000 and gs.reliquias <= 8, "the economy barely notices: %+d ₡, %d Reliquias, %d stress a hero" % [gs.colones - start, gs.reliquias, stress])


func _town() -> void:
	print("In the town")
	_reset()
	gs.week = 3
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await ui.settle(6)
	var r: Dictionary = R.get_resident(gs.resident_offers()[0])
	var b = hub._buildings[r["building"]]
	_check(b._news != null and b._news.visible and str(b._news.tooltip_text).contains(str(r["name"])), "a bubble over the building, with who on hover")
	_check(hub._buildings.values().filter(func(x): return x.news != "").size() == gs.resident_offers().size(), "only over those with something new")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	b._news.gui_input.emit(click)
	await ui.settle(4)
	_check(hub._open_building == r["building"], "a click on the bubble opens the building")
	var btn: Button = hub._resident_btn
	_check(btn.is_visible_in_tree() and btn.text.contains(str(r["name"])) and btn.text.begins_with("!"), "the window has their button, marked")
	_check(btn.focus_mode == Control.FOCUS_ALL, "the keyboard reaches it")
	btn.pressed.emit()
	await ui.settle(6)
	var dlg: AcceptDialog = hub.get_node_or_null("ResidentCard")
	var options: Array = dlg.find_children("Choice_*", "Button", true, false)
	_check(options.size() == r["steps"][0]["choices"].size() and options.all(func(o): return o.focus_mode == Control.FOCUS_ALL), "the card has a button per answer")
	dlg.hide()
	await ui.settle(4)
	_check(gs.resident_offers().has(r["id"]), "closing it without answering loses nothing")
	btn.pressed.emit()
	await ui.settle(6)
	dlg = hub.get_node("ResidentCard")
	(dlg.find_children("Choice_*", "Button", true, false)[-1] as Button).pressed.emit()
	await ui.settle(6)
	_check(not gs.resident_offers().has(r["id"]) and b.news == "" and not b._news.visible and not btn.text.begins_with("!"), "answered: the marks go")
	_check(dlg.find_children("Choice_*", "Button", true, false).is_empty() and dlg.visible, "the card stays with what happened")
	dlg.hide()
	await ui.settle(4)
	btn.pressed.emit()
	await ui.settle(6)
	dlg = hub.get_node("ResidentCard")
	_check(dlg.find_children("Choice_*", "Button", true, false).is_empty(), "with nothing new, just a line")
	dlg.hide()
	hub.queue_free()
	await ui.settle(4)
