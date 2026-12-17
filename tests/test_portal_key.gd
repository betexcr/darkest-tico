extends SceneTree

## Portal preconditions (P6-41, doc 05 §5): three ritual components from region bosses on
## Veterano or harder make the Llave del Portón; the key plus 4 region bosses opens the final
## arc. Summary lines, hub data, saves and old saves (backfilled from regions_cleared).
##   godot --headless --path . -s tests/test_portal_key.gd

const StoryScript := preload("res://scripts/domain/story.gd")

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
	gs.regions_cleared = {}
	gs.story_flags = {}

	_check(gs.portal_components().size() == 3 and gs.portal_components().all(func(c): return not bool(c["found"])), "3 components, none found")
	_check(not gs.portal_key_complete() and not gs.final_arc_open(), "no key, no final arc")

	# Aprendiz kills give the memory but no component.
	gs.record_region_clear("sotanos", "aprendiz")
	gs.record_region_clear("bosque", "aprendiz")
	_check(not gs.story_flags.has("comp_pagina_del_contrato"), "the Segua on Aprendiz gives no component")

	# Veterano: the Bosque or the Cañaverales boss gives the page; the summary names it.
	gs.current_region_id = "canaverales"
	gs.mission_difficulty = {"id": "veterano"}
	var sum: Dictionary = gs.complete_mission()
	_check(gs.story_flags.get("comp_pagina_del_contrato", false), "the Capataz on Veterano gives the Página del contrato")
	_check(Array(sum.get("components", [])).has("Página del contrato"), "the summary names the component")
	_check(not bool(sum.get("key_done", false)), "one piece is not a key")
	var again: Dictionary = gs.complete_mission()
	_check(Array(again.get("components", [])).is_empty(), "a second kill doesn't report it again")

	# Campeón counts as harder than Veterano.
	gs.current_region_id = "pueblo_fantasma"
	gs.mission_difficulty = {"id": "campeon"}
	gs.complete_mission()
	_check(gs.story_flags.get("comp_badajo_de_la_campana", false), "the Campanera on Campeón gives the Badajo")

	# The third piece completes the key; with 4 region bosses beaten the arc opens.
	_check(_cleared_count(gs) == 4, "4 regions cleared so far")
	gs.current_region_id = "ruinas_volcanicas"
	gs.mission_difficulty = {"id": "veterano"}
	var last: Dictionary = gs.complete_mission()
	_check(gs.portal_key_complete() and bool(last.get("key_done", false)), "the Llave sin dientes completes the key, and the summary says so")
	_check(gs.final_arc_open() and bool(last.get("final_arc_opened", false)), "key + 4 bosses: the final arc opens")

	# The key without 4 bosses is not enough.
	gs.regions_cleared = {"canaverales": {"veterano": 1}, "pueblo_fantasma": {"veterano": 1}, "ruinas_volcanicas": {"veterano": 1}}
	_check(gs.portal_key_complete() and not gs.final_arc_open(), "key with 3 bosses: not open yet")

	# Saves keep the flags; an old save that beat those bosses on Veterano gets the pieces.
	var d: Dictionary = gs.to_save_dict()
	gs.story_flags = {}
	gs.apply_save_data(d)
	_check(gs.portal_key_complete(), "the key survives a save")
	var old: Dictionary = d.duplicate(true)
	old["version"] = 21
	old.erase("story_flags")
	old["regions_cleared"] = {"sotanos": {"aprendiz": 1}, "bosque": {"campeon": 1}, "pueblo_fantasma": {"aprendiz": 3}}
	gs.apply_save_data(old)
	_check(gs.story_flags.get("comp_pagina_del_contrato", false), "old save: the Segua beaten on Campeón gives the page")
	_check(not gs.story_flags.get("comp_badajo_de_la_campana", false), "old save: the Campanera only on Aprendiz gives nothing")

	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _cleared_count(gs) -> int:
	return preload("res://scripts/domain/region_progress.gd").cleared_count(gs.regions_cleared)
