extends "res://scripts/state/hacienda_state.gd"

## GameState, layer 3 of 9 (P9-02, doc 13 §1): one expedition from start_mission to complete_mission.
## Rooms, Luz, hunger, curios, hazards, the roaming mini-boss, fight set-up, rewards. New mission rules are
## pure functions in scripts/domain/; this file holds the running mission and applies them.


const MapGeneratorScript := preload("res://scripts/domain/map_generator.gd")
const ItemEffectsScript := preload("res://scripts/domain/item_effects.gd")
const BossTiersScript := preload("res://scripts/domain/boss_tiers.gd")
const RegionHazardsScript := preload("res://scripts/domain/region_hazards.gd")
const LootDropsScript := preload("res://scripts/domain/loot_drops.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const HeroDamageScript := preload("res://scripts/domain/hero_damage.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const TrapRulesScript := preload("res://scripts/domain/trap_rules.gd")
const CombatResolverScript := preload("res://scripts/domain/combat_resolver.gd")
const LightSystemScript := preload("res://scripts/domain/light_system.gd")
const BestiaryScript := preload("res://scripts/domain/bestiary.gd")
const AccountsScript := preload("res://scripts/domain/accounts.gd")


## Regions, their order and unlocks are data (P6-01): data/regions.json, rules in
## scripts/domain/region_progress.gd. regions_cleared records each boss beaten.
const DEFAULT_REGION_PATH := "res://data/regions/sotanos.json"


# --- Expedition state (cleared on load) -------------------------------------------------

var current_region_id: String = ""

var mission_region_data: Dictionary = {}

var mission_nodes_index: Dictionary = {}

var mission_light: int = 100

## Moves since the party last ate (travel hunger, P1-18; a camp meal resets it).
var moves_since_meal: int = 0
## Rooms walked since the last fight won (P2-10 choice-event conditions); high = none yet.
var rooms_since_fight: int = 99

var current_node_id: String = ""

var visited_node_ids: Array = []
## The room the party was in before the current one ("" at the start): where a retreat
## from a fight takes them back to (P5-04).
var previous_node_id: String = ""

var cleared_node_ids: Array = []

var objective_node_id: String = ""

var mission_params: Dictionary = {}


## Set before a fight starts; read by the expedition screen.

var combat_context: Dictionary = {}


## Legacy (pre-P4-09 scene swap); unused by the expedition screen.

var combat_return_victory: bool = false

var combat_return_node_id: String = ""

## Hub prep (applied on next start_mission).
var selected_mission_region_path: String = DEFAULT_REGION_PATH
## P6-02: what region hazards did on the last room move, for the expedition screen
## ([{name, text, lines}]); the screen shows and clears it.
var pending_hazards: Array = []
## P6-04 scouting: a line for the expedition log when entering a room revealed more of the map.
var pending_scout_note: String = ""
## Uses of each item by each hero in the current room, outside combat, keyed
## "<hero_id>|<item_id>". The limit is per character, not per team. Reset on every move.
var node_item_uses: Dictionary = {}
## Rooms revealed by curios (map scouting) this mission.
var scouted_node_ids: Array = []

## Expedition difficulty picked in the hub (data/progression.json "difficulties").
var selected_difficulty_id: String = "aprendiz"
var mission_difficulty: Dictionary = {}
## Camping (P3-07): firewood left this mission, rooms already camped in.
var mission_firewood: int = 0
var camped_node_ids: Array = []
## Roaming mini-boss this expedition (P2-05, region generator "roaming"): {node, moves} or {}.
var mission_roaming: Dictionary = {}
## What the party was sent to do (P9-10): plain data, filled by mission_state.gd _mission_started().
## {id, type ("jefe" = the boss hunt), length, region, pick, need, have, done, failed, …}; doc 13 §3.9.
var mission: Dictionary = {}
## Ghosts' accounts this expedition (P10): {ledger: the Mandador's book is in the bag, met: ["kind/person"
## already on this map: nobody turns up twice]}.
var mission_accounts: Dictionary = {}
## Per hero (by uid) at mission start: mental state, to spot new Quebrantos/Virtudes.
var mission_start_snapshot: Dictionary = {}
## Lines from start_mission (under-leveled heroes) for the expedition log.
var mission_start_logs: PackedStringArray = PackedStringArray()
## Built by complete_mission(); read by the victory screen.
var last_expedition_summary: Dictionary = {}
## Event modifiers for the running expedition (TownEvents.mission_mods).
var mission_event: Dictionary = {}


# --- Telemetry (P5-01; scripts/autoload/telemetry.gd) ----------------------------------------

## The fight tells the Bestiario (P9-60) what the party saw: seen | killed | skill | phase.
func bestiary_note(what: String, enemy: Dictionary, detail: Variant = null) -> void:
	BestiaryScript.note(records, what, enemy, detail, current_region_id)


## The expedition is over (the screen calls this once): result objective | defeat | flee.
func log_mission_end(result: String) -> void:
	# P9-83: its row in the Bitácora (saved with the campaign; telemetry is only for balance work).
	var row: Dictionary = {"week": week, "region": current_region_id,
		"difficulty": str(mission_difficulty.get("id", "")), "level": int(mission_difficulty.get("level", 1)), "result": result,
		"mission": str(mission.get("type", "")), "length": str(mission.get("length", "")),
		"rooms": mission_room_count()[0], "rooms_total": mission_room_count()[1]}
	if mission.has("floor"):  # P9-12b: how deep
		row["floor"] = int(mission["floor"])
	RecordsScript.log_expedition(records, RecordsScript.expedition_row(row, mission_ledger, party))
	Telemetry.log_event("mission_end", {
		"result": result,
		"region": current_region_id,
		"difficulty": str(mission_difficulty.get("id", "")),
		"level": int(mission_difficulty.get("level", 1)),
		"event": active_event_id,
		"mission": str(mission.get("type", "")),
		"length": str(mission.get("length", "")),
		"mission_have": int(mission.get("have", 0)),
		"mission_need": int(mission.get("need", 0)),
		"floor": int(mission.get("floor", 0)),
		"rooms_visited": mission_room_count()[0],
		"rooms_total": mission_room_count()[1],
		"light": mission_light,
		"ledger": mission_ledger.duplicate(true),
		"roaming_left": not mission_roaming.is_empty(),
		"party": party.map(func(h): return {"hero": str(h.get("hero_id", "")), "level": int(h.get("resolve_level", 0)),
			"hp": int(h.get("hp", 0)), "hp_max": int(h.get("hp_max", 1)), "stress": int(h.get("stress", 0)),
			"affliction": str(h.get("affliction_id", "")), "virtud": str(h.get("virtud_id", "")), "dead": bool(h.get("dead", false))}),
	})
	Achievements.check("expedition", Achievements.expedition_facts(result))  # P9-82


# --- Curios and event outcomes (doc 01 §4) ----------------------------------------------

func get_curio(curio_id: String) -> Dictionary:
	return _curios_by_id.get(curio_id, {})


## Its picture on the event panel (P8-15).
func curio_image_path(curio: Dictionary) -> String:
	return "res://assets/curios/%s.png" % str(curio.get("id", ""))


## What a curio room offers besides leaving (P2-02): the key item (only when carried), then
## either its `choices` (choice events, doc 07 §5) or "Examinar" (the blind table).
## Each option: {label, enabled, reason, item, cost, outcomes, text}.
func curio_options(curio: Dictionary) -> Array:
	var out: Array = []
	var key: String = str(curio.get("key_item", ""))
	if key != "" and item_count(key) > 0:
		# Weighted key outcomes (owner 2026-11-19: no option has a single fixed result); an old
		# single key_outcome still works. An entry without text tells key_text.
		var kos: Array = (curio.get("key_outcomes", []) as Array).duplicate(true)
		if kos.is_empty() and curio.get("key_outcome") is Dictionary:
			kos = [(curio["key_outcome"] as Dictionary).duplicate(true)]
		for ko in kos:
			if str(ko.get("text", "")) == "":
				ko["text"] = str(curio.get("key_text", ""))
		out.append({"label": tr("Usar %s") % get_item(key).get("name", key), "enabled": true, "reason": "",
			"item": key, "cost": 0, "outcomes": kos})
	var choices = curio.get("choices", null)
	if choices is Array and not (choices as Array).is_empty():
		for c in choices:
			var item: String = str(c.get("item", ""))
			var cost: int = int(c.get("cost", 0))
			var label: String = str(c.get("label", "?"))
			var reason: String = ""
			if item != "":
				label += tr(" (gasta %s)") % get_item(item).get("name", item)
				if item_count(item) <= 0:
					reason = tr("No llevan %s.") % get_item(item).get("name", item)
			if cost > 0:
				label += " (%d ₡)" % cost
				if colones < cost:
					reason = tr("No alcanza la plata (%d ₡).") % cost
			out.append({"label": label, "enabled": reason == "", "reason": reason, "item": item, "cost": cost,
				"outcomes": c.get("outcomes", [])})
	else:
		out.append({"label": tr("Examinar"), "enabled": true, "reason": "", "item": "", "cost": 0, "outcomes": curio.get("blind", [])})
	return out


## P2-10: a won fight, for "after_fight" choice events (the very next room).
func note_fight_won() -> void:
	rooms_since_fight = 0


## Whether a curio's "requires" hold right now: after_fight (the room right after a won
## fight), max_light / min_light (the Luz when entering).
func curio_ready(curio: Dictionary) -> bool:
	var req = curio.get("requires", null)
	if not req is Dictionary:
		return true
	if bool(req.get("after_fight", false)) and rooms_since_fight != 1:
		return false
	if req.has("max_light") and mission_light > int(req["max_light"]):
		return false
	if req.has("min_light") and mission_light < int(req["min_light"]):
		return false
	return true


## The curio this room holds now. A choice event whose moment has passed becomes its
## "fallback" curio for good (the room's id and label change). Returns {curio, note}: the
## note (its missing_text) says what happened, or "".
func room_curio() -> Dictionary:
	var nd: Dictionary = current_node()
	var curio: Dictionary = get_curio(str(nd.get("curio_id", "")))
	if curio.is_empty() or curio_ready(curio) or get_curio(str(curio.get("fallback", ""))).is_empty():
		return {"curio": curio, "note": ""}
	var fb: Dictionary = get_curio(str(curio["fallback"]))
	nd["curio_id"] = str(fb["id"])
	nd["label"] = str(fb.get("name", nd.get("label", "")))
	return {"curio": fb, "note": str(curio.get("missing_text", ""))}


## Choice events offer their own way out; plain curios get "Dejarlo".
func curio_can_leave(curio: Dictionary) -> bool:
	return not (curio.get("choices", null) is Array and not (curio["choices"] as Array).is_empty())


## Pays for the option (item, colones) and rolls its outcome table. Returns the outcome
## (with its "text") for the expedition screen to apply; {} if the option can't be taken.
func pick_curio_option(option: Dictionary) -> Dictionary:
	if not bool(option.get("enabled", false)):
		return {}
	ledger_add("curios")
	RecordsScript.blame("curio", str(current_node().get("curio_id", "")))
	var item: String = str(option.get("item", ""))
	if item != "":
		remove_item(item, 1)
	colones -= int(option.get("cost", 0))
	var clue: PackedStringArray = _account_clue(str(current_node().get("curio_id", "")))
	var table: Array = option.get("outcomes", [])
	var total: float = 0.0
	for o in table:
		total += float(o.get("weight", 1))
	var roll: float = Dice.randf() * total
	for o in table:
		roll -= float(o.get("weight", 1))
		if roll <= 0.0:
			return _with_clue(o, clue)
	return _with_clue(table.back() if not table.is_empty() else {"text": tr("No pasa nada.")}, clue)


## Applies an event outcome (curios.json, traps.json) to the party/mission. Returns log
## lines. Damage follows the combat rule (HeroDamage). An "ambush" key is left to the
## expedition screen, which starts the fight after this.
func apply_event_outcome(outcome: Dictionary) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	var living: Array = []
	for h in party:
		if h is Dictionary and not h.get("dead", false):
			living.append(h)
	# The hero a single-target effect lands on (the same one for damage and its status).
	var victim: Dictionary = living[Dice.randi() % living.size()] if not living.is_empty() else {}
	for l in outcome.get("clue", []):  # P10: a name or the ledger, found in a curio
		logs.append(ResultTone.good(l))
	if outcome.has("heal_party"):
		for h in living:
			h["hp"] = mini(int(h["hp"]) + CurseRulesScript.healed(h, int(outcome["heal_party"])), int(h["hp_max"]))
			if bool(h.get("al_borde", false)):
				h["al_borde"] = false
				h["convaleciente"] = true
		logs.append(ResultTone.good(tr("+%d PV a la cuadrilla.") % int(outcome["heal_party"])))
	if outcome.has("stress_party"):
		for h in living:
			logs.append_array(StressSystemScript.add_stress(h, int(outcome["stress_party"])))
		logs.append(ResultTone.by_sign(tr("Estrés %+d a la cuadrilla.") % int(outcome["stress_party"]), int(outcome["stress_party"]), false))
	if outcome.has("stress_random") and not victim.is_empty():
		logs.append(ResultTone.by_sign(tr("%s: estrés %+d.") % [victim.get("name", "?"), int(outcome["stress_random"])], int(outcome["stress_random"]), false))
		logs.append_array(StressSystemScript.add_stress(victim, int(outcome["stress_random"])))
	if outcome.has("light"):
		var before: int = mission_light
		mission_light = clampi(mission_light + int(outcome["light"]), 0, light_max())
		logs.append(ResultTone.by_sign(tr("Luz %+d.") % (mission_light - before), mission_light - before))
	if outcome.has("damage_random") and not victim.is_empty():
		var amt: int = int(outcome["damage_random"])
		logs.append(ResultTone.bad(tr("%s pierde %d PV.") % [victim.get("name", "?"), amt]))
		logs.append_array(HeroDamageScript.take(victim, amt))
	if outcome.has("damage_party"):
		for h in living:
			logs.append(ResultTone.bad(tr("%s pierde %d PV.") % [h.get("name", "?"), int(outcome["damage_party"])]))
			logs.append_array(HeroDamageScript.take(h, int(outcome["damage_party"])))
	var ap = outcome.get("applies", null)
	if ap is Dictionary and not victim.is_empty():
		var opts: Dictionary = {}
		if ap.has("mods"):
			opts["mods"] = ap["mods"]
		for h in (living if bool(ap.get("party", false)) else [victim]):
			var msg: String = StatusEffectsScript.apply(h, str(ap.get("status", "")), int(ap.get("turns", 0)), int(ap.get("value", 0)), opts)
			if msg != "":
				logs.append(msg)
	# Mission-long (until N fights pass) buffs and curses, kept with the camp buffs.
	for key in ["buff", "debuff"]:
		var b = outcome.get(key, null)
		if b is Dictionary and not victim.is_empty():
			var fights: int = int(BalanceScript.req(b, "fights", "event %s" % key))
			for h in (living if bool(b.get("party", false)) else [victim]):
				CampingSystemScript.add_buff(h, "evento", str(b.get("name", "")), b.get("mods", {}), fights, tr("lugar extraño"))
				logs.append(tr("%s: %s (%s) por %d peleas.") % [h.get("name", "?"), b.get("name", ""), CampingSystemScript.mods_text(b.get("mods", {})), fights])
	if outcome.has("colones"):
		var c = outcome["colones"]
		var amt_c: int = Dice.randi_range(int(c[0]), int(c[1])) if c is Array and c.size() >= 2 else int(c)
		amt_c = int(round(amt_c * loot_mult()))
		colones += amt_c
		ledger_add("loot_colones", amt_c)
		logs.append(ResultTone.good(tr("+%d colones.") % amt_c))
	if outcome.has("reliquias"):
		logs.append(grant_reliquias(int(outcome["reliquias"])))
	if outcome.has("fragmentos"):
		logs.append(grant_fragmentos(int(outcome["fragmentos"])))
	if bool(outcome.get("random_equipment", false)):
		# Cursed trinkets only at the Feria (P3-05b), infernal gear only for Fragmentos (P6-50).
		var gear: Array = _item_order.filter(func(id): return is_equipment(str(id)) and not is_cursed(str(id)) and not is_infernal(str(id)))
		if not gear.is_empty():
			var pick: String = str(gear[Dice.randi() % gear.size()])
			var got_eq: int = add_item(pick, items_mult())
			if got_eq > 0:
				ledger_item(pick, got_eq)
				logs.append(ResultTone.good(tr("Encuentran: %s.") % get_item(pick).get("name", pick)))
			else:
				logs.append(ResultTone.bad(tr("Había %s, pero no cabe en la alforja.") % get_item(pick).get("name", pick)))
	var add = outcome.get("add_item", null)
	if add is Dictionary:
		var got: int = add_item(str(add.get("id", "")), int(add.get("qty", 1)) * items_mult())
		ledger_item(str(add.get("id", "")), got)
		if got > 0:
			logs.append(ResultTone.good(tr("Encuentran: %s.") % get_item(str(add.get("id", ""))).get("name", "")))
	if bool(outcome.get("reveal_neighbors", false)):
		scout_from(current_node_id)
		logs.append(tr("Se revelan las salas cercanas."))
	# P6-02: forced-movement terrain shuffles the formation; a false exit leads back.
	if bool(outcome.get("shuffle_party", false)) and party.size() > 1:
		Dice.shuffle(party)
		logs.append(tr("La cuadrilla queda revuelta: cambian de posición."))
	if bool(outcome.get("send_back", false)) and previous_node_id != "" and mission_active:
		var back: String = previous_node_id
		previous_node_id = current_node_id
		current_node_id = back
		logs.append(tr("Era una salida falsa: vuelven al cuarto de antes."))
	# P6-12 party split (owner 2026-11-28): the fog takes one living hero for the next fight.
	if outcome.get("lose_hero", null) != null:
		logs.append_array(_lose_a_hero(outcome["lose_hero"]))
	if bool(outcome.get("reveal_map", false)):
		for nid in mission_nodes_index.keys():
			if not scouted_node_ids.has(str(nid)):
				scouted_node_ids.append(str(nid))
		logs.append(tr("Se revela todo el mapa."))
	return logs


# --- Party split (P6-12) -----------------------------------------------------------

## Outcome `lose_hero`: true, or {stress: N} (stress gained while lost, paid on return). One
## random living hero misses the next fight; never the last one standing, never two at once.

func _lose_a_hero(spec) -> PackedStringArray:
	var logs := PackedStringArray()
	var living: Array = party.filter(func(h): return not bool(h.get("dead", false)) and int(h.get("lost_fights", 0)) == 0)
	if living.size() < 2 or party.any(func(h): return int(h.get("lost_fights", 0)) > 0):  # structural: keep one
		return logs
	var h: Dictionary = living[Dice.randi() % living.size()]
	h["lost_fights"] = 1
	h["lost_stress"] = int(spec.get("stress", 0)) if spec is Dictionary else 0
	logs.append(ResultTone.bad(tr("La niebla se lleva a %s: se pierde de la cuadrilla y no estará en la próxima pelea.") % h.get("name", "?")))
	return logs


func is_lost(h: Dictionary) -> bool:
	return int(h.get("lost_fights", 0)) > 0


## The heroes who fight now (party order; lost heroes left out).
func fight_party() -> Array:
	# Nobody lost: the fight uses the party array itself, so its formation changes stay in step.
	if not party.any(func(h): return is_lost(h)):
		return party
	return party.filter(func(h): return not is_lost(h))


## After a fight: `fought` is the array the fight used (its order is the new formation); lost
## heroes take the back positions and come back once their fight has passed.
func rejoin_lost_heroes(fought: Array) -> PackedStringArray:
	var logs := PackedStringArray()
	var lost: Array = party.filter(func(h): return is_lost(h))
	if lost.is_empty():
		return logs
	var order: Array = fought.duplicate()
	for h in lost:
		order.append(h)
	party = order
	for h in lost:
		h["lost_fights"] = int(h["lost_fights"]) - 1
		if int(h["lost_fights"]) <= 0:
			h.erase("lost_fights")
			var st: int = int(h.get("lost_stress", 0))
			h.erase("lost_stress")
			logs.append(tr("%s encuentra el camino de vuelta a la cuadrilla.") % h.get("name", "?"))
			if st > 0:
				logs.append_array(StressSystemScript.add_stress(h, st))
	return logs


# --- Items and inventory (P3-09) ---------------------------------------------

func _item_use_key(hero: Dictionary, item_id: String) -> String:
	return "%s|%s" % [str(hero.get("uid", hero.get("name", "?"))), item_id]


## Why `hero` can't use an item right now outside combat, or "" if they can.
func item_block_reason_outside_combat(item_id: String, hero: Dictionary) -> String:
	var item: Dictionary = get_item(item_id)
	if item.is_empty() or item_count(item_id) <= 0:
		return tr("No tienes ese artículo.")
	if not ItemEffectsScript.is_usable(item, false):
		if str(item.get("usable", "")) == "curio":
			return tr("Se usa en un lugar extraño.")
		return tr("Solo se usa en combate.")
	if hero.is_empty() or bool(hero.get("dead", false)):
		return tr("Elige un héroe vivo.")
	var limit: int = int(item.get("uses_per_node", 1))
	if int(node_item_uses.get(_item_use_key(hero, item_id), 0)) >= limit:
		return tr("%s ya usó %s en este lugar.") % [hero.get("name", "?"), item.get("name", item_id)]
	return ""


## `hero` uses an item outside combat: ally items treat that hero, party items affect
## everyone. Counts toward that hero's per-room limit. Returns log lines.
func use_item_outside_combat(item_id: String, hero: Dictionary) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	var why: String = item_block_reason_outside_combat(item_id, hero)
	if why != "":
		logs.append(why)
		return logs
	var item: Dictionary = get_item(item_id)
	remove_item(item_id, 1)
	var key: String = _item_use_key(hero, item_id)
	node_item_uses[key] = int(node_item_uses.get(key, 0)) + 1
	var light: int = ItemEffectsScript.light_amount(item)
	if light != 0:
		mission_light = clampi(mission_light + light, 0, light_max())
		logs.append(tr("La luz sube a %d.") % mission_light)
	if str(item.get("target", "")) == "party":
		for h in party:
			if h is Dictionary:
				logs.append_array(ItemEffectsScript.apply_to_hero(item, h))
	elif not hero.is_empty():
		logs.append_array(ItemEffectsScript.apply_to_hero(item, hero))
	return logs


# --- Scouting ---------------------------------------------------------------------------

## Someone alive in the party wears the Lentes del abuelo: full enemy data is shown.
func party_can_scout() -> bool:
	for h in party:
		if h is Dictionary and not h.get("dead", false) and bool(h.get("scout", false)):
			return true
	return false


# --- Expedition: start, rewards, moving (docs 01 and 05) --------------------------------

func start_mission(region_path: String = "") -> bool:
	for h in party:  # P6-12: nobody starts an expedition lost in last week's fog
		h.erase("lost_fights")
		h.erase("lost_stress")
	var path: String = region_path if region_path != "" else selected_mission_region_path
	if living_party_count() <= 0:
		return false
	# The region being started sets the level limits (P6-13a: was the selected region's).
	if not party_refusals("", path).is_empty():
		return false
	var r: Dictionary = ExpeditionLoaderScript.load_region(path)
	if r.is_empty():
		return false
	# P6-42: in the Portón the boss room holds the next act's boss.
	r = _mission_region(StoryScript.region_for_act(r, story_flags))
	mission_accounts = {"ledger": false, "met": []}
	_lay_out_map(r)
	mission_light = mini(light_max(), int(r.get("initial_light", light_max())))
	moves_since_meal = 0
	rooms_since_fight = 99
	mission_active = true
	mission_difficulty = _expedition_difficulty(r)
	mission_event = TownEventsScript.mission_mods(active_event(), current_region_id)
	_apply_mission_event_to_difficulty()
	_place_roaming()
	mission_firewood = int(r.get("firewood", CampingSystemScript.data().get("firewood_per_expedition", 1))) + int(mission_event.get("firewood", 0))
	mission_ledger = {"loot_colones": 0, "objective_colones": 0, "items": {}, "fights": 0, "elites": 0,
		"bosses": 0, "ambushes": 0, "curios": 0, "camps": 0, "rooms": 0, "reliquias": 0, "fragmentos": 0}
	_prepare_party_for_mission()
	mission_params = {
		"light_decay": _light_decay(r),
		"objective_reward": int(r.get("objective_reward_colones", 0)),
	}
	combat_context.clear()
	combat_return_victory = false
	combat_return_node_id = ""
	_mission_started()
	return true


## Puts the party at the entrance of region `r` (P9-12b: also of the descent's next floor): its map made and
## named, nothing seen or cleared yet. The Luz, the hunger and the expedition's count go on as they were.
func _lay_out_map(r: Dictionary) -> void:
	if r.has("generator"):
		var g: Dictionary = MapGeneratorScript.generate(r, Dice.randi())
		for k in ["nodes", "edges", "start_node", "objective_node", "undirected", "seed"]:
			r[k] = g[k]
	mission_region_data = r
	_place_people(r)
	scouted_node_ids = []
	for n in r.get("nodes", []):
		if n is Dictionary and n.has("curio_id"):
			n["label"] = str(get_curio(str(n["curio_id"])).get("name", n.get("label", "")))
		if n is Dictionary and n.has("trap_id"):
			n["label"] = str(TrapRulesScript.get_trap(str(n["trap_id"])).get("name", n.get("label", "")))
	mission_nodes_index = ExpeditionLoaderScript.node_by_id(r)
	current_region_id = str(r.get("region_id", ""))
	node_item_uses.clear()
	current_node_id = str(r.get("start_node", "n0"))
	objective_node_id = str(r.get("objective_node", ""))
	visited_node_ids = [current_node_id]
	previous_node_id = ""
	cleared_node_ids = []
	camped_node_ids = []


## Luz a move takes in region `r`, with the town event, the season and the clauses.
func _light_decay(r: Dictionary) -> int:
	return maxi(int(round(int(r.get("light_decay_per_move", 5)) * (1.0 + int(mission_event.get("light_decay_pct", 0)) / 100.0) \
		* ModifiersScript.mult(active_modifier(), "light_decay_pct") * ClausesScript.up(clauses, "light_decay_pct"))), 1)


## The picked difficulty at region `r`'s level; the descent has its own (P9-12b).
func _expedition_difficulty(r: Dictionary) -> Dictionary:
	return ResolveSystemScript.expedition(selected_difficulty_id, int(r.get("region_level", 0)), r.get("difficulty_mods", {}))


## Rooms the party has been in and how many there were: [seen, total]. The descent adds up its floors.
func mission_room_count() -> Array:
	return [visited_node_ids.size(), mission_nodes_index.size()]


## P9-10 hooks, filled in by the layer above (mission_state.gd): the region as this mission needs
## it (map size, its rooms, pay), and the last step of start_mission.
func _mission_region(r: Dictionary) -> Dictionary:
	return r


func _mission_started() -> void:
	pass


## Only the boss hunt clears the region and gives memories, the key's pieces and Fragmentos.
func is_boss_hunt() -> bool:
	return str(mission.get("type", "jefe")) == "jefe"


## Snapshot each hero's mental state and apply the under-level penalty (docs/01 §6).
func _prepare_party_for_mission() -> void:
	mission_start_snapshot.clear()
	mission_start_logs = PackedStringArray()
	for h in party:
		if not h is Dictionary:
			continue
		h["camp_buffs"] = []
		# Iglesia / Cantina side effects (P3-03) last into this expedition like camp buffs.
		if h.get("town_buffs", null) is Array:
			for tb in h["town_buffs"]:
				if tb is Dictionary:
					h["camp_buffs"].append(tb.duplicate(true))
		h.erase("town_buffs")
		h["underlevel_stress_pct"] = 0
		mission_start_snapshot[int(h.get("uid", 0))] = {
			"affliction_id": str(h.get("affliction_id", "")),
			"virtud_id": str(h.get("virtud_id", "")),
			"resolve_level": int(h.get("resolve_level", 0)),
		}
		if h.get("dead", false):
			continue
		# Town event: a mission-long damage buff (e.g. Ventilaron los sótanos), shown like a camp buff.
		if int(mission_event.get("dmg_pct", 0)) != 0:
			h["camp_buffs"].append({"source": active_event_id, "from": "evento", "name": str(active_event().get("name", "")),
				"mods": {"dmg_pct": int(mission_event["dmg_pct"])}, "fights": 999})
		var qs: int = int(mission_event.get("quebranto_start_stress", 0))
		if qs > 0 and str(h.get("affliction_id", "")) != "":
			mission_start_logs.append(tr("%s carga con el chisme: +%d estrés.") % [h.get("name", "?"), qs])
			mission_start_logs.append_array(StressSystemScript.add_stress(h, qs))
		var short: int = ResolveSystemScript.underlevel(h, mission_difficulty)
		if short > 0:
			var st: int = ResolveSystemScript.underlevel_start_stress(short)
			mission_start_logs.append(tr("%s no tiene la resolución para una expedición %s: +%d estrés y %+d%% de estrés recibido.") % [
				h.get("name", "?"), str(mission_difficulty.get("name", "")), st, ResolveSystemScript.underlevel_stress_pct(short)])
			mission_start_logs.append_array(StressSystemScript.add_stress(h, st))
			h["underlevel_stress_pct"] = ResolveSystemScript.underlevel_stress_pct(short)


## What the event, the season (P8-06) and the clauses (P9-12a) change in the pure rules, for the whole
## expedition (P9-13: set again when one is resumed). end_mission_abandon() puts them back.
func _arm_stress_rules() -> void:
	StressSystemScript.virtue_bonus = float(mission_event.get("virtue_pct", 0)) / 100.0
	StressSystemScript.season_mult = ModifiersScript.mult(active_modifier(), "stress_pct") * ClausesScript.up(clauses, "stress_pct")
	CombatResolverScript.death_penalty = ClausesScript.total(clauses, "death_pct")


## Folds the event's XP / tough-mission modifiers into this mission.
func _apply_mission_event_to_difficulty() -> void:
	_arm_stress_rules()
	var xp: float = float(mission_difficulty.get("xp", 2)) * (1.0 + float(mission_event.get("xp_pct", 0)) / 100.0)
	var tough = mission_event.get("tough", null)
	if tough is Dictionary:
		for k in ["enemy_hp", "enemy_dmg", "reward"]:
			mission_difficulty[k] = float(mission_difficulty.get(k, 1.0)) * float(tough.get(k, 1.0))
		xp *= float(tough.get("xp", 1.0))
	mission_difficulty["xp"] = int(round(xp))


## Level of a region (doc 05 §4 order; Sótanos = 0), from its JSON. Cached per path.
var _region_levels: Dictionary = {}
var _region_mods: Dictionary = {}


func region_level(path: String = "") -> int:
	var p: String = path if path != "" else selected_mission_region_path
	if not _region_levels.has(p):
		var r: Dictionary = ExpeditionLoaderScript.load_region(p)
		_region_levels[p] = int(r.get("region_level", 0))
		_region_mods[p] = r.get("difficulty_mods", {})
	return int(_region_levels[p])


## P7-07: the region file's difficulty_mods (per-tier enemy factors for that region).
func region_difficulty_mods(path: String = "") -> Dictionary:
	var p: String = path if path != "" else selected_mission_region_path
	region_level(p)
	return _region_mods.get(p, {})


## The expedition the hub would start: picked difficulty + selected region's level.
func selected_expedition(diff_id: String = "", region_path: String = "") -> Dictionary:
	return ResolveSystemScript.expedition(diff_id if diff_id != "" else selected_difficulty_id, region_level(region_path), region_difficulty_mods(region_path))


## Heroes in the party who refuse the selected expedition (too seasoned for it).
func party_refusals(diff_id: String = "", region_path: String = "") -> Array:
	# Mano vuelta (DD Helping Hand): nobody refuses this week.
	if TownEventsScript.removes_level_limits(active_event()):
		return []
	var diff: Dictionary = selected_expedition(diff_id, region_path)
	return party.filter(func(h): return h is Dictionary and not h.get("dead", false) and ResolveSystemScript.refuses(h, diff))


## Heroes in the party below the selected difficulty's level (they go, with a stress penalty).
func party_underleveled(diff_id: String = "") -> Array:
	var diff: Dictionary = selected_expedition(diff_id)
	return party.filter(func(h): return h is Dictionary and not h.get("dead", false) and ResolveSystemScript.underlevel(h, diff) > 0)


## Enemy drops after a won fight (P5-10): one roll per enemy that died (one that fled drops
## nothing). Drops go into the alforja and the mission ledger. Returns
## {"got": [item ids], "lost": [item ids that did not fit]}.
func roll_drops(enemies: Array) -> Dictionary:
	var got: Array = []
	var lost: Array = []
	var mult: float = drop_mult()
	for e in enemies:
		# P6-03: mirror images (illusion) drop nothing.
		if not (e is Dictionary) or not bool(e.get("dead", false)) or bool(e.get("fled", false)) or bool(e.get("illusion", false)):
			continue
		var drops: Array = _enemies_by_id.get(str(e.get("id", "")), {}).get("drops", [])
		var id: String = LootDropsScript.roll(drops, mult, Dice.randf())
		if id == "":
			continue
		if add_item(id, 1) > 0:
			ledger_item(id, 1)
			got.append(id)
		else:
			lost.append(id)
	return {"got": got, "lost": lost}


## Drop-chance multiplier: difficulty × Luz/event loot × Negocio Redondo-style buffs
## (P6-04 loot_pct, the party's best).
func drop_mult() -> float:
	return LootDropsScript.difficulty_mult(str(mission_difficulty.get("id", selected_difficulty_id))) * loot_mult() \
		* (1.0 + TrapRulesScript.party_best(party, "loot_pct") / 100.0) * ModifiersScript.mult(active_modifier(), "drop_pct")


## Colones a won fight in this room pays (room reward × difficulty).
func combat_reward(node_id: String) -> int:
	var nd: Dictionary = mission_nodes_index.get(node_id, {})
	return int(round(int(nd.get("reward_colones", 0)) * float(mission_difficulty.get("reward", 1.0)) * loot_mult()))


## Town events: colones found (fights, curios) and items found this mission.
func loot_mult() -> float:
	# Town event bonus, times the Luz tier's loot bonus (darker pays more, P1-17).
	# P8-06: and the season's loot_pct.
	return (1.0 + float(mission_event.get("loot_pct", 0)) / 100.0) * LightSystemScript.loot_mult(mission_light) \
		* ModifiersScript.mult(active_modifier(), "loot_pct") * pay_mult()


## P9-12a: the share of every colón the clauses leave (objective, fights, curios, bounties).
func pay_mult() -> float:
	return ClausesScript.down(clauses, "pay_pct")


func items_mult() -> int:
	return 1 + int(mission_event.get("items_pct", 0)) / 100


func can_camp_at(node_id: String) -> bool:
	return mission_firewood > 0 and not camped_node_ids.has(node_id)


func end_mission_abandon() -> void:
	mission_active = false
	mission_event = {}
	StressSystemScript.virtue_bonus = 0.0
	StressSystemScript.season_mult = 1.0
	CombatResolverScript.death_penalty = 0
	for h in party:
		if h is Dictionary:
			h["camp_buffs"] = []
			h["underlevel_stress_pct"] = 0
	mission_region_data.clear()
	mission_nodes_index.clear()
	mission_roaming = {}
	mission_accounts = {}
	mission = {}
	combat_context.clear()
	combat_return_node_id = ""
	combat_return_victory = false


func mission_neighbors() -> Array:
	return ExpeditionLoaderScript.neighbors(mission_region_data, current_node_id)


func move_to_node(target_id: String) -> bool:
	if not target_id in mission_neighbors():
		return false
	# light_tax: what the mission adds (P9-10b: altars still standing).
	var decay: int = int(mission_params.get("light_decay", 5)) + int(mission_params.get("light_tax", 0))
	mission_light = maxi(mission_light - decay, 0)
	previous_node_id = current_node_id
	current_node_id = target_id
	node_item_uses.clear()
	moves_since_meal += 1
	rooms_since_fight += 1
	if not visited_node_ids.has(target_id):
		visited_node_ids.append(target_id)
		# P6-04: Vista de Águila-style buffs (scout_pct) may reveal the rooms beyond this one.
		if Dice.randi() % 100 < scout_chance():
			if scout_from(target_id) > 0:
				pending_scout_note = tr("Desde aquí se ve más allá: se revelan las salas cercanas.")
	_apply_low_light_stress_on_travel()
	roaming_tick()
	_roll_move_hazards()
	return true


## Reveal the rooms two steps from `node_id` (the neighbours of its neighbours); returns how
## many were new. Curio "reveal_neighbors" and scouting (P6-04) share it.
func scout_from(node_id: String) -> int:
	var added: int = 0
	for n in ExpeditionLoaderScript.neighbors(mission_region_data, node_id):
		for m in [n] + ExpeditionLoaderScript.neighbors(mission_region_data, str(n)):
			if not scouted_node_ids.has(str(m)):
				scouted_node_ids.append(str(m))
				added += 1
	return added


## Chance in % to scout on entering a new room: the party's best scout_pct (P6-04 buffs such
## as Vista de Águila), capped by balance scouting.max_pct.
func scout_chance() -> int:
	return mini(TrapRulesScript.party_best(party, "scout_pct"), BalanceScript.int_of("scouting.max_pct"))


# --- Region hazards (P6-02, doc 05 §1) ----------------------------------------------------

## Rolls the region's "move" hazards after a room move; what fired goes to pending_hazards.
func _roll_move_hazards() -> void:
	for h in RegionHazardsScript.for_trigger(mission_region_data, "move", mission_light):
		if RegionHazardsScript.fires(h, Dice.randf()):
			RecordsScript.blame("hazard", str(h.get("id", "")))
			pending_hazards.append({"name": str(h.get("name", "")), "text": str(h.get("text", "")),
				"lines": apply_event_outcome(h.get("outcome", {}))})


## The region's "fight_start" hazards that fire now (the combat controller applies them).
func roll_fight_hazards() -> Array:
	return RegionHazardsScript.for_trigger(mission_region_data, "fight_start", mission_light).filter(
		func(h): return RegionHazardsScript.fires(h, Dice.randf()))


## Extra night-ambush chance from the region's camp hazards at the current Luz.
func region_ambush_bonus() -> int:
	return RegionHazardsScript.ambush_bonus(mission_region_data, mission_light)


# --- Roaming mini-boss (P2-05, doc 05 §3.2; region "roaming") ----------------------------

func _roaming_cfg() -> Dictionary:
	var rc = mission_region_data.get("generator", {}).get("roaming", null)
	return rc if rc is Dictionary else {}


## The region's roaming mini-boss's name (P6-14: the Cadejo, the Monje del Filo, the Recolector…); "" if none.
func roaming_enemy_name() -> String:
	return str(_enemies_by_id.get(str(_roaming_cfg().get("enemy_id", "")), {}).get("name", ""))


## Rooms the mini-boss may stand in: fights, empty rooms, curios and traps, away from the
## entrance, the camp and the boss.
func _roaming_rooms() -> Array:
	var start: String = str(mission_region_data.get("start_node", ""))
	var near_start: Array = ExpeditionLoaderScript.neighbors(mission_region_data, start)
	return mission_nodes_index.keys().filter(func(id):
		var nd: Dictionary = mission_nodes_index[id]
		return str(id) != start and not near_start.has(str(id)) and str(id) != objective_node_id \
			and not bool(nd.get("is_boss", false)) and ["combat", "empty", "curio", "trap"].has(str(nd.get("type", ""))))


## A room the mini-boss fight "uses up" (fights and empty rooms); a curio or trap room
## still holds its event after the fight.
func roaming_clears_room(node_id: String) -> bool:
	return ["combat", "empty"].has(str(mission_nodes_index.get(node_id, {}).get("type", "")))


## Rolls the region's chance for this difficulty and drops the mini-boss in a room.
func _place_roaming() -> void:
	mission_roaming = {}
	var rc: Dictionary = _roaming_cfg()
	if rc.is_empty():
		return
	var pct: int = int(rc.get("chance_pct", {}).get(str(mission_difficulty.get("id", "")), 0))
	var rooms: Array = _roaming_rooms()
	if rooms.is_empty() or Dice.randi() % 100 >= pct:
		return
	mission_roaming = {"node": str(rooms[Dice.randi() % rooms.size()]), "moves": 0}


## What the party sees when it walks into it.
func roaming_text() -> String:
	return str(_roaming_cfg().get("encounter_text", tr("Algo les cierra el paso.")))


## The room the map marks as the mini-boss's ("" = nobody knows where it is).
func roaming_seen_node() -> String:
	return roaming_node()


func roaming_node() -> String:
	return str(mission_roaming.get("node", ""))


func roaming_here() -> bool:
	return not mission_roaming.is_empty() and roaming_node() == current_node_id


## After each party move: every move_every moves it prowls to a neighbouring room
## (one it may stand in, never the party's).
func roaming_tick() -> void:
	if mission_roaming.is_empty() or roaming_here():
		return
	mission_roaming["moves"] = int(mission_roaming.get("moves", 0)) + 1
	if int(mission_roaming["moves"]) % maxi(int(BalanceScript.req(_roaming_cfg(), "move_every", "region roaming")), 1) != 0:
		return
	var ok: Array = _roaming_rooms()
	var next: Array = ExpeditionLoaderScript.neighbors(mission_region_data, roaming_node()).filter(func(id):
		return ok.has(str(id)) and str(id) != current_node_id)
	if not next.is_empty():
		mission_roaming["node"] = str(next[Dice.randi() % next.size()])


## The mini-boss fight in the current room (like an ambush: no room reward; the bounty is
## paid by finish_roaming). The mini-boss is the elite leader.
func build_roaming_context(node_id: String) -> void:
	var rc: Dictionary = _roaming_cfg()
	var nd: Dictionary = mission_nodes_index.get(node_id, {})
	var saved: Dictionary = nd.duplicate()
	nd["enemy_ids"] = [str(rc.get("enemy_id", "cadejo_negro"))] + Array(rc.get("escort", []))
	nd.erase("is_boss")
	nd["is_elite"] = true
	nd["people"] = {}  # P10: a hunt is a hunt, nobody settles
	nd["reward_colones"] = 0
	build_combat_context_for_node(node_id)
	nd.clear()
	nd.merge(saved)
	combat_context["is_roaming"] = true
	combat_context["is_elite"] = true
	combat_context["surprise"] = ""


## The roaming fight is won: a bounty if the mini-boss died, nothing if it fled. Either way
## it is gone for this expedition. Returns log lines.
func finish_roaming(killed: bool) -> PackedStringArray:
	var rc: Dictionary = _roaming_cfg()
	mission_roaming = {}
	var out: PackedStringArray = PackedStringArray()
	if not killed:
		out.append(tr("Se escapó: esta vez no hay recompensa."))
		return out
	var b: Array = BalanceScript.req(rc, "bounty_colones", "region roaming")
	var pay: int = int(round(Dice.randi_range(int(b[0]), int(b[1])) * float(mission_difficulty.get("reward", 1.0))))
	ledger_add("elites")
	out.append(tr("¡Cazaron al %s!") % str(_enemies_by_id.get(str(rc.get("enemy_id", "")), {}).get("name", tr("mini-jefe"))))
	var rel_line: String = roll_elite_reliquia()
	if rel_line != "":
		out.append(rel_line)
	var frag_line: String = grant_fragmentos(BalanceScript.int_of("fragmentos.roaming_kill"))
	if frag_line != "":
		out.append(frag_line)
	out.append_array(apply_event_outcome({"colones": pay, "random_equipment": bool(rc.get("bounty_equipment", false))}))
	return out


# --- Luz, hunger and provisions (doc 01 §4) ---------------------------------------------

## Walking in the dark (Luz tiers, P1-17): the tier's move_stress to one random living hero,
## or to everyone in the darkest tier.
func _apply_low_light_stress_on_travel() -> void:
	var ms: Dictionary = LightSystemScript.move_stress(mission_light)
	if int(ms["amount"]) <= 0:
		return
	var living: Array = []
	for h in party:
		if h is Dictionary and not h.get("dead", false):
			living.append(h)
	if living.is_empty():
		return
	var victims: Array = living if bool(ms["all"]) else [living[Dice.randi() % living.size()]]
	for v in victims:
		for _x in StressSystemScript.add_stress(v, int(ms["amount"])):
			pass


## Travel hunger (P1-18): time to stop and eat.
func hunger_due() -> bool:
	return moves_since_meal >= hunger_every()


## Moves between meals: the balance number less what a clause takes (P9-12a).
func hunger_every() -> int:
	return maxi(BalanceScript.int_of("hunger.every_moves") - ClausesScript.total(clauses, "hunger_moves"), 1)


## A hunger stop: `fed` gallo pinto are shared, one per hero (capped by what the party carries),
## the rest go hungry. Resets the count. Returns log lines.
func travel_meal(fed: int) -> PackedStringArray:
	var n: int = clampi(fed, 0, mini(item_count("gallo_pinto"), CampingSystemScript.travel_meal_cost(party)))
	n = CampingSystemScript.travel_rations_eaten(party, n)
	if n > 0:
		remove_item("gallo_pinto", n)
	moves_since_meal = 0
	var logs: PackedStringArray = PackedStringArray()
	if n > 0:
		logs.append(tr("Comen %d gallo pinto.") % n)
	logs.append_array(CampingSystemScript.travel_meal(party, n))
	return logs


## Recommended provisions the inventory is short of: [{id, name, missing, price}] (price =
## this week's Pulpería price for all of them). Each region has two kits (P5-02e):
## "short" for a run straight to the boss, "full" for exploring every room.
func missing_provisions(region_path: String = "", kit: String = "short") -> Array:
	var r: Dictionary = ExpeditionLoaderScript.load_region(region_path if region_path != "" else selected_mission_region_path)
	var out: Array = []
	var kits = r.get("provisions", {})
	var prov = kits.get(kit, {}) if kits is Dictionary else {}
	if not prov is Dictionary:
		return out
	if region_path == "":
		prov = _mission_kit(prov, kit)
	prov = kit_under_clauses(prov)
	for iid in prov:
		var miss: int = int(prov[iid]) - item_count(str(iid))
		if miss > 0:
			out.append({"id": str(iid), "name": str(get_item(str(iid)).get("name", iid)), "missing": miss, "price": miss * item_price(str(iid))})
	return out


## P9-12a: a kit for this campaign's rules: more food when hunger comes sooner, more candles when
## the Luz burns faster.
func kit_under_clauses(kit: Dictionary) -> Dictionary:
	if clauses.is_empty():
		return kit
	var out: Dictionary = kit.duplicate()
	var more: Dictionary = {"gallo_pinto": BalanceScript.num("hunger.every_moves") / hunger_every(),
		"candela_sebo": ClausesScript.up(clauses, "light_decay_pct")}
	for id in more:
		if out.has(id):
			out[id] = ceili(int(out[id]) * float(more[id]) - 0.001)  # structural: float noise
	return out


## P9-10: the kit for the mission picked in the hub (mission_state.gd); the region's own for the boss hunt.
func _mission_kit(region_kit: Dictionary, _kit: String) -> Dictionary:
	return region_kit


## Alforja slots the kit's missing provisions would need beyond the free ones (P6-52; 0 = it
## fits). Topping up stacks already carried takes no new slot.
func provisions_slots_short(region_path: String = "", kit: String = "short") -> int:
	var need: int = 0
	for m in missing_provisions(region_path, kit):
		var iid: String = str(m["id"])
		var stack: int = maxi(int(get_item(iid).get("max_stack", 1)), 1)
		var room: int = 0
		for slot in inventory:
			if str(slot["id"]) == iid:
				room += maxi(stack - int(slot["qty"]), 0)
		var extra: int = maxi(int(m["missing"]) - room, 0)
		need += ceili(float(extra) / float(stack))
	return maxi(need - maxi(inventory_slots() - inventory.size(), 0), 0)


## Buys every missing provision of that kit it can. Returns a message for the hub.
func buy_missing_provisions(region_path: String = "", kit: String = "short") -> String:
	var bought: int = 0
	var last: String = ""
	for m in missing_provisions(region_path, kit):
		for _k in int(m["missing"]):
			var before: int = item_count(str(m["id"]))
			last = buy_item(str(m["id"]))
			if item_count(str(m["id"])) == before:
				return tr("Compraste %d provisiones. %s") % [bought, last] if bought > 0 else last
			bought += 1
	return tr("Compraste %d provisiones para el camino.") % bought


## "Apagar la candela" (DD: lowering the torch): less Luz for more loot and more danger.
func snuff_light() -> int:
	var before: int = mission_light
	mission_light = maxi(mission_light - BalanceScript.int_of("light.snuff"), 0)
	return before - mission_light


# --- Rooms ------------------------------------------------------------------------------

## Grid position of a room (generated maps only), or Vector2i(-1, -1).
func node_pos(node_id: String) -> Vector2i:
	var p = mission_nodes_index.get(node_id, {}).get("pos", null)
	if p is Array and p.size() >= 2:
		return Vector2i(int(p[0]), int(p[1]))
	return Vector2i(-1, -1)


## Neighbor of the current room in a grid direction (e.g. Vector2i.UP), or "".
func neighbor_in_direction(dir: Vector2i) -> String:
	var here: Vector2i = node_pos(current_node_id)
	for nid in mission_neighbors():
		if node_pos(str(nid)) - here == dir:
			return str(nid)
	return ""


## Fog of war (docs/01 §4.3): a room's type is known once visited or next to a visited room.
func is_room_revealed(node_id: String) -> bool:
	if visited_node_ids.has(node_id) or node_id == objective_node_id or scouted_node_ids.has(node_id):
		return true
	for v in visited_node_ids:
		if ExpeditionLoaderScript.neighbors(mission_region_data, str(v)).has(node_id):
			return true
	return false


func current_node() -> Dictionary:
	return mission_nodes_index.get(current_node_id, {})


## After a retreat from a fight: the party is back in the room it came from. No Luz or
## hunger cost; the room they left keeps its enemies. False if there is no room to go back to.
func retreat_to_previous_room() -> bool:
	if previous_node_id == "" or not mission_nodes_index.has(previous_node_id):
		return false
	var left: String = current_node_id
	current_node_id = previous_node_id
	previous_node_id = left
	node_item_uses.clear()
	return true


func is_node_cleared(node_id: String) -> bool:
	return cleared_node_ids.has(node_id)


func mark_node_cleared(node_id: String) -> void:
	if not cleared_node_ids.has(node_id):
		cleared_node_ids.append(node_id)


# --- Cuentas pendientes (P10, docs/17; rules in scripts/domain/accounts.gd) --------------

## What the rules need to know from outside the fight.
func account_ctx() -> Dictionary:
	return {"ledger": bool(mission_accounts.get("ledger", false)), "light": mission_light, "colones": colones,
		"names": records["accounts"]["names"], "difficulty": str(mission_difficulty.get("id", ""))}


## Every ghost of the map gets somebody from the region's list, once each per expedition, and half the
## maps with a nameless one are sure to hold a curio with a name. Drawn from the map's own seed.
func _place_people(r: Dictionary) -> void:
	var here: Dictionary = AccountsScript.region(str(r.get("region_id", "")))
	if here.is_empty():
		return
	current_region_id = str(r["region_id"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([r.get("seed", 0), "cuentas"])
	var pick := func(n: int) -> int: return rng.randi_range(0, n - 1)
	var curios: Array = []
	for n in r.get("nodes", []):
		if n is Dictionary:
			_name_people(n, pick)
			if n.has("curio_id") and str(n.get("type", "")) == "curio":
				curios.append(n)
	var clues: Array = AccountsScript.data().get("name_curios", [])
	var lost: bool = r.get("nodes", []).any(func(n): return n is Dictionary and n.get("people", {}).keys().any(func(k):
		return bool(AccountsScript.kind(k).get("nameless", false)) and n["people"][k].any(func(p): return not records["accounts"]["names"].has(p))))
	if lost and rng.randf() < BalanceScript.num("accounts.name_map_share") and not curios.is_empty() \
			and not curios.any(func(n): return clues.has(str(n["curio_id"]))):
		curios[pick.call(curios.size())]["curio_id"] = clues[pick.call(clues.size())]


## Who the ghosts of a room are: node.people = {kind: [people]}. One too many for the list becomes another
## enemy of the region.
func _name_people(nd: Dictionary, pick: Callable) -> void:
	var here: Dictionary = AccountsScript.region(current_region_id)
	if here.is_empty() or Array(nd.get("enemy_ids", [])).is_empty():
		return
	var met: Array = mission_accounts.get("met", [])
	var ids: Array = Array(nd["enemy_ids"]).duplicate()
	var people: Dictionary = {}
	for i in ids.size():
		var id: String = str(ids[i])
		if Array(here.get(id, [])).is_empty():
			continue
		if bool(AccountsScript.kind(id).get("per_difficulty", false)):
			people[id] = [str(here[id][0])]
			continue
		var free: Array = AccountsScript.open_people(records["accounts"], current_region_id, id).filter(func(p): return not met.has("%s/%s" % [id, p]))
		if free.is_empty():
			var gen: Dictionary = mission_region_data.get("generator", {})
			var pool: Array = gen.get("elite_pool" if i == 0 and bool(nd.get("is_elite", false)) else "enemy_pool", []).filter(func(x): return not here.has(str(x)) and enemy_size(str(x)) == 1)
			if not pool.is_empty():
				ids[i] = str(pool[pick.call(pool.size())])
				if i == 0 and nd.has("enemy_id"):
					nd["enemy_id"] = ids[i]
			continue
		var who: String = str(free[pick.call(free.size())])
		met.append("%s/%s" % [id, who])
		if not people.has(id):
			people[id] = []
		people[id].append(who)
	mission_accounts["met"] = met
	nd["enemy_ids"] = ids
	nd["people"] = people


## Writes on each ghost of the squad who it is and what being killed before has earned it.
func _give_accounts(squad: Array, people: Dictionary) -> void:
	var left: Dictionary = people.duplicate(true)
	for en in squad:
		var id: String = str(en["id"])
		if Array(left.get(id, [])).is_empty():
			continue
		var who: String = str(left[id].pop_front())
		var k: Dictionary = AccountsScript.kind(id)
		var row: Dictionary = AccountsScript.row_of(records["accounts"], current_region_id, id, who)
		en["account"] = id
		en["person"] = who
		en["interest"] = AccountsScript.interest(id, int(row["kills"]))
		if int(en["interest"]) > 0:
			var up: float = 1.0 + int(en["interest"]) / 100.0
			en["hp_max"] = int(ceil(int(en["hp_max"]) * up))
			en["hp"] = en["hp_max"]
			en["dmg_mult"] = float(en.get("dmg_mult", 1.0)) * up
		if bool(k.get("per_difficulty", false)):
			en["paid_before"] = (row["settled"] as Array).has(str(mission_difficulty.get("id", "")))
		elif bool(row["heard"]) and not bool(k.get("nameless", false)):
			en["name"] = who


func account_row(enemy: Dictionary, make: bool = false) -> Dictionary:
	return AccountsScript.row_of(records["accounts"], current_region_id, str(enemy.get("account", "")), str(enemy.get("person", "")), make)


## Whether what this kind wants is already written down.
func account_known(enemy: Dictionary) -> bool:
	return AccountsScript.kind_heard(records["accounts"], str(enemy.get("account", "")))


func hear_account(enemy: Dictionary) -> void:
	account_row(enemy, true)["heard"] = true
	bestiary_note("heard", enemy)
	log_ghost("heard", enemy)


## The ghost left with its account closed: it is out of the room for good, also if the party retreats.
## `others`: the enemies still standing; with none the fight is won, and the room keeps its list.
func close_account(enemy: Dictionary, others: Array) -> void:
	var id: String = str(enemy["account"])
	var who: String = str(enemy.get("person", ""))
	if who != "":
		var row: Dictionary = account_row(enemy, true)
		row["heard"] = true
		var diff: String = str(mission_difficulty.get("id", ""))
		if not row["settled"].has(diff):
			row["settled"].append(diff)
	bestiary_note("settled", enemy)
	log_ghost("settled", enemy)
	ledger_add("settled")
	var nd: Dictionary = mission_nodes_index.get(str(combat_context.get("node_id", "")), {})
	if others.is_empty() or bool(combat_context.get("is_ambush", false)) or not Array(nd.get("people", {}).get(id, [])).has(who):
		return
	nd["people"][id].erase(who)
	var at: int = nd["enemy_ids"].find(id)
	if at == 0:
		nd["leader_left"] = true
	if at >= 0:
		nd["enemy_ids"].remove_at(at)
	if nd["enemy_ids"].is_empty():
		nd["enemy_ids"] = others.map(func(e): return str(e.get("id", "")))


## A fight was won: whoever was killed keeps the account open, with interest.
func count_killed_ghosts(enemies: Array) -> void:
	for e in enemies:
		if str(e.get("account", "")) != "" and bool(e.get("dead", false)) and not bool(e.get("fled", false)):
			if str(e.get("person", "")) != "":
				account_row(e, true)["kills"] += 1
			log_ghost("killed", e)


## The Mandador fell: his ledger is the party's until the expedition ends. False if it already was.
func take_ledger(enemy_id: String) -> bool:
	if bool(mission_accounts.get("ledger", false)) or AccountsScript.region(current_region_id).is_empty() \
			or not (AccountsScript.data().get("ledger_from", []) as Array).has(enemy_id):
		return false
	mission_accounts["ledger"] = true
	return true


## What a curio of the region has written in it: the name of a ghost nobody could call yet, the ledger.
func _account_clue(curio_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var here: Dictionary = AccountsScript.region(current_region_id)
	if here.is_empty():
		return out
	if (AccountsScript.data().get("name_curios", []) as Array).has(curio_id):
		var known: Array = records["accounts"]["names"]
		var lost: Array = []
		for k in here:
			if bool(AccountsScript.kind(str(k)).get("nameless", false)):
				lost.append_array(AccountsScript.open_people(records["accounts"], current_region_id, str(k)).filter(func(p): return not known.has(p)))
		# Somebody who is on this map first.
		var near: Array = lost.filter(func(p): return (mission_accounts.get("met", []) as Array).any(func(m): return str(m).ends_with("/" + str(p))))
		if not lost.is_empty():
			var who: String = str((near if not near.is_empty() else lost)[0])
			known.append(who)
			out.append(tr("Hay un nombre anotado: %s.") % who)
	if (AccountsScript.data().get("ledger_curios", []) as Array).has(curio_id) and not bool(mission_accounts.get("ledger", false)):
		mission_accounts["ledger"] = true
		out.append(tr("Se llevan la libreta: con ella se le cierra la cuenta a cualquier peón."))
	return out


static func _with_clue(outcome: Dictionary, clue: PackedStringArray) -> Dictionary:
	if clue.is_empty():
		return outcome
	var out: Dictionary = outcome.duplicate()
	out["clue"] = Array(clue)
	return out


## Telemetry of the P10 playtest (P10-07): met | heard | settled | killed.
func log_ghost(what: String, enemy: Dictionary) -> void:
	Telemetry.log_event("ghost", {"what": what, "id": str(enemy.get("account", "")), "person": str(enemy.get("person", "")),
		"interest": int(enemy.get("interest", 0)), "region": current_region_id, "difficulty": str(mission_difficulty.get("id", ""))})


# --- Building a fight (doc 13 §3.4) -----------------------------------------------------

## HP multiplier per member for a squad of n (fights stay short when 3-4 enemies show up).


## HP multiplier of a room's leader: boss or elite (data/balance.json "enemies"), else 1.
func leader_hp_mult(nd: Dictionary) -> float:
	if bool(nd.get("is_boss", false)):
		return BalanceScript.num("enemies.boss_hp_mult")
	if bool(nd.get("is_elite", false)) and not bool(nd.get("leader_left", false)):
		return BalanceScript.num("enemies.elite_hp_mult")
	return 1.0


## Builds combat_context["enemies"] for a room: fresh copies with scaled HP; duplicate
## names get A/B/C. combat_context["enemy"] is the leader (kept for older callers).
func build_combat_context_for_node(node_id: String) -> void:
	var nd0: Dictionary = mission_nodes_index.get(node_id, {})
	if not nd0.has("people"):
		_name_people(nd0, func(n: int) -> int: return Dice.randi() % n)
	var ids: Array = nd0.get("enemy_ids", [])
	if ids.is_empty():
		ids = [str(nd0.get("enemy_id", "espanto"))]
	ids = expand_packs(ids)
	var squad: Array = []
	var seen: Dictionary = {}
	for k in ids.size():
		var mult: float = leader_hp_mult(nd0) if k == 0 else 1.0
		# The boss keeps full HP; everyone else is scaled for the squad size.
		var en: Dictionary = make_enemy(str(ids[k]), 0 if (k == 0 and bool(nd0.get("is_boss", false))) else ids.size(), mult)
		if en.is_empty():
			en = make_enemy("espanto", ids.size())
		seen[str(en["id"])] = int(seen.get(str(en["id"]), 0)) + 1
		squad.append(en)
	var counts: Dictionary = {}
	for en in squad:
		if int(seen[str(en["id"])]) > 1:
			counts[str(en["id"])] = int(counts.get(str(en["id"]), 0)) + 1
			en["name"] = "%s %s" % [en.get("name", "?"), "ABCD"[int(counts[str(en["id"])]) - 1]]
	_give_accounts(squad, nd0.get("people", {}))
	_build_single_context(node_id)
	var leader: Dictionary = squad[0]
	# Formation (P1-03a): each enemy stands by its preferred positions ("ranks"); ties keep
	# the generator's order, so the leader/boss stays ahead of escorts of the same kind.
	combat_context["enemies"] = FormationScript.sort_squad(squad)
	combat_context["enemy"] = leader
	# Luz tiers (P1-17): a normal fight may open with one side surprised; never the boss.
	combat_context["surprise"] = "" if bool(nd0.get("is_boss", false)) else LightSystemScript.roll_surprise(mission_light)


## A fresh enemy for a fight: catalog copy, HP scaled for a squad of `squad_size` (0 = no
## scaling, e.g. the boss) and by `hp_mult`, plus the expedition difficulty. {} if unknown.
## Also used for enemies that join mid-fight (P2-04 reinforcements).
func make_enemy(enemy_id: String, squad_size: int, hp_mult: float = 1.0) -> Dictionary:
	var raw_en = _enemies_by_id.get(enemy_id, {})
	if not raw_en is Dictionary or (raw_en as Dictionary).is_empty():
		return {}
	# P6-06: a boss's Veterano / Campeón variant (doc 05 §3), before the difficulty numbers.
	var en: Dictionary = BossTiersScript.apply(raw_en as Dictionary, str(mission_difficulty.get("id", selected_difficulty_id)))
	var hp: float = float(en.get("hp_max", 40)) * hp_mult
	if squad_size > 0:
		var scales: Array = BalanceScript.arr("enemies.squad_hp_scale")
		hp *= float(scales[mini(squad_size, scales.size() - 1)])
	hp *= float(mission_difficulty.get("enemy_hp", 1.0))
	# P8-06: the season's enemy_hp_pct by family.
	hp *= ModifiersScript.enemy_hp_mult(active_modifier(), str(en.get("family", ""))) * ClausesScript.up(clauses, "foe_hp_pct")
	en["hp_max"] = maxi(int(ceil(hp)), 1)
	en["hp"] = en["hp_max"]
	en["dead"] = false
	en["accuracy"] = int(en.get("accuracy", 8)) + int(mission_difficulty.get("enemy_accuracy", 0))
	en["dmg_mult"] = float(mission_difficulty.get("enemy_dmg", 1.0)) * ClausesScript.up(clauses, "foe_dmg_pct")
	en["stress_mult"] = float(mission_difficulty.get("enemy_stress", 1.0))
	# Tougher tiers resist ailments more (doc 05 §4: +10% Veterano, +20% Campeón).
	var er: int = int(mission_difficulty.get("enemy_resist", 0))
	if er != 0 and en.get("status_resist", null) is Dictionary:
		for rk in en["status_resist"]:
			en["status_resist"][rk] = int(en["status_resist"][rk]) + er
	# P10: servants a boss calls have an account too, but no name in the list.
	if AccountsScript.region(current_region_id).get(enemy_id, null) == [] and not AccountsScript.kind(enemy_id).is_empty():
		en["account"] = enemy_id
	# P6-40: in a region already cleared, the mutations of every boss beaten so far.
	StoryScript.apply_mutations(en, StoryScript.active_mutations(current_region_id, _region_is_cleared, story_flags))
	return en


## Enemies with "pack" N come in groups (Ratas de troje, P2-04): each one in the squad pulls
## in more of its kind, up to N, while the squad has room (4).
func expand_packs(ids: Array) -> Array:
	# P6-03: a squad fills at most 4 positions; a large enemy (size 2) takes two.
	var out: Array = []
	var used: int = 0
	for id in ids:
		var sz: int = enemy_size(str(id))
		if used + sz > 4:
			continue
		out.append(id)
		used += sz
	for id in ids:
		var pack: int = int((_enemies_by_id.get(str(id), {}) as Dictionary).get("pack", 0))
		while pack > 1 and out.count(id) < pack and used + enemy_size(str(id)) <= 4:
			out.append(id)
			used += enemy_size(str(id))
	return out


## The Spanish name of an enemy family ("" if unknown).
func family_name(family: String) -> String:
	return str(_family_names.get(family, ""))


## Positions an enemy takes up (1, or 2 for a large one; P6-03).
func enemy_size(enemy_id: String) -> int:
	return clampi(int((_enemies_by_id.get(enemy_id, {}) as Dictionary).get("size", 1)), 1, 2)


func _build_single_context(node_id: String) -> void:
	var nd: Dictionary = mission_nodes_index.get(node_id, {})
	var en: Dictionary = {}
	var eid: String = str(nd.get("enemy_id", ""))
	if eid != "" and _enemies_by_id.has(eid):
		var raw_en: Variant = _enemies_by_id[eid]
		if raw_en is Dictionary:
			en = (raw_en as Dictionary).duplicate(true)
	if en.is_empty() and nd.get("enemy") is Dictionary:
		en = (nd["enemy"] as Dictionary).duplicate(true)
	if en.is_empty():
		en = {
			"id": "espanto",
			"name": tr("Espanto del Sótano"),
			"hp_max": 45,
			"speed": 4,
			"dodge": 5,
			"accuracy": 8,
		}
	var hp_max: int = int(en.get("hp_max", 40))
	hp_max = int(ceili(float(hp_max) * leader_hp_mult(nd)))
	en["hp_max"] = hp_max
	en["hp"] = hp_max
	en["dead"] = false
	combat_context = {
		"node_id": node_id,
		"enemy": en,
		"reward_colones": int(nd.get("reward_colones", 0)),
		"is_elite": bool(nd.get("is_elite", false)),
		"is_boss": bool(nd.get("is_boss", false)),
	}


func clear_combat_return_flags() -> void:
	combat_return_victory = false
	combat_return_node_id = ""


# --- Objective and end of the expedition ------------------------------------------------

func apply_objective_rewards() -> void:
	var rew: int = int(round(int(mission_params.get("objective_reward", 0)) * float(mission_difficulty.get("reward", 1.0)) * pay_mult()))
	colones += rew
	ledger_add("objective_colones", rew)
	# P3-16: Reliquias del Abuelo for clearing the objective, by difficulty.
	# P9-10: a longer mission adds its own.
	var rq: int = int(ResolveSystemScript.difficulty(str(mission_difficulty.get("id", selected_difficulty_id))).get("reliquias", 0)) + int(mission.get("reliquias", 0))
	if rq > 0:
		grant_reliquias(rq)
	# P6-05: Fragmentos Infernales for the boss, by difficulty.
	var fq: int = int(ResolveSystemScript.difficulty(str(mission_difficulty.get("id", selected_difficulty_id))).get("fragmentos", 0))
	if fq > 0 and is_boss_hunt():
		grant_fragmentos(fq)


## What the victory screen says about the mission (P9-10; mission_state.gd fills it in).
func mission_summary() -> Dictionary:
	return {}


## Objective done: pay out, give every survivor Resolve XP, build the victory summary.
## Call before end_mission_abandon(); returns last_expedition_summary.
func complete_mission() -> Dictionary:
	apply_objective_rewards()
	# P6-01: the boss is beaten; record it and open the next regions (P9-10: the boss hunt only).
	var hunt: bool = is_boss_hunt()
	var classes_before: Array = unlocked_class_ids()
	var first_clear: bool = hunt and not _region_is_cleared(current_region_id)
	var chapter_before: Dictionary = current_chapter()
	var flags_before: Dictionary = story_flags.duplicate()
	var act_before: Dictionary = StoryScript.next_act(story_flags) if hunt and current_region_id == StoryScript.finale_region() else {}
	var opened: PackedStringArray = record_region_clear(current_region_id, str(mission_difficulty.get("id", selected_difficulty_id))) if hunt else PackedStringArray()
	var classes_opened: PackedStringArray = _classes_opened_since(classes_before)
	# Rumor de botija: the treasure is dug up at the end.
	var tr = mission_event.get("treasure", null)
	if tr is Array and tr.size() >= 2:
		var gold: int = Dice.randi_range(int(tr[0]), int(tr[1]))
		colones += gold
		ledger_add("treasure_colones", gold)
	# Ladrón de gallinas: the stolen items turn up in the dungeon.
	for id in stolen_items:
		ledger_item(str(id), add_item(str(id), 1))
	stolen_items.clear()
	var xp: int = int(mission_difficulty.get("xp", 2))
	var heroes: Array = []
	for h in party:
		if not h is Dictionary:
			continue
		var snap: Dictionary = mission_start_snapshot.get(int(h.get("uid", 0)), {})
		var e: Dictionary = {
			"uid": int(h.get("uid", 0)), "hero_id": str(h.get("hero_id", "")), "sex": str(h.get("sex", "")), "name": str(h.get("name", "?")),
			"class_name": str(h.get("class_name", "")), "dead": bool(h.get("dead", false)),
			"xp_gained": 0, "level_before": int(h.get("resolve_level", 0)), "level_after": int(h.get("resolve_level", 0)),
			"affliction_id": str(h.get("affliction_id", "")), "virtud_id": str(h.get("virtud_id", "")),
			"new_affliction": false, "new_virtud": false,
		}
		if not e["dead"]:
			var res: Dictionary = ResolveSystemScript.grant_xp(h, xp)
			e["xp_gained"] = xp
			e["level_after"] = int(res["level_after"])
			if int(res["level_after"]) != int(res["level_before"]):
				recompute_stats(h)
		e["new_affliction"] = e["affliction_id"] != "" and e["affliction_id"] != str(snap.get("affliction_id", ""))
		e["new_virtud"] = e["virtud_id"] != "" and e["virtud_id"] != str(snap.get("virtud_id", ""))
		e["resolve_xp"] = int(h.get("resolve_xp", 0))
		e["hp"] = int(h.get("hp", 0))
		e["hp_max"] = int(h.get("hp_max", 1))
		e["stress"] = int(h.get("stress", 0))
		heroes.append(e)
	last_expedition_summary = {
		"region_name": str(mission_region_data.get("name", tr("Expedición"))),
		"difficulty_name": tr("%s, nivel %d") % [str(mission_difficulty.get("name", "")), int(mission_difficulty.get("level", 1))],
		"xp": xp,
		"ledger": mission_ledger.duplicate(true),
		"heroes": heroes,
		"regions_opened": opened,
		"classes_opened": classes_opened,
		# P6-40: the first time a boss falls, its memory and the mutation it spreads.
		"memory": str(StoryScript.fragment_for_region(current_region_id).get("title", "")) if first_clear else "",
		"mutation": StoryScript.mutation_for_region(current_region_id).duplicate() if first_clear else {},
		"chapter": str(current_chapter().get("title", "")) if current_chapter() != chapter_before else "",
		# P6-41: ritual components found on this run, the key put together, the final arc opened.
		"components": StoryScript.components().filter(func(c): return story_flags.get(StoryScript.component_flag(str(c.get("id", ""))), false) \
			and not flags_before.get(StoryScript.component_flag(str(c.get("id", ""))), false)).map(func(c): return str(c.get("name", ""))),
		"key_done": story_flags.get("porton_key", false) and not flags_before.get("porton_key", false),
		"final_arc_opened": story_flags.get("final_arc_open", false) and not flags_before.get("final_arc_open", false),
		# P6-42: an act of the final arc beaten, and whether the finale (the ending choice) comes next.
		"act": str(act_before.get("title", "")),
		"act_after": str(act_before.get("after", "")),
		"finale": finale_pending(),
		"mission": mission_summary(),
	}
	return last_expedition_summary


# --- Building a fight (doc 13 §3.4) -----------------------------------------------------

## Night ambush at a camp (doc 07 §6): 2–3 monsters from the region's pool, no payout.
## A surprise fight in `node_id` (night ambush, or an event outcome "ambush"): region
## monsters that act first in round 1 and pay nothing. `count` [min, max] overrides the camp's.
func build_ambush_context(node_id: String, count: Array = []) -> void:
	var gen: Dictionary = mission_region_data.get("generator", {})
	var pool: Array = gen.get("enemy_pool", ["espanto"])
	var cnt: Array = count if count.size() == 2 else CampingSystemScript.data().get("ambush", {}).get("enemy_count", [2, 3])
	var n: int = Dice.randi_range(int(cnt[0]), int(cnt[1]))
	var ids: Array = []
	for _k in n:
		ids.append(str(pool[Dice.randi() % pool.size()]))
	var nd: Dictionary = mission_nodes_index.get(node_id, {})
	var saved: Dictionary = nd.duplicate()
	nd["enemy_ids"] = ids
	nd.erase("people")
	nd.erase("is_boss")
	nd.erase("is_elite")
	nd["reward_colones"] = 0
	build_combat_context_for_node(node_id)
	nd.clear()
	nd.merge(saved)
	combat_context["is_ambush"] = true
	combat_context["surprise"] = ""
