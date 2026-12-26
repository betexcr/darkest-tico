extends SceneTree

## Combat Monte Carlo sim (P1-07). Plays N fights of the starting party against each kind of
## room in a region and prints win rate, rounds, stress and deaths as markdown tables.
## It runs the real combat controller (scripts/combat/combat_controller.gd) in `instant`
## mode with stub stage units, so the numbers follow the game's rules exactly and there is
## no second copy of the combat math to keep in sync.
##
##   godot --headless --path . -s tools/sim_combat.gd -- [options]
##
## Options (after the "--"):
##   --runs N            fights per room kind (default 10000)
##   --node K            combat | elite | boss | roaming | all (default all; roaming = the region's
##                       roaming mini-boss with its escort, elite HP; it flees at its flee_after round, P6-14)
##   --policy P          smart (heals, calms, focuses the weakest) | basic (first usable attack)
##   --seed S            RNG seed (default 1)
##   --region PATH       region JSON (default the Sótanos)
##   --difficulty ID     aprendiz | veterano | campeon (data/progression.json; the level-0
##                       starting party counts as under-leveled above aprendiz)
##   --set PATH=VALUE    Balance override, repeatable (e.g. --set combat.hit_base=0.8)
##   --chain N           expedition mode: N normal fights, then the elite, then the boss, with
##                       nothing healed in between (see _run_chains)
##   --act N             the final-arc region (P6-42, --region res://data/regions/porton.json):
##                       its boss room holds act N's boss (1 Los Tres Notarios, 2 El Corazón
##                       del Portón, 3 El Pacto del Abuelo; default 1)
##   --light N           play every fight at this Luz (default: the region's starting Luz)
##   --log               print the combat log of the first fight of each room kind / chain
##   --log-long N        print the combat log of the first fight that passes N rounds
##   --party a,b,c,d     hero ids (data/heroes.json) in formation order, instead of the
##                       starting party
##   --level N           every hero starts at resolve level N (default 0); pick a --difficulty
##                       whose range holds it, or the heroes refuse or go under-leveled
##   --ranks R           every skill at Casa Comunal rank R (default 1)
##   --gear              every hero wears the dearest weapon and armor the Taller sells (not
##                       infernal, no element)
##   --wear id=a+b       the hero with that id wears those accessories (repeatable; "all=a+b" for the
##                       whole party; P9-50/51: trinket sets and cursed trinkets)
##   --reform            chains: the party lines up again between fights, as a player does for free
##                       on the map (P9-61; without it, a shuffled party fights the next one as it stands)
##   --season ID         with this season of data/modifiers.json on (P9-03; default: a normal week)
##   --ghosts P          ghosts with an account (P10-06): kill (default) | settle all they can | mixed (settle
##                       the cheap ones); prints the colones paid and what became of them
##   --killed N          everyone with an account was already killed N times (interest, balance.json accounts.*)
##   --no-retreat        the smart policy fights to the end (it retreats by default, P5-05)
##   --bring a,b,...     skill ids (P3-17): each hero learns and brings the listed skills of its
##                       own class, filling its loadout from the last slot (the basic stays)
##   --spec a,b,...      path ids (P9-31, data/specializations.json): each hero whose class has one
##                       of them takes it, at any --level
##   --spec auto         every hero takes the path the campaign bot would (sim_policy best_path)
##   --bonds K           P9-11c: compadres | pleito between heroes 1-2 and 3-4 (default none);
##                       with a 2 at the end (compadres2, pleito2) in a ring, two for each hero, the most
##
## Without --chain, every fight starts from the fresh starting party (full PV, 0 stress, no
## items used, no camp buffs), as at the first room of a new game. Squads are drawn the way
## the map generator draws them (map_generator.gd _squad), scaled the way GameState does.
## The heroes never use items, never retreat and never camp.

## Loaded at run time: the controller names the GameState autoload, which a -s script
## cannot see while it compiles.
const CONTROLLER_PATH := "res://scripts/combat/combat_controller.gd"
const CombatResolverScript := preload("res://scripts/domain/combat_resolver.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const MapGeneratorScript := preload("res://scripts/domain/map_generator.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")

## A fight still going after this many rounds counts as a loss (a stall).
const MAX_ROUNDS := 40
const SimPolicyScript := preload("res://tools/sim_policy.gd")

var _gs
var _cc
var _policy
var _gen: Dictionary = {}
var _template: Array = []
var _light0: int = 0
var _rng := RandomNumberGenerator.new()
var _opts := {"runs": 10000, "node": "all", "policy": "smart", "seed": 1, "chain": 0,
	"region": "res://data/regions/sotanos.json", "difficulty": "aprendiz", "light": -1, "set": [], "log": false, "log-long": 0, "party": [],
	"level": 0, "ranks": 1, "gear": false, "no-retreat": false, "reform": false, "bring": [], "act": 1, "wear": [], "spec": [], "bonds": "", "ghosts": "kill", "killed": 0}
var _log_on: bool = false
## P10-06: colones spent on accounts, and what became of the ghosts.
var _paid: int = 0
var _ghosts := {"settled": 0, "killed": 0}
## --log-long: the current fight's log, printed once if the fight runs long.
var _buffer: PackedStringArray = PackedStringArray()
var _long_printed: bool = false


## Stand-in for BattleUnit: same calls, no drawing, returns at once.
class SimUnit extends RefCounted:
	const COLOR_STRESS := Color.WHITE
	var data: Dictionary

	func _init(d: Dictionary) -> void:
		data = d

	func play_action(_kind: String = "") -> void:
		pass

	func play_hurt(_amount: int = 0, _crit: bool = false) -> void:
		pass

	func play_death(_amount: int = 0, _crit: bool = false) -> void:
		pass

	func play_heal(_hp: int = 0, _stress: int = 0) -> void:
		pass

	func float_text(_text: String = "", _color: Color = Color.WHITE) -> void:
		pass

	func refresh() -> void:
		pass

	func set_active(_on: bool = false) -> void:
		pass

	func set_targeted(_on: bool = false) -> void:
		pass

	func is_dead() -> bool:
		return bool(data.get("dead", false))

	func get_parent():
		return null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_parse_args()
	seed(int(_opts["seed"]))
	_rng.seed = int(_opts["seed"])
	for kv in _opts["set"]:
		var parts: PackedStringArray = str(kv).split("=", true, 1)
		if parts.size() == 2:
			BalanceScript.override(parts[0], JSON.parse_string(parts[1]))
	_gs = root.get_node("GameState")
	_gs.reset_party_from_catalog()
	if not _opts["party"].is_empty():
		_gs.roster.clear()
		_gs.party.clear()
		for id in _opts["party"]:
			var t: Dictionary = _gs.get_hero_template(str(id))
			if t.is_empty():
				push_error("sim_combat: --party has no hero '%s' in data/heroes.json" % id)
				quit(1)
				return
			var h: Dictionary = _gs._instantiate_hero(t)
			h["uid"] = _gs._take_uid()
			_gs.roster.append(h)
			_gs.party.append(h)
	# P3-17: bring skills learned at the Casa Comunal, from the last slot toward slot 1.
	if not _opts["bring"].is_empty():
		var lo = load("res://scripts/domain/skill_loadout.gd")
		for h in _gs.party:
			var mine: Array = lo.class_skills(_gs.hero_template(h))
			var slot: int = (h["skill_ids"] as Array).size() - 1
			for sid in _opts["bring"]:
				if mine.has(str(sid)) and not (h["skill_ids"] as Array).has(str(sid)) and slot >= 1:
					h["skill_known"] = lo.known(h) + [str(sid)]
					h["skill_ids"][slot] = str(sid)
					slot -= 1
	# A seasoned party (P5-02f): level, skill ranks and equipment as a campaign would have them.
	var rs = load("res://scripts/domain/resolve_system.gd")
	for h in _gs.party:
		h["resolve_level"] = clampi(int(_opts["level"]), 0, rs.MAX_LEVEL)
		h["resolve_xp"] = rs.xp_for_level(int(h["resolve_level"]))
		if int(_opts["ranks"]) > 1:
			for sid in h.get("skill_ids", []):
				h["skill_ranks"][str(sid)] = int(_opts["ranks"])
		if bool(_opts["gear"]):
			for slot in ["weapon", "armor"]:
				var best: String = ""
				for id in _gs.all_item_ids():
					# P6-52: never infernal gear (Fragmentos) or a typed weapon: a fire weapon made every
					# Ruinas fight a stall against the fire-immune Herrero.
					if _gs.is_infernal(str(id)) or str(_gs.get_item(str(id)).get("element", "")) != "":
						continue
					if _gs.is_equipment(str(id)) and _gs.slots_for(str(id)).has(slot) and (best == "" or _gs.item_price(str(id)) > _gs.item_price(best)):
						best = str(id)
				if best != "" and _gs.add_item(best, 1) > 0:
					_gs.equip(h, best, slot)
		for p in _gs.SpecializationsScript.paths_for(str(h.get("hero_id", ""))):
			if _opts["spec"].has(str(p["id"])):
				h["spec"] = str(p["id"])
		if _opts["spec"] == ["auto"]:
			h["spec"] = SimPolicyScript.best_path(_gs, h, _gs.party)
		for w in _opts["wear"]:
			var kv: PackedStringArray = str(w).split("=", true, 1)
			if kv.size() == 2 and (kv[0] == "all" or kv[0] == str(h.get("hero_id", ""))):
				for iid in kv[1].split("+", false):
					if _gs.add_item(iid, 1) <= 0 or _gs.equip(h, iid) != "":
						push_error("sim_combat: --wear can't put '%s' on %s" % [iid, h.get("hero_id", "?")])
						quit(1)
						return
		_gs.recompute_stats(h)
		h["hp"] = int(h["hp_max"])
	_gs.selected_difficulty_id = str(_opts["difficulty"])
	# P6-42: acts before --act count as beaten, so the Portón's boss room holds that act's boss.
	_gs.story_flags = {}
	var acts: Array = _gs.StoryScript.acts()
	for k in mini(int(_opts["act"]) - 1, acts.size()):
		_gs.story_flags[_gs.StoryScript.act_flag(str(acts[k].get("id", "")))] = true
	if not _gs.start_mission(str(_opts["region"])):
		push_error("sim_combat: could not start a mission in %s" % _opts["region"])
		quit(1)
		return
	_gen = _gs.mission_region_data.get("generator", {})
	if _gen.is_empty():
		push_error("sim_combat: %s has no generator block" % _opts["region"])
		quit(1)
		return
	_template = _gs.party.duplicate(true)
	var kind: String = str(_opts["bonds"]).trim_suffix("2")
	if kind != "":
		var ring: Array = [[0, 1], [2, 3]] + ([[1, 2], [0, 3]] if str(_opts["bonds"]).ends_with("2") else [])
		for pr in ring:
			_gs.bonds["%d:%d" % [int(_template[pr[0]]["uid"]), int(_template[pr[1]]["uid"])]] = kind
		print("Bonds: %s" % [_gs.bonds])
	_light0 = int(_gs.mission_light) if int(_opts["light"]) < 0 else int(_opts["light"])
	_cc = load(CONTROLLER_PATH).new()
	_cc.instant = true
	root.add_child(_cc)
	_cc.logged.connect(func(t, _c):
		if _log_on:
			print("    " + str(t))
		elif int(_opts["log-long"]) > 0 and not _long_printed:
			_buffer.append("    " + str(t)))
	# Hero choices: tools/sim_policy.gd (shared with tools/playtest_campaign.gd).
	_policy = SimPolicyScript.new(_cc, _gs, str(_opts["policy"]))
	_policy.retreats = not bool(_opts["no-retreat"])
	_policy.ghosts = str(_opts["ghosts"])

	var chain: int = int(_opts["chain"])
	print("## Combat sim — %s, %d %s, policy %s, seed %d%s\n" % [
		_gs.mission_region_data.get("name", "?"), int(_opts["runs"]),
		("chains of %d fights + elite + boss" % chain) if chain > 0 else "fights per room kind",
		_opts["policy"], int(_opts["seed"]),
		(", overrides " + ", ".join(PackedStringArray(_opts["set"]))) if not _opts["set"].is_empty() else ""])
	print("Party (formation order): %s. Level %d, skill rank %d%s. Difficulty: %s. Luz %d (%s).\n" % [
		", ".join(PackedStringArray(_template.map(func(h): return str(h.get("class_name", "?"))))),
		int(_opts["level"]), int(_opts["ranks"]), (", best weapon and armor" if bool(_opts["gear"]) else "") + "".join(PackedStringArray(_opts["wear"].map(func(x): return "; wears " + str(x)))), _gs.selected_difficulty_id,
		_light0, load("res://scripts/domain/light_system.gd").tier_name(_light0)])
	var t0: int = Time.get_ticks_msec()
	if chain > 0:
		_run_chains(chain)
	else:
		_run_fresh()
	if _ghosts["settled"] + _ghosts["killed"] > 0:
		print("Ghosts (%s): %d settled, %d killed; %.0f colones paid per %s.\n" % [_opts["ghosts"], _ghosts["settled"], _ghosts["killed"],
			float(_paid) / maxi(int(_opts["runs"]), 1), "chain" if chain > 0 else "run"])
	print("Done in %.1f s." % ((Time.get_ticks_msec() - t0) / 1000.0))
	BalanceScript.reset()
	quit(0)


## P10-06: a new campaign's ledger before every fight (or chain), so nobody runs out and no interest piles
## up. Each name is known already with the chance a map has of holding it.
func _fresh_ledger() -> void:
	var A = load("res://scripts/domain/accounts.gd")
	var book: Dictionary = A.fresh()
	for r in A.data()["regions"]:
		for k in A.region(r):
			for p in A.region(r)[k]:
				if int(_opts["killed"]) > 0:
					A.row_of(book, r, k, p, true)["kills"] = int(_opts["killed"])
				if bool(A.kind(k).get("nameless", false)) and _rng.randf() < BalanceScript.num("accounts.name_map_share"):
					book["names"].append(p)
	_gs.records["accounts"] = book
	_gs.mission_accounts = {"ledger": false, "met": []}
	_gs.colones = 100000


## Every fight from the fresh starting party.
func _run_fresh() -> void:
	var kinds: Array = ["combat", "elite", "boss"] if _opts["node"] == "all" else [_opts["node"]]
	var rows: Array = []
	var by_leader: Dictionary = {}
	for kind in kinds:
		var total := _new_stats(kind)
		for i in int(_opts["runs"]):
			_log_on = bool(_opts["log"]) and i == 0
			if _log_on:
				print("### First %s fight\n" % kind)
			_fresh_ledger()
			var r: Dictionary = _fight(kind, _template.duplicate(true))
			_add(total, r)
			var key: String = "%s: %s" % [kind, r["leader"]]
			if kind != "boss":
				if not by_leader.has(key):
					by_leader[key] = _new_stats(key)
				_add(by_leader[key], r)
			if _log_on:
				print("")
		rows.append(total)
	_print_table("Per room kind", rows)
	if not by_leader.is_empty():
		var keys: Array = by_leader.keys()
		keys.sort()
		_print_table("By room leader (the room's enemy; the rest of the squad is random)", keys.map(func(k): return by_leader[k]))


## `n` normal fights, then the elite, then the boss, with PV, stress, deaths and Al Borde
## rolls carried over and no recovery between fights (no camp, items, curios or retreat).
## A chain ends at the first lost fight. Each row counts the chains that reached that fight.
func _run_chains(n: int) -> void:
	var steps: Array = []
	for k in n:
		steps.append("combat")
	steps.append_array(["elite", "boss"])
	var rows: Array = []
	for k in steps.size():
		rows.append(_new_stats("%d. %s" % [k + 1, steps[k]]))
	var cleared: int = 0
	var deaths_on_clear: int = 0
	for i in int(_opts["runs"]):
		_fresh_ledger()
		var party: Array = _template.duplicate(true)
		var won_all: bool = true
		for k in steps.size():
			_log_on = bool(_opts["log"]) and i == 0
			if _log_on:
				print("### First chain, fight %d (%s)\n" % [k + 1, steps[k]])
			if k > 0 and bool(_opts["reform"]):
				_line_up(party)
			var r: Dictionary = _fight(steps[k], party)
			_add(rows[k], r)
			if not r["won"]:
				won_all = false
				break
		if won_all:
			cleared += 1
			deaths_on_clear += party.filter(func(h): return h.get("dead", false)).size()
	_print_table("Fight by fight (carried over; deaths and stress are per fight)", rows)
	var runs: float = float(maxi(int(_opts["runs"]), 1))
	print("**Cleared the boss: %.1f%%** of %d chains (heroes lost on a clear: %.2f).\n" % [
		100.0 * cleared / runs, int(_opts["runs"]), float(deaths_on_clear) / float(maxi(cleared, 1))])


## The chain's starting order again, the fallen at the back.
func _line_up(party: Array) -> void:
	var order: Array = _template.map(func(h): return int(h["uid"]))
	party.sort_custom(func(a, b):
		if bool(a.get("dead", false)) != bool(b.get("dead", false)):
			return not bool(a.get("dead", false))
		return order.find(int(a["uid"])) < order.find(int(b["uid"])))


func _parse_args() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var k: int = 0
	while k < a.size():
		var flag: String = a[k]
		var val: String = a[k + 1] if k + 1 < a.size() else ""
		match flag:
			"--party":
				_opts["party"] = Array(val.split(",", false)).map(func(x): return str(x).strip_edges())
				k += 1
			"--bring":
				_opts["bring"] = Array(val.split(",", false)).map(func(x): return str(x).strip_edges())
				k += 1
			"--spec":
				_opts["spec"] = Array(val.split(",", false)).map(func(x): return str(x).strip_edges())
				k += 1
			"--gear":
				_opts["gear"] = true
			"--season":
				load("res://scripts/domain/modifiers.gd").set_override([val])
				k += 1
			"--no-retreat":
				_opts["no-retreat"] = true
			"--reform":
				_opts["reform"] = true
			"--runs", "--seed", "--chain", "--light", "--log-long", "--level", "--ranks", "--act", "--killed":
				_opts[flag.trim_prefix("--")] = int(val)
				k += 1
			"--node", "--policy", "--region", "--difficulty", "--bonds", "--ghosts":
				_opts[flag.trim_prefix("--")] = val
				k += 1
			"--set", "--wear":
				_opts[flag.trim_prefix("--")].append(val)
				k += 1
			"--log":
				_opts["log"] = true
			_:
				push_warning("sim_combat: unknown option %s" % flag)
		k += 1


# --- One fight --------------------------------------------------------------------------

func _squad_for(kind: String) -> Dictionary:
	match kind:
		"boss":
			var boss: String = str(_gen.get("boss_enemy_id", ""))
			return {"enemy_ids": [boss] + Array(_gen.get("boss_escort", [])), "is_boss": true}
		"roaming":
			var rm: Dictionary = _gen.get("roaming", {})
			return {"enemy_ids": [str(rm.get("enemy_id", ""))] + Array(rm.get("escort", [])), "is_elite": true}
		"elite":
			var lead: String = MapGeneratorScript._pick(_gen.get("elite_pool", []), _rng)
			return {"enemy_ids": MapGeneratorScript._squad(lead, _gen, _rng), "is_elite": true}
		_:
			var lead2: String = MapGeneratorScript._pick(_gen.get("enemy_pool", []), _rng)
			return {"enemy_ids": MapGeneratorScript._squad(lead2, _gen, _rng)}


func _fight(kind: String, party: Array) -> Dictionary:
	_gs.party = party
	_gs.mission_light = _light0
	var purse: int = _gs.colones
	var nd: Dictionary = _squad_for(kind)
	nd["type"] = "combat"
	_gs.mission_nodes_index["sim"] = nd
	_gs.build_combat_context_for_node("sim")
	var squad: Array = _gs.combat_context["enemies"]
	# Per-hero state before the fight (chains carry it over), keyed by uid.
	var before: Dictionary = {}
	var stress0: int = 0
	var hp0: int = 0
	var hpmax: int = 0
	for h in party:
		before[int(h["uid"])] = {"dead": bool(h.get("dead", false)), "borde": bool(h.get("al_borde", false)),
			"broke": str(h.get("affliction_id", "")) + str(h.get("virtud_id", "")) != ""}
		stress0 += int(h.get("stress", 0))
		hp0 += int(h.get("hp", 0))
		hpmax += int(h.get("hp_max", 1))
	_buffer.clear()
	var won: Array = [false]
	var fled: Array = [false]
	var on_over := func(v: bool): won[0] = v
	var on_fled := func(): fled[0] = true
	_cc.combat_over.connect(on_over)
	_cc.combat_fled.connect(on_fled)
	# Luz tiers (P1-17): the same surprise roll the game makes when a fight starts.
	var surprise: String = str(_gs.combat_context.get("surprise", ""))
	_cc.enemy_spawner = func(e: Dictionary): return SimUnit.new(e)
	_cc.start(party, squad, party.map(func(h): return SimUnit.new(h)), squad.map(func(e): return SimUnit.new(e)),
		bool(nd.get("is_elite", false)), bool(nd.get("is_boss", false)), surprise == "party", surprise == "enemies")
	var went_borde: Dictionary = {}
	_note_borde(party, before, went_borde)
	var actions: int = 0
	var stalled: bool = false
	while _cc.is_running():
		var hero: Dictionary = _cc.active_hero()
		if hero.is_empty():
			push_error("sim_combat: the fight is running but no hero is up")
			break
		if int(_cc._round) > MAX_ROUNDS:
			stalled = true
			break
		_act(hero)
		actions += 1
		_note_borde(party, before, went_borde)
	_paid += purse - int(_gs.colones)
	for e in squad:
		if e.has("account") and e.get("dead", false):
			_ghosts["settled" if e.get("settled", false) else "killed"] += 1
	_cc.combat_over.disconnect(on_over)
	_cc.combat_fled.disconnect(on_fled)
	if stalled:
		_cc._ended = true
	if int(_opts["log-long"]) > 0 and not _long_printed and int(_cc._round) > int(_opts["log-long"]):
		_long_printed = true
		print("### First %s fight over %d rounds (%d rounds, %s)\n" % [kind, int(_opts["log-long"]), int(_cc._round), "stalled" if stalled else ("won" if won[0] else "lost")])
		print("\n".join(_buffer))
		print("")
	var r := {"leader": str(nd["enemy_ids"][0]), "won": won[0] and not stalled, "stalled": stalled, "fled": fled[0],
		"rounds": int(_cc._round), "actions": actions, "stress": 0, "max_stress": 0, "deaths": 0,
		"borde": went_borde.size(), "breaks": 0, "hp_lost": 0.0}
	var stress1: int = 0
	var hp1: int = 0
	for h in party:
		stress1 += int(h.get("stress", 0))
		hp1 += int(h.get("hp", 0))
		r["max_stress"] = maxi(int(r["max_stress"]), int(h.get("stress", 0)))
		if bool(h.get("dead", false)) and not before[int(h["uid"])]["dead"]:
			r["deaths"] += 1
		if str(h.get("affliction_id", "")) + str(h.get("virtud_id", "")) != "" and not before[int(h["uid"])]["broke"]:
			r["breaks"] += 1
	r["stress"] = stress1 - stress0
	r["hp_lost"] = float(hp0 - hp1) / float(maxi(hpmax, 1))
	return r


## Heroes who fell Al Borde (or died) during this fight; not those already Al Borde.
func _note_borde(party: Array, before: Dictionary, seen: Dictionary) -> void:
	for h in party:
		if before[int(h["uid"])]["borde"] or before[int(h["uid"])]["dead"]:
			continue
		if bool(h.get("al_borde", false)) or bool(h.get("dead", false)):
			seen[int(h["uid"])] = true


# --- Hero policy ----------------------------------------------------------------------

func _act(hero: Dictionary) -> void:
	_policy.act(hero)


# --- Stats ------------------------------------------------------------------------------

func _new_stats(label: String) -> Dictionary:
	return {"label": label, "n": 0, "wins": 0, "stalls": 0, "rounds": 0, "actions": 0, "stress": 0,
		"max_stress": 0, "deaths": 0, "death_fights": 0, "borde": 0, "breaks": 0, "hp_lost": 0.0, "fled": 0}


func _add(s: Dictionary, r: Dictionary) -> void:
	s["n"] += 1
	s["wins"] += 1 if r["won"] else 0
	s["stalls"] += 1 if r["stalled"] else 0
	s["fled"] += 1 if r["fled"] else 0
	s["rounds"] += r["rounds"]
	s["actions"] += r["actions"]
	s["stress"] += r["stress"]
	s["max_stress"] += r["max_stress"]
	s["deaths"] += r["deaths"]
	s["death_fights"] += 1 if r["deaths"] > 0 else 0
	s["borde"] += r["borde"]
	s["breaks"] += r["breaks"]
	s["hp_lost"] += r["hp_lost"]


func _print_table(title: String, rows: Array) -> void:
	print("### %s\n" % title)
	print("| Room | Fights | Win % | Rounds | Hero actions | Party stress + | Top hero stress (end) | Deaths | Fights with a death % | Fell Al Borde | Quebranto/Virtud | PV lost % |")
	print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
	for s in rows:
		var n: float = float(maxi(int(s["n"]), 1))
		print("| %s | %d | %.1f | %.1f | %.1f | %.1f | %.1f | %.2f | %.1f | %.2f | %.2f | %.0f |" % [
			s["label"], s["n"], 100.0 * s["wins"] / n, s["rounds"] / n, s["actions"] / n, s["stress"] / n,
			s["max_stress"] / n, s["deaths"] / n, 100.0 * s["death_fights"] / n, s["borde"] / n,
			s["breaks"] / n, 100.0 * s["hp_lost"] / n])
	print("\nStalls (over %d rounds, counted as losses): %d. Retreats (P5-04; not a win, the chain ends): %d.\n" % [MAX_ROUNDS,
		rows.reduce(func(acc, s): return acc + int(s["stalls"]), 0), rows.reduce(func(acc, s): return acc + int(s["fled"]), 0)])
