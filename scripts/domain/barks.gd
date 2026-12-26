extends RefCounted

## What the heroes say (P9-11, text only): which line a trigger gets and whether anyone
## speaks at all. Data: data/barks.json (settings, triggers, lines). Pure; no nodes. The
## bubble is scripts/ui/bark_layer.gd. Flavour only: it uses its own random numbers, so a
## fight rolls the same dice whether the heroes talk or not.
##   var barks = BarksScript.new()
##   var b: Dictionary = barks.offer("crit_dealt", hero, party, now)   # {} = nobody speaks
##   # {hero, trigger, id, text, priority}

const DATA_PATH := "res://data/barks.json"

static var _data: Dictionary = {}

## Ids of the last lines said, oldest first: none of them comes back while another line fits.
var recent: Array = []
## No line before this time (seconds), except urgent ones (`settings.urgent_priority`).
var quiet_until: float = 0.0
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


# --- Data ---------------------------------------------------------------------------------

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = I18n.keep(parsed, DATA_PATH, "barks")  # P7-05b: texts in the current language
	return _data


static func lines() -> Array:
	var l = data().get("lines", [])
	return l if l is Array else []


static func triggers() -> Dictionary:
	var t = data().get("triggers", {})
	return t if t is Dictionary else {}


static func trigger(id: String) -> Dictionary:
	var t = triggers().get(id, {})
	return t if t is Dictionary else {}


## The skill `class_id` is known for (P4-04d): using it fires "signature".
static func signature(class_id: String) -> String:
	return str(data().get("signatures", {}).get(class_id, ""))


## A number of `settings` (seconds, counts, weights; the validator checks they are there).
static func setting(key: String) -> float:
	return float(data().get("settings", {}).get(key, 0))


# --- Lines --------------------------------------------------------------------------------

## Whether `hero` can say `line`: their class, sex, Quebranto and Virtud, and the bond with
## the other hero ("" when there is none). A line may list several Quebrantos (P4-04d).
static func fits(line: Dictionary, hero: Dictionary, bond: String = "") -> bool:
	for pair in [["class", "hero_id"], ["sex", "sex"], ["affliction", "affliction_id"], ["virtud", "virtud_id"]]:
		if not line.has(pair[0]):
			continue
		var wants: Array = line[pair[0]] if line[pair[0]] is Array else [line[pair[0]]]
		if not wants.has(str(hero.get(pair[1], ""))):
			return false
	return not line.has("bond") or str(line["bond"]) == bond


## Every line of `trigger_id` that `hero` can say.
static func pool(trigger_id: String, hero: Dictionary, bond: String = "") -> Array:
	return lines().filter(func(l): return str(l.get("trigger", "")) == trigger_id and fits(l, hero, bond))


## One line for `hero`, or {}: never one of the recent ones while another fits, and never the
## same one twice in a row. Lines of the class (and of the bond) come up more than shared ones.
func pick(trigger_id: String, hero: Dictionary, bond: String = "") -> Dictionary:
	var all: Array = pool(trigger_id, hero, bond)
	var fresh: Array = all.filter(func(l): return not recent.has(str(l["id"])))
	if fresh.is_empty():
		# Everything was said lately: the one said longest ago.
		all = all.filter(func(l): return recent.is_empty() or str(l["id"]) != str(recent.back()))
		all.sort_custom(func(a, b): return recent.find(str(a["id"])) < recent.find(str(b["id"])))
		return all[0] if not all.is_empty() else {}
	var total: float = 0.0
	for l in fresh:
		total += _weight(l)
	var r: float = rng.randf() * total
	for l in fresh:
		r -= _weight(l)
		if r <= 0.0:
			return l
	return fresh.back()


static func _weight(line: Dictionary) -> float:
	return setting("class_weight") if line.has("class") or line.has("bond") else 1.0


func remember(id: String) -> void:
	recent.erase(id)
	recent.append(id)
	while recent.size() > int(setting("recent")):
		recent.pop_front()


# --- Who and when -------------------------------------------------------------------------

static func can_speak(hero: Dictionary) -> bool:
	return not hero.is_empty() and not bool(hero.get("dead", false))


## The hero who speaks: `about` for "self" triggers; a companion for "other" (whoever has a
## bond with them first); anyone standing for "any". {} when nobody can.
## `bond_of`: func(a, b) -> String, the bond between two heroes ("" = none).
func speaker(trigger_id: String, about: Dictionary, party: Array, bond_of: Callable = Callable()) -> Dictionary:
	var who: String = str(trigger(trigger_id).get("who", "any"))
	if who == "self":
		return about if can_speak(about) else {}
	var able: Array = party.filter(func(h): return h is Dictionary and can_speak(h) and not is_same(h, about))
	if able.is_empty():
		return {}
	if who == "other" and bond_of.is_valid():
		var close: Array = able.filter(func(h): return str(bond_of.call(h, about)) != "")
		if not close.is_empty():
			able = close
	return able[rng.randi() % able.size()]


## What somebody says about `trigger_id` now, or {}: the trigger's chance, the quiet time
## after the last bubble (urgent lines skip it) and a line that fits. `about` is the hero it
## happened to (the fallen one for ally_dead); `other`, the second one of a pair (bonds).
func offer(trigger_id: String, about: Dictionary, party: Array, now: float, bond_of: Callable = Callable(), other: Dictionary = {}) -> Dictionary:
	var t: Dictionary = trigger(trigger_id)
	if t.is_empty():
		return {}
	var priority: int = int(t.get("priority", 0))
	if now < quiet_until and priority < int(setting("urgent_priority")):
		return {}
	if rng.randf() >= float(t.get("chance", 0)):
		return {}
	var hero: Dictionary = speaker(trigger_id, about, party, bond_of)
	if hero.is_empty():
		return {}
	var named: Dictionary = other if not other.is_empty() else about
	var bond: String = ""
	if bond_of.is_valid() and not named.is_empty() and not is_same(named, hero):
		bond = str(bond_of.call(hero, named))
	var line: Dictionary = {}
	# A broken hero answers in their own way to what the others take well or badly.
	if bool(t.get("mood", false)) and str(hero.get("affliction_id", "")) != "" and rng.randf() < setting("mood_chance"):
		line = pick("quebrado", hero)
	if line.is_empty():
		line = pick(trigger_id, hero, bond)
	if line.is_empty():
		return {}
	return {"hero": hero, "trigger": trigger_id, "id": str(line["id"]), "priority": priority,
		"text": str(line.get("text", "")).replace("{name}", str(named.get("name", "")))}


## The line was shown for `seconds`: remember it and keep quiet for a while after it.
func said(bark: Dictionary, now: float, seconds: float) -> void:
	remember(str(bark.get("id", "")))
	quiet_until = now + seconds + setting("cooldown_s")


## Seconds a line stays up: long enough to read, shorter with a faster combat speed but never
## under the reading floor.
static func read_seconds(text: String, speed: float = 1.0) -> float:
	var n: float = float(text.length())
	return maxf((setting("read_base_s") + setting("read_per_char_s") * n) / maxf(speed, 1.0),
		setting("read_floor_base_s") + setting("read_floor_per_char_s") * n)
