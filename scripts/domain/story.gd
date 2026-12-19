extends RefCounted

## Narrative chapters (P6-40, doc 05 §5): the Diario del abuelo (a prologue letter, one memory
## per region boss), the chapter the campaign is in, and the enemy mutations that spread to
## regions already cleared after each boss falls. Data: data/story.json. Pure rules; GameState
## owns story_flags (which memories were found) and journal_read.

const DATA_PATH := "res://data/story.json"
## Enemy stats a mutation may change. hp_pct and dmg_pct are percentages.
const MOD_KEYS := ["hp_pct", "dmg_pct", "speed", "dodge", "prot"]
## Story flags of the final arc (P6-42).
const FINALE_PENDING_FLAG := "finale_pending"
const CAMPAIGN_WON_FLAG := "campaign_won"
const PACT_ENDED_FLAG := "pact_ended"

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f != null else null
		_cache = I18n.keep(d, DATA_PATH, "story") if d is Dictionary else {}  # P7-05b
	return _cache


static func fragment_flag(region_id: String) -> String:
	return "frag_" + region_id


## The memory a region's boss leaves ({} if none).
static func fragment_for_region(region_id: String) -> Dictionary:
	for f in data().get("fragments", []):
		if f is Dictionary and str(f.get("region", "")) == region_id:
			return f
	return {}


static func mutation_for_region(region_id: String) -> Dictionary:
	for m in data().get("mutations", []):
		if m is Dictionary and str(m.get("region", "")) == region_id:
			return m
	return {}


## The chapter for this many regions cleared: the last one whose at_clears is reached.
static func chapter_for(cleared_count: int) -> Dictionary:
	var out: Dictionary = {}
	for c in data().get("chapters", []):
		if c is Dictionary and int(c.get("at_clears", 0)) <= cleared_count:
			out = c
	return out


## Diary entries in order: the prologue, then one per region boss (in data order).
## Each: {id, title, date, text, region, found}; a memory not found yet has found false.
static func entries(flags: Dictionary) -> Array:
	var out: Array = []
	var p = data().get("prologue", {})
	if p is Dictionary and not p.is_empty():
		var e: Dictionary = p.duplicate()
		e["region"] = ""
		e["found"] = true
		out.append(e)
	for f in data().get("fragments", []):
		if f is Dictionary:
			var e: Dictionary = f.duplicate()
			e["found"] = bool(flags.get(fragment_flag(str(f.get("region", ""))), false))
			out.append(e)
	# P6-42: the ending the heir chose closes the diary.
	var end: Dictionary = chosen_ending(flags)
	if not end.is_empty():
		out.append({"id": "final_" + str(end.get("id", "")), "title": str(end.get("title", "")), "date": str(finale().get("epilogue_title", "")),
			"text": str(end.get("text", "")), "region": str(finale().get("region", "")), "found": true})
	return out


## Mutations in force for enemies of a region: none unless the region is already cleared;
## then one per region whose boss has fallen. `is_cleared` maps a region id to bool.
## An ending that breaks the pact (P6-42, end_mutations) ends them everywhere.
static func active_mutations(region_id: String, is_cleared: Callable, flags: Dictionary = {}) -> Array:
	if region_id == "" or not bool(is_cleared.call(region_id)) or bool(flags.get(PACT_ENDED_FLAG, false)):
		return []
	var out: Array = []
	for m in data().get("mutations", []):
		if m is Dictionary and bool(is_cleared.call(str(m.get("region", "")))):
			out.append(m)
	return out


## Applies the mutations that fit this enemy's family to it (in place). Returns their names.
static func apply_mutations(enemy: Dictionary, mutations: Array) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for m in mutations:
		if str(m.get("family", "")) != str(enemy.get("family", "")):
			continue
		var mods: Dictionary = m.get("mods", {})
		if mods.has("hp_pct"):
			enemy["hp_max"] = maxi(int(ceil(float(enemy.get("hp_max", 1)) * (1.0 + float(mods["hp_pct"]) / 100.0))), 1)
			enemy["hp"] = enemy["hp_max"]
		if mods.has("dmg_pct"):
			enemy["dmg_mult"] = float(enemy.get("dmg_mult", 1.0)) * (1.0 + float(mods["dmg_pct"]) / 100.0)
		for k in ["speed", "dodge", "prot"]:
			if mods.has(k):
				enemy[k] = int(enemy.get(k, 0)) + int(mods[k])
		names.append(str(m.get("name", "")))
	if not names.is_empty():
		enemy["mutations"] = names
	return names


# --- Portal key (P6-41, doc 05 §5) ------------------------------------------------------

static func portal() -> Dictionary:
	var p = data().get("portal", {})
	return p if p is Dictionary else {}


static func component_flag(component_id: String) -> String:
	return "comp_" + component_id


static func components() -> Array:
	return portal().get("components", [])


## The components a boss kill in `region_id` on `difficulty_id` earns. `difficulty_ids` is the
## difficulty order (easiest first); a component needs its min_difficulty or a harder one.
static func components_for_clear(region_id: String, difficulty_id: String, difficulty_ids: Array) -> Array:
	var at: int = difficulty_ids.find(difficulty_id)
	var out: Array = []
	for c in components():
		if c is Dictionary and (c.get("regions", []) as Array).has(region_id) \
				and at >= 0 and at >= difficulty_ids.find(str(c.get("min_difficulty", ""))):
			out.append(c)
	return out


static func key_complete(flags: Dictionary) -> bool:
	var comps: Array = components()
	return not comps.is_empty() and comps.all(func(c): return bool(flags.get(component_flag(str(c.get("id", ""))), false)))


## The final arc opens with the key and enough region bosses beaten.
static func final_arc_open(flags: Dictionary, cleared_count: int) -> bool:
	return key_complete(flags) and cleared_count >= int(portal().get("clears_needed", 0))


# --- Final arc (P6-42, doc 05 §3.3) -------------------------------------------------------

static func finale() -> Dictionary:
	var f = data().get("finale", {})
	return f if f is Dictionary else {}


## The final-arc region id ("" if the data has none).
static func finale_region() -> String:
	return str(finale().get("region", ""))


static func acts() -> Array:
	return finale().get("acts", [])


static func act_flag(act_id: String) -> String:
	return "porton_" + act_id


## Index of the next act to fight (acts().size() once every act is beaten).
static func next_act_index(flags: Dictionary) -> int:
	var all: Array = acts()
	for k in all.size():
		if not bool(flags.get(act_flag(str(all[k].get("id", ""))), false)):
			return k
	return all.size()


## The next act ({} once every act is beaten).
static func next_act(flags: Dictionary) -> Dictionary:
	var k: int = next_act_index(flags)
	return acts()[k] if k < acts().size() else {}


## A copy of the final region with the next act's boss in its boss room and its name on the
## expedition (GameState.start_mission). Other regions come back unchanged.
static func region_for_act(region: Dictionary, flags: Dictionary) -> Dictionary:
	var act: Dictionary = next_act(flags)
	if str(region.get("region_id", "")) != finale_region() or act.is_empty():
		return region
	var r: Dictionary = region.duplicate(true)
	var gen: Dictionary = r.get("generator", {})
	gen["boss_enemy_id"] = str(act.get("boss_enemy_id", ""))
	gen["boss_escort"] = Array(act.get("boss_escort", [])).duplicate()
	var labels: Dictionary = gen.get("labels", {})
	labels["boss"] = [str(act.get("boss_label", ""))]
	gen["labels"] = labels
	r["generator"] = gen
	r["boss_name"] = str(act.get("boss_name", r.get("boss_name", "")))
	r["name"] = "%s — %s" % [str(r.get("name", "")), str(act.get("title", ""))]
	r["act_id"] = str(act.get("id", ""))
	return r


## Every ending with whether it can be chosen: {id, choice, title, text, hint, available}.
static func endings(flags: Dictionary) -> Array:
	var found: int = 0
	for f in data().get("fragments", []):
		if f is Dictionary and bool(flags.get(fragment_flag(str(f.get("region", ""))), false)):
			found += 1
	var out: Array = []
	for e in finale().get("endings", []):
		if not e is Dictionary:
			continue
		var row: Dictionary = (e as Dictionary).duplicate(true)
		var req: Dictionary = e.get("requires", {})
		row["available"] = found >= int(req.get("memories", 0))
		out.append(row)
	return out


static func ending_flag(ending_id: String) -> String:
	return "ending_" + ending_id


## The ending chosen ({} before the finale).
static func chosen_ending(flags: Dictionary) -> Dictionary:
	for e in finale().get("endings", []):
		if e is Dictionary and bool(flags.get(ending_flag(str(e.get("id", ""))), false)):
			return e
	return {}
