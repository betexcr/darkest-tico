extends "res://scripts/state/mission_state.gd"

## GameState, layer 5 of 8 (P9-12b, doc 05 §6): the descent, El Pozo sin Fondo. A mission made of floors: each
## one is a small map of its own (`_lay_out_map`), harder than the last. What finished floors are worth waits in
## `mission.bank` until the party leaves by the stairs; a fall or giving up loses it. All of it is in `mission`,
## plain data: {floor, route: [region ids], bank: {colones, xp, reliquias}, landed (the stairs of this floor are
## reached), rooms_seen, rooms_total (floors before this one), record}. Rules and numbers: scripts/domain/descent.gd
## and data/descent.json; the screen's side: scripts/expedition/descent_flow.gd.


const DescentScript := preload("res://scripts/domain/descent.gd")
## Records (user://records.json): the deepest floor finished in any campaign.
const DESCENT_RECORD := "pozo"


# --- The way in -------------------------------------------------------------------------

func campaign_won() -> bool:
	return bool(story_flags.get(StoryScript.CAMPAIGN_WON_FLAG, false))


## Open for good once the campaign is won, also in a save won before the descent existed.
func descent_open() -> bool:
	return campaign_won() and not mission_regions().is_empty()


## The descent as an offer: always there, never one of the week's. Every week it goes through the regions in
## another order.
func descent_offer() -> Dictionary:
	return {"id": DescentScript.TYPE, "type": DescentScript.TYPE, "length": "", "region": DescentScript.region_at(DescentScript.route(mission_regions(), week), 1),
		"pick": week, "reward_item": ""}


func offer_by_id(id: String) -> Dictionary:
	return descent_offer() if id == DescentScript.TYPE and descent_open() else super.offer_by_id(id)


func _is_descent(offer: Dictionary) -> bool:
	return str(offer.get("type", "")) == DescentScript.TYPE


## The hub has the descent picked for the next expedition.
func descent_picked() -> bool:
	return _is_descent(selected_offer())


## Where the expedition of a slot's summary (SaveService.summary_of) is: its region, or the descent's name.
func expedition_place(info: Dictionary) -> String:
	return str(MissionsScript.type_of(DescentScript.TYPE)["name"]) if str(info.get("mission", "")) == DescentScript.TYPE else region_name(str(info["expedition"]))


## The deepest floor anybody finished: {floor, week, condena, heroes}, {} if nobody has.
func descent_best() -> Dictionary:
	return DescentScript.best(Records.get_record(DESCENT_RECORD, {}))


## The descent has no picked difficulty, so nobody refuses it and nobody is short of resolve for it.
func selected_expedition(diff_id: String = "", region_path: String = "") -> Dictionary:
	if diff_id == "" and (_is_descent(_starting_offer) or (region_path == "" and descent_picked())):
		return _floor_difficulty(1)
	return super.selected_expedition(diff_id, region_path)


## The difficulty and the season that rule the pay of one floor.
func _floor_difficulty(n: int) -> Dictionary:
	return DescentScript.difficulty(ResolveSystemScript.difficulty(str(DescentScript.stage(n)["difficulty"])), n)


func mission_info(offer: Dictionary, path: String = "") -> Dictionary:
	if not _is_descent(offer):
		return super.mission_info(offer, path)
	var type: Dictionary = MissionsScript.type_of(DescentScript.TYPE)
	var pay: Dictionary = DescentScript.pay(1)
	return {"type": DescentScript.TYPE, "name": str(type["name"]), "text": str(type["text"]), "objective": str(type["objective"]),
		"region": tr("Debajo de la hacienda"), "path": region_path_of(str(offer["region"])), "subject": "", "level": 1, "reward_item": "",
		"picture": _descent_picture(), "clears": false, "length": "", "rooms": DescentScript.data()["floor"]["rooms"],
		"colones": int(round(int(pay["colones"]) * pay_mult())), "xp": int(_floor_difficulty(1)["xp"]), "reliquias": int(pay["reliquias"]),
		"fragmentos": 0, "per_floor": true}


## Its own picture, or the Sótanos' until that art exists.
func _descent_picture() -> String:
	var path: String = "res://assets/ui_bg/pozo_bg.png"
	return path if ResourceLoader.exists(path) else "res://assets/ui_bg/expedition_bg.png"


func _mission_kit(region_kit: Dictionary, kit: String) -> Dictionary:
	return DescentScript.kit(kit) if descent_picked() else super._mission_kit(region_kit, kit)


func mission_provisions(offer: Dictionary, path: String = "", kit: String = "short") -> Dictionary:
	return kit_under_clauses(DescentScript.kit(kit)) if _is_descent(offer) else super.mission_provisions(offer, path, kit)


# --- Floors -----------------------------------------------------------------------------

func in_descent() -> bool:
	return mission_active and _is_descent(mission)


func descent_floor() -> int:
	return int(mission.get("floor", 0))


func _mission_region(r: Dictionary) -> Dictionary:
	if not _is_descent(_starting_offer):
		return super._mission_region(r)
	mission = _new_mission(_starting_offer, str(r.get("region_id", "")))
	var way: Array = DescentScript.route(mission_regions(), int(mission["pick"]))
	mission.merge({"floor": 1, "route": way, "bank": {"colones": 0, "xp": 0, "reliquias": 0}, "landed": false,
		"rooms_seen": 0, "rooms_total": 0, "record": false})
	r["initial_light"] = light_max()
	return _floor_region(r)


## Region `r` as the running floor needs it.
func _floor_region(r: Dictionary) -> Dictionary:
	var n: int = descent_floor()
	var others: Array = mission_regions().filter(func(id): return str(id) != str(r.get("region_id", "")))
	var rng := RandomNumberGenerator.new()
	rng.seed = Dice.randi()
	r["generator"] = DescentScript.generator(r["generator"], others.map(_region_generator), _region_generator(StoryScript.finale_region()), n, rng)
	r["firewood"] = 1 if DescentScript.has_camp(n) else 0
	r["objective_reward_colones"] = 0
	mission["region"] = str(r.get("region_id", ""))
	return r


func _region_generator(id: Variant) -> Dictionary:
	return ExpeditionLoaderScript.load_region(region_path_of(str(id))).get("generator", {})


func _expedition_difficulty(r: Dictionary) -> Dictionary:
	return _floor_difficulty(descent_floor()) if _is_descent(mission) else super._expedition_difficulty(r)


func _mission_started() -> void:
	if not in_descent():
		super._mission_started()


## The stairs room of this floor: the objective of a floor.
func descent_stairs() -> String:
	return objective_node_id if objective_node_id != "" else str(mission_rooms(DescentScript.STAIRS)[0])


## The party stands on the landing, with this floor behind them.
func on_landing() -> bool:
	return in_descent() and bool(mission["landed"]) and current_node_id == descent_stairs()


## The stairs are reached: this floor goes to the bank and, if nobody ever got this deep, to the records.
## Log lines; none if it was already done.
func finish_floor() -> PackedStringArray:
	var out := PackedStringArray()
	if not in_descent() or bool(mission["landed"]):
		return out
	mission["landed"] = true
	mark_node_cleared(current_node_id)
	var n: int = descent_floor()
	var pay: Dictionary = DescentScript.pay(n)
	var got: Dictionary = {"colones": int(round(int(pay["colones"]) * pay_mult())), "xp": int(mission_difficulty["xp"]), "reliquias": int(pay["reliquias"])}
	for k in got:
		mission["bank"][k] = int(mission["bank"][k]) + got[k]
	out.append(ResultTone.good(tr("Piso %d superado: %s guardados.") % [n, _bank_text(got)]))
	if n > int(descent_best().get("floor", 0)):
		if n > 1 or not descent_best().is_empty():
			out.append(ResultTone.good(tr("Nadie había bajado tanto: marca nueva, piso %d.") % n))
		mission["record"] = true
		Records.set_record(DESCENT_RECORD, {"floor": n, "week": week, "condena": ClausesScript.condena(clauses),
			"heroes": party.map(func(h): return {"name": str(h.get("name", "?")), "hero_id": str(h.get("hero_id", "")), "sex": str(h.get("sex", "")), "level": int(h.get("resolve_level", 0))})})
	return out


func _bank_text(b: Dictionary) -> String:
	return tr("%d ₡, %d XP y %s") % [int(b["colones"]), int(b["xp"]), tr_n("%d Reliquia", "%d Reliquias", int(b["reliquias"])) % int(b["reliquias"])]


## What leaving now would pay.
func descent_bank_text() -> String:
	return _bank_text(mission["bank"])


## Down the stairs: the next floor's map and enemies. The Luz, the hunger, the alforja and the wounds go on as
## they are. Log lines: what was left on the landing.
func descend() -> PackedStringArray:
	var out := PackedStringArray()
	if not on_landing():
		return out
	var seen: Array = mission_room_count()
	mission["rooms_seen"] = seen[0]
	mission["rooms_total"] = seen[1]
	mission["floor"] = descent_floor() + 1
	mission["landed"] = false
	mission["seen"] = []
	var r: Dictionary = _floor_region(ExpeditionLoaderScript.load_region(region_path_of(DescentScript.region_at(mission["route"], descent_floor()))))
	_lay_out_map(r)
	mission_firewood += int(r["firewood"])
	mission_params["light_decay"] = _light_decay(r)
	mission_difficulty = _expedition_difficulty(r)
	_apply_mission_event_to_difficulty()
	combat_context.clear()
	var found: PackedStringArray = PackedStringArray()
	for id in DescentScript.supplies():
		var got: int = add_item(str(id), int(DescentScript.supplies()[id]))
		if got > 0:
			ledger_item(str(id), got)
			found.append("%s ×%d" % [get_item(str(id)).get("name", id), got])
	if not found.is_empty():
		out.append(ResultTone.good(tr("En el descanso alguien dejó provisiones: %s.") % ", ".join(found)))
	if DescentScript.has_camp(descent_floor()):
		out.append(ResultTone.good(tr("En este piso hay una fogata, y una leña para usarla.")))
	if DescentScript.has_guardian(descent_floor()):
		out.append(ResultTone.bad(tr("La escalera de este piso tiene quien la cuide: %s.") % r.get("boss_name", "")))
	return out


# --- The mission's hooks ----------------------------------------------------------------

## The descent is never "done": every landing asks again.
func mission_update() -> bool:
	return false if in_descent() else super.mission_update()


func mission_boss_down() -> void:
	if not in_descent():
		super.mission_boss_down()


func mission_goal_rooms() -> Array:
	return [descent_stairs()] if in_descent() else super.mission_goal_rooms()


func mission_room_count() -> Array:
	var here: Array = super.mission_room_count()
	return [here[0] + int(mission["rooms_seen"]), here[1] + int(mission["rooms_total"])] if _is_descent(mission) else here


func mission_tracker() -> Dictionary:
	if not in_descent():
		return super.mission_tracker()
	var n: int = descent_floor()
	var notes: Array = []
	if DescentScript.has_guardian(n) and not bool(mission["landed"]):
		notes.append(ResultTone.bad(tr("Cuida la escalera: %s.") % mission_region_data.get("boss_name", "")))
	if int(mission["bank"]["xp"]) > 0:
		notes.append(tr("Guardado: %s. Se cobra al salir.") % descent_bank_text())
	notes.append(tr("Próxima fogata: piso %d. Próximo guardián: piso %d.") % [DescentScript.next_camp(n), DescentScript.next_guardian(n)])
	var best: int = int(descent_best().get("floor", 0))
	if best > 0:
		notes.append(tr("Marca de la hacienda: piso %d.") % best)
	return {"title": tr("%s · piso %d") % [_mission_type()["name"], n], "line": tr("Pueden bajar o salir por la escalera.") if bool(mission["landed"]) else str(_mission_type()["tracker"]),
		"have": 0, "need": 1, "notes": notes, "done": false, "failed": false}


func mission_leave_warning() -> String:
	if not in_descent():
		return super.mission_leave_warning()
	return tr("Lo guardado (%s) solo se cobra saliendo por la escalera.") % descent_bank_text() if int(mission["bank"]["xp"]) > 0 else ""


func apply_objective_rewards() -> void:
	if not in_descent():
		super.apply_objective_rewards()
		return
	colones += int(mission["bank"]["colones"])
	ledger_add("objective_colones", int(mission["bank"]["colones"]))
	grant_reliquias(int(mission["bank"]["reliquias"]))


func complete_mission() -> Dictionary:
	if not in_descent():
		return super.complete_mission()
	mission_difficulty["xp"] = int(mission["bank"]["xp"])
	super.complete_mission()
	last_expedition_summary["region_name"] = str(_mission_type()["name"])
	last_expedition_summary["difficulty_name"] = tr("piso %d") % descent_floor()
	return last_expedition_summary


func mission_summary() -> Dictionary:
	var out: Dictionary = super.mission_summary()
	if in_descent():
		out["floor"] = descent_floor()
		var lines := PackedStringArray([tr_n("%d piso bajado", "%d pisos bajados", descent_floor()) % descent_floor()])
		lines.append(tr("marca nueva de la hacienda") if bool(mission["record"]) else tr("marca de la hacienda: piso %d") % int(descent_best().get("floor", 0)))
		out["lines"] = lines
	return out
