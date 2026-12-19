extends SceneTree

## Narrative chapters (P6-40, doc 05 §5): the Diario del abuelo (prologue + one memory per boss),
## chapters by regions cleared, mutations in regions already cleared, the victory summary, the
## save (v22) and old saves finding the memories of bosses already beaten.
##   godot --headless --path . -s tests/test_story.gd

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
	gs.journal_read = {}

	# A new campaign: chapter I, the letter readable (unread), every memory still hidden.
	_check(str(gs.current_chapter().get("id", "")) == "cap_herencia", "a new campaign is in chapter I")
	var ents: Array = gs.journal_entries()
	_check(ents.size() == 1 + 5, "the diary has the letter and 5 memories (got %d)" % ents.size())
	_check(bool(ents[0]["found"]) and not bool(ents[0]["read"]), "the letter is there from the start, unread")
	_check(ents.slice(1).all(func(e): return not bool(e["found"])), "no memory found yet")
	_check(gs.journal_unread_count() == 1, "one unread entry")
	gs.mark_journal_read()
	_check(gs.journal_unread_count() == 0, "opening the diary marks it read")

	# No mutations anywhere before a boss falls.
	gs.current_region_id = "sotanos"
	var penado_id: String = _enemy_of_family(gs, "penados")
	var base: Dictionary = gs.make_enemy(penado_id, 0)
	_check(not base.has("mutations"), "no mutation before any clear")

	# The first Mayordomo kill: memory, chapter II, the mutation for its region.
	gs.mission_difficulty = {"id": "aprendiz"}
	var sum: Dictionary = gs.complete_mission()
	_check(gs.story_flags.get("frag_sotanos", false), "the Sótanos memory flag is set")
	_check(str(sum.get("memory", "")) == str(StoryScript.fragment_for_region("sotanos")["title"]), "the summary names the memory")
	_check(str(sum.get("chapter", "")).begins_with("Capítulo II"), "the summary announces chapter II: " + str(sum.get("chapter", "")))
	_check(str((sum.get("mutation", {}) as Dictionary).get("id", "")) == "agua_estancada", "the summary names the mutation")
	_check(gs.journal_unread_count() == 1, "the new memory is unread")
	var sum2: Dictionary = gs.complete_mission()
	_check(str(sum2.get("memory", "")) == "" and str(sum2.get("chapter", "")) == "" and (sum2.get("mutation", {}) as Dictionary).is_empty(),
		"a second kill gives no memory, chapter or mutation again")

	# The cleared Sótanos now mutate their penados (+10% PV); other families stay as they were.
	var mutated: Dictionary = gs.make_enemy(penado_id, 0)
	_check(Array(mutated.get("mutations", [])).has("Agua estancada"), "a penado in the cleared Sótanos carries Agua estancada")
	_check(int(mutated["hp_max"]) == int(ceil(float(base["hp_max"]) * 1.1)), "Agua estancada: +10%% PV (%d -> %d)" % [base["hp_max"], mutated["hp_max"]])
	var other: Dictionary = gs.make_enemy(_enemy_of_family(gs, "bestias"), 0)
	_check(not other.has("mutations"), "a beast is not changed by a penados mutation")
	# A region not cleared yet has no mutations, even with bosses beaten elsewhere.
	gs.current_region_id = "bosque"
	_check(not gs.make_enemy(penado_id, 0).has("mutations"), "the uncleared Bosque has no mutations")

	# More bosses: every cleared region carries every beaten boss's mutation.
	gs.regions_cleared["bosque"] = {"aprendiz": 1}
	gs.regions_cleared["canaverales"] = {"aprendiz": 1}
	gs.regions_cleared["pueblo_fantasma"] = {"aprendiz": 1}
	gs.current_region_id = "sotanos"
	var cult: Dictionary = gs.make_enemy(_enemy_of_family(gs, "culto"), 0)
	gs.current_region_id = ""
	var cult_raw: Dictionary = gs.make_enemy(_enemy_of_family(gs, "culto"), 0)
	gs.current_region_id = "sotanos"
	_check(Array(cult.get("mutations", [])).has("La lista de la campanera"), "the Campanera's mutation reaches the cultists in the Sótanos")
	_check(is_equal_approx(float(cult["dmg_mult"]), float(cult_raw["dmg_mult"]) * 1.1), "La lista de la campanera: +10% daño")
	_check(gs.region_mutations("sotanos").size() == 4, "4 bosses beaten: 4 mutations in a cleared region")
	_check(str(gs.current_chapter().get("id", "")) == "cap_porton", "4 regions cleared: chapter IV, the Portón")

	# Save v22 and back.
	gs.journal_read = {"carta_del_abuelo": true}
	var d: Dictionary = gs.to_save_dict()
	_check(int(d["version"]) >= 22 and d.has("story_flags") and d.has("journal_read"), "the save (v22+) holds story_flags and journal_read")
	gs.story_flags = {}
	gs.journal_read = {}
	gs.apply_save_data(d)
	_check(gs.story_flags.get("frag_sotanos", false) and gs.journal_read.get("carta_del_abuelo", false), "story flags and the diary come back")

	# An old save (v21) with bosses beaten finds their memories, unread.
	var old: Dictionary = d.duplicate(true)
	old["version"] = 21
	old.erase("story_flags")
	old.erase("journal_read")
	old["regions_cleared"] = {"sotanos": {"veterano": 2}, "bosque": {"aprendiz": 1}}
	gs.apply_save_data(old)
	_check(gs.story_flags.get("frag_sotanos", false) and gs.story_flags.get("frag_bosque", false) and not gs.story_flags.get("frag_canaverales", false),
		"an old save finds the memories of the bosses it beat")
	_check(gs.journal_unread_count() == 3, "the letter and those two memories are unread (got %d)" % gs.journal_unread_count())

	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


func _enemy_of_family(gs, family: String) -> String:
	for id in gs._enemies_by_id:
		var e: Dictionary = gs._enemies_by_id[id]
		if str(e.get("family", "")) == family and not e.has("tiers") and int(e.get("size", 1)) == 1:
			return str(id)
	return ""
