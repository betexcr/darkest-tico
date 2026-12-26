extends SceneTree

## Renaming heroes (P9-32): the rules (length, empty, taken, symbols), the pencil on the hero
## sheet, the new name in every place that shows one (roster, party, bookings, reports, a
## fight), the save, and recruits that still skip names in use. At text size "Muy grande" the
## longest name must fit every key screen (tools/ui_audit_lib.gd).
##   godot --headless --path . -s tests/test_rename.gd

const HeroNamesScript := preload("res://scripts/domain/hero_names.gd")

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _settle(frames: int = 6) -> void:
	for i in frames:
		await process_frame


func _find(n: Node, node_name: String) -> Node:
	for c in n.find_children(node_name, "", true, false):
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
	var h: Dictionary = gs.roster[0]
	h["name"] = "Chepe"
	gs.roster[1]["name"] = "Memo"

	print("Rules")
	var top: int = HeroNamesScript.max_length()
	_check(HeroNamesScript.clean("  Doña   Flor ") == "Doña Flor", "spaces are tidied")
	_check(HeroNamesScript.clean("[b]Ñato[/b] %s") == "b Ñato b s", "symbols go, letters with tilde stay (%s)" % HeroNamesScript.clean("[b]Ñato[/b] %s"))
	_check(HeroNamesScript.clean("D'Ángelo Mora-Paz Jr.") == "D'Ángelo Mora-Paz Jr.", "apostrophe, hyphen and period stay")
	for bad in ["", "   ", "123", "—", "M".repeat(top + 1), "memo"]:
		_check(gs.rename_block_reason(h, bad) != "", "refused: '%s' (%s)" % [bad, gs.rename_block_reason(h, bad)])
	_check(gs.rename_block_reason(h, "M".repeat(top)) == "", "%d letters are fine" % top)
	_check(gs.rename_block_reason(h, "CHEPE") == "", "their own name in capitals is fine")
	var longest: int = 0
	for t in gs._heroes_by_id.values():
		for nm in t.get("names_m", []) + t.get("names_f", []):
			longest = maxi(longest, str(nm).length())
			if HeroNamesScript.clean(str(nm)) != str(nm):
				_check(false, "a class name the rules would change: %s" % nm)
	_check(longest <= top, "every class name fits the limit (longest %d of %d)" % [longest, top])
	gs.mission_active = true
	gs.rename_hero(h, "Lencho")
	_check(str(h["name"]) == "Chepe", "never during an expedition")
	gs.mission_active = false
	_check(HeroNamesScript.replaced("Ana, Anabelle y Ana.", "Ana", "Flor") == "Flor, Anabelle y Flor.", "reports change whole words only")

	print("Everywhere")
	gs.last_week_report = "Semana 3. Chepe descansó."
	h["uid"] = maxi(int(h["uid"]), 9001)
	gs.records["log"] = [{"party": [{"uid": h["uid"], "name": "Chepe"}, {"uid": 9002, "name": "Chepe"}]}]
	gs.event_report = PackedStringArray(["Chepe gana 5 de estrés."])
	h["busy"] = {"building": "iglesia", "activity": "rezar", "cost": 0, "weeks_left": 1, "resolved": false}
	var msg: String = gs.rename_hero(h, " Güicho ")
	_check(str(h["name"]) == "Güicho" and msg.contains("Güicho") and msg.contains("Chepe"), "renamed (%s)" % msg)
	_check(gs.last_week_report == "Semana 3. Güicho descansó." and gs.event_report[0].begins_with("Güicho"), "the week's reports follow")
	var logged: Array = gs.records["log"][0]["party"].map(func(r): return r["name"])
	_check(logged == ["Güicho", "Chepe"], "so does the Bitácora, only for this hero")
	gs.records = gs.RecordsScript.fresh()
	_check(str(gs.party[0]["name"]) == "Güicho" and str(gs.party[0]["busy"]["building"]) == "iglesia", "the party and the booking show it")
	h.erase("busy")

	print("Names in use")
	var t0: Dictionary = gs.get_hero_template("campesino")
	h["name"] = str(t0["names_m"][0])
	var clash: bool = false
	for i in 200:
		clash = clash or gs._fresh_name(t0, "m") == str(h["name"])
	_check(not clash, "recruits skip a name taken by renaming (%s)" % h["name"])

	print("Save")
	gs.rename_hero(h, "Tío Güicho")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	gs.reset_party_from_catalog()
	gs.apply_save_data(saved)
	_check(str(gs.roster[0]["name"]) == "Tío Güicho", "the name is saved")
	h = gs.roster[0]

	print("The sheet")
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	hub._show_hero_sheet(h)
	await _settle()
	var pencil: Button = _find(root, "Rename")
	_check(pencil != null and pencil.is_visible_in_tree(), "the sheet has a pencil")
	pencil.pressed.emit()
	await _settle(2)
	var row: Node = pencil.get_parent().get_parent()
	var field: LineEdit = _find(row, "Name")
	var save: Button = _find(row, "Save")
	_check(field.is_visible_in_tree() and field.text == "Tío Güicho" and not save.disabled, "it opens a field with the name")
	field.text = "Memo"
	field.text_changed.emit("Memo")
	_check(save.disabled, "a taken name can't be saved")
	field.text = "Macho Alfaro"
	field.text_changed.emit("Macho Alfaro")
	save.pressed.emit()
	await _settle()
	_check(str(h["name"]) == "Macho Alfaro" and _texts(row).contains("Macho Alfaro") and not field.is_visible_in_tree(), "Guardar changes it on the sheet")
	_check(_texts(hub).contains("Macho Alfaro —"), "and in the roster behind it")
	hub.queue_free()
	await _settle(2)

	print("The longest name at 'Muy grande'")
	var lib = load("res://tools/ui_audit_lib.gd")
	var st = root.get_node("Settings")
	st.set_value("text_scale", 1.3)
	for k in gs.party.size():
		gs.party[k]["name"] = ["Wenceslao Gamboa", "Magdalena Mena C", "MMMMMMMMMMMMMMMM", "Hermana Virginia"][k]
	gs.party[3]["class_name"] = "Maestra de Escuela Rural"  # the longest class name
	hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _audit(lib, "town")
	hub._show_hero_sheet(gs.party[2])
	await _audit(lib, "hero sheet")
	hub.queue_free()
	await _settle(2)
	gs.start_mission()
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _audit(lib, "map")
	for id in gs.mission_nodes_index:
		if str(gs.mission_nodes_index[id].get("type", "")) == "combat":
			ex._start_combat(str(id))
			break
	for i in 900:
		await process_frame
		if not ex._combat.active_hero().is_empty():
			break
	await _audit(lib, "fight")
	_check(_texts(ex).contains("MMMMMMMMMMMMMMMM"), "the fight shows the name")
	ex.queue_free()
	await _settle(2)
	gs.end_mission_abandon()
	st.reset_to_defaults()

	print("\n%s" % ("ALL PASSED" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)


## The room's title is the one text that may shrink to "…" beside a long name (P9-03), as long as
## its tooltip has it whole.
func _title_gave_way(finding: Dictionary) -> bool:
	if not str(finding["path"]).ends_with("Stage/TopBar/RoomLabel"):
		return false
	var title: Label = root.get_node("ExpeditionScreen/Stage/TopBar/RoomLabel")
	return title.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS and title.tooltip_text == title.text


func _audit(lib, screen: String) -> void:
	await _settle()
	var bad: Array = lib.audit(root, screen).filter(func(f): return f["kind"] != "ok" and not _title_gave_way(f))
	for f in bad:
		print("       [%s] %s — %s" % [f["kind"], f["path"], f["detail"]])
	_check(bad.is_empty(), "%s: nothing clipped" % screen)
