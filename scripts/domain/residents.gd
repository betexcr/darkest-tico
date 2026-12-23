extends RefCounted

## The people who run the town's buildings (P9-41, doc 02 §12.3): who has something new to say
## this week, which lines of a conversation fit the campaign, and what a choice does. Data:
## data/residents.json. Pure functions on one plain dictionary, GameState.residents (saved):
##   heard    ["<resident>.<step>", …]: conversations had, in order
##   chose    {"<resident>.<step>": choice id}
##   last     {resident: week of their last conversation}
##   offers   {week, ids}: who has something new this week (draw())
##   sales    {building id: {week, pct}}: a discount someone gives, for that week only
## `ctx` is what a `when` / `requires` looks at (GameState.resident_ctx()): {week, clears, cleared,
## story, deaths, fallen_last_week, colones, event}.

const BalanceScript := preload("res://scripts/domain/balance.gd")
const DATA_PATH := "res://data/residents.json"

## Where a discount applies, for the button that gives it.
const PLACE_NAMES := {"iglesia": "La Iglesia Vieja", "cantina": "La Cantina", "clinica": "La Clínica y el EBAIS", "pulperia": "La Pulpería", "taller": "El Taller", "feria": "La Feria Nocturna"}  # i18n

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = I18n.keep(parsed if parsed is Dictionary else {}, DATA_PATH, "residents")
	return _data


static func all() -> Array:
	return data().get("residents", [])


static func get_resident(id: String) -> Dictionary:
	for r in all():
		if str(r["id"]) == id:
			return r
	return {}


static func at_building(building_id: String) -> Dictionary:
	for r in all():
		if str(r["building"]) == building_id:
			return r
	return {}


# --- State ------------------------------------------------------------------------------

static func fresh() -> Dictionary:
	return {"heard": [], "chose": {}, "last": {}, "offers": {}, "sales": {}}


## A saved state with today's shape. Missing (an older save): every story starts from the beginning.
static func sanitize(raw: Variant) -> Dictionary:
	var out: Dictionary = fresh()
	if not raw is Dictionary:
		return out
	if raw.get("heard", null) is Array:
		out["heard"] = (raw["heard"] as Array).map(func(x): return str(x))
	for k in raw.get("chose", {}) if raw.get("chose", null) is Dictionary else {}:
		out["chose"][str(k)] = str(raw["chose"][k])
	for k in raw.get("last", {}) if raw.get("last", null) is Dictionary else {}:
		out["last"][str(k)] = int(raw["last"][k])
	var o = raw.get("offers", null)
	if o is Dictionary and o.get("ids", null) is Array:
		out["offers"] = {"week": int(o.get("week", 0)),
			"ids": (o["ids"] as Array).map(func(x): return str(x)).filter(func(x): return not get_resident(x).is_empty())}
	var s = raw.get("sales", null)
	if s is Dictionary:
		for b in s:
			if s[b] is Dictionary:
				out["sales"][str(b)] = {"week": int(s[b].get("week", 0)), "pct": int(s[b].get("pct", 0))}
	return out


# --- Conditions -------------------------------------------------------------------------

## Whether every condition of a `when` / `requires` holds (none = yes). Keys (the validator has
## the same list): week, clears, deaths (at least that many), colones_under, no_deaths,
## fallen_last_week, cleared, story, heard (all of the list), not_cleared, not_story, not_heard
## (none of it), event (one of the list is this week's), chose {"<resident>.<step>": choice id
## or a list of them}.
static func met(cond: Dictionary, st: Dictionary, ctx: Dictionary) -> bool:
	for k in cond:
		var v: Variant = cond[k]
		var ok: bool = false
		match str(k):
			"week", "clears", "deaths":
				ok = int(ctx.get(k, 0)) >= int(v)
			"colones_under":
				ok = int(ctx.get("colones", 0)) < int(v)
			"no_deaths":
				ok = int(ctx.get("deaths", 0)) == 0
			"fallen_last_week":
				ok = bool(ctx.get("fallen_last_week", false))
			"cleared", "story":
				ok = (v as Array).all(func(x): return (ctx.get(k, []) as Array).has(str(x)))
			"not_cleared", "not_story":
				ok = not (v as Array).any(func(x): return (ctx.get(str(k).trim_prefix("not_"), []) as Array).has(str(x)))
			"heard":
				ok = (v as Array).all(func(x): return (st["heard"] as Array).has(str(x)))
			"not_heard":
				ok = not (v as Array).any(func(x): return (st["heard"] as Array).has(str(x)))
			"event":
				ok = (v as Array).has(str(ctx.get("event", "")))
			"chose":
				ok = (v as Dictionary).keys().all(func(s): return _one_of(v[s], str(st["chose"].get(s, ""))))
		if not ok:
			return false
	return true


static func _one_of(want: Variant, got: String) -> bool:
	return (want as Array).has(got) if want is Array else str(want) == got


## The texts of `list` ([{text, when?}]) that fit the campaign now.
static func lines(list: Array, st: Dictionary, ctx: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for l in list:
		if met(l.get("when", {}), st, ctx):
			out.append(str(l["text"]))
	return out


# --- Stories ----------------------------------------------------------------------------

static func key(resident_id: String, step_id: String) -> String:
	return "%s.%s" % [resident_id, step_id]


## A step this campaign can never reach: it hangs on another choice than the one made.
static func _missed(step: Dictionary, st: Dictionary) -> bool:
	var want: Dictionary = (step.get("requires", {}) as Dictionary).get("chose", {})
	return want.keys().any(func(s): return (st["heard"] as Array).has(s) and not _one_of(want[s], str(st["chose"].get(s, ""))))


## The conversation `r` would have now ({} = none yet, or the story is told). Steps go in order;
## an `optional` one never holds up the rest.
static func next_step(r: Dictionary, st: Dictionary, ctx: Dictionary) -> Dictionary:
	var id: String = str(r["id"])
	var last: int = int(st["last"].get(id, 0))
	var since: int = int(ctx.get("week", 1)) - last
	for step in r["steps"]:
		if (st["heard"] as Array).has(key(id, str(step["id"]))) or _missed(step, st):
			continue
		# A week count that went back (another campaign round) doesn't hold anyone up.
		var waited: bool = last == 0 or since < 0 or since >= int(step.get("wait", BalanceScript.int_of("residents.wait_weeks")))
		if waited and met(step.get("requires", {}), st, ctx):
			return step
		if not bool(step.get("optional", false)):
			return {}
	return {}


## Every step of the story heard (the optional and missed ones don't count).
static func told(r: Dictionary, st: Dictionary) -> bool:
	return (r["steps"] as Array).all(func(s): return bool(s.get("optional", false)) or _missed(s, st) \
		or (st["heard"] as Array).has(key(str(r["id"]), str(s["id"]))))


## Who has something new this week: at most residents.new_per_week. Whoever was waiting to be heard
## goes on waiting; the rest are the ones silent for longest. Drawn once a week, so talking to
## one doesn't bring the next the same day. `away`: building ids closed this week.
static func draw(st: Dictionary, ctx: Dictionary, away: Array) -> Array:
	var able: Array = all().filter(func(r): return not away.has(str(r["building"])) and not next_step(r, st, ctx).is_empty()) \
		.map(func(r): return str(r["id"]))
	var before: Array = st["offers"].get("ids", [])
	var out: Array = before.filter(func(id): return able.has(id))
	var rest: Array = able.filter(func(id): return not out.has(id))
	var order: Array = all().map(func(r): return str(r["id"]))
	rest.sort_custom(func(a, b):
		var la: int = int(st["last"].get(a, 0))
		var lb: int = int(st["last"].get(b, 0))
		return la < lb if la != lb else order.find(a) < order.find(b))
	out.append_array(rest)
	return out.slice(0, BalanceScript.int_of("residents.new_per_week"))


## Marks a conversation as had.
static func hear(st: Dictionary, resident_id: String, step_id: String, choice_id: String, week: int) -> void:
	var k: String = key(resident_id, step_id)
	st["heard"].append(k)
	st["chose"][k] = choice_id
	st["last"][resident_id] = week
	(st["offers"].get("ids", []) as Array).erase(resident_id)


## What they say when there is nothing new: a line about the week if something just happened
## (`now`), else one about how the campaign goes, else one of their usual ones. The same line
## all week.
static func idle_line(r: Dictionary, st: Dictionary, ctx: Dictionary) -> String:
	var fit: Array = (r["idle"] as Array).filter(func(l): return met(l.get("when", {}), st, ctx))
	for pick in [fit.filter(func(l): return bool(l.get("now", false))), fit.filter(func(l): return l.has("when")), fit]:
		if not pick.is_empty():
			return str(pick[posmod(int(ctx.get("week", 1)), pick.size())]["text"])
	return ""


# --- Effects ----------------------------------------------------------------------------

## The discount (in %, negative = cheaper) a resident gives at `building_id` this week.
static func sale_pct(st: Dictionary, building_id: String, week: int) -> int:
	var s: Dictionary = st["sales"].get(building_id, {})
	return int(s.get("pct", 0)) if int(s.get("week", -1)) == week else 0


static func sale_mult(st: Dictionary, building_id: String, week: int) -> float:
	return 1.0 + sale_pct(st, building_id, week) / 100.0  # structural


## A shop's price change this week with a resident's discount: it takes the edge off a surcharge,
## but doesn't pile up on another discount (the better one counts), so nothing sells for more
## than it costs.
static func with_sale(pct: int, sale: int) -> int:
	return pct + sale if pct > 0 else mini(pct, sale)


static func place_name(building_id: String) -> String:
	return I18n.t(str(PLACE_NAMES.get(building_id, building_id)))
