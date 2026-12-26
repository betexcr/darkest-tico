extends SceneTree

## Tooltip and readability audit (P7-04). Opens every screen and main dialog in turn (title,
## Ajustes, Créditos, the town and every building page, the hero sheet, the pause card, the
## Glosario, the Diario, the town-event card, hover cards, the map, the alforja, a fight with
## its info panels and items, the victory screen, the ending screen; P7-08), at text size 1.0 and 1.3, and lists what tools/ui_audit_lib.gd
## finds: icons / numbers without a tooltip, clipped text, font sizes that ignore "Tamaño del
## texto". Writes a Markdown report.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/ui_audit.gd -- [--report docs/playtests/<date>-ui-audit.md] [--shots <dir>]
## --lang en plays it in another language (P9-90a) and lists the texts that still look Spanish;
## --leftovers <file> writes that list (screen, text). They are not findings: names that stay in
## Spanish are on it too (docs/16-english-glossary.md).
## --size 1280x800 is the Steam Deck's screen (P9-91); --pad plays it with the gamepad's prompts on;
## --scale 1.15 audits only that text size. The run ends with how tall the capital letters of every
## text come out in real pixels; --min-cap 9 (Valve's minimum on the Deck) makes a smaller one a finding.
## (Headless works too, with Godot's fallback font metrics.) Exits 1 when it finds anything
## that is not an accepted exception (meta "audit_ok").

const SCALES := [1.0, 1.3]

var _lib
var _found: Array = []
var _screens: Array = []
var _scale: float = 1.0
var _shots: String = ""
var _shot_paths: Array = []
var _lang: String = ""
var _min_cap: float = 0.0
var _heights: Dictionary = {}  # text scale -> {font px: [texts, screen, example]}
var _cap_of: Dictionary = {}  # font -> capital height at size 1
var _leftovers: Dictionary = {}  # text -> the first screen it was on
var _spanish := RegEx.create_from_string("(?i)[ñ¿¡áéíóú]|\\b(de|del|la|las|el|los|un|una|en|con|por|para|que|sin|se|su|al|y|no se)\\b")


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, fallback: String = "") -> String:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = a.find(name)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else fallback


func _settle(frames: int = 8) -> void:
	for i in frames:
		await process_frame


func _audit(screen: String) -> void:
	await _settle()
	var label := "%s @%.1f" % [screen, _scale]
	_screens.append(label)
	if _lang != "":
		_collect_spanish(root, screen)
	_measure(root, screen)
	for f in _lib.audit(root, screen):
		f["scale"] = _scale
		_found.append(f)


## P9-91: the size every visible text is really drawn at, in screen pixels.
func _measure(n: Node, screen: String) -> void:
	if (n is CanvasItem and not n.visible) or (n is Window and not n.visible):
		return
	var text: String = ""
	var key: String = "font"
	if n is RichTextLabel:
		text = n.get_parsed_text()
		key = "normal_font"
	elif n is Label or n is Button or n is LineEdit:
		text = n.text
	if text.to_upper() != text.to_lower() and n.is_visible_in_tree() and n.size.x > 0.0:
		var px: float = n.get_theme_font_size(key + "_size") * n.get_global_transform().get_scale().y * root.get_final_transform().get_scale().y
		var cap: float = px * _cap_ratio(n.get_theme_font(key))
		var row: Dictionary = _heights.get_or_add(_scale, {})
		var at: float = snappedf(px, 0.1)
		if not row.has(at):
			row[at] = {"n": 0, "cap": cap, "screen": screen, "text": text.left(40).replace("\n", " ")}
		row[at]["n"] += 1
		if cap < _min_cap:
			_found.append({"kind": "small", "screen": screen, "path": _lib.short_path(n), "scale": _scale,
				"detail": "capitals %.1f px (font %.1f): %s" % [cap, px, text.left(30).replace("\n", " ")]})
	for c in n.get_children(true):
		_measure(c, screen)


## How tall this font's H is, for a font size of 1.
func _cap_ratio(font: Font) -> float:
	if not _cap_of.has(font):
		var ts: TextServer = TextServerManager.get_primary_interface()
		var rid: RID = font.get_rids()[0]
		var at := Vector2i(100, 0)
		var g: int = ts.font_get_glyph_index(rid, 100, "H".unicode_at(0), 0)
		ts.font_render_glyph(rid, at, g)
		var h: float = ts.font_get_glyph_size(rid, at, g).y
		_cap_of[font] = h / 100.0 if h > 0.0 else 0.71
	return _cap_of[font]


## Every visible text (and tooltip) under `n` that reads as Spanish.
func _collect_spanish(n: Node, screen: String) -> void:
	if (n is CanvasItem and not n.visible) or (n is Window and not n.visible):
		return
	var texts: Array = []
	if n is RichTextLabel:
		texts.append(n.get_parsed_text())
	elif n is Label or n is Button:
		texts.append(n.text)
	if n is Window:
		texts.append(n.title)
	if n is Control:
		texts.append(n.tooltip_text)
	for t in texts:
		if n.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED:
			t = n.tr(t)  # scene texts are translated by Godot when drawn
		if t != "" and not _leftovers.has(t) and _spanish.search(t) != null:
			_leftovers[t] = screen
	for c in n.get_children():
		_collect_spanish(c, screen)


func _shot(file: String) -> void:
	if _shots == "":
		return
	await _settle(4)
	await RenderingServer.frame_post_draw
	var path: String = _shots.path_join("%s_%s.png" % [file, str(_scale).replace(".", "")])
	root.get_viewport().get_texture().get_image().save_png(path)
	_shot_paths.append(path)


func _close_windows(n: Node) -> void:
	for c in n.get_children():
		if c is Window and c.visible:
			c.hide()
			c.queue_free()
	await _settle(2)


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	_lib = load("res://tools/ui_audit_lib.gd")
	_shots = _arg("--shots")
	if _shots != "":
		DirAccess.make_dir_recursive_absolute(_shots)
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")
	_lang = _arg("--lang")
	_min_cap = float(_arg("--min-cap", "0"))
	if _arg("--size") != "":
		root.size = Vector2i(int(_arg("--size").get_slice("x", 0)), int(_arg("--size").get_slice("x", 1)))
	if OS.get_cmdline_user_args().has("--pad"):
		root.get_node("Gamepad").set_active(true)
	for s in (SCALES if _arg("--scale") == "" else [float(_arg("--scale"))]):
		if _lang != "":
			st.set_value("language", _lang)
		_scale = s
		st.set_value("text_scale", s)
		gs.reset_party_from_catalog()
		gs.reset_inventory_to_starter()
		gs.colones = 4200
		gs.reliquias = 6
		await _title(gs)
		await _hub(gs)
		await _expedition(gs)
		await _victory(gs)
		await _ending(gs)
	st.reset_to_defaults()
	var report: String = _arg("--report")
	var bad: int = _found.filter(func(f): return f["kind"] != "ok").size()
	if report != "":
		_write_report(report)
	if _lang != "":
		print("ui_audit: %d texts look Spanish in %s" % [_leftovers.size(), _lang])
		if _arg("--leftovers") != "":
			var out := FileAccess.open(_arg("--leftovers"), FileAccess.WRITE)
			for t in _leftovers:
				out.store_line("%s | %s" % [_leftovers[t], str(t).c_escape()])
	print("ui_audit: %d screens, %d findings (%d accepted exceptions)" % [_screens.size(), bad, _found.size() - bad])
	for f in _found:
		if f["kind"] != "ok":
			print("  [%s] %s @%.1f  %s  — %s" % [f["kind"], f["screen"], f["scale"], f["path"], f["detail"]])
	for s in _heights:
		var sizes: Array = _heights[s].keys()
		sizes.sort()
		print("letters at text size %.2f, screen %s:" % [s, root.size])
		for z in sizes.slice(0, 6):
			var r: Dictionary = _heights[s][z]
			print("  font %.1f px, capitals %.1f px: %d texts, e.g. %s: %s" % [z, r["cap"], r["n"], r["screen"], r["text"]])
	quit(1 if bad > 0 else 0)


func _title(_gs) -> void:
	var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	title.save_override = true
	root.add_child(title)
	await _audit("Título")
	await _shot("title")
	title.show_settings()
	await _audit("Título · Ajustes")
	await _shot("settings")
	await _close_windows(title)
	title.show_credits()
	await _audit("Título · Créditos")
	await _close_windows(title)
	title.queue_free()
	await _settle(2)


func _hub(gs) -> void:
	gs.party[1]["hp"] = int(gs.party[1]["hp_max"]) - 9
	gs.party[2]["stress"] = 64
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _audit("Pueblo")
	await _shot("hub")
	for bid in hub._buildings:
		hub.open_building(bid)
		await _audit("Pueblo · %s" % bid)
		if bid == "casa_comunal" or bid == "taller":
			await _shot("hub_%s" % bid)
		hub.close_building()
	hub._show_hero_sheet(gs.party[0])
	await _audit("Ficha del héroe")
	await _shot("hero_sheet")
	await _close_windows(hub)
	hub.show_pause_card()
	await _audit("Menú (pausa)")
	await _close_windows(hub)
	hub._show_settings_card()
	await _audit("Ajustes (pueblo)")
	await _close_windows(hub)
	load("res://scripts/ui/controls_card.gd").open(hub)
	await _audit("Controles")
	await _shot("controls")
	await _close_windows(hub)
	load("res://scripts/hacienda/mission_board.gd").open(hub)
	await _audit("Encargos")
	await _shot("missions")
	await _close_windows(hub)
	var field := LineEdit.new()
	hub.add_child(field)
	load("res://scripts/ui/letter_grid.gd").open(field)
	await _audit("Letras")
	await _shot("letters")
	field.queue_free()
	await _settle(2)
	load("res://scripts/ui/glossary_card.gd").open(hub, "")
	await _audit("Glosario")
	await _shot("glossary")
	await _close_windows(hub)
	hub._show_journal()
	await _audit("Diario del abuelo")
	await _close_windows(hub)
	# P9: the Archivo Familiar, every book (the Bestiario at an enemy that is known).
	for i in 9:
		gs.bestiary_note("seen" if i < 4 else "killed", gs.enemy_data("mayordomo_hundido"))
	var archive = load("res://scripts/ui/archive_card.gd")
	for t in archive.TABS:
		archive.open(hub, t[0])
		await _audit("Archivo Familiar · %s" % t[1])
		await _shot("archive_%s" % t[0])
		await _close_windows(hub)
	# P7-08: the town-event card (one with a lasting effect and one that offers a deal).
	for ev in gs.TownEventsScript.all().slice(0, 2):
		gs.active_event_id = str(ev["id"])
		gs.event_report = PackedStringArray()
		hub._show_event_card()
		await _audit("Evento del pueblo · %s" % ev["id"])
		await _close_windows(hub)
	gs.active_event_id = ""
	if hub.has_method("_confirm_provisions"):
		hub._confirm_provisions()
		await _audit("Provisiones")
		await _close_windows(hub)
	# Hover cards, shown where the mouse would put them.
	var cards: Array = [
		["Tarjeta de héroe", load("res://scripts/ui/hero_card.gd").build(gs.party[0], "Clic: ver la ficha.")],
		["Tarjeta de artículo", load("res://scripts/ui/item_tooltip.gd").build("machete_cartago")],
	]
	for row in cards:
		var holder := Control.new()
		holder.set_meta("audit_card", true)
		holder.position = Vector2(40, 60)
		holder.add_child(row[1])
		root.add_child(holder)
		await _audit(row[0])
		if row[0] == "Tarjeta de héroe":
			await _shot("hero_card")
		holder.queue_free()
	hub.queue_free()
	await _settle(2)


func _expedition(gs) -> void:
	gs.start_mission()
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _audit("Mapa")
	await _shot("map")
	ex._show_page(true)
	await _audit("Mapa · alforja")
	ex._show_page(false)
	ex._menu.open()
	await _audit("Mapa · menú")
	await _close_windows(ex)
	await _room_events(gs, ex)
	for id in gs.mission_nodes_index:
		if str(gs.mission_nodes_index[id].get("type", "")) == "combat":
			# P10-05: with a ghost in the fight, so the bar has its ten buttons.
			gs.mission_nodes_index[id]["enemy_ids"] = ["peon_penado", "vigia_porton"]
			gs.mission_nodes_index[id].erase("people")
			gs.mission_accounts["met"] = []
			ex._start_combat(str(id))
			break
	for i in 900:
		await process_frame
		if ex._combat != null and not ex._combat.active_hero().is_empty():
			break
	await _audit("Combate")
	await _shot("fight")
	ex._show_hero_info(gs.party[0])
	await _audit("Combate · ficha de héroe")
	if ex._combat != null and not ex._combat.enemies.is_empty():
		ex._show_enemy_info(ex._combat.enemies[0])
		await _audit("Combate · ficha de enemigo")
		await _shot("fight_enemy")
	ex._hide_enemy_info()
	if ex._combat != null and not ex._combat.active_hero().is_empty():
		ex._show_combat_items(ex._combat.active_hero())
		await _audit("Combate · alforja")
	ex.find_child("GlossaryButton", true, false).open()
	await _audit("Glosario (combate)")
	await _close_windows(ex)
	ex.queue_free()
	await _settle(2)
	gs.end_mission_abandon()


## The event panel with its picture (P8-15): the curio with the most to read and press, and a trap.
func _room_events(gs, ex) -> void:
	var fullest: String = ""
	var most: int = -1
	for id in gs._curios_by_id:
		var c: Dictionary = gs.get_curio(id)
		var size: int = str(c.get("text", "")).length()
		for o in gs.curio_options(c):
			size += 20 + str(o["label"]).length()
		if size > most and not c.has("requires"):
			most = size
			fullest = str(id)
	var was: String = gs.current_node_id
	gs.current_node_id = "audit_event"
	gs.mission_nodes_index["audit_event"] = {"id": "audit_event", "type": "curio", "curio_id": fullest, "label": fullest}
	ex._open_curio()
	await _audit("Evento · curiosidad")
	await _shot("event_curio")
	gs.mission_nodes_index["audit_event"] = {"id": "audit_event", "type": "trap", "trap_id": "puente_de_bejucos", "label": "Puente de bejucos"}
	ex._open_trap()
	await _audit("Evento · trampa")
	await _shot("event_trap")
	ex._close_event()
	ex._mode = ex.Mode.EXPLORE
	gs.mission_nodes_index.erase("audit_event")
	gs.current_node_id = was


func _victory(gs) -> void:
	gs.start_mission()
	gs.ledger_add("loot_colones", 900)
	gs.ledger_add("fights", 3)
	gs.ledger_item("gallo_pinto", 2)
	gs.complete_mission()
	gs.end_mission_abandon()
	var v = load("res://scripts/expedition/victory_screen.gd").new()
	root.add_child(v)
	await _audit("Victoria · botín")
	v._on_next()
	await _audit("Victoria · héroes")
	await _shot("victory_heroes")
	v.queue_free()
	await _settle(2)


## P7-08: the ending screen (the contract, then the chosen ending), after the Portón's acts.
func _ending(gs) -> void:
	var flags: Dictionary = gs.story_flags.duplicate(true)
	var cleared: Dictionary = gs.regions_cleared.duplicate(true)
	for r in ["sotanos", "bosque", "pueblo_fantasma", "ruinas_volcanicas"]:
		gs.record_region_clear(r, "veterano")
	for k in load("res://scripts/domain/story.gd").acts().size():
		gs.start_mission("res://data/regions/porton.json")
		gs.complete_mission()
		gs.end_mission_abandon()
	var e = load("res://scripts/expedition/ending_screen.gd").new()
	root.add_child(e)
	await _audit("Final · el contrato")
	await _shot("ending_choice")
	var open: Array = gs.available_endings().filter(func(x): return bool(x.get("available", false)))
	if not open.is_empty():
		e._choose(str(open[0]["id"]))
		await _audit("Final · el desenlace")
		await _shot("ending")
	e.queue_free()
	await _settle(2)
	gs.story_flags = flags
	gs.regions_cleared = cleared


# --- Report -----------------------------------------------------------------------------

const NOTES_MARKER := "<!-- notes: kept when the tool rewrites this file -->"
const KIND_TITLES := {
	"tooltip": "(a) Icons and numbers without a tooltip",
	"clipped": "(b) Clipped or overflowing text",
	"font": "(c) Font sizes that ignore \"Tamaño del texto\"",
	"small": "(d) Letters under --min-cap",
	"ok": "Accepted exceptions (meta `audit_ok`)",
}


func _write_report(path: String) -> void:
	var lines: Array = []
	lines.append("# UI audit — tooltips and readability (P7-04)")
	lines.append("")
	lines.append("Generated by `tools/ui_audit.gd` (rules in `tools/ui_audit_lib.gd`). Rerun:")
	lines.append("")
	lines.append("```")
	lines.append("xvfb-run -a -s \"-screen 0 1280x720x24\" godot --path . --rendering-driver opengl3 -s tools/ui_audit.gd -- --report %s --shots <dir>" % path)
	lines.append("```")
	lines.append("")
	lines.append("Screens audited at text size 1.0 and 1.3 (%d passes):" % _screens.size())
	lines.append("")
	var names: Array = []
	for s in _screens:
		var n: String = s.split(" @")[0]
		if not names.has(n):
			names.append(n)
	lines.append(", ".join(names.map(func(n): return "`%s`" % n)) + ".")
	lines.append("")
	for kind in ["tooltip", "clipped", "font", "small", "ok"]:
		var rows: Dictionary = {}
		for f in _found:
			if f["kind"] != kind:
				continue
			var key: String = "%s|%s" % [f["path"], f["detail"]]
			if not rows.has(key):
				rows[key] = {"path": f["path"], "detail": f["detail"], "where": []}
			var w: String = "%s @%.1f" % [f["screen"], f["scale"]]
			if not rows[key]["where"].has(w):
				rows[key]["where"].append(w)
		lines.append("## %s — %d" % [KIND_TITLES[kind], rows.size()])
		lines.append("")
		if rows.is_empty():
			lines.append("None.")
			lines.append("")
			continue
		lines.append("| Control | %s | Seen on |" % ("Reason" if kind == "ok" else "Finding"))
		lines.append("|---|---|---|")
		for r in rows.values():
			var where: Array = r["where"]
			var shown: String = ", ".join(where.slice(0, 4)) + (" (+%d)" % (where.size() - 4) if where.size() > 4 else "")
			lines.append("| `%s` | %s | %s |" % [r["path"], str(r["detail"]).replace("|", "\\|"), shown])
		lines.append("")
	if not _shot_paths.is_empty():
		lines.append("## Screenshots")
		lines.append("")
		lines.append("Written to the `--shots` folder (not committed; `_10` = text size 1.0, `_13` = 1.3):")
		lines.append("")
		lines.append(", ".join(_shot_paths.map(func(p): return "`%s`" % str(p).get_file())) + ".")
		lines.append("")
	# Hand-written notes below the marker survive a rerun.
	var notes: String = ""
	if FileAccess.file_exists(path):
		var old_text: String = FileAccess.get_file_as_string(path)
		var at: int = old_text.find(NOTES_MARKER)
		if at >= 0:
			notes = old_text.substr(at)
	lines.append(notes if notes != "" else NOTES_MARKER + "\n")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
