extends "res://scripts/state/descent_state.gd"

## GameState, layer 7 of 9 (P9-02, doc 13 §2): what a save holds and how any older version loads.
## Files, backups and slots are SaveService's. A new saved key goes in to_save_dict and apply_save_data.


const HintsScript := preload("res://scripts/domain/hints.gd")


## v26 (P10-04: records.accounts) is open: it takes every new key until the release that ships it (no
## bump per task); each key must load with a safe default when it is missing. After that release the
## next new key makes v27 (add the fixture save_v26.json first).
const SAVE_VERSION := 26


# --- Save and load (doc 13 §2) ----------------------------------------------------------

func apply_save_data(data: Dictionary) -> void:
	colones = int(data.get("colones", colones))
	week = int(data.get("week", week))
	selected_mission_region_path = str(data.get("selected_mission_region_path", DEFAULT_REGION_PATH))
	# v25 (P9-12a): the clauses of an Otra vuelta (older saves: a first round, none).
	clauses = ClausesScript.clean(data.get("clauses", []))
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
	# Before the inventory: the Pulpería's Despensa Central decides how much of it fits.
	if data.get("building_levels", null) is Dictionary:
		building_levels = BuildingUpgradesScript.sanitize(data["building_levels"])
	# v25 (P9): the hacienda's records. Older saves start theirs this week.
	records = RecordsScript.sanitize(data.get("records", null), week)
	residents = ResidentsScript.sanitize(data.get("residents", null))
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
	# v24 (P9-11c): bonds, only between heroes still here (older saves: none).
	bonds = BondsScript.clean(data.get("bonds", {}), roster)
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
	RecordsScript.adopt_graveyard(records, graveyard)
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
	# v24 (P9-10): this week's missions and the one picked. Older saves: fresh offers, the boss hunt.
	load_mission_offers(data.get("mission_offers", null), str(data.get("selected_mission_id", "")))
	# No expedition; the layer above puts back the one in the save (run_state.gd, P9-13).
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
	if not data.get("building_levels", null) is Dictionary:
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
	# v25 (P9-31): the path chosen at the Casa Comunal (older saves, or a path that is not of
	# the class: none yet).
	out["spec"] = str(out.get("spec", "")) if not SpecializationsScript.of(out).is_empty() else ""
	# v25 (P9-30): their class's story (older saves: not told yet).
	out["quest"] = ClassQuestsScript.clean(out.get("quest", null), str(out.get("hero_id", "")))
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
		"clauses": clauses.duplicate(),
		"roster": roster.duplicate(true),
		"party_uids": party.map(func(h): return int(h["uid"])),
		"recruit_pool": recruit_pool.duplicate(true),
		"feria_stock": feria_stock.duplicate(),
		"taller_stock": taller_stock.duplicate(),
		"next_uid": _next_uid,
		"bonds": BondsScript.clean(bonds, roster),
		"selected_mission_region_path": selected_mission_region_path,
		"mission_offers": mission_offers.duplicate(true),
		"selected_mission_id": selected_mission_id,
		"regions_cleared": regions_cleared.duplicate(true),
		"story_flags": story_flags.duplicate(),
		"journal_read": journal_read.duplicate(),
		"hints_seen": hints_seen.duplicate(),
		"records": records.duplicate(true),
		"residents": residents.duplicate(true),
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
