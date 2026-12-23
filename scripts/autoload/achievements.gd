extends Node

## Logros (P9-82): what the player has done in any campaign. The list is data/achievements.json,
## the rules scripts/domain/achievements.gd; unlocked ones live in user://records.json (`Records`,
## key "achievements": {id: {date, week}}), so they outlast campaigns and are shared by the slots.
##   Achievements.check("fight", {…})   the end of a fight or an expedition, with its own facts
##   Achievements.check_soon()          the town changed (one check per frame, however many calls)
## Each check looks at every achievement still locked, so an old save gets what it already earned
## the first time its town opens. Off in `-s` runs (a test sets `enabled`) and while the dev
## menu's endless money is on.
##
## A store's achievements connect to `unlocked(id, store_id)`; `sync()` emits it again for all of
## them, for a store that starts later or was offline.

signal unlocked(id: String, store_id: String)

const AchievementsScript := preload("res://scripts/domain/achievements.gd")
const BestiaryScript := preload("res://scripts/domain/bestiary.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const StoryScript := preload("res://scripts/domain/story.gd")
const UpgradesScript := preload("res://scripts/domain/building_upgrades.gd")
const GearRanksScript := preload("res://scripts/domain/gear_ranks.gd")
const ItemSetsScript := preload("res://scripts/domain/item_sets.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")
const ToastScript := preload("res://scripts/ui/achievement_toast.gd")

const KEY := "achievements"
const TOP_DIFFICULTY := "campeon"

var enabled: bool = true
var _queued: bool = false


func _ready() -> void:
	enabled = not SaveService.is_script_run()


## {id: {date, week}} of the unlocked ones (a copy).
func done() -> Dictionary:
	var d: Variant = Records.get_record(KEY, {})
	return d if d is Dictionary else {}


func check_soon() -> void:
	if enabled and not _queued:
		_queued = true
		_check_town.call_deferred()


func _check_town() -> void:
	_queued = false
	check("town")


## Unlocks what this moment's facts and the campaign's earn, shows the notice and returns the ids.
func check(moment: String, facts: Dictionary = {}) -> Array:
	if not enabled or GameState.dev_infinite_money:
		return []
	var have: Dictionary = done()
	if have.size() >= AchievementsScript.all().size():
		return []
	var f: Dictionary = campaign_facts()
	f.merge(facts, true)
	f["moment"] = moment
	var ids: Array = AchievementsScript.newly(have, f)
	if ids.is_empty():
		return []
	for id in ids:
		have[id] = {"date": Time.get_date_string_from_system(), "week": GameState.week}
	Records.set_record(KEY, have)
	for id in ids:
		_announce(id)
	ToastScript.show_ids(get_tree(), ids)
	return ids


func sync() -> void:
	for id in done():
		if not AchievementsScript.by_id(id).is_empty():
			_announce(id)


func _announce(id: String) -> void:
	unlocked.emit(id, str(AchievementsScript.by_id(id).get("store_id", "")))


## The facts of a won fight, for check("fight", …).
func fight_facts(combat: Node, light: int, roaming_killed: bool) -> Dictionary:
	var alive: Array = GameState.party.filter(func(h): return h is Dictionary and not h.get("dead", false))
	return {
		"boss": bool(combat.is_boss), "roaming": roaming_killed, "rounds": combat.round_number(), "light": light,
		"living": alive.size(), "at_borde": alive.filter(func(h): return bool(h.get("al_borde", false))).size(),
	}


## The facts of an expedition that just ended, for check("expedition", …).
func expedition_facts(result: String) -> Dictionary:
	var here: Array = GameState.party.filter(func(h): return h is Dictionary)
	return {
		"result": result, "difficulty": str(GameState.mission_difficulty.get("id", "")),
		"rooms": GameState.visited_node_ids.size(), "camps": int(GameState.mission_ledger.get("camps", 0)),
		"deaths": here.filter(func(h): return bool(h.get("dead", false))).size(),
		"virtues": here.filter(func(h): return str(h.get("virtud_id", "")) != "" and not h.get("dead", false)).size(),
	}


## What the running campaign shows at any moment. "…_left" counts what is missing, so a new
## region, class or upgrade raises the bar by itself.
func campaign_facts() -> Dictionary:
	var rec: Dictionary = GameState.records
	var flags: Dictionary = GameState.story_flags
	var out: Dictionary = {
		"week": GameState.week, "colones": GameState.colones, "victories": RecordsScript.total(rec, "objective"),
		"fallen": RecordsScript.dead_count(rec), "flowers": not (rec.get("flowers", {}) as Dictionary).is_empty(),
		"key": StoryScript.key_complete(flags), "won": GameState.campaign_won(),
		"ending": str(StoryScript.chosen_ending(flags).get("id", "")),
		"classes_left": GameState._heroes_by_id.size() - GameState.unlocked_class_ids().size(),
	}
	var champion_left: int = 0
	for r in RegionProgressScript.entries():
		if bool(r.get("final", false)) or bool(r.get("wip", false)):
			continue
		var id: String = str(r["id"])
		out["cleared_" + id] = RegionProgressScript.is_cleared(GameState.regions_cleared, id)
		var wins: Variant = GameState.regions_cleared.get(id, {})
		if not (wins is Dictionary and int(wins.get(TOP_DIFFICULTY, 0)) > 0):
			champion_left += 1
	out["champion_left"] = champion_left
	out["memories_left"] = StoryScript.data().get("fragments", []) \
		.filter(func(f): return not flags.get(StoryScript.fragment_flag(str(f.get("region", ""))), false)).size()
	var full: int = 0
	var ids: Array = UpgradesScript.building_ids()
	for b in ids:
		if UpgradesScript.tracks(b).all(func(t): return UpgradesScript.level(GameState.building_levels, b, str(t["id"])) >= UpgradesScript.max_level(t)):
			full += 1
	out["buildings_full"] = full
	out["buildings_left"] = ids.size() - full
	out.merge(_hero_facts())
	var known: Dictionary = rec.get("bestiary", {})
	out["bestiary_seen"] = known.size()
	out["bestiary_full"] = known.keys().filter(func(id): return BestiaryScript.complete(rec, GameState.enemy_data(id))).size()
	return out


## The best any living hero has got (how far the nearest one still is).
func _hero_facts() -> Dictionary:
	var top: int = ResolveSystemScript.thresholds().size() - 1
	var levels: int = top
	var gear: int = GearRanksScript.max_rank()
	var skills: int = GameState._skills_by_id.size()
	var sets: int = 0
	for h in GameState.roster:
		if not h is Dictionary or h.get("dead", false):
			continue
		levels = mini(levels, top - int(h.get("resolve_level", 0)))
		for kind in ["weapon", "armor"]:
			gear = mini(gear, GearRanksScript.max_rank() - GearRanksScript.rank(h, kind))
		var t: Dictionary = GameState._heroes_by_id.get(str(h.get("hero_id", "")), {})
		var all_skills: Array = t.get("skill_ids", []) + t.get("extra_skill_ids", [])
		skills = mini(skills, all_skills.filter(func(s): return not (h.get("skill_known", []) as Array).has(s)).size())
		sets = maxi(sets, ItemSetsScript.active(GameState.worn_items(h)).size())
	return {"levels_left": levels, "gear_left": gear, "skills_left": skills, "sets_worn": sets}
