extends SceneTree

## Screenshot regression set (P7-08): ~30 key screens and dialogs at 1280×720, always from the
## same state (seed, catalog party, money, no hints), so two runs of the same build give the
## same pictures and tools/screens_diff.py can list what changed between two builds.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/screens.gd -- [--out build/screens] [--only hub,map] [--seed 1]
## Writes <out>/<name>.png and <out>/index.txt (one line per screen: name, what it shows).
## The set is not committed (every PNG in git needs a .metadata.json, and 30 screenshots a
## release would bloat the repo): keep the release's set as the baseline, e.g.
##   cp -r build/screens build/screens_baseline        # on the release tag
##   python3 tools/screens_diff.py build/screens_baseline build/screens
## doc 10 "QA" and doc 14 §2 (release candidate checklist).

const DEFAULT_OUT := "res://build/screens"
## Frames a screen gets to settle (layout, deferred fits, fade-ins) before its picture.
const SETTLE := 10
## Frames to wait for a hero's turn in a fight.
const TURN_FRAMES := 1800

var _out: String = ""
var _only: Array = []
var _index: Array = []
var _gs


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, fallback: String = "") -> String:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = a.find(name)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else fallback


func _settle(frames: int = SETTLE) -> void:
	for i in frames:
		await process_frame


func _want(name: String) -> bool:
	return _only.is_empty() or _only.has(name) or _only.any(func(o): return name.begins_with(str(o) + "_"))


func _shot(name: String, what: String) -> void:
	if not _want(name):
		return
	await _settle()
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var path: String = _out.path_join(name + ".png")
	img.save_png(path)
	_index.append("%s\t%s" % [name, what])
	print("  %s  %s" % [name, what])


func _close_windows(n: Node) -> void:
	for c in n.get_children():
		if c is Window and c.visible:
			c.hide()
			if is_instance_valid(c):
				c.queue_free()
		elif not (c is Window):
			_close_windows(c)
	await _settle(3)


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	seed(int(_arg("--seed", "1")))
	_out = ProjectSettings.globalize_path(_arg("--out", DEFAULT_OUT))
	_only = Array(_arg("--only").split(",", false))
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = root.get_node("GameState")
	root.get_node("Settings").reset_to_defaults()
	# P9-72: no rain, sparks or flicker, or no two runs would match.
	root.get_node("Settings").set_value("reduced_motion", true)
	# New names skip the ones in use, and the start-up party and candidates were drawn before
	# the seed: clear them so every run draws the same heroes.
	_gs.recruit_pool = []
	_gs.graveyard = []
	_gs.reset_party_from_catalog()
	_gs.reset_inventory_to_starter()
	_gs.colones = 4200
	_gs.reliquias = 6
	_gs.active_event_id = ""
	_gs.refresh_recruits()
	_gs.refresh_taller()
	_gs.refresh_feria()
	print("Screens → %s" % _out)
	await _title()
	await _hub()
	await _expedition()
	await _victory()
	await _ending()
	var f := FileAccess.open(_out.path_join("index.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_index) + "\n")
	f.close()
	print("screens: %d pictures in %s" % [_index.size(), _out])
	quit(0)


func _title() -> void:
	var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	title.save_override = true
	root.add_child(title)
	await _shot("title", "Title screen with a campaign to continue")
	title.show_settings()
	await _shot("title_settings", "Ajustes card")
	await _close_windows(title)
	title.show_credits()
	await _shot("title_credits", "Créditos card")
	await _close_windows(title)
	title.queue_free()
	await _settle(2)


func _hub() -> void:
	_gs.party[1]["hp"] = int(_gs.party[1]["hp_max"]) - 9
	_gs.party[2]["stress"] = 64
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _close_windows(hub)
	await _shot("hub", "The town")
	for bid in hub._buildings:
		hub.open_building(bid)
		await _shot("hub_%s" % bid, "Town · %s page" % bid)
		hub.close_building()
	hub._show_hero_sheet(_gs.party[0])
	await _shot("hero_sheet", "Hero sheet")
	await _close_windows(hub)
	hub._confirm_provisions()
	await _shot("provisions", "Provisions card before leaving")
	await _close_windows(hub)
	hub.show_pause_card()
	await _shot("pause", "Pause card (Menú)")
	await _close_windows(hub)
	load("res://scripts/ui/glossary_card.gd").open(hub, "")
	await _shot("glossary", "Glosario")
	await _close_windows(hub)
	hub._show_journal()
	await _shot("journal", "Diario del abuelo")
	await _close_windows(hub)
	var ev: Dictionary = _gs.TownEventsScript.all()[0]
	_gs.active_event_id = str(ev["id"])
	_gs.event_report = PackedStringArray()
	hub._show_event_card()
	await _shot("town_event", "Town-event card (%s)" % ev["id"])
	await _close_windows(hub)
	_gs.active_event_id = ""
	hub.queue_free()
	await _settle(2)


func _expedition() -> void:
	_gs.start_mission()
	var ex = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
	root.add_child(ex)
	await _shot("map", "Expedition map (Sótanos)")
	ex._show_page(true)
	await _shot("alforja", "Expedition alforja")
	ex._show_page(false)
	# A trap room's choice, as the game shows it.
	var trap_id: String = ""
	for nd in _gs.mission_nodes_index.values():
		if str(nd.get("trap_id", "")) != "":
			trap_id = str(nd["trap_id"])
			break
	if trap_id != "":
		_gs.current_node()["trap_id"] = trap_id
		ex._open_trap()
		await _shot("trap", "Trap event")
		ex._close_event()
		ex._mode = 0
	for id in _gs.mission_nodes_index:
		if str(_gs.mission_nodes_index[id].get("type", "")) == "combat":
			ex._start_combat(str(id))
			break
	for i in TURN_FRAMES:
		await process_frame
		if ex._combat != null and not ex._combat.active_hero().is_empty():
			break
	await _shot("fight", "First hero turn of a fight")
	if ex._combat != null and not ex._combat.enemies.is_empty():
		ex._show_enemy_info(ex._combat.enemies[0])
		await _shot("fight_enemy", "Enemy info panel in a fight")
		ex._hide_enemy_info()
	ex.results_modal = true
	ex._battle_start = {}
	ex._show_battle_result(tr("¡Victoria!"), 120, {"got": ["gallo_pinto"], "lost": [], "reliquias": 0})
	await _shot("battle_card", "Battle result card")
	await _close_windows(ex)
	ex.queue_free()
	await _settle(2)
	_gs.end_mission_abandon()


func _victory() -> void:
	_gs.start_mission()
	_gs.ledger_add("loot_colones", 900)
	_gs.ledger_add("fights", 3)
	_gs.ledger_item("gallo_pinto", 2)
	_gs.complete_mission()
	_gs.end_mission_abandon()
	var v = load("res://scripts/expedition/victory_screen.gd").new()
	root.add_child(v)
	await _shot("victory_loot", "Victory screen · loot")
	v._on_next()
	await _shot("victory_heroes", "Victory screen · heroes")
	v.queue_free()
	_gs.last_expedition_summary = {}
	await _settle(2)


func _ending() -> void:
	for r in ["sotanos", "bosque", "pueblo_fantasma", "ruinas_volcanicas"]:
		_gs.record_region_clear(r, "veterano")
	for k in load("res://scripts/domain/story.gd").acts().size():
		_gs.start_mission("res://data/regions/porton.json")
		_gs.complete_mission()
		_gs.end_mission_abandon()
	var e = load("res://scripts/expedition/ending_screen.gd").new()
	root.add_child(e)
	await _shot("ending_choice", "Ending screen · the contract")
	var open: Array = _gs.available_endings().filter(func(x): return bool(x.get("available", false)))
	if not open.is_empty():
		e._choose(str(open[0]["id"]))
		await _shot("ending", "Ending screen · the chosen ending")
	e.queue_free()
	await _settle(2)
