extends RefCounted

## Hero resolve level 0–6 (experience). Data: data/progression.json. Spec: docs/01 §6.
## - Resolve XP is earned only by completing an expedition (fleeing or dying earns none).
## - Each level adds status resistances (resist_per_level).
## - Expedition difficulty gates who goes: heroes above max_level refuse; heroes below
##   min_level are under-leveled (start stress + extra stress taken for the whole mission).

const DATA_PATH := "res://data/progression.json"
const BalanceScript := preload("res://scripts/domain/balance.gd")
const MAX_LEVEL := 6

static var _data: Dictionary = {}
## Modo Pura Vida (DD Radiant): faster XP curve, heroes accept easier expeditions.
## GameState keeps this in sync with its saved radiant_mode.
static var radiant: bool = false


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "resolve_system")  # P7-05b: texts in the current language
	return _data


static func cfg() -> Dictionary:
	return data().get("resolve", {})


static func thresholds() -> Array:
	if radiant:
		return BalanceScript.req(cfg(), "xp_thresholds_radiant", "progression.json")
	return BalanceScript.req(cfg(), "xp_thresholds", "progression.json")


static func level_name(level: int) -> String:
	var names: Array = cfg().get("level_names", [])
	var l: int = clampi(level, 0, MAX_LEVEL)
	return str(names[l]) if l < names.size() else I18n.t("Nivel %d") % l


static func xp_for_level(level: int) -> int:
	var t: Array = thresholds()
	return int(t[clampi(level, 0, t.size() - 1)])


static func level_for_xp(xp: int) -> int:
	var lvl: int = 0
	var t: Array = thresholds()
	for i in t.size():
		if xp >= int(t[i]):
			lvl = i
	return mini(lvl, MAX_LEVEL)


## {"current", "needed"}: XP inside the current level and the size of that level (both 1 at max).
static func progress(hero: Dictionary) -> Dictionary:
	var lvl: int = int(hero.get("resolve_level", 0))
	if lvl >= MAX_LEVEL:
		return {"current": 1, "needed": 1}
	var floor_xp: int = xp_for_level(lvl)
	return {"current": int(hero.get("resolve_xp", 0)) - floor_xp, "needed": xp_for_level(lvl + 1) - floor_xp}


## Status resistance points this hero's level adds to one category.
static func resist_bonus(level: int, category: String) -> int:
	return int(cfg().get("resist_per_level", {}).get(category, 0)) * clampi(level, 0, MAX_LEVEL)


## Adds XP, levels up if a threshold is crossed. Returns {xp_gained, level_before, level_after}.
## Stats from the level (resistances) are applied by GameState.recompute_stats.
static func grant_xp(hero: Dictionary, amount: int) -> Dictionary:
	var before: int = int(hero.get("resolve_level", 0))
	var cap: int = xp_for_level(MAX_LEVEL)
	hero["resolve_xp"] = mini(int(hero.get("resolve_xp", 0)) + maxi(amount, 0), cap)
	var after: int = maxi(level_for_xp(int(hero["resolve_xp"])), before)
	hero["resolve_level"] = after
	return {"xp_gained": amount, "level_before": before, "level_after": after}


# --- Expedition difficulty --------------------------------------------------------

static func difficulties() -> Array:
	return data().get("difficulties", [])


static func difficulty(id: String) -> Dictionary:
	for d in difficulties():
		if str(d.get("id", "")) == id:
			return d
	var all: Array = difficulties()
	return all[0] if not all.is_empty() else {"id": "aprendiz", "name": I18n.t("Aprendiz"), "level": 1, "min_level": 0, "max_level": 2, "xp": 4}


## The picked difficulty applied to a region (region_level from the region JSON, doc 05 §4).
## Same keys as a difficulty, plus "region_level"; level, min_level and max_level move up by
## the region level (capped at MAX_LEVEL; min_level also at the difficulty's min_level_cap) and
## enemies (PV, damage, stress), pay and XP grow per region level. region_mods (P7-07) is the
## region file's difficulty_mods: {difficulty id: {enemy_hp | enemy_dmg | enemy_stress: factor}},
## applied on top, so one region's tier can be tuned without moving every other region.
static func expedition(diff_id: String, region_level: int, region_mods: Dictionary = {}) -> Dictionary:
	var d: Dictionary = difficulty(diff_id).duplicate()
	var rl: int = maxi(region_level, 0)
	# P6-52: a difficulty may override region_scaling keys (Aprendiz grows faster with the
	# region than the shared values, which Veterano and Campeón keep).
	var rs: Dictionary = (data().get("region_scaling", {}) as Dictionary).duplicate()
	if d.get("region_scaling", null) is Dictionary:
		rs.merge(d["region_scaling"], true)
	d["region_level"] = rl
	for k in ["level", "min_level", "max_level"]:
		d[k] = mini(int(d.get(k, 0)) + rl, MAX_LEVEL)
	# P6-52 (owner 2026-12-19): min_level_cap keeps a late region's minimum reachable (Veterano
	# in the Ruinas asks for level 5, not the level-6 maximum).
	if d.has("min_level_cap"):
		d["min_level"] = mini(int(d["min_level"]), int(d["min_level_cap"]))
	# P7-07: max_level_cap does the same for the top, so heroes who outgrow a tier refuse it
	# in every region (level 6 refuses Veterano in the Pueblo and the Ruinas and moves up).
	if d.has("max_level_cap"):
		d["max_level"] = mini(int(d["max_level"]), int(d["max_level_cap"]))
	if radiant:
		d["max_level"] = mini(int(d["max_level"]) + int(BalanceScript.req(cfg(), "radiant_extra_levels", "progression.json")), MAX_LEVEL)
	# P6-52: min_enemy_region_level scales a high difficulty's enemies as if the region were at
	# least that deep (Campeón in the Sótanos is not a walk); levels, rewards and XP keep rl.
	var erl: int = maxi(rl, int(d.get("min_enemy_region_level", 0)))
	d["enemy_hp"] = float(d.get("enemy_hp", 1.0)) * (1.0 + float(rs.get("enemy_hp", 0.0)) * erl)
	d["enemy_dmg"] = float(d.get("enemy_dmg", 1.0)) * (1.0 + float(rs.get("enemy_dmg", 0.0)) * erl)
	d["enemy_stress"] = float(d.get("enemy_stress", 1.0)) * (1.0 + float(rs.get("enemy_stress", 0.0)) * erl)
	d["enemy_accuracy"] = int(d.get("enemy_accuracy", 0)) + int(rs.get("enemy_accuracy", 0)) * erl
	d["enemy_resist"] = int(d.get("enemy_resist", 0)) + int(rs.get("enemy_resist", 0)) * erl
	var rm = region_mods.get(str(d.get("id", diff_id)), null)
	if rm is Dictionary:
		for k in ["enemy_hp", "enemy_dmg", "enemy_stress"]:
			d[k] = float(d[k]) * float(rm.get(k, 1.0))
	d["reward"] = float(d.get("reward", 1.0)) * (1.0 + float(rs.get("reward", 0.0)) * rl)
	d["xp"] = int(BalanceScript.req(d, "xp", "progression.json difficulty")) + int(rs.get("xp", 0)) * rl
	return d


## True if the hero is too seasoned for this difficulty and refuses to go.
static func refuses(hero: Dictionary, diff: Dictionary) -> bool:
	return int(hero.get("resolve_level", 0)) > int(diff.get("max_level", MAX_LEVEL))


## Levels the hero is short of the difficulty's min_level (0 = fine).
static func underlevel(hero: Dictionary, diff: Dictionary) -> int:
	return maxi(int(diff.get("min_level", 0)) - int(hero.get("resolve_level", 0)), 0)


static func underlevel_start_stress(levels: int) -> int:
	return int(BalanceScript.req(cfg(), "underlevel_start_stress", "progression.json")) * levels


static func underlevel_stress_pct(levels: int) -> int:
	return int(BalanceScript.req(cfg(), "underlevel_stress_pct", "progression.json")) * levels
