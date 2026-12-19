extends SceneTree

## Fragmentos Infernales (P6-05, doc 04 §1.3): the late-game hacienda counter, where it comes
## from (boss by difficulty, roaming mini-boss, curio outcome), what takes it (the Taller's last
## rank, Maestría de Oficio's last level), and saves (v21; older saves start with none).
##   godot --headless --path . -s tests/test_fragmentos.gd

const BalanceScript := preload("res://scripts/domain/balance.gd")
const GearRanksScript := preload("res://scripts/domain/gear_ranks.gd")
const UpgradesScript := preload("res://scripts/domain/building_upgrades.gd")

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
	gs.active_event_id = ""
	gs.fragmentos = 0

	print("Sources")
	var got: Array = []
	for d in ["aprendiz", "veterano", "campeon"]:
		gs.fragmentos = 0
		gs.selected_difficulty_id = d
		gs.start_mission("res://data/regions/sotanos.json")
		gs.complete_mission()
		got.append(gs.fragmentos)
		gs.end_mission_abandon()
	_check(got == [0, 2, 3], "beating the boss gives 0 / 2 / 3 Fragmentos on Aprendiz / Veterano / Campeón (P6-52; %s)" % str(got))
	gs.fragmentos = 0
	gs.selected_difficulty_id = "veterano"
	gs.start_mission("res://data/regions/sotanos.json")
	var line: String = gs.grant_fragmentos(1)
	_check(line.contains("Fragmento Infernal") and int(gs.mission_ledger.get("fragmentos", 0)) == 1, "a grant is logged and counted in the expedition ledger")
	gs.end_mission_abandon()
	gs.fragmentos = 0
	gs.apply_event_outcome({"fragmentos": 2})
	_check(gs.fragmentos == 2, "a curio outcome can give them")
	_check(BalanceScript.int_of("fragmentos.roaming_kill") >= 1, "the roaming mini-boss's bounty includes one")

	print("Sinks")
	var h: Dictionary = gs.roster[0]
	h["resolve_level"] = 6
	h["gear_ranks"] = {"weapon": 4}
	gs.building_levels = {"taller": {"forja_machetes": 3}}
	gs.colones = 50000
	gs.fragmentos = 0
	var need: int = GearRanksScript.fragmentos_for(5)
	_check(need >= 1 and GearRanksScript.fragmentos_for(4) == 0, "only the Taller's last rank takes Fragmentos (%d)" % need)
	_check(gs.gear_rank_block_reason(h, "weapon").contains("Fragmento"), "rank 5 refused without them")
	gs.fragmentos = need
	gs.buy_gear_rank(h, "weapon")
	_check(GearRanksScript.rank(h, "weapon") == 5 and gs.fragmentos == 0, "rank 5 bought, Fragmentos spent")
	gs.building_levels = {"casa_comunal": {"maestria_oficio": 1}}
	gs.reliquias = 20
	gs.fragmentos = 0
	var c: Dictionary = UpgradesScript.next_cost(gs.building_levels, "casa_comunal", "maestria_oficio")
	_check(int(c.get("fragmentos", 0)) >= 1, "Maestría de Oficio's last level lists Fragmentos")
	_check(gs.upgrade_block_reason("casa_comunal", "maestria_oficio").contains("Fragmentos"), "…and is refused without them")
	var c1: Dictionary = UpgradesScript.next_cost({}, "iglesia", "iglesia_alivio")
	_check(int(c1.get("fragmentos", -1)) == 0, "other levels cost no Fragmentos")

	print("Saves")
	gs.fragmentos = 7
	var d: Dictionary = JSON.parse_string(JSON.stringify(gs.to_save_dict()))
	_check(int(d["version"]) >= 21 and int(d.get("fragmentos", -1)) == 7, "save v21 keeps the Fragmentos")
	gs.fragmentos = 0
	gs.apply_save_data(d)
	_check(gs.fragmentos == 7, "…and loads them back")
	var f: FileAccess = FileAccess.open("res://tests/fixtures/save_v20.json", FileAccess.READ)
	gs.apply_save_data(JSON.parse_string(f.get_as_text()))
	_check(gs.fragmentos == 0, "a v20 save starts with none")

	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
