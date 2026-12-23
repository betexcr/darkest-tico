extends Node

## P8-01: the boot check of an exported build, `DarkestTico.x86_64 --headless -- --smoke`
## (tools/build.sh runs it after the Linux export). main.gd adds this node to the root when
## the flag is given; saving and telemetry are off (SaveService.is_script_run()), settings too.
## It checks that every data file the game reads at runtime is in the pack and parses, that
## the title screen comes up, that the town opens and that an expedition plays to its end. Prints
## "SMOKE ok …" or "SMOKE FAIL …" lines and quits with 0 or 1.
## Console-only English: left out of the translation lint.  # notr-file

## Scripts and the constants that name the non-resource files they read (the export's
## include_filter must cover each one), so this list follows the code.
const FILE_CONSTS := {
	"res://scripts/autoload/game_state.gd": ["HEROES_PATH", "SKILLS_PATH", "ENEMIES_PATH", "ITEMS_PATH", "CURIOS_PATH"],
	"res://scripts/state/expedition_state.gd": ["DEFAULT_REGION_PATH"],
	"res://scripts/autoload/sfx.gd": ["DATA_PATH"],
	"res://scripts/domain/balance.gd": ["DATA_PATH"],
	"res://scripts/domain/region_progress.gd": ["DATA_PATH"],
	"res://scripts/domain/town_events.gd": ["DATA_PATH"],
	"res://scripts/domain/missions.gd": ["DATA_PATH"],
	"res://scripts/domain/clauses.gd": ["DATA_PATH"],
	"res://scripts/domain/descent.gd": ["DATA_PATH"],
	"res://scripts/domain/class_quests.gd": ["DATA_PATH"],
	"res://scripts/domain/class_unlocks.gd": ["TOWN_PATH"],
	"res://scripts/domain/resolve_system.gd": ["DATA_PATH"],
	"res://scripts/domain/building_upgrades.gd": ["PATH"],
	"res://scripts/domain/town_growth.gd": ["PATH"],
	"res://scripts/domain/story.gd": ["DATA_PATH"],
	"res://scripts/domain/camping_system.gd": ["DATA_PATH"],
	"res://scripts/domain/hub_activities.gd": ["PATH"],
	"res://scripts/domain/status_effects.gd": ["DATA_PATH"],
	"res://scripts/domain/quirks.gd": ["PATH"],
	"res://scripts/domain/trap_rules.gd": ["DATA_PATH"],
	"res://scripts/ui/glossary_card.gd": ["DATA_PATH", "STATUSES_PATH", "ENEMIES_PATH", "PROGRESSION_PATH", "TOWN_PATH", "UPGRADES_PATH"],
	"res://scripts/ui/settings_card.gd": ["CREDITS_PATH"],
	"res://scripts/hacienda/hacienda_hub.gd": ["TOWN_PATH", "PAINTED_LAYOUT"],
}
const REGIONS_PATH := "res://data/regions.json"
## Frames to wait for each screen before giving up.
const WAIT_FRAMES := 600
## The expedition: sped up like tests/smoke_expedition.gd; a hang is STALL_FRAMES frames in a
## row with no progress, MAX_FRAMES stops a loop that never ends.
const SMOKE_TIME_SCALE := 20.0
const STALL_FRAMES := 600
const MAX_FRAMES := 30000

var _failures: int = 0


func _ready() -> void:
	_run.call_deferred()


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
	print("SMOKE %s %s" % ["ok  " if cond else "FAIL", what])


func _run() -> void:
	print("SMOKE Darkest Tico %s, %s" % [ProjectSettings.get_setting("application/config/version", "?"), OS.get_name()])
	Settings.persist = false  # no settings.cfg writes, no hint cards
	_check(SaveService.is_script_run() and not SaveService.enabled, "saving is off")
	var paths: Array = []
	for script_path in FILE_CONSTS:
		var consts: Dictionary = (load(script_path) as Script).get_script_constant_map()
		for c in FILE_CONSTS[script_path]:
			if consts.has(c):
				paths.append(str(consts[c]))
			else:
				_check(false, "%s has no const %s" % [script_path, c])
	paths.append(REGIONS_PATH)
	var regions = _json(REGIONS_PATH)
	if regions is Dictionary:
		for r in regions.get("regions", []):
			paths.append(str(r.get("path", "")))
	var seen: Dictionary = {}
	var missing: Array = []
	for p in paths:
		if seen.has(p):
			continue
		seen[p] = true
		if not FileAccess.file_exists(p):
			missing.append(p)
		elif p.ends_with(".json") and _json(p) == null:
			missing.append(p + " (bad JSON)")
	_check(missing.is_empty(), "%d data files in the pack%s" % [seen.size(), "" if missing.is_empty() else "; missing: " + ", ".join(missing)])
	_check(not GameState.party.is_empty(), "catalog party of %d" % GameState.party.size())
	_check(not Sfx.ids().is_empty(), "%d sound ids" % Sfx.ids().size())

	var main: Node = get_tree().current_scene
	_check(await _wait_for(main, "title_screen.gd") != null, "title screen")
	main.call("_open_hub")
	_check(await _wait_for(main, "hacienda_hub.gd") != null, "town (hub)")
	main.call("_on_start_expedition")
	var screen: Node = await _wait_for(main, "expedition_screen.gd")
	_check(screen != null, "expedition started (%s)" % GameState.mission_region_data.get("name", "?"))
	if screen != null:
		await _play(screen)
	for i in 30:
		await get_tree().process_frame
	print("SMOKE %s: %d failure(s)" % ["PASS" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## Waits until `main` has a child whose script file is `script_file`; null if it never comes.
func _wait_for(main: Node, script_file: String) -> Node:
	for i in WAIT_FRAMES:
		await get_tree().process_frame
		for c in main.get_children():
			var s: Script = c.get_script()
			if s != null and s.resource_path.get_file() == script_file and not c.is_queued_for_deletion():
				return c
	return null


## Plays the expedition to the boss with a plain bot (a short form of tests/smoke_expedition.gd,
## which release templates can't run: they ignore `-s`). Walks the shortest path to the boss,
## takes the first usable event option, and in a fight presses the first usable skill (or the
## last button, Pasar) and targets the last living unit offered.
func _play(screen: Node) -> void:
	var result: Array = [""]
	screen.expedition_finished.connect(func(reason: String): result[0] = reason, CONNECT_ONE_SHOT)
	Engine.time_scale = SMOKE_TIME_SCALE
	var loader: Script = load("res://scripts/domain/expedition_loader.gd")
	var frames: int = 0
	var idle: int = 0
	var last_mark: Array = []
	var turns: int = 0
	var rooms: int = 0
	while result[0] == "" and idle < STALL_FRAMES and frames < MAX_FRAMES:
		frames += 1
		await get_tree().process_frame
		if not is_instance_valid(screen) or screen.is_queued_for_deletion():
			break
		var mark: Array = [rooms, turns, int(screen._mode), GameState.current_node_id]
		idle = idle + 1 if mark == last_mark else 0
		last_mark = mark
		match int(screen._mode):
			0:  # EXPLORE
				var path: Array = _path(loader, GameState.current_node_id, GameState.objective_node_id)
				if path.size() >= 2:
					screen._on_room_clicked(str(path[1]))
					rooms += 1
			1, 3:  # EVENT, ENDED
				var actions: Array = screen._event_actions.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion() and not b.disabled)
				if not actions.is_empty():
					turns += 1
					actions[0].pressed.emit()
			2:  # COMBAT
				if screen._combat.active_hero().is_empty():
					continue
				var live: Array = screen._skills.get_children().filter(func(b): return not b.is_queued_for_deletion() and not b.disabled)
				if live.is_empty():
					continue
				turns += 1
				var skills: Array = screen._skills.get_children().slice(0, 4).filter(func(b): return not b.disabled and not b.is_queued_for_deletion())
				(skills[0] if not skills.is_empty() else live[-1]).pressed.emit()
				if not screen._pending.is_empty():
					var opts: Array = screen._living_units(str(screen._pending["side"]) == "ally")
					if not opts.is_empty():
						screen._on_unit_clicked(opts[-1])
	Engine.time_scale = 1.0
	_check(result[0] in ["objective", "defeat"], "expedition played to the end (%s): %d rooms, %d actions, %d frames%s" % [
		result[0] if result[0] != "" else "unfinished", rooms, turns, frames, "; HANG" if idle >= STALL_FRAMES else ""])


## Shortest room path (BFS) on the mission graph.
func _path(loader: Script, from_id: String, to_id: String) -> Array:
	var prev: Dictionary = {from_id: ""}
	var queue: Array = [from_id]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == to_id:
			break
		for n in loader.neighbors(GameState.mission_region_data, cur):
			if not prev.has(str(n)):
				prev[str(n)] = cur
				queue.append(str(n))
	if not prev.has(to_id):
		return []
	var path: Array = [to_id]
	while path[0] != from_id:
		path.push_front(prev[path[0]])
	return path


static func _json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())
