extends RefCounted

## Hero combat policy shared by tools/sim_combat.gd and tools/playtest_campaign.gd.
## Drives a running CombatController through its public actions, the same calls the
## expedition screen's buttons make.
##   smart: heal the worst-hurt ally (Al Borde or under HEAL_BELOW of PV), calm the most
##          stressed one (CALM_AT), open with a self/party buff, else the attack with the best
##          expected damage (a likely kill first). With `use_items`, a hero who can't heal an
##          ally in trouble uses a healing item from the alforja instead.
##          Once the fight drags (the round before combat.drag_round and after, P5-02b) it
##          plays to finish: nobody calms, only a hero Al Borde or under FINISH_HEAL_BELOW of
##          PV is healed, and everyone else attacks. Calming costs more turns than the
##          dragging stress gives back.
##          It calls a retreat (P5-04) when the fight has gone wrong: a hero died in it,
##          two heroes are Al Borde, or it is dragging with someone at RETREAT_STRESS or more.
##          Set `retreats` to false to make it fight to the end.
##          P9-21: it guards against an announced attack that would hurt this hero badly and
##          values a stun that cancels one.
##   basic: the first usable attack on the current target.
## Nothing to hit: smart first steps back into a position where one of its attacks works
## (after a push or a shuffle), else uses any support skill that helps, then Moverse, then
## Guardia.

const CombatResolverScript := preload("res://scripts/domain/combat_resolver.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const ItemEffectsScript := preload("res://scripts/domain/item_effects.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const CombosScript := preload("res://scripts/domain/combos.gd")
const AccountsScript := preload("res://scripts/domain/accounts.gd")
const TelegraphScript := preload("res://scripts/domain/telegraph.gd")

## Smart policy: heal an ally below this share of PV (or Al Borde)…
const HEAL_BELOW := 0.4
## …and calm one at or above this stress.
const CALM_AT := 50
## Announced attacks (P9-21): brace when the hit, times this, would drop the hero…
const BRACE_LETHAL := 1.15
## …and is at least this share of their full PV.
const BRACE_SHARE := 0.2
## An opening for a companion's combo (P9-20) is worth this much damage.
const OPENING_VALUE := 1.0
## In a dragging fight, a hero at this stress or more is reason to leave.
const RETREAT_STRESS := 150
## Once the fight drags: heal only below this share of PV (or Al Borde).
const FINISH_HEAL_BELOW := 0.25

var cc  ## CombatController
var gs  ## GameState
var mode: String = "smart"
var use_items: bool = false
## Smart policy: leave a fight that has gone wrong (see _should_retreat).
var retreats: bool = true
## The fight the policy is in (its enemies array) and how many heroes were dead when it began.
## P10-06, what to do with ghosts that have an account: "kill" them like anybody, "settle" every one that
## can be, or "mixed": settle when it is free or cheap (a calm hero, a ghost still whole), kill the rest.
var ghosts: String = "kill"

var _fight: Array = []
var _dead_at_start: int = 0
## "<class> · <skill or action>" -> times used (for reports).
var uses: Dictionary = {}


func _init(p_cc, p_gs, p_mode: String = "smart") -> void:
	cc = p_cc
	gs = p_gs
	mode = p_mode


func _count(hero: Dictionary, what: String) -> void:
	var key: String = "%s · %s" % [hero.get("class_name", "?"), what]
	uses[key] = int(uses.get(key, 0)) + 1


func act(hero: Dictionary) -> void:
	if not is_same(_fight, cc.enemies):
		_fight = cc.enemies
		_dead_at_start = cc.party.filter(func(h): return h.get("dead", false)).size()
	if mode == "smart" and retreats and cc.can_retreat() and _should_retreat():
		_count(hero, "Retirada")
		cc.retreat()
		return
	var usable: Array = []
	for sid in hero.get("skill_ids", []):
		var sk: Dictionary = gs.hero_skill(hero, str(sid))
		if not sk.is_empty() and cc.skill_usable(hero, sk):
			usable.append(sk)
	if mode == "smart" and _should_brace(hero):
		_count(hero, "Guardia (ataque anunciado)")
		cc.guard()
		return
	if ghosts != "kill" and _settle_ghost(hero):
		return
	if mode == "smart" and _smart_support(hero, usable):
		return
	if ghosts != "kill" and _hear_ghost(hero):
		return
	var best: Dictionary = {}
	var best_t: Dictionary = {}
	var best_score: float = -INF  # an attack that does nothing still beats standing around
	for sk in usable:
		if str(sk.get("kind", "")) != "attack":
			continue
		if mode == "basic":
			best = sk
			best_t = cc.current_target(sk)
			break
		if not _self_move_ok(hero, sk):
			continue
		var reach: Array = cc.targets_for(sk)
		# P10-06: nobody hurts a ghost somebody is hearing out.
		if reach.any(_is_heard):
			if str(sk.get("target", "")) == "enemies":
				continue
			reach = reach.filter(func(t): return not _is_heard(t))
		# P6-04: a multi-target attack is worth the sum over everyone it reaches.
		var multi: bool = str(sk.get("target", "")) == "enemies"
		var total: float = 0.0
		if multi:
			for t in reach:
				total += attack_score(hero, sk, t)
		for t in reach:
			var s: float = total if multi else attack_score(hero, sk, t)
			if s > best_score:
				best_score = s
				best = sk
				best_t = t
	if not best.is_empty():
		cc.target_enemy = best_t
		_count(hero, str(best.get("name", "?")))
		cc.use_skill(best)
		return
	if mode == "smart":
		# Out of position (pushed or shuffled): step back to where an attack works.
		var step: Dictionary = _step_to_attack(hero)
		if not step.is_empty():
			_count(hero, "Moverse")
			cc.move_hero(step)
			return
		# Nothing to hit: any support skill that does something beats standing still.
		for sk in usable:
			var who: Dictionary = _support_target(hero, sk)
			if not who.is_empty():
				_count(hero, str(sk.get("name", "?")))
				cc.use_skill(sk, who)
				return
	if usable.is_empty() or mode == "basic":
		var moves: Array = cc.move_options(hero)
		if not moves.is_empty():
			_count(hero, "Moverse")
			cc.move_hero(moves[0])
			return
	_count(hero, "Guardia")
	cc.guard()


## P9-21: whether to Guard against an announced attack: only when the blow could drop a
## hero who is still standing and is big for them (a guard spends the turn).
func _is_heard(e: Dictionary) -> bool:
	return ghosts != "kill" and not AccountsScript.listener(e, cc.party).is_empty()


func _settle_ghost(hero: Dictionary) -> bool:
	for e in cc.targetable_enemies():
		var o: Dictionary = cc.account_option(e)
		if o["action"] == "settle" and o["ok"] and (_is_heard(e) or _worth_settling(hero, e)):
			_count(hero, "Saldar")
			cc.settle(e)
			return true
	return false


## One ghost at a time, and only if this hero could close its account as things stand.
func _hear_ghost(hero: Dictionary) -> bool:
	if cc.enemies.any(func(e): return not e.get("dead", false) and _is_heard(e)):
		return false
	for e in cc.targetable_enemies():
		var o: Dictionary = cc.account_option(e)
		if o["action"] == "listen" and o["ok"] and _worth_settling(hero, e) \
				and AccountsScript.missing(hero, e, cc.party, cc.enemies, gs.account_ctx()).is_empty() \
				and not ["sangrado", "veneno", "quemado"].any(func(s): return StatusEffectsScript.has(e, s)):
			_count(hero, "Escuchar")
			cc.listen(e)
			return true
	return false


func _worth_settling(hero: Dictionary, e: Dictionary) -> bool:
	if ghosts == "settle":
		return true
	var k: Dictionary = AccountsScript.kind(str(e["account"]))
	if bool(k.get("per_difficulty", false)) or cc.account_shortcut(e):
		return true
	return int(hero.get("stress", 0)) < CALM_AT and int(e["hp"]) * 2 > int(e["hp_max"])


func _should_brace(hero: Dictionary) -> bool:
	var hp: float = float(hero.get("hp", 0))
	for e in cc.enemies:
		var p: Dictionary = TelegraphScript.prepared(e)
		if p.is_empty() or hp <= 0.0 or StatusEffectsScript.has(e, "aturdido"):
			continue
		if not TelegraphScript.is_party_wide(p) and int(p.get("target_uid", -1)) != int(hero.get("uid", -2)):
			continue
		var d: float = TelegraphScript.expected_damage(e)
		if d * BRACE_LETHAL >= hp and d >= BRACE_SHARE * float(hero.get("hp_max", 1)):
			return true
	return false


## P9-21: what stunning `t` now saves, in expected damage: its announced attack, times the
## chance that `sk` stuns it.
func _cancel_value(sk: Dictionary, t: Dictionary) -> float:
	var p: Dictionary = TelegraphScript.prepared(t)
	if p.is_empty() or StatusEffectsScript.has(t, "aturdido"):
		return 0.0
	var chance: float = 0.0
	var aps = sk.get("applies", null)
	for ap in (aps if aps is Array else [aps]):
		if ap is Dictionary and str(ap.get("status", "")) == "aturdido":
			chance = float(ap.get("chance", 1.0)) * (1.0 - StatusEffectsScript.resist_chance(t, "aturdido") / 100.0)
	var heads: int = FormationScript.living(cc.party).size() if TelegraphScript.is_party_wide(p) else 1
	return chance * heads * TelegraphScript.expected_damage(t) * 0.8


## Heal the worst-hurt ally, calm the most stressed one, or open with a buff. True if acted.
func _smart_support(hero: Dictionary, usable: Array) -> bool:
	var living: Array = cc.party.filter(func(h): return not h.get("dead", false))
	var hurt: Dictionary = {}
	for h in living:
		if hurt.is_empty() or _hurt_key(h) < _hurt_key(hurt):
			hurt = h
	var finishing: bool = _finishing()
	if not hurt.is_empty() and (bool(hurt.get("al_borde", false)) or float(hurt["hp"]) / float(hurt["hp_max"]) < (FINISH_HEAL_BELOW if finishing else HEAL_BELOW)):
		for sk in usable:
			if int(sk.get("heal_min", 0)) > 0 and _reaches(sk, hero, hurt):
				_count(hero, str(sk.get("name", "?")))
				cc.use_skill(sk, hurt)
				return true
		if use_items and bool(hurt.get("al_borde", false)):
			var item: String = _heal_item()
			if item != "":
				_count(hero, "Alforja: %s" % gs.get_item(item).get("name", item))
				cc.use_item(item, hurt)
				return true
	var tense: Dictionary = {}
	for h in living:
		if tense.is_empty() or int(h.get("stress", 0)) > int(tense.get("stress", 0)):
			tense = h
	if not finishing and not tense.is_empty() and int(tense.get("stress", 0)) >= CALM_AT:
		for sk in usable:
			if str(sk.get("kind", "")) != "attack" and int(sk.get("stress_relief", 0)) > 0 and _reaches(sk, hero, tense):
				_count(hero, str(sk.get("name", "?")))
				cc.use_skill(sk, tense)
				return true
	# P6-04: Pulido de Reliquia opens the fight on whoever wears accessories.
	if int(cc._round) == 1:
		for sk in usable:
			if int(sk.get("trinket_boost_pct", 0)) > 0:
				for h in living:
					if _reaches(sk, hero, h) and not StatusEffectsScript.has(h, "chiva") \
							and not cc.trinket_boost_mods(h, int(sk["trinket_boost_pct"])).is_empty():
						_count(hero, str(sk.get("name", "?")))
						cc.use_skill(sk, h)
						return true
	# P6-04: expedition buffs (traps, loot, scouting) when the fight is as good as won: one
	# enemy left on its last legs, and the buff isn't already on.
	var foes: Array = cc.enemies.filter(func(e): return not e.get("dead", false))
	if foes.size() == 1 and float(foes[0].get("hp", 0)) < float(foes[0].get("hp_max", 1)) * 0.4:
		for sk in usable:
			var eb = sk.get("expedition_buff", null)
			if eb is Dictionary and not _has_camp_buff(hero, str(eb.get("name", ""))):
				_count(hero, str(sk.get("name", "?")))
				cc.use_skill(sk, hero)
				return true
	if int(cc._round) == 1:
		for sk in usable:
			if str(sk.get("kind", "")) == "buff" and str(sk.get("target", "self")) in ["self", "party"]:
				var ap = sk.get("self_applies", sk.get("applies", null))
				if ap is Array and not ap.is_empty():
					ap = ap[0]
				if ap is Dictionary and not StatusEffectsScript.has(hero, str(ap.get("status", ""))):
					_count(hero, str(sk.get("name", "?")))
					cc.use_skill(sk, hero)
					return true
	return false


## The fight has gone wrong: someone died in it, two heroes are Al Borde, or it drags and a
## hero is close to a Colapso.
func _should_retreat() -> bool:
	var dead: int = 0
	var borde: int = 0
	var top: int = 0
	for h in cc.party:
		if h.get("dead", false):
			dead += 1
			continue
		borde += 1 if bool(h.get("al_borde", false)) else 0
		top = maxi(top, int(h.get("stress", 0)))
	if dead > _dead_at_start or borde >= 2:
		return true
	return StressSystemScript.drag_stress(int(cc._round), bool(cc.is_boss)) > 0 and top >= RETREAT_STRESS


## A neighbour to swap with so that this hero can attack from the new position ({} if none).
## A swap that leaves the neighbour able to attack too is preferred.
func _step_to_attack(hero: Dictionary) -> Dictionary:
	var here: int = FormationScript.position_of(hero, cc.party)
	var best: Dictionary = {}
	var best_both: bool = false
	for other in cc.move_options(hero):
		var there: int = FormationScript.position_of(other, cc.party)
		if not _attacks_from(hero, there):
			continue
		var both: bool = _attacks_from(other, here)
		if best.is_empty() or (both and not best_both):
			best = other
			best_both = both
	return best


## True if the hero has an attack that works from `pos` and has something to hit.
func _attacks_from(hero: Dictionary, pos: int) -> bool:
	for sid in hero.get("skill_ids", []):
		var sk: Dictionary = gs.hero_skill(hero, str(sid))
		if str(sk.get("kind", "")) == "attack" and FormationScript.use_ranks(sk).has(pos) and not cc.targets_for(sk).is_empty():
			return true
	return false


## The fight is dragging, or will next round (P5-02b): time to finish it.
func _finishing() -> bool:
	return StressSystemScript.drag_stress(int(cc._round) + 1, bool(cc.is_boss)) > 0


## The biggest heal in the alforja that works in combat on an ally ("" if none).
func _heal_item() -> String:
	var best: String = ""
	var best_heal: int = 0
	for slot in gs.inventory:
		var it: Dictionary = gs.get_item(str(slot["id"]))
		if int(slot.get("qty", 0)) <= 0 or not ItemEffectsScript.is_usable(it, true) or str(it.get("target", "")) != "ally":
			continue
		var heal: int = int(it.get("effects", {}).get("heal", 0))
		if heal > best_heal:
			best_heal = heal
			best = str(slot["id"])
	return best


## Al Borde first, then the lowest share of PV.
func _hurt_key(h: Dictionary) -> float:
	return -1.0 if bool(h.get("al_borde", false)) else float(h["hp"]) / float(maxi(int(h["hp_max"]), 1))


func _reaches(sk: Dictionary, hero: Dictionary, ally: Dictionary) -> bool:
	match str(sk.get("target", "self")):
		"party", "ally":
			return true
		_:
			return is_same(hero, ally)


## Who a support skill would help right now ({} if nobody needs it).
func _support_target(hero: Dictionary, sk: Dictionary) -> Dictionary:
	if str(sk.get("kind", "")) == "attack":
		return {}
	for h in cc.party:
		if h.get("dead", false) or not _reaches(sk, hero, h):
			continue
		if int(sk.get("heal_min", 0)) > 0 and int(h["hp"]) < int(h["hp_max"]):
			return h
		if int(sk.get("stress_relief", 0)) > 0 and int(h.get("stress", 0)) > 0:
			return h
	return {}


func _has_camp_buff(h: Dictionary, name: String) -> bool:
	return h.get("camp_buffs", []).any(func(b): return b is Dictionary and str(b.get("name", "")) == name)


## A self_move attack (P6-04) only if the hero can still attack from where it leaves them.
func _self_move_ok(hero: Dictionary, sk: Dictionary) -> bool:
	var mv: int = int(sk.get("self_move", 0))
	if mv == 0:
		return true
	var alive: int = FormationScript.living(cc.party).size()
	var pos: int = FormationScript.position_of(hero, cc.party)
	var to: int = clampi(pos + mv, 1, alive)
	return to == pos or _attacks_from(hero, to)


## Expected damage of `sk` on `t`; a likely kill is worth more, then the weaker target.
func attack_score(hero: Dictionary, sk: Dictionary, t: Dictionary) -> float:
	var avg: float = (int(sk.get("damage_min", 1)) + int(sk.get("damage_max", sk.get("damage_min", 1)))) / 2.0 + int(hero.get("dmg_bonus", 0))
	if StatusEffectsScript.has(t, "fichado"):
		avg *= 1.0 + int(sk.get("vs_marked_pct", 0)) / 100.0
	# P6-04 engine keys: large targets, the after-move bonus, armor pierce.
	if int(t.get("size", 1)) > 1:
		avg *= 1.0 + int(sk.get("vs_large_pct", 0)) / 100.0
	var am = sk.get("after_move", null)
	var moved: bool = bool(hero.get("_moved", false)) and am is Dictionary
	if moved:
		avg *= 1.0 + int(am.get("dmg_pct", 0)) / 100.0
	# (Protection isn't counted for other skills, so only the pierce's gain is.)
	var prot: int = clampi(int(t.get("prot", 0)) + StatusEffectsScript.stat(t, "prot"), 0, 90)
	if prot > 0 and int(sk.get("pierce_pct", 0)) > 0:
		avg *= (1.0 - cc.pierced_prot(prot, int(sk["pierce_pct"])) / 100.0) / (1.0 - prot / 100.0)
	var el: String = str(hero.get("element", ""))
	if el != "" and t.get("elements", null) is Dictionary:
		avg *= float(t["elements"].get(el, 1.0))
	var acc: int = int(hero.get("accuracy", 0)) + StatusEffectsScript.stat(hero, "accuracy") + load("res://scripts/domain/light_system.gd").val(gs.mission_light, "hero_accuracy")
	var dod: int = int(t.get("dodge", 0)) + StatusEffectsScript.stat(t, "dodge")
	var sk_acc: int = int(sk.get("skill_accuracy", 0)) + (int(am.get("accuracy", 0)) if moved else 0)
	var exp_dmg: float = avg * CombatResolverScript.hit_chance(acc, sk_acc, dod)
	# P9-20: a ready combo hits harder; leaving an opening a companion can use is worth a bit.
	var combo: Dictionary = CombosScript.ready(hero, sk, t)
	exp_dmg = exp_dmg * (1.0 + CombosScript.effect(combo, "dmg_pct") / 100.0 + CombosScript.effect(combo, "crit") / 200.0)
	exp_dmg += _opening_value(hero, sk, t)
	var kill: float = 100.0 if avg >= float(t.get("hp", 0)) else 0.0
	# An on_kill skill (Aguas Tranquilas) is the one to finish a marked enemy with.
	if kill > 0.0 and sk.get("on_kill", null) is Dictionary and (not bool(sk["on_kill"].get("marked_only", false)) or StatusEffectsScript.has(t, "fichado")):
		kill += 10.0
	return exp_dmg + kill + _cancel_value(sk, t) - float(t.get("hp", 0)) * 0.01


## P9-20: what the openings `sk` may leave on `t` are worth: OPENING_VALUE per status that a
## living companion brought a finisher for and that isn't open yet.
func _opening_value(hero: Dictionary, sk: Dictionary, t: Dictionary) -> float:
	var v: float = 0.0
	var aps = sk.get("applies", null)
	for ap in (aps if aps is Array else [aps]):
		if not ap is Dictionary:
			continue
		var st: String = str(ap.get("status", ""))
		var mates: Array = cc.party.filter(func(h): return not is_same(h, hero) and not h.get("dead", false))
		if not (t.get("_openings", {}) as Dictionary).has(st) and CombosScript.all().any(func(c): return str(c["opening"]) == st \
				and mates.any(func(h): return (h.get("skill_ids", []) as Array).has(c["skill"]))):
			v += OPENING_VALUE * float(ap.get("chance", 1.0)) * (1.0 - StatusEffectsScript.resist_chance(t, st) / 100.0)
	return v


## P6-51: a rough worth of a skill to a hero of this class, for the campaign bot's loadout
## (which 4 of the 7 class skills to bring) and what to learn. It follows what the smart
## policy does with each kind: attacks by expected damage and the statuses they leave,
## heals and calming by how much (more for one that reaches allies), round-1 buffs a little.
## A skill the class can't use from any of its positions is worth nothing.
static func loadout_value(sk: Dictionary, template: Dictionary) -> float:
	if sk.is_empty():
		return 0.0
	var ranks: Array = template.get("ranks", [1, 2, 3, 4])
	var uses: Array = FormationScript.use_ranks(sk)
	if not ranks.any(func(r): return uses.has(int(r))):
		return 0.0
	var v: float = 0.0
	var kind: String = str(sk.get("kind", ""))
	var target: String = str(sk.get("target", "self"))
	if kind == "attack":
		var avg: float = (int(sk.get("damage_min", 0)) + int(sk.get("damage_max", sk.get("damage_min", 0)))) / 2.0
		avg *= 1.0 + int(sk.get("skill_accuracy", 0)) * 0.03
		if target == "enemies":
			avg *= 1.8
		v += avg
		# Reach: each enemy position it hits beyond the first is worth a little.
		v += 0.5 * maxf(FormationScript.target_ranks(sk).size() - 1, 0)
		v += int(sk.get("vs_marked_pct", 0)) * 0.03
		v += absf(float(sk.get("move_target", 0))) + (1.0 if bool(sk.get("shuffle_target", false)) else 0.0)
		if bool(sk.get("ignores_guard", false)) or str(sk.get("type", "")) == "magical":
			v += 0.5
	if int(sk.get("heal_min", 0)) > 0:
		var heal: float = (int(sk.get("heal_min", 0)) + int(sk.get("heal_max", sk.get("heal_min", 0)))) / 2.0
		v += heal * (2.0 if target == "party" else (1.4 if target == "ally" else 0.8))
	if int(sk.get("stress_relief", 0)) > 0:
		v += int(sk["stress_relief"]) * (0.9 if target in ["ally", "party"] else 0.5)
	if sk.get("cure", null) != null:
		v += 1.0
	if sk.get("guard_ally", null) != null and bool(sk.get("guard_ally")):
		v += 3.0
	for key in ["applies", "self_applies"]:
		var ap = sk.get(key, null)
		if not ap is Dictionary:
			continue
		var chance: float = float(ap.get("chance", 1.0))
		var turns: float = float(ap.get("turns", 1))
		var st: String = str(ap.get("status", ""))
		if st in ["sangrado", "veneno", "quemado"]:
			v += chance * float(ap.get("value", 1)) * turns * 0.6
		elif st == "aturdido":
			v += chance * 6.0
		elif key == "applies" and kind == "attack":
			v += chance * 3.0  # salado, fichado, susto…: a debuff on the target
		else:
			v += 3.0 * (1.5 if target == "party" else 1.0)  # a buff (chiva, respondón, santiguado…)
	if sk.get("expedition_buff", null) is Dictionary or int(sk.get("trinket_boost_pct", 0)) > 0:
		v += 2.0
	return v


# --- Paths (P9-31) ------------------------------------------------------------------------

## What a point of each path stat is worth next to loadout_value's scale (rough).
const PATH_STAT_VALUE := {"damage": 1.5, "crit": 0.3, "accuracy": 0.3, "speed": 0.4, "dodge": 0.3, "hp_max": 0.35, "prot": 0.25, "stress_resist": 0.12}
## A path another hero of the class already took: the cuadrilla would rather have both.
const PATH_TAKEN := 1000.0


## The path the campaign bot takes for this hero ("" when their class has none): the one that
## improves most the skills they bring and their stats, unless a companion already has it.
static func best_path(game, hero: Dictionary, roster: Array) -> String:
	var best: String = ""
	var best_v: float = -INF
	for p in game.SpecializationsScript.paths_for(str(hero.get("hero_id", ""))):
		var v: float = 0.0
		for sid in game.SpecializationsScript.skill_ids(p):
			if (hero.get("skill_ids", []) as Array).has(str(sid)):
				var raw: Dictionary = game.get_skill(str(sid))
				var tmpl: Dictionary = game.get_hero_template(str(hero.get("hero_id", "")))
				v += _value_with_statuses(game.SpecializationsScript.changed(raw, p), tmpl) - _value_with_statuses(raw, tmpl)
		for k in p.get("bonus", {}):
			v += float(PATH_STAT_VALUE.get(str(k), 0.0)) * int(p["bonus"][k])
		if roster.any(func(h): return not is_same(h, hero) and not h.get("dead", false) and str(h.get("spec", "")) == str(p["id"])):
			v -= PATH_TAKEN
		if v > best_v:
			best_v = v
			best = str(p["id"])
	return best


## loadout_value counting every status of a skill that leaves more than one.
static func _value_with_statuses(sk: Dictionary, template: Dictionary) -> float:
	var bare: Dictionary = sk.duplicate(true)
	bare.erase("applies")
	bare.erase("self_applies")
	var v0: float = loadout_value(bare, template)
	var v: float = v0
	for key in ["applies", "self_applies"]:
		var raw = sk.get(key, [])
		for ap in (raw if raw is Array else [raw]):
			var one: Dictionary = bare.duplicate(true)
			one[key] = ap
			v += loadout_value(one, template) - v0
	return v
