extends SceneTree

## Trinket sets (P9-50): every set in data/item_sets.json has two ordinary Feria pieces,
## turns on with both worn and only then, and adds exactly its bonus.
##   godot --headless --path . -s tests/test_trinkets.gd

const ItemSetsScript := preload("res://scripts/domain/item_sets.gd")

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
	gs.reset_inventory_to_starter()
	_sets(gs)
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _sets(gs) -> void:
	print("Trinket sets")
	var sets: Array = ItemSetsScript.all()
	_check(sets.size() >= 8, "at least 8 sets (%d)" % sets.size())
	var h: Dictionary = gs.party[0]
	for sd in sets:
		var sid: String = str(sd["id"])
		var pieces: Array = gs.all_item_ids().filter(func(i): return str(gs.get_item(str(i)).get("set", "")) == sid)
		_check(pieces.size() == ItemSetsScript.pieces(sd), "%s: %s" % [sid, ", ".join(PackedStringArray(pieces))])
		_check(pieces.all(func(i): return gs.shop_of(str(i)) == "feria" and not gs.is_cursed(str(i)) and not gs.is_infernal(str(i))), "  ordinary pieces, sold at the Feria")
		h["equipment"] = {"accessory1": pieces[0]}
		gs.recompute_stats(h)
		var one: Dictionary = _stats(h)
		_check(gs.hero_sets(h).all(func(s): return not bool(s["on"])), "  one piece: off")
		h["equipment"] = {"accessory1": pieces[0], "accessory2": pieces[1]}
		gs.recompute_stats(h)
		var both: Dictionary = _stats(h)
		var second: Dictionary = gs.get_item(str(pieces[1])).get("bonus", {})
		var want: Dictionary = sd.get("bonus", {})
		var ok: bool = bool(gs.hero_sets(h)[0]["on"])
		for k in one:
			ok = ok and int(both[k]) - int(one[k]) == int(second.get(k, 0)) + int(want.get(k, 0))
		_check(ok, "  both pieces: on, and exactly its bonus on top of the pieces (%s)" % ", ".join(gs.set_bonus_lines(sd)))
	h["equipment"] = {}
	gs.recompute_stats(h)


func _stats(h: Dictionary) -> Dictionary:
	return {"damage": h["dmg_bonus"], "accuracy": h["accuracy"], "crit": h["crit"], "dodge": h["dodge"], "speed": h["speed"],
		"hp_max": h["hp_max"], "prot": h["prot"], "stress_resist": h["stress_resist"]}
