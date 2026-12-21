extends Node


## Party, currencies, JSON catalogs, expedition mission (in-memory only during play).


const DataLoaderScript := preload("res://scripts/data/data_loader.gd")
const ClassUnlocksScript := preload("res://scripts/domain/class_unlocks.gd")
const StoryScript := preload("res://scripts/domain/story.gd")
const HintsScript := preload("res://scripts/domain/hints.gd")

const ExpeditionLoaderScript := preload("res://scripts/domain/expedition_loader.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const MapGeneratorScript := preload("res://scripts/domain/map_generator.gd")
const ItemEffectsScript := preload("res://scripts/domain/item_effects.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const TownEventsScript := preload("res://scripts/domain/town_events.gd")
const SkillRanksScript := preload("res://scripts/domain/skill_ranks.gd")
const SkillLoadoutScript := preload("res://scripts/domain/skill_loadout.gd")
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const BossTiersScript := preload("res://scripts/domain/boss_tiers.gd")
const RegionHazardsScript := preload("res://scripts/domain/region_hazards.gd")
const LootDropsScript := preload("res://scripts/domain/loot_drops.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const HeroDamageScript := preload("res://scripts/domain/hero_damage.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const TrapRulesScript := preload("res://scripts/domain/trap_rules.gd")
const LightSystemScript := preload("res://scripts/domain/light_system.gd")
const HubActivitiesScript := preload("res://scripts/domain/hub_activities.gd")
const QuirksScript := preload("res://scripts/domain/quirks.gd")
const BuildingUpgradesScript := preload("res://scripts/domain/building_upgrades.gd")
const FeriaScript := preload("res://scripts/domain/feria.gd")
const GearRanksScript := preload("res://scripts/domain/gear_ranks.gd")
const ModifiersScript := preload("res://scripts/domain/modifiers.gd")
const ItemSetsScript := preload("res://scripts/domain/item_sets.gd")
const CurseRulesScript := preload("res://scripts/domain/curse_rules.gd")


const HEROES_PATH := "res://data/heroes.json"

const SKILLS_PATH := "res://data/skills.json"
const ENEMIES_PATH := "res://data/enemies.json"
const ITEMS_PATH := "res://data/items.json"
const CURIOS_PATH := "res://data/curios.json"
const EQUIP_SLOTS := ["weapon", "armor", "accessory1", "accessory2"]
const ELEMENT_NAMES := {  # i18n (translated where shown)
	"fuego": "Fuego", "hielo": "Hielo", "rayo": "Rayo", "agua": "Agua",
	"tierra": "Tierra", "viento": "Viento", "sagrado": "Sagrado", "oscuridad": "Oscuridad",
}

const DEFAULT_REGION_PATH := "res://data/regions/sotanos.json"
## Regions, their order and unlocks are data (P6-01): data/regions.json, rules in
## scripts/domain/region_progress.gd. regions_cleared records each boss beaten.


## v24 is the P9 version: every P9 task adds its own keys to it (unreleased, so no bump per
## task), and each key must load with a safe default when it is missing.
const SAVE_VERSION := 24
const PARTY_SIZE := 4
## EBAIS (hub clinic): colones per missing HP, with a minimum per visit.
## Items sell for half their buying price (owner, 2026-11-07).


## Colones gained / spent since the last week ended (P5-01 telemetry; saved).
var week_colones_in: int = 0
var week_colones_out: int = 0
## Every change goes through the setter, so the week's money in and out is counted without
## touching the many places that pay or charge.
var colones: int = BalanceScript.int_of("hub.start_colones"):
	set(v):
		if dev_infinite_money:
			colones = DEV_MONEY
			return
		if v > colones:
			week_colones_in += v - colones
		elif v < colones:
			week_colones_out += colones - v
		colones = v


# --- Balance limits and prices (data/balance.json, P1-06) ---------------------------

## Alforja slots: the base plus the Pulpería's Despensa Central (P6-50).
func inventory_slots() -> int:
	return BalanceScript.int_of("limits.inventory_slots") + int(upgrade_effect("pulperia", "extra_inventory"))


## The hacienda's beds: the Terminal's Dormitorios de Cuadrilla (P6-50, data/upgrades.json).
func roster_cap() -> int:
	return int(upgrade_effect("terminal", "roster_cap"))


## Weekly candidates at the Terminal: the base plus Rutas Regionales (P6-50).
func recruit_pool_size() -> int:
	return BalanceScript.int_of("limits.recruit_pool") + int(upgrade_effect("terminal", "extra_recruits"))


func graveyard_cap() -> int:
	return BalanceScript.int_of("limits.graveyard_cap")


func light_max() -> int:
	return BalanceScript.int_of("light.max")

var week: int = 1


var _heroes_by_id: Dictionary = {}

var _skills_by_id: Dictionary = {}

var _enemies_by_id: Dictionary = {}


## Every hero the player owns (max roster_cap()).
var roster: Array = []
## Heroes going on the next/current expedition, in rank order (max PARTY_SIZE).
## Same dictionaries as in `roster`, so combat changes show up in both.
var party: Array = []
## Candidates at the Terminal de Buses, refreshed every week.
var recruit_pool: Array = []
## Feria Nocturna (P3-05a): this week's accessories on the stall (ids, one of each).
var feria_stock: Array = []
## The Taller's weapons and armor this week (P3-05e, owner 2026-11-22): ids, one of each.
var taller_stock: Array = []
var _next_uid: int = 1
## load_texture's cache of pictures read straight from a PNG (not imported yet): path ->
## WeakRef, so one stays only while a node still shows it (P7-06: a strong cache of every
## texture kept each portrait, sprite and enemy ever drawn in memory for the whole session).
## Imported textures need none: ResourceLoader shares a loaded resource while it is in use.
var _tex_cache: Dictionary = {}
## True while a fight is on: only `equip_turn_hero` may change equipment, and it costs
## their turn (owner 2026-11-08; before that gear was fully locked in combat).
var equip_locked: bool = false
## The hero waiting for orders during a fight ({} otherwise).
var equip_turn_hero: Dictionary = {}
## Short report of what happened at the end of the last expedition (hub status line).
var last_week_report: String = ""


## Expedition: not persisted mid-mission (cleared on load).

var mission_active: bool = false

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
## P6-01: region id -> {difficulty id: times its boss was beaten}. Opens the next regions.
var regions_cleared: Dictionary = {}
## P6-40: story flags (flag -> true), e.g. frag_<region> once that boss's memory is found.
## Later story beats (P6-41 portal key) add their own flags here.
var story_flags: Dictionary = {}
## P6-40: Diario del abuelo entries already opened (entry id -> true), for the "new" mark.
var journal_read: Dictionary = {}
## P7-02: tutorial hints already shown (ids from data/hints.json), so each shows once.
var hints_seen: Array = []
## P6-02: what region hazards did on the last room move, for the expedition screen
## ([{name, text, lines}]); the screen shows and clears it.
var pending_hazards: Array = []
## P6-04 scouting: a line for the expedition log when entering a room revealed more of the map.
var pending_scout_note: String = ""
## Enemy family id -> Spanish name (data/enemies.json "families", P6-03).
var _family_names: Dictionary = {}

## Carried items, one entry per inventory slot: {"id": String, "qty": int} (P3-09).
var inventory: Array = []
## Uses of each item by each hero in the current room, outside combat, keyed
## "<hero_id>|<item_id>". The limit is per character, not per team. Reset on every move.
var node_item_uses: Dictionary = {}
var _items_by_id: Dictionary = {}
var _item_order: Array = []
var _starter_inventory: Array = []
## heroes.json `starter_party`: how many random warriors / supports a new campaign starts with.
var _starter_party: Dictionary = {}
var _curios_by_id: Dictionary = {}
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
## What this expedition earned (victory screen): colones by source, items found, fights won.
var mission_ledger: Dictionary = {}
## Per hero (by uid) at mission start: mental state, to spot new Quebrantos/Virtudes.
var mission_start_snapshot: Dictionary = {}
## Lines from start_mission (under-leveled heroes) for the expedition log.
var mission_start_logs: PackedStringArray = PackedStringArray()
## Built by complete_mission(); read by the victory screen.
var last_expedition_summary: Dictionary = {}

## Modo Pura Vida (Darkest Dungeon's Radiant mode): faster XP, heroes accept easier expeditions.
var radiant_mode: bool = false
## Town events (docs/02 §12, data/town_events.json): the event of this week ("" = none),
## whether the hub already showed it, the shuffled deck, once-only events already seen.
var active_event_id: String = ""
var event_seen: bool = true
var event_deck: Array = []
var events_done_once: Array = []
## Per-week flags: first discounted buy used, offer taken, resurrection done.
var event_flags: Dictionary = {}
## Reliquias del Abuelo (P3-16, doc 02 §11): the material building upgrades cost, with colones.
var reliquias: int = 0
## Fragmentos Infernales (P6-05, doc 04 §1.3): the late-game material, a hacienda counter like the Reliquias.
var fragmentos: int = 0
## Bought building-upgrade levels {building: {track: level}} (data/upgrades.json).
var building_levels: Dictionary = {}
## Fallen heroes (for Día de los Difuntos) and items taken by the Ladrón de gallinas.
var graveyard: Array = []
var stolen_items: Array = []
## Event modifiers for the running expedition (TownEvents.mission_mods).
var mission_event: Dictionary = {}
## What the drawn event did right away (shown on the hub's event card).
var event_report: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_load_registries()
	reset_inventory_to_starter()
	StressSystemScript.spike_hook = _on_stress_spike


# --- Telemetry (P5-01; scripts/autoload/telemetry.gd) ----------------------------------------

func _on_stress_spike(hero: Dictionary, result: String) -> void:
	Telemetry.log_event("stress_spike", {"hero": str(hero.get("hero_id", "")), "level": int(hero.get("resolve_level", 0)),
		"result": result, "stress": int(hero.get("stress", 0)), "in_mission": mission_active,
		"light": mission_light if mission_active else -1, "difficulty": str(mission_difficulty.get("id", "")) if mission_active else ""})


## The expedition is over (the screen calls this once): result objective | defeat | flee.
func log_mission_end(result: String) -> void:
	Telemetry.log_event("mission_end", {
		"result": result,
		"region": current_region_id,
		"difficulty": str(mission_difficulty.get("id", "")),
		"level": int(mission_difficulty.get("level", 1)),
		"event": active_event_id,
		"rooms_visited": visited_node_ids.size(),
		"rooms_total": mission_nodes_index.size(),
		"light": mission_light,
		"ledger": mission_ledger.duplicate(true),
		"roaming_left": not mission_roaming.is_empty(),
		"party": party.map(func(h): return {"hero": str(h.get("hero_id", "")), "level": int(h.get("resolve_level", 0)),
			"hp": int(h.get("hp", 0)), "hp_max": int(h.get("hp_max", 1)), "stress": int(h.get("stress", 0)),
			"affliction": str(h.get("affliction_id", "")), "virtud": str(h.get("virtud_id", "")), "dead": bool(h.get("dead", false))}),
	})


## Money in and out during the week that just ended; the counters start again.
func _log_week(fallen: int, busy: int) -> void:
	Telemetry.log_event("week", {"colones": colones, "colones_in": week_colones_in, "colones_out": week_colones_out,
		"roster": roster.size(), "fallen": fallen, "busy": busy, "event": active_event_id})
	week_colones_in = 0
	week_colones_out = 0


## Loading a save or starting over is not income: zero the week's counters.
func reset_week_counters() -> void:
	week_colones_in = 0
	week_colones_out = 0


func _load_registries() -> void:
	var h_data = DataLoaderScript.load_json(HEROES_PATH)
	var s_data = DataLoaderScript.load_json(SKILLS_PATH)
	var e_data = DataLoaderScript.load_json(ENEMIES_PATH)
	if h_data is Dictionary:
		_heroes_by_id = DataLoaderScript.heroes_catalog(h_data)
		_starter_party = h_data.get("starter_party", {})
	if s_data is Dictionary:
		_skills_by_id = DataLoaderScript.skills_catalog(s_data)
	if e_data is Dictionary and e_data.get("enemies") is Dictionary:
		_enemies_by_id = e_data["enemies"] as Dictionary
		_family_names = e_data.get("families", {}) if e_data.get("families", null) is Dictionary else {}
	var i_data = DataLoaderScript.load_json(ITEMS_PATH)
	if i_data is Dictionary:
		for it in i_data.get("items", []):
			if it is Dictionary and it.has("id"):
				_items_by_id[str(it["id"])] = it
				_item_order.append(str(it["id"]))
		_starter_inventory = i_data.get("starter_inventory", [])
	var c_data = DataLoaderScript.load_json(CURIOS_PATH)
	if c_data is Dictionary:
		for c in c_data.get("curios", []):
			if c is Dictionary and c.has("id"):
				_curios_by_id[str(c["id"])] = c


func get_curio(curio_id: String) -> Dictionary:
	return _curios_by_id.get(curio_id, {})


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
	var item: String = str(option.get("item", ""))
	if item != "":
		remove_item(item, 1)
	colones -= int(option.get("cost", 0))
	var table: Array = option.get("outcomes", [])
	var total: float = 0.0
	for o in table:
		total += float(o.get("weight", 1))
	var roll: float = randf() * total
	for o in table:
		roll -= float(o.get("weight", 1))
		if roll <= 0.0:
			return o
	return table.back() if not table.is_empty() else {"text": tr("No pasa nada.")}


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
	var victim: Dictionary = living[randi() % living.size()] if not living.is_empty() else {}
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
		var amt_c: int = randi_range(int(c[0]), int(c[1])) if c is Array and c.size() >= 2 else int(c)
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
			var pick: String = str(gear[randi() % gear.size()])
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
		party.shuffle()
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
	var h: Dictionary = living[randi() % living.size()]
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

func get_item(item_id: String) -> Dictionary:
	return _items_by_id.get(item_id, {})


## Item ids in data-file order (shop listing).
func all_item_ids() -> Array:
	return _item_order.duplicate()


func reset_inventory_to_starter() -> void:
	inventory.clear()
	for e in _starter_inventory:
		if e is Dictionary:
			add_item(str(e.get("id", "")), int(e.get("qty", 0)))


func item_count(item_id: String) -> int:
	var n: int = 0
	for slot in inventory:
		if str(slot["id"]) == item_id:
			n += int(slot["qty"])
	return n


## Adds up to `qty`, filling existing stacks first. Returns how many fit.
func add_item(item_id: String, qty: int) -> int:
	var item: Dictionary = get_item(item_id)
	if item.is_empty() or qty <= 0:
		return 0
	var stack: int = maxi(int(item.get("max_stack", 1)), 1)
	var left: int = qty
	for slot in inventory:
		if left <= 0:
			break
		if str(slot["id"]) == item_id and int(slot["qty"]) < stack:
			var put: int = mini(stack - int(slot["qty"]), left)
			slot["qty"] = int(slot["qty"]) + put
			left -= put
	while left > 0 and inventory.size() < inventory_slots():
		var put2: int = mini(stack, left)
		inventory.append({"id": item_id, "qty": put2})
		left -= put2
	return qty - left


func remove_item(item_id: String, qty: int = 1) -> bool:
	if item_count(item_id) < qty:
		return false
	var left: int = qty
	for k in range(inventory.size() - 1, -1, -1):
		if left <= 0:
			break
		var slot: Dictionary = inventory[k]
		if str(slot["id"]) != item_id:
			continue
		var take: int = mini(int(slot["qty"]), left)
		slot["qty"] = int(slot["qty"]) - take
		left -= take
		if int(slot["qty"]) <= 0:
			inventory.remove_at(k)
	return true


## Shop price this week (town events: discounts, surcharges, first-buy deal; at the Feria
## Nocturna, less its Cadena de Comerciantes upgrade, P3-05b).
func item_price(item_id: String) -> int:
	var item: Dictionary = get_item(item_id)
	var ev: Dictionary = active_event()
	# P8-06: the season's price_pct adds to the town event's.
	var pct: int = TownEventsScript.price_pct(ev, item) + ModifiersScript.price_pct(active_modifier(), item)
	var fb: int = TownEventsScript.first_buy_pct(ev, item)
	if fb != 0 and not bool(event_flags.get("first_buy_used", false)):
		pct += fb
	# Cadena de Comerciantes (Feria) / Cuenta en la Pulpería (P6-50); the Taller's
	# cost_discount is for ranks, not its shelf.
	var shop: String = shop_of(item_id)
	var up: float = 1.0 - upgrade_effect(shop, "cost_discount") if shop in ["feria", "pulperia"] else 1.0
	return maxi(int(round(int(item.get("price", 0)) * (1.0 + pct / 100.0) * up)), 0)


## Which hub shop sells an item (P4-18, owner 2026-11-17; P3-05a, owner 2026-11-20): the
## Taller de Herrería y Carretas sells weapons and armor, the Feria Nocturna accessories
## (a few each week), the Pulpería everything else.
func shop_of(item_id: String) -> String:
	if not is_equipment(item_id):
		return "pulperia"
	return "feria" if is_accessory(item_id) else "taller"


func is_accessory(item_id: String) -> bool:
	return str(get_item(item_id).get("slot", "")) == "accessory"


## Cursed trinkets (P3-05b): a strong bonus and a real drawback; only the Feria sells them.
func is_cursed(item_id: String) -> bool:
	return bool(get_item(item_id).get("cursed", false))


const SHOP_NAMES := {"pulperia": "La pulpería", "taller": "El taller", "feria": "La Feria Nocturna"}  # i18n
## What each shop buys back, for the "wrong shop" message.
const SHOP_BUYS := {"pulperia": "consumibles", "taller": "armas y armaduras", "feria": "accesorios"}  # i18n


## Why its shop won't sell this now ("" if it will).
func buy_block_reason(item_id: String) -> String:
	var ev: Dictionary = active_event()
	var shop: String = shop_of(item_id)
	if TownEventsScript.is_closed(ev, shop + "_compra"):
		return (tr("%s está cerrado esta semana (%s).") if shop == "taller" else tr("%s está cerrada esta semana (%s).")) % [I18n.t(str(SHOP_NAMES[shop])), ev.get("name", "")]
	if shop == "feria" and not feria_stock.has(item_id):
		return tr("La Feria Nocturna no trae %s esta semana.") % get_item(item_id).get("name", item_id)
	if shop == "taller" and not taller_stock.has(item_id):
		return tr("El taller no tiene %s esta semana.") % get_item(item_id).get("name", item_id)
	if TownEventsScript.is_blocked(ev, item_id):
		return tr("Esta semana no se vende %s (%s).") % [get_item(item_id).get("name", item_id), ev.get("name", "")]
	return ""


## Buys one at its shop (Pulpería or Taller). Returns a message for the hub status line.
func buy_item(item_id: String) -> String:
	var item: Dictionary = get_item(item_id)
	if item.is_empty():
		return tr("Ese artículo no existe.")
	var why: String = buy_block_reason(item_id)
	if why != "":
		return why
	var price: int = item_price(item_id)
	if colones < price:
		return tr("No alcanza: %s cuesta %d ₡.") % [item.get("name", item_id), price]
	var frag: int = item_fragmentos(item_id)
	if fragmentos < frag:
		return tr("Faltan Fragmentos Infernales: %s cuesta %d (hay %d).") % [item.get("name", item_id), frag, fragmentos]
	if add_item(item_id, 1) == 0:
		return tr("No cabe más en la alforja.")
	colones -= price
	fragmentos -= frag
	if shop_of(item_id) == "feria":
		feria_stock.erase(item_id)
	elif shop_of(item_id) == "taller":
		taller_stock.erase(item_id)
	if TownEventsScript.first_buy_pct(active_event(), item) != 0:
		event_flags["first_buy_used"] = true
	return tr("Compraste %s (-%d ₡).") % [item.get("name", item_id), price]


## Fragmentos Infernales an infernal piece costs on top of its colones (P6-50; 0 for the rest).
func item_fragmentos(item_id: String) -> int:
	return int(get_item(item_id)["fragmentos"]) if get_item(item_id).has("fragmentos") else 0  # structural: none unless listed


func is_infernal(item_id: String) -> bool:
	return item_fragmentos(item_id) > 0


## P6-50 late gear: `n` infernal pieces from `pool` not already in `stock` (no repeats).
func _late_gear(pool: Array, stock: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var rest: Array = pool.filter(func(it): return not stock.has(str(it["id"])))
	var out: Array = []
	for _k in mini(n, rest.size()):
		var it: Dictionary = rest.pop_at(rng.randi() % rest.size())
		out.append(str(it["id"]))
	return out


## Infernal equipment of a shop (`slot` "" = any of its slots).
func _infernal_pool(shop: String) -> Array:
	var out: Array = []
	for id in all_item_ids():
		if is_equipment(str(id)) and is_infernal(str(id)) and shop_of(str(id)) == shop:
			out.append(get_item(str(id)))
	return out


## A new stall for the week (P3-05a): accessories drawn by data/balance.json `feria.*`, plus
## the Tamaño de Puestos upgrade, and maybe one cursed trinket on top (P3-05b).
func refresh_feria() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	feria_stock = FeriaScript.roll_stock(_feria_pool(false), week, rng, feria_stock_size())
	var cursed: Array = _feria_pool(true)
	if not cursed.is_empty() and rng.randf() < BalanceScript.num("feria.cursed_chance"):
		feria_stock.append(str(cursed[rng.randi() % cursed.size()]["id"]))
	feria_stock.append_array(_late_gear(_infernal_pool("feria"), feria_stock, int(upgrade_effect("feria", "late_gear")), rng))


## The Taller's weapons and armor for the week (P3-05e, owner 2026-11-22): data/balance.json
## `taller.stock_weapons` / `stock_armor`, drawn like the Feria's stall (dearer ones rarer early).
func refresh_taller() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	taller_stock = []
	for slot in ["weapon", "armor"]:
		taller_stock.append_array(FeriaScript.roll_stock(_taller_pool(slot), week, rng, taller_stock_size(slot), "taller"))
	taller_stock.append_array(_late_gear(_infernal_pool("taller"), taller_stock, int(upgrade_effect("taller", "late_gear")), rng))


## How many weapons (or armors) the Taller brings each week: the base plus *Bodega de Hierros*.
func taller_stock_size(slot: String) -> int:
	return BalanceScript.int_of("taller.stock_" + ("weapons" if slot == "weapon" else "armor")) \
		+ int(upgrade_effect("taller", "extra_gear_stock"))


## The weapons or armors the Taller can bring.
func _taller_pool(slot: String) -> Array:
	var pool: Array = []
	for id in all_item_ids():
		if is_equipment(str(id)) and str(get_item(str(id)).get("slot", "")) == slot and not is_infernal(str(id)):
			pool.append(get_item(str(id)))
	return pool


## *Bodega de Hierros* bought mid-week: `n` more weapons and `n` more armors arrive at once.
func _top_up_taller(n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	for slot in ["weapon", "armor"]:
		var rest: Array = _taller_pool(slot).filter(func(it): return not taller_stock.has(str(it["id"])))
		taller_stock.append_array(FeriaScript.roll_stock(rest, week, rng, n, "taller"))


## How many ordinary accessories the stall brings each week.
func feria_stock_size() -> int:
	return BalanceScript.int_of("feria.stock_size") + int(upgrade_effect("feria", "extra_stock"))


## The accessories the Feria can bring: the ordinary ones, or the cursed ones.
func _feria_pool(cursed: bool) -> Array:
	var out: Array = []
	for id in all_item_ids():
		if is_equipment(str(id)) and is_accessory(str(id)) and is_cursed(str(id)) == cursed and not is_infernal(str(id)):
			out.append(get_item(str(id)))
	return out


## Tamaño de Puestos bought mid-week: the new places are filled right away with accessories
## not already on the stall.
func _top_up_feria(n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	var rest: Array = _feria_pool(false).filter(func(it): return not feria_stock.has(str(it["id"])))
	feria_stock.append_array(FeriaScript.roll_stock(rest, week, rng, n))


func _item_use_key(hero: Dictionary, item_id: String) -> String:
	return "%s|%s" % [str(hero.get("uid", hero.get("name", "?"))), item_id]


func sell_price(item_id: String) -> int:
	var rate: float = TownEventsScript.sell_rate(active_event(), get_item(item_id))
	return int(floor(int(get_item(item_id).get("price", 0)) * (rate if rate >= 0.0 else BalanceScript.num("hub.sell_rate"))))


## Buys back one unit at half price, at the shop that sells it (P4-18, owner 2026-11-17;
## P3-05a): the Pulpería buys consumables, the Taller weapons and armor, the Feria Nocturna
## accessories (they don't go back on its stall). `shop` = "" sells at the item's own shop.
## Returns a message for the hub.
func sell_item(item_id: String, shop: String = "") -> String:
	if item_count(item_id) <= 0:
		return tr("No tienes ese artículo.")
	if shop == "":
		shop = shop_of(item_id)
	var own: String = shop_of(item_id)
	if shop != own:
		if shop == "pulperia":
			return tr("La pulpería no compra equipo; %s se venden en %s.") % [tr("los accesorios") if own == "feria" else tr("las armas y armaduras"), tr("la Feria Nocturna") if own == "feria" else tr("el taller")]
		return tr("%s solo compra %s; esto se vende en %s.") % [I18n.t(str(SHOP_NAMES.get(shop, shop))), I18n.t(str(SHOP_BUYS.get(shop, ""))), str(I18n.t(str(SHOP_NAMES.get(own, own)))).to_lower()]
	if TownEventsScript.is_closed(active_event(), shop + "_venta"):
		return tr("%s no compra nada esta semana (%s).") % [I18n.t(str(SHOP_NAMES.get(shop, shop))), active_event().get("name", "")]
	var price: int = sell_price(item_id)
	remove_item(item_id, 1)
	colones += price
	return tr("Vendiste %s (+%d ₡).") % [get_item(item_id).get("name", item_id), price]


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


func get_skill(skill_id: String) -> Dictionary:
	return _skills_by_id.get(skill_id, {})


## The skill as this hero uses it: data from skills.json at the hero's Casa Comunal rank.
## Combat and the action bar read skills through this, never get_skill() directly.
func hero_skill(hero: Dictionary, skill_id: String) -> Dictionary:
	return SkillRanksScript.ranked(get_skill(skill_id), SkillRanksScript.rank(hero, skill_id))


# --- Casa Comunal de Oficios (skill ranks, doc 02 §4) --------------------------------

## Price of the hero's next rank in `skill_id` this week (0 at max rank).
func skill_rank_cost(hero: Dictionary, skill_id: String) -> int:
	var base: int = SkillRanksScript.next_cost(hero, skill_id)
	var plan: float = 1.0 - upgrade_effect("casa_comunal", "rank_discount")
	return int(round(base * plan * TownEventsScript.service_mult(active_event(), "casa_comunal")))


## "" when the next rank can be bought now; otherwise the reason (Spanish).
func skill_rank_block_reason(hero: Dictionary, skill_id: String) -> String:
	if TownEventsScript.is_closed(active_event(), "casa_comunal"):
		return tr("La Casa Comunal está cerrada esta semana (%s).") % active_event().get("name", "")
	return SkillRanksScript.block_reason(hero, skill_id, colones, skill_rank_cost(hero, skill_id), skill_rank_cap())


func buy_skill_rank(hero: Dictionary, skill_id: String) -> String:
	var why: String = skill_rank_block_reason(hero, skill_id)
	var sk_name: String = str(get_skill(skill_id).get("name", skill_id))
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), sk_name, why]
	var cost: int = skill_rank_cost(hero, skill_id)
	colones -= cost
	if not hero.get("skill_ranks") is Dictionary:
		hero["skill_ranks"] = {}
	var r: int = SkillRanksScript.rank(hero, skill_id) + 1
	hero["skill_ranks"][skill_id] = r
	return tr("En la Casa Comunal, %s practica %s: ahora es rango %d (-%d ₡).") % [hero.get("name", "?"), sk_name, r, cost]


# --- Casa Comunal: learning skills and the 4 brought (P3-17, owner 2026-11-23) ------------

## The class template of a hero (data/heroes.json).
func hero_template(hero: Dictionary) -> Dictionary:
	return get_hero_template(str(hero.get("hero_id", "")))


## Price of learning one more class skill this week: hub.skill_learn_cost × the hero's
## resolve-tier price × Plan de Formación × the town event's Casa Comunal price.
func skill_learn_cost(hero: Dictionary) -> int:
	var plan: float = 1.0 - upgrade_effect("casa_comunal", "rank_discount")
	return int(round(BalanceScript.int_of("hub.skill_learn_cost") * tier_price_mult(hero) * plan
		* TownEventsScript.service_mult(active_event(), "casa_comunal")))


func skill_learn_block_reason(hero: Dictionary, skill_id: String) -> String:
	if TownEventsScript.is_closed(active_event(), "casa_comunal"):
		return tr("La Casa Comunal está cerrada esta semana (%s).") % active_event().get("name", "")
	return SkillLoadoutScript.learn_block_reason(hero, hero_template(hero), skill_id, colones, skill_learn_cost(hero))


func learn_skill(hero: Dictionary, skill_id: String) -> String:
	var why: String = skill_learn_block_reason(hero, skill_id)
	var sk_name: String = str(get_skill(skill_id).get("name", skill_id))
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), sk_name, why]
	var cost: int = skill_learn_cost(hero)
	colones -= cost
	var k: Array = SkillLoadoutScript.known(hero)
	k.append(skill_id)
	hero["skill_known"] = k
	return tr("En la Casa Comunal, %s aprende %s (-%d ₡). Puede llevarla en vez de otra.") % [hero.get("name", "?"), sk_name, cost]


## "" when `skill_id` can go in loadout slot `slot` now (free, in town only).
func skill_slot_block_reason(hero: Dictionary, slot: int, skill_id: String) -> String:
	return SkillLoadoutScript.swap_block_reason(hero, hero_template(hero), slot, skill_id, mission_active, get_skill)


## Puts a known skill in slot 1–3 of the 4 brought; one already brought swaps places with it.
func set_skill_slot(hero: Dictionary, slot: int, skill_id: String) -> String:
	var why: String = skill_slot_block_reason(hero, slot, skill_id)
	var sk_name: String = str(get_skill(skill_id).get("name", skill_id))
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), sk_name, why]
	var old: String = str(hero["skill_ids"][slot])
	hero["skill_ids"] = SkillLoadoutScript.swapped(hero, slot, skill_id)
	if not (hero["skill_ids"] as Array).has(old):
		return tr("%s lleva %s en vez de %s.") % [hero.get("name", "?"), sk_name, get_skill(old).get("name", old)]
	return tr("%s cambia de lugar %s y %s.") % [hero.get("name", "?"), sk_name, get_skill(old).get("name", old)]


# --- Taller: weapon and armor ranks (P3-05d, doc 04 §3.4) ---------------------------------

## Highest weapon / armor rank the Taller works now (Forja de Machetes / Chapería de Armaduras).
func gear_rank_cap(kind: String) -> int:
	return int(upgrade_effect("taller", "%s_rank_cap" % kind))


## Colones for the hero's next weapon / armor rank (Horno Eficiente off; 0 at max).
func gear_rank_cost(hero: Dictionary, kind: String) -> int:
	var r: int = GearRanksScript.rank(hero, kind)
	if r >= GearRanksScript.max_rank():
		return 0
	return int(round(GearRanksScript.cost_for(r + 1) * (1.0 - upgrade_effect("taller", "cost_discount"))))


func gear_rank_block_reason(hero: Dictionary, kind: String) -> String:
	if TownEventsScript.is_closed(active_event(), "taller_compra"):
		return tr("El taller está cerrado esta semana (%s).") % active_event().get("name", "")
	return GearRanksScript.block_reason(hero, kind, gear_rank_cap(kind), colones, gear_rank_cost(hero, kind), fragmentos)


## Afilar el arma / Reforzar la armadura. Returns a message for the hub.
func buy_gear_rank(hero: Dictionary, kind: String) -> String:
	var why: String = gear_rank_block_reason(hero, kind)
	var what: String = tr("el arma") if kind == "weapon" else tr("la armadura")
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), what, why]
	var r: int = GearRanksScript.rank(hero, kind) + 1
	var cost: int = gear_rank_cost(hero, kind)
	var frag: int = GearRanksScript.fragmentos_for(r)
	colones -= cost
	fragmentos -= frag
	if not hero.get("gear_ranks") is Dictionary:
		hero["gear_ranks"] = {}
	hero["gear_ranks"][kind] = r
	recompute_stats(hero)
	return tr("En el taller %s %s de %s: rango %d, %s (-%d ₡%s).") % [tr("afilan") if kind == "weapon" else tr("refuerzan"), what,
		hero.get("name", "?"), r, GearRanksScript.bonus_text(kind, r), cost, (tr_n(", -%d Fragmento Infernal", ", -%d Fragmentos Infernales", frag) % frag) if frag > 0 else ""]


# --- Guardabosques del Arenal (camp skills, P3-13, doc 02 §9) ------------------------------

## This week's price of a Guardabosques service: learn | fix | shared_swap (balance.json
## camp.<kind>_price, times the town event's guardabosques service_pct).
func camp_price(kind: String) -> int:
	# Entrenamiento de Patrulla (P3-21) makes lessons and fixing cheaper; the shared swap is not a lesson.
	var patrol: float = 1.0 if kind == "shared_swap" else 1.0 - upgrade_effect("guardabosques", "lesson_discount")
	return int(round(BalanceScript.int_of("camp.%s_price" % kind) * patrol * TownEventsScript.service_mult(active_event(), "guardabosques")))


## Class camp skills dealt at each fogata: camp_skills.json plus Guía de Supervivencia (P3-21).
func camp_class_skills_per_camp() -> int:
	return CampingSystemScript.class_skills_per_camp() + camp_extra_class_skills()


func camp_extra_class_skills() -> int:
	return int(upgrade_effect("guardabosques", "camp_extra_class_skills"))


## "" when the Guardabosques is open this week; otherwise the reason.
func camp_closed_reason() -> String:
	if TownEventsScript.is_closed(active_event(), "guardabosques"):
		return tr("El Guardabosques está cerrado esta semana (%s).") % active_event().get("name", "")
	return ""


## "" when `sid` can be taught to the hero now; otherwise the reason (Spanish).
func camp_learn_block_reason(hero: Dictionary, sid: String) -> String:
	if camp_closed_reason() != "":
		return camp_closed_reason()
	if not CampingSystemScript.class_pool(hero).any(func(sk): return str(sk["id"]) == sid):
		return tr("No es de su oficio.")
	if CampingSystemScript.knows(hero, sid):
		return tr("Ya la conoce.")
	if colones < camp_price("learn"):
		return tr("No alcanza la plata.")
	return ""


func learn_camp_skill(hero: Dictionary, sid: String) -> String:
	var nm: String = str(CampingSystemScript.skill(sid).get("name", sid))
	var why: String = camp_learn_block_reason(hero, sid)
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), nm, why]
	var cost: int = camp_price("learn")
	colones -= cost
	hero["camp_known"] = CampingSystemScript.known_ids(hero) + [sid]
	return tr("El guardabosques le enseña a %s: %s (-%d ₡).") % [hero.get("name", "?"), nm, cost]


## "" when `sid` can be made the hero's fixed camp skill now; otherwise the reason.
func camp_fix_block_reason(hero: Dictionary, sid: String) -> String:
	if camp_closed_reason() != "":
		return camp_closed_reason()
	if not CampingSystemScript.knows(hero, sid):
		return tr("Primero tiene que aprenderla.")
	if CampingSystemScript.fixed_id(hero) == sid:
		return tr("Ya es la fija.")
	if colones < camp_price("fix"):
		return tr("No alcanza la plata.")
	return ""


## Makes `sid` come up at every fogata (replaces the old fixed one). "" sid lets it go, free.
func fix_camp_skill(hero: Dictionary, sid: String) -> String:
	if sid == "":
		var old: String = CampingSystemScript.fixed_id(hero)
		hero["camp_fixed"] = ""
		return tr("%s ya no lleva %s fija.") % [hero.get("name", "?"), CampingSystemScript.skill(old).get("name", old)] if old != "" else ""
	var nm: String = str(CampingSystemScript.skill(sid).get("name", sid))
	var why: String = camp_fix_block_reason(hero, sid)
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), nm, why]
	var cost: int = camp_price("fix")
	colones -= cost
	hero["camp_fixed"] = sid
	return tr("%s va a usar %s en cada fogata (-%d ₡).") % [hero.get("name", "?"), nm, cost]


## The shared camp skills the hero could switch to (the one of the 3 they don't carry).
func camp_shared_options(hero: Dictionary) -> Array:
	var carried: Array = CampingSystemScript.shared_skills(hero).map(func(sk): return str(sk["id"]))
	return CampingSystemScript.data().get("skills", []).filter(func(sk): return sk is Dictionary \
		and "*" in sk.get("classes", []) and not carried.has(str(sk["id"]))).map(func(sk): return str(sk["id"]))


func camp_swap_block_reason(hero: Dictionary, old_id: String, new_id: String) -> String:
	if camp_closed_reason() != "":
		return camp_closed_reason()
	if not hero.get("camp_skill_ids", []).has(old_id) or not camp_shared_options(hero).has(new_id):
		return tr("No se puede cambiar.")
	if colones < camp_price("shared_swap"):
		return tr("No alcanza la plata.")
	return ""


func swap_shared_camp_skill(hero: Dictionary, old_id: String, new_id: String) -> String:
	var why: String = camp_swap_block_reason(hero, old_id, new_id)
	var nm: String = str(CampingSystemScript.skill(new_id).get("name", new_id))
	if why != "":
		return "%s — %s: %s" % [hero.get("name", "?"), nm, why]
	var cost: int = camp_price("shared_swap")
	colones -= cost
	var ids: Array = hero["camp_skill_ids"].duplicate()
	ids[ids.find(old_id)] = new_id
	hero["camp_skill_ids"] = ids
	return tr("%s cambia %s por %s (-%d ₡).") % [hero.get("name", "?"), CampingSystemScript.skill(old_id).get("name", old_id), nm, cost]


func get_hero_template(hero_id: String) -> Dictionary:
	return _heroes_by_id.get(hero_id, {})


## New game: four starter heroes, all in the party, plus a fresh recruit pool.
## `random_classes` (a real new campaign, owner 2026-11-20): random classes, always
## `starter_party.warrior` warriors and `starter_party.support` supports, warriors in front.
## Without it (tests, sims) the fixed `starter_party.fixed` classes, so runs stay comparable.
func reset_party_from_catalog(random_classes: bool = false) -> void:
	roster.clear()
	party.clear()
	# Formation order (P1-03a): each starting hero stands in one of their class's positions.
	for id in (starter_class_ids_random() if random_classes else _starter_party.get("fixed", [])):
		var t: Dictionary = _heroes_by_id.get(id, {})
		if not t.is_empty():
			var h: Dictionary = _instantiate_hero(t)
			h["uid"] = _take_uid()
			roster.append(h)
			party.append(h)
	refresh_recruits()
	refresh_feria()
	refresh_taller()
	reset_week_counters()


## Random starting classes: the warriors first (front), then the supports, no class twice.
## Each group is ordered so a hero stands in one of their class's positions where possible.
func starter_class_ids_random() -> Array:
	var out: Array = []
	for role in ["warrior", "support"]:
		var pool: Array = unlocked_class_ids().filter(func(k): return str(_heroes_by_id[k].get("role", "")) == role)
		pool.shuffle()
		var pick: Array = pool.slice(0, int(_starter_party.get(role, 0)))
		# Front-most preferred position first (e.g. Médica Josefina [3, 4] behind a [2, 3, 4]).
		pick.sort_custom(func(a, b): return _front_rank(a) < _front_rank(b))
		out.append_array(pick)
	return out


func _front_rank(class_id: String) -> int:
	var r: Array = _heroes_by_id.get(class_id, {}).get("ranks", [])
	return int(r.min()) if not r.is_empty() else PARTY_SIZE


## The class's name for a man or a woman ("Campesino Machetero" / "Campesina Machetera").
static func class_name_for(template: Dictionary, sex: String) -> String:
	var cn = template.get("class_names", {})
	if cn is Dictionary and cn.has(sex):
		return str(cn[sex])
	return str(template.get("name", ""))


## P7-05b: after a language change (Settings) the data texts are already re-translated in
## place; a hero's class name is a copy, so it follows here.
func refresh_class_names() -> void:
	for list in [roster, party, recruit_pool, graveyard]:
		for h in list:
			if h is Dictionary and h.has("hero_id") and h.has("sex"):
				var t: Dictionary = get_hero_template(str(h["hero_id"]))
				if not t.is_empty():
					h["class_name"] = class_name_for(t, str(h["sex"]))


## Names of every hero the player has, has had (graveyard) or is offered right now.
func _names_in_use() -> Dictionary:
	var used: Dictionary = {}
	for list in [roster, recruit_pool, graveyard]:
		for h in list:
			if h is Dictionary:
				used[str(h.get("name", ""))] = true
	return used


## A name from the class list for that sex that nobody uses yet (any of them if all are taken).
func _fresh_name(template: Dictionary, sex: String) -> String:
	var names: Array = template.get("names_" + sex, template.get("names", []))
	if names.is_empty():
		return str(template.get("name", "???"))
	var used: Dictionary = _names_in_use()
	var free: Array = names.filter(func(n): return not used.has(str(n)))
	var pool: Array = free if not free.is_empty() else names
	return str(pool[randi() % pool.size()])


## Which art set a hero uses: the class's own (`hero_id`) for its base_sex, `<hero_id>_<sex>`
## for the other one (owner 2026-11-19). Falls back to the base art if that set is missing.
func art_id(h: Dictionary) -> String:
	var hid: String = str(h.get("hero_id", ""))
	var sex: String = str(h.get("sex", ""))
	var base: String = str(get_hero_template(hid).get("base_sex", sex))
	if sex == "" or sex == base:
		return hid
	return "%s_%s" % [hid, sex]


## Loads a texture, imported or not. Art added since the editor last ran (e.g. the P4-24
## other-sex portraits) is a plain PNG with no import yet: ResourceLoader can't see it, so it
## is read straight from the file. Returns null when the file is missing.
func load_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if _tex_cache.has(path):
		var cached = (_tex_cache[path] as WeakRef).get_ref()
		if cached != null:
			return cached
		_tex_cache.erase(path)
	var tex: Texture2D = null
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex != null:
		_tex_cache[path] = weakref(tex)
	return tex


func texture_exists(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


func portrait_path(h: Dictionary) -> String:
	var p: String = "res://assets/portraits/%s.png" % art_id(h)
	if ResourceLoader.exists(p) or FileAccess.file_exists(p):
		return p
	return "res://assets/portraits/%s.png" % str(h.get("hero_id", ""))


## Folder under res://assets/sprites/ with the hero's battle sprites.
func sprite_id(h: Dictionary) -> String:
	var a: String = art_id(h)
	var p: String = "res://assets/sprites/%s/idle.png" % a
	if ResourceLoader.exists(p) or FileAccess.file_exists(p):
		return a
	return str(h.get("hero_id", ""))


func _take_uid() -> int:
	_next_uid += 1
	return _next_uid - 1


## Heroes are men or women (owner 2026-11-19): `sex` "m" | "f", 50/50. The name comes from
## the class's names_m / names_f and skips names already in use; the class name, portrait and
## battle sprites follow the sex (see art_id).
func _instantiate_hero(template: Dictionary, sex: String = "") -> Dictionary:
	var hp_max: int = int(template.get("hp_max", 20))
	if sex != "m" and sex != "f":
		sex = "m" if randf() < 0.5 else "f"
	return {
		"uid": 0,
		"hero_id": template.get("id", ""),
		"sex": sex,
		"name": _fresh_name(template, sex),
		"class_name": class_name_for(template, sex),
		"class_id": template.get("class_id", ""),
		"hp_max": hp_max,
		"hp": hp_max,
		"stress_max": BalanceScript.int_of("stress.colapso"),
		"stress": 0,
		"speed": int(template.get("speed", 3)),
		"accuracy": int(template.get("accuracy", 5)),
		"dodge": int(template.get("dodge", 5)),
		"crit": int(template.get("crit", 5)),
		"resolve_level": int(template.get("resolve_level", 0)),
		"resolve_xp": ResolveSystemScript.xp_for_level(int(template.get("resolve_level", 0))),
		"skill_ids": template.get("skill_ids", []).duplicate(),
		# P3-17: a recruit knows the class's 4; the other 3 are learned at the Casa Comunal.
		"skill_known": template.get("skill_ids", []).duplicate(),
		"skill_ranks": {},
		"camp_skill_ids": template.get("camp_skill_ids", []).duplicate(),
		# P3-13: 3 of the 6 class camp skills; the Guardabosques teaches the rest.
		"camp_known": CampingSystemScript.starting_known(str(template.get("class_id", ""))),
		"camp_fixed": "",
		"camp_buffs": [],
		"al_borde": false,
		"borde_checks": 0,
		"dead": false,
		"affliction_id": "",
		"virtud_id": "",
		"equipment": {},
		"prot": 0,
		"dmg_bonus": 0,
		"stress_resist": 0,
		"element": "",
		"resist": {},
		"immune": [],
		"status_resist": template.get("status_resist", {}).duplicate(),
	}


## Plain-text tooltip for any item: name, description, and what it does. The item cards
## (`scripts/ui/item_tooltip.gd`) draw the same facts from `item_tooltip_parts`.
func item_tooltip(item_id: String) -> String:
	var p: Dictionary = item_tooltip_parts(item_id)
	if p.is_empty():
		return item_id
	var lines: PackedStringArray = PackedStringArray([str(p["name"]), str(p["description"])])
	var parts: PackedStringArray = PackedStringArray()
	if str(p["slot"]) != "":
		parts.append(str(p["kind"]))
	parts.append_array(PackedStringArray(p["stats"]))
	if not parts.is_empty():
		lines.append(" · ".join(parts))
	lines.append(str(p["where"]))
	lines.append(tr("Compra %d ₡ · Venta %d ₡") % [int(p["price"]), int(p["sell"])])
	return "\n".join(lines)


## The facts an item tooltip shows, split so the UI can lay them out:
## {name, description, kind, slot, stats: Array[String], where, price (list price),
## now (this week's price, town events included), sell}.
const GEAR_STAT_LABELS := {"damage": "Daño", "accuracy": "Precisión", "crit": "Crítico", "dodge": "Esquiva",  # i18n
	"speed": "Velocidad", "hp_max": "PV máx.", "prot": "Protección %", "stress_resist": "Resist. estrés %"}


func item_tooltip_parts(item_id: String) -> Dictionary:
	var it: Dictionary = get_item(item_id)
	if it.is_empty():
		return {}
	var labels: Dictionary = GEAR_STAT_LABELS
	var parts: PackedStringArray = PackedStringArray()
	if bool(it.get("cursed", false)):
		parts.append(tr("Maldito: mucho poder, con su precio"))
	if it.get("curse", null) is Dictionary:  # P9-51: drawbacks that change a rule
		parts.append_array(CurseRulesScript.lines(it["curse"]))
	if is_infernal(item_id):
		parts.append(tr_n("Infernal: cuesta también %d Fragmento Infernal", "Infernal: cuesta también %d Fragmentos Infernales", item_fragmentos(item_id)) % item_fragmentos(item_id))
	var slot_names := {"weapon": tr("Arma"), "armor": tr("Armadura"), "accessory": tr("Accesorio")}
	for k in it.get("bonus", {}):
		parts.append("%s %+d" % [tr(str(labels.get(k, k))), int(it["bonus"][k])])
	if str(it.get("element", "")) != "":
		parts.append(tr("Elemento: %s") % I18n.t(str(ELEMENT_NAMES.get(str(it["element"]), it["element"]))))
	for e in it.get("resist", {}):
		var m: float = float(it["resist"][e])
		parts.append("%s %s" % [tr("Inmune a") if m == 0.0 else (tr("Débil a") if m > 1.0 else tr("Resiste")), I18n.t(str(ELEMENT_NAMES.get(str(e), e)))])
	var SE = load("res://scripts/domain/status_effects.gd")
	for st in it.get("immune", []):
		parts.append(tr("Inmune: %s") % SE.display_name(str(st)))
	var cats: Dictionary = {}
	for c in SE.resist_categories():
		cats[str(c["id"])] = str(c["name"])
	for k in it.get("status_resist", {}):
		parts.append(tr("Resist. %s %+d%%") % [cats.get(k, k), int(it["status_resist"][k])])
	# P8-06: a trinket set piece names its set and what the full set adds.
	var set_def: Dictionary = ItemSetsScript.get_set(str(it.get("set", "")))
	if not set_def.is_empty():
		parts.append(tr("Juego: %s (%s)") % [set_def.get("name", ""), " + ".join(ItemSetsScript.piece_names(str(set_def["id"]), _items_by_id))])
		parts.append(tr("Con %d piezas: %s") % [ItemSetsScript.pieces(set_def), ", ".join(set_bonus_lines(set_def))])
	var oh = it.get("on_hit", null)
	if oh is Dictionary:
		parts.append(tr("Al golpear: %d%% %s") % [int(round(float(oh.get("chance", 1.0)) * 100)), SE.display_name(str(oh.get("status", ""))).to_lower()])
	var ss = it.get("start_status", null)
	if ss is Dictionary:
		parts.append(tr("Empieza cada pelea: %s") % SE.display_name(str(ss.get("status", ""))).to_lower())
	var fx: Dictionary = it.get("effects", {})
	# What a consumable does, in the order the rules apply it (item_effects.gd; owner
	# 2026-11-19: every item says what it does). The validator rejects effect keys not
	# described here (ITEM_EFFECT_KEYS in tools/validate_data.py).
	var who: String = {"ally": tr("un aliado"), "party": tr("toda la cuadrilla"), "enemy": tr("un enemigo")}.get(str(it.get("target", "")), "")
	if fx.has("heal"):
		parts.append(tr("Cura %d PV%s") % [int(fx["heal"]), " a " + who if who != "" and str(it.get("target", "")) != "ally" else ""])
	if fx.has("stress"):
		var st: int = int(fx["stress"])
		parts.append((tr("Quita %d de estrés") % -st) if st < 0 else (tr("Suma %d de estrés") % st))
	if fx.has("damage"):
		var dmg: Array = fx["damage"]
		var el: String = str(fx.get("element", ""))
		parts.append(tr("Daño %d–%d%s a %s") % [int(dmg[0]), int(dmg[1]), (tr(" de %s") % [str(I18n.t(str(ELEMENT_NAMES.get(el, el)))).to_lower()]) if el != "" else "", who if who != "" else tr("un enemigo")])
	if fx.has("light"):
		parts.append(tr("Luz %+d") % int(fx["light"]))
	var risk = fx.get("hp_risk", null)
	if risk is Dictionary:
		parts.append(tr("%d%% de que le dé la goma: −%d PV") % [int(round(float(risk.get("chance", 0)) * 100)), int(risk.get("amount", 0))])
	if bool(fx.get("cure_all", false)):
		parts.append(tr("Quita TODOS los males"))
	elif not fx.get("cure", []).is_empty():
		var cn: PackedStringArray = PackedStringArray()
		for c in fx["cure"]:
			cn.append(SE.display_name(str(c)).to_lower())
		parts.append(tr("Quita: %s") % [", ".join(cn)])
	var ap = it.get("effects", {}).get("applies", null)
	if ap is Dictionary:
		var line: String = SE.display_name(str(ap.get("status", "")))
		if float(ap.get("chance", 1.0)) < 1.0:
			line = tr("%d%% de %s") % [int(round(float(ap["chance"]) * 100)), line.to_lower()]
		if int(ap.get("turns", 0)) > 0:
			line += tr_n(" (%d turno)", " (%d turnos)", int(ap["turns"])) % int(ap["turns"])
		var mods: PackedStringArray = PackedStringArray()
		if ap.get("mods") is Dictionary:
			for m in ap["mods"]:
				mods.append("%+d %s" % [int(ap["mods"][m]), I18n.t(str(SkillRanksScript.MOD_NAMES.get(str(m), str(m))))])
		parts.append((tr("Al enemigo: ") if str(it.get("target", "")) == "enemy" else tr("Deja ")) + line + (": " + ", ".join(mods) if not mods.is_empty() else ""))
	var keys: Array = it.get("curio_keys", [])
	if not keys.is_empty():
		parts.append(tr("Sirve en: %s") % [", ".join(keys.map(func(c): return str(get_curio(str(c)).get("name", c))))])
	if bool(it.get("scout", false)):
		parts.append(tr("Muestra la vida exacta, los ataques y las debilidades de los enemigos"))
	if who != "" and not fx.is_empty():
		parts.append(tr("Se usa en %s") % who)
	var where: String = {
		"explore": tr("Fuera de combate"), "combat": tr("Solo en combate (gasta el turno)"), "both": tr("Dentro y fuera de combate (en combate gasta el turno)"),
		"curio": tr("Se usa en lugares extraños"), "equip": tr("Arrástralo a un héroe para equiparlo"),
	}.get(str(it.get("usable", "")), "")
	if str(it.get("usable", "")) in ["explore", "both"]:
		where += tr(" · %d uso(s) por héroe en cada lugar") % int(it.get("uses_per_node", 1))
	return {
		"name": str(it.get("name", item_id)),
		"description": str(it.get("description", "")),
		"kind": str(slot_names.get(str(it.get("slot", "")), it.get("slot", ""))) if it.has("slot") else tr("Consumible"),
		"slot": str(it.get("slot", "")),
		"stats": Array(parts),
		"where": where,
		"price": int(it.get("price", 0)),
		"now": item_price(item_id),
		"sell": sell_price(item_id),
	}


# --- Equipment (P3-11): 1 weapon, 1 armor, 2 accessories per hero -----------------

func is_equipment(item_id: String) -> bool:
	return str(get_item(item_id).get("usable", "")) == "equip"


## Which hero slots can hold this item.
func slots_for(item_id: String) -> Array:
	match str(get_item(item_id).get("slot", "")):
		"weapon":
			return ["weapon"]
		"armor":
			return ["armor"]
		"accessory":
			return ["accessory1", "accessory2"]
	return []


## Out of combat anyone may change gear. In combat only the hero whose turn it is
## (equip_turn_hero), and doing so spends that turn (owner 2026-11-08).
func can_change_equipment(hero: Dictionary) -> bool:
	return not equip_locked or (not hero.is_empty() and is_same(hero, equip_turn_hero))


## Equip from the inventory. `slot` "" picks the right (or first free accessory) slot.
## Whatever was in the slot goes back to the inventory. Returns an error, or "".
func equip(hero: Dictionary, item_id: String, slot: String = "") -> String:
	if not can_change_equipment(hero):
		return tr("En combate solo el héroe en turno cambia su equipo (le cuesta el turno).")
	var allowed: Array = slots_for(item_id)
	if allowed.is_empty():
		return tr("Eso no se puede equipar.")
	if item_count(item_id) <= 0:
		return tr("No tienes ese artículo.")
	if bool(hero.get("dead", false)):
		return tr("%s ya no puede equiparse.") % hero.get("name", "?")
	if not hero.get("equipment") is Dictionary:
		hero["equipment"] = {}
	var eq: Dictionary = hero["equipment"]
	if slot == "":
		slot = allowed[0]
		for s in allowed:
			if str(eq.get(s, "")) == "":
				slot = s
				break
	if not allowed.has(slot):
		return tr("%s no va en ese espacio.") % get_item(item_id).get("name", item_id)
	remove_item(item_id, 1)
	var old: String = str(eq.get(slot, ""))
	if old != "" and add_item(old, 1) == 0:
		add_item(item_id, 1)
		return tr("No hay espacio en la alforja para guardar %s.") % get_item(old).get("name", old)
	eq[slot] = item_id
	recompute_stats(hero)
	return ""


func unequip(hero: Dictionary, slot: String) -> String:
	if not can_change_equipment(hero):
		return tr("En combate solo el héroe en turno cambia su equipo (le cuesta el turno).")
	var eq = hero.get("equipment", {})
	if not eq is Dictionary or str(eq.get(slot, "")) == "":
		return ""
	var id: String = str(eq[slot])
	if add_item(id, 1) == 0:
		return tr("La alforja está llena.")
	eq.erase(slot)
	recompute_stats(hero)
	return ""


## Item dictionaries a hero wears, one per filled slot.
func worn_items(hero: Dictionary) -> Array:
	var out: Array = []
	var eq = hero.get("equipment", {})
	if eq is Dictionary:
		for slot in eq:
			var it: Dictionary = get_item(str(eq[slot]))
			if not it.is_empty():
				out.append(it)
	return out


## Trinket sets a hero wears at least one piece of (P8-06), for the hero card:
## [{id, name, worn, pieces, on}].
func hero_sets(hero: Dictionary) -> Array:
	var c: Dictionary = ItemSetsScript.counts(worn_items(hero))
	var out: Array = []
	for sid in c:
		var sd: Dictionary = ItemSetsScript.get_set(str(sid))
		out.append({"id": str(sid), "name": str(sd.get("name", sid)), "worn": int(c[sid]),
			"pieces": ItemSetsScript.pieces(sd), "on": int(c[sid]) >= ItemSetsScript.pieces(sd)})
	return out


## What a full set adds, one short phrase per mod (Spanish).
func set_bonus_lines(set_def: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k in set_def.get("bonus", {}):
		out.append("%s %+d" % [I18n.t(str(GEAR_STAT_LABELS.get(k, k))), int(set_def["bonus"][k])])
	for e in set_def.get("resist", {}):
		var m: float = float(set_def["resist"][e])
		out.append("%s %s" % [tr("inmune a") if m == 0.0 else (tr("débil a") if m > 1.0 else tr("resiste")), I18n.t(str(ELEMENT_NAMES.get(str(e), e)))])
	var cats: Dictionary = {}
	for c in StatusEffectsScript.resist_categories():
		cats[str(c["id"])] = str(c["name"])
	for k in set_def.get("status_resist", {}):
		out.append(tr("Resist. %s %+d%%") % [cats.get(k, k), int(set_def["status_resist"][k])])
	return out


## Rebuilds a hero's combat stats from the class template plus equipment.
## Sets accuracy, crit, dodge, speed, hp_max (HP clamped), prot (%), dmg_bonus,
## stress_resist (%), element (weapon), resist {element: mult}, immune [ailments].
func recompute_stats(hero: Dictionary) -> void:
	var t: Dictionary = get_hero_template(str(hero.get("hero_id", "")))
	if t.is_empty():
		return
	var stats: Dictionary = {
		"accuracy": int(t.get("accuracy", 5)), "crit": int(t.get("crit", 5)), "dodge": int(t.get("dodge", 5)),
		"speed": int(t.get("speed", 3)), "hp_max": int(t.get("hp_max", 20)),
		"prot": 0, "damage": 0, "stress_resist": 0,
	}
	var resist: Dictionary = {}
	var immune: Array = []
	# Status resistances in % (data/statuses.json resist_categories): class base + equipment.
	var sres: Dictionary = {}
	var base_res = t.get("status_resist", {})
	if base_res is Dictionary:
		for k in base_res:
			sres[k] = int(base_res[k])
	# Resolve level (docs/01 §6): + resistances per level.
	var lvl: int = int(hero.get("resolve_level", 0))
	for k in ResolveSystemScript.cfg().get("resist_per_level", {}):
		sres[k] = int(sres.get(k, 0)) + ResolveSystemScript.resist_bonus(lvl, str(k))
	var element: String = ""
	var scout: bool = false
	var on_hit: Array = []
	var start_status: Array = []
	var eq = hero.get("equipment", {})
	if eq is Dictionary:
		for slot in eq:
			var item: Dictionary = get_item(str(eq[slot]))
			for k in item.get("bonus", {}):
				stats[k] = int(stats.get(k, 0)) + int(item["bonus"][k])
			for e in item.get("resist", {}):
				resist[e] = float(resist.get(e, 1.0)) * float(item["resist"][e])
			for st in item.get("immune", []):
				if not immune.has(st):
					immune.append(st)
			for k in item.get("status_resist", {}):
				sres[k] = int(sres.get(k, 0)) + int(item["status_resist"][k])
			if str(slot) == "weapon":
				element = str(item.get("element", ""))
				if item.get("on_hit", null) is Dictionary:
					on_hit.append(item["on_hit"])
			if item.get("start_status", null) is Dictionary:
				start_status.append(item["start_status"])
			if bool(item.get("scout", false)):
				scout = true
		# P8-06: trinket sets, when enough pieces are worn (data/item_sets.json).
		for st_def in ItemSetsScript.active(worn_items(hero)):
			for k in st_def.get("bonus", {}):
				stats[k] = int(stats.get(k, 0)) + int(st_def["bonus"][k])
			for e in st_def.get("resist", {}):
				resist[e] = float(resist.get(e, 1.0)) * float(st_def["resist"][e])
			for k in st_def.get("status_resist", {}):
				sres[k] = int(sres.get(k, 0)) + int(st_def["status_resist"][k])
		# P3-05d: the Taller's weapon / armor rank, while something is worn in that slot.
		for kind in GearRanksScript.KINDS:
			if str(eq.get(kind, "")) != "":
				var gb: Dictionary = GearRanksScript.bonus(kind, GearRanksScript.rank(hero, kind))
				for k in gb:
					stats[k] = int(stats.get(k, 0)) + int(gb[k])
	for k in ["accuracy", "crit", "dodge", "speed", "hp_max"]:
		hero[k] = stats[k]
	hero["hp_max"] = maxi(int(hero["hp_max"]), 1)
	hero["hp"] = mini(int(hero.get("hp", hero["hp_max"])), int(hero["hp_max"]))
	hero["prot"] = clampi(int(stats["prot"]), 0, BalanceScript.int_of("combat.prot_cap"))
	hero["dmg_bonus"] = int(stats["damage"])
	hero["stress_resist"] = clampi(int(stats["stress_resist"]), BalanceScript.int_of("stress.stress_resist_min"), BalanceScript.int_of("stress.stress_resist_max"))
	hero["element"] = element
	hero["resist"] = resist
	hero["immune"] = immune
	for k in sres:
		sres[k] = clampi(int(sres[k]), 0, BalanceScript.int_of("stress.status_resist_cap"))
	hero["status_resist"] = sres
	hero["on_hit"] = on_hit
	hero["curse"] = CurseRulesScript.merge(worn_items(hero))
	hero["start_status"] = start_status + CurseRulesScript.start_statuses(hero["curse"])
	hero["scout"] = scout


## Someone alive in the party wears the Lentes del abuelo: full enemy data is shown.
func party_can_scout() -> bool:
	for h in party:
		if h is Dictionary and not h.get("dead", false) and bool(h.get("scout", false)):
			return true
	return false


# --- Roster, recruiting, party (P3-01 / P3-02) ------------------------------------

## Recruits are free, as in Darkest Dungeon (owner 2026-11-15): only the beds limit hiring.
## The one exception is a hero a town event offers at a price (hire_veteran sets hire_price).
func hire_cost(hero: Dictionary) -> int:
	return int(hero.get("hire_price", 0))


# --- Class unlocks (P6-24) ---------------------------------------------------------------

## Catalog ids of the classes the Terminal de Buses offers now (data/heroes.json `unlock`).
func unlocked_class_ids() -> Array:
	return _heroes_by_id.keys().filter(func(k): return is_class_unlocked(str(k)))


func is_class_unlocked(hero_id: String) -> bool:
	return ClassUnlocksScript.is_unlocked(_heroes_by_id.get(hero_id, {}), regions_cleared, building_levels)


## The classes still to come, in catalog order: [{id, name, reason}] (Spanish reason).
func locked_classes() -> Array:
	var out: Array = []
	for k in _heroes_by_id:
		var row: Dictionary = _heroes_by_id[k]
		var why: String = ClassUnlocksScript.lock_reason(row, regions_cleared, building_levels, region_name, region_boss_name)
		if why != "":
			out.append({"id": str(k), "name": str(row.get("name", k)), "reason": why})
	return out


## Names of the classes that opened since `before` (a list of unlocked ids), for the reports.
func _classes_opened_since(before: Array) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k in unlocked_class_ids():
		if not before.has(k):
			out.append(str(_heroes_by_id[k].get("name", k)))
	return out


func refresh_recruits() -> void:
	recruit_pool.clear()
	var ids: Array = unlocked_class_ids()
	for _k in recruit_pool_size():
		if ids.is_empty():
			break
		var r: Dictionary = _instantiate_hero(_heroes_by_id[ids[randi() % ids.size()]])
		QuirksScript.roll_recruit(r)
		# P6-50 Veteranos Recomendados: some candidates come with Resolución and ranks.
		var top: int = int(upgrade_effect("terminal", "recruit_level"))
		if top > 0 and randf() < BalanceScript.num("upgrades.veteran_recruit_chance"):
			_season_recruit(r, 1 + randi() % top)
		recruit_pool.append(r)


## A recruit who arrives at Resolución `level`, skills already trained as far as that allows
## (as Darkest Dungeon's experienced recruits; the town event's veteran and the Terminal's
## Veteranos Recomendados).
func _season_recruit(h: Dictionary, level: int) -> void:
	h["resolve_level"] = clampi(level, 0, ResolveSystemScript.MAX_LEVEL)
	h["resolve_xp"] = ResolveSystemScript.xp_for_level(int(h["resolve_level"]))
	var vr: int = SkillRanksScript.default_rank_for_level(int(h["resolve_level"]))
	for sid in h.get("skill_ids", []):
		h["skill_ranks"][str(sid)] = vr
	recompute_stats(h)


## Terminal de Buses de Sarchí. Returns a message for the hub.
func hire_recruit(index: int) -> String:
	if index < 0 or index >= recruit_pool.size():
		return tr("Ese candidato ya se fue en el bus.")
	if TownEventsScript.is_closed(active_event(), "terminal"):
		return tr("La terminal está cerrada esta semana (%s).") % active_event().get("name", "")
	if roster.size() >= roster_cap():
		return tr("La hacienda no tiene más camas (máximo %d héroes).") % roster_cap()
	var h: Dictionary = recruit_pool[index]
	var cost: int = hire_cost(h)
	if colones < cost:
		return tr("No alcanza: contratar a %s cuesta %d ₡.") % [h.get("name", "?"), cost]
	colones -= cost
	h["uid"] = _take_uid()
	h.erase("hire_price")
	roster.append(h)
	recruit_pool.remove_at(index)
	if party.size() < PARTY_SIZE:
		party.append(h)
	return tr("%s (%s) se baja del bus y se une a la hacienda%s.") % [h.get("name", "?"), h.get("class_name", ""), (" (-%d ₡)" % cost) if cost > 0 else ""]


## Dismiss a hero for good: equipment goes back to the inventory first (refused if it
## doesn't fit, so nothing is lost). The last hero can't be dismissed.
func dismiss_hero(hero: Dictionary) -> String:
	if roster.size() <= 1:
		return tr("La hacienda no puede quedarse sin nadie.")
	var eq = hero.get("equipment", {})
	var gear: Array = eq.values() if eq is Dictionary else []
	if inventory.size() + gear.size() > inventory_slots():
		return tr("No hay espacio en la alforja para guardar el equipo de %s.") % hero.get("name", "?")
	for id in gear:
		add_item(str(id), 1)
	set_in_party(hero, false)
	for k in roster.size():
		if is_same(roster[k], hero):
			roster.remove_at(k)
			break
	var msg: String = tr("%s se despide de la hacienda y se va en el bus.") % hero.get("name", "?")
	if not gear.is_empty():
		msg += tr(" Su equipo quedó en la alforja.")
	return msg


func is_in_party(hero: Dictionary) -> bool:
	for p in party:
		if is_same(p, hero):
			return true
	return false


func set_in_party(hero: Dictionary, on: bool) -> String:
	if on:
		if is_in_party(hero):
			return ""
		if party.size() >= PARTY_SIZE:
			return tr("La cuadrilla ya tiene %d héroes.") % PARTY_SIZE
		if bool(hero.get("dead", false)):
			return tr("%s ya no puede salir.") % hero.get("name", "?")
		if hero_busy(hero):
			return tr("%s está ocupado en %s esta semana.") % [hero.get("name", "?"), busy_place(hero)]
		party.append(hero)
		return ""
	for k in party.size():
		if is_same(party[k], hero):
			party.remove_at(k)
			break
	return ""


## Moves a party member one rank forward (-1) or back (+1).
func move_in_party(hero: Dictionary, delta: int) -> void:
	for k in party.size():
		if is_same(party[k], hero):
			var j: int = clampi(k + delta, 0, party.size() - 1)
			if j != k:
				party[k] = party[j]
				party[j] = hero
			return


func living_party_count() -> int:
	var n: int = 0
	for h in party:
		if h is Dictionary and not h.get("dead", false):
			n += 1
	return n


## EBAIS: price to bring a hero back to full HP (0 if already full).
func heal_cost(hero: Dictionary) -> int:
	var missing: int = int(hero.get("hp_max", 0)) - int(hero.get("hp", 0))
	if missing <= 0 or bool(hero.get("dead", false)):
		return 0
	var base: int = maxi(missing * BalanceScript.int_of("hub.heal_cost_per_hp"), BalanceScript.int_of("hub.heal_min_cost"))
	return int(round(base * tier_price_mult(hero) * TownEventsScript.service_mult(active_event(), "ebais")
		* (1.0 - upgrade_effect("clinica", "heal_discount"))))


func heal_hero(hero: Dictionary) -> String:
	if TownEventsScript.is_closed(active_event(), "ebais"):
		return tr("El EBAIS está cerrado esta semana (%s).") % active_event().get("name", "")
	var cost: int = heal_cost(hero)
	if cost <= 0 and int(hero.get("hp", 0)) >= int(hero.get("hp_max", 0)):
		return tr("%s no necesita el EBAIS.") % hero.get("name", "?")
	if colones < cost:
		return tr("No alcanza: curar a %s cuesta %d ₡.") % [hero.get("name", "?"), cost]
	colones -= cost
	hero["hp"] = int(hero["hp_max"])
	hero["al_borde"] = false
	return tr("En el EBAIS atienden a %s: PV al máximo (-%d ₡).") % [hero.get("name", "?"), cost]


## One week passes after every expedition (doc 02 §1): the fallen leave the roster,
## survivors leave Al Borde, recruits rotate.
## `went_out` false: the dev menu's "next week" with no expedition (everyone stayed home, no
## expedition quirks); everything else is the same week change.
func end_of_expedition_week(went_out: bool = true) -> void:
	# P5-02: who stayed home this week without a booking (decided before the week turns).
	var rested: Array = roster.filter(func(h): return h is Dictionary and not h.get("dead", false) and (not went_out or not is_in_party(h)) and not hero_busy(h))
	week += 1
	var fallen: PackedStringArray = PackedStringArray()
	for k in range(roster.size() - 1, -1, -1):
		var h: Dictionary = roster[k]
		if bool(h.get("dead", false)):
			fallen.append(str(h.get("name", "?")))
			graveyard.append(h)
			if graveyard.size() > graveyard_cap():
				graveyard.remove_at(0)
			roster.remove_at(k)
		else:
			h["al_borde"] = false
			h.erase("convaleciente")
			h["borde_checks"] = 0
			h["hp"] = maxi(int(h.get("hp", 0)), 1)
			h.erase("guarding")
			h.erase("statuses")
	for k in range(party.size() - 1, -1, -1):
		if bool(party[k].get("dead", false)):
			party.remove_at(k)
	var quirk_lines: PackedStringArray = _roll_expedition_quirks() if went_out else PackedStringArray()
	# P5-02: a week at home without a booking takes the edge off (no money needed, so a
	# broke hacienda can still recover). The Iglesia/Cantina do much more.
	var rest: int = BalanceScript.int_of("hub.idle_stress_relief")
	var rested_names: PackedStringArray = PackedStringArray()
	# P6-52: and some PV comes back, so a broke hacienda's wounded don't go out at 1 PV.
	var rest_hp_pct: int = BalanceScript.int_of("hub.idle_hp_relief_pct")
	for h in rested:
		var rested_one: bool = false
		if rest > 0 and int(h.get("stress", 0)) > 0:
			StressSystemScript.add_stress(h, -rest)
			rested_one = true
		var hp_max: int = int(h.get("hp_max", 0))
		if rest_hp_pct > 0 and int(h.get("hp", 0)) < hp_max:
			h["hp"] = mini(int(h.get("hp", 0)) + ceili(hp_max * rest_hp_pct / 100.0), hp_max)
			rested_one = true
		if rested_one:
			rested_names.append(str(h.get("name", "?")))
	if not rested_names.is_empty():
		quirk_lines.append(tr("Descansaron en la hacienda (-%d estrés, +%d%% PV): %s.") % [rest, rest_hp_pct, ", ".join(rested_names)])
	var activity_lines: PackedStringArray = _resolve_hub_activities()
	_log_week(fallen.size(), roster.filter(func(h): return hero_busy(h)).size())
	refresh_recruits()
	refresh_feria()
	refresh_taller()
	last_week_report = tr("Semana %d.") % week
	if not fallen.is_empty():
		last_week_report += tr(" Descansen en paz: %s.") % ", ".join(fallen)
	last_week_report += tr(" Llegaron candidatos nuevos a la terminal, la Feria Nocturna trae otros accesorios y el taller otras armas y armaduras.")
	if not quirk_lines.is_empty():
		last_week_report += "\n" + "\n".join(quirk_lines)
	if not activity_lines.is_empty():
		last_week_report += "\n" + "\n".join(activity_lines)


# --- Dev menu (debug builds only, owner 2026-11-19) -------------------------------------

## Infinite money: every price is paid and the bank stays at DEV_MONEY. Not saved.
const DEV_MONEY := 999999
var dev_infinite_money: bool = false


func dev_set_infinite_money(on: bool) -> void:
	dev_infinite_money = on
	if on:
		colones = DEV_MONEY


## Next week without an expedition: the full week change (rest at home, Iglesia/Cantina and
## Clínica stays end, recruits, the town event) as when a party comes back.
func dev_skip_week() -> void:
	end_of_expedition_week(false)
	draw_town_event()


## Puts exactly `n` colones in the bag (turns infinite money off; not counted as the
## week's income or spending).
func dev_set_colones(n: int) -> void:
	dev_infinite_money = false
	var w_in: int = week_colones_in
	var w_out: int = week_colones_out
	colones = maxi(0, n)
	week_colones_in = w_in
	week_colones_out = w_out


## A brand-new campaign, as on the very first run: every saved variable goes back to its
## default (read from a fresh, unattached GameState), then the same setup as at startup
## (catalogs, starter alforja, the four starter heroes, recruits). The caller wipes the save.
func dev_reset_campaign() -> void:
	var fresh: Object = get_script().new()
	for p in get_script().get_script_property_list():
		if int(p.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			set(str(p["name"]), fresh.get(str(p["name"])))
	fresh.free()
	_load_registries()
	reset_inventory_to_starter()
	reset_party_from_catalog(true)
	# P7-09: where a campaign starts in the log (telemetry_report.py --targets counts campaigns).
	Telemetry.log_event("campaign_start", {"colones": colones, "roster": roster.size()})


## One more resolve level (its XP, as on the victory screen). Returns a message.
func dev_add_resolve(h: Dictionary) -> String:
	var lvl: int = int(h.get("resolve_level", 0))
	if lvl >= ResolveSystemScript.MAX_LEVEL:
		return tr("%s ya está en la resolución máxima.") % h.get("name", "?")
	ResolveSystemScript.grant_xp(h, ResolveSystemScript.xp_for_level(lvl + 1) - int(h.get("resolve_xp", 0)))
	recompute_stats(h)
	return tr("%s sube a resolución %d.") % [h.get("name", "?"), int(h["resolve_level"])]


# --- Quirks and the Clínica de Espantos (P3-06, doc 02 §6; data/quirks.json) ------------

## Week end: everyone who went on the expedition (and lived) may pick up quirks. Report lines.
func _roll_expedition_quirks() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for h in party:
		if not h is Dictionary or bool(h.get("dead", false)):
			continue
		for id in QuirksScript.roll_after_expedition(h):
			var q: Dictionary = QuirksScript.get_quirk(str(id))
			var what: String = {"positive": tr("ganó"), "negative": tr("se le pegó"), "disease": tr("se enfermó de")}.get(str(q.get("kind", "")), tr("ganó"))
			out.append("%s %s %s (%s)." % [h.get("name", "?"), what, q.get("name", id), QuirksScript.mods_text(str(id))])
	return out


## P3-19 (owner 2026-11-17): a Clínica treatment keeps the hero home for the rest of the
## week, like the Iglesia and the Cantina. hero["clinic"] = {week, stay, remove_negative, positive}.
func in_clinic(hero: Dictionary) -> bool:
	var c = hero.get("clinic", null)
	return c is Dictionary and bool(c.get("stay", false)) and int(c.get("week", -1)) == week


## Out of the cuadrilla this week: booked at the Iglesia/Cantina, or staying at the Clínica.
func hero_busy(hero: Dictionary) -> bool:
	return HubActivitiesScript.is_busy(hero) or in_clinic(hero)


## Where a busy hero is ("la Clínica de Espantos", "Cantina del Centro"…), "" if free.
func busy_place(hero: Dictionary) -> String:
	if in_clinic(hero):
		return tr("la Clínica de Espantos")
	if HubActivitiesScript.is_busy(hero):
		return HubActivitiesScript.building_name(str(hero["busy"].get("building", "")))
	return ""


## What the Clínica can do for `hero`: one entry per quirk {id, name, kind, desc, effects,
## locked, actions: [{action, label, cost, enabled, reason}]}. action: remove | lock.
func clinic_options(hero: Dictionary) -> Array:
	var out: Array = []
	var closed: bool = TownEventsScript.is_closed(active_event(), "clinica")
	for e in QuirksScript.of(hero):
		var id: String = str(e["id"])
		var q: Dictionary = QuirksScript.get_quirk(id)
		var op: String = QuirksScript.op_for(id)
		var price: int = int(round(QuirksScript.cost(op, hero) * TownEventsScript.service_mult(active_event(), "clinica")
			* (1.0 - upgrade_effect("clinica", "cost_discount"))))
		var acts: Array = []
		var wanted: Array = [["remove", tr("Quitar") if op != "disease" else tr("Curar")]]
		if op == "positive" and not bool(e.get("locked", false)):
			wanted.push_front(["lock", tr("Fijar")])
		for w in wanted:
			var why: String = ""
			if closed:
				why = tr("La Clínica está cerrada esta semana.")
			elif HubActivitiesScript.is_busy(hero):
				why = tr("%s pasa la semana en %s.") % [hero.get("name", "?"), busy_place(hero)]
			elif not in_clinic(hero) and _free_heroes().size() <= 1:
				why = tr("Alguien tiene que salir de expedición: %s es el único libre.") % hero.get("name", "?")
			elif bool(e.get("locked", false)) and w[0] == "remove":
				why = tr("Está fijado: ya no se quita.")
			elif QuirksScript.used_this_week(hero, op, week, 1 + int(upgrade_effect("clinica", "extra_treatments"))):
				why = tr("%s ya tuvo su tratamiento %s esta semana.") % [hero.get("name", "?"), tr("de rasgos buenos") if op == "positive" else tr("de rasgos malos")]
			elif colones < price:
				why = tr("No alcanza: cuesta %d ₡.") % price
			acts.append({"action": w[0], "label": "%s — %d ₡" % [w[1], price], "cost": price, "enabled": why == "", "reason": why})
		out.append({"id": id, "name": str(q.get("name", id)), "kind": str(q.get("kind", "")), "desc": str(q.get("desc", "")),
			"effects": QuirksScript.mods_text(id), "locked": bool(e.get("locked", false)), "actions": acts})
	return out


## Pays and treats: removes a quirk / cures a disease, or locks a positive quirk (a full
## roster of positives then keeps it). Returns a message for the hub.
func clinic_treat(hero: Dictionary, quirk_id: String, action: String) -> String:
	for opt in clinic_options(hero):
		if str(opt["id"]) != quirk_id:
			continue
		for a in opt["actions"]:
			if str(a["action"]) != action:
				continue
			if not bool(a["enabled"]):
				return str(a["reason"])
			colones -= int(a["cost"])
			var op: String = QuirksScript.op_for(quirk_id)
			QuirksScript.mark_used(hero, op, week)
			# P3-19: the treatment keeps them home this week.
			hero["clinic"]["stay"] = true
			set_in_party(hero, false)
			if action == "lock":
				QuirksScript.set_locked(hero, quirk_id, true)
				return tr("En la Clínica le fijan a %s lo de %s: ya no se le quita (-%d ₡). Se queda la semana en la Clínica.") % [hero.get("name", "?"), opt["name"], int(a["cost"])]
			QuirksScript.remove(hero, quirk_id)
			if op == "disease":
				return tr("En la Clínica curan a %s del %s (-%d ₡). Se queda la semana en la Clínica.") % [hero.get("name", "?"), opt["name"], int(a["cost"])]
			return tr("En la Clínica le quitan a %s lo de %s (-%d ₡). Se queda la semana en la Clínica.") % [hero.get("name", "?"), opt["name"], int(a["cost"])]
	return tr("Eso no se trata aquí.")


# --- Building upgrades + Reliquias del Abuelo (P3-14/P3-16/P3-18/P3-21) ----------------

## P3-14: EBAIS and Iglesia/Cantina prices × this by the hero's resolve tier (levels 0–2,
## 3–4, 5–6, the Clínica's tiers). An empty hero pays the base tier.
func tier_price_mult(hero: Dictionary) -> float:
	var m: Array = BalanceScript.arr("hub.tier_price_mult")
	if hero.is_empty() or m.is_empty():
		return 1.0
	return float(m[mini(QuirksScript.tier(hero), m.size() - 1)])


func upgrade_level(building_id: String, track_id: String) -> int:
	return BuildingUpgradesScript.level(building_levels, building_id, track_id)


## Current value of an upgrade effect at a building (0 when the building has no such track).
func upgrade_effect(building_id: String, effect: String) -> float:
	return BuildingUpgradesScript.effect_value(building_levels, building_id, effect)


## Highest Casa Comunal rank a skill can be trained to now (Maestría de Oficio).
func skill_rank_cap() -> int:
	return int(upgrade_effect("casa_comunal", "rank_cap"))


## "" when the next level of the track can be bought now; otherwise why not (Spanish).
func upgrade_block_reason(building_id: String, track_id: String) -> String:
	if TownEventsScript.is_closed(active_event(), building_id):
		return tr("Está cerrado esta semana (%s).") % active_event().get("name", "")
	return BuildingUpgradesScript.block_reason(building_levels, building_id, track_id, reliquias, colones, fragmentos)


func buy_upgrade(building_id: String, track_id: String) -> String:
	var t: Dictionary = BuildingUpgradesScript.track(building_id, track_id)
	var why: String = upgrade_block_reason(building_id, track_id)
	if why != "":
		return "%s: %s" % [t.get("name", track_id), why]
	var c: Dictionary = BuildingUpgradesScript.next_cost(building_levels, building_id, track_id)
	reliquias -= int(c["reliquias"])
	colones -= int(c["colones"])
	fragmentos -= int(c["fragmentos"])
	if not building_levels.get(building_id, null) is Dictionary:
		building_levels[building_id] = {}
	var lv: int = upgrade_level(building_id, track_id) + 1
	var extra_before: int = int(upgrade_effect(building_id, "extra_stock"))
	var gear_before: int = int(upgrade_effect(building_id, "extra_gear_stock"))
	var late_before: int = int(upgrade_effect(building_id, "late_gear"))
	var classes_before: Array = unlocked_class_ids()
	building_levels[building_id][track_id] = lv
	if building_id == "feria":
		_top_up_feria(int(upgrade_effect("feria", "extra_stock")) - extra_before)
	elif building_id == "taller":
		_top_up_taller(int(upgrade_effect("taller", "extra_gear_stock")) - gear_before)
	# P6-50: a new late-gear level brings its infernal pieces at once.
	var late_new: int = int(upgrade_effect(building_id, "late_gear")) - late_before
	if late_new > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = randi()
		var stock: Array = feria_stock if building_id == "feria" else taller_stock
		stock.append_array(_late_gear(_infernal_pool(building_id), stock, late_new, rng))
	# Rutas Regionales: the new candidates step off the bus right away.
	if building_id == "terminal" and str(t.get("effect", "")) == "extra_recruits":
		var ids: Array = unlocked_class_ids()
		while recruit_pool.size() < recruit_pool_size() and not ids.is_empty():
			var r: Dictionary = _instantiate_hero(_heroes_by_id[ids[randi() % ids.size()]])
			QuirksScript.roll_recruit(r)
			recruit_pool.append(r)
	var arrivals: PackedStringArray = _classes_opened_since(classes_before)
	var arrive_txt: String = (tr(" Llega a la Terminal de Buses: %s.") % ", ".join(arrivals)) if not arrivals.is_empty() else ""
	return tr("%s sube a nivel %d: %s (-%d Reliquias%s, -%d ₡).%s") % [t.get("name", track_id), lv,
		BuildingUpgradesScript.effect_text(str(t.get("effect", "")), BuildingUpgradesScript.value_at(t, lv)),
		int(c["reliquias"]), (tr_n(", -%d Fragmento Infernal", ", -%d Fragmentos Infernales", int(c["fragmentos"])) % int(c["fragmentos"])) if int(c["fragmentos"]) > 0 else "", int(c["colones"]), arrive_txt]


## Adds Reliquias (counted in the expedition ledger when one is running). Returns a log line.
func grant_reliquias(n: int) -> String:
	if n <= 0:
		return ""
	# P8-06: a season may add Reliquias to every grant (reliquias_bonus).
	n += ModifiersScript.reliquias_bonus(active_modifier())
	reliquias += n
	ledger_add("reliquias", n)
	return ResultTone.good(tr_n("+%d Reliquia del Abuelo.", "+%d Reliquias del Abuelo.", n) % n)


## Adds Fragmentos Infernales (P6-05; counted in the expedition ledger). Returns a log line.
func grant_fragmentos(n: int) -> String:
	if n <= 0:
		return ""
	fragmentos += n
	ledger_add("fragmentos", n)
	return ResultTone.good(tr_n("+%d Fragmento Infernal.", "+%d Fragmentos Infernales.", n) % n)


## An elite fight won or a roaming mini-boss killed: maybe one Reliquia. "" if none.
func roll_elite_reliquia() -> String:
	if randf() < BalanceScript.num("upgrades.elite_reliquia_chance"):
		return grant_reliquias(1)
	return ""


# --- Iglesia Vieja + Cantina del Centro: stress activities (doc 02 §7, P3-03) ---------

## Price for `hero` (P3-14: × their resolve tier; no hero = the base tier), less the building's
## cost upgrade (P3-18), × the town event.
func activity_cost(building_id: String, activity_id: String, hero: Dictionary = {}) -> int:
	var mult: float = tier_price_mult(hero) * (1.0 - upgrade_effect(building_id, "cost_discount")) \
		* TownEventsScript.service_mult(active_event(), building_id)
	return HubActivitiesScript.cost(HubActivitiesScript.activity(building_id, activity_id), mult)


## Relief multiplier: the building's relief upgrade (P3-18); town events' relief_pct only
## touches the Iglesia Vieja.
func activity_relief_mult(building_id: String) -> float:
	var ev: float = TownEventsScript.relief_mult(active_event()) if building_id == "iglesia" else 1.0
	return ev * (1.0 + upgrade_effect(building_id, "relief_bonus"))


## Slots of one activity this week: the data plus the building's slot upgrade (P3-18).
func activity_slots(building_id: String, activity_id: String) -> int:
	return HubActivitiesScript.slots(HubActivitiesScript.activity(building_id, activity_id)) \
		+ int(upgrade_effect(building_id, "extra_slots"))


func activity_relief_range(building_id: String, activity_id: String) -> Array:
	return HubActivitiesScript.relief_range(HubActivitiesScript.activity(building_id, activity_id), activity_relief_mult(building_id))


func activity_slots_used(building_id: String, activity_id: String) -> int:
	return HubActivitiesScript.slots_used(roster, building_id, activity_id)


func _free_heroes() -> Array:
	return roster.filter(func(h): return h is Dictionary and not h.get("dead", false) and not hero_busy(h))


## "" when `hero` can be sent to the activity now, else why not (Spanish, for the hub).
func activity_block_reason(hero: Dictionary, building_id: String, activity_id: String) -> String:
	var act: Dictionary = HubActivitiesScript.activity(building_id, activity_id)
	if act.is_empty() or hero.is_empty():
		return tr("Esa actividad no existe.")
	var bname: String = HubActivitiesScript.building_name(building_id)
	if TownEventsScript.is_closed(active_event(), building_id):
		return tr("%s está cerrada esta semana (%s).") % [bname, active_event().get("name", "")]
	if bool(hero.get("dead", false)):
		return tr("%s ya no está con nosotros.") % hero.get("name", "?")
	if hero_busy(hero):
		return tr("%s ya está ocupado esta semana (%s).") % [hero.get("name", "?"), busy_place(hero)]
	if int(hero.get("stress", 0)) <= 0:
		return tr("%s no tiene estrés que quitarse.") % hero.get("name", "?")
	# Quirks (P3-06): some heroes won't set foot in one of the two.
	var refusal: Dictionary = QuirksScript.refusal(hero, building_id)
	if not refusal.is_empty():
		return tr("%s (%s) no pone un pie en %s.") % [hero.get("name", "?"), refusal.get("name", ""), bname]
	if activity_slots_used(building_id, activity_id) >= activity_slots(building_id, activity_id):
		return tr("%s: no quedan cupos esta semana.") % act.get("name", "?")
	# Someone has to go on the expedition, or the week never ends.
	if _free_heroes().size() <= 1:
		return tr("Alguien tiene que salir de expedición: %s es el único libre.") % hero.get("name", "?")
	var price: int = activity_cost(building_id, activity_id, hero)
	if colones < price:
		return tr("No alcanza: %s cuesta %d ₡.") % [act.get("name", "?"), price]
	return ""


## Books the hero for the week: pays, takes a slot, leaves the cuadrilla.
func send_to_activity(hero: Dictionary, building_id: String, activity_id: String) -> String:
	var why: String = activity_block_reason(hero, building_id, activity_id)
	if why != "":
		return why
	var act: Dictionary = HubActivitiesScript.activity(building_id, activity_id)
	var price: int = activity_cost(building_id, activity_id, hero)
	colones -= price
	set_in_party(hero, false)
	hero["busy"] = {"building": building_id, "activity": activity_id, "cost": price, "weeks_left": 1, "resolved": false}
	return tr("%s se va a %s (%s) esta semana (-%d ₡). No sale de expedición.") % [
		hero.get("name", "?"), act.get("name", "?"), HubActivitiesScript.building_name(building_id), price]


## Cancels a booking that hasn't happened yet and refunds what was paid.
func cancel_activity(hero: Dictionary) -> String:
	if not HubActivitiesScript.is_pending(hero):
		return tr("%s no tiene nada que cancelar.") % hero.get("name", "?")
	var refund: int = int(hero["busy"].get("cost", 0))
	var act: Dictionary = HubActivitiesScript.booked(hero)
	colones += refund
	hero.erase("busy")
	return tr("%s ya no va a %s (+%d ₡ de vuelta).") % [hero.get("name", "?"), act.get("name", "?"), refund]


## Week end: booked heroes lose stress (and their Quebranto) and may get a side effect;
## heroes kept an extra week count it down. Returns report lines.
func _resolve_hub_activities() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for h in roster:
		if not h is Dictionary or not HubActivitiesScript.is_busy(h):
			continue
		var b: Dictionary = h["busy"]
		var bid: String = str(b.get("building", ""))
		var act: Dictionary = HubActivitiesScript.booked(h)
		if bool(h.get("dead", false)) or act.is_empty():
			h.erase("busy")
			continue
		var who: String = str(h.get("name", "?"))
		if not bool(b.get("resolved", false)):
			b["resolved"] = true
			var relief: int = HubActivitiesScript.roll_relief(act, activity_relief_mult(bid))
			StressSystemScript.add_stress(h, -relief)
			var line: String = tr("%s: %s (-%d estrés).") % [who, act.get("name", "?"), relief]
			if str(h.get("affliction_id", "")) != "":
				line += tr(" Se le quitó el %s.") % StressSystemScript.affliction_name(str(h["affliction_id"]))
				h["affliction_id"] = ""
			out.append(line)
			var side: Dictionary = HubActivitiesScript.roll_side_effect(act)
			if not side.is_empty():
				out.append_array(_apply_activity_side_effect(h, bid, side))
		b["weeks_left"] = int(b.get("weeks_left", 1)) - 1
		if int(b["weeks_left"]) <= 0:
			h.erase("busy")
	# Never leave the hacienda with nobody to send out (a lone free hero may have died).
	if _free_heroes().is_empty():
		for h in roster:
			if h is Dictionary and HubActivitiesScript.is_busy(h):
				h.erase("busy")
				out.append(tr("%s vuelve antes de tiempo: la hacienda lo necesita.") % h.get("name", "?"))
	return out


func _apply_activity_side_effect(h: Dictionary, building_id: String, side: Dictionary) -> PackedStringArray:
	var who: String = str(h.get("name", "?"))
	var text: String = str(side.get("text", "%s"))
	var out: PackedStringArray = PackedStringArray()
	match str(side.get("kind", "")):
		"buff", "debuff":
			if not h.get("town_buffs", null) is Array:
				h["town_buffs"] = []
			h["town_buffs"].append({"source": building_id, "from": HubActivitiesScript.building_name(building_id),
				"name": str(side.get("name", "")), "mods": (side.get("mods", {}) as Dictionary).duplicate(),
				"fights": int(BalanceScript.req(side, "fights", "hub_activities.json side effect"))})
			out.append(tr("  %s %s: %s por %d peleas.") % [text % who, side.get("name", ""), CampingSystemScript.mods_text(side.get("mods", {})), int(side.get("fights", 0))])
		"lose_colones":
			var n: int = mini(HubActivitiesScript.roll_amount(side), colones)
			colones -= n
			out.append("  " + text % [who, n])
		"gain_colones":
			var n: int = HubActivitiesScript.roll_amount(side)
			colones += n
			out.append("  " + text % [who, n])
		"lose_item":
			var pool: Array = inventory.filter(func(e): return not is_equipment(str(e.get("id", ""))))
			if not pool.is_empty():
				var id: String = str(pool[randi() % pool.size()].get("id", ""))
				remove_item(id, 1)
				out.append("  " + text % [who, str(get_item(id).get("name", id))])
		"extra_week":
			h["busy"]["weeks_left"] = int(h["busy"].get("weeks_left", 1)) + 1
			out.append("  " + text % who)
		"stress":
			var n: int = HubActivitiesScript.roll_amount(side)
			out.append("  " + text % [who, n])
			for l in StressSystemScript.add_stress(h, n):
				out.append("  " + l)
	return out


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
	r = StoryScript.region_for_act(r, story_flags)
	if r.has("generator"):
		var g: Dictionary = MapGeneratorScript.generate(r, randi())
		for k in ["nodes", "edges", "start_node", "objective_node", "undirected", "seed"]:
			r[k] = g[k]
	mission_region_data = r
	scouted_node_ids = []
	for n in r.get("nodes", []):
		if n is Dictionary and n.has("curio_id"):
			n["label"] = str(get_curio(str(n["curio_id"])).get("name", n.get("label", "")))
		if n is Dictionary and n.has("trap_id"):
			n["label"] = str(TrapRulesScript.get_trap(str(n["trap_id"])).get("name", n.get("label", "")))
	mission_nodes_index = ExpeditionLoaderScript.node_by_id(r)
	current_region_id = str(r.get("region_id", ""))
	mission_light = mini(light_max(), int(r.get("initial_light", light_max())))
	moves_since_meal = 0
	rooms_since_fight = 99
	node_item_uses.clear()
	current_node_id = str(r.get("start_node", "n0"))
	objective_node_id = str(r.get("objective_node", ""))
	visited_node_ids = [current_node_id]
	previous_node_id = ""
	cleared_node_ids = []
	mission_active = true
	mission_difficulty = ResolveSystemScript.expedition(selected_difficulty_id, int(r.get("region_level", 0)), r.get("difficulty_mods", {}))
	mission_event = TownEventsScript.mission_mods(active_event(), current_region_id)
	_apply_mission_event_to_difficulty()
	_place_roaming()
	mission_firewood = int(r.get("firewood", CampingSystemScript.data().get("firewood_per_expedition", 1))) + int(mission_event.get("firewood", 0))
	camped_node_ids = []
	mission_ledger = {"loot_colones": 0, "objective_colones": 0, "items": {}, "fights": 0, "elites": 0,
		"bosses": 0, "ambushes": 0, "curios": 0, "camps": 0, "rooms": 0, "reliquias": 0, "fragmentos": 0}
	_prepare_party_for_mission()
	mission_params = {
		"light_decay": maxi(int(round(int(r.get("light_decay_per_move", 5)) * (1.0 + int(mission_event.get("light_decay_pct", 0)) / 100.0) \
			* ModifiersScript.mult(active_modifier(), "light_decay_pct"))), 1),
		"objective_reward": int(r.get("objective_reward_colones", 0)),
	}
	combat_context.clear()
	combat_return_victory = false
	combat_return_node_id = ""
	return true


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


## Folds the event's XP / tough-mission / virtue modifiers into this mission.
func _apply_mission_event_to_difficulty() -> void:
	StressSystemScript.virtue_bonus = float(mission_event.get("virtue_pct", 0)) / 100.0
	# P8-06: the season's stress_pct holds for the whole expedition.
	StressSystemScript.season_mult = ModifiersScript.mult(active_modifier(), "stress_pct")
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


## Victory-screen bookkeeping. kind: a counter in mission_ledger ("fights", "curios"…).
func ledger_add(kind: String, amount: int = 1) -> void:
	if mission_active:
		mission_ledger[kind] = int(mission_ledger.get(kind, 0)) + amount


func ledger_item(item_id: String, qty: int) -> void:
	if mission_active and qty > 0:
		var items: Dictionary = mission_ledger.get("items", {})
		items[item_id] = int(items.get(item_id, 0)) + qty
		mission_ledger["items"] = items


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
		var id: String = LootDropsScript.roll(drops, mult, randf())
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
	return LootDropsScript.difficulty_mult(selected_difficulty_id) * loot_mult() \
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
		* ModifiersScript.mult(active_modifier(), "loot_pct")


func items_mult() -> int:
	return 1 + int(mission_event.get("items_pct", 0)) / 100


func can_camp_at(node_id: String) -> bool:
	return mission_firewood > 0 and not camped_node_ids.has(node_id)


func end_mission_abandon() -> void:
	mission_active = false
	mission_event = {}
	StressSystemScript.virtue_bonus = 0.0
	StressSystemScript.season_mult = 1.0
	for h in party:
		if h is Dictionary:
			h["camp_buffs"] = []
			h["underlevel_stress_pct"] = 0
	mission_region_data.clear()
	mission_nodes_index.clear()
	mission_roaming = {}
	combat_context.clear()
	combat_return_node_id = ""
	combat_return_victory = false


func mission_neighbors() -> Array:
	return ExpeditionLoaderScript.neighbors(mission_region_data, current_node_id)


func move_to_node(target_id: String) -> bool:
	if not target_id in mission_neighbors():
		return false
	var decay: int = int(mission_params.get("light_decay", 5))
	mission_light = maxi(mission_light - decay, 0)
	previous_node_id = current_node_id
	current_node_id = target_id
	node_item_uses.clear()
	moves_since_meal += 1
	rooms_since_fight += 1
	if not visited_node_ids.has(target_id):
		visited_node_ids.append(target_id)
		# P6-04: Vista de Águila-style buffs (scout_pct) may reveal the rooms beyond this one.
		if randi() % 100 < scout_chance():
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
		if RegionHazardsScript.fires(h, randf()):
			pending_hazards.append({"name": str(h.get("name", "")), "text": str(h.get("text", "")),
				"lines": apply_event_outcome(h.get("outcome", {}))})


## The region's "fight_start" hazards that fire now (the combat controller applies them).
func roll_fight_hazards() -> Array:
	return RegionHazardsScript.for_trigger(mission_region_data, "fight_start", mission_light).filter(
		func(h): return RegionHazardsScript.fires(h, randf()))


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
	if rooms.is_empty() or randi() % 100 >= pct:
		return
	mission_roaming = {"node": str(rooms[randi() % rooms.size()]), "moves": 0}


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
		mission_roaming["node"] = str(next[randi() % next.size()])


## The mini-boss fight in the current room (like an ambush: no room reward; the bounty is
## paid by finish_roaming). The mini-boss is the elite leader.
func build_roaming_context(node_id: String) -> void:
	var rc: Dictionary = _roaming_cfg()
	var nd: Dictionary = mission_nodes_index.get(node_id, {})
	var saved: Dictionary = nd.duplicate()
	nd["enemy_ids"] = [str(rc.get("enemy_id", "cadejo_negro"))] + Array(rc.get("escort", []))
	nd.erase("is_boss")
	nd["is_elite"] = true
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
	var pay: int = int(round(randi_range(int(b[0]), int(b[1])) * float(mission_difficulty.get("reward", 1.0))))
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
	var victims: Array = living if bool(ms["all"]) else [living[randi() % living.size()]]
	for v in victims:
		for _x in StressSystemScript.add_stress(v, int(ms["amount"])):
			pass


## Travel hunger (P1-18): time to stop and eat.
func hunger_due() -> bool:
	return moves_since_meal >= BalanceScript.int_of("hunger.every_moves")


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
	for iid in prov:
		var miss: int = int(prov[iid]) - item_count(str(iid))
		if miss > 0:
			out.append({"id": str(iid), "name": str(get_item(str(iid)).get("name", iid)), "missing": miss, "price": miss * item_price(str(iid))})
	return out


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


## HP multiplier per member for a squad of n (fights stay short when 3-4 enemies show up).


## HP multiplier of a room's leader: boss or elite (data/balance.json "enemies"), else 1.
func leader_hp_mult(nd: Dictionary) -> float:
	if bool(nd.get("is_boss", false)):
		return BalanceScript.num("enemies.boss_hp_mult")
	if bool(nd.get("is_elite", false)):
		return BalanceScript.num("enemies.elite_hp_mult")
	return 1.0


## Builds combat_context["enemies"] for a room: fresh copies with scaled HP; duplicate
## names get A/B/C. combat_context["enemy"] is the leader (kept for older callers).
func build_combat_context_for_node(node_id: String) -> void:
	var nd0: Dictionary = mission_nodes_index.get(node_id, {})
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
	hp *= ModifiersScript.enemy_hp_mult(active_modifier(), str(en.get("family", "")))
	en["hp_max"] = maxi(int(ceil(hp)), 1)
	en["hp"] = en["hp_max"]
	en["dead"] = false
	en["accuracy"] = int(en.get("accuracy", 8)) + int(mission_difficulty.get("enemy_accuracy", 0))
	en["dmg_mult"] = float(mission_difficulty.get("enemy_dmg", 1.0))
	en["stress_mult"] = float(mission_difficulty.get("enemy_stress", 1.0))
	# Tougher tiers resist ailments more (doc 05 §4: +10% Veterano, +20% Campeón).
	var er: int = int(mission_difficulty.get("enemy_resist", 0))
	if er != 0 and en.get("status_resist", null) is Dictionary:
		for rk in en["status_resist"]:
			en["status_resist"][rk] = int(en["status_resist"][rk]) + er
	# P6-40: in a region already cleared, the mutations of every boss beaten so far.
	StoryScript.apply_mutations(en, StoryScript.active_mutations(current_region_id, _region_is_cleared, story_flags))
	return en


func _region_is_cleared(region_id: String) -> bool:
	return RegionProgressScript.is_cleared(regions_cleared, region_id)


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


func apply_objective_rewards() -> void:
	var rew: int = int(round(int(mission_params.get("objective_reward", 0)) * float(mission_difficulty.get("reward", 1.0))))
	colones += rew
	ledger_add("objective_colones", rew)
	# P3-16: Reliquias del Abuelo for clearing the objective, by difficulty.
	var rq: int = int(ResolveSystemScript.difficulty(str(mission_difficulty.get("id", selected_difficulty_id))).get("reliquias", 0))
	if rq > 0:
		grant_reliquias(rq)
	# P6-05: Fragmentos Infernales for the boss, by difficulty.
	var fq: int = int(ResolveSystemScript.difficulty(str(mission_difficulty.get("id", selected_difficulty_id))).get("fragmentos", 0))
	if fq > 0:
		grant_fragmentos(fq)


## Objective done: pay out, give every survivor Resolve XP, build the victory summary.
## Call before end_mission_abandon(); returns last_expedition_summary.
func complete_mission() -> Dictionary:
	apply_objective_rewards()
	# P6-01: the boss is beaten; record it and open the next regions.
	var classes_before: Array = unlocked_class_ids()
	var first_clear: bool = not _region_is_cleared(current_region_id)
	var chapter_before: Dictionary = current_chapter()
	var flags_before: Dictionary = story_flags.duplicate()
	var act_before: Dictionary = StoryScript.next_act(story_flags) if current_region_id == StoryScript.finale_region() else {}
	var opened: PackedStringArray = record_region_clear(current_region_id, str(mission_difficulty.get("id", selected_difficulty_id)))
	var classes_opened: PackedStringArray = _classes_opened_since(classes_before)
	# Rumor de botija: the treasure is dug up at the end.
	var tr = mission_event.get("treasure", null)
	if tr is Array and tr.size() >= 2:
		var gold: int = randi_range(int(tr[0]), int(tr[1]))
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
	}
	return last_expedition_summary


## Night ambush at a camp (doc 07 §6): 2–3 monsters from the region's pool, no payout.
## A surprise fight in `node_id` (night ambush, or an event outcome "ambush"): region
## monsters that act first in round 1 and pay nothing. `count` [min, max] overrides the camp's.
func build_ambush_context(node_id: String, count: Array = []) -> void:
	var gen: Dictionary = mission_region_data.get("generator", {})
	var pool: Array = gen.get("enemy_pool", ["espanto"])
	var cnt: Array = count if count.size() == 2 else CampingSystemScript.data().get("ambush", {}).get("enemy_count", [2, 3])
	var n: int = randi_range(int(cnt[0]), int(cnt[1]))
	var ids: Array = []
	for _k in n:
		ids.append(str(pool[randi() % pool.size()]))
	var nd: Dictionary = mission_nodes_index.get(node_id, {})
	var saved: Dictionary = nd.duplicate()
	nd["enemy_ids"] = ids
	nd.erase("is_boss")
	nd.erase("is_elite")
	nd["reward_colones"] = 0
	build_combat_context_for_node(node_id)
	nd.clear()
	nd.merge(saved)
	combat_context["is_ambush"] = true
	combat_context["surprise"] = ""


# --- Regions (P6-01) ----------------------------------------------------------------------

## The regions the hub lists, in campaign order: [{id, path, name, level, unlocked, reason, wip}].
## Regions still being built (wip) are listed only in debug builds.
func region_rows() -> Array:
	var out: Array = []
	for e in RegionProgressScript.entries():
		if not RegionProgressScript.visible(e, OS.is_debug_build()):
			continue
		var path: String = str(e.get("path", ""))
		# P6-42: the Portón names the act its next expedition ends at.
		var rname: String = region_name(str(e.get("id", "")))
		if str(e.get("id", "")) == StoryScript.finale_region() and not next_act().is_empty():
			rname += " — " + str(next_act().get("title", ""))
		out.append({"id": str(e.get("id", "")), "path": path, "name": rname, "act_intro": str(next_act().get("intro", "")) if bool(e.get("final", false)) else "",
			"level": region_level(path), "unlocked": region_unlocked(path), "reason": region_lock_reason(path),
			"wip": bool(e.get("wip", false))})
	return out


func region_name(id: String) -> String:
	var e: Dictionary = RegionProgressScript.entry_by_id(id)
	return str(ExpeditionLoaderScript.load_region(str(e.get("path", ""))).get("name", id)) if not e.is_empty() else id


func region_boss_name(id: String) -> String:
	var e: Dictionary = RegionProgressScript.entry_by_id(id)
	return str(ExpeditionLoaderScript.load_region(str(e.get("path", ""))).get("boss_name", tr("su jefe"))) if not e.is_empty() else tr("su jefe")


func region_unlocked(path: String) -> bool:
	var e: Dictionary = RegionProgressScript.entry_by_path(path)
	return not e.is_empty() and RegionProgressScript.is_unlocked(e, regions_cleared, story_flags)


## Why a region is still closed ("" when open).
func region_lock_reason(path: String) -> String:
	var e: Dictionary = RegionProgressScript.entry_by_path(path)
	if e.is_empty():
		return tr("Esa región no existe.")
	return RegionProgressScript.lock_reason(e, regions_cleared, region_name, region_boss_name, story_flags, _region_story_texts())


## Reasons for story locks (P6-42): the Portón before the key, and after the ending.
func _region_story_texts() -> Dictionary:
	return {
		"final_arc_open": tr("Se abre con la %s completa y %d jefes vencidos.") % [str(StoryScript.portal().get("key_name", tr("llave"))), int(StoryScript.portal().get("clears_needed", 0))],
		StoryScript.CAMPAIGN_WON_FLAG: str(StoryScript.finale().get("sealed_text", "")),
	}


## A region the player may start an expedition in: listed, visible here and unlocked.
func is_region_playable(path: String) -> bool:
	var e: Dictionary = RegionProgressScript.entry_by_path(path)
	return not e.is_empty() and RegionProgressScript.visible(e, OS.is_debug_build()) \
		and RegionProgressScript.is_unlocked(e, regions_cleared, story_flags)


## Records a boss beaten in `region_id` at `difficulty_id`; returns the names of regions it opened.
func record_region_clear(region_id: String, difficulty_id: String) -> PackedStringArray:
	# P6-42: the final arc is not a regular clear: beating an act's boss moves the story on.
	if region_id != "" and region_id == StoryScript.finale_region():
		var act: Dictionary = StoryScript.next_act(story_flags)
		if not act.is_empty():
			story_flags[StoryScript.act_flag(str(act.get("id", "")))] = true
		if StoryScript.next_act(story_flags).is_empty():
			story_flags[StoryScript.FINALE_PENDING_FLAG] = true
		return PackedStringArray()
	var before: Array = RegionProgressScript.entries().filter(func(e): return RegionProgressScript.is_unlocked(e, regions_cleared, story_flags))
	var c: Dictionary = regions_cleared.get(region_id, {}) if regions_cleared.get(region_id, null) is Dictionary else {}
	c[difficulty_id] = int(c.get(difficulty_id, 0)) + 1
	regions_cleared[region_id] = c
	story_flags[StoryScript.fragment_flag(region_id)] = true
	# P6-41: ritual components for the Llave del Portón (Veterano or harder bosses).
	var diff_ids: Array = ResolveSystemScript.difficulties().map(func(d): return str(d.get("id", "")))
	for comp in StoryScript.components_for_clear(region_id, difficulty_id, diff_ids):
		story_flags[StoryScript.component_flag(str(comp.get("id", "")))] = true
	if StoryScript.key_complete(story_flags):
		story_flags["porton_key"] = true
	if StoryScript.final_arc_open(story_flags, RegionProgressScript.cleared_count(regions_cleared)):
		story_flags["final_arc_open"] = true
	var opened: PackedStringArray = PackedStringArray()
	for e in RegionProgressScript.entries():
		if not before.has(e) and RegionProgressScript.is_unlocked(e, regions_cleared, story_flags) \
				and RegionProgressScript.visible(e, OS.is_debug_build()):
			opened.append(region_name(str(e.get("id", ""))))
	return opened


# --- Diario del abuelo (P6-40) ----------------------------------------------------------

## The chapter the campaign is in ({id, title, text}).
func current_chapter() -> Dictionary:
	return StoryScript.chapter_for(RegionProgressScript.cleared_count(regions_cleared))


## Diary entries: [{id, title, date, text, region, found, read}].
# --- Tutorial hints (P7-02; data/hints.json, scripts/domain/hints.gd) ------------------

## Whether hint cards may show: "Mostrar consejos" on, and not in a `-s` run (Settings).
func hints_enabled() -> bool:
	var st: Node = get_node_or_null("/root/Settings")
	return st != null and st.hints_active()


## The hint `trigger` shows now, marked seen; {} when hints are off or all of its are seen.
func take_hint(trigger: String) -> Dictionary:
	if not hints_enabled():
		return {}
	var h: Dictionary = HintsScript.next_for(trigger, hints_seen)
	if not h.is_empty():
		hints_seen.append(str(h["id"]))
	return h


## A hint that was taken but never shown (its screen closed first) can show again.
func unsee_hint(id: String) -> void:
	hints_seen.erase(id)


## "Reiniciar consejos" (Ajustes): every hint shows again.
func reset_hints() -> void:
	hints_seen.clear()


func journal_entries() -> Array:
	var out: Array = StoryScript.entries(story_flags)
	for e in out:
		e["read"] = bool(journal_read.get(str(e.get("id", "")), false))
	return out


func journal_unread_count() -> int:
	return journal_entries().filter(func(e): return bool(e["found"]) and not bool(e["read"])).size()


func mark_journal_read() -> void:
	for e in journal_entries():
		if bool(e["found"]):
			journal_read[str(e["id"])] = true


## P6-41: the three ritual components, each {id, name, text, regions, min_difficulty, found}.
func portal_components() -> Array:
	var out: Array = []
	for c in StoryScript.components():
		var e: Dictionary = (c as Dictionary).duplicate()
		e["found"] = bool(story_flags.get(StoryScript.component_flag(str(c.get("id", ""))), false))
		out.append(e)
	return out


func portal_key_complete() -> bool:
	return StoryScript.key_complete(story_flags)


## The final arc can start (P6-42 builds it): the key plus enough region bosses beaten.
func final_arc_open() -> bool:
	return StoryScript.final_arc_open(story_flags, RegionProgressScript.cleared_count(regions_cleared))


# --- Final arc (P6-42) -------------------------------------------------------------------

## The next act of the final arc ({} when they are all beaten).
func next_act() -> Dictionary:
	return StoryScript.next_act(story_flags)


## Every act beaten and no ending chosen yet: main.gd shows the ending screen.
func finale_pending() -> bool:
	return bool(story_flags.get(StoryScript.FINALE_PENDING_FLAG, false))


func campaign_won() -> bool:
	return bool(story_flags.get(StoryScript.CAMPAIGN_WON_FLAG, false))


## The endings with whether each can be chosen (some need every memory of the abuelo).
func available_endings() -> Array:
	return StoryScript.endings(story_flags)


## The heir's choice at the end of the final arc. Applies its effects and closes the Portón.
## Returns the ending ({} if it can't be chosen now).
func choose_ending(ending_id: String) -> Dictionary:
	if not finale_pending():
		return {}
	var pick: Dictionary = {}
	for e in available_endings():
		if str(e.get("id", "")) == ending_id and bool(e.get("available", false)):
			pick = e
	if pick.is_empty():
		return {}
	colones = maxi(0, colones + int(pick.get("colones", 0)))
	colones = maxi(0, int(round(colones * (1.0 + float(pick.get("colones_pct", 0)) / 100.0))))
	if bool(pick.get("end_mutations", false)):
		story_flags[StoryScript.PACT_ENDED_FLAG] = true
	story_flags[StoryScript.ending_flag(ending_id)] = true
	story_flags[StoryScript.CAMPAIGN_WON_FLAG] = true
	story_flags.erase(StoryScript.FINALE_PENDING_FLAG)
	return pick


## Mutations in force in a region (none until it is cleared), for the hub and the map.
func region_mutations(region_id: String) -> Array:
	return StoryScript.active_mutations(region_id, _region_is_cleared, story_flags)


func apply_save_data(data: Dictionary) -> void:
	colones = int(data.get("colones", colones))
	week = int(data.get("week", week))
	selected_mission_region_path = str(data.get("selected_mission_region_path", DEFAULT_REGION_PATH))
	# v6: expedition difficulty.
	selected_difficulty_id = str(ResolveSystemScript.difficulty(str(data.get("selected_difficulty_id", "aprendiz"))).get("id", "aprendiz"))
	# v7: Modo Pura Vida and town events (older saves: off / no event).
	set_radiant_mode(bool(data.get("radiant_mode", false)))
	active_event_id = str(data.get("active_event_id", ""))
	if TownEventsScript.get_event(active_event_id).is_empty():
		active_event_id = ""
	event_seen = bool(data.get("event_seen", true))
	event_deck = (data.get("event_deck", []) as Array).map(func(x): return str(x)) if data.get("event_deck", null) is Array else []
	events_done_once = (data.get("events_done_once", []) as Array).map(func(x): return str(x)) if data.get("events_done_once", null) is Array else []
	event_flags = data.get("event_flags", {}) if data.get("event_flags", null) is Dictionary else {}
	stolen_items = (data.get("stolen_items", []) as Array).map(func(x): return str(x)) if data.get("stolen_items", null) is Array else []
	# v20 (P6-01): bosses beaten per region and difficulty (older saves: none recorded).
	regions_cleared = {}
	var rc = data.get("regions_cleared", {})
	if rc is Dictionary:
		for rid in rc:
			if rc[rid] is Dictionary:
				var c: Dictionary = {}
				for d in rc[rid]:
					c[str(d)] = maxi(int(rc[rid][d]), 0)
				regions_cleared[str(rid)] = c
	if not is_region_playable(selected_mission_region_path):
		selected_mission_region_path = DEFAULT_REGION_PATH
	# v22 (P6-40): story flags and the diary. Older saves find the memories of the bosses
	# they already beat (unread).
	story_flags = {}
	var sf = data.get("story_flags", {})
	if sf is Dictionary:
		for k in sf:
			story_flags[str(k)] = bool(sf[k])
	var diff_ids: Array = ResolveSystemScript.difficulties().map(func(d): return str(d.get("id", "")))
	for rid in regions_cleared:
		if RegionProgressScript.is_cleared(regions_cleared, str(rid)):
			story_flags[StoryScript.fragment_flag(str(rid))] = true
		# P6-41: components of bosses already beaten on a hard enough difficulty.
		for did in regions_cleared[rid]:
			if int(regions_cleared[rid][did]) > 0:
				for comp in StoryScript.components_for_clear(str(rid), str(did), diff_ids):
					story_flags[StoryScript.component_flag(str(comp.get("id", "")))] = true
	if StoryScript.key_complete(story_flags):
		story_flags["porton_key"] = true
	if StoryScript.final_arc_open(story_flags, RegionProgressScript.cleared_count(regions_cleared)):
		story_flags["final_arc_open"] = true
	journal_read = {}
	var jr = data.get("journal_read", {})
	if jr is Dictionary:
		for k in jr:
			journal_read[str(k)] = bool(jr[k])
	# v23 (P7-02): tutorial hints already seen. A save from before the hints belongs to someone
	# who already knows the game, so it starts with every hint seen ("Reiniciar consejos" in
	# Ajustes brings them back).
	if data.get("hints_seen", null) is Array:
		hints_seen = HintsScript.known_ids(data["hints_seen"])
	else:
		hints_seen = HintsScript.hints().map(func(h): return str(h.get("id", "")))
	# v4: inventory. Older saves keep the starter pack and convert hub purchases to items.
	var raw_inv = data.get("inventory", null)
	if raw_inv is Array:
		inventory.clear()
		for e in raw_inv:
			if e is Dictionary:
				add_item(str(e.get("id", "")), int(e.get("qty", 0)))
	else:
		add_item("gallo_pinto", int(data.get("hub_pending_food", 0)))
		add_item("candela_sebo", int(ceil(int(data.get("hub_pending_light_bonus", 0)) / 15.0)))
	# v5: roster + party by uid + recruit pool. v4 and older only had `party`.
	roster.clear()
	party.clear()
	_next_uid = maxi(int(data.get("next_uid", 1)), 1)
	var raw_roster = data.get("roster", data.get("party", []))
	if raw_roster is Array:
		for e in raw_roster:
			if e is Dictionary:
				var h: Dictionary = _sanitize_runtime_hero(e)
				if int(h.get("uid", 0)) <= 0:
					h["uid"] = _next_uid
				_next_uid = maxi(_next_uid, int(h["uid"]) + 1)
				roster.append(h)
	# JSON numbers load as floats: compare uids as ints.
	var raw_uids = data.get("party_uids", null)
	var uids: Array = []
	if raw_uids is Array:
		for u in raw_uids:
			uids.append(int(u))
	for uid in uids:
		for h in roster:
			if int(h["uid"]) == uid and party.size() < PARTY_SIZE and not hero_busy(h):
				party.append(h)
	if not raw_uids is Array:
		for h in roster:
			if party.size() < PARTY_SIZE and not hero_busy(h):
				party.append(h)
	graveyard.clear()
	var raw_grave = data.get("graveyard", null)
	if raw_grave is Array:
		for e in raw_grave:
			if e is Dictionary:
				graveyard.append(_sanitize_runtime_hero(e))
	recruit_pool.clear()
	var raw_pool = data.get("recruit_pool", null)
	if raw_pool is Array and not raw_pool.is_empty():
		for e in raw_pool:
			if e is Dictionary:
				recruit_pool.append(_sanitize_runtime_hero(e))
	else:
		refresh_recruits()
	# v16 (P3-05a): the Feria Nocturna's stall. Older saves: a fresh one for this week.
	if data.get("feria_stock", null) is Array:
		feria_stock = (data["feria_stock"] as Array).map(func(x): return str(x)).filter(func(x): return is_equipment(x) and is_accessory(x))
	else:
		refresh_feria()
	# v18 (P3-05e): the Taller's weekly stock. Older saves: a fresh one for this week.
	if data.get("taller_stock", null) is Array:
		taller_stock = (data["taller_stock"] as Array).map(func(x): return str(x)).filter(func(x): return is_equipment(x) and not is_accessory(x))
	else:
		refresh_taller()
	# Never resume mid-expedition in this slice.
	end_mission_abandon()
	# v11 (P5-01): the week's money in / out so far (older saves: start counting now).
	var wc = data.get("week_colones", {})
	week_colones_in = maxi(int(wc.get("in", 0)), 0) if wc is Dictionary else 0
	week_colones_out = maxi(int(wc.get("out", 0)), 0) if wc is Dictionary else 0
	# v15 (P3-16): Reliquias and building upgrades. Older saves: none, except the Maestría de
	# Oficio levels the best trained skill already needs (ranks bought before the cap existed).
	reliquias = maxi(int(data.get("reliquias", 0)), 0)
	# v21 (P6-05): Fragmentos Infernales (older saves: none).
	fragmentos = maxi(int(data.get("fragmentos", 0)), 0)
	if data.get("building_levels", null) is Dictionary:
		building_levels = BuildingUpgradesScript.sanitize(data["building_levels"])
	else:
		building_levels = {}
		var best: int = 1
		for h in roster + graveyard:
			if h is Dictionary and h.get("skill_ranks", null) is Dictionary:
				for r in h["skill_ranks"].values():
					best = maxi(best, int(r))
		var mt: Dictionary = BuildingUpgradesScript.track_with_effect("casa_comunal", "rank_cap")
		var lv: int = 0
		while not mt.is_empty() and lv < BuildingUpgradesScript.max_level(mt) and BuildingUpgradesScript.value_at(mt, lv) < best:
			lv += 1
		if lv > 0:
			building_levels = {"casa_comunal": {str(mt["id"]): lv}}


func _sanitize_runtime_hero(e: Dictionary) -> Dictionary:
	var out := e.duplicate(true)
	var t: Dictionary = get_hero_template(str(out.get("hero_id", "")))
	# v13 (owner 2026-11-19): heroes have a sex. Older saves: from the name lists, else the
	# class's base_sex (what its art shows); the class name follows it.
	if str(out.get("sex", "")) != "m" and str(out.get("sex", "")) != "f":
		var nm: String = str(out.get("name", ""))
		out["sex"] = "f" if t.get("names_f", []).has(nm) else ("m" if t.get("names_m", []).has(nm) else str(t.get("base_sex", "m")))
	if not t.is_empty():
		out["class_name"] = class_name_for(t, str(out["sex"]))
	elif not out.has("class_name"):
		out["class_name"] = t.get("name", "")
	out["uid"] = int(out.get("uid", 0))
	out["hp"] = clampi(int(out.get("hp", 1)), 0, int(out.get("hp_max", 1)))
	out["dead"] = bool(out.get("dead", false))
	out["al_borde"] = bool(out.get("al_borde", false))
	out["borde_checks"] = int(out.get("borde_checks", 0))
	# v17 (P3-05d): Taller weapon / armor ranks. Older saves: rank 1 in both.
	var gr: Dictionary = {}
	if out.get("gear_ranks", null) is Dictionary:
		for kind in GearRanksScript.KINDS:
			if out["gear_ranks"].has(kind):
				gr[kind] = clampi(int(out["gear_ranks"][kind]), 1, GearRanksScript.max_rank())
	out["gear_ranks"] = gr
	if not out.has("skill_ids"):
		out["skill_ids"] = []
	# v9: before P3-17 the loadout always followed the class. When a class's skill was replaced
	# (P2-08: Abuela/Tecnólogo/Montador got their own basic attack instead of Machetazo), the
	# rank bought in the old skill moves to the new one in the same slot.
	# v19 (P3-17): heroes learn more skills and choose 4. A loadout of 4 known class skills with
	# the basic attack first is kept; anything else falls back to the class's 4 (as before).
	var class_skills: Array = t.get("skill_ids", [])
	var all_class: Array = SkillLoadoutScript.class_skills(t)
	var raw_known = out.get("skill_known", [])
	var known_ids: Array = []
	for sid in (raw_known if raw_known is Array else []):
		if all_class.has(str(sid)) and not known_ids.has(str(sid)):
			known_ids.append(str(sid))
	for sid in class_skills:
		if not known_ids.has(str(sid)):
			known_ids.append(str(sid))
	var cur_ids: Array = (out["skill_ids"] as Array).map(func(x): return str(x)) if out["skill_ids"] is Array else []
	var unique: Dictionary = {}
	for x in cur_ids:
		unique[x] = true
	var keep_loadout: bool = cur_ids.size() == SkillLoadoutScript.LOADOUT_SIZE and unique.size() == cur_ids.size() \
		and not class_skills.is_empty() and cur_ids[0] == str(class_skills[0]) \
		and cur_ids.all(func(x): return known_ids.has(x))
	out["skill_known"] = known_ids
	if keep_loadout:
		out["skill_ids"] = cur_ids
	elif not class_skills.is_empty():
		var old_ids: Array = out["skill_ids"] if out["skill_ids"] is Array else []
		var old_ranks = out.get("skill_ranks", {})
		if old_ranks is Dictionary:
			var moved: Dictionary = {}
			for k in class_skills.size():
				var nid: String = str(class_skills[k])
				var oid: String = str(old_ids[k]) if k < old_ids.size() else nid
				var keep_id: String = nid if old_ranks.has(nid) else oid
				if old_ranks.has(keep_id):
					moved[nid] = old_ranks[keep_id]
			for sid in old_ranks:
				if known_ids.has(str(sid)) and not moved.has(str(sid)):
					moved[str(sid)] = old_ranks[sid]
			out["skill_ranks"] = moved
		out["skill_ids"] = class_skills.duplicate()
	if not out.has("affliction_id"):
		out["affliction_id"] = ""
	if not out.has("virtud_id"):
		out["virtud_id"] = ""
	if not out.get("equipment") is Dictionary:
		out["equipment"] = {}
	# v6: resolve XP and camp skills (older saves: XP at the floor of their level, class loadout).
	out["resolve_level"] = clampi(int(out.get("resolve_level", 0)), 0, ResolveSystemScript.MAX_LEVEL)
	# v10 (P5-02d): the XP curve got longer. A hero keeps their level: XP is never below the
	# level's threshold, so the next expedition can't take a level away.
	out["resolve_xp"] = maxi(int(out.get("resolve_xp", 0)), ResolveSystemScript.xp_for_level(int(out["resolve_level"])))
	if not out.get("camp_skill_ids") is Array or (out["camp_skill_ids"] as Array).is_empty():
		out["camp_skill_ids"] = t.get("camp_skill_ids", []).duplicate()
	# v13 (P3-13): shared camp skills only (older saves also listed class skills; the
	# template's pair if fewer than 2 are left); known class skills (an older hero knows
	# all 6, so nobody loses one) and the fixed one.
	var shared: Array = CampingSystemScript.shared_skills(out).map(func(sk): return str(sk["id"]))
	out["camp_skill_ids"] = shared if shared.size() >= 2 else t.get("camp_skill_ids", []).duplicate()
	out["camp_known"] = CampingSystemScript.known_ids(out)
	out["camp_fixed"] = CampingSystemScript.fixed_id(out)
	# v8: Casa Comunal skill ranks (older saves: every skill at rank 1). JSON numbers load as
	# floats, so ranks are stored back as ints; ranks for skills the hero lacks are dropped.
	var raw_ranks = out.get("skill_ranks", null)
	var ranks: Dictionary = {}
	if raw_ranks is Dictionary:
		for sid in raw_ranks:
			if (out["skill_known"] as Array).has(str(sid)):
				var r: int = clampi(int(raw_ranks[sid]), 1, SkillRanksScript.max_rank())
				if r > 1:
					ranks[str(sid)] = r
	out["skill_ranks"] = ranks
	out["camp_buffs"] = []
	out["underlevel_stress_pct"] = 0
	# v10: Iglesia / Cantina booking and the side-effect buffs waiting for the next expedition.
	var busy = out.get("busy", null)
	if busy is Dictionary and not HubActivitiesScript.activity(str(busy.get("building", "")), str(busy.get("activity", ""))).is_empty():
		out["busy"] = {"building": str(busy["building"]), "activity": str(busy["activity"]), "cost": int(busy.get("cost", 0)),
			"weeks_left": maxi(int(busy.get("weeks_left", 1)), 1), "resolved": bool(busy.get("resolved", false))}
	else:
		out.erase("busy")
	if not out.get("town_buffs", null) is Array:
		out.erase("town_buffs")
	# v12: quirks [{id, locked}] (unknown ids dropped) and this week's Clínica use.
	var qs: Array = []
	if out.get("quirks", null) is Array:
		for qe in out["quirks"]:
			if qe is Dictionary and not QuirksScript.get_quirk(str(qe.get("id", ""))).is_empty():
				qs.append({"id": str(qe["id"]), "locked": bool(qe.get("locked", false))})
	out["quirks"] = qs
	if not out.get("clinic", null) is Dictionary:
		out.erase("clinic")
	recompute_stats(out)
	var smax: int = maxi(int(out.get("stress_max", 0)), BalanceScript.int_of("stress.colapso"))
	out["stress_max"] = smax
	out["stress"] = clampi(int(out.get("stress", 0)), 0, smax)
	return out


func to_save_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"colones": colones,
		"week": week,
		"roster": roster.duplicate(true),
		"party_uids": party.map(func(h): return int(h["uid"])),
		"recruit_pool": recruit_pool.duplicate(true),
		"feria_stock": feria_stock.duplicate(),
		"taller_stock": taller_stock.duplicate(),
		"next_uid": _next_uid,
		"selected_mission_region_path": selected_mission_region_path,
		"regions_cleared": regions_cleared.duplicate(true),
		"story_flags": story_flags.duplicate(),
		"journal_read": journal_read.duplicate(),
		"hints_seen": hints_seen.duplicate(),
		"selected_difficulty_id": selected_difficulty_id,
		"radiant_mode": radiant_mode,
		"active_event_id": active_event_id,
		"event_seen": event_seen,
		"event_deck": event_deck.duplicate(),
		"events_done_once": events_done_once.duplicate(),
		"event_flags": event_flags.duplicate(),
		"graveyard": graveyard.duplicate(true),
		"stolen_items": stolen_items.duplicate(),
		"inventory": inventory.duplicate(true),
		"week_colones": {"in": week_colones_in, "out": week_colones_out},
		"reliquias": reliquias,
		"fragmentos": fragmentos,
		"building_levels": building_levels.duplicate(true),
	}


# --- Modo Pura Vida + town events (docs/02 §12, data/town_events.json) ---------------

func set_radiant_mode(on: bool) -> void:
	radiant_mode = on
	ResolveSystemScript.radiant = on


func active_event() -> Dictionary:
	return TownEventsScript.get_event(active_event_id)


## P8-06: the live-ops season of this campaign week ({} = none; data/modifiers.json). It
## follows `week` only, so it needs nothing in the save.
func active_modifier() -> Dictionary:
	return ModifiersScript.active(week)


## Called when the party is back (main.gd, after end_of_expedition_week). Ends the old
## event, maybe draws a new one (or `force_id`) and applies its immediate effects.
## `idle` = roster heroes who did not go. Returns the report lines.
func draw_town_event(force_id: String = "") -> PackedStringArray:
	active_event_id = ""
	event_flags = {}
	event_report = PackedStringArray()
	var ctx: Dictionary = {
		"week": week,
		"done_once": events_done_once,
		"graveyard": graveyard.size(),
		"inventory": inventory.size(),
		"quebrantos": roster.filter(func(h): return str(h.get("affliction_id", "")) != "").size(),
		"quebrantos_in_party": party.filter(func(h): return str(h.get("affliction_id", "")) != "").size(),
		"cleared": regions_cleared.keys().filter(func(r): return _region_is_cleared(str(r))),
	}
	var id: String = force_id if force_id != "" else TownEventsScript.draw(event_deck, ctx, randi() % 100)
	if id == "" or TownEventsScript.get_event(id).is_empty():
		event_seen = true
		return PackedStringArray()
	active_event_id = id
	event_seen = false
	var ev: Dictionary = active_event()
	if bool(ev.get("once", false)) and not events_done_once.has(id):
		events_done_once.append(id)
	event_report = _apply_event_now(ev)
	return event_report


func _idle_heroes() -> Array:
	return roster.filter(func(h): return not is_in_party(h) and not h.get("dead", false))


## A random catalog row: of `class_id` when given (a town event naming a class), else of an
## unlocked class (P6-24).
func _random_template(class_id: String = "") -> Dictionary:
	var ids: Array = (_heroes_by_id.keys() if class_id != "" else unlocked_class_ids()).filter(func(k): return class_id == "" or str(_heroes_by_id[k].get("class_id", "")) == class_id)
	return _heroes_by_id[ids[randi() % ids.size()]] if not ids.is_empty() else {}


## Effects that happen the moment the event is drawn. Returns report lines.
func _apply_event_now(ev: Dictionary) -> PackedStringArray:
	var fx: Dictionary = TownEventsScript.effects(ev)
	var out: PackedStringArray = PackedStringArray()
	if fx.has("gift_colones"):
		# P8-06: the season's event_gold_pct.
		var gift: int = int(round(int(fx["gift_colones"]) * ModifiersScript.mult(active_modifier(), "event_gold_pct")))
		colones += gift
		out.append(tr("+%d ₡ para la hacienda.") % gift)
	if fx.has("gift_item"):
		var slot: String = str(fx["gift_item"])
		var pool: Array = _item_order.filter(func(i): return str(get_item(str(i)).get("slot", "")) == slot and not is_cursed(str(i)))
		if not pool.is_empty():
			var pick: String = str(pool[randi() % pool.size()])
			if add_item(pick, 1) > 0:
				out.append(tr("Regalo: %s (en la alforja).") % get_item(pick).get("name", pick))
			else:
				out.append(tr("Regalaban %s, pero no cabía en la alforja.") % get_item(pick).get("name", pick))
	if fx.has("idle_stress"):
		for h in _idle_heroes():
			StressSystemScript.add_stress(h, int(fx["idle_stress"]))
		out.append(tr("Héroes que se quedaron: %+d estrés.") % int(fx["idle_stress"]))
	if bool(fx.get("idle_cure_quebranto", false)):
		for h in _idle_heroes():
			if str(h.get("affliction_id", "")) != "":
				out.append(tr("%s sale de su quebranto.") % h.get("name", "?"))
				h["affliction_id"] = ""
	if bool(fx.get("all_cure_quebranto", false)):
		for h in roster:
			if str(h.get("affliction_id", "")) != "":
				out.append(tr("%s sale de su quebranto.") % h.get("name", "?"))
				h["affliction_id"] = ""
	if fx.has("idle_class_level"):
		for h in _idle_heroes():
			if str(h.get("class_id", "")) == str(fx["idle_class_level"]) and int(h.get("resolve_level", 0)) < ResolveSystemScript.MAX_LEVEL:
				h["resolve_level"] = int(h["resolve_level"]) + 1
				h["resolve_xp"] = maxi(int(h.get("resolve_xp", 0)), ResolveSystemScript.xp_for_level(int(h["resolve_level"])))
				recompute_stats(h)
				out.append(tr("%s sube a Resolución %d.") % [h.get("name", "?"), int(h["resolve_level"])])
	if fx.get("add_recruits", null) is Dictionary:
		var ar: Dictionary = fx["add_recruits"]
		for _k in int(ar.get("count", 1)):
			var t: Dictionary = _random_template(str(ar.get("class", "")))
			if not t.is_empty():
				recruit_pool.append(_instantiate_hero(t))
		out.append(tr("Nuevos candidatos en la terminal."))
	if fx.has("extra_recruits"):
		for _k in int(fx["extra_recruits"]):
			recruit_pool.append(_instantiate_hero(_random_template()))
		out.append(tr("+%d candidatos en la terminal.") % int(fx["extra_recruits"]))
	if fx.get("hire_veteran", null) is Dictionary:
		var hv: Dictionary = fx["hire_veteran"]
		var vet: Dictionary = _instantiate_hero(_random_template())
		# Like DD's experienced recruits: skills already trained as far as their level allows.
		_season_recruit(vet, int(hv.get("level", 6)))
		vet["hire_price"] = int(hv.get("price", 6000))
		recruit_pool.append(vet)
		out.append(tr("%s (%s, Resolución %d) espera en la terminal.") % [vet.get("name", "?"), vet.get("class_name", ""), int(vet["resolve_level"])])
	for _k in int(fx.get("add_roster_free", 0)):
		if roster.size() >= roster_cap():
			out.append(tr("No hay camas libres para el forastero."))
			break
		var fr: Dictionary = _instantiate_hero(_random_template())
		fr["uid"] = _take_uid()
		roster.append(fr)
		out.append(tr("%s (%s) se une a la hacienda.") % [fr.get("name", "?"), fr.get("class_name", "")])
	var steal: int = int(fx.get("steal_items", 0))
	for _k in steal:
		if inventory.is_empty():
			break
		var slot_d: Dictionary = inventory[randi() % inventory.size()]
		var sid: String = str(slot_d["id"])
		remove_item(sid, 1)
		stolen_items.append(sid)
		out.append(tr("Se robaron: %s.") % get_item(sid).get("name", sid))
	return out


## Día de los Difuntos: up to N fallen heroes to choose from (stable while the event lasts).
func resurrect_candidates() -> Array:
	var n: int = int(TownEventsScript.effects(active_event()).get("resurrect", 0))
	if n <= 0 or bool(event_flags.get("resurrected", false)):
		return []
	# Most recent first, one per hero.
	var out: Array = []
	var seen: Dictionary = {}
	for k in range(graveyard.size() - 1, -1, -1):
		var uid: int = int(graveyard[k].get("uid", 0))
		if not seen.has(uid):
			seen[uid] = true
			out.append(graveyard[k])
		if out.size() >= n:
			break
	return out


func resurrect(uid: int) -> String:
	if resurrect_candidates().filter(func(h): return int(h.get("uid", 0)) == uid).is_empty():
		return tr("Ya no se puede.")
	if roster.size() >= roster_cap():
		return tr("No hay camas libres en la hacienda.")
	for k in graveyard.size():
		var h: Dictionary = graveyard[k]
		if int(h.get("uid", 0)) == uid:
			graveyard.remove_at(k)
			h["dead"] = false
			h["al_borde"] = false
			h.erase("convaleciente")
			h["equipment"] = {}
			h["stress"] = 0
			h["affliction_id"] = ""
			recompute_stats(h)
			h["hp"] = int(h["hp_max"])
			roster.append(h)
			event_flags["resurrected"] = true
			return tr("%s vuelve del más allá (Resolución %d, sin equipo).") % [h.get("name", "?"), int(h.get("resolve_level", 0))]
	return tr("No se encontró.")


## Paid offers (Limpia general, Agua de coco). Returns a message.
func event_offer() -> Dictionary:
	var o = TownEventsScript.effects(active_event()).get("offer", null)
	return o if o is Dictionary and not bool(event_flags.get("offer_taken", false)) else {}


func take_event_offer() -> String:
	var o: Dictionary = event_offer()
	if o.is_empty():
		return tr("Esa oferta ya no está.")
	var cost: int = int(o.get("cost", 0))
	if colones < cost:
		return tr("No alcanza: cuesta %d ₡.") % cost
	colones -= cost
	event_flags["offer_taken"] = true
	for h in roster:
		if h.get("dead", false):
			continue
		if o.has("all_stress"):
			StressSystemScript.add_stress(h, int(o["all_stress"]))
		if bool(o.get("all_heal", false)):
			h["hp"] = int(h["hp_max"])
			h["al_borde"] = false
	return "%s (-%d ₡)." % [str(o.get("label", tr("Hecho"))), cost]

