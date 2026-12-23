extends "res://scripts/state/mission_state.gd"

## GameState, layer 5 of 9 (P9-30, doc 13 §3.10): the heroes' personal quests while the game runs. The rules
## and data are scripts/domain/class_quests.gd and data/class_quests.json; a quest runs as a mission, so this
## layer only overrides what a story changes: its offer, its rooms (in order, and some depending on the choices
## before), its ending, its reward and what happens when the hero dies or it is left unfinished.


const ClassQuestsScript := preload("res://scripts/domain/class_quests.gd")


# --- In town ----------------------------------------------------------------------------

func hero_by_uid(uid: int) -> Dictionary:
	for h in roster:
		if h is Dictionary and uid > 0 and int(h.get("uid", 0)) == uid:
			return h
	return {}


## Heroes with something to tell now, the party first.
func quest_heroes() -> Array:
	var out: Array = party + roster.filter(func(h): return not is_in_party(h))
	return out.filter(func(h): return ClassQuestsScript.has_story(h) and ClassQuestsScript.wait(h, week) == 0)


## A story nobody has read yet (the notice over the town): the first hero of those, or {}.
func quest_news() -> Dictionary:
	for h in quest_heroes():
		if not bool(ClassQuestsScript.state(h)["seen"]):
			return h
	return {}


## Why the hero's mission can't be picked now, or "".
func quest_block_reason(hero: Dictionary) -> String:
	if not ClassQuestsScript.has_story(hero):
		return tr("No tiene nada pendiente que contar.")
	var left: int = ClassQuestsScript.wait(hero, week)
	if left > 0:
		return tr_n("Hay que esperar %d semana para volver a intentarlo.", "Hay que esperar %d semanas para volver a intentarlo.", left) % left
	var region: String = str(ClassQuestsScript.offer(hero)["region"])
	if not is_region_playable(region_path_of(region)):
		return tr("Todavía no se puede llegar a %s.") % region_name(region)
	return ""


## The hero's mission as the pick of the next expedition; they join the party if there is a place, and the
## difficulty goes up when it is too low for them (a seasoned hero refuses it). Returns what is missing, or "".
func pick_quest(hero: Dictionary) -> String:
	var why: String = quest_block_reason(hero)
	if why != "":
		return why
	select_mission(str(ClassQuestsScript.offer(hero)["id"]))
	if ResolveSystemScript.refuses(hero, selected_expedition()):
		for d in ResolveSystemScript.difficulties():
			if not ResolveSystemScript.refuses(hero, selected_expedition(str(d["id"]))):
				selected_difficulty_id = str(d["id"])
				break
	if not is_in_party(hero):
		set_in_party(hero, true)
	return expedition_block_reason()


func offer_by_id(id: String) -> Dictionary:
	var hero: Dictionary = hero_by_uid(ClassQuestsScript.offer_uid(id))
	if hero.is_empty():
		return super.offer_by_id(id)
	return ClassQuestsScript.offer(hero) if quest_block_reason(hero) == "" else {}


## Why the picked mission can't leave with this party, or "": a story needs the hero it is about.
func expedition_block_reason() -> String:
	var o: Dictionary = selected_offer()
	return _quest_party_block(o)


func _quest_party_block(o: Dictionary) -> String:
	if not o.has("hero"):
		return ""
	var h: Dictionary = hero_by_uid(int(o["hero"]))
	return "" if party.any(func(p): return is_same(p, h)) and not bool(h.get("dead", false)) \
		else tr("Sin %s no hay historia: tiene que ir en la cuadrilla.") % h.get("name", "?")


# --- The story's reward -----------------------------------------------------------------

## The accessory of one class only (P9-30): never sold, dropped, given or found.
func is_class_only(item_id: String) -> bool:
	return str(get_item(item_id).get("class_only", "")) != ""


## The class that can wear it, both ways of saying it ("Abuelo Sabio / Abuela Sabia").
func class_only_name(item_id: String) -> String:
	var t: Dictionary = get_hero_template(str(get_item(item_id).get("class_only", "")))
	var names: Dictionary = {class_name_for(t, "m"): true, class_name_for(t, "f"): true}
	return " / ".join(names.keys())


func sell_item(item_id: String, shop: String = "") -> String:
	return tr("Eso no se vende: es de la historia de alguien.") if is_class_only(item_id) else super.sell_item(item_id, shop)


func mission_leavable() -> Array:
	return super.mission_leavable().filter(func(s): return not is_class_only(str(s["id"])))


## Hands over what the story left: worn at once if there is a free place, else to the alforja. False while
## there is room for neither (the card and every new week try again).
func claim_quest_item(hero: Dictionary) -> bool:
	var st: Dictionary = ClassQuestsScript.state(hero)
	var id: String = str(st["owed"])
	if id == "":
		return false
	if not hero.get("equipment", null) is Dictionary:
		hero["equipment"] = {}
	for slot in (["accessory1", "accessory2"] if not worn_items(hero).any(func(it): return it.has("class_only")) else []):
		if str(hero["equipment"].get(slot, "")) == "":
			hero["equipment"][slot] = id
			recompute_stats(hero)
			st["owed"] = ""
			return true
	if add_item(id, 1) > 0:
		st["owed"] = ""
	return str(st["owed"]) == ""


## Brought back on the Día de los Difuntos: gear does not come back from the grave, but the story does.
func resurrect(uid: int) -> String:
	var msg: String = super.resurrect(uid)
	var h: Dictionary = hero_by_uid(uid)
	if ClassQuestsScript.is_told(h):
		ClassQuestsScript.state(h)["owed"] = str(ClassQuestsScript.ending(str(h["hero_id"]), str(h["quest"]["ending"]))["item"])
		claim_quest_item(h)
	return msg


# --- The running story ------------------------------------------------------------------

func is_quest() -> bool:
	return mission.has("hero")


## The hero the running mission is about ({} in any other mission).
func quest_hero() -> Dictionary:
	return hero_by_uid(int(mission["hero"])) if is_quest() else {}


func _start_with(region_path: String, offer: Dictionary) -> bool:
	return false if _quest_party_block(offer) != "" else super._start_with(region_path, offer)


func _mission_region(r: Dictionary) -> Dictionary:
	var hero_uid = _starting_offer.get("hero", null)
	var out: Dictionary = super._mission_region(r)
	if hero_uid != null:
		mission["hero"] = int(hero_uid)
		mission["ending"] = ""
	return out


## Every start counts as a try, and the wait for the next one is set right here: coming home without the
## ending, by any road, needs nothing else.
func _mission_started() -> void:
	super._mission_started()
	if is_quest():
		var st: Dictionary = ClassQuestsScript.state(quest_hero())
		st["seen"] = true
		st["tries"] = int(st["tries"]) + 1
		st["retry"] = week + 1 + BalanceScript.int_of("quests.retry_weeks")


func _quest_text(v: Variant) -> Variant:
	return ClassQuestsScript.fill(v, str(quest_hero().get("name", "")), str(quest_hero().get("sex", "m"))) if is_quest() else v


## A room of the story that waits for others: `opens_at` steps done.
func _room_closed(kind: String) -> bool:
	return int(mission.get("have", 0)) < int(MissionsScript.room(_mission_type(), kind).get("opens_at", 0))


func mission_room() -> Dictionary:
	var room: Dictionary = super.mission_room()
	if room.is_empty() or not is_quest():
		return room
	var out: Dictionary = _quest_text(room)
	if _room_closed(str(current_node().get("mission_kind", ""))):
		out["text"] = out["sealed_text"]
		out["options"] = []
	out["options"] = out["options"].filter(func(o): return ClassQuestsScript.option_open(o, mission["tally"]))
	return out


func _option_block(o: Dictionary) -> String:
	if is_quest() and (not ClassQuestsScript.option_open(o, mission["tally"]) or _room_closed(str(current_node().get("mission_kind", "")))):
		return tr("Todavía no.")
	return super._option_block(o)


func mission_choose(option_id: String) -> Dictionary:
	return _quest_text(super.mission_choose(option_id))


func mission_fight_won() -> Dictionary:
	return _quest_text(super.mission_fight_won())


func _resolve_option(o: Dictionary) -> Dictionary:
	if o.has("ending"):
		mission["ending"] = str(o["ending"])
	if o.has("pick"):  # which of the story's people this is about from now on
		mission["pick"] = int(o["pick"])
	return super._resolve_option(o)


## Effects only stories use: `hero` {stress, damage, heal} for who it is about, `unload` (what they carried
## stays here).
func _option_effect(fx: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = super._option_effect(fx)
	if fx.has("unload"):
		mission["carried"] = 0
	var h: Dictionary = quest_hero()
	if fx.get("hero", null) is Dictionary and not h.is_empty() and not bool(h.get("dead", false)):
		var mine: Dictionary = fx["hero"]
		if mine.has("stress"):
			lines.append(ResultTone.by_sign(tr("%s: estrés %+d.") % [h["name"], int(mine["stress"])], int(mine["stress"]), false))
			lines.append_array(StressSystemScript.add_stress(h, int(mine["stress"])))
		if mine.has("heal"):
			var before: int = int(h["hp"])
			h["hp"] = mini(before + int(mine["heal"]), int(h["hp_max"]))
			lines.append(ResultTone.good(tr("%s: +%d PV.") % [h["name"], int(h["hp"]) - before]))
		if mine.has("damage"):
			lines.append(ResultTone.bad(tr("%s pierde %d PV.") % [h["name"], int(mine["damage"])]))
			lines.append_array(HeroDamageScript.take(h, int(mine["damage"])))
	return lines


## The hero fell: the story ends there, whatever was left to do.
func mission_update() -> bool:
	if is_quest() and not bool(mission["done"]) and (quest_hero().is_empty() or bool(quest_hero().get("dead", false))):
		mission["failed"] = true
	return super.mission_update()


func mission_fail_text() -> String:
	if is_quest() and bool(quest_hero().get("dead", true)):
		return tr("La historia de %s termina aquí, sin final. Nadie más la puede contar.") % quest_hero().get("name", "?")
	return super.mission_fail_text()


## Only rooms of the story that are open, and never the ones that are just along the way.
func mission_goal_rooms() -> Array:
	var rooms: Array = super.mission_goal_rooms()
	if not is_quest() or (mission.has("prey") and not mission_roaming.is_empty()):
		return rooms
	return rooms.filter(func(id):
		var kind: String = str(mission_nodes_index[id].get("mission_kind", ""))
		return kind == "" or (not _room_closed(kind) and not bool(MissionsScript.room(_mission_type(), kind).get("optional", false))))


func mission_objective_text(offer: Dictionary) -> String:
	var hero: Dictionary = hero_by_uid(int(offer["hero"])) if offer.has("hero") else {}
	return ClassQuestsScript.fill(super.mission_objective_text(offer), str(hero.get("name", "")), str(hero.get("sex", "m")))


func mission_info(offer: Dictionary, path: String = "") -> Dictionary:
	var out: Dictionary = super.mission_info(offer, path)
	var hero: Dictionary = hero_by_uid(int(offer["hero"])) if offer.has("hero") else {}
	return ClassQuestsScript.fill(out, str(hero.get("name", "")), str(hero.get("sex", "m"))) if offer.has("hero") else out


## The tracker says the step the story is at (the mission's `bullets`, one per step).
func mission_tracker() -> Dictionary:
	var out: Dictionary = super.mission_tracker()
	if not is_quest():
		return out
	var steps: Array = _mission_type().get("bullets", [])
	if int(mission["have"]) < steps.size() and not guest_alive():
		out["line"] = steps[int(mission["have"])]
	return _quest_text(out)


# --- The end ----------------------------------------------------------------------------

func _quest_ending() -> Dictionary:
	return ClassQuestsScript.ending(str(quest_hero().get("hero_id", "")), str(mission.get("ending", "")))


func apply_objective_rewards() -> void:
	super.apply_objective_rewards()
	var h: Dictionary = quest_hero()
	var e: Dictionary = _quest_ending()
	if e.is_empty() or bool(h.get("dead", false)):
		return
	var st: Dictionary = ClassQuestsScript.state(h)
	st["ending"] = str(mission["ending"])
	st["owed"] = str(e["item"])
	claim_quest_item(h)
	ledger_item(str(e["item"]), 1)


## In the room: how it ended. On the victory screen (complete_mission): what came of it.
func mission_summary() -> Dictionary:
	var out: Dictionary = super.mission_summary()
	if not is_quest():
		return out
	if bool(quest_hero().get("dead", false)):
		out["done_text"] = tr("%s no volvió. Lo que había que hacer se hizo; contarlo le toca a los demás.") % quest_hero().get("name", "?")
	elif not _quest_ending().is_empty():
		out["done_text"] = _quest_ending()["after" if ClassQuestsScript.is_told(quest_hero()) else "text"]
	return _quest_text(out)


func end_of_expedition_week(went_out: bool = true) -> void:
	super.end_of_expedition_week(went_out)
	var lines: PackedStringArray = PackedStringArray()
	for h in roster:
		var st: Dictionary = ClassQuestsScript.state(h)
		claim_quest_item(h)
		if not ClassQuestsScript.has_story(h):
			continue
		var left: int = ClassQuestsScript.wait(h, week)
		if left == BalanceScript.int_of("quests.retry_weeks"):  # just back from it
			lines.append(tr_n("La historia de %s quedó a medias; en %d semana puede volver a intentarlo.", "La historia de %s quedó a medias; en %d semanas puede volver a intentarlo.", left) % [h["name"], left])
			st["told"] = false
		elif left == 0 and not bool(st["told"]):
			st["told"] = true
			lines.append(tr("%s tiene algo que contar.") % h["name"])
	if not lines.is_empty():
		last_week_report += "\n" + " ".join(lines)
