extends Node

## Turn-based combat rules and flow, driven by the expedition screen (P4-09).
## Works directly on GameState.party dictionaries so HP/stress persist after the fight.
## The screen owns the stage units and reacts to the signals below.

const COLOR_MISS := Color(0.85, 0.85, 0.85)
const COLOR_CRIT := Color(1.0, 0.82, 0.3)
const COLOR_MOVE := Color(0.55, 0.75, 0.9)
const COLOR_HEAL := Color(0.45, 1.0, 0.5)
const COLOR_WARN := Color(1.0, 0.72, 0.3)
const BarksScript := preload("res://scripts/domain/barks.gd")
const CombatResolverScript := preload("res://scripts/domain/combat_resolver.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const ItemEffectsScript := preload("res://scripts/domain/item_effects.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const HeroDamageScript := preload("res://scripts/domain/hero_damage.gd")
const LightSystemScript := preload("res://scripts/domain/light_system.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")
const CurseRulesScript := preload("res://scripts/domain/curse_rules.gd")
const HintCardScript := preload("res://scripts/ui/hint_card.gd")
const TelegraphScript := preload("res://scripts/domain/telegraph.gd")
const ArenaScript := preload("res://scripts/domain/arena.gd")
const CombosScript := preload("res://scripts/domain/combos.gd")
const BondsScript := preload("res://scripts/domain/bonds.gd")
const AccountsScript := preload("res://scripts/domain/accounts.gd")

## A hero is waiting for the player's choice.
signal hero_turn_started(hero: Dictionary)
## Short text for the turn indicator ("Turno: …", "Victoria").
signal actor_changed(text: String)
## One combat log line; color is a hex string without # or "".
signal logged(text: String, color: String)
signal enemy_changed
signal combat_over(victory: bool)
## The last blow has fallen; combat_over follows after the pause (P9-13: a defeat is saved right here).
signal combat_decided(victory: bool)
## The party got away (retreat()): the fight is over, nobody won.
signal combat_fled
## P9-11: something a hero may comment on (a trigger of data/barks.json); not in `instant` fights.
signal barked(trigger: String, hero: Dictionary)

## Heroes in formation order (index 0 = position 1), index-aligned with hero_units.
## Positions count only the living; the dead are moved to the back (_collapse_ranks).
var party: Array = []
## Enemy squad (1-4), index-aligned with enemy_units; index 0 = front (position 1).
var enemies: Array = []
## Enemy the player's attacks and enemy-target items hit (click an enemy to change).
var target_enemy: Dictionary = {}
var hero_units: Array = []
var enemy_units: Array = []
## P9-22: the place of this fight (data/arenas.json), {} for most.
var arena: Dictionary = {}
var is_elite: bool = false
var is_boss: bool = false
var is_ambush: bool = false
## Luz tiers (P1-17): the heroes caught the enemies off guard and act first in round 1.
var enemies_surprised: bool = false
## Makes the stage unit for an enemy that joins mid-fight (reinforcements, summons; P2-04).
## Set by the screen / sim: func(enemy: Dictionary) -> unit. Without it nobody can join.
var enemy_spawner: Callable
## No pauses between steps (headless sim, tools/sim_combat.gd). With stub units whose
## play_* calls return at once, every action then resolves synchronously.
var instant: bool = false
## P9-70: draws the effects (scripts/combat/combat_fx.gd), set by the screen; null in sims.
var fx = null
## P9-71: zooms on the big moments (scripts/combat/combat_camera.gd), set by the screen.
var camera = null
## Enemies that changed phase during this action, for the camera (_check_phases).
var _phase_changes: Array = []
## Heroes an enemy crit just hit, for the camera.
var _crit_heroes: Array = []

## P10: the last enemy out of the fight left with its account settled (the victory line says so).
var _left_in_peace: bool = false

## Forced moves from this action's hits ({unit, skill}), applied after the animations.
var _queued_moves: Array = []
var _round: int = 0
var _turn_queue: Array = []
var _turn_index: int = 0
var _busy: bool = false
var _ended: bool = true
var _awaiting_hero: bool = false


func is_running() -> bool:
	return not _ended


## The hero whose turn it is, if the game is waiting for the player; else {}.
func active_hero() -> Dictionary:
	if _awaiting_hero and not _busy and _turn_index < _turn_queue.size():
		return _turn_queue[_turn_index]["actor"]
	return {}


## The chosen target if `skill` can still hit it, else the front-most enemy it can reach
## (target_ranks; hidden/agazapado enemies only when nobody else in reach is left).
## With no skill: any enemy (items, markers, the victory check).
func current_target(skill: Dictionary = {}) -> Dictionary:
	var open: Array = FormationScript.valid_targets(skill, enemies)
	if not target_enemy.is_empty() and open.has(target_enemy):
		return target_enemy
	return open[0] if not open.is_empty() else {}


## Enemies `skill` can hit right now (its target_ranks), front first.
func targets_for(skill: Dictionary) -> Array:
	return FormationScript.valid_targets(skill, enemies)


## Whether `hero` can use `skill` from where they stand (use_ranks), and an enemy-target
## skill has someone in reach (target_ranks).
func skill_usable(hero: Dictionary, skill: Dictionary) -> bool:
	return not CurseRulesScript.blocks_skill(hero, skill) and FormationScript.can_use(skill, hero, party, enemies, hits_enemy(skill))


static func hits_enemy(skill: Dictionary) -> bool:
	return ["enemy", "enemies"].has(str(skill.get("target", "enemy" if str(skill.get("kind", "")) == "attack" else "self")))


## Battlefield position (1-4) of a hero or enemy; 0 if dead.
func position_of(unit: Dictionary) -> int:
	var p: int = FormationScript.position_of(unit, party)
	return p if p > 0 else FormationScript.position_of(unit, enemies)


## Enemies a single-target attack may pick right now.
func targetable_enemies() -> Array:
	return StatusEffectsScript.targetable(enemies)


func set_target(e: Dictionary) -> void:
	if e.get("dead", false) or not targetable_enemies().has(e):
		return
	target_enemy = e
	_refresh_markers()


## `ambush`: enemies act first in round 1 (night ambush, or the party was surprised: pass
## `note` for the opening line). `surprised_enemies`: heroes act first in round 1.
func start(p_party: Array, p_enemies: Array, p_hero_units: Array, p_enemy_units: Array, elite: bool, boss: bool, ambush: bool = false, surprised_enemies: bool = false, note: String = "") -> void:
	party = p_party
	enemies = p_enemies
	target_enemy = {}
	hero_units = p_hero_units
	enemy_units = p_enemy_units
	is_elite = elite
	is_boss = boss
	is_ambush = ambush
	enemies_surprised = surprised_enemies and not ambush
	_round = 0
	_left_in_peace = false
	TelegraphScript.arm(enemies, is_elite, is_boss)
	# P9-22: an ordinary fight may happen in one of the region's special places.
	arena = {} if elite or boss or ambush else ArenaScript.draw(str(GameState.mission_region_data.get("region_id", "")), Dice.randf(), Dice.randf())
	_ended = false
	_busy = false
	for h in party:
		if h is Dictionary:
			h.erase("collapsed_this_fight")
	# P4-04a: a roar for an ambush or a boss; a blade drawn for any other fight.
	_sfx("ambush" if (ambush or boss) else "attack")
	var tier := ""
	if note != "":
		tier = note + " "
	elif ambush:
		tier = tr("¡Emboscada nocturna! ")
	elif boss:
		tier = tr("¡Jefe! ")
	elif elite:
		tier = tr("Enemigo de élite. ")
	var names: PackedStringArray = PackedStringArray()
	for e in enemies:
		names.append(str(e.get("name", "?")))
		GameState.bestiary_note("seen", e)  # P9-60
	_log(tr("%s%s bloquean el paso.") % [tier, ", ".join(names)] if enemies.size() > 1 else tr("%s%s bloquea el paso.") % [tier, names[0]], "dd8866")
	# P6-06: a boss's Veterano / Campeón variant says how it changed.
	for e in enemies:
		if str(e.get("tier_text", "")) != "":
			_log("%s (%s): %s" % [e.get("name", "?"), e.get("tier_label", ""), e["tier_text"]], "dd8844")
	# P6-02: the region's fight-start hazards (cult totems, shifting ground…).
	for hz in GameState.roll_fight_hazards():
		_log("%s: %s" % [hz.get("name", "?"), hz.get("text", "")], "dd8844")
		if hz.get("outcome", null) is Dictionary:
			RecordsScript.blame("hazard", str(hz.get("id", "")))  # P9-40
			_log_all(GameState.apply_event_outcome(hz["outcome"]))
			_resync_hero_units()
		for e in enemies:
			for ap in _applies_list(hz.get("enemy_applies", null)):
				_try_apply(e, ap, false, "  ")
	# Accessories that start every fight with an effect (items.json "start_status").
	for h in party:
		if h is Dictionary and not h.get("dead", false):
			for ss in h.get("start_status", []):
				_try_apply(h, ss, false, "")
	BondsScript.arm(GameState.bonds, party)
	_refresh_markers()
	_collapse_ranks()
	if not arena.is_empty():
		_log("%s: %s %s" % [arena.get("name", "?"), arena.get("text", ""), arena.get("hint", "")], "9fc4e0")
	_curses_at_start()
	_hint("fight_start")
	for e in enemies:
		if AccountsScript.has_account(e):
			GameState.log_ghost("met", e)
	if enemies.any(func(e): return AccountsScript.has_account(e)):
		_hint("account")
	if not arena.is_empty():
		_hint("arena")
	if boss:
		_hint("boss")
		_bark("boss")
	elif enemies.size() > 1:
		_bark("fight_start")  # P4-04d: the lines speak to several
	_start_round()


## P9-51: what cursed trinkets take or change when a fight starts (curse_rules.gd).
func _curses_at_start() -> void:
	for h in party.duplicate():
		if not (h is Dictionary) or h.get("dead", false) or CurseRulesScript.of(h).is_empty():
			continue
		var c: Dictionary = CurseRulesScript.fight_start(h, party)
		_log_all(c["logs"])
		GameState.mission_light = maxi(GameState.mission_light - int(c["light"]), 0)
		GameState.colones = maxi(GameState.colones - int(c["colones"]), 0)
		if bool(c["front"]):
			_reorder_side(party, hero_units, FormationScript.move_to(party, h, FormationScript.position_of(h, party) - 1))


# --- Player actions -------------------------------------------------------------

## `ally` is the hero picked on the stage, used by ally-target skills (default: the actor).
func use_skill(skill: Dictionary, ally: Dictionary = {}) -> void:
	var hero: Dictionary = active_hero()
	if hero.is_empty():
		return
	_busy = true
	_awaiting_hero = false
	var kind := str(skill.get("kind", ""))
	var enemy_before: Array = _enemy_snapshot()
	var party_before: Array = _party_snapshot()
	if kind != "attack" and StressSystemScript.refuses_support(hero):
		# Paranoia (doc 01 §3.3): refuses buffs/heals; the turn is lost.
		_log(tr("%s (paranoia) desconfía y no usa %s.") % [hero.get("name", "?"), skill.get("name", "?")], "cc7744")
		await _after_action(enemy_before, party_before)
		return
	if str(skill.get("id", "")) == BarksScript.signature(str(hero.get("hero_id", ""))):
		_bark("signature", hero)
	_fx("cast", [_unit_for_hero(hero), skill, hero])
	await _unit_for_hero(hero).play_action("attack" if kind == "attack" else "cast")
	# P6-04: a hero who changed position since their last action gets the skill's after_move bonus.
	var moved: bool = bool(hero.get("_moved", false))
	hero["_moved"] = false
	if kind == "attack":
		var foes: Array = targets_for(skill) if str(skill.get("target", "")) == "enemies" else [current_target(skill)]
		_resolve_hero_attack(hero, skill, foes, moved)
		await _self_move(hero, int(skill.get("self_move", 0)))
	else:
		_resolve_support(hero, skill, ally)
	await _after_action(enemy_before, party_before)


## Item use spends the hero's turn. `ally` is the hero to treat (ally-target items).
func use_item(item_id: String, ally: Dictionary) -> void:
	var hero: Dictionary = active_hero()
	if hero.is_empty():
		return
	var item: Dictionary = GameState.get_item(item_id)
	if item.is_empty() or GameState.item_count(item_id) <= 0:
		return
	if not ItemEffectsScript.is_usable(item, true):
		_log(tr("%s no se usa en combate.") % item.get("name", item_id), "aaaaaa")
		return
	_busy = true
	_awaiting_hero = false
	GameState.remove_item(item_id, 1)
	var enemy_before: Array = _enemy_snapshot()
	var party_before: Array = _party_snapshot()
	await _unit_for_hero(hero).play_action("cast")
	_log(tr("%s usa %s.") % [hero.get("name", "?"), item.get("name", item_id)], "")
	match str(item.get("target", "ally")):
		"enemy":
			var tgt: Dictionary = current_target()
			var dmg: int = _elemental(ItemEffectsScript.damage_roll(item), str(item.get("effects", {}).get("element", "")), tgt)
			if dmg > 0 and not tgt.is_empty() and StatusEffectsScript.use_aegis(tgt):
				# Santiguado blocks a thrown item like any other hit.
				_log(tr("¡%s se santiguó: no le hace nada!") % tgt.get("name", "?"), "e6e0c8")
				dmg = 0
			if dmg > 0 and not tgt.is_empty():
				_fx("prime", [_unit_for_enemy(tgt), item.get("effects", {}), {}])
				_apply_damage_to_enemy(tgt, dmg)
				_log(tr("%s recibe %d de daño.") % [tgt.get("name", "?"), dmg], "ddbb55")
			var ap = item.get("effects", {}).get("applies", null)
			if ap is Dictionary and not tgt.is_empty() and not tgt.get("dead", false) and Dice.randf() < float(ap.get("chance", 0.0)):
				var msg: String = StatusEffectsScript.apply(tgt, str(ap.get("status", "")), int(ap.get("turns", 1)), int(ap.get("value", 0)))
				if msg != "":
					_log(msg, "cc9944")
		"party":
			for h in party:
				if h is Dictionary and not h.get("dead", false):
					_log_all(ItemEffectsScript.apply_to_hero(item, h))
		_:
			var target: Dictionary = ally if (not ally.is_empty() and not ally.get("dead", false)) else hero
			_log_all(ItemEffectsScript.apply_to_hero(item, target))
	if item.get("effects", {}).has("heal") and str(item.get("target", "ally")) != "enemy":
		_on_hero_healed(hero)
	var light: int = ItemEffectsScript.light_amount(item)
	if light != 0:
		GameState.mission_light = clampi(GameState.mission_light + light, 0, GameState.light_max())
	await _after_action(enemy_before, party_before)


## Guard: the hero takes half physical damage until their next turn (owner, 2026-11-07).
func guard() -> void:
	var hero: Dictionary = active_hero()
	if hero.is_empty():
		return
	if not CurseRulesScript.can_guard(hero):  # P9-51: the button is off; a stray call waits
		pass_turn()
		return
	_awaiting_hero = false
	hero["guarding"] = true
	_sfx("guard")
	_fx("moment", ["guard", _unit_for_hero(hero)])
	_log(tr("%s se pone en guardia (mitad de daño físico hasta su próximo turno).") % hero.get("name", "?"), "88aacc")
	var u = _unit_for_hero(hero)
	if u != null:
		u.refresh()
	_turn_index += 1
	_process_turn()


## Retreat (P5-04, as in Darkest Dungeon): no way out of a night ambush, nor while a hero
## with a no_retreat curse lives (P9-51).
func can_retreat() -> bool:
	return not is_ambush and not _ended and CurseRulesScript.retreat_blocker(party).is_empty()


## The acting hero calls the retreat. A failed try spends their turn. A good one ends the
## fight for everyone and costs each living hero combat.retreat_stress; the screen then
## takes the party back to the room it came from.
func retreat() -> void:
	var hero: Dictionary = active_hero()
	if hero.is_empty() or not can_retreat():
		return
	_awaiting_hero = false
	if not CombatResolverScript.roll_retreat():
		_log(tr("%s busca por dónde salir, pero les cierran el paso: no hay retirada este turno.") % hero.get("name", "?"), "cc7744")
		_turn_index += 1
		_process_turn()
		return
	_log(tr("¡Retirada! La cuadrilla sale de la pelea como puede."), "ffd27a")
	_sfx("retreat")
	var cost: int = BalanceScript.int_of("combat.retreat_stress")
	for h in party:
		if h is Dictionary and not h.get("dead", false) and cost > 0:
			var before: int = int(h.get("stress", 0))
			_log_all(StressSystemScript.add_stress(h, _stress_after_mods(h, cost)))
			if int(h.get("stress", 0)) > before:
				_log(tr("  %s: estrés +%d") % [h.get("name", "?"), int(h.get("stress", 0)) - before], "aa88cc")
	if _living_heroes() <= 0:
		_finish(false)
		return
	_close_fight()
	actor_changed.emit(tr("Retirada"))
	_bark("retreat")
	combat_fled.emit()


func pass_turn() -> void:
	var hero: Dictionary = active_hero()
	if hero.is_empty():
		return
	_awaiting_hero = false
	_log(tr("%s espera.") % hero.get("name", "?"), "")
	_turn_index += 1
	_process_turn()


## Heroes the acting hero can swap places with ("Moverse": the living neighbours).
func move_options(hero: Dictionary) -> Array:
	if not FormationScript.can_move(hero):
		return []
	return FormationScript.neighbours(hero, party).filter(func(h): return FormationScript.can_move(h))


## "Moverse": the acting hero swaps places with an adjacent hero. Spends the turn.
func move_hero(other: Dictionary) -> void:
	var hero: Dictionary = active_hero()
	if hero.is_empty() or not move_options(hero).has(other):
		return
	_awaiting_hero = false
	_busy = true
	hero["_moved"] = true
	other["_moved"] = true
	_swap_units(party, hero_units, hero, other)
	_log(tr("%s pasa a la posición %d (%s, a la %d).") % [hero.get("name", "?"), FormationScript.position_of(hero, party),
		other.get("name", "?"), FormationScript.position_of(other, party)], "88aacc")
	_refresh_units()
	await _pause(0.25)
	_busy = false
	_turn_index += 1
	if _check_end():
		return
	_process_turn()


# --- Cuentas pendientes (P10, docs/17; rules in accounts.gd) ------------------------

## What the acting hero can do for `enemy`'s account: {action, ok, missing, price} (accounts.gd option).
func account_option(enemy: Dictionary) -> Dictionary:
	return AccountsScript.option(active_hero(), enemy, party, enemies, GameState.account_ctx())


## Whether it leaves without being heard first (the ledger, another of its kind heard).
func account_shortcut(enemy: Dictionary) -> bool:
	return AccountsScript.has_shortcut(enemy, enemies, GameState.account_ctx())


## The ghost the action bar offers to hear or settle: the target if the player just `picked` it, else the
## one this hero is hearing, the target, one that can leave already, or the first. {} with none in reach.
func account_target(picked: Dictionary = {}) -> Dictionary:
	var open: Array = targetable_enemies().filter(func(e): return AccountsScript.has_account(e))
	var hero: Dictionary = active_hero()
	for wanted in [func(e): return is_same(e, picked), func(e): return is_same(AccountsScript.listener(e, party), hero),
			func(e): return is_same(e, target_enemy), func(e): return account_option(e)["action"] == "settle" and account_option(e)["ok"],
			func(_e): return true]:
		for e in open:
			if wanted.call(e):
				return e
	return {}


## The acting hero hears a ghost out: stress, and the turn. From then on they can settle its account on any
## turn of theirs, until something hurts it.
func listen(enemy: Dictionary) -> void:
	var hero: Dictionary = active_hero()
	var o: Dictionary = account_option(enemy)
	if hero.is_empty() or str(o["action"]) != "listen" or not bool(o["ok"]):
		return
	_busy = true
	_awaiting_hero = false
	var enemy_before: Array = _enemy_snapshot()
	var party_before: Array = _party_snapshot()
	await _unit_for_hero(hero).play_action("cast")
	enemy["_listener"] = int(hero.get("uid", -1))
	enemy["_heard"] = true
	GameState.hear_account(enemy)
	_log(tr("%s se acerca a escuchar a %s.") % [hero.get("name", "?"), enemy.get("name", "?")], "9fc4e0")
	_log("  «%s»" % AccountsScript.kind(str(enemy["account"])).get("text", ""), "e6e0c8")
	_log_all(StressSystemScript.add_stress(hero, _stress_after_mods(hero, AccountsScript.listen_stress())))
	_refresh_units()
	enemy_changed.emit()
	await _pause(0.6)
	await _after_action(enemy_before, party_before)


## The acting hero closes the ghost's account: pays, and it leaves the fight in peace (with every other of
## its kind, when the ledger says so).
func settle(enemy: Dictionary) -> void:
	var hero: Dictionary = active_hero()
	var ctx: Dictionary = GameState.account_ctx()
	var o: Dictionary = account_option(enemy)
	if hero.is_empty() or str(o["action"]) != "settle" or not bool(o["ok"]):
		return
	_busy = true
	_awaiting_hero = false
	var party_before: Array = _party_snapshot()
	var cost: Dictionary = AccountsScript.price(enemy, account_shortcut(enemy))
	var gone: Array = AccountsScript.leaving(enemy, enemies, ctx)
	await _unit_for_hero(hero).play_action("cast")
	_log(tr("%s le cierra la cuenta a %s. %s.") % [hero.get("name", "?"), enemy.get("name", "?"), ", ".join(PackedStringArray(o["price"]))], "9fc4e0")
	GameState.colones -= int(cost.get("colones", 0))
	GameState.mission_light = maxi(GameState.mission_light - int(cost.get("light", 0)), 0)
	if int(cost.get("stress", 0)) > 0:
		_log_all(StressSystemScript.add_stress(hero, _stress_after_mods(hero, int(cost["stress"]))))
	for ap in _applies_list(cost.get("applies", null)):
		_try_apply(hero, ap.merged({"sure": true}), false, "  ")
	_log("  «%s»" % AccountsScript.kind(str(enemy["account"])).get("after", ""), "e6e0c8")
	for e in gone:
		e["settled"] = true
		e["dead"] = true
		e["fled"] = true
		e["hp"] = maxi(int(e.get("hp", 0)), 1)
		TelegraphScript.clear(e)
	for e in gone:
		GameState.close_account(e, FormationScript.living(enemies))
	_left_in_peace = true
	for e in gone:
		var u = _unit_for_enemy(e)
		if u != null and u.has_method("play_settled"):
			await u.play_settled()
	_refresh_markers()
	enemy_changed.emit()
	await _after_action(_enemy_snapshot(), party_before)


## Changing equipment mid-fight is allowed for the acting hero but spends the turn.
func spend_turn_on_equipment() -> void:
	var hero: Dictionary = active_hero()
	if hero.is_empty():
		return
	_awaiting_hero = false
	_log(tr("%s se cambia el equipo y pierde el turno.") % hero.get("name", "?"), "aaaaaa")
	var u = _unit_for_hero(hero)
	if u != null:
		u.refresh()
	_turn_index += 1
	_process_turn()


# --- Flow ---------------------------------------------------------------------------

func _after_action(enemy_before: Array, party_before: Array) -> void:
	await _animate_enemy_changes(enemy_before)
	await _animate_party_changes(party_before)
	await _apply_queued_moves()
	_busy = false
	_turn_index += 1
	if _check_end():
		return
	_process_turn()


func round_number() -> int:
	return _round


func _start_round() -> void:
	_round += 1
	if _round > 1:
		# Virtudes Esperanza (calms companions) and Vigor (regains PV) at the top of each round.
		_log_all(StressSystemScript.round_start_effects(party))
	_call_reinforcements()
	_boss_round_start()
	_apply_drag_stress()
	await _arena_round()
	ArenaScript.refresh(arena, [party, enemies])
	_roll_initiative_queue()
	_turn_index = 0
	_process_turn()


## Dragging fights (P5-02b): from combat.drag_round on, every round wears the party down a
## little more, so a party that out-heals the enemy can't sit in a fight forever. A hero
## who breaks or collapses here is handled like any other stress (_process_turn checks the end).
func _apply_drag_stress() -> void:
	var drag: int = StressSystemScript.drag_stress(_round, is_boss)
	if drag <= 0:
		if StressSystemScript.drag_stress(_round + 1, is_boss) > 0:
			_log(tr("La pelea se está alargando: la cuadrilla empieza a desesperarse."), "aa88cc")
		return
	_log(tr("La pelea se alarga y los nervios no dan más."), "aa88cc")
	for k in party.size():
		var h = party[k]
		if not (h is Dictionary) or h.get("dead", false):
			continue
		var before: int = int(h.get("stress", 0))
		_log_all(StressSystemScript.apply_drag(h, _stress_after_mods(h, drag)))
		var up: int = int(h.get("stress", 0)) - before
		if up > 0:
			_log(tr("  %s: estrés +%d") % [h.get("name", "?"), up], "aa88cc")
			if k < hero_units.size():
				hero_units[k].float_text(tr("+%d estrés") % up, hero_units[k].COLOR_STRESS)


## P9-22: the place's own beat (Cañal en llamas, Campanadas…), the same for both sides.
func _arena_round() -> void:
	var rule: Dictionary = ArenaScript.round_rule(arena, _round)
	if rule.is_empty():
		return
	_log("%s: %s" % [arena.get("name", "?"), rule.get("text", "")], "9fc4e0")
	var foes_before: Array = _enemy_snapshot()
	var party_before: Array = _party_snapshot()
	for h in ArenaScript.affected(party, rule):
		if bool(h.get("guarding", false)):
			_log(tr("  %s se cubre y no le pasa nada.") % h.get("name", "?"), "88aacc")
		else:
			_arena_harm(h, true, rule)
	for e in ArenaScript.affected(enemies, rule):
		_arena_harm(e, false, rule)
	await _animate_party_changes(party_before)
	await _animate_enemy_changes(foes_before)


## Damage, stress and status of the place on one fighter. It never drops a hero below 1 PV.
func _arena_harm(unit: Dictionary, is_hero: bool, rule: Dictionary, line: String = "") -> void:
	if line != "":
		_log("  " + line, "9fc4e0")
	var dmg: int = _elemental(ArenaScript.roll_damage(rule), str(rule.get("element", "")), unit)
	if is_hero:
		dmg = mini(dmg, int(unit.get("hp", 0)) - 1)
	if dmg > 0:
		if is_hero:
			_apply_damage_to_hero(unit, dmg, false, false)
		else:
			_apply_damage_to_enemy(unit, dmg)
		_log(tr("  %s: -%d PV") % [unit.get("name", "?"), dmg], "dd8844" if is_hero else "")
	var stress: int = int(rule.get("stress", 0))
	if is_hero and stress > 0:
		_log_all(StressSystemScript.add_stress(unit, _stress_after_mods(unit, stress)))
	if rule.get("applies", null) is Dictionary:
		_try_apply(unit, rule["applies"], false, "  ")


func _roll_initiative_queue() -> void:
	var entries: Array = []
	for h in party:
		if h is Dictionary and not h.get("dead", false):
			var hs: int = int(h.get("speed", 3)) + StatusEffectsScript.stat(h, "speed")
			var ini: int = CombatResolverScript.roll_initiative(hs, int(h.get("resolve_level", 0)))
			entries.append({"kind": "hero", "actor": h, "ini": ini, "spd": hs, "rl": int(h.get("resolve_level", 0)), "tie": Dice.randf()})
	for e in enemies:
		if not e.get("dead", false):
			var es: int = int(e.get("speed", 3)) + StatusEffectsScript.stat(e, "speed")
			var ein: int = CombatResolverScript.roll_initiative(es, 0)
			entries.append({"kind": "enemy", "actor": e, "ini": ein, "spd": es, "rl": 0, "tie": Dice.randf()})
	entries.sort_custom(_sort_initiative)
	if is_ambush and _round == 1:
		# Night ambush (doc 07 §6): the enemies get a surprise round and all act first.
		var foes: Array = entries.filter(func(x): return x["kind"] == "enemy")
		var heroes: Array = entries.filter(func(x): return x["kind"] == "hero")
		entries = foes + heroes
	elif enemies_surprised and _round == 1:
		# Luz tiers: the heroes surprised the enemies and all act first.
		var heroes2: Array = entries.filter(func(x): return x["kind"] == "hero")
		var foes2: Array = entries.filter(func(x): return x["kind"] == "enemy")
		entries = heroes2 + foes2
	# P9-21: the hero an announced attack is aimed at always plays before it lands.
	_turn_queue = TelegraphScript.order_queue(entries)
	_log(tr("— Ronda %d —") % _round, "888888")


func _sort_initiative(a: Dictionary, b: Dictionary) -> bool:
	if int(a["ini"]) != int(b["ini"]):
		return int(a["ini"]) > int(b["ini"])
	if int(a["spd"]) != int(b["spd"]):
		return int(a["spd"]) > int(b["spd"])
	if int(a["rl"]) != int(b["rl"]):
		return int(a["rl"]) > int(b["rl"])
	# Random tie-break rolled once per unit per round (a comparator must be consistent).
	return float(a["tie"]) > float(b["tie"])


func _process_turn() -> void:
	_mourn()
	_refresh_units()
	if _check_end():
		return
	while _turn_index < _turn_queue.size():
		# Between turns (no animation snapshot pending): the fallen go to the back.
		_collapse_ranks()
		ArenaScript.refresh(arena, [party, enemies])
		var step: Dictionary = _turn_queue[_turn_index]
		if step["kind"] == "enemy":
			var foe: Dictionary = step["actor"]
			if not foe.get("dead", false):
				actor_changed.emit(tr("Turno: %s") % foe.get("name", "?"))
				_set_active(foe)
				await _pause(0.35)
				if await _enemy_turn(foe):
					_announce_next(foe)
				_turn_index += 1
				if _check_end():
					return
			else:
				_turn_index += 1
			continue
		var hero: Dictionary = step["actor"]
		if hero.get("dead", false):
			_turn_index += 1
			continue
		_set_active(hero)
		hero["guarding"] = false
		RecordsScript.blame("status", StatusEffectsScript.worst_tick(hero))
		_fx("prime_statuses", [_unit_for_hero(hero)])
		var tk: Dictionary = StatusEffectsScript.tick(hero)
		_log_all(tk["logs"])
		if int(tk["damage"]) > 0 or int(tk["heal"]) > 0 or int(tk["stress"]) > 0:
			var before: Array = _party_snapshot()
			if int(tk["heal"]) > 0:
				_heal(hero, CurseRulesScript.healed(hero, int(tk["heal"])))
			if int(tk["damage"]) > 0:
				_apply_damage_to_hero(hero, int(tk["damage"]), false, false)
			if int(tk["stress"]) > 0 and not hero.get("dead", false):
				_log_all(StressSystemScript.add_stress(hero, _stress_after_mods(hero, int(tk["stress"]))))
			await _animate_party_changes(before)
			if _check_end():
				return
		if hero.get("dead", false) or bool(tk["skip"]):
			_refresh_units()
			await _pause(0.5)
			_turn_index += 1
			continue
		if StressSystemScript.hero_turn_blocked(hero):
			_log(tr("%s no actúa (cobardía).") % hero.get("name", "?"), "cc7744")
			await _pause(0.6)
			_turn_index += 1
			if _check_end():
				return
			continue
		actor_changed.emit(tr("Turno: %s") % str(hero.get("name", "?")))
		_awaiting_hero = true
		_hint("hero_turn")
		if str(hero.get("affliction_id", "")) != "":
			_bark("quebrado", hero)
		hero_turn_started.emit(hero)
		return
	_start_round()


## Beat between steps so the player can follow the fight; skipped when `instant`. Shorter
## with a faster "Velocidad de combate" (P7-01, Settings).
func _pause(seconds: float) -> void:
	if instant:
		return
	await get_tree().create_timer(seconds / Settings.combat_speed()).timeout


func _check_end() -> bool:
	if _ended:
		return true
	_dispel_lone_illusions()
	_objective_fallen()
	if current_target().is_empty():
		_finish(true)
		return true
	if _living_heroes() <= 0:
		_finish(false)
		return true
	return false


func _finish(victory: bool) -> void:
	_close_fight()
	combat_decided.emit(victory)
	actor_changed.emit(tr("Victoria") if victory else tr("Derrota"))
	_sfx("victory" if victory else "defeat")
	if victory:
		_bark("victory")
		if FormationScript.living(enemies).is_empty() and _left_in_peace:
			_log(tr("Se acabó la pelea: el último se fue en paz."), "66aa66")
		else:
			_log(tr("Victoria. Cae el último enemigo."), "66aa66")
		GameState.count_killed_ghosts(enemies)
	else:
		_log(tr("Derrota. La hacienda guarda silencio."), "e06050")
	await _pause(1.0)
	combat_over.emit(victory)


## The fight is over (won, lost or left): per-fight state goes away.
func _close_fight() -> void:
	_ended = true
	_awaiting_hero = false
	RecordsScript.blame()
	for h in party:
		if h is Dictionary:
			h["guarding"] = false
			h.erase("collapsed_this_fight")
			StatusEffectsScript.clear(h)
			# Camp buffs last a number of fights (P3-07).
			CampingSystemScript.tick_fight(h)
	BondsScript.disarm(party)
	for e in enemies:
		StatusEffectsScript.clear(e)
		TelegraphScript.clear(e)
		CombosScript.clear(e)
		AccountsScript.hurt(e)
	ArenaScript.refresh({}, [party, enemies])
	arena = {}
	for u in hero_units:
		u.set_active(false)
		u.refresh()


# --- Rules (unchanged from the slice) ---------------------------------------------

func _first_skill_of_kind(hero: Dictionary, kind: String) -> Dictionary:
	for sid in hero.get("skill_ids", []):
		var sk: Dictionary = GameState.hero_skill(hero, str(sid))
		if sk.get("kind", "") == kind:
			return sk
	return {}


## Heal and/or stress relief on self, the chosen ally, or the whole party (skill "target").
func _resolve_support(hero: Dictionary, skill: Dictionary, ally: Dictionary) -> void:
	var targets: Array = []
	match str(skill.get("target", "self")):
		"party":
			for h in party:
				if h is Dictionary and not h.get("dead", false):
					targets.append(h)
		"ally":
			targets.append(ally if (not ally.is_empty() and not ally.get("dead", false)) else hero)
		_:
			targets.append(hero)
	var who: PackedStringArray = PackedStringArray()
	for t in targets:
		who.append(str(t.get("name", "?")))
	_log(tr("%s usa %s → %s") % [hero.get("name", "?"), skill.get("name", "?"), ", ".join(who)], "88bb88")
	for t in targets:
		_fx("support", [_unit_for_hero(t), skill])
		if skill.has("heal_min"):
			var amt: int = CurseRulesScript.healed(t, Dice.randi_range(int(skill["heal_min"]), int(skill.get("heal_max", skill["heal_min"]))))
			if _heal(t, amt):
				_log(tr("  %s +%d PV") % [t.get("name", "?"), amt], "88bb88")
		for ap in _applies_list(skill.get("applies", null)):
			_try_apply(t, ap, false, "  ")
		if bool(skill.get("guard_ally", false)) and not is_same(t, hero):
			# Al cuido: the user takes single-target attacks aimed at the ally.
			for other in party:
				if other is Dictionary and StatusEffectsScript.has(other, "cuidado") and StatusEffectsScript.guardian_of(other, party) == hero:
					StatusEffectsScript.remove(other, "cuidado")
			StatusEffectsScript.remove(hero, "cuidando")
			var turns: int = int(skill.get("guard_turns", 2))
			StatusEffectsScript.apply(t, "cuidado", turns, 0, {"by_uid": int(hero.get("uid", -1))})
			StatusEffectsScript.apply(hero, "cuidando", turns, 0)
			_log(tr("  %s cuida a %s (recibe sus golpes).") % [hero.get("name", "?"), t.get("name", "?")], "88aacc")
		var rel: int = int(skill.get("stress_relief", skill.get("self_stress_relief", 0)))
		if rel > 0:
			_log_all(StressSystemScript.add_stress(t, -rel))
			_log(tr("  %s estrés -%d") % [t.get("name", "?"), rel], "88bb88")
		for st in skill.get("cure", []):
			if StatusEffectsScript.has(t, str(st)):
				StatusEffectsScript.remove(t, str(st))
				_log(tr("  %s ya no está %s") % [t.get("name", "?"), StatusEffectsScript.display_name(str(st)).to_lower()], "88bb88")
		if bool(skill.get("cure_all", false)):
			var gone: PackedStringArray = StatusEffectsScript.remove_all_negative(t)
			if not gone.is_empty():
				_log(tr("  %s queda limpio: %s") % [t.get("name", "?"), ", ".join(gone)], "88bb88")
		if bool(skill.get("grant_guard", false)) and CurseRulesScript.can_guard(t):
			t["guarding"] = true
			_log(tr("  %s queda en guardia") % t.get("name", "?"), "88aacc")
		# P6-04: Pulido de Reliquia — a Chiva worth part of the target's accessory bonuses.
		if int(skill.get("trinket_boost_pct", 0)) > 0:
			var tm: Dictionary = trinket_boost_mods(t, int(skill["trinket_boost_pct"]))
			if tm.is_empty():
				_log(tr("  %s no lleva accesorios que pulir.") % t.get("name", "?"), "999999")
			else:
				StatusEffectsScript.apply(t, "chiva", int(skill.get("turns", 2)), 0, {"mods": tm})
				_log(tr("  %s: accesorios pulidos (%s)") % [t.get("name", "?"), CampingSystemScript.mods_text(tm)], "88bb88")
		# P6-04: a buff that lasts a few fights (trap disarm, loot, scouting…), like a camp buff.
		if skill.get("expedition_buff", null) is Dictionary:
			add_expedition_buff(t, skill)
	for ap in _applies_list(skill.get("self_applies", null)):
		_try_apply(hero, ap, false, "  ")
	if skill.has("heal_min"):
		_on_hero_healed(hero)


## `foes`: the chosen target, or every enemy in reach for a `target: "enemies"` skill (P6-04).
## Hiding, Ira ciega, Bravata, self effects and the skill's stress cost happen once; each
## enemy gets its own hit roll (`_strike`). `moved`: the hero changed position since their
## last action (after_move bonus).
func _resolve_hero_attack(hero: Dictionary, skill: Dictionary, foes: Array, moved: bool = false) -> void:
	foes = foes.filter(func(e): return e is Dictionary and not e.is_empty())
	if foes.is_empty():
		return
	# Attacking gives away a hidden hero.
	if StatusEffectsScript.remove(hero, "agazapado"):
		_log(tr("%s sale de su escondite.") % hero.get("name", "?"), "999999")
	var ff: Dictionary = StressSystemScript.ira_ciega_friendly_fire_target(hero, party)
	if not ff.is_empty():
		var fdmg: int = StressSystemScript.friendly_fire_damage()
		RecordsScript.blame("ally", str(hero.get("hero_id", "")))
		_apply_damage_to_hero(ff, fdmg)
		_log(tr("%s (ira ciega) hiere a %s por %d") % [hero.get("name", "?"), ff.get("name", "?"), fdmg], "cc7744")
		_log_all(StressSystemScript.add_stress(hero, BalanceScript.int_of("afflictions.ira_ciega_self_stress")))
		return
	var light_cost: int = StressSystemScript.bravata_light_cost(hero)
	if light_cost > 0:
		GameState.mission_light = maxi(GameState.mission_light - light_cost, 0)
		_log(tr("%s (bravata) agita la candela para lucirse: Luz -%d.") % [hero.get("name", "?"), light_cost], "cc7744")
	for ap in _applies_list(skill.get("self_applies", null)):
		_try_apply(hero, ap, false, "")
	var am: Dictionary = skill.get("after_move", {}) if moved and skill.get("after_move", null) is Dictionary else {}
	if not am.is_empty():
		_log(tr("  %s viene en movimiento: %s.") % [hero.get("name", "?"), skill.get("name", "?")], "88aacc")
	var hit_any: bool = false
	for enemy in foes:
		if _strike(hero, skill, enemy, am):
			hit_any = true
	# The stress cost is paid on a hit (as before P6-04), once per use.
	var cost: int = int(skill.get("self_stress", 0))
	if cost > 0 and hit_any:
		_log_all(StressSystemScript.add_stress(hero, cost))
		_log(tr("  %s: estrés +%d (costo)") % [hero.get("name", "?"), cost], "aa88cc")


## One hit of a hero attack on one enemy. `am`: the after_move bonus in force ({} if none).
## Returns whether it hit.
func _strike(hero: Dictionary, skill: Dictionary, enemy: Dictionary, am: Dictionary) -> bool:
	var sk_acc: int = int(skill.get("skill_accuracy", 0)) + int(am.get("accuracy", 0))
	# Luz tiers (owner 2026-11-12): heroes aim worse in the dark.
	var acc: int = int(hero.get("accuracy", 5)) + StatusEffectsScript.stat(hero, "accuracy") + LightSystemScript.val(GameState.mission_light, "hero_accuracy")
	var dod: int = int(enemy.get("dodge", 5)) + StatusEffectsScript.stat(enemy, "dodge")
	var p: float = CombatResolverScript.hit_chance(acc, sk_acc, dod)
	if Dice.randf() > p:
		_log(tr("%s falla %s.") % [hero.get("name", "?"), skill.get("name", "")], "")
		var mu = _unit_for_enemy(enemy)
		if mu != null:
			mu.float_text(tr("Falla"), COLOR_MISS)
			_fx("moment", ["miss", mu])
		_sfx("miss")
		_log_all(StressSystemScript.add_stress(hero, BalanceScript.int_of("combat.miss_stress")))
		_enemy_riposte(enemy, hero)
		return false
	# P9-20: a companion left an opening this skill makes the most of.
	var combo: Dictionary = CombosScript.ready(hero, skill, enemy)
	var raw: int = CombatResolverScript.roll_damage(skill) + int(hero.get("dmg_bonus", 0))
	var crit: bool = CombatResolverScript.roll_crit(int(hero.get("crit", 5)) + StatusEffectsScript.stat(hero, "crit") + int(skill.get("skill_crit", 0)) + int(am.get("crit", 0)) + CombosScript.effect(combo, "crit"), 0)
	var dmg: int = CombatResolverScript.resolve_attack_damage(maxi(raw, 1), crit)
	dmg = _scaled_damage(dmg, hero, enemy, skill)
	if int(am.get("dmg_pct", 0)) != 0:
		dmg = maxi(int(round(dmg * (1.0 + int(am["dmg_pct"]) / 100.0))), 1)
	dmg = CombosScript.boosted(dmg, combo)
	# A skill's own element (P3-17, e.g. Agua Bendita del Tubo) beats the weapon's.
	dmg = _elemental(dmg, str(skill.get("element", hero.get("element", ""))), enemy)
	var eprot: int = int(enemy.get("prot", 0)) + StatusEffectsScript.stat(enemy, "prot")
	# P6-04: armor pierce ignores part of the protection.
	eprot = pierced_prot(eprot, int(skill.get("pierce_pct", 0)))
	var was_marked: bool = StatusEffectsScript.has(enemy, "fichado")
	if eprot > 0:
		dmg = CombatResolverScript.final_damage(dmg, 0, eprot)
	_fx("prime", [_unit_for_enemy(enemy), skill, hero])
	if crit:
		enemy["_crit_hit"] = true
	if StatusEffectsScript.use_aegis(enemy):
		_log(tr("¡%s se santiguó: el golpe no le hace nada!") % enemy.get("name", "?"), "e6e0c8")
		dmg = 0
	else:
		_apply_damage_to_enemy(enemy, dmg)
	if crit:
		StatusEffectsScript.apply(hero, "encarrerado", BalanceScript.int_of("combat.encarrerado_turns"), 0)
	_combo_payoff(hero, enemy, combo, crit)
	if not enemy.get("dead", false):
		# The skill's statuses, then the weapon's (items.json "on_hit").
		for ap in _applies_list(skill.get("applies", null)) + Array(hero.get("on_hit", [])):
			var st: String = str(ap.get("status", ""))
			var had: bool = StatusEffectsScript.has(enemy, st)
			if _try_apply(enemy, ap, crit, ""):
				CombosScript.note_opening(enemy, st, int(hero.get("uid", -1)), not had)
				if CombosScript.waiting(enemy, st, party):
					_hint("combo")
		_queue_move(enemy, skill)
	_enemy_riposte(enemy, hero)
	# P6-03: striking a mirror image unsettles the hero (illusion punish).
	if bool(enemy.get("illusion", false)) and int(enemy.get("illusion_stress", 0)) > 0:
		_log(tr("  ¡Era un reflejo! %s se asusta.") % hero.get("name", "?"), "aa88cc")
		_log_all(StressSystemScript.add_stress(hero, int(enemy["illusion_stress"])))
	if crit:
		_log(tr("%s — %s a %s ¡CRÍTICO! %d") % [hero.get("name", "?"), skill.get("name", "?"), enemy.get("name", "?"), dmg], "ddbb55")
		_bark("crit_dealt", hero)
		_crit_relief()
	else:
		_log("%s — %s a %s: %d" % [hero.get("name", "?"), skill.get("name", "?"), enemy.get("name", "?"), dmg], "")
	if bool(enemy.get("dead", false)):
		_on_kill(hero, skill, was_marked)
	return true


## A combo's name in the log and its extra effects (P9-20, data/combos.json); its damage and
## crit are already in the hit.
func _combo_payoff(hero: Dictionary, enemy: Dictionary, combo: Dictionary, crit: bool) -> void:
	if combo.is_empty():
		return
	CombosScript.spend(enemy, combo)
	_log(tr("¡Combo! %s: %s.") % [combo.get("name", "?"), CombosScript.effect_text(combo)], "e8c65a")
	var u = _unit_for_enemy(enemy)
	if u != null:
		u.float_text(tr("¡Combo! %s") % combo.get("name", "?"), COLOR_CRIT)
	var ap = combo.get("effect", {}).get("applies", null)
	if ap is Dictionary and not enemy.get("dead", false):
		_try_apply(enemy, ap, crit, "  ")
	var hurt: Dictionary = CombosScript.worst_hurt(party)
	var heal: int = Dice.randi_range(CombosScript.effect(combo, "heal_min"), CombosScript.effect(combo, "heal_max"))
	if heal > 0 and not hurt.is_empty():
		if _heal(hurt, heal):
			_log(tr("  %s +%d PV") % [hurt.get("name", "?"), heal], "88bb88")
			_on_hero_healed(hero)
	var relief: int = CombosScript.effect(combo, "party_relief")
	if relief > 0:
		for h in FormationScript.living(party):
			if int(h.get("stress", 0)) > 0:
				_log_all(StressSystemScript.add_stress(h, -relief))


## Chiva mods for Pulido de Reliquia: `pct`% of the combat bonuses on the hero's accessories
## (accuracy, crit, dodge, speed, prot), each rounded, zeros left out.
static func trinket_boost_mods(hero: Dictionary, pct: int) -> Dictionary:
	var sums: Dictionary = {}
	var eq = hero.get("equipment", {})
	if eq is Dictionary:
		for slot in ["accessory1", "accessory2"]:
			var item: Dictionary = GameState.get_item(str(eq.get(slot, "")))
			var bonus = item.get("bonus", {})
			if bonus is Dictionary:
				for k in ["accuracy", "crit", "dodge", "speed", "prot"]:
					sums[k] = int(sums.get(k, 0)) + int(bonus.get(k, 0))
	var out: Dictionary = {}
	for k in sums:
		var v: int = int(round(int(sums[k]) * pct / 100.0))  # structural: percent
		if v > 0:
			out[k] = v
	return out


## expedition_buff (P6-04): a camp-style buff for `fights` fights; the same name replaces.
static func add_expedition_buff(hero: Dictionary, skill: Dictionary) -> void:
	var eb: Dictionary = skill["expedition_buff"]
	var name: String = str(eb.get("name", skill.get("name", "")))
	if hero.get("camp_buffs", null) is Array:
		hero["camp_buffs"] = (hero["camp_buffs"] as Array).filter(func(b): return not (b is Dictionary and str(b.get("name", "")) == name))
	CampingSystemScript.add_buff(hero, str(skill.get("id", "")), name, eb.get("mods", {}), int(eb.get("fights", 1)), str(skill.get("name", "")))


## Protection left after a skill's armor pierce (P6-04 pierce_pct, e.g. Espuela Corta).
static func pierced_prot(prot: int, pierce_pct: int) -> int:
	if pierce_pct <= 0 or prot <= 0:
		return prot
	return maxi(int(round(prot * (1.0 - clampi(pierce_pct, 0, 100) / 100.0))), 0)  # structural: percent


## on_kill (P6-04, e.g. Aguas Tranquilas): the attacker heals / calms when this attack kills;
## `marked_only` asks that the enemy was Fichado.
func _on_kill(hero: Dictionary, skill: Dictionary, was_marked: bool) -> void:
	var ok = skill.get("on_kill", null)
	if not (ok is Dictionary) or (bool(ok.get("marked_only", false)) and not was_marked):
		return
	if hero.get("dead", false):
		return
	if ok.has("heal_min"):
		var amt: int = CurseRulesScript.healed(hero, Dice.randi_range(int(ok["heal_min"]), int(ok.get("heal_max", ok["heal_min"]))))
		if _heal(hero, amt):
			_log(tr("  %s se repone: +%d PV") % [hero.get("name", "?"), amt], "88bb88")
	var rel: int = int(ok.get("stress_relief", 0))
	if rel > 0:
		_log_all(StressSystemScript.add_stress(hero, -rel))
		_log(tr("  %s estrés -%d") % [hero.get("name", "?"), rel], "88bb88")


## self_move (P6-04: Derrape lunges forward, Patinazo steps back): the attacker moves `delta`
## positions after the attack (negative = toward the front). Amarrado holds them; Empujones
## does not, the move is their own.
func _self_move(hero: Dictionary, delta: int) -> void:
	if delta == 0 or not FormationScript.is_alive(hero):
		return
	var alive: int = FormationScript.living(party).size()
	var before: int = FormationScript.position_of(hero, party)
	var to: int = clampi(before + delta, 1, alive)
	if to == before:
		return
	if StatusEffectsScript.has(hero, "amarrado"):
		_log(tr("  %s está amarrado: no se mueve.") % hero.get("name", "?"), "999999")
		return
	var order: Array = FormationScript.move_to(party, hero, to)
	_mark_moved(party, order)
	_reorder_side(party, hero_units, order)
	_log(tr("  %s %s a la posición %d.") % [hero.get("name", "?"), tr("avanza") if to < before else tr("retrocede"), to], "88aacc")
	var u = _unit_for_hero(hero)
	if u != null:
		u.float_text(tr("¡Avanza!") if to < before else tr("¡Atrás!"), COLOR_MOVE)
	_refresh_units()
	_refresh_markers()
	await _pause(0.25)


## Flag (`_moved`) every living unit whose position changes from `side`'s order to
## `new_order`: the after_move bonus of their next attack (P6-04).
func _mark_moved(side: Array, new_order: Array) -> void:
	for k in side.size():
		var u = side[k]
		if u is Dictionary and FormationScript.is_alive(u) and not is_same(new_order[k], u):
			u["_moved"] = true


func _apply_damage_to_enemy(enemy: Dictionary, dmg: int) -> void:
	enemy["hp"] = int(enemy["hp"]) - dmg
	if dmg > 0 and AccountsScript.hurt(enemy) and int(enemy["hp"]) > 0:
		_log(tr("Hirieron a %s: deja de hablar.") % enemy.get("name", "?"), "cc7744")
	if int(enemy["hp"]) <= 0 and not bool(enemy.get("dead", false)):
		enemy["hp"] = 0
		enemy["dead"] = true
		GameState.bestiary_note("killed", enemy)
		# A thief that dies drops what it stole (Duende del sótano, P2-04).
		var stolen: int = int(enemy.get("stolen", 0))
		if stolen > 0:
			GameState.colones += stolen
			enemy["stolen"] = 0
			_log(tr("%s suelta los %d colones que se había robado.") % [enemy.get("name", "?"), stolen], "ddbb55")
		_left_in_peace = false
		if GameState.take_ledger(str(enemy.get("id", ""))):
			_log(tr("A %s se le cae la libreta. Con ella se le cierra la cuenta a cualquier peón.") % enemy.get("name", "?"), "ddbb55")
		_council_react(enemy)
	elif int(enemy["hp"]) <= 0:
		enemy["hp"] = 0
	if not bool(enemy.get("dead", false)):
		_check_phases(enemy)


## P6-42 (Los Tres Notarios): when a council member dies, every living member of the same
## council heals heal_pct % of its PV and applies its council self_applies.
func _council_react(fallen: Dictionary) -> void:
	var cid: String = str((fallen.get("council", {}) as Dictionary).get("id", "")) if fallen.get("council", null) is Dictionary else ""
	if cid == "" or bool(fallen.get("illusion", false)):
		return
	for e in FormationScript.living(enemies):
		var co = e.get("council", null)
		if not co is Dictionary or str(co.get("id", "")) != cid or bool(e.get("illusion", false)):
			continue
		_log(str(co.get("text", "")), "dd8844")
		var heal: int = int(round(int(e.get("hp_max", 1)) * float(co.get("heal_pct", 0)) / 100.0))
		if heal > 0:
			e["hp"] = mini(int(e.get("hp_max", 1)), int(e.get("hp", 0)) + heal)
			var u = _unit_for_enemy(e)
			if u != null:
				u.float_text("+%d" % heal, COLOR_HEAL)
		for ap in _applies_list(co.get("self_applies", null)):
			_try_apply(e, ap, false, "  ")
	_refresh_units()


# --- Phases and mirror images (P6-03, doc 05 §2-3) ------------------------------------

## Each phase triggers once, the first time the enemy's PV fall to `at_hp_pct` % or less:
## a log line, statuses on itself, extra protection, and mirror images.
func _check_phases(enemy: Dictionary) -> void:
	var phases = enemy.get("phases", null)
	if not phases is Array or bool(enemy.get("illusion", false)):
		return
	var done: Array = enemy.get("_phases_done", [])
	var pct: float = 100.0 * int(enemy.get("hp", 0)) / maxf(1.0, float(enemy.get("hp_max", 1)))
	for k in phases.size():
		var ph: Dictionary = phases[k]
		if done.has(k) or pct > float(ph.get("at_hp_pct", 0)):
			continue
		done.append(k)
		GameState.bestiary_note("phase", enemy, k)
		enemy["_phases_done"] = done
		_phase_changes.append(enemy)
		if str(ph.get("text", "")) != "":
			_log(str(ph["text"]), "dd8844")
		for ap in _applies_list(ph.get("self_applies", null)):
			_try_apply(enemy, ap, false, "  ")
		if int(ph.get("prot", 0)) != 0:
			# P6-13a: a negative `prot` takes armor off (El Herrero's plates crack when he overheats).
			var before: int = int(enemy.get("prot", 0))
			enemy["prot"] = maxi(0, before + int(ph["prot"]))
			if int(ph["prot"]) > 0:
				_log(tr("  %s se endurece: +%d%% protección.") % [enemy.get("name", "?"), int(ph["prot"])], "dd8844")
			else:
				_log(tr("  %s pierde %d%% de protección.") % [enemy.get("name", "?"), before - int(enemy["prot"])], "dd8844")
		if ph.get("clones", null) is Dictionary:
			_spawn_clones(enemy, ph["clones"])
		# P6-42: phases that change the arena (El Corazón del Portón): Luz, stress, a shuffled
		# party, and more enemies at once.
		var arena: Dictionary = {}
		for key in ["light", "stress_party", "shuffle_party"]:
			if ph.has(key):
				arena[key] = ph[key]
		if not arena.is_empty():
			_log_all(GameState.apply_event_outcome(arena))
			if arena.has("shuffle_party"):
				_resync_hero_units()
				_refresh_markers()
		for sid in ph.get("spawn", []):
			var ne: Dictionary = spawn_enemy(str(sid))
			if not ne.is_empty():
				_log(tr("  Llega %s.") % ne.get("name", "?"), "dd8866")


## Mirror images of `enemy`: its basic attack only, `hp_pct` % of its PV; no drops, no phases; a hero who
## hits one takes `stress_on_hit` stress (illusion punish). They vanish once no real enemy is left.
func _spawn_clones(enemy: Dictionary, spec: Dictionary) -> void:
	for _k in int(spec.get("count", 1)):
		if not enemy_spawner.is_valid() or FormationScript.slots_used(enemies) + FormationScript.size_of(enemy) > 4:
			break
		var c: Dictionary = enemy.duplicate(true)
		for key in ["phases", "_phases_done", "summon", "cycle", "reinforce", "flee_after", "statuses", "grudge_uid", "grudge_stacks", "council", "ends_fight", "telegraph", "_prepared", "_announces", "_openings", "account", "person", "interest", "_listener", "_heard"]:
			c.erase(key)
		# An image only copies the basic attack: the real one keeps its special tricks.
		c["skills"] = (c.get("skills", []) as Array).filter(func(sk): return bool(sk.get("basic", false)))
		c["illusion"] = true
		c["illusion_stress"] = int(spec.get("stress_on_hit", 0))
		c["hp_max"] = maxi(1, int(round(int(enemy.get("hp_max", 1)) * float(spec.get("hp_pct", 20)) / 100.0)))
		c["hp"] = c["hp_max"]
		c["name"] = tr("%s (reflejo)") % str(enemy.get("name", "?")).split(" (")[0]
		c["uid"] = -1 - enemies.size()
		_add_enemy(c)
		_log(tr("  Aparece %s.") % c["name"], "aa88cc")


## P6-42: an `ends_fight` enemy (El Corazón del Portón) is the fight's objective: once it dies,
## the rest of its side gives up and the fight is won.
func _objective_fallen() -> void:
	var fallen: Array = enemies.filter(func(e): return bool(e.get("ends_fight", false)) and bool(e.get("dead", false)) and not bool(e.get("fled", false)))
	if fallen.is_empty():
		return
	var rest: Array = FormationScript.living(enemies)
	if rest.is_empty():
		return
	for e in rest:
		e["dead"] = true
		e["fled"] = true
		e["hp"] = maxi(int(e.get("hp", 0)), 1)
	_log(tr("Sin %s, los demás se deshacen en ceniza.") % _lower_article(str(fallen[0].get("name", "?"))), "dd8866")
	_refresh_units()


## "El Herrero" -> "el Herrero" in the middle of a sentence (P7-05b: the article list is in the
## catalog, I18n.mid_sentence).
static func _lower_article(name: String) -> String:
	return I18n.mid_sentence(name)


## Mirror images with no real enemy left fade away (the fight is won).
func _dispel_lone_illusions() -> void:
	var alive: Array = FormationScript.living(enemies)
	if alive.is_empty() or alive.any(func(e): return not bool(e.get("illusion", false))):
		return
	for e in alive:
		e["dead"] = true
		e["hp"] = 0
	_log(tr("Los reflejos se deshacen en la niebla."), "aa88cc")
	_refresh_units()


## Elemental multiplier from the target's "elements" (enemies) or "resist" (heroes).
func _elemental(dmg: int, element: String, target: Dictionary) -> int:
	if element == "" or dmg <= 0:
		return dmg
	var table = target.get("elements", target.get("resist", {}))
	var mult: float = float(table.get(element, 1.0)) if table is Dictionary else 1.0
	var elname: String = str(I18n.t(str(GameState.ELEMENT_NAMES.get(element, element))))
	if mult == 0.0:
		_log(tr("  %s es inmune a %s.") % [target.get("name", "?"), elname], "999999")
	elif mult > 1.0:
		_log(tr("  ¡%s es débil a %s!") % [target.get("name", "?"), elname], "ffcc55")
	elif mult < 1.0:
		_log(tr("  %s resiste %s.") % [target.get("name", "?"), elname], "999999")
	return int(round(dmg * mult * ArenaScript.element_mult(arena, element)))


## Basic attack or a special, chosen by "weight" (data/enemies.json), among the skills
## usable from the enemy's position with a hero in reach. {} when none is.
## `next`: the roll for its following turn (P9-21); a boss or elite's announced skill only
## comes from that one.
func _pick_enemy_skill(enemy: Dictionary, next: bool = false) -> Dictionary:
	var all: Array = enemy.get("skills", [])
	var rnd: int = _round + (1 if next else 0)
	if not next and TelegraphScript.reserved_id(enemy) != "":
		all = all.filter(func(s): return str(s.get("id", "")) != TelegraphScript.reserved_id(enemy))
	if all.is_empty():
		all = [{"name": tr("Zarpazo"), "type": "physical", "damage": [4, 9], "target": "single", "stress": 5}]
	# El Mayordomo (P2-05): some skills come on a beat ("cycle": every N rounds).
	var cyc = enemy.get("cycle", null)
	if cyc is Dictionary and rnd > 0 and rnd % maxi(int(cyc.get("every", 1)), 1) == 0:
		for s in all:
			if str(s.get("id", "")) == str(cyc.get("skill", "")) and FormationScript.can_use(s, enemy, enemies, party, str(s.get("target", "single")) != "party"):
				return s
	var list: Array = all.filter(func(s):
		if str(s.get("target", "")) == "allies":
			return FormationScript.can_use(s, enemy, enemies, party, false) and not _ally_targets(enemy, s).is_empty()
		return FormationScript.can_use(s, enemy, enemies, party, str(s.get("target", "single")) != "party"))
	if list.is_empty():
		return {}
	var total: float = 0.0
	for s in list:
		total += float(s.get("weight", 20))
	var roll: float = Dice.randf() * total
	for s in list:
		roll -= float(s.get("weight", 20))
		if roll <= 0.0:
			return s
	return list[0]


## Nothing in reach: the enemy steps one position toward its preferred ones (its "ranks").
func _enemy_reposition(enemy: Dictionary) -> void:
	var other: Dictionary = FormationScript.step_toward(enemy, enemies, enemy.get("ranks", []))
	if not FormationScript.can_move(enemy) or (not other.is_empty() and not FormationScript.can_move(other)):
		other = {}
	if other.is_empty():
		_log(tr("%s no alcanza a nadie y espera.") % enemy.get("name", "?"), "999999")
		return
	_swap_units(enemies, enemy_units, enemy, other)
	_log(tr("%s no alcanza a nadie y se reacomoda (posición %d).") % [enemy.get("name", "?"), FormationScript.position_of(enemy, enemies)], "999999")
	_refresh_units()
	await _pause(0.3)


## An enemy goes for the neighbour the party is bringing home (P9-10d): they don't dodge or fight back.
func _attack_guest(enemy: Dictionary, skill: Dictionary, magical: bool) -> void:
	StatusEffectsScript.remove(enemy, "agazapado")
	var eu = _unit_for_enemy(enemy)
	if eu != null:
		await eu.play_action("cast" if magical else "attack")
	var span: Array = skill.get("damage", [4, 9])
	var dmg: int = int(round(Dice.randi_range(int(span[0]), int(span[1])) * float(enemy.get("dmg_mult", 1.0)) * (1.0 + LightSystemScript.val(GameState.mission_light, "enemy_dmg_pct") / 100.0)))
	var res: Dictionary = GameState.hit_guest(dmg)
	_log(tr("%s usa %s contra %s: -%d PV.") % [enemy.get("name", "?"), skill.get("name", "?"), GameState.guest_name(), int(res["dmg"])], "cc6655")
	if eu != null:
		eu.float_text(tr("¡A %s!") % GameState.guest_name(), COLOR_CRIT)
	_log_all(res["lines"])
	_refresh_units()
	await _pause(0.4)


## True when it acted (a stunned or dead enemy announces nothing afterwards).
func _enemy_turn(enemy: Dictionary) -> bool:
	# Ailments tick first; a stunned enemy loses its turn.
	_fx("prime_statuses", [_unit_for_enemy(enemy)])
	var tk: Dictionary = StatusEffectsScript.tick(enemy)
	_log_all(tk["logs"])
	if int(tk["heal"]) > 0:
		enemy["hp"] = mini(int(enemy["hp"]) + int(tk["heal"]), int(enemy.get("hp_max", enemy["hp"])))
		var hu = _unit_for_enemy(enemy)
		if hu != null:
			hu.play_heal(int(tk["heal"]), 0)
	if int(tk["damage"]) > 0:
		var before: Array = _enemy_snapshot()
		_apply_damage_to_enemy(enemy, int(tk["damage"]))
		await _animate_enemy_changes(before)
	var prep: Dictionary = TelegraphScript.prepared(enemy)
	TelegraphScript.clear(enemy)
	if enemy.get("dead", false) or bool(tk["skip"]):
		if not prep.is_empty() and not enemy.get("dead", false):
			_log(tr("  %s pierde el hilo: no hay %s.") % [enemy.get("name", "?"), prep["skill"].get("name", "?")], "88bb88")
		return false
	var living: Array = []
	for h in party:
		if h is Dictionary and not h.get("dead", false):
			living.append(h)
	if living.is_empty():
		return false
	var skill: Dictionary = _pick_enemy_skill(enemy) if prep.is_empty() else prep["skill"]
	if skill.is_empty():
		await _enemy_reposition(enemy)
		return true
	if str(skill.get("target", "")) == "allies":
		await _enemy_support(enemy, skill)
		return true
	var magical: bool = str(skill.get("type", "physical")) == "magical"
	var single: bool = str(skill.get("target", "single")) != "party"
	var targets: Array = living
	if single:
		var pick: Dictionary = {}
		if not prep.is_empty():
			# P9-21: the announced hit is aimed at one hero; if they left its reach, it misses.
			var aim: Dictionary = TelegraphScript.resolve_target(prep, party)
			if bool(aim["whiff"]):
				await _announced_whiff(enemy, prep)
				return true
			pick = aim["hero"]
		if pick.is_empty():
			pick = _pick_single_target(enemy, skill)
		if pick.is_empty():
			await _enemy_reposition(enemy)
			return true
		# Al cuido: the guardian steps in front of single-target attacks.
		var guard: Dictionary = StatusEffectsScript.guardian_of(pick, party)
		if not guard.is_empty():
			_log(tr("%s se interpone y recibe el golpe dirigido a %s.") % [guard.get("name", "?"), pick.get("name", "?")], "88aacc")
			pick = guard
		else:
			# Virtud Abnegación: a companion may step in on their own.
			var hero_shield: Dictionary = StressSystemScript.find_protector(pick, party)
			if not hero_shield.is_empty():
				_log(tr("%s (abnegación) se interpone por %s.") % [hero_shield.get("name", "?"), pick.get("name", "?")], "88bb88")
				pick = hero_shield
		# P9-10d: a neighbour in the party's care draws some of these; a hero en guardia covers them.
		# An announced attack keeps the target it showed (P9-21).
		if prep.is_empty() and int(Array(skill.get("damage", [4, 9])).back()) > 0 and GameState.guest_draws_attack():
			var guarding: Array = _guarding_in_reach(skill)
			if guarding.is_empty():
				await _attack_guest(enemy, skill, magical)
				return true
			pick = guarding[0]
			_log(tr("%s cubre a %s.") % [pick.get("name", "?"), GameState.guest_name()], "88bb88")
		targets = [pick]
	# Attacking gives away a hidden enemy (unless this skill is the one that hides it).
	var hides: bool = false
	for ap in _applies_list(skill.get("self_applies", null)):
		hides = hides or str(ap.get("status", "")) == "agazapado"
	if not hides and StatusEffectsScript.remove(enemy, "agazapado"):
		_log(tr("%s sale de las sombras.") % enemy.get("name", "?"), "999999")
	var party_before: Array = _party_snapshot()
	var eu = _unit_for_enemy(enemy)
	if eu != null:
		_fx("cast", [eu, skill, enemy])
		await eu.play_action("cast" if magical else "attack")
	RecordsScript.blame("enemy", str(enemy.get("id", "")), str(skill.get("id", "")))
	GameState.bestiary_note("skill", enemy, skill.get("id", ""))
	_log(tr("%s usa %s%s.") % [enemy.get("name", "?"), skill.get("name", "?"), tr(" (mágico)") if magical else ""], "cc6655")
	var dmg_range: Array = skill.get("damage", [4, 9])
	var physical: bool = not magical and not bool(skill.get("ignores_guard", false))
	for t in targets:
		var acc: int = int(enemy.get("accuracy", 8)) + StatusEffectsScript.stat(enemy, "accuracy")
		var dod: int = int(t.get("dodge", 5)) + StatusEffectsScript.stat(t, "dodge")
		var p: float = CombatResolverScript.hit_chance(acc, int(skill.get("accuracy", 0)), dod)
		if Dice.randf() > p:
			_log(tr("  %s esquiva.") % t.get("name", "?"), "")
			var du = _unit_for_hero(t)
			if du != null:
				du.float_text(tr("Esquiva"), COLOR_MISS)
				_fx("moment", ["miss", du])
			_sfx("miss")
			if single:
				await _hero_riposte(t, enemy)
			continue
		var dmg: int = Dice.randi_range(int(dmg_range[0]), int(dmg_range[1]))
		# Luz tiers (P1-17): the dark makes enemies hit harder and crit more (read live).
		var lux: int = GameState.mission_light
		var crit: bool = CombatResolverScript.roll_crit(int(enemy.get("crit", BalanceScript.int_of("combat.enemy_base_crit"))) + StatusEffectsScript.stat(enemy, "crit") + LightSystemScript.val(lux, "enemy_crit"))
		dmg = CombatResolverScript.resolve_attack_damage(dmg, crit)
		# Expedition difficulty (data/progression.json enemy_dmg) and the Luz tier.
		dmg = int(round(dmg * float(enemy.get("dmg_mult", 1.0)) * (1.0 + LightSystemScript.val(lux, "enemy_dmg_pct") / 100.0)))
		dmg = _scaled_damage(dmg, enemy, t, skill)
		if not prep.is_empty():
			dmg = int(round(dmg * (1.0 + TelegraphScript.power_pct(enemy) / 100.0)))
			if not physical and bool(t.get("guarding", false)):
				dmg = TelegraphScript.guarded(dmg)  # seen coming: Guard works even against magic
		dmg = _elemental(dmg, str(skill.get("element", "")), t)
		if crit:
			_log(tr("  ¡CRÍTICO de %s!") % enemy.get("name", "?"), "ddbb55")
			_bark("crit_taken", t)
			var cu = _unit_for_hero(t)
			if cu != null:
				cu.float_text(tr("¡Crítico!"), COLOR_CRIT)
		if dmg > 0:
			_fx("prime", [_unit_for_hero(t), skill, enemy, crit])
			_log(tr("  %s recibe %d.") % [t.get("name", "?"), dmg], "cc6655")
			_apply_damage_to_hero(t, dmg, physical)
			if crit:
				_crit_heroes.append(t)
		# Murciélago de bodega (P2-04): every hit drains the Luz.
		var hit_light: int = int(enemy.get("on_hit_light", 0))
		if hit_light != 0:
			GameState.mission_light = clampi(GameState.mission_light + hit_light, 0, GameState.light_max())
			_log(tr("  Las alas apagan un poco la luz (%d).") % GameState.mission_light, "aa8866")
		# Doc 01 §2.3 stress shock: an enemy crit shakes the hero it hits.
		# The skill's own stress grows with the expedition difficulty (progression.json enemy_stress).
		var base_stress: int = int(round(int(skill.get("stress", 0)) * float(enemy.get("stress_mult", 1.0)))) + (BalanceScript.int_of("crits.enemy_crit_stress") if crit else 0)
		var stress: int = int(round(base_stress * (1.0 - int(t.get("stress_resist", 0)) / 100.0)))
		stress = _stress_after_mods(t, stress)
		if not prep.is_empty() and bool(t.get("guarding", false)):
			stress = TelegraphScript.guarded(stress)
		if stress > 0 and not t.get("dead", false):
			_log_all(StressSystemScript.add_stress(t, stress))
			_log(tr("  %s: estrés +%d") % [t.get("name", "?"), stress], "aa88cc")
		if dmg > 0:
			_log_all(StressSystemScript.spread_despair(t, party))
		if not t.get("dead", false):
			for ap in _applies_list(skill.get("applies", null)):
				_try_apply(t, ap, false, "  ")
			if single:
				_queue_move(t, skill)
		if single:
			await _hero_riposte(t, enemy)
	for ap in _applies_list(skill.get("self_applies", null)):
		_try_apply(enemy, ap, false, "")
	var light: int = int(skill.get("light", 0))
	if light != 0:
		GameState.mission_light = clampi(GameState.mission_light + light, 0, GameState.light_max())
		_log(tr("La luz baja a %d.") % GameState.mission_light, "aa8866")
	var steal: int = int(skill.get("steal_colones", 0))
	if steal > 0:
		var taken: int = mini(steal, GameState.colones)
		GameState.colones -= taken
		enemy["stolen"] = int(enemy.get("stolen", 0)) + taken
		_log(tr("Se llevó %d colones.") % taken, "aa8866")
	await _animate_party_changes(party_before)
	await _apply_queued_moves()
	return true


func _guarding_in_reach(skill: Dictionary) -> Array:
	return FormationScript.at_positions(party, FormationScript.target_ranks(skill)).filter(
		func(h): return bool(h.get("guarding", false)) and not StatusEffectsScript.has(h, "agazapado"))


## The hero a single-target enemy skill goes for, among those in its reach.
func _pick_single_target(enemy: Dictionary, skill: Dictionary) -> Dictionary:
	# Only heroes in the skill's reach (target_ranks); Fichado preferred, Agazapado avoided.
	var reach: Array = FormationScript.at_positions(party, FormationScript.target_ranks(skill))
	var pick: Dictionary = StatusEffectsScript.pick_target(reach)
	# Rencor (P2-04): goes for the healer it holds a grudge against, if in reach and not hidden.
	var held: Array = reach.filter(func(h): return int(h.get("uid", -1)) == int(enemy.get("grudge_uid", -2)) and not StatusEffectsScript.has(h, "agazapado"))
	if int(enemy.get("grudge_stacks", 0)) > 0 and not held.is_empty():
		pick = held[0]
	# Anti-guard (Mayordomo's Golpe al escudo, P2-05): goes for a hero who is guarding.
	var guarding: Array = _guarding_in_reach(skill)
	if int(skill.get("vs_guard_pct", 0)) > 0 and not guarding.is_empty():
		pick = guarding[Dice.randi() % guarding.size()]
	return pick


## End of a boss's or elite's turn: it rolls its next skill, and if that is the big one it
## shows it now (P9-21).
func _announce_next(enemy: Dictionary) -> void:
	var rid: String = TelegraphScript.reserved_id(enemy)
	if rid == "" or enemy.get("dead", false) or _living_heroes() <= 0:
		return
	var skill: Dictionary = _pick_enemy_skill(enemy, true)
	if str(skill.get("id", "")) != rid:
		return
	TelegraphScript.prepare(enemy, skill, {} if str(skill.get("target", "single")) == "party" else _pick_single_target(enemy, skill))
	_log("%s: %s" % [enemy.get("name", "?"), str(enemy["telegraph"].get("text", ""))], "ffb050")
	_log(tr("¡%s prepara %s! %s") % [enemy.get("name", "?"), skill.get("name", "?"), TelegraphScript.lines(enemy)[0]], "ffb050")
	_sfx("debuff")
	var u = _unit_for_enemy(enemy)
	if u != null:
		u.refresh()
		u.float_text(tr("¡Prepara algo!"), COLOR_WARN)
	_hint("announce")


## An announced attack whose target stepped out of its reach (or hid).
func _announced_whiff(enemy: Dictionary, prep: Dictionary) -> void:
	var eu = _unit_for_enemy(enemy)
	if eu != null:
		await eu.play_action("cast" if str(prep["skill"].get("type", "")) == "magical" else "attack")
	_log(tr("%s suelta %s, pero %s ya no está ahí.") % [enemy.get("name", "?"), prep["skill"].get("name", "?"), prep.get("target_name", "?")], "88bb88")
	if eu != null:
		eu.float_text(tr("Falla"), COLOR_MISS)
	_sfx("miss")


## `physical`: protection and Guard apply. `direct`: a hit from an attack (Santiguado can
## block it); bleed/blight ticks pass direct = false.
func _apply_damage_to_hero(hero: Dictionary, dmg: int, physical: bool = true, direct: bool = true) -> void:
	if hero.get("dead", false):
		return
	if direct and StatusEffectsScript.use_aegis(hero):
		_log(tr("¡%s estaba santiguado: el golpe no le hace nada!") % hero.get("name", "?"), "e6e0c8")
		return
	var prot: int = clampi(int(hero.get("prot", 0)) + StatusEffectsScript.stat(hero, "prot"), 0, CombatResolverScript.prot_cap())
	if physical and prot > 0:
		dmg = CombatResolverScript.final_damage(dmg, 0, prot)
	if physical and bool(hero.get("guarding", false)):
		dmg = maxi(int(ceil(dmg * BalanceScript.num("combat.guard_mult"))), 1)
		_log(tr("%s bloquea con su guardia: daño reducido a %d.") % [hero.get("name", "?"), dmg], "88aacc")
	# PV, Al Borde and the Golpe de gracia roll: the rule shared with traps and curios.
	for line in HeroDamageScript.take(hero, dmg):
		_log(line, "e06050" if hero.get("dead", false) else "dd8844")


## Heal a hero; coming back from Al Borde leaves them Convaleciente for the expedition.
## False when nothing was healed (Embargado blocks every heal, P2-04).
func _heal(hero: Dictionary, amount: int) -> bool:
	if hero.get("dead", false) or amount <= 0:
		return false
	if StatusEffectsScript.has(hero, "embargado"):
		_log(tr("  %s está embargado: no se cura.") % hero.get("name", "?"), "c0a060")
		return false
	hero["hp"] = mini(int(hero["hp"]) + amount, int(hero["hp_max"]))
	if int(hero["hp"]) > 0 and bool(hero.get("al_borde", false)):
		hero["al_borde"] = false
		hero["convaleciente"] = true
		_log(tr("%s sale de Al Borde, pero queda convaleciente.") % hero.get("name", "?"), "c09090")
	return true


## Damage after buffs/debuffs (dmg_pct) and the mark bonus (skill "vs_marked_pct").
func _scaled_damage(dmg: int, attacker: Dictionary, target: Dictionary, skill: Dictionary) -> int:
	var pct: int = StatusEffectsScript.stat(attacker, "dmg_pct")
	if StatusEffectsScript.has(target, "fichado"):
		pct += int(skill.get("vs_marked_pct", 0))
	# P6-04: Domador-style skills hit large (size 2) enemies harder.
	if int(target.get("size", 1)) > 1:  # structural: size 2 = large
		pct += int(skill.get("vs_large_pct", 0))
	# P6-03: some hero skills hit one enemy family harder (e.g. the Sabanero against bestias).
	var vf = skill.get("vs_family", null)
	if vf is Dictionary:
		pct += int(vf.get(str(target.get("family", "")), 0))
	# Stress-to-damage (P6-12, doc 05 §1.5): +N% per 50 stress the target carries (fear feeds it).
	if int(skill.get("vs_stress_pct", 0)) > 0:
		pct += int(skill["vs_stress_pct"]) * int(int(target.get("stress", 0)) / 50)  # structural: per 50 stress
	# Anti-guard (P2-05): extra damage against a hero who is guarding.
	if bool(target.get("guarding", false)):
		pct += int(skill.get("vs_guard_pct", 0))
	# Rencor (P2-04): extra damage against the hero it holds a grudge against.
	if attacker.get("grudge", null) is Dictionary and int(attacker.get("grudge_stacks", 0)) > 0 \
			and int(target.get("uid", -1)) == int(attacker.get("grudge_uid", -2)):
		pct += int(attacker.get("grudge_stacks", 0)) * int(attacker["grudge"].get("dmg_pct", 0))
	return maxi(int(round(dmg * (1.0 + pct / 100.0))), 1) if dmg > 0 else dmg


## A hero's crit calms the whole party a little (doc 01 §2.3 stress shock, DD-style).
func _crit_relief() -> void:
	for h in party:
		if h is Dictionary and not h.get("dead", false) and int(h.get("stress", 0)) > 0:
			_log_all(StressSystemScript.add_stress(h, -BalanceScript.int_of("crits.party_relief")))
	_log(tr("  El crítico anima a la cuadrilla: estrés -%d a todos.") % BalanceScript.int_of("crits.party_relief"), "88bb88")


func _stress_after_mods(hero: Dictionary, stress: int) -> int:
	if stress <= 0:
		return stress
	# Buffs/debuffs plus the Luz tier (the dark frays nerves, P1-17).
	var pct: int = StatusEffectsScript.stat(hero, "stress_pct") + LightSystemScript.val(GameState.mission_light, "stress_pct")
	return int(round(stress * (1.0 + pct / 100.0)))


## "applies" may be one entry or a list: {status, chance, turns, value, mods}.
func _applies_list(v) -> Array:
	if v is Dictionary:
		return [v]
	if v is Array:
		return v
	return []


## Whether it took.
func _try_apply(unit: Dictionary, ap: Dictionary, crit: bool, indent: String) -> bool:
	if unit.get("dead", false) or Dice.randf() >= float(ap.get("chance", 1.0)):
		return false
	var opts: Dictionary = {"crit": crit}
	if ap.has("mods"):
		opts["mods"] = ap["mods"]
	if bool(ap.get("sure", false)):
		opts["ignore_resist"] = true  # a price is paid in full (P10)
	var msg: String = StatusEffectsScript.apply(unit, str(ap.get("status", "")), int(ap.get("turns", 0)), int(ap.get("value", 0)), opts)
	if msg != "":
		var sid: String = str(ap.get("status", ""))
		_fx("status", [_unit_for_hero(unit) if _unit_for_hero(unit) != null else _unit_for_enemy(unit), sid])
		_sfx("stun" if sid == "aturdido" else ("debuff" if StatusEffectsScript.is_negative(sid) else "buff"))
		_log(indent + msg, "cc9944" if StatusEffectsScript.is_negative(sid) else "88bbdd")
	# A resisted or immune status comes back with the opposite tone.
	return msg != "" and (ResultTone.of(msg) < 0) == StatusEffectsScript.is_negative(str(ap.get("status", "")))


## Respondón (riposte) on an enemy: it hits back the hero that attacked it.
func _enemy_riposte(enemy: Dictionary, hero: Dictionary) -> void:
	var marked_riposte: bool = bool(enemy.get("riposte_when_marked", false)) and StatusEffectsScript.has(enemy, "fichado")
	if enemy.get("dead", false) or hero.get("dead", false) or not (StatusEffectsScript.has(enemy, "respondon") or marked_riposte):
		return
	var basic: Dictionary = {}
	for s in enemy.get("skills", []):
		if bool(s.get("basic", false)):
			basic = s
	var dr: Array = basic.get("damage", [3, 6])
	var dmg: int = _scaled_damage(Dice.randi_range(int(dr[0]), int(dr[1])), enemy, hero, basic)
	RecordsScript.blame("enemy", str(enemy.get("id", "")), str(basic.get("id", "")))
	_log(tr("%s responde el golpe: %d a %s.") % [enemy.get("name", "?"), dmg, hero.get("name", "?")], "cc6655")
	_apply_damage_to_hero(hero, dmg, true)


## Respondón on a hero: hits back the enemy that attacked them, with their first attack skill.
func _hero_riposte(hero: Dictionary, enemy: Dictionary) -> void:
	if hero.get("dead", false) or enemy.get("dead", false) or not StatusEffectsScript.has(hero, "respondon"):
		return
	var sk: Dictionary = _first_skill_of_kind(hero, "attack")
	if sk.is_empty():
		return
	var before: Array = _enemy_snapshot()
	var dmg: int = _scaled_damage(CombatResolverScript.roll_damage(sk) + int(hero.get("dmg_bonus", 0)), hero, enemy, sk)
	dmg = _elemental(dmg, str(hero.get("element", "")), enemy)
	if StatusEffectsScript.use_aegis(enemy):
		dmg = 0
	_apply_damage_to_enemy(enemy, dmg)
	_log(tr("%s responde el golpe: %d a %s.") % [hero.get("name", "?"), dmg, enemy.get("name", "?")], "ddbb55")
	await _animate_enemy_changes(before)


func _living_heroes() -> int:
	var n := 0
	for h in party:
		if h is Dictionary and not h.get("dead", false):
			n += 1
	return n


# --- Enemy gimmicks (P2-04, doc 05 §2.6) ------------------------------------------------

## Living allies (not the user) in the skill's ally_ranks that don't already have its buff.
func _ally_targets(enemy: Dictionary, skill: Dictionary) -> Array:
	var buffs: Array = _applies_list(skill.get("applies", null)).map(func(a): return str(a.get("status", "")))
	return FormationScript.at_positions(enemies, skill.get("ally_ranks", [1, 2, 3, 4])).filter(func(e):
		return not is_same(e, enemy) and not buffs.any(func(b): return StatusEffectsScript.has(e, b)))


## A buff for allies (Monaguillo's Bendición torcida): no damage, no hero targeted.
func _enemy_support(enemy: Dictionary, skill: Dictionary) -> void:
	var targets: Array = _ally_targets(enemy, skill)
	var eu = _unit_for_enemy(enemy)
	if eu != null:
		_fx("cast", [eu, skill, enemy])
		await eu.play_action("cast")
	GameState.bestiary_note("skill", enemy, skill.get("id", ""))
	_log(tr("%s usa %s → %s.") % [enemy.get("name", "?"), skill.get("name", "?"), ", ".join(targets.map(func(e): return str(e.get("name", "?"))))], "cc6655")
	for e in targets:
		_fx("support", [_unit_for_enemy(e), skill])
		for ap in _applies_list(skill.get("applies", null)):
			_try_apply(e, ap, false, "  ")
	_refresh_units()


## Rencor (Peón penado): every heal makes it hold a grudge against the healer.
func _on_hero_healed(healer: Dictionary) -> void:
	for e in enemies:
		if e.get("dead", false) or not e.get("grudge", null) is Dictionary:
			continue
		if int(e.get("grudge_uid", -2)) != int(healer.get("uid", -1)):
			e["grudge_uid"] = int(healer.get("uid", -1))
			e["grudge_stacks"] = 0
		e["grudge_stacks"] = mini(int(e.get("grudge_stacks", 0)) + 1, int(e["grudge"].get("max", 1)))
		_log(tr("%s le guarda rencor a %s por curar (+%d%% de daño contra él).") % [e.get("name", "?"), healer.get("name", "?"),
			int(e["grudge_stacks"]) * int(e["grudge"].get("dmg_pct", 0))], "cc7744")


## Vigía del Portón: still standing when the round after `after_round` starts, it calls help
## (once), if the enemy side has room.
func _call_reinforcements() -> void:
	for e in enemies.duplicate():
		var rf = e.get("reinforce", null)
		if e.get("dead", false) or not rf is Dictionary or bool(e.get("reinforced", false)) or _round <= int(rf.get("after_round", 0)):
			continue
		e["reinforced"] = true
		var ids: Array = rf.get("ids", [])
		var came: PackedStringArray = PackedStringArray()
		for _k in int(rf.get("count", 1)):
			if ids.is_empty():
				break
			var ne: Dictionary = spawn_enemy(str(ids[Dice.randi() % ids.size()]))
			if not ne.is_empty():
				came.append(str(ne.get("name", "?")))
		if came.is_empty():
			_log(tr("%s pita, pero no cabe nadie más.") % e.get("name", "?"), "999999")
		else:
			_log(tr("¡%s pitó: llegan refuerzos! %s.") % [e.get("name", "?"), ", ".join(came)], "dd8866")


## Round start for bosses and mini-bosses (P2-05): the Mayordomo rings for servants
## ("summon": {id, every, max_alive, max_total}); a roaming mini-boss runs off if not killed fast ("flee_after").
func _boss_round_start() -> void:
	for e in enemies.duplicate():
		if e.get("dead", false):
			continue
		var fl: int = int(e.get("flee_after", 0))
		if fl > 0 and _round > fl:
			e["dead"] = true
			e["fled"] = true
			e["hp"] = maxi(int(e["hp"]), 1)
			_log(tr("¡%s se escapa! Ya no lo van a alcanzar.") % e.get("name", "?"), "dd8866")
			var fu = _unit_for_enemy(e)
			if fu != null:
				fu.float_text(tr("¡Se escapó!"), COLOR_MISS)
			continue
		var sm = e.get("summon", null)
		if not sm is Dictionary or _round <= 1 or (_round - 1) % maxi(int(sm.get("every", 1)), 1) != 0:
			continue
		# A cap per fight, or a party that keeps killing servants never reaches him.
		if int(e.get("summoned", 0)) >= int(sm.get("max_total", 1)):
			continue
		var sid: String = str(sm.get("id", ""))
		var alive: int = enemies.filter(func(x): return not x.get("dead", false) and str(x.get("id", "")) == sid).size()
		if alive >= int(sm.get("max_alive", 1)):
			continue
		var ne: Dictionary = spawn_enemy(sid)
		if not ne.is_empty():
			e["summoned"] = int(e.get("summoned", 0)) + 1
			_log(tr("%s %s: llega %s.") % [e.get("name", "?"), str(sm.get("text", tr("llama refuerzos"))), ne.get("name", "?")], "dd8866")
	_collapse_ranks()


## Adds an enemy mid-fight at the back of the living ones (P2-04: reinforcements; P2-05 will
## use it for the Mayordomo's summons). {} if the side is full or nobody can make its unit.
func spawn_enemy(enemy_id: String) -> Dictionary:
	if not enemy_spawner.is_valid() or FormationScript.slots_used(enemies) + GameState.enemy_size(enemy_id) > 4:
		return {}
	var e: Dictionary = GameState.make_enemy(enemy_id, FormationScript.living(enemies).size() + 1)
	if e.is_empty():
		return {}
	var same: int = enemies.filter(func(x): return str(x.get("id", "")) == enemy_id).size()
	if same > 0:
		e["name"] = "%s %s" % [e.get("name", "?"), "ABCDEFGH"[mini(same, 7)]]
	return _add_enemy(e)


## Puts a new enemy on the stage (summons, reinforcements, mirror images).
func _add_enemy(e: Dictionary) -> Dictionary:
	var u = enemy_spawner.call(e)
	if u == null:
		return {}
	enemies.append(e)
	enemy_units.append(u)
	GameState.bestiary_note("seen", e)
	_collapse_ranks()
	_sync_rows()
	_refresh_units()
	enemy_changed.emit()
	return e


# --- Formation on the stage ---------------------------------------------------------

## Swap two units of one side in the data array, the unit array and the stage row.
func _swap_units(side: Array, units: Array, a: Dictionary, b: Dictionary) -> void:
	var ia: int = -1
	var ib: int = -1
	for k in side.size():
		if is_same(side[k], a):
			ia = k
		elif is_same(side[k], b):
			ib = k
	if ia < 0 or ib < 0:
		return
	side[ia] = b
	side[ib] = a
	if ia < units.size() and ib < units.size():
		var tmp = units[ia]
		units[ia] = units[ib]
		units[ib] = tmp
	_sync_rows()


## Push / pull / shuffle (P1-03b): remember the hit; it is applied after the animations.
func _queue_move(unit: Dictionary, skill: Dictionary) -> void:
	if int(skill.get("move_target", 0)) != 0 or bool(skill.get("shuffle_target", false)):
		_queued_moves.append({"unit": unit, "skill": skill})


func _apply_queued_moves() -> void:
	var moves: Array = _queued_moves
	_queued_moves = []
	for m in moves:
		await _force_move(m["unit"], m["skill"])


## Moves a unit that was hit: move_target N positions (negative = front) or shuffle_target
## (random position). Amarrado units don't move; "movimiento" (Empujones) resists.
func _force_move(unit: Dictionary, skill: Dictionary) -> void:
	if not FormationScript.is_alive(unit):
		return
	var is_hero: bool = party.any(func(h): return is_same(h, unit))
	var side: Array = party if is_hero else enemies
	var units: Array = hero_units if is_hero else enemy_units
	var who: String = str(unit.get("name", "?"))
	var u = _unit_for_hero(unit) if is_hero else _unit_for_enemy(unit)
	var alive: int = FormationScript.living(side).size()
	var before: int = FormationScript.position_of(unit, side)
	var shuffle: bool = bool(skill.get("shuffle_target", false))
	var delta: int = int(skill.get("move_target", 0))
	var target_pos: int = before + delta
	if shuffle:
		if alive <= 1:
			return
		var spots: Array = range(1, alive + 1).filter(func(p): return p != before)
		target_pos = int(spots[Dice.randi() % spots.size()])
	target_pos = clampi(target_pos, 1, alive)
	if target_pos == before:
		return
	if StatusEffectsScript.has(unit, "amarrado"):
		_log(tr("  %s está amarrado: no se mueve.") % who, "999999")
		return
	var r: int = StatusEffectsScript.resist_chance(unit, "movimiento")
	if r > 0 and Dice.randi() % 100 < r:
		_log(tr("  %s aguanta el empujón y no se mueve.") % who, "999999")
		if u != null:
			u.float_text(tr("Aguanta"), COLOR_MISS)
		return
	var order: Array = FormationScript.move_to(side, unit, target_pos)
	_mark_moved(side, order)
	_reorder_side(side, units, order)
	var word: String = tr("¡Revuelto!") if shuffle else (tr("¡Jalado!") if target_pos < before else tr("¡Empujado!"))
	_log(tr("  %s pasa a la posición %d (%s).") % [who, target_pos, word.trim_prefix("¡").trim_suffix("!").to_lower()], "88aacc")
	if u != null:
		u.float_text(word, COLOR_MOVE)
	if arena.get("on_move", null) is Dictionary:
		var was: Array = _party_snapshot() if is_hero else _enemy_snapshot()
		_arena_harm(unit, is_hero, arena["on_move"], "%s: %s." % [who, arena["on_move"].get("text", "")])
		if is_hero:
			await _animate_party_changes(was)
		else:
			await _animate_enemy_changes(was)
	ArenaScript.refresh(arena, [party, enemies])
	_refresh_units()
	_refresh_markers()
	await _pause(0.25)


## A shuffle of `party` from outside the formation code (hazards, P6-42 phases): keep each
## stage unit next to its hero.
func _resync_hero_units() -> void:
	var by_hero: Array = []
	for h in party:
		for u in hero_units:
			if u != null and is_same(u.data, h):
				by_hero.append(u)
	if by_hero.size() == hero_units.size():
		for k in by_hero.size():
			hero_units[k] = by_hero[k]  # in place: the expedition screen shares this array
	_sync_rows()


## Put `side` (and its index-aligned units) in `new_order`, then sync the stage row.
func _reorder_side(side: Array, units: Array, new_order: Array) -> void:
	var new_units: Array = []
	for d in new_order:
		var idx: int = -1
		for k in side.size():
			if is_same(side[k], d):
				idx = k
		new_units.append(units[idx] if idx >= 0 and idx < units.size() else null)
	for k in side.size():
		side[k] = new_order[k]
	if units.size() == side.size():
		for k in units.size():
			units[k] = new_units[k]
	_sync_rows()


## The fallen move to the back of their side (data, units and stage), keeping order.
func _collapse_ranks() -> void:
	_collapse_side(party, hero_units)
	_collapse_side(enemies, enemy_units)


func _collapse_side(side: Array, units: Array) -> void:
	var order: Array = FormationScript.collapse_order(side)
	var changed: bool = false
	for k in order.size():
		changed = changed or int(order[k]) != k
	if not changed:
		return
	var new_side: Array = order.map(func(i): return side[i])
	var new_units: Array = order.map(func(i): return units[i] if i < units.size() else null)
	for k in side.size():
		side[k] = new_side[k]
	if units.size() == side.size():
		for k in units.size():
			units[k] = new_units[k]
	_sync_rows()


## Stage rows follow the arrays: heroes from the middle outward (child k = position k+1);
## enemies are laid out in reverse (the last child is nearest the middle).
func _sync_rows() -> void:
	for k in hero_units.size():
		var u = hero_units[k]
		if u != null and u.get_parent() != null:
			u.get_parent().move_child(u, k)
	layout_enemy_row(enemy_units)


## Enemy row order (EnemyRow is a flow filled bottom-up): positions 1–4 make the bottom
## line with position 1 nearest the middle (last on the line); a 5th and later stack on a
## line above, smaller (owner 2026-11-19: more than 4 must not spill over the party).
static func layout_enemy_row(units: Array) -> void:
	var n: int = units.size()
	var front: int = mini(n, 4)  # structural: one line holds four
	# Up to four hero-sized cut-outs overlap a little to fit the half-stage (P4-32); two compact
	# lines keep a gap, so a fifth enemy always wraps to the upper line.
	# Enemy portraits (owner 2026-11-28) never overlap: a fixed gap, and each frame as wide as
	# the front line's positions allow (a large enemy counts twice), up to PORTRAIT_MAX_W.
	var portraits: bool = false
	var row: Control = null
	var positions: int = 0
	for k in n:
		var u = units[k]
		if u == null:
			continue
		if row == null and u.get_parent() is HFlowContainer:
			row = u.get_parent()
		if "_cutout" in u and not u._cutout:
			portraits = true
		if k < front:
			positions += 2 if int(u.data.get("size", 1)) == 2 else 1  # structural: a large enemy takes two
	var bu = load("res://scripts/combat/battle_unit.gd")
	if row != null:
		row.add_theme_constant_override("h_separation", int(bu.PORTRAIT_GAP) if portraits else (-14 if n <= front else 10))  # structural
	var avail: float = row.size.x if row != null and row.size.x > 0.0 else 600.0  # structural: half the 1280 stage
	var w: float = minf(bu.PORTRAIT_MAX_W, floorf((avail - bu.PORTRAIT_GAP * (maxi(positions, 1) - 1)) / maxi(positions, 1)))
	if n > front:
		w = minf(w, bu.ENEMY_COMPACT.x)
	for k in n:
		var u = units[k]
		if u == null or u.get_parent() == null:
			continue
		u.get_parent().move_child(u, (front - 1 - k) if k < front else (front + n - 1 - k))
		if u.has_method("set_compact"):
			u.set_compact(n > front)
		if u.has_method("set_portrait_width"):
			u.set_portrait_width(w)


# --- Stage helpers ----------------------------------------------------------------

func _unit_for_hero(hero: Dictionary):
	for k in party.size():
		if is_same(party[k], hero):
			return hero_units[k]
	return null


func _refresh_units() -> void:
	for u in hero_units:
		u.refresh()
	for u in enemy_units:
		u.refresh()


func _unit_for_enemy(e: Dictionary):
	for k in enemies.size():
		if is_same(enemies[k], e) and k < enemy_units.size():
			return enemy_units[k]
	return null


var _active_actor: Dictionary = {}


func _set_active(actor: Dictionary) -> void:
	_active_actor = actor
	for k in party.size():
		hero_units[k].set_active(is_same(party[k], actor))
	_refresh_markers()


## Gold marker on the acting enemy, red on the player's target, none on the rest.
func _refresh_markers() -> void:
	var tgt: Dictionary = current_target()
	for u in enemy_units:
		var acting: bool = is_same(u.data, _active_actor)
		u.set_active(acting)
		u.set_targeted(not acting and not u.is_dead() and is_same(u.data, tgt))


func _party_snapshot() -> Array:
	var out: Array = []
	for h in party:
		out.append({"hp": int(h.get("hp", 0)), "stress": int(h.get("stress", 0)), "dead": bool(h.get("dead", false)), "borde": bool(h.get("al_borde", false)),
			"aff": str(h.get("affliction_id", "")), "vir": str(h.get("virtud_id", ""))})
	return out


## P9-11c: whoever just fell hurts their compadres, and their bonds stop counting.
func _mourn() -> void:
	if party.any(func(h): return h is Dictionary and bool(h.get("dead", false)) and not bool(h.get("mourned", false))):
		for l in BondsScript.mourn(GameState.bonds, party, _stress_after_mods):
			_log(l, "aa88cc")
		BondsScript.arm(GameState.bonds, party)
		GameState.guest_changed.emit()  # P8-29: they may have been carrying the neighbour


func _animate_party_changes(before: Array) -> void:
	_mourn()
	for k in party.size():
		var h: Dictionary = party[k]
		var b: Dictionary = before[k]
		var lost: int = int(b["hp"]) - int(h.get("hp", 0))
		var stress_up: int = int(h.get("stress", 0)) - int(b["stress"])
		if stress_up > 0:
			hero_units[k].float_text(tr("+%d estrés") % stress_up, hero_units[k].COLOR_STRESS)
			_sfx("stress")
			_hint("stress")
		# P4-04a: the resolve test's outcome and Al Borde have their own sounds.
		if str(h.get("affliction_id", "")) != "" and str(h.get("affliction_id", "")) != str(b.get("aff", "")):
			_sfx("quebranto")
			_hint("quebranto")
			_bark("quebranto", h)
		elif str(h.get("virtud_id", "")) != "" and str(h.get("virtud_id", "")) != str(b.get("vir", "")):
			_sfx("virtud")
			_hint("virtud")
			_bark("virtud", h)
		if bool(h.get("al_borde", false)) and not bool(b["borde"]) and not bool(h.get("dead", false)):
			_sfx("al_borde")
			_hint("al_borde")
			_bark("al_borde", h)
			_fx("moment", ["al_borde", hero_units[k]])
			await _moment("al_borde", hero_units[k])
		elif lost > 0 and _crit_heroes.any(func(x): return is_same(x, h)):
			await _moment("crit", hero_units[k])
		_fx("impact", [hero_units[k], lost, false, bool(h.get("dead", false)) and not bool(b["dead"])])
		if bool(h.get("dead", false)) and not bool(b["dead"]):
			_bark("ally_dead", h)
			await hero_units[k].play_death(maxi(lost, 0))
		elif lost > 0 or (bool(h.get("al_borde", false)) and not bool(b["borde"])):
			await hero_units[k].play_hurt(maxi(lost, 0))
		elif lost < 0 or stress_up < 0:
			await hero_units[k].play_heal(maxi(-lost, 0), maxi(-stress_up, 0))
		else:
			hero_units[k].refresh()
	_crit_heroes.clear()


func _enemy_snapshot() -> Array:
	return enemies.map(func(e): return 0 if bool(e.get("dead", false)) else int(e.get("hp", 0)))


func _animate_enemy_changes(before: Array) -> void:
	for k in mini(enemies.size(), enemy_units.size()):
		var e: Dictionary = enemies[k]
		if bool(e.get("settled", false)):
			continue  # P10: it left by itself, nobody hit it
		# Enemies that appeared during the action (mirror images, summons) have no "before".
		var was: int = int(before[k]) if k < before.size() else int(e.get("hp", 0))
		var lost: int = was - int(e.get("hp", 0))
		var crit: bool = bool(e.get("_crit_hit", false))
		e.erase("_crit_hit")
		_fx("impact", [enemy_units[k], lost, crit, bool(e.get("dead", false)) and was > 0])
		if crit and lost > 0:
			await _moment("crit", enemy_units[k])
		if bool(e.get("dead", false)) and was > 0:
			await enemy_units[k].play_death(lost, crit)
		elif lost > 0:
			await enemy_units[k].play_hurt(lost, crit)
		if _phase_changes.any(func(x): return is_same(x, e)) and not bool(e.get("dead", false)):
			_fx("moment", ["phase", enemy_units[k]])
			await _moment("phase", enemy_units[k])
	_phase_changes.clear()
	_refresh_markers()
	enemy_changed.emit()


## A sound for a fight event (P4-04a); none in `instant` mode (the sims play thousands of fights).
func _sfx(id: String) -> void:
	if not instant:
		Sfx.play(id)


## Tells the effect layer what happened (P9-70); nothing in `instant` mode.
func _fx(what: String, args: Array) -> void:
	if fx != null and not instant:
		fx.callv(what, args)


## The camera's beat on a big moment (P9-71); returns at once without a camera.
func _moment(id: String, unit) -> void:
	if camera != null and not instant:
		await camera.moment(id, unit)


## A tutorial hint card (P7-02); none in `instant` mode.
func _hint(trigger: String) -> void:
	if not instant:
		HintCardScript.fire(self, trigger)


## A hero may say something about it (P9-11, text only); none in `instant` mode.
func _bark(trigger: String, hero: Dictionary = {}) -> void:
	if not instant:
		barked.emit(trigger, hero)


func _log(text: String, color: String) -> void:
	logged.emit(text, color)


func _log_all(lines: PackedStringArray) -> void:
	for l in lines:
		_log(l, "")
