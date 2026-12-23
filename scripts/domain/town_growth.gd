extends RefCounted

## How the town looks as the campaign goes (P9-42, doc 02 §1.1): a building is run-down,
## repaired or thriving by the share of its upgrade levels already bought
## (balance.json town.*_share), and the plaza gets lights, papel picado and people as regions
## are cleared (data/town_growth.json `decor`). All of it follows what is already saved:
## nothing here is stored, and nothing here changes a rule.

const PATH := "res://data/town_growth.json"
const BalanceScript := preload("res://scripts/domain/balance.gd")
const UpgradesScript := preload("res://scripts/domain/building_upgrades.gd")
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")

const RUNDOWN := "rundown"
const REPAIRED := "repaired"
const THRIVING := "thriving"
const STATES: Array[String] = [RUNDOWN, REPAIRED, THRIVING]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
		else:
			push_error("town_growth.json: missing or invalid")
	return _data


## {done, of}: upgrade levels bought at `bid`. A building without upgrades (the Cementerio)
## follows the campaign: regular regions cleared.
static func progress(bid: String, levels: Dictionary, cleared: Dictionary) -> Dictionary:
	var done: int = 0
	var of: int = 0
	for t in UpgradesScript.tracks(bid):
		done += UpgradesScript.level(levels, bid, str(t.get("id", "")))
		of += UpgradesScript.max_level(t)
	if of == 0:
		return {"done": regions_cleared(cleared), "of": regular_regions().size()}
	return {"done": done, "of": of}


static func state_of(bid: String, levels: Dictionary, cleared: Dictionary) -> String:
	var p: Dictionary = progress(bid, levels, cleared)
	return state_at(int(p["done"]), int(p["of"]))


static func state_at(done: int, of: int) -> String:
	if of <= 0:
		return REPAIRED
	if done >= needed(THRIVING, of):
		return THRIVING
	return REPAIRED if done >= needed(REPAIRED, of) else RUNDOWN


## How many of `of` levels a state asks for (never 0: the first purchase is always seen as one).
static func needed(state: String, of: int) -> int:
	match state:
		REPAIRED:
			return maxi(1, ceili(BalanceScript.num("town.repaired_share") * of - 0.001))  # structural
		THRIVING:
			return maxi(1, ceili(BalanceScript.num("town.thriving_share") * of - 0.001))  # structural
	return 0


## The next state up, "" at the top.
static func next_state(state: String) -> String:
	var i: int = STATES.find(state)
	return STATES[i + 1] if i >= 0 and i + 1 < STATES.size() else ""


## Every region with a boss memory of its own: all but the final arc's and the unfinished ones.
static func regular_regions() -> Array:
	return RegionProgressScript.entries().filter(func(e): return not bool(e.get("final", false)) and not bool(e.get("wip", false))).map(func(e): return str(e.get("id", "")))


static func regions_cleared(cleared: Dictionary) -> int:
	var n: int = 0
	for id in regular_regions():
		if RegionProgressScript.is_cleared(cleared, id):
			n += 1
	return n


## The rows of `decor` shown with `count` regions cleared, in order.
static func decor(count: int) -> Array:
	return data().get("decor", []).filter(func(d): return int(d.get("regions", 1)) <= count)


## The name of a state, for the player.
static func state_name(state: String) -> String:
	match state:
		RUNDOWN:
			return I18n.t("Venido a menos")
		REPAIRED:
			return I18n.t("En pie")
		THRIVING:
			return I18n.t("En su mejor momento")
	return ""


## What the town says when a building gets there.
static func change_line(state: String) -> String:
	match state:
		REPAIRED:
			return I18n.t("Ya no se cae a pedazos: está otra vez en pie.")
		THRIVING:
			return I18n.t("Pintura nueva, flores y todas las luces encendidas.")
	return ""


## "Aspecto: venido a menos. Con 2 mejoras más queda en pie." for the building's page.
static func progress_line(bid: String, levels: Dictionary, cleared: Dictionary) -> String:
	var p: Dictionary = progress(bid, levels, cleared)
	var st: String = state_at(int(p["done"]), int(p["of"]))
	var line: String = I18n.t("Aspecto del edificio: %s.") % state_name(st).to_lower()
	var up: String = next_state(st)
	if up != "":
		var left: int = needed(up, int(p["of"])) - int(p["done"])
		line += " " + I18n.tn("Con %d mejora más: %s.", "Con %d mejoras más: %s.", left) % [left, state_name(up).to_lower()]
	return line
