extends RefCounted

## Class unlocks (P6-24, doc 03 "Unlock and Progression Notes"): 8 classes are open from the
## start; the rest open from region clears and building upgrade milestones. Each class row in
## data/heroes.json has `unlock`:
##   {}                                               open from the start
##   {"cleared": [region ids]} / {"cleared_any": [...]} / {"cleared_count": N}   as in regions.json
##   {"upgrade": {"building": id, "track": id, "level": N}}   a building upgrade bought to level N
## Nothing new is saved: unlocks are worked out from GameState.regions_cleared and
## GameState.building_levels, both already in the save. Heroes already in the roster stay.
## Pure rules; GameState decides who appears at the Terminal de Buses.

const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const BuildingUpgradesScript := preload("res://scripts/domain/building_upgrades.gd")
const TOWN_PATH := "res://data/town.json"

static var _town_names: Dictionary = {}


static func is_unlocked(row: Dictionary, cleared: Dictionary, levels: Dictionary) -> bool:
	var u = row.get("unlock", {})
	if not u is Dictionary or u.is_empty():
		return true
	if not RegionProgressScript.is_unlocked({"unlock": _region_part(u)}, cleared):
		return false
	var up = u.get("upgrade", null)
	if up is Dictionary:
		var lv: int = BuildingUpgradesScript.level(levels, str(up.get("building", "")), str(up.get("track", "")))
		if lv < int(up.get("level", 1)):
			return false
	return true


## Why a class isn't at the Terminal yet (Spanish), "" when it is.
## `name_of` / `boss_of` map a region id to its name / boss name (as for regions).
static func lock_reason(row: Dictionary, cleared: Dictionary, levels: Dictionary, name_of: Callable, boss_of: Callable) -> String:
	if is_unlocked(row, cleared, levels):
		return ""
	var u: Dictionary = row.get("unlock", {})
	var parts: PackedStringArray = PackedStringArray()
	var region: Dictionary = {"unlock": _region_part(u)}
	if not RegionProgressScript.is_unlocked(region, cleared):
		parts.append_array(RegionProgressScript.lock_parts(region, cleared, name_of, boss_of))
	var up = u.get("upgrade", null)
	if up is Dictionary:
		var b: String = str(up.get("building", ""))
		var t: String = str(up.get("track", ""))
		var need: int = int(up.get("level", 1))
		if BuildingUpgradesScript.level(levels, b, t) < need:
			var tr: Dictionary = BuildingUpgradesScript.track(b, t)
			var where: String = "%s (%s)" % [str(tr.get("name", t)), building_name(b)]
			parts.append((I18n.t("comprar %s") % [where]) if need <= 1 else (I18n.t("subir %s a nivel %d") % [where, need]))
	return I18n.t("Llega al %s.") % [I18n.t(" y ").join(parts)]


## A town building's name from data/town.json ("Feria Nocturna"); the id if it isn't there.
static func building_name(building_id: String) -> String:
	if _town_names.is_empty():
		var f := FileAccess.open(TOWN_PATH, FileAccess.READ)
		var d = I18n.keep(JSON.parse_string(f.get_as_text()) if f != null else null, TOWN_PATH, "class_unlocks")
		for b in (d.get("buildings", []) if d is Dictionary else []):
			if b is Dictionary:
				_town_names[str(b.get("id", ""))] = b  # the row: its name follows the language (P7-05b)
	return str(_town_names[building_id].get("name", building_id)) if _town_names.has(building_id) else building_id


static func _region_part(u: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in ["cleared", "cleared_any", "cleared_count"]:
		if u.has(k):
			out[k] = u[k]
	return out
