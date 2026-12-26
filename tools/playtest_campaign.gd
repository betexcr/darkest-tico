extends SceneTree

## Headless campaign playtest (P1-09). Plays whole campaigns week by week the way a careful
## player would, through the real expedition screen, and prints a journal plus summary tables.
##
##   godot --headless --path . -s tools/playtest_campaign.gd -- [options]
##
## Options (after the "--"):
##   --campaigns N     campaigns to play (default 3)
##   --weeks W         weeks (expeditions) per campaign (default 8)
##   --seed S          RNG seed (default 1)
##   --route R         full: visit every room, the boss last | direct: straight to the boss,
##                     through the camp (default full)
##   --difficulty ID   starting difficulty: aprendiz | veterano | campeon (default aprendiz);
##                     the bot moves up when a hero refuses (too seasoned)
##   --set path=value  override a data/balance.json number for this run (repeatable), as in
##                     tools/sim_combat.gd
##   --start-level N   start each campaign at a later point (P5-02f, to measure one difficulty
##   --start-ranks R   on its own): the starting heroes are resolve level N with every skill at
##   --start-gear K    Casa Comunal rank R and K pieces of equipment each (0-4: weapon, armor,
##   --start-colones C then accessories; the dearest the Pulpería sells), and the hacienda has
##                     C colones. Defaults: 0, 1, 0 and hub.start_colones.
##   --missions N      mission-success mode (P1-15): N fresh week-1 parties, one expedition each
##                     (= --campaigns N --weeks 1 without the per-campaign journal; boss hunts
##                     unless --mission says otherwise); with
##                     --difficulty and --start-* it measures one difficulty at one point. The
##                     summary's "Mission success" line compares with doc 06's 55–70% target.
##   --region PATH     play every expedition in this region (P6-02; e.g. res://data/regions/bosque.json),
##                     unlocked for the run as if its unlock were met; "all" = the 5 regular regions in turn
##   --mission TYPE    what the bot goes out for (P9-10e, tools/bot_missions.gd): jefe (boss hunts only) |
##                     explorar | altares | santos | caza | vecino (always that encargo, drawn for it) | mix
##                     (the week's encargos and the boss hunts, chosen like a player; the default) | all
##                     (with --missions N: N parties for every type and length, the same N each)
##   --trial T         start at the Tth party of --mission all (0 = the first): repeats one expedition of a
##                     table with --missions 1, the same --seed, --tier and --mission, or splits a run in two
##   --log             print every line of the expedition's log
##   --length L        corta | media | larga (default media); with --mission all only that length
##   --tier ID         measure one difficulty on its own: locks it, goes round every region (--region
##                     all), and starts with a party that has just reached it there: the lowest level the
##                     region takes, the highest skill rank that level allows (at most 4), the best weapon
##                     and armor from level 3 on. Add --start-level and friends to change that party
##   --checkpoints DIR P9-98: write the hacienda as it was at the start of the week in which a campaign could
##                     first send a full party of the right level to each region and difficulty (stage "first"),
##                     and again LATE_WEEKS later ("late"), as saves: <tier>__<region>__<stage>__s<seed>c<n>.json
##   --from DIR        with --tier (and --region): start from those saves instead of a new campaign and play one
##                     week each, so a tier is measured with the parties that really reach it there. The number of
##                     files is the number of expeditions (--missions N takes the first N of each region);
##   --stage S         first (default) | late
##   --ghosts P        ghosts with an account (P10-06): kill (default) | settle | mixed (tools/sim_policy.gd)
##   --rows PATH       append one JSON line per expedition to PATH (tools/mission_report.py)
##   --real-ui         draw the whole expedition screen (about 50 times slower; tools/fast_expedition_screen.gd)
##   --party a,b,c,d   force the class mix (hero ids from data/heroes.json): every campaign
##                     starts with exactly these four, nobody else is hired, and a hero who
##                     dies is replaced by one of the same class for its hire cost
##   --telemetry PATH  write the game's telemetry (campaign_start, mission_end, week, stress_spike) and one
##                     campaign_end line per campaign (P6-51) to PATH; tools/telemetry_report.py
##   --fast            accepted and ignored: nothing is drawn unless --real-ui (P9-10e)
##   --clauses a,b,c   sign these clauses of data/clauses.json (P9-12a) in every campaign; "all" = all of them
##   --no-seasons      play without the seasons of data/modifiers.json (P9-03: before / after)
##   --quiet           print only one progress line per campaign (tools/soak_campaigns.gd)
##   --reserve C       colones the bot never spends below (default 2000; P6-52's bot: 1000)
##   --roster N        living heroes the bot keeps hired (default 8; P6-52's bot: 6)
##   --rotate N        a hero who went on N expeditions in a row rests unless needed
##                     (default 2; 0 = off, P6-52's bot; 1 sent fresh B-teams into the Sótanos for weeks). The P6-52 bot: --reserve 1000 --roster 6 --rotate 0
##
## The whole campaign (P6-51): every week the bot picks the region and the difficulty
## together (_plan_party over every unlocked region × difficulty): the fullest party, the
## fewest missing levels, then the campaign goal (_goal: the Portón's next act, a portal
## component still missing — a Veterano or harder boss in its region —, a region not cleared
## yet), then the easier expedition. Heroes move up a difficulty when they refuse the lower
## one. Once every act of the Portón is beaten it chooses an ending (rotated by seed and
## campaign among those open) and the campaign stops. The summary adds clear rates per
## region and difficulty and one progress line per campaign (regions per tier, components,
## acts, ending, Reliquias spent / left).
##
## The player bot (P5-02a: it spends like a player):
##   Hub: hires up to SPARE_ROSTER living heroes (recruits are free), preferring
##        a dedicated healer while the roster has fewer than one per 4 heroes, else a
##        recruit who isn't one (P6-52), then the class the roster has fewest of (P7-07);
##        heroes who went on ROTATE_AFTER expeditions in a row rest (P7-07: a full party with
##        fewer of them or of heroes at REST_AT stress, with no more missing levels or hires,
##        goes first, even to an easier run, and a party with a dedicated healer before one
##        without); picks the difficulty for which it can send the
##        fullest party with the fewest under-leveled heroes (_plan_party): heroes of that
##        range, the most seasoned first (those at REST_AT stress or more go last; those at
##        sim_policy RETREAT_STRESS stay home to rest when 4 calmer heroes, free recruits
##        included, can go: P5-06), at most
##        one dedicated healer (a class with a heal skill
##        that never stands in position 1), a hire to fill a place on the easiest difficulty,
##        under-leveled heroes last; orders them by preferred position, heals them at the EBAIS, books stressed heroes
##        left at home into the Iglesia/Cantina (≥ IGLESIA_AT or a Quebranto), buys what the region's provision kit
##        lacks (the full-exploration kit on --route full, the short one on direct),
##        tops up agua de pipa and vendas, carries one café chorreado per hero at ≥ STRESS_ITEM_AT
##        stress, then buys upgrades cheapest first until the colones run out: Casa Comunal
##        ranks, and one piece of equipment per hero a week for an empty slot (the dearest it
##        can afford), or a class skill to learn at the Casa Comunal when it would go into the
##        4 brought (P6-51; one per hero a week). Every hero brings the 3 best skills it knows
##        besides the basic attack (sim_policy loadout_value; a healer class keeps its best
##        ally heal). Building upgrades: with RELIQUIAS_IDLE Reliquias in hand they get up to
##        UPGRADE_SHARE of the colones above RESERVE before ranks and gear (P6-51), the rest
##        after them. It always keeps RESERVE colones.
##   Mission: the week's encargo or boss hunt, and everything it does in one, is tools/bot_missions.gd.
##   Expedition: between rooms uses healing items under half PV, stress items at ≥ 50 stress
##        and a candle below Tenue; goes home once a hero is dead or after a Retirada; eats when hungry; disarms
##        traps at ≥ 50% (else passes with care); uses a curio's key item, else examines it;
##        camps at the fogata (best meal that leaves a travel meal, a watch first, then the
##        most stressed or hurt ally); fights with tools/sim_policy.gd "smart" + healing items.
## Like every -s script it never touches the owner's save (SaveService is off).

const SimPolicyScript := preload("res://tools/sim_policy.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const LightSystemScript := preload("res://scripts/domain/light_system.gd")
const SkillRanksScript := preload("res://scripts/domain/skill_ranks.gd")
const TrapRulesScript := preload("res://scripts/domain/trap_rules.gd")
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const StoryScript := preload("res://scripts/domain/story.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")
const SkillLoadoutScript := preload("res://scripts/domain/skill_loadout.gd")
const ExpeditionLoaderScript := preload("res://scripts/domain/expedition_loader.gd")
const ModifiersScript := preload("res://scripts/domain/modifiers.gd")
const MissionsScript := preload("res://scripts/domain/missions.gd")
const BotMissionsScript := preload("res://tools/bot_missions.gd")

const MAX_STEPS := 60000
## P9-10e: a mission still going after this many moves is stuck (the longest seen is under 80).
const MAX_MOVES := 200
## P7-07: 2 000 (was 1 000, `--reserve`): with 1 000 one empty expedition after a big week of
## spending ended the week under 500 ₡ (telemetry `broke`); a careful player keeps a week's
## provisions and an EBAIS visit in hand.
var RESERVE: int = 2000
## Recruits are free (owner 2026-11-15): the bot keeps this many living heroes. P7-07: 8 (was 6,
## `--roster`), doc 04 §4's "at least 8 mission-ready heroes by midgame".
var SPARE_ROSTER: int = 8
## P7-07 (`--rotate`, 0 = off): a hero who went on this many expeditions in a row sorts with
## the stressed ones (goes only when the others can't fill the party), so the bot rotates its
## cuadrilla like a player with a full roster (doc 04 §8, "hero downtime constraints prevent
## one-core-team steamroll") instead of sending the starting four every week.
var ROTATE_AFTER: int = 2
## P7-07: a worn weapon or armor is swapped for one at least this much dearer on the week's stock.
const GEAR_UPGRADE_RATIO := 1.5
## Hero uid -> expeditions in a row (P7-07 rotation).
var _streak: Dictionary = {}
## A hero at or above this stress stays home when a calmer one can go.
const REST_AT := 60
const IGLESIA_AT := 30
const HEAL_ITEMS := {"agua_pipa": 2, "venda_manta": 1}
const STRESS_ITEM := "cafe_chorreado"
const STRESS_ITEM_AT := 50
const EQUIP_SLOTS := ["weapon", "armor", "accessory1", "accessory2"]
## Hub spending by sink, in the order the report prints it.
const SINKS := ["provisions", "heal_items", "stress_items", "ebais", "iglesia", "ranks", "gear", "hires", "upgrades"]
## Building upgrades the bot buys (P3-16/P3-18/P3-21), first that it can afford wins; Maestría
## only when a hero going out is held back by the rank cap.
const UPGRADE_ORDER := [["casa_comunal", "maestria_oficio"], ["casa_comunal", "plan_formacion"],
	["iglesia", "iglesia_limosna"], ["cantina", "cantina_fiado"],
	# P6-50: the EBAIS and Pulpería discounts pay for themselves (the bot pays both every week).
	["clinica", "equipo_medico_ritual"], ["pulperia", "cuenta_pulperia"],
	["taller", "forja_machetes"], ["taller", "chaperia_armaduras"],
	["iglesia", "iglesia_alivio"], ["taller", "horno_eficiente"],
	["cantina", "cantina_alivio"], ["guardabosques", "entrenamiento_patrulla"], ["iglesia", "iglesia_capilla"],
	["cantina", "cantina_corredor"], ["guardabosques", "guia_supervivencia"], ["feria", "feria_cadena"], ["feria", "feria_puestos"],
	["taller", "bodega_hierros"],
	# P6-50: more candidates and beds, veterans, a bigger alforja, the Feria's late gear (the
	# Taller's comes earlier, with the Fragmentos it waits for: FRAGUA_AT).
	["terminal", "rutas_regionales"], ["terminal", "veteranos_recomendados"], ["terminal", "dormitorios_cuadrilla"],
	["pulperia", "despensa_central"], ["feria", "puesto_medianoche"]]
## P6-50: with this many Fragmentos idle, the Fragua Infernal goes first among the upgrades
## (a careful player spends them on the late gear rather than let them sit).
const FRAGUA_AT := 4
## P6-51: with this many Reliquias in hand, upgrades are bought before ranks and gear, with
## up to UPGRADE_SHARE of the colones above RESERVE (the rest after ranks and gear, as before).
const RELIQUIAS_IDLE := 2
## P6-51: free alforja slots the bot makes before shopping (_clear_alforja).
const ALFORJA_FREE := 6
## Weeks whose bank the economy summary prints.
const BANK_WEEKS := [4, 8, 16, 24, 32, 48, 64, 80, 100]
const UPGRADE_SHARE := 0.5
## --tier: the party's ranks at most, and the level from which it wears the best weapon and armor (P7-07's
## frame for the boss ramp, so both can be compared).
const TIER_MAX_RANK := 4
const TIER_GEAR_FROM := 3
const SINK_NAMES := {"provisions": "Provisions", "heal_items": "Healing items", "stress_items": "Stress items",
	"ebais": "EBAIS", "iglesia": "Iglesia", "ranks": "Casa Comunal (ranks, skills learned)", "gear": "Equipment", "hires": "Hires",
	"upgrades": "Building upgrades"}

var _gs
var _loader
var _scene: PackedScene
var _opts := {"checkpoints": "", "from": "", "stage": "first", "missions": 0, "campaigns": 3, "weeks": 8, "seed": 1, "route": "full", "difficulty": "aprendiz", "set": [], "party": [], "region": "",
	"clauses": [], "start-level": 0, "start-ranks": 1, "start-gear": 0, "start-colones": -1, "quiet": false, "real-ui": false, "mission": "", "length": "", "tier": "", "rows": "", "trial": -1, "log": false, "ghosts": "kill"}
var _finished: String = ""
var _uses: Dictionary = {}
## P9-10e: the mission side of the bot, and the cells of --mission all: [type, length].
var _bot
var _cells: Array = []
## With --region all: which region's turn it is.
var _trial: int = 0
var _tour: Array = []
var _all_rows: Array = []
var _all_fights: Array = []
## P6-51: loadout swaps and skills learned, all campaigns.
var _swaps: int = 0
## P9-31: paths the bot chose, all campaigns.
var _paths_taken: int = 0
## P6-51: how far each campaign got (_progress), and whether --telemetry is on.
var _campaigns: Array = []
var _telemetry_on: bool = false
## --checkpoints (P9-98): this week's hacienda, and the weeks already written ("tier__region" -> week).
const LATE_WEEKS := 8
var _week_start: Dictionary = {}
var _seen: Dictionary = {}
var _campaign_no: int = 0
## --from: [region path, file] still to play.
var _saves: Array = []


func _initialize() -> void:
	Engine.time_scale = 100.0
	# Headless Godot sleeps this long after every frame (6.9 ms by default).
	OS.low_processor_usage_mode_sleep_usec = 1
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_parse_args()
	seed(int(_opts["seed"]))
	for kv in _opts["set"]:
		var parts: PackedStringArray = str(kv).split("=", true, 1)
		if parts.size() == 2:
			BalanceScript.override(parts[0], JSON.parse_string(parts[1]))
	_gs = root.get_node("GameState")
	for id in _opts["party"]:
		if _gs.get_hero_template(str(id)).is_empty():
			push_error("playtest_campaign: --party has no hero '%s' in data/heroes.json" % id)
			quit(1)
			return
	_setup_missions()
	_loader = load("res://scripts/domain/expedition_loader.gd")
	_scene = load("res://scenes/expedition/expedition_screen.tscn")
	print("## Campaign playtest — %d campaign(s) × %d weeks, route %s, %s, seed %d%s%s\n" % [
		int(_opts["campaigns"]), int(_opts["weeks"]), _opts["route"], _opts["difficulty"], int(_opts["seed"]),
		((", party " + "/".join(PackedStringArray(_opts["party"]))) if not _opts["party"].is_empty() else "")
		+ ((", start at level %d, rank %d, %d gear" % [int(_opts["start-level"]), int(_opts["start-ranks"]), int(_opts["start-gear"])]) if int(_opts["start-level"]) > 0 or int(_opts["start-ranks"]) > 1 or int(_opts["start-gear"]) > 0 else ""),
		(", overrides " + ", ".join(PackedStringArray(_opts["set"]))) if not _opts["set"].is_empty() else ""])
	var t0: int = Time.get_ticks_msec()
	for c in int(_opts["campaigns"]):
		if not _cells.is_empty():
			# The same parties and dice for every type and length.
			_trial = int(_opts["trial"]) + c / _cells.size()
			seed(hash([int(_opts["seed"]), _trial]))
			_opts["mission"] = _cells[c % _cells.size()][0]
			_opts["length"] = _cells[c % _cells.size()][1]
		_campaign_no = c + 1
		if not _saves.is_empty():
			_opts["region"] = _saves[c][0]
			_opts["start-ranks"] = 1
		_new_campaign()
		if not _saves.is_empty():
			_load_checkpoint(str(_saves[c][1]))
		var rows: Array = []
		for w in int(_opts["weeks"]):
			if _living_roster().is_empty() and _cheapest_recruit() < 0:
				print("Campaign %d ends in week %d: nobody left and no money to hire.\n" % [c + 1, _gs.week])
				break
			var row: Dictionary = await _play_week()
			row["campaign"] = c + 1
			rows.append(row)
			_all_rows.append(row)
			# P6-51: every act of the Portón beaten: the heir chooses an ending (rotated by seed
			# and campaign among those open) and the campaign is won.
			if _gs.finale_pending():
				var open: Array = _gs.available_endings().filter(func(e): return bool(e.get("available", false)))
				if not open.is_empty():
					var pick: Dictionary = open[(int(_opts["seed"]) + c) % open.size()]
					_gs.choose_ending(str(pick.get("id", "")))
					row["ending"] = str(pick.get("id", ""))
			if str(_opts["rows"]) != "":
				_append_row(row)
			if _gs.campaign_won():
				print("Campaign %d is won in week %d (ending: %s).\n" % [c + 1, int(row["week"]), row.get("ending", "?")])
				break
		if int(_opts["missions"]) > 0:
			continue
		var prog: Dictionary = _progress(c + 1, rows)
		_campaigns.append(prog)
		if _telemetry_on:
			root.get_node("Telemetry").log_event("campaign_end", prog)
		print("Campaign %d progress: week %d, %d region(s) cleared, %d/%d components, Portón acts %d/%d, ending %s." % [c + 1,
			int(prog["last_week"]), int(prog["cleared_count"]), (prog["components"] as Array).size(), StoryScript.components().size(),
			int(prog["acts_done"]), int(prog["acts"]), prog["ending"] if str(prog["ending"]) != "" else "none"])
		if int(_opts["missions"]) <= 0 and not bool(_opts["quiet"]):
			_print_campaign(c + 1, rows)
	if not bool(_opts["quiet"]):
		_print_summary()
	print("Done in %.1f s." % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)


func _parse_args() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var k: int = 0
	while k < a.size():
		var flag: String = a[k]
		var val: String = a[k + 1] if k + 1 < a.size() else ""
		match flag:
			"--missions":
				_opts["missions"] = int(val)
				_opts["campaigns"] = int(val)
				_opts["weeks"] = 1
				k += 1
			"--campaigns", "--weeks", "--seed", "--start-level", "--start-ranks", "--start-gear", "--start-colones", "--trial":
				_opts[flag.trim_prefix("--")] = int(val)
				k += 1
			"--reserve":
				RESERVE = int(val)
				k += 1
			"--roster":
				SPARE_ROSTER = int(val)
				k += 1
			"--rotate":
				ROTATE_AFTER = int(val)
				k += 1
			"--route", "--difficulty", "--region", "--mission", "--length", "--tier", "--rows", "--checkpoints", "--from", "--stage", "--ghosts":
				_opts[flag.trim_prefix("--")] = val
				k += 1
			"--telemetry":
				# P5-01: write the game's telemetry log here (tools/telemetry_report.py reads it).
				var tel = root.get_node("Telemetry")
				tel.path = val
				tel.enabled = true
				# P6-51: a tool's log is never rotated (soak runs write for hours).
				tel.max_bytes = 1 << 40
				_telemetry_on = true
				k += 1
			"--quiet":
				# P6-51: only the one-line progress per campaign (tools/soak_campaigns.gd).
				_opts["quiet"] = true
			"--log":
				_opts["log"] = true
			"--real-ui":
				_opts["real-ui"] = true
			"--fast":
				pass  # always, unless --real-ui (P9-10e)
			"--clauses":
				_opts["clauses"] = _gs_clauses().map(func(c): return str(c["id"])) if val == "all" else Array(val.split(",", false))
				k += 1
			"--no-seasons":
				ModifiersScript.set_override([])  # P9-03: the same campaigns without the rotation
			"--set":
				_opts["set"].append(val)
				k += 1
			"--party":
				_opts["party"] = Array(val.split(",", false)).map(func(x): return str(x).strip_edges())
				k += 1
			_:
				push_warning("playtest_campaign: unknown option %s" % flag)
		k += 1


## P9-10e: --mission, --length, --tier and --region all.
func _setup_missions() -> void:
	_bot = BotMissionsScript.new(_gs)
	_bot.route = str(_opts["route"])
	if str(_opts["tier"]) != "":
		_opts["difficulty"] = _opts["tier"]
		if str(_opts["region"]) == "":
			_opts["region"] = "all"
	if str(_opts["region"]) == "all":
		_opts["region"] = ""
		_tour = RegionProgressScript.entries().filter(func(e): return not bool(e.get("final", false))).map(func(e): return str(e["path"]))
	if str(_opts["from"]) != "":
		_find_saves()
	if str(_opts["mission"]) == "":
		_opts["mission"] = MissionsScript.BOSS if int(_opts["missions"]) > 0 or str(_opts["from"]) != "" else "mix"
	if str(_opts["mission"]) == "all":
		var lengths: Array = MissionsScript.data()["lengths"].map(func(l): return str(l["id"])) if str(_opts["length"]) == "" else [str(_opts["length"])]
		_cells = [[MissionsScript.BOSS, ""]]
		for t in MissionsScript.offer_types():
			for l in lengths:
				_cells.append([t, l])
	elif str(_opts["length"]) == "":
		_opts["length"] = "media"
	if int(_opts["trial"]) >= 0 and _cells.is_empty():
		_cells = [[str(_opts["mission"]), str(_opts["length"])]]
	if not _cells.is_empty():
		_opts["trial"] = maxi(int(_opts["trial"]), 0)
		_opts["campaigns"] = maxi(int(_opts["missions"]), 1) * _cells.size()


func _gs_clauses() -> Array:
	return load("res://scripts/domain/clauses.gd").all()


func _new_campaign() -> void:
	if _bot == null:  # tools/sim_descent.gd skips _setup_missions
		_bot = BotMissionsScript.new(_gs)
		_bot.route = str(_opts["route"])
	_bot.new_campaign()
	_seen.clear()
	if not _tour.is_empty():
		_opts["region"] = _tour[_trial % _tour.size()]
		_trial += 1 if _cells.is_empty() else 0
	# P6-51: every campaign starts from a fresh GameState (region clears, story flags, the
	# diary, quirks and flags of the campaign before would otherwise carry over).
	_gs.dev_reset_campaign()
	_streak.clear()
	_gs.reset_party_from_catalog()
	_gs.reset_inventory_to_starter()
	_gs.colones = BalanceScript.int_of("hub.start_colones")
	_gs.reset_week_counters()
	_gs.week = 1
	_gs.graveyard = []
	_gs.active_event_id = ""
	_gs.event_flags = {}
	_gs.reliquias = 0
	_gs.fragmentos = 0
	_gs.building_levels = {}
	_gs.sign_clauses(_opts["clauses"])
	_gs.selected_difficulty_id = str(_opts["difficulty"])
	if not _opts["party"].is_empty():
		_gs.roster.clear()
		_gs.party.clear()
		for id in _opts["party"]:
			_add_forced_hero(str(id))
	if str(_opts["tier"]) != "" and _saves.is_empty():
		_tier_party()
	# --start-level and friends: a party as it would be on reaching that difficulty.
	if int(_opts["start-colones"]) >= 0:
		_gs.colones = int(_opts["start-colones"])
	var rs = load("res://scripts/domain/resolve_system.gd")
	# --start-ranks above the Casa Comunal's starting cap: Maestría de Oficio already bought.
	var mt: Dictionary = _gs.BuildingUpgradesScript.track_with_effect("casa_comunal", "rank_cap")
	var mlv: int = 0
	while mlv < _gs.BuildingUpgradesScript.max_level(mt) and _gs.BuildingUpgradesScript.value_at(mt, mlv) < int(_opts["start-ranks"]):
		mlv += 1
	if mlv > 0:
		_gs.building_levels = {"casa_comunal": {str(mt["id"]): mlv}}
	for h in _gs.party if str(_opts["tier"]) != "" else _gs.roster:
		h["resolve_level"] = clampi(int(_opts["start-level"]), 0, rs.MAX_LEVEL)
		h["resolve_xp"] = rs.xp_for_level(int(h["resolve_level"]))
		if int(_opts["start-ranks"]) > 1:
			for sid in h.get("skill_ids", []):
				h["skill_ranks"][str(sid)] = int(_opts["start-ranks"])
		for slot in EQUIP_SLOTS.slice(0, clampi(int(_opts["start-gear"]), 0, EQUIP_SLOTS.size())):
			var worn: Array = h.get("equipment", {}).values() if h.get("equipment") is Dictionary else []
			var best: String = ""
			for id in _gs.all_item_ids():
				var sid: String = str(id)
				if _gs.is_equipment(sid) and not _gs.is_cursed(sid) and not _gs.is_infernal(sid) and _gs.slots_for(sid).has(slot) and not worn.has(sid) and (best == "" or _gs.item_price(sid) > _gs.item_price(best)):
					best = sid
			if best != "" and _gs.add_item(best, 1) > 0:
				_gs.equip(h, best, slot)
		_gs.recompute_stats(h)
		h["hp"] = int(h["hp_max"])


## --checkpoints (P9-98): this week's start, the first time a party of the right level can go there and
## the first time LATE_WEEKS or more after.
func _checkpoint(region: String, tier: String) -> void:
	var key: String = tier + "__" + region
	if not _seen.has(key):
		_seen[key] = int(_gs.week)
	var since: int = int(_gs.week) - int(_seen[key])
	if since != 0 and (since < LATE_WEEKS or _seen.has(key + "__late")):
		return
	if since != 0:
		_seen[key + "__late"] = true
	DirAccess.make_dir_recursive_absolute(str(_opts["checkpoints"]))
	var f := FileAccess.open("%s/%s__%s__s%dc%d.json" % [_opts["checkpoints"], key, "first" if since == 0 else "late", int(_opts["seed"]), _campaign_no], FileAccess.WRITE)
	f.store_string(JSON.stringify(_week_start))
	f.close()


## --from: the saves of --tier in the order of --region (or the five regular regions).
func _find_saves() -> void:
	var files: Array = Array(DirAccess.get_files_at(str(_opts["from"])))
	files.sort()
	var paths: Array = _tour if not _tour.is_empty() else [str(_opts["region"])]
	for p in paths:
		var pre: String = "%s__%s__%s__" % [_opts["tier"], RegionProgressScript.entry_by_path(p).get("id", "?"), _opts["stage"]]
		var own: Array = files.filter(func(f): return str(f).begins_with(pre))
		for f in own.slice(0, int(_opts["missions"]) if int(_opts["missions"]) > 0 else own.size()):
			_saves.append([p, str(_opts["from"]).path_join(f)])
	_tour = []
	_opts["campaigns"] = _saves.size()
	_opts["weeks"] = 1


func _load_checkpoint(path: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_gs.apply_save_data(d["save"])
	_gs.selected_mission_region_path = str(_opts["region"])
	for u in d["streak"]:
		_streak[int(u)] = int(d["streak"][u])


## --tier: the party of someone who has just reached that difficulty in this region.
func _tier_party() -> void:
	var lvl: int = int(_gs.selected_expedition(str(_opts["tier"]), str(_opts["region"]) if str(_opts["region"]) != "" else _gs.selected_mission_region_path).get("min_level", 0))
	var rank: int = 1
	while rank < mini(TIER_MAX_RANK, SkillRanksScript.max_rank()) and SkillRanksScript.min_resolve_for(rank + 1) <= lvl:
		rank += 1
	var given: PackedStringArray = OS.get_cmdline_user_args()
	for kv in [["start-level", lvl], ["start-ranks", rank], ["start-gear", 2 if lvl >= TIER_GEAR_FROM else 0]]:
		if not given.has("--" + str(kv[0])):
			_opts[kv[0]] = kv[1]


## --party: a fresh hero of that class joins the roster (no recruit pool involved).
func _add_forced_hero(hero_id: String) -> Dictionary:
	var h: Dictionary = _gs._instantiate_hero(_gs.get_hero_template(hero_id))
	h["uid"] = _gs._take_uid()
	_gs.roster.append(h)
	return h


# --- One week: hub, expedition, back ----------------------------------------------------

func _play_week() -> Dictionary:
	var row: Dictionary = {"week": _gs.week, "colones_start": _gs.colones, "event": str(_gs.active_event().get("name", "—")),
		"hunger": 0, "unfed": 0, "disarmed": 0, "careful": 0, "trap_hits": 0, "curios": 0, "camped": false,
		"items_used": 0, "fled": false}
	if str(_opts["checkpoints"]) != "":
		_week_start = {"save": _gs.to_save_dict(), "streak": _streak.duplicate()}
	_hub(row)
	var lvl: Array = _gs.party.map(func(h): return int(h.get("resolve_level", 0)))
	row["party"] = "/".join(PackedStringArray(_gs.party.map(func(h): return _short(str(h.get("class_name", "?"))))))
	row["levels"] = "/".join(PackedStringArray(lvl.map(func(x): return str(x)))) + ", " + str(row.get("region", "?")) + " " + str(_gs.selected_difficulty_id)
	row["difficulty"] = str(_gs.selected_difficulty_id)
	# What else is in play this week (P9-98): the season, paths taken and bonds inside the party.
	var uids: Array = _gs.party.map(func(h): return int(h.get("uid", -1)))
	row["season"] = str(_gs.active_modifier().get("id", ""))
	row["paths"] = _gs.party.filter(func(h): return str(h.get("spec", "")) != "").size()
	row["bonds"] = _gs.bonds.keys().filter(func(k): return Array(str(k).split(":")).all(func(u): return uids.has(int(u)))).size()
	row["combos"] = 0
	await _expedition(row)
	# P7-07 rotation: who went out this week, in a row.
	var went: Array = _gs.party.map(func(h): return int(h.get("uid", -1)))
	for h in _gs.roster:
		var u: int = int(h.get("uid", -1))
		_streak[u] = int(_streak.get(u, 0)) + 1 if went.has(u) else 0
	# What main.gd does when the party is back.
	_gs.last_expedition_summary = {}
	_gs.end_of_expedition_week()
	_gs.draw_town_event()
	row["colones_end"] = _gs.colones
	row["reliquias_end"] = _gs.reliquias
	row["fragmentos_end"] = _gs.fragmentos
	var up_lv: int = 0
	for b in _gs.building_levels.values():
		for lv in b.values():
			up_lv += int(lv)
	row["upgrade_levels"] = up_lv
	row["building_levels"] = _gs.building_levels.duplicate(true)
	return row


func _hub(row: Dictionary) -> void:
	var c0: int = _gs.colones
	for k in SINKS:
		row[k] = 0
	# Hire to 4 living heroes; spares when rich.
	var hired: int = 0
	if not _opts["party"].is_empty():
		# Forced class mix: replace the fallen with the same class, hire nobody else.
		for id in _opts["party"]:
			var want: int = _opts["party"].count(id)
			while _living_roster().filter(func(h): return str(h.get("hero_id", "")) == str(id)).size() < want:
				var cost: int = int(_gs.get_hero_template(str(id)).get("hire_cost", 0))
				if _gs.colones < cost:
					break
				_gs.colones -= cost
				_add_forced_hero(str(id))
				hired += 1
	else:
		while _living_roster().size() < SPARE_ROSTER:
			var idx: int = _pick_recruit()
			if idx < 0:
				break
			var msg: String = _gs.hire_recruit(idx)
			if not msg.contains("se une"):
				break
			hired += 1
	row["hired"] = hired
	row["hires"] = c0 - _gs.colones
	# Stress relief before picking the party (P3-03 after the 2026-11-17 merge; the group misa
	# is gone): heroes at REST_AT or with a Quebranto spend the week at the Iglesia/Cantina,
	# most stressed first, as long as 4 others can still go out (recruits are free: hire one
	# when needed). The rest of the week's bookings are made after the party is picked.
	# Relief booked here counts as Iglesia spending, not hires (it was reported as hires).
	var early_relief: int = 0
	if _opts["party"].is_empty():
		var c_rel: int = _gs.colones
		var frayed: Array = _living_roster().filter(func(h): return not _gs.hero_busy(h) \
			and (int(h.get("stress", 0)) >= REST_AT or str(h.get("affliction_id", "")) != ""))
		frayed.sort_custom(func(a, b): return int(a.get("stress", 0)) > int(b.get("stress", 0)))
		for h in frayed:
			if _living_roster().filter(func(x): return not _gs.hero_busy(x)).size() <= 4:
				var idx: int = _pick_recruit()
				var c_hire: int = _gs.colones
				if idx < 0 or not _gs.hire_recruit(idx).contains("se une"):
					break
				c_rel -= c_hire - _gs.colones  # a priced hire (event veteran) is not relief
				hired += 1
			if _book_relief(h) == "":
				break
		early_relief = c_rel - _gs.colones
		# Broke (P5-06): heroes at the bot's retreat stress who got no Iglesia/Cantina week would
		# only make the party retreat from the first fight, week after week, with no loot. They
		# stay home and rest (free idle relief); free recruits fill the party.
		while _calm_heroes().size() < 4:
			var idx: int = _pick_recruit()
			if idx < 0 or _gs.hire_cost(_gs.recruit_pool[idx]) > 0 or not _gs.hire_recruit(idx).contains("se une"):
				break
			hired += 1
		row["hired"] = hired
	# Difficulty and party together: for each difficulty, the best party of 4 the roster can
	# send (heroes of that range first, the most seasoned, at most one dedicated healer; then
	# under-leveled ones, the highest level first; heroes above the range refuse). On the
	# easiest difficulty a missing place can be filled by hiring. The bot takes the fullest
	# party, then the one with the fewest missing levels (a hire counts as 2), then the easier
	# expedition. So a lone veteran doesn't drag fresh recruits into an expedition above them,
	# and the bot never leaves with three heroes when it can send four.
	var diffs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/progression.json"))["difficulties"]
	# Heroes away at the Iglesia/Cantina/Clínica this week can't go out (P3-03, P3-19).
	var pool: Array = _living_roster().filter(func(h): return not _gs.hero_busy(h))
	if _opts["party"].is_empty() and _calm_heroes().size() >= 4:
		pool = _calm_heroes()
	# A core team: the most seasoned heroes go, unless they are badly stressed (REST_AT); then
	# the calmer ones first. Spares are free, but ranks bought for six heroes are thinner.
	pool.sort_custom(func(a, b):
		var ra: bool = int(a.get("stress", 0)) >= REST_AT or _tired(a)
		var rb: bool = int(b.get("stress", 0)) >= REST_AT or _tired(b)
		if ra != rb:
			return rb
		if int(a.get("resolve_level", 0)) != int(b.get("resolve_level", 0)):
			return int(a.get("resolve_level", 0)) > int(b.get("resolve_level", 0))
		return int(a.get("stress", 0)) < int(b.get("stress", 0)))
	var chosen: Array = []
	# P6-51: region and difficulty together (campaign order, the unlocked regions): the
	# fullest party, then the fewest missing levels, then what the expedition does for the
	# campaign (_goal: the Portón's next act, a missing portal component, a region not cleared
	# yet), then the easier expedition. Heroes move up because they refuse what is below them.
	var options: Array = []
	for path in _region_paths():
		for d in diffs:
			if str(_opts["tier"]) == "" or str(d["id"]) == str(_opts["tier"]):
				options.append([path, str(d["id"]), {}])
	# P9-10e: and the week's encargos.
	if str(_opts["mission"]) == "mix":
		for o in _gs.mission_offers:
			if _region_paths().has(_gs.region_path_of(str(o["region"]))):
				for d in diffs:
					options.append([_gs.region_path_of(str(o["region"])), str(d["id"]), o])
	if _opts["party"].is_empty():
		var best: Dictionary = {}
		for o in options:
			var plan: Dictionary = _plan_party(pool, _gs.selected_expedition(o[1], o[0]))
			plan["path"] = o[0]
			if str(_opts["checkpoints"]) != "" and int(plan["size"]) >= 4 and int(plan["cost"]) == 0:
				_checkpoint(str(RegionProgressScript.entry_by_path(o[0]).get("id", "?")), o[1])
			plan["offer"] = o[2]
			plan["goal"] = _goal(o[0], o[1])
			plan["danger"] = _danger(plan["expedition"])
			plan["key"] = _bot.key(o[2], o[0], plan["expedition"], int(plan["goal"]), plan["party"], float(plan["danger"])) if str(_opts["mission"]) == "mix" \
				else [int(plan["goal"]), float(plan["danger"])]
			if best.is_empty() or _plan_key(plan) < _plan_key(best):
				best = plan
		_gs.select_mission(str(best["offer"].get("id", "")), str(best["path"]))
		_gs.selected_difficulty_id = str(best["expedition"].get("id", _opts["difficulty"]))
		chosen = best["party"]
		for _k in int(best["hires"]):
			var idx: int = _pick_recruit()
			if idx < 0 or not _gs.hire_recruit(idx).contains("se une"):
				break
			hired += 1
			chosen.append(_gs.roster[-1])
		row["hired"] = hired
		row["hires"] = c0 - _gs.colones - early_relief
		chosen.sort_custom(func(a, b): return _pref_rank(a) < _pref_rank(b))
		_gs.party = chosen
	else:
		chosen = pool.slice(0, 4)
		chosen.sort_custom(func(a, b): return _pref_rank(a) < _pref_rank(b))
		_gs.party = chosen
		# Forced class mix: the expedition nobody refuses with the fewest missing levels, then
		# the campaign goal and the easier one (doc 01 §6).
		var best_key: Array = []
		for o in options:
			if not _gs.party_refusals(o[1], o[0]).is_empty():
				continue
			var ex: Dictionary = _gs.selected_expedition(o[1], o[0])
			var short: int = 0
			for h in chosen:
				short += maxi(int(ex.get("min_level", 0)) - int(h.get("resolve_level", 0)), 0)
			var key: Array = [short] + (_bot.key(o[2], o[0], ex, _goal(o[0], o[1]), chosen, _danger(ex)) if str(_opts["mission"]) == "mix" else [_goal(o[0], o[1]), _danger(ex)])
			if best_key.is_empty() or key < best_key:
				best_key = key
				_gs.select_mission(str(o[2].get("id", "")), str(o[0]))
				_gs.selected_difficulty_id = o[1]
	if str(_opts["mission"]) != "mix":
		_bot.force(str(_opts["mission"]), str(_opts["length"]), _gs.selected_mission_region_path, str(RegionProgressScript.entry_by_path(_gs.selected_mission_region_path).get("id", "")))
	row["mission"] = str(_gs.selected_offer().get("type", MissionsScript.BOSS))
	row["length"] = str(_gs.selected_offer().get("length", ""))
	row["region"] = RegionProgressScript.entry_by_path(_gs.selected_mission_region_path).get("id", "?")
	row["goal"] = _goal(_gs.selected_mission_region_path, _gs.selected_difficulty_id)
	# P6-51: the 4 skills each hero brings (free in town); learning comes with the ranks below.
	# P9-31: and the path of anyone seasoned enough (free, for good).
	for h in _living_roster():
		if _gs.SpecializationsScript.can_choose(h) and _gs.choose_spec(h, SimPolicyScript.best_path(_gs, h, _living_roster())).contains("camino:"):
			_paths_taken += 1
		_set_loadout(h)
	var mark: int = _gs.colones
	for h in chosen:
		var cost: int = _gs.heal_cost(h)
		if cost > 0 and _gs.colones - cost >= RESERVE:
			_gs.heal_hero(h)
	row["ebais"] = mark - _gs.colones
	var avg_stress: float = 0.0
	for h in chosen:
		avg_stress += int(h.get("stress", 0))
	avg_stress /= maxf(chosen.size(), 1.0)
	row["stress_start"] = avg_stress
	mark = _gs.colones
	# Iglesia Vieja / Cantina (P3-03; the group misa is gone, owner 2026-11-16): heroes left
	# at home with stress ≥ IGLESIA_AT or a Quebranto take the cheapest activity with a free
	# slot, keeping RESERVE (they skip this expedition anyway).
	for h in _living_roster():
		if chosen.has(h) or _gs.hero_busy(h) or (int(h.get("stress", 0)) < IGLESIA_AT and str(h.get("affliction_id", "")) == ""):
			continue
		_book_relief(h)
	row["iglesia"] = mark - _gs.colones + early_relief
	mark = _gs.colones
	# The kit that fits the plan (P5-02e): every room, or straight to the boss.
	var kit: String = "full" if str(_opts["route"]) == "full" else "short"
	# P6-51: room in the alforja for it (loot piles up over a long campaign; a full alforja
	# meant no provisions from week ~13 on).
	row["sold"] = _clear_alforja(kit)
	if not _gs.missing_provisions("", kit).is_empty():
		_gs.buy_missing_provisions("", kit)
	row["provisions"] = mark - _gs.colones
	mark = _gs.colones
	for id in HEAL_ITEMS:
		_stock(id, int(HEAL_ITEMS[id]))
	row["heal_items"] = mark - _gs.colones
	# One café per hero who leaves tense (the bot drinks it between rooms at ≥ 50 stress).
	mark = _gs.colones
	_stock(STRESS_ITEM, chosen.filter(func(h): return int(h.get("stress", 0)) >= STRESS_ITEM_AT).size())
	row["stress_items"] = mark - _gs.colones
	# Power upgrades before ranks (P3-16): Maestría de Oficio when a hero going out is held
	# back by the rank cap, then Plan de Formación (it pays for itself on the ranks).
	var up_mark: int = _gs.colones
	row["upgrades_n"] = 0
	for u in [["casa_comunal", "maestria_oficio"], ["casa_comunal", "plan_formacion"]]:
		if u[1] == "maestria_oficio" and not chosen.any(func(h): return _capped(h)):
			continue
		var pc: Dictionary = _gs.BuildingUpgradesScript.next_cost(_gs.building_levels, u[0], u[1])
		if not pc.is_empty() and _gs.upgrade_block_reason(u[0], u[1]) == "" and _gs.colones - int(pc["colones"]) >= RESERVE:
			_gs.buy_upgrade(u[0], u[1])
			row["upgrades_n"] += 1
	var power_up: int = up_mark - _gs.colones
	# P6-51: Reliquias have no other use, and ranks and gear would otherwise take every colón
	# first (P6-50 report: 16–27 Reliquias idle in week 32). With RELIQUIAS_IDLE or more in
	# hand, upgrades get up to UPGRADE_SHARE of what is above RESERVE before ranks and gear.
	var early_up: int = 0
	if _gs.reliquias >= RELIQUIAS_IDLE:
		up_mark = _gs.colones
		_buy_upgrades(chosen, row, int((_gs.colones - RESERVE) * UPGRADE_SHARE))
		early_up = up_mark - _gs.colones
	# Upgrades, cheapest first: the next Casa Comunal rank of any skill, or one piece of
	# equipment per hero a week (the dearest the bot can afford for the first empty slot).
	row["gear"] = 0
	row["gear_n"] = 0
	row["ranks"] = 0
	row["ranks_n"] = 0
	var geared: Array = []
	var learned: Array = []
	row["learned_n"] = 0
	while true:
		var rank_h: Dictionary = {}
		var rank_s: String = ""
		var rank_c: int = 0
		for h in chosen:
			for sid in h.get("skill_ids", []):
				if _gs.skill_rank_block_reason(h, str(sid)) == "":
					var c: int = _gs.skill_rank_cost(h, str(sid))
					if _gs.colones - c >= RESERVE and (rank_s == "" or c < rank_c):
						rank_h = h
						rank_s = str(sid)
						rank_c = c
		var gear_h: Dictionary = {}
		var gear_id: String = ""
		var gear_slot: String = ""
		for h in chosen:
			if geared.has(h):
				continue
			var pick: Array = _gear_for(h)
			if not pick.is_empty() and (gear_id == "" or _gs.item_price(pick[0]) < _gs.item_price(gear_id)):
				gear_h = h
				gear_id = pick[0]
				gear_slot = pick[1]
		# P6-51: a class skill to learn at the Casa Comunal (one per hero a week), when it
		# would go into the 4 the hero brings.
		var learn_h: Dictionary = {}
		var learn_s: String = ""
		var learn_c: int = 0
		for h in chosen:
			if learned.has(h):
				continue
			var lp: Array = _skill_to_learn(h)
			if not lp.is_empty() and _gs.colones - int(lp[1]) >= RESERVE and (learn_s == "" or int(lp[1]) < learn_c):
				learn_h = h
				learn_s = str(lp[0])
				learn_c = int(lp[1])
		if rank_s == "" and gear_id == "" and learn_s == "":
			break
		mark = _gs.colones
		if learn_s != "" and (rank_s == "" or learn_c < rank_c) and (gear_id == "" or learn_c < _gs.item_price(gear_id)):
			learned.append(learn_h)
			if not _gs.learn_skill(learn_h, learn_s).begins_with("En la Casa Comunal"):
				continue
			row["learned_n"] += 1
			row["ranks"] += mark - _gs.colones
			_set_loadout(learn_h)
		elif gear_id == "" or (rank_s != "" and rank_c <= _gs.item_price(gear_id)):
			_gs.buy_skill_rank(rank_h, rank_s)
			if _gs.colones == mark:
				break
			row["ranks_n"] += 1
			row["ranks"] += mark - _gs.colones
		else:
			geared.append(gear_h)
			_gs.buy_item(gear_id)
			if _gs.colones == mark:
				continue
			if _gs.equip(gear_h, gear_id, gear_slot) != "":
				_gs.sell_item(gear_id)
				continue
			row["gear_n"] += 1
			row["gear"] += mark - _gs.colones
	# Taller weapon / armor ranks (P3-05d), with what skill ranks and gear left: weapon first,
	# keeping RESERVE; counted as gear spending.
	for kind in ["weapon", "armor"]:
		for h in chosen:
			if str(h.get("equipment", {}).get(kind, "")) == "":
				continue
			var gc: int = _gs.gear_rank_cost(h, kind)
			if _gs.gear_rank_block_reason(h, kind) == "" and _gs.colones - gc >= RESERVE:
				_gs.buy_gear_rank(h, kind)
				row["gear_n"] += 1
				row["gear"] += gc
	# P6-50 late gear: swap a worn piece for an infernal one on this week's stock when the
	# Fragmentos and colones are there (only for a dearer piece), and sell the old one.
	row["late_gear_n"] = 0
	for h in chosen:
		var eq_h: Dictionary = h.get("equipment", {}) if h.get("equipment") is Dictionary else {}
		for id in (_gs.taller_stock + _gs.feria_stock):
			var sid: String = str(id)
			if not _gs.is_infernal(sid) or _gs.buy_block_reason(sid) != "" or _gs.fragmentos < _gs.item_fragmentos(sid) \
					or _gs.colones - _gs.item_price(sid) < RESERVE:
				continue
			var slot: String = ""
			for sl in _gs.slots_for(sid):
				var worn: String = str(eq_h.get(sl, ""))
				if worn == "" or (not _gs.is_infernal(worn) and int(_gs.get_item(worn).get("price", 0)) < int(_gs.get_item(sid).get("price", 0))):
					slot = sl
					break
			if slot == "":
				continue
			mark = _gs.colones
			if not _gs.buy_item(sid).begins_with("Compraste"):
				continue
			var old: String = str(eq_h.get(slot, ""))
			if _gs.equip(h, sid, slot) != "":
				_gs.sell_item(sid)
			elif old != "":
				_gs.sell_item(old)
			row["late_gear_n"] += 1
			row["gear_n"] += 1
			row["gear"] += mark - _gs.colones
			break
	# P7-07: upgrade a worn weapon or armor when this week's stock has one at least
	# GEAR_UPGRADE_RATIO dearer (not infernal, cursed or elemental), keeping RESERVE, and sell
	# the old piece. Before, the bot kept the first weapon it bought for the whole campaign, so
	# its level-6 parties met Campeón in starting gear (Sótanos Campeón 0 of 7; the chain sim
	# with level 6, rank 3: 8% in no gear, 66% in the Taller's best).
	for h in chosen:
		var eq_u: Dictionary = h.get("equipment", {}) if h.get("equipment") is Dictionary else {}
		for slot in ["weapon", "armor"]:
			var worn: String = str(eq_u.get(slot, ""))
			if worn == "" or _gs.is_infernal(worn):
				continue
			var best: String = ""
			for id in _gs.all_item_ids():
				var sid: String = str(id)
				if not _gs.is_equipment(sid) or not _gs.slots_for(sid).has(slot) or _gs.is_cursed(sid) or _gs.is_infernal(sid) \
						or str(_gs.get_item(sid).get("element", "")) != "" or _gs.item_count(sid) > 0 or _gs.buy_block_reason(sid) != "" \
						or _gs.colones - _gs.item_price(sid) < RESERVE:
					continue
				if _gs.item_price(sid) >= _gs.item_price(worn) * GEAR_UPGRADE_RATIO and (best == "" or _gs.item_price(sid) > _gs.item_price(best)):
					best = sid
			if best == "":
				continue
			mark = _gs.colones
			if not _gs.buy_item(best).begins_with("Compraste"):
				continue
			if _gs.equip(h, best, slot) != "":
				_gs.sell_item(best)
				continue
			_gs.sell_item(worn)
			row["gear_n"] += 1
			row["gear"] += mark - _gs.colones
	# Building upgrades (P3-16), with what ranks and gear left: with Reliquias in hand, in
	# UPGRADE_ORDER, keeping RESERVE (power first, as a careful player would).
	mark = _gs.colones
	_buy_upgrades(chosen, row, 1 << 30)
	row["upgrades"] = mark - _gs.colones + power_up + early_up
	# Guardabosques (P3-13): one new class camp skill per hero a week while it keeps RESERVE,
	# a watch skill (prevent_ambush) first.
	row["camp_learned"] = 0
	for h in chosen:
		var unknown: Array = CampingSystemScript.class_pool(h).filter(func(sk): return not CampingSystemScript.knows(h, str(sk["id"])))
		unknown.sort_custom(func(x, y): return bool(x.get("prevent_ambush", false)) and not bool(y.get("prevent_ambush", false)))
		if not unknown.is_empty() and _gs.colones - _gs.camp_price("learn") >= RESERVE:
			if _gs.camp_learn_block_reason(h, str(unknown[0]["id"])) == "":
				_gs.learn_camp_skill(h, str(unknown[0]["id"]))
				row["camp_learned"] += 1
	row["hub_spent"] = c0 - _gs.colones


## P6-51: the regions the bot may go to this week, in campaign order (--region forces one).
func _region_paths() -> Array:
	if str(_opts["region"]) != "":
		return [str(_opts["region"])]
	var out: Array = []
	for r in _gs.region_rows():
		if bool(r["unlocked"]):
			out.append(str(r["path"]))
	return out


## P6-51: what an expedition does for the campaign, lower first: 0 the Portón's next act,
## 1 a portal component still missing (P6-41: a Veterano or harder boss), 2 a region not
## cleared yet, 3 nothing new (farming pay and XP).
func _goal(path: String, diff_id: String) -> int:
	var e: Dictionary = RegionProgressScript.entry_by_path(path)
	var id: String = str(e.get("id", ""))
	if bool(e.get("final", false)):
		return 0
	var diff_ids: Array = ResolveSystemScript.difficulties().map(func(d): return str(d.get("id", "")))
	for c in StoryScript.components_for_clear(id, diff_id, diff_ids):
		if not bool(_gs.story_flags.get(StoryScript.component_flag(str(c.get("id", ""))), false)):
			return 1
	return 3 if RegionProgressScript.is_cleared(_gs.regions_cleared, id) else 2


## How hard an expedition's enemies are (PV × damage multipliers): the careful tie-break.
func _danger(expedition: Dictionary) -> float:
	return float(expedition.get("enemy_hp", 1.0)) * float(expedition.get("enemy_dmg", 1.0))


## Sort key of a _plan_party result (lower is better).
func _plan_key(plan: Dictionary) -> Array:
	return [-int(plan["size"]), int(plan["cost"]), 0 if bool(plan["healer"]) else 1, int(plan["tired"])] + plan["key"]


# --- Skills: learning and the 4 brought (P6-51, P3-17) -------------------------------------

## A skill's worth to this hero, at rank 1 plus a little per rank bought (so ranks already
## paid for keep a skill in, but a better skill learned later still wins).
func _skill_value(h: Dictionary, sid: String) -> float:
	var v: float = SimPolicyScript.loadout_value(_gs.base_skill(h, sid), _gs.hero_template(h))
	return v + 0.3 * float(SkillRanksScript.rank(h, sid) - 1)


## The 3 skills (besides the basic attack) the hero should bring: the best by _skill_value,
## a healer class always bringing its best ally heal.
func _best_loadout(h: Dictionary) -> Array:
	var ids: Array = h.get("skill_ids", [])
	if ids.is_empty():
		return []
	var basic: String = str(ids[0])
	var cands: Array = SkillLoadoutScript.known(h).filter(func(sid): return str(sid) != basic)
	cands.sort_custom(func(a, b): return _skill_value(h, str(a)) > _skill_value(h, str(b)))
	var want: Array = cands.slice(0, SkillLoadoutScript.LOADOUT_SIZE - 1)
	var heals: Array = cands.filter(func(sid): return _is_ally_heal(str(sid)))
	if not heals.is_empty() and not want.any(func(sid): return _is_ally_heal(str(sid))) and want.size() >= 3:
		want[-1] = heals[0]
	return want


func _is_ally_heal(sid: String) -> bool:
	var sk: Dictionary = _gs.get_skill(sid)
	return int(sk.get("heal_min", 0)) > 0 and str(sk.get("target", "")) in ["ally", "party"]


## Swaps the hero's benched skills in for the ones _best_loadout leaves out (free, in town).
## Returns how many swaps were made.
func _set_loadout(h: Dictionary) -> int:
	var want: Array = _best_loadout(h)
	var n: int = 0
	for sid in want:
		var ids: Array = h["skill_ids"]
		if ids.has(sid):
			continue
		for slot in range(1, ids.size()):
			if not want.has(str(ids[slot])) and _gs.set_skill_slot(h, slot, str(sid)).contains(" lleva "):
				n += 1
				_swaps += 1
				break
	return n


## [skill id, price] of the class skill worth learning for this hero this week: the best one
## not known yet, if it beats the weakest of the 3 brought. [] if none.
func _skill_to_learn(h: Dictionary) -> Array:
	var tmpl: Dictionary = _gs.hero_template(h)
	var ids: Array = h.get("skill_ids", [])
	var worst: float = INF
	for k in range(1, ids.size()):
		worst = minf(worst, SimPolicyScript.loadout_value(_gs.base_skill(h, str(ids[k])), tmpl))
	var best: String = ""
	var best_v: float = worst
	for sid in SkillLoadoutScript.learnable(h, tmpl):
		var v: float = SimPolicyScript.loadout_value(_gs.base_skill(h, str(sid)), tmpl)
		if v > best_v:
			best_v = v
			best = str(sid)
	if best == "" or _gs.skill_learn_block_reason(h, best) != "":
		return []
	return [best, _gs.skill_learn_cost(h)]


## Buys building upgrades in UPGRADE_ORDER (the Fragua Infernal first with FRAGUA_AT
## Fragmentos idle), the first it can afford each time, keeping RESERVE and spending at most
## `budget` colones in all. Returns the levels bought.
func _buy_upgrades(chosen: Array, row: Dictionary, budget: int) -> int:
	var spent: int = 0
	var n: int = 0
	var bought_up: bool = true
	while bought_up:
		bought_up = false
		var order: Array = UPGRADE_ORDER.duplicate()
		if _gs.fragmentos >= FRAGUA_AT:
			order.push_front(["taller", "fragua_infernal"])
		else:
			order.push_back(["taller", "fragua_infernal"])
		for u in order:
			if u[1] == "maestria_oficio" and not chosen.any(func(h): return _capped(h)):
				continue
			var cost: Dictionary = _gs.BuildingUpgradesScript.next_cost(_gs.building_levels, u[0], u[1])
			if cost.is_empty() or _gs.upgrade_block_reason(u[0], u[1]) != "" or _gs.colones - int(cost["colones"]) < RESERVE \
					or spent + int(cost["colones"]) > budget:
				continue
			var before: int = _gs.colones
			_gs.buy_upgrade(u[0], u[1])
			if _gs.colones == before:
				continue
			spent += before - _gs.colones
			row["upgrades_n"] += 1
			n += 1
			bought_up = true
			break
	return n


## P6-51: sells the loot the bot never uses so the week's shopping fits: every piece of
## equipment in the alforja (the bot buys what it wears), then, while fewer than
## ALFORJA_FREE slots are free, the consumables outside the kit, the healing / stress items
## and the candles (most stacks first). Returns the colones it brought.
func _clear_alforja(kit: String) -> int:
	var c0: int = _gs.colones
	var keep: Array = HEAL_ITEMS.keys() + [STRESS_ITEM, "gallo_pinto", "candela_sebo", "caja_de_fosforos"]
	for m in _gs.missing_provisions("", kit):
		keep.append(str(m["id"]))
	var kits = ExpeditionLoaderScript.load_region(_gs.selected_mission_region_path).get("provisions", {})
	if kits is Dictionary and kits.get(kit, null) is Dictionary:
		keep.append_array(kits[kit].keys())
	for slot in _gs.inventory.duplicate():
		var id: String = str(slot["id"])
		if _gs.is_equipment(id):
			while _gs.item_count(id) > 0 and _gs.sell_item(id).begins_with("Vendiste"):
				pass
	var sellable: Array = []
	for slot in _gs.inventory:
		if not keep.has(str(slot["id"])) and not sellable.has(str(slot["id"])):
			sellable.append(str(slot["id"]))
	sellable.sort_custom(func(a, b): return _gs.item_count(a) > _gs.item_count(b))
	for id in sellable:
		if _gs.inventory_slots() - _gs.inventory.size() >= ALFORJA_FREE:
			break
		while _gs.item_count(id) > 0 and _gs.sell_item(id).begins_with("Vendiste"):
			pass
	return _gs.colones - c0


## True when one of the hero's skills is at the Casa Comunal cap and their resolve allows the next rank.
func _capped(h: Dictionary) -> bool:
	var cap: int = _gs.skill_rank_cap()
	for sid in h.get("skill_ids", []):
		var r: int = SkillRanksScript.rank(h, str(sid))
		if r >= cap and r < SkillRanksScript.max_rank() and int(h.get("resolve_level", 0)) >= SkillRanksScript.min_resolve_for(r + 1):
			return true
	return false


## Buys `id` until the alforja holds `want` of it (keeping RESERVE).
func _stock(id: String, want: int) -> void:
	while _gs.item_count(id) < want and _gs.colones - _gs.item_price(id) >= RESERVE:
		var had: int = _gs.item_count(id)
		_gs.buy_item(id)
		if _gs.item_count(id) == had:
			break


## [item id, slot]: the dearest piece of equipment the bot can afford for the hero's first
## empty slot (weapon, armor, then accessories; never the same accessory twice). [] if none.
func _gear_for(h: Dictionary) -> Array:
	var eq: Dictionary = h.get("equipment", {}) if h.get("equipment") is Dictionary else {}
	for slot in EQUIP_SLOTS:
		if str(eq.get(slot, "")) != "":
			continue
		var best: String = ""
		for id in _gs.all_item_ids():
			var sid: String = str(id)
			if not _gs.is_equipment(sid) or not _gs.slots_for(sid).has(slot) or eq.values().has(sid) or _gs.is_cursed(sid):
				continue
			if _gs.item_count(sid) > 0 or _gs.buy_block_reason(sid) != "" or _gs.colones - _gs.item_price(sid) < RESERVE \
					or _gs.fragmentos < _gs.item_fragmentos(sid):
				continue
			if best == "" or _gs.item_price(sid) > _gs.item_price(best):
				best = sid
		return [best, slot] if best != "" else []
	return []


## The best party of up to 4 for this expedition from `pool` (sorted, best pick first):
## {expedition, party, size, hires, cost}. `hires` = recruits to take on to reach 4 (only on
## an expedition that accepts level 0, and only as many as the colones and the beds allow);
## `size` counts them. `cost` = levels the under-leveled heroes are short, plus 2 per hire.
func _plan_party(pool: Array, expedition: Dictionary) -> Dictionary:
	var party: Array = []
	var has_healer: bool = false
	for h in pool:
		if party.size() >= 4:
			break
		if not _in_range(h, expedition):
			continue
		if _is_healer(h):
			if has_healer:
				continue
			has_healer = true
		party.append(h)
	var hires: int = 0
	if party.size() < 4 and int(expedition.get("min_level", 0)) <= 0:
		var prices: Array = _gs.recruit_pool.map(func(r): return _gs.hire_cost(r))
		prices.sort()
		var left: int = _gs.colones
		var beds: int = _gs.roster_cap() - _gs.roster.size()
		for c in prices:
			if party.size() + hires >= 4 or hires >= beds or int(c) > left:
				break
			left -= int(c)
			hires += 1
	var short: int = 0
	if party.size() + hires < 4:
		# A second healer or an under-leveled hero is better than an empty place.
		var rest: Array = pool.filter(func(h): return not party.has(h) and int(h.get("resolve_level", 0)) <= int(expedition.get("max_level", 6)))
		rest.sort_custom(func(a, b): return int(a.get("resolve_level", 0)) > int(b.get("resolve_level", 0)))
		for h in rest:
			if party.size() + hires >= 4:
				break
			party.append(h)
			short += maxi(int(expedition.get("min_level", 0)) - int(h.get("resolve_level", 0)), 0)
	# P7-07: heroes who should rest (ROTATE_AFTER expeditions in a row, or REST_AT stress); a
	# plan with fewer of them wins over the campaign goal (a rested team takes the easier run
	# rather than the core going again because only it can do the Veterano boss), never over
	# missing levels or hires.
	var tired: int = party.filter(func(h): return _tired(h) or int(h.get("stress", 0)) >= REST_AT).size()
	# P7-07: a party with a dedicated healer goes before one without (Veterano parties with
	# none cleared 3 of 11 in a soak, with one 23 of 27), never over missing levels or hires.
	var healer: bool = party.any(func(h): return _is_healer(h))
	return {"expedition": expedition, "party": party, "size": party.size() + hires, "hires": hires, "cost": short + 2 * hires, "tired": tired, "healer": healer}


## The hero's level is inside the expedition's range (neither refuses nor is under-leveled).
func _in_range(h: Dictionary, expedition: Dictionary) -> bool:
	var lvl: int = int(h.get("resolve_level", 0))
	return lvl >= int(expedition.get("min_level", 0)) and lvl <= int(expedition.get("max_level", 6))


## A dedicated healer: the class has a heal skill and never stands in position 1.
func _is_healer(h: Dictionary) -> bool:
	if _pref_rank(h) <= 1:
		return false
	for sid in h.get("skill_ids", []):
		if str(_gs.get_skill(str(sid)).get("kind", "")) == "heal":
			return true
	return false


## The cheapest recruit the bot can pay for; a healer while the roster lacks one per 4 heroes, else not (P6-52).
## Books the cheapest Iglesia/Cantina activity with a free slot for `h`, keeping RESERVE.
## Returns the activity id, or "" if none could be booked.
## Heroes free this week whose stress is under the bot's retreat line (sim_policy RETREAT_STRESS).
func _calm_heroes() -> Array:
	return _living_roster().filter(func(h): return not _gs.hero_busy(h) \
		and int(h.get("stress", 0)) < SimPolicyScript.RETREAT_STRESS)


func _book_relief(h: Dictionary) -> String:
	var best_act: Array = []
	for b in ["iglesia", "cantina"]:
		for a in ["meditacion", "rezo", "penitencia", "guaro_conversa", "juegos_de_azar", "noche_de_fiesta"]:
			if _gs.activity_block_reason(h, b, a) == "" and (best_act.is_empty() or _gs.activity_cost(b, a, h) < int(best_act[2])):
				best_act = [b, a, _gs.activity_cost(b, a, h)]
	if best_act.is_empty() or _gs.colones - int(best_act[2]) < RESERVE:
		return ""
	_gs.send_to_activity(h, str(best_act[0]), str(best_act[1]))
	return str(best_act[1])


func _pick_recruit() -> int:
	# P6-52: one dedicated healer for every party of 4 the roster (with this hire) can field, so
	# the B-team that goes out while the core team rests has its own (a party without one
	# cleared 42% of fresh Sótanos runs, with one 96%); past that, not another healer.
	var living: Array = _living_roster()
	var healers: int = living.filter(func(h): return _is_healer(h)).size()
	var want_healer: bool = healers < ceili((living.size() + 1) / 4.0)
	var best: int = -1
	var best_key: Array = []
	for k in _gs.recruit_pool.size():
		var r: Dictionary = _gs.recruit_pool[k]
		var c: int = _gs.hire_cost(r)
		if c > _gs.colones:
			continue
		# P7-07: then a class the roster has the fewest of (a player hires for a full
		# cuadrilla, not a third Montador; `--roster` and the class mix in winning parties).
		var same: int = living.filter(func(h): return str(h.get("hero_id", "")) == str(r.get("hero_id", ""))).size()
		var key: Array = [0 if _is_healer(r) == want_healer else 1, same, c]
		if best < 0 or key < best_key:
			best = k
			best_key = key
	return best


## P7-07: went on ROTATE_AFTER expeditions in a row (rests this week if others can go).
func _tired(h: Dictionary) -> bool:
	return ROTATE_AFTER > 0 and int(_streak.get(int(h.get("uid", -1)), 0)) >= ROTATE_AFTER


func _living_roster() -> Array:
	return _gs.roster.filter(func(h): return not h.get("dead", false))


func _cheapest_recruit() -> int:
	var best: int = -1
	for k in _gs.recruit_pool.size():
		var c: int = _gs.hire_cost(_gs.recruit_pool[k])
		if c <= _gs.colones and (best < 0 or c < _gs.hire_cost(_gs.recruit_pool[best])):
			best = k
	return best


func _pref_rank(h: Dictionary) -> int:
	var ranks: Array = _gs.get_hero_template(str(h.get("hero_id", ""))).get("ranks", [4])
	var m: int = 4
	for r in ranks:
		m = mini(m, int(r))
	return m


func _short(class_name_: String) -> String:
	return class_name_.split(" ")[0]


# --- The expedition through the real screen ---------------------------------------------

func _expedition(row: Dictionary) -> void:
	var snap: Dictionary = {}
	for h in _gs.party:
		snap[int(h["uid"])] = str(h.get("affliction_id", "")) + "|" + str(h.get("virtud_id", ""))
	if not _gs.start_mission():
		row["result"] = "no start"
		return
	row["rooms_total"] = _gs.mission_nodes_index.size()
	_bot.start()
	var before: Dictionary = _purse()
	var mission: Dictionary = _gs.mission  # end_mission_abandon lets go of it
	var camps: Array = _gs.camped_node_ids
	_finished = ""
	var screen = _scene.instantiate()
	if not bool(_opts["real-ui"]):
		screen.set_script(load("res://tools/fast_expedition_screen.gd"))
	screen.expedition_finished.connect(func(reason: String): _finished = reason)
	root.add_child(screen)
	await process_frame
	screen._combat.logged.connect(func(t, _c): row["combos"] += 1 if str(t).begins_with("¡Combo!") else 0)
	if bool(_opts["log"]):
		screen._combat.logged.connect(func(t, _c): print("    ", t))
	var policy = SimPolicyScript.new(screen._combat, _gs, "smart")
	policy.use_items = true
	policy.ghosts = str(_opts["ghosts"])
	var fights: Array = []
	var on_over := func(v: bool):
		var ctx: Dictionary = _gs.combat_context
		var kind: String = _fight_kind(ctx)
		var f: Dictionary = {"kind": kind, "rounds": int(screen._combat._round), "won": v, "surprise": str(ctx.get("surprise", ""))}
		if kind == "roaming" and v:
			# The roaming mini-boss (P2-05): hunted, or it ran off after flee_after rounds.
			f["escaped"] = ctx.get("enemies", []).any(func(e): return bool(e.get("fled", false)))
		fights.append(f)
	screen._combat.combat_over.connect(on_over)
	var left_fight: Array = [false]
	screen._combat.combat_fled.connect(func():
		left_fight[0] = true
		var ctx: Dictionary = _gs.combat_context
		fights.append({"kind": _fight_kind(ctx),
			"rounds": int(screen._combat._round), "won": false, "fled": true, "surprise": str(ctx.get("surprise", ""))}))
	var moves: int = 0
	var steps: int = 0
	var started_with: int = _gs.living_party_count()
	var room_done: String = ""
	while _finished == "" and steps < MAX_STEPS:
		steps += 1
		await process_frame
		match int(screen._mode):
			0:  # EXPLORE
				if room_done != _gs.current_node_id:
					room_done = _gs.current_node_id
					row["items_used"] += _use_items_between_rooms()
				# Go home after leaving a fight, or once a hero is dead (P5-05): the loot found so
				# far is kept, and a hero is worth more than the rest of the expedition.
				# P9-10e: with the encargo done, going home is getting paid, whatever happened after.
				if bool(_gs.mission.get("done", false)) and (left_fight[0] or _gs.living_party_count() < started_with or _bot.should_go_home()):
					_go_home_paid(screen)
					continue
				if left_fight[0] or (_gs.living_party_count() <= started_with - 1 and _gs.current_node_id != _gs.objective_node_id and not _bot.almost_there()):
					row["fled"] = true
					row["fled_fight"] = left_fight[0]
					screen._on_flee_pressed()
					continue
				if _gs.guest_alive() and _bot.should_treat_guest():
					screen._mission.open_guest()
					continue
				var path: Array = _next_path() if _gs.is_boss_hunt() else _bot.next_path()
				if path.size() >= 2:
					screen._on_room_clicked(str(path[1]))
					moves += 1
					if moves > MAX_MOVES:
						_finished = "stuck"
						push_warning("playtest_campaign: did not end in %d moves (%s)" % [MAX_MOVES, _gs.mission])
				elif not _gs.is_boss_hunt():
					if bool(_gs.mission.get("done", false)):
						_go_home_paid(screen)
					else:
						row["gave_up"] = true
						screen._on_flee_pressed()
			1, 3:  # EVENT / ENDED
				_event_step(screen, row)
			2:  # COMBAT
				if screen._combat._awaiting_hero:
					var hero: Dictionary = screen._combat.active_hero()
					if not hero.is_empty() and screen._pending.is_empty():
						screen._clear_skills()
						_gs.equip_turn_hero = {}
						policy.act(hero)
	if _finished == "":
		_finished = "stuck"
		push_warning("playtest_campaign: expedition did not end in %d frames" % MAX_STEPS)
	for k in policy.uses:
		_uses[k] = int(_uses.get(k, 0)) + int(policy.uses[k])
	row["result"] = _finished
	row["moves"] = moves
	row["rooms_seen"] = _gs.visited_node_ids.size()
	row["fights"] = fights
	_all_fights.append_array(fights)
	row["light_end"] = _gs.mission_light
	var deaths: int = 0
	var breaks: PackedStringArray = PackedStringArray()
	var max_stress: int = 0
	var sum_stress: int = 0
	for h in _gs.party:
		if h.get("dead", false):
			deaths += 1
		else:
			sum_stress += int(h.get("stress", 0))
		max_stress = maxi(max_stress, int(h.get("stress", 0)))
		var now: String = str(h.get("affliction_id", "")) + "|" + str(h.get("virtud_id", ""))
		if now != str(snap.get(int(h["uid"]), now)):
			breaks.append(str(h.get("affliction_id", "")) if str(h.get("affliction_id", "")) != "" else "+" + str(h.get("virtud_id", "")))
	# Stress the survivors bring back to the hub.
	row["stress_end"] = float(sum_stress) / maxf(_gs.party.size() - deaths, 1.0)
	row["deaths"] = deaths
	row["max_stress"] = max_stress
	row["breaks"] = ", ".join(breaks)
	row["camped"] = not camps.is_empty()
	row["camps"] = camps.size()
	_note_balance(row, before, mission)
	row["settled"] = int(_gs.mission_ledger.get("settled", 0))
	row["loot"] = int(_gs.mission_ledger.get("loot_colones", 0)) + int(_gs.mission_ledger.get("objective_colones", 0))
	_bot.note_result(_gs.selected_mission_region_path, str(row["difficulty"]), _gs.party, str(row["mission"]), _finished == "objective")
	screen.queue_free()
	await process_frame


## The objective is met: "Volver a la hacienda".
func _go_home_paid(screen) -> void:
	screen._mode = screen.Mode.ENDED
	screen._mission.go_home()


## What the hacienda and the alforja hold (P9-10e: what one expedition brings and costs).
func _purse() -> Dictionary:
	var items: Dictionary = {}
	for s in _gs.inventory:
		items[str(s["id"])] = int(items.get(str(s["id"]), 0)) + int(s["qty"])
	return {"colones": _gs.colones, "reliquias": _gs.reliquias, "fragmentos": _gs.fragmentos, "items": items,
		"stress": _living_stress(), "xp": int(_gs.mission_difficulty.get("xp", 0))}


func _living_stress() -> float:
	return _gs.party.reduce(func(m, h): return m + (0 if h.get("dead", false) else int(h.get("stress", 0))), 0) / maxf(_gs.living_party_count(), 1.0)


## Row: gained = colones plus what the new items sell for; used = what the spent items cost; bill = the EBAIS
## for the PV they come back without; and the XP of the mission (also for heroes at the top level), Reliquias,
## Fragmentos and stress per living hero.
func _note_balance(row: Dictionary, was: Dictionary, mission: Dictionary) -> void:
	var now: Dictionary = _purse()
	var sold: float = 0.0
	var used: int = 0
	var ids: Dictionary = (was["items"] as Dictionary).duplicate()
	ids.merge(now["items"])
	for id in ids:
		var d: int = int(now["items"].get(id, 0)) - int(was["items"].get(id, 0))
		if d > 0:
			sold += d * int(_gs.get_item(id).get("price", 0)) * BalanceScript.num("hub.sell_rate")
		else:
			used -= d * _gs.item_price(id)
	row["gained"] = int(now["colones"]) - int(was["colones"]) + int(sold)
	row["used"] = used
	row["bill"] = _gs.party.reduce(func(m, h): return m + (0 if h.get("dead", false) else _gs.heal_cost(h)), 0)
	row["xp"] = int(was["xp"]) if _finished == "objective" else 0
	row["reliquias"] = int(now["reliquias"]) - int(was["reliquias"])
	row["fragmentos"] = int(now["fragmentos"]) - int(was["fragmentos"])
	row["stress_up"] = float(now["stress"]) - float(was["stress"])
	row["have"] = int(mission.get("have", 0))
	row["need"] = int(mission.get("need", 0))
	row["done"] = bool(mission.get("done", false))
	row["pay_pct"] = int(mission.get("pay_pct", 0))
	row["tally"] = mission.get("tally", {})
	if mission.has("guest"):
		row["guest_hp"] = roundi(100.0 * int(mission["guest"]["hp"]) / maxf(int(mission["guest"]["hp_max"]), 1.0))


func _append_row(row: Dictionary) -> void:
	var f := FileAccess.open(str(_opts["rows"]), FileAccess.READ_WRITE if FileAccess.file_exists(str(_opts["rows"])) else FileAccess.WRITE)
	f.seek_end()
	var out: Dictionary = {"seed": int(_opts["seed"]), "route": str(_opts["route"])}
	for k in ["campaign", "week", "party", "ending", "colones_end", "reliquias_end", "roster", "season", "paths", "bonds", "combos", "region", "difficulty", "mission", "length", "levels", "result", "fled_fight", "gave_up", "deaths", "rooms_total", "rooms_seen", "moves",
			"max_stress", "stress_start", "stress_end", "stress_up", "breaks", "gained", "used", "bill", "xp", "reliquias", "fragmentos", "have", "need", "done", "pay_pct",
			"tally", "guest_hp", "light_end", "unfed", "hunger", "camps", "settled"]:
		if row.has(k):
			out[k] = row[k]
	out["fights"] = row["fights"].size()
	out["rounds"] = row["fights"].reduce(func(m, x): return m + int(x["rounds"]), 0)
	f.store_line(JSON.stringify(out))
	f.close()


## Where to go next: the nearest room not visited yet (never through the boss), then the boss.
## Direct route: the camp first if it hasn't been used, then the boss.
func _next_path() -> Array:
	var boss: String = _gs.objective_node_id
	var start: String = _gs.current_node_id
	var want := func(id: String) -> bool:
		if id == boss:
			return false
		if str(_opts["route"]) == "direct":
			return str(_gs.mission_nodes_index[id].get("type", "")) == "camp" and _gs.camped_node_ids.is_empty() and _gs.can_camp_at(id)
		return not _gs.visited_node_ids.has(id)
	var prev: Dictionary = {start: ""}
	var queue: Array = [start]
	var found: String = ""
	while not queue.is_empty() and found == "":
		var cur: String = queue.pop_front()
		for nb in _loader.neighbors(_gs.mission_region_data, cur):
			var n: String = str(nb)
			if prev.has(n) or n == boss:
				continue
			prev[n] = cur
			if want.call(n):
				found = n
				break
			queue.append(n)
	if found == "":
		return _path_to(start, boss)
	var path: Array = [found]
	while str(prev[path[0]]) != "":
		path.push_front(prev[path[0]])
	return path


func _path_to(start: String, goal: String) -> Array:
	var prev: Dictionary = {start: ""}
	var queue: Array = [start]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == goal:
			break
		for nb in _loader.neighbors(_gs.mission_region_data, cur):
			if not prev.has(str(nb)):
				prev[str(nb)] = cur
				queue.append(str(nb))
	if not prev.has(goal):
		return []
	var path: Array = [goal]
	while str(prev[path[0]]) != "":
		path.push_front(prev[path[0]])
	return path


## Healing under half PV, calming at 50+ stress, a candle below Tenue. Returns items used.
func _use_items_between_rooms() -> int:
	var used: int = 0
	for h in _gs.party:
		if h.get("dead", false):
			continue
		if float(h["hp"]) / float(maxi(int(h["hp_max"]), 1)) < 0.5:
			used += _use_best(h, "heal", ["gallo_pinto"])
		if int(h.get("stress", 0)) >= 50:
			used += _use_best(h, "stress", [])
	if _gs.mission_light < int(LightSystemScript.tiers()[1]["min"]):
		var lead: Array = _gs.party.filter(func(x): return not x.get("dead", false))
		for id in ["candela_sebo", "caja_de_fosforos"]:
			if not lead.is_empty() and _gs.item_count(id) > 0 and _gs.item_block_reason_outside_combat(id, lead[0]) == "":
				_gs.use_item_outside_combat(id, lead[0])
				used += 1
				break
	return used


func _use_best(h: Dictionary, effect: String, skip: Array) -> int:
	var best: String = ""
	var best_v: int = 0
	for slot in _gs.inventory:
		var id: String = str(slot["id"])
		if skip.has(id) or int(slot.get("qty", 0)) <= 0 or _gs.item_block_reason_outside_combat(id, h) != "":
			continue
		var v: int = absi(int(_gs.get_item(id).get("effects", {}).get(effect, 0)))
		if v > best_v:
			best_v = v
			best = id
	if best == "":
		return 0
	_gs.use_item_outside_combat(best, h)
	return 1


func _buttons(screen) -> Array:
	return screen._event_actions.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion() and not b.disabled)


func _press(b: Button) -> void:
	b.pressed.emit()


func _event_step(screen, row: Dictionary) -> void:
	var bs: Array = _buttons(screen)
	if bs.is_empty():
		# Respite rows only (every skill used): sleep.
		return
	var by: Dictionary = {}
	for b in bs:
		by[b.text] = b
	var texts: Array = by.keys()
	var find := func(prefix: String):
		for t in texts:
			if str(t).begins_with(prefix):
				return by[t]
		return null
	# P9-10e: the mission's own panels.
	var own = _bot.pick_button(by)
	if own != null:
		_press(own)
		return
	# Hunger.
	var eat = find.call("Comer (")
	if eat != null or find.call("Aguantar el hambre") != null:
		row["hunger"] += 1
		if eat != null:
			_press(eat)
		else:
			row["unfed"] += 1
			var share = find.call("Repartir")
			_press(share if share != null else find.call("Aguantar el hambre"))
		return
	# Traps.
	var dis = find.call("Desarmar")
	if dis != null:
		# The button no longer shows the odds; the bot reads them from the rules.
		var trap: Dictionary = TrapRulesScript.get_trap(str(_gs.current_node().get("trap_id", "")))
		var pct: int = TrapRulesScript.disarm_chance(trap, _gs.party, _gs.mission_light) if not trap.is_empty() else 50
		var careful = find.call("Pasar con cuidado")
		if pct >= 50 or careful == null:
			row["disarmed"] += 1
			_press(dis)
		else:
			row["careful"] += 1
			_press(careful)
		return
	# Curios.
	if find.call("Examinar") != null:
		row["curios"] += 1
		var key = find.call("Usar ")
		_press(key if key != null else find.call("Examinar"))
		return
	# Camp.
	var camp = find.call("Acampar")
	if camp != null:
		row["camped"] = true
		_press(camp)
		return
	var meals: Array = texts.filter(func(t): return str(t).contains("gallo pinto):"))
	if not meals.is_empty():
		var food: int = _gs.item_count("gallo_pinto")
		var keep: int = _gs.living_party_count()
		var best = null
		var best_cost: int = -1
		var cheapest = null
		var cheapest_cost: int = 1 << 30
		for t in meals:
			var cost: int = int(str(t).get_slice("(", 1).get_slice(" ", 0))
			if cost < cheapest_cost:
				cheapest_cost = cost
				cheapest = by[t]
			if food - cost >= keep and cost > best_cost:
				best_cost = cost
				best = by[t]
		_press(best if best != null else cheapest)
		return
	if by.has("Dormir"):
		if not _camp_skill(screen):
			_press(by["Dormir"])
		return
	# Anything else (results, "Volver a la hacienda", "Calentarse"): the first option.
	_press(bs[0])


## Uses one respite skill (a watch first). False when nothing is left to use.
func _camp_skill(screen) -> bool:
	var living: Array = CampingSystemScript.living(_gs.party)
	var pick_user: Dictionary = {}
	var pick_sk: Dictionary = {}
	for h in living:
		for sk in screen.camp_hand(h):
			if not CampingSystemScript.can_use(h, sk, _gs.party, screen._camp_respite, screen._camp_used):
				continue
			if pick_sk.is_empty() or (bool(sk.get("prevent_ambush", false)) and not screen._camp_watch and not bool(pick_sk.get("prevent_ambush", false))):
				pick_user = h
				pick_sk = sk
	if pick_sk.is_empty():
		return false
	var ally: Dictionary = {}
	if str(pick_sk.get("target", "")) == "ally":
		var best: float = -1.0
		for h in living:
			if is_same(h, pick_user):
				continue
			var need: float = int(h.get("stress", 0)) + (1.0 - float(h["hp"]) / float(maxi(int(h["hp_max"]), 1))) * 100.0
			if need > best:
				best = need
				ally = h
		if ally.is_empty():
			return false
	screen._camp_use(pick_user, pick_sk, ally)
	return true


# --- Reports -----------------------------------------------------------------------------

func _print_campaign(c: int, rows: Array) -> void:
	print("### Campaign %d\n" % c)
	print("| Wk | Party (levels, difficulty) | Town event | Hub ₡ (prov / items / EBAIS / Iglesia / ranks / gear / hires) | Result | Rooms | Moves | Fights (rounds) | Deaths | Stress avg / top | Breaks | Hunger (short) | Traps D/C | Loot ₡ | ₡ after |")
	print("|---:|---|---|---|---|---:|---:|---|---:|---:|---|---|---|---:|---:|")
	for r in rows:
		var f: Array = r.get("fights", [])
		var fr: PackedStringArray = PackedStringArray(f.map(func(x): return "%s%d%s" % [str(x["kind"])[0].to_upper() if x["kind"] != "combat" else "", int(x["rounds"]), "" if x["won"] else ("↩" if x.get("fled", false) else "✗")]))
		var bought: PackedStringArray = PackedStringArray()
		if int(r.get("hired", 0)) > 0:
			bought.append("hired %d" % int(r["hired"]))
		if int(r.get("ranks_n", 0)) > 0:
			bought.append("%d rank(s)" % int(r["ranks_n"]))
		if int(r.get("gear_n", 0)) > 0:
			bought.append("%d gear" % int(r["gear_n"]))
		if int(r.get("learned_n", 0)) > 0:
			bought.append("learned %d" % int(r["learned_n"]))
		if int(r.get("upgrades_n", 0)) > 0:
			bought.append("%d upgrade(s)" % int(r["upgrades_n"]))
		print("| %d | %s (%s) | %s | %d (%d / %d / %d / %d / %d / %d / %d)%s | %s%s | %d/%d | %d | %s | %d | %.0f / %d | %s | %d (%d) | %d/%d | %d | %d |" % [
			int(r["week"]), r.get("party", ""), r.get("levels", ""), r.get("event", ""), int(r.get("hub_spent", 0)),
			int(r.get("provisions", 0)), int(r.get("heal_items", 0)) + int(r.get("stress_items", 0)), int(r.get("ebais", 0)),
			int(r.get("iglesia", 0)), int(r.get("ranks", 0)), int(r.get("gear", 0)), int(r.get("hires", 0)),
			(": " + ", ".join(bought)) if not bought.is_empty() else "",
			r.get("result", "?"), " (camped)" if r.get("camped", false) else "",
			int(r.get("rooms_seen", 0)), int(r.get("rooms_total", 0)), int(r.get("moves", 0)),
			" ".join(fr), int(r.get("deaths", 0)), float(r.get("stress_end", 0.0)), int(r.get("max_stress", 0)), r.get("breaks", ""),
			int(r.get("hunger", 0)), int(r.get("unfed", 0)), int(r.get("disarmed", 0)), int(r.get("careful", 0)),
			int(r.get("loot", 0)), int(r.get("colones_end", 0))])
	print("")


func _print_summary() -> void:
	var n: int = maxi(_all_rows.size(), 1)
	var res: Dictionary = {}
	var deaths: int = 0
	var breaks: int = 0
	var moves: int = 0
	var camped: int = 0
	for r in _all_rows:
		res[r["result"]] = int(res.get(r["result"], 0)) + 1
		deaths += int(r.get("deaths", 0))
		breaks += 0 if str(r.get("breaks", "")) == "" else str(r["breaks"]).split(", ").size()
		moves += int(r.get("moves", 0))
		camped += 1 if r.get("camped", false) else 0
	print("### Summary (%d expeditions)\n" % _all_rows.size())
	_print_mission_success()
	print("- Results: %s" % ", ".join(PackedStringArray(res.keys().map(func(k): return "%s %d" % [k, res[k]]))))
	print("- Deaths per expedition: %.2f. Quebrantos/Virtudes per expedition: %.2f. Moves per expedition: %.1f. Camped in %d." % [
		float(deaths) / n, float(breaks) / n, float(moves) / n, camped])
	# Retreats (P5-04): an expedition abandoned, on the map or after leaving a fight (↩ in the rows).
	var went_home: Array = _all_rows.filter(func(r): return str(r.get("result", "")) == "flee")
	var kept: int = 0
	for r in went_home:
		kept += int(r.get("loot", 0))
	print("- Retreats: %d expedition(s) abandoned, %d of them after a Retirada from a fight; they kept %.0f ₡ of loot on average." % [
		went_home.size(), went_home.filter(func(r): return bool(r.get("fled_fight", false))).size(), float(kept) / maxf(went_home.size(), 1.0)])
	_print_difficulty_table()
	_print_region_table()
	_print_progress()
	_print_stress_and_food()
	_print_economy()
	_print_roaming()
	var kinds: Dictionary = {}
	for f in _all_fights:
		var k: String = str(f["kind"])
		if not kinds.has(k):
			kinds[k] = {"n": 0, "won": 0, "rounds": 0, "long": 0, "max": 0}
		kinds[k]["n"] += 1
		kinds[k]["won"] += 1 if f["won"] else 0
		kinds[k]["rounds"] += int(f["rounds"])
		kinds[k]["long"] += 1 if int(f["rounds"]) > 8 else 0
		kinds[k]["max"] = maxi(int(kinds[k]["max"]), int(f["rounds"]))
	print("\n| Fight | Count | Won | Avg rounds | Over 8 rounds | Longest |")
	print("|---|---:|---:|---:|---:|---:|")
	for k in kinds:
		var s: Dictionary = kinds[k]
		print("| %s | %d | %.0f%% | %.1f | %d | %d |" % [k, s["n"], 100.0 * s["won"] / maxi(s["n"], 1), float(s["rounds"]) / maxi(s["n"], 1), s["long"], s["max"]])
	print("\nActions by class (top 3 each):\n")
	var by_class: Dictionary = {}
	for key in _uses:
		var cls: String = str(key).get_slice(" · ", 0)
		if not by_class.has(cls):
			by_class[cls] = []
		by_class[cls].append([str(key).get_slice(" · ", 1), int(_uses[key])])
	for cls in by_class:
		var arr: Array = by_class[cls]
		arr.sort_custom(func(a, b): return a[1] > b[1])
		var total: int = 0
		for e in arr:
			total += int(e[1])
		print("- %s (%d actions): %s" % [cls, total, ", ".join(PackedStringArray(arr.slice(0, 3).map(func(e): return "%s %d%%" % [e[0], roundi(100.0 * e[1] / maxi(total, 1))])))])
	print("")


## P6-51: how far a campaign got: regions cleared per difficulty (and the week of each first
## clear), portal components, the Portón's acts, the ending, and the hacienda at the end.
func _progress(c: int, rows: Array) -> Dictionary:
	var first: Dictionary = {}
	var objectives: int = 0
	var deaths: int = 0
	for r in rows:
		deaths += int(r.get("deaths", 0))
		if str(r.get("result", "")) == "objective":
			objectives += 1
			var key: String = "%s/%s" % [r.get("region", "?"), r.get("difficulty", "?")]
			if not first.has(key):
				first[key] = int(r["week"])
	var comps: Array = StoryScript.components().filter(func(x): return bool(_gs.story_flags.get(StoryScript.component_flag(str(x.get("id", ""))), false))) \
		.map(func(x): return str(x.get("id", "")))
	var spent: int = 0
	var levels: int = 0
	for bid in _gs.building_levels:
		for tid in _gs.building_levels[bid]:
			var lv: int = int(_gs.building_levels[bid][tid])
			levels += lv
			var t: Dictionary = _gs.BuildingUpgradesScript.track(str(bid), str(tid))
			for k in mini(lv, (t.get("levels", []) as Array).size()):
				spent += int(t["levels"][k].get("reliquias", 0))
	var ending: Dictionary = StoryScript.chosen_ending(_gs.story_flags)
	return {"campaign": c, "seed": int(_opts["seed"]), "weeks": rows.size(), "last_week": int(rows[-1]["week"]) if not rows.is_empty() else 0,
		"expeditions": rows.size(), "objectives": objectives, "deaths": deaths,
		"stuck": rows.filter(func(r): return str(r.get("result", "")) == "stuck").size(),
		"regions": _gs.regions_cleared.duplicate(true), "cleared_count": RegionProgressScript.cleared_count(_gs.regions_cleared),
		"first_clears": first, "components": comps, "key": bool(_gs.story_flags.get("porton_key", false)),
		"final_arc_open": bool(_gs.story_flags.get("final_arc_open", false)),
		"acts_done": StoryScript.next_act_index(_gs.story_flags), "acts": StoryScript.acts().size(),
		"ending": str(ending.get("id", "")), "won": _gs.campaign_won(),
		"colones": _gs.colones, "reliquias": _gs.reliquias, "reliquias_spent": spent, "fragmentos": _gs.fragmentos,
		"upgrade_levels": levels, "roster": _living_roster().size(),
		"top_level": _living_roster().reduce(func(m, h): return maxi(m, int(h.get("resolve_level", 0))), 0)}


## P6-51: one line per campaign: how far it got.
func _print_progress() -> void:
	if _campaigns.is_empty():
		return
	print("\n| Campaign | Weeks | Regions cleared (Aprendiz / Veterano / Campeón clears) | Components | Portón acts | Ending | Deaths | ₡ | Reliquias spent / left | Upgrade levels |")
	print("|---:|---:|---|---:|---|---|---:|---:|---|---:|")
	for p in _campaigns:
		var regs: PackedStringArray = PackedStringArray()
		for e in RegionProgressScript.entries():
			var id: String = str(e.get("id", ""))
			var cl: Dictionary = p["regions"].get(id, {}) if p["regions"].get(id, null) is Dictionary else {}
			if cl.is_empty():
				continue
			regs.append("%s %d/%d/%d" % [id, int(cl.get("aprendiz", 0)), int(cl.get("veterano", 0)), int(cl.get("campeon", 0))])
		print("| %d | %d | %s | %d/%d | %d/%d%s | %s | %d | %d | %d / %d | %d |" % [int(p["campaign"]), int(p["last_week"]),
			", ".join(regs) if not regs.is_empty() else "none", (p["components"] as Array).size(), StoryScript.components().size(),
			int(p["acts_done"]), int(p["acts"]), " (open)" if bool(p["final_arc_open"]) and int(p["acts_done"]) == 0 else "",
			("**%s**, week %d" % [p["ending"], int(p["last_week"])]) if bool(p["won"]) else "—", int(p["deaths"]), int(p["colones"]),
			int(p["reliquias_spent"]), int(p["reliquias"]), int(p["upgrade_levels"])])
	print("")
	for p in _campaigns:
		var fc: Array = (p["first_clears"] as Dictionary).keys()
		fc.sort_custom(func(a, b): return int(p["first_clears"][a]) < int(p["first_clears"][b]))
		print("- campaign %d first clears: %s" % [int(p["campaign"]), ", ".join(PackedStringArray(fc.map(func(k): return "%s wk %d" % [k, int(p["first_clears"][k])])))])


## P6-51: expeditions and clear rate per region and difficulty.
func _print_region_table() -> void:
	var by: Dictionary = {}
	for r in _all_rows:
		var k: String = "%s|%s" % [r.get("region", "?"), r.get("difficulty", "?")]
		if not by.has(k):
			by[k] = {"n": 0, "won": 0, "deaths": 0}
		by[k]["n"] += 1
		by[k]["won"] += 1 if str(r.get("result", "")) == "objective" else 0
		by[k]["deaths"] += int(r.get("deaths", 0))
	print("\n| Region | Difficulty | Expeditions | Cleared | Deaths / exp. |")
	print("|---|---|---:|---:|---:|")
	for e in RegionProgressScript.entries():
		for d in ResolveSystemScript.difficulties():
			var k: String = "%s|%s" % [e.get("id", ""), d.get("id", "")]
			if by.has(k):
				var st: Dictionary = by[k]
				print("| %s | %s | %d | %.0f%% | %.2f |" % [e.get("id", ""), d.get("id", ""), st["n"], 100.0 * st["won"] / st["n"], float(st["deaths"]) / st["n"]])
	var learned: int = 0
	for r in _all_rows:
		learned += int(r.get("learned_n", 0))
	print("\n- Skills (P6-51): %d class skills learned at the Casa Comunal, %d loadout swaps; %d paths chosen (P9-31)." % [learned, _swaps, _paths_taken])


## P1-15: the share of expeditions that reach and clear the objective, with a 95% Wilson
## interval, against doc 06's target (55–70% on standard risk), and how the others ended.
func _print_mission_success() -> void:
	var n: int = _all_rows.size()
	if n == 0:
		return
	var won: int = _all_rows.filter(func(r): return str(r.get("result", "")) == "objective").size()
	var p: float = float(won) / n
	var z: float = 1.96  # structural: 95% normal quantile
	var den: float = 1.0 + z * z / n
	var mid: float = (p + z * z / (2.0 * n)) / den
	var half: float = z * sqrt(p * (1.0 - p) / n + z * z / (4.0 * n * n)) / den
	var after_fight: int = _all_rows.filter(func(r): return str(r.get("result", "")) == "flee" and bool(r.get("fled_fight", false))).size()
	var after_death: int = _all_rows.filter(func(r): return str(r.get("result", "")) == "flee" and not bool(r.get("fled_fight", false)) and int(r.get("deaths", 0)) > 0).size()
	var on_map: int = _all_rows.filter(func(r): return str(r.get("result", "")) == "flee").size() - after_fight - after_death
	var other: int = n - won - after_fight - after_death - on_map
	var verdict: String = "in the band" if p >= 0.55 and p <= 0.70 else ("above the band: too easy?" if p > 0.70 else "below the band: too hard?")
	print("- **Mission success: %.0f%%** (95%% CI %.0f–%.0f%%) of %d expeditions; doc 06 target 55–70%%, %s" % [
		100.0 * p, 100.0 * maxf(mid - half, 0.0), 100.0 * minf(mid + half, 1.0), n, verdict])
	print("- Not cleared: %d went home after a Retirada, %d after a death, %d from the map, %d other (wiped / stuck)." % [
		after_fight, after_death, on_map, other])


## Clear rate per difficulty (the owner's bands, P5-02) and when each campaign first moved up.
func _print_difficulty_table() -> void:
	var by: Dictionary = {}
	var first: Dictionary = {}
	for r in _all_rows:
		var d: String = str(r.get("difficulty", "?"))
		if not by.has(d):
			by[d] = {"n": 0, "won": 0, "deaths": 0, "breaks": 0, "top": 0}
			first[d] = {}
		by[d]["n"] += 1
		by[d]["won"] += 1 if str(r.get("result", "")) == "objective" else 0
		by[d]["deaths"] += int(r.get("deaths", 0))
		by[d]["breaks"] += 0 if str(r.get("breaks", "")) == "" else str(r["breaks"]).split(", ").size()
		by[d]["top"] += int(r.get("max_stress", 0))
		if not first[d].has(r["campaign"]):
			first[d][r["campaign"]] = int(r["week"])
	print("\n| Difficulty | Expeditions | Cleared | Deaths / exp. | Quebrantos+Virtudes / exp. | Avg top stress | First week (per campaign) |")
	print("|---|---:|---:|---:|---:|---:|---|")
	for d in by:
		var s: Dictionary = by[d]
		var m: float = maxf(s["n"], 1.0)
		print("| %s | %d | %.0f%% | %.2f | %.2f | %.0f | %s |" % [d, s["n"], 100.0 * s["won"] / m, s["deaths"] / m, s["breaks"] / m, s["top"] / m,
			", ".join(PackedStringArray(first[d].values().map(func(w): return str(w))))])


func _print_stress_and_food() -> void:
	var n: float = maxf(_all_rows.size(), 1.0)
	var avg_end: float = 0.0
	var top: float = 0.0
	var start: float = 0.0
	var over: int = 0
	var hunger: int = 0
	var unfed: int = 0
	var short_runs: int = 0
	for r in _all_rows:
		avg_end += float(r.get("stress_end", 0.0))
		top += int(r.get("max_stress", 0))
		start += float(r.get("stress_start", 0.0))
		# A Virtud drops stress back to 40, so count the breaks too, not only the stress at the end.
		over += 1 if int(r.get("max_stress", 0)) >= BalanceScript.int_of("stress.resolve_threshold") or str(r.get("breaks", "")) != "" else 0
		hunger += int(r.get("hunger", 0))
		unfed += int(r.get("unfed", 0))
		short_runs += 1 if int(r.get("unfed", 0)) > 0 else 0
	print("\n- Stress: the party leaves the hub at %.0f on average and comes back at %.0f (top hero %.0f). Expeditions where someone reached %d: %d of %d." % [
		start / n, avg_end / n, top / n, BalanceScript.int_of("stress.resolve_threshold"), over, _all_rows.size()])
	print("- Food: %d hunger stops, %d of them short of gallo pinto (%.0f%%), in %d of %d expeditions." % [
		hunger, unfed, 100.0 * unfed / maxf(hunger, 1.0), short_runs, _all_rows.size()])


## Colones in and out per week, by sink, and what each campaign had in the bank.
func _print_economy() -> void:
	var n: float = maxf(_all_rows.size(), 1.0)
	var loot: int = 0
	var spent: int = 0
	var sink: Dictionary = {}
	for r in _all_rows:
		loot += int(r.get("loot", 0))
		spent += int(r.get("hub_spent", 0))
		for k in SINKS:
			sink[k] = int(sink.get(k, 0)) + int(r.get(k, 0))
	print("\n| Colones per week | Avg ₡ | Share of spending |")
	print("|---|---:|---:|")
	print("| Loot (fights, curios, objective) | %.0f | |" % (loot / n))
	var sold: int = 0
	for r in _all_rows:
		sold += int(r.get("sold", 0))
	print("| Loot sold from the alforja (P6-51) | %.0f | |" % (sold / n))
	for k in SINKS:
		print("| %s | %.0f | %.0f%% |" % [SINK_NAMES[k], sink[k] / n, 100.0 * sink[k] / maxf(spent, 1.0)])
	print("| **All hub spending** | %.0f | %.0f%% of loot |" % [spent / n, 100.0 * spent / maxf(loot, 1.0)])
	var bank: Dictionary = {}
	for r in _all_rows:
		if not bank.has(r["campaign"]):
			bank[r["campaign"]] = {}
		bank[r["campaign"]][int(r["week"])] = int(r.get("colones_end", 0))
	var lines: PackedStringArray = PackedStringArray()
	for c in bank:
		var weeks: Array = bank[c].keys()
		weeks.sort()
		var marks: PackedStringArray = PackedStringArray()
		for w in BANK_WEEKS:
			if bank[c].has(w):
				marks.append("wk %d: %d" % [w, bank[c][w]])
		if not weeks.is_empty() and not BANK_WEEKS.has(weeks[-1]):
			marks.append("wk %d: %d" % [weeks[-1], bank[c][weeks[-1]]])
		lines.append("campaign %d — %s" % [c, ", ".join(marks)])
	print("\n- Colones in the bank: %s." % "; ".join(lines))
	# P3-16: building-upgrade levels bought and Reliquias in hand at each campaign's last week.
	var total_lv: int = 0
	for bid in _gs.BuildingUpgradesScript.building_ids():
		for t in _gs.BuildingUpgradesScript.tracks(bid):
			total_lv += _gs.BuildingUpgradesScript.max_level(t)
	var up_lines: PackedStringArray = PackedStringArray()
	var last: Dictionary = {}
	for r in _all_rows:
		last[r["campaign"]] = r
	for c in last:
		up_lines.append("campaign %d — wk %d: %d of %d levels, %d Reliquias and %d Fragmentos left" % [c, int(last[c]["week"]),
			int(last[c].get("upgrade_levels", 0)), total_lv, int(last[c].get("reliquias_end", 0)), int(last[c].get("fragmentos_end", 0))])
	print("- Building upgrades: %s." % "; ".join(up_lines))
	for c in last:
		var bought: PackedStringArray = PackedStringArray()
		var bl: Dictionary = last[c].get("building_levels", {})
		for bid in bl:
			for tid in bl[bid]:
				if int(bl[bid][tid]) > 0:
					bought.append("%s %d" % [tid, int(bl[bid][tid])])
		print("  - campaign %d tracks: %s" % [c, ", ".join(bought) if not bought.is_empty() else "none"])
	var late_n: Dictionary = {}
	for r in _all_rows:
		late_n[r["campaign"]] = int(late_n.get(r["campaign"], 0)) + int(r.get("late_gear_n", 0))
	print("- Infernal gear bought (P6-50): %s." % "; ".join(late_n.keys().map(func(c): return "campaign %d — %d" % [c, late_n[c]])))


## Fight kind for the report: roaming (the mini-boss, P2-05) | ambush | boss | elite | combat.
static func _fight_kind(ctx: Dictionary) -> String:
	if bool(ctx.get("is_roaming", false)):
		return "roaming"
	if bool(ctx.get("is_ambush", false)):
		return "ambush"
	if bool(ctx.get("is_boss", false)):
		return "boss"
	return "elite" if bool(ctx.get("is_elite", false)) else "combat"


## The roaming mini-boss: how its fights ended (killed, escaped after flee_after rounds, the
## party retreated, the party fell).
func _print_roaming() -> void:
	var r: Array = _all_fights.filter(func(f): return str(f["kind"]) == "roaming")
	if r.is_empty():
		print("- Roaming mini-boss: never met.")
		return
	var killed: int = r.filter(func(f): return f["won"] and not bool(f.get("escaped", false))).size()
	var escaped: int = r.filter(func(f): return f["won"] and bool(f.get("escaped", false))).size()
	var retreated: int = r.filter(func(f): return bool(f.get("fled", false))).size()
	var lost: int = r.size() - killed - escaped - retreated
	var rounds: int = 0
	for f in r:
		rounds += int(f["rounds"])
	print("- Roaming mini-boss: met %d time(s) — killed %d, it escaped %d, the party retreated %d, the party fell %d; %.1f rounds on average." % [
		r.size(), killed, escaped, retreated, lost, float(rounds) / r.size()])

