extends RefCounted

## Mental stress 0–200: resolve at 100 (Quebranto / Virtud), Colapso at 200. See docs/01-core-systems-spec.md

const CombatResolverScript := preload("res://scripts/domain/combat_resolver.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")


## Town events shift the Virtud chance for one expedition (+0.15 Fiesta patronal, -0.15 Se viene
## el temporal). GameState sets it at mission start and clears it at mission end.
static var virtue_bonus: float = 0.0
## Live-ops modifier (P8-06, data/modifiers.json `stress_pct`): × on stress gained during an
## expedition. GameState sets it at mission start and puts it back to 1 at mission end.
static var season_mult: float = 1.0
## Telemetry (P5-01): called as spike_hook.call(hero, result) when a hero reaches the resolve
## check (result: the Quebranto / Virtud id) or collapses ("colapso", "colapso_muere",
## "colapso_sobrevive"). GameState sets it; the rules stay free of logging.
static var spike_hook: Callable


static func _spike(hero: Dictionary, result: String) -> void:
	if spike_hook.is_valid():
		spike_hook.call(hero, result)

const AFFLICTIONS := ["paranoia", "cobardia", "ira_ciega", "bravata", "desesperanza", "nervios", "fatalismo"]
const VIRTUDES := ["serenidad", "firmeza", "valentia", "punteria", "esperanza", "vigor", "abnegacion"]


static func add_stress(hero: Dictionary, amount: int) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	if hero.get("dead", false):
		return logs
	if amount < 0:
		hero["stress"] = maxi(int(hero.get("stress", 0)) + amount, 0)
		return logs
	var mult: float = 1.0
	if str(hero.get("virtud_id", "")) == "serenidad":
		mult = BalanceScript.num("afflictions.serenidad_mult")
	# Under-leveled for this expedition (docs/01 §6): GameState sets the % at mission start.
	mult *= 1.0 + float(int(hero.get("underlevel_stress_pct", 0))) / 100.0
	mult *= season_mult
	var adj: int = int(round(amount * mult))
	var old_s: int = int(hero.get("stress", 0))
	var new_s: int = mini(old_s + adj, BalanceScript.int_of("stress.colapso"))
	hero["stress"] = new_s
	if new_s >= BalanceScript.int_of("stress.colapso") and old_s < BalanceScript.int_of("stress.colapso"):
		logs.append_array(_apply_colapso(hero))
	elif new_s >= BalanceScript.int_of("stress.resolve_threshold") and old_s < BalanceScript.int_of("stress.resolve_threshold"):
		logs.append_array(_resolve_at_100(hero))
	return logs


static func _resolve_at_100(hero: Dictionary) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	if str(hero.get("affliction_id", "")) != "" or str(hero.get("virtud_id", "")) != "":
		return logs
	if Dice.randf() < clampf(BalanceScript.num("stress.quebranto_chance") - virtue_bonus, 0.0, 1.0):
		var aff: String = AFFLICTIONS[Dice.randi() % AFFLICTIONS.size()]
		hero["affliction_id"] = aff
		hero["virtud_id"] = ""
		logs.append(ResultTone.bad(I18n.t("%s: ¡Quebranto! (%s)") % [hero.get("name", "?"), affliction_name(aff)]))
		_spike(hero, "quebranto:" + aff)
	else:
		var v: String = VIRTUDES[Dice.randi() % VIRTUDES.size()]
		hero["virtud_id"] = v
		hero["affliction_id"] = ""
		hero["stress"] = BalanceScript.int_of("stress.virtud_reset")
		logs.append(ResultTone.good(I18n.t("%s: ¡Virtud! (%s)") % [hero.get("name", "?"), virtud_name(v)]))
		_spike(hero, "virtud:" + v)
	return logs


static func affliction_name(id: String) -> String:
	match id:
		"paranoia":
			return I18n.t("Paranoia")
		"cobardia":
			return I18n.t("Cobardía")
		"ira_ciega":
			return I18n.t("Ira ciega")
		"bravata":
			return I18n.t("Bravata")
		"desesperanza":
			return I18n.t("Desesperanza")
		"nervios":
			return I18n.t("Nervios")
		"fatalismo":
			return I18n.t("Fatalismo")
		_:
			return id


static func virtud_name(id: String) -> String:
	match id:
		"serenidad":
			return I18n.t("Serenidad")
		"firmeza":
			return I18n.t("Firmeza")
		"valentia":
			return I18n.t("Valentía")
		"punteria":
			return I18n.t("Puntería")
		"esperanza":
			return I18n.t("Esperanza")
		"vigor":
			return I18n.t("Vigor")
		"abnegacion":
			return I18n.t("Abnegación")
		_:
			return id


static func _apply_colapso(hero: Dictionary) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	hero["stress"] = BalanceScript.int_of("stress.colapso")
	logs.append(ResultTone.bad(I18n.t("%s: ¡Colapso mental!") % hero.get("name", "?")))
	if hero.get("dead", false):
		return logs
	# The first Colapso of a fight drops the hero to Al Borde. A second one in the same fight
	# is a death roll even if someone healed them back up in between (P5-02b): otherwise two
	# heroes can revive each other for ever. The combat controller clears the mark.
	if not hero.get("al_borde", false) and not hero.get("collapsed_this_fight", false):
		hero["al_borde"] = true
		hero["hp"] = 0
		hero["collapsed_this_fight"] = true
		logs.append(ResultTone.bad(I18n.t("%s cae a Al Borde por el colapso.") % hero.get("name", "?")))
		_spike(hero, "colapso")
		return logs
	hero["al_borde"] = true
	hero["collapsed_this_fight"] = true
	# Doc 01 §3.4: already Al Borde -> death roll with a severe penalty. Surviving keeps them
	# Al Borde at 0 PV (owner 2026-11-11) with stress just below the collapse line.
	var chance: float = CombatResolverScript.death_save_chance(hero, true)
	hero["borde_checks"] = int(hero.get("borde_checks", 0)) + 1
	if CombatResolverScript.roll_death_save(chance):
		hero["hp"] = 0
		hero["stress"] = BalanceScript.int_of("stress.colapso_survive")
		logs.append(I18n.t("%s se aferra a la vida tras el colapso (%d%%).") % [hero.get("name", "?"), int(round(chance * 100))])
		_spike(hero, "colapso_sobrevive")
	else:
		hero["dead"] = true
		RecordsScript.stamp_death(hero, true)
		hero["hp"] = 0
		logs.append(ResultTone.bad(I18n.t("%s no sobrevive el colapso.") % hero.get("name", "?")))
		_spike(hero, "colapso_muere")
	return logs


static func _aff(hero: Dictionary) -> String:
	return str(hero.get("affliction_id", ""))


static func _vir(hero: Dictionary) -> String:
	return str(hero.get("virtud_id", ""))


static func _living_others(hero: Dictionary, party: Array) -> Array:
	var others: Array = []
	for h in party:
		if h is Dictionary and not h.get("dead", false) and not is_same(h, hero):
			others.append(h)
	return others


## Before a hero acts: returns true if turn is wasted (Cobardía).
static func hero_turn_blocked(hero: Dictionary) -> bool:
	if _aff(hero) == "cobardia" and Dice.randf() < BalanceScript.num("afflictions.cobardia_skip"):
		add_stress(hero, BalanceScript.int_of("afflictions.cobardia_stress"))
		return true
	return false


## Paranoia: hero may refuse a heal/buff skill (turn is lost).
static func refuses_support(hero: Dictionary) -> bool:
	return _aff(hero) == "paranoia" and Dice.randf() < BalanceScript.num("afflictions.paranoia_refuse")


## If Ira ciega procs, return a random living ally to receive friendly fire, or {}
static func ira_ciega_friendly_fire_target(hero: Dictionary, party: Array) -> Dictionary:
	if _aff(hero) != "ira_ciega":
		return {}
	if Dice.randf() > BalanceScript.num("afflictions.ira_ciega_chance"):
		return {}
	var others: Array = _living_others(hero, party)
	if others.is_empty():
		return {}
	return others[Dice.randi() % others.size()]


static func friendly_fire_damage() -> int:
	var r: Array = BalanceScript.arr("afflictions.ira_ciega_damage")
	return Dice.randi_range(int(r[0]), int(r[1]))


## Bravata: on attack, chance to waste Luz showing off. Returns light to subtract (0 if no proc).
static func bravata_light_cost(hero: Dictionary) -> int:
	if _aff(hero) == "bravata" and Dice.randf() < BalanceScript.num("afflictions.bravata_chance"):
		return BalanceScript.int_of("afflictions.bravata_light")
	return 0


## Desesperanza: after taking a hit, chance to spread stress to the rest of the party.
static func spread_despair(hero: Dictionary, party: Array) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	if hero.get("dead", false) or _aff(hero) != "desesperanza" or Dice.randf() >= BalanceScript.num("afflictions.desesperanza_chance"):
		return logs
	logs.append(I18n.t("%s (desesperanza): «¡Aquí nos morimos todos!»") % hero.get("name", "?"))
	for h in _living_others(hero, party):
		logs.append_array(add_stress(h, BalanceScript.int_of("afflictions.desesperanza_stress")))
	return logs


## Abnegación: a living ally may step in front of an attack aimed at target. Returns protector or {}.
static func find_protector(target: Dictionary, party: Array) -> Dictionary:
	for h in _living_others(target, party):
		if _vir(h) == "abnegacion" and not h.get("al_borde", false) and Dice.randf() < BalanceScript.num("afflictions.abnegacion_chance"):
			return h
	return {}


## Dragging fights (P5-02b, Darkest Dungeon's stall penalty): the stress every living hero
## gains at the start of round `round_no`. 0 before combat.drag_round (drag_round_boss in a
## boss fight); from then on drag_stress, plus drag_stress_step per round after the first.
static func drag_stress(round_no: int, boss: bool = false) -> int:
	var first: int = BalanceScript.int_of("combat.drag_round_boss" if boss else "combat.drag_round")
	if round_no < first:
		return 0
	return BalanceScript.int_of("combat.drag_stress") + BalanceScript.int_of("combat.drag_stress_step") * (round_no - first)


## Gives one hero the round's dragging stress. A hero already at the stress cap can't take
## more, so for them it is a Colapso straight away (add_stress only fires one on the way up).
static func apply_drag(hero: Dictionary, amount: int) -> PackedStringArray:
	if amount > 0 and not hero.get("dead", false) and int(hero.get("stress", 0)) >= BalanceScript.int_of("stress.colapso"):
		return _apply_colapso(hero)
	return add_stress(hero, amount)


## Start of each combat round: Esperanza calms allies, Vigor regenerates HP.
static func round_start_effects(party: Array) -> PackedStringArray:
	var logs: PackedStringArray = PackedStringArray()
	for h in party:
		if not (h is Dictionary) or h.get("dead", false):
			continue
		match _vir(h):
			"esperanza":
				var others: Array = _living_others(h, party)
				if not others.is_empty():
					logs.append(I18n.t("%s (esperanza) anima a la cuadrilla: -%d estrés.") % [h.get("name", "?"), BalanceScript.int_of("afflictions.esperanza_relief")])
					for o in others:
						logs.append_array(add_stress(o, -BalanceScript.int_of("afflictions.esperanza_relief")))
			"vigor":
				if not h.get("al_borde", false) and int(h.get("hp", 0)) < int(h.get("hp_max", 0)):
					h["hp"] = mini(int(h["hp"]) + BalanceScript.int_of("afflictions.vigor_regen"), int(h["hp_max"]))
					logs.append(I18n.t("%s (vigor) recupera %d HP.") % [h.get("name", "?"), BalanceScript.int_of("afflictions.vigor_regen")])
	return logs
