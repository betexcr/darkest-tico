#!/usr/bin/env python3
"""
Validate game data JSON without needing Godot installed.

Checks that JSON parses and that cross-references resolve:
  - hero skill_ids -> data/skills.json, camp_skill_ids -> data/camp_skills.json
  - data/camp_skills.json (targets, effects, mods, cures, class lists) and data/progression.json
  - data/statuses.json mental_mods -> Quebranto/Virtud ids in scripts/domain/stress_system.gd
  - data/town_events.json: effect keys, categories, services, item/class/region references
  - data/hub_activities.json: Iglesia/Cantina activities (costs, slots, relief, side effects)
  - data/town.json: the town view's buildings (art files, positions, event closures)
  - region start/objective nodes, edges, enemy_id -> nodes / data/enemies.json
    (regions with a "generator" block: enemy pools and boss -> data/enemies.json)
  - every non-start region node is reachable from start_node
  - assets/**/*.png have a sibling .metadata.json (warning only; see .cursor/rules/stable-diffusion-assets.mdc)
  - docs/press/**/*.png have one too, with kind game_screenshot | derived (error; P8-04)
  - data/items.json: valid usable/target values, starter inventory refs
  - data/modifiers.json (P8-06 live-ops seasons) and data/item_sets.json (trinket sets)
  - data/combat_fx.json, data/atmosphere.json: effects, weather and candlelight (tools/validate_fx.py)
  - UI text in scripts/ goes through tr()/I18n.t() and locale/messages.pot is current (P7-05a)
  - locale/<lang>.po translations keep placeholders, tags, line breaks and plurals (P9-90a)
  - tools/art_manifest.json ids are unique, write under assets/, and have been generated (warning)

Usage (from repo root):
  python3 tools/validate_data.py

Exit code 0 = no errors (warnings allowed), 1 = errors found.
Run this before every handoff (see AGENTS.md).
"""

from __future__ import annotations

import json
import re
import sys
from collections import Counter
from collections import deque
from pathlib import Path

import validate_records  # tools/validate_records.py (P9)
import validate_residents  # tools/validate_residents.py (P9-41)
import validate_accounts  # tools/validate_accounts.py (P10)
import validate_town  # tools/validate_town.py (P9-42)

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

errors: list[str] = []
warnings: list[str] = []


def load(path: Path):
    try:
        with path.open(encoding="utf-8") as f:
            return json.load(f)
    except (OSError, json.JSONDecodeError) as exc:
        errors.append(f"{path.relative_to(ROOT)}: cannot load JSON ({exc})")
        return None


def as_id_map(raw, key: str, path: Path) -> dict:
    """Accept either {key: {id: {...}}} or {key: [{id: ...}]}."""
    if raw is None:
        return {}
    block = raw.get(key)
    if isinstance(block, dict):
        return block
    if isinstance(block, list):
        out = {}
        for item in block:
            iid = item.get("id")
            if not iid:
                errors.append(f"{path.relative_to(ROOT)}: entry without id in '{key}'")
                continue
            if iid in out:
                errors.append(f"{path.relative_to(ROOT)}: duplicate id '{iid}'")
            out[iid] = item
        return out
    errors.append(f"{path.relative_to(ROOT)}: missing '{key}' list/dict")
    return {}


def main() -> int:
    skills_path = DATA / "skills.json"
    heroes_path = DATA / "heroes.json"
    enemies_path = DATA / "enemies.json"

    statuses_raw = load(DATA / "statuses.json") or {}
    status_defs = statuses_raw.get("statuses", {})
    ailments = {k for k, v in status_defs.items() if v.get("kind") == "negative"}
    stat_keys = {"accuracy", "dodge", "speed", "crit", "prot", "dmg_pct", "stress_pct"}
    # P6-04: fight-count buffs (camp, events, town, skills' expedition_buff) may also carry
    # out-of-combat mods: trap disarm, loot drops and scouting.
    buff_keys = stat_keys | {"trap_pct", "loot_pct", "scout_pct"}
    for k, v in status_defs.items():
        for f in ("name", "kind", "description", "color"):
            if not v.get(f):
                errors.append(f"statuses.json: '{k}' missing '{f}'")

    def check_applies(where: str, v) -> None:
        for ap in ([v] if isinstance(v, dict) else (v or [])):
            if ap.get("status") not in status_defs:
                errors.append(f"{where}: applies unknown status '{ap.get('status')}'")
            for mk in (ap.get("mods") or {}):
                if mk not in stat_keys:
                    errors.append(f"{where}: unknown stat '{mk}' in mods")

    skills = as_id_map(load(skills_path), "skills", skills_path)
    # P9-31: a path's version of a skill obeys every rule the skill itself does.
    skill_views = [(f"skills.json: '{sid}'", sk) for sid, sk in skills.items()] + spec_skill_views(errors, skills)
    camp_raw = load(DATA / "camp_skills.json") or {}
    camp_skills = {c.get("id"): c for c in camp_raw.get("skills", [])}
    neg_or_all = set(ailments) | {"all_negative"}

    def check_camp_effects(where: str, eff: dict) -> None:
        for k in eff:
            if k not in ("stress", "heal_pct", "cure", "buff"):
                errors.append(f"{where}: unknown effect '{k}'")
        for c in eff.get("cure", []):
            if c not in neg_or_all:
                errors.append(f"{where}: cures unknown status '{c}'")
        buff = eff.get("buff")
        if buff is not None:
            if not buff.get("mods") or int(buff.get("fights", 0)) < 1:
                errors.append(f"{where}: buff needs mods and fights >= 1")
            for mk in buff.get("mods", {}):
                if mk not in buff_keys:
                    errors.append(f"{where}: unknown stat '{mk}' in buff mods")

    if not isinstance(camp_raw.get("no_firewood_relief"), int) or camp_raw["no_firewood_relief"] < 0:
        errors.append("camp_skills.json: no_firewood_relief must be a whole number >= 0")
    amb = camp_raw.get("ambush", {})
    for k in ("base_pct", "low_light_pct", "exhausted_pct", "exhausted_stress"):
        if not isinstance(amb.get(k), int) or amb.get(k) < 0:
            errors.append(f"camp_skills.json: ambush.{k} must be a whole number >= 0")
    per_camp = camp_raw.get("class_skills_per_camp")
    if not isinstance(per_camp, int) or not 1 <= per_camp <= 6:
        errors.append("camp_skills.json: class_skills_per_camp must be a whole number 1..6")
    if len(camp_skills) != len(camp_raw.get("skills", [])):
        errors.append("camp_skills.json: duplicate skill ids")
    for cid, c in camp_skills.items():
        where = f"camp_skills.json: '{cid}'"
        if not c.get("name") or not c.get("desc"):
            errors.append(f"{where} needs name and desc")
        if c.get("target") not in ("self", "ally", "others", "party"):
            errors.append(f"{where} has invalid target '{c.get('target')}'")
        if not 1 <= int(c.get("cost", 0)) <= int(camp_raw.get("respite_points", 12)):
            errors.append(f"{where} cost must be 1..respite_points")
        if not c.get("classes"):
            errors.append(f"{where} needs a classes list")
        check_camp_effects(where, c.get("effects", {}))
        check_camp_effects(where + " self", c.get("self_effects", {}))
    for m in camp_raw.get("meals", []):
        if int(m.get("food", -1)) < 0 or not m.get("name"):
            errors.append(f"camp_skills.json: meal '{m.get('id')}' needs name and food >= 0")

    prog = load(DATA / "progression.json") or {}
    thr = prog.get("resolve", {}).get("xp_thresholds", [])
    if len(thr) != 7 or thr != sorted(thr) or (thr and thr[0] != 0):
        errors.append("progression.json: xp_thresholds must be 7 rising values starting at 0")
    rad = prog.get("resolve", {}).get("xp_thresholds_radiant", [])
    if len(rad) != 7 or rad != sorted(rad) or (rad and rad[0] != 0) or (len(thr) == 7 and any(r > t for r, t in zip(rad, thr))):
        errors.append("progression.json: xp_thresholds_radiant must be 7 rising values starting at 0, none above xp_thresholds")
    if len(prog.get("resolve", {}).get("level_names", [])) != 7:
        errors.append("progression.json: level_names needs 7 names (levels 0-6)")
    for k in prog.get("resolve", {}).get("resist_per_level", {}):
        if k not in {c["id"] for c in statuses_raw.get("resist_categories", [])}:
            errors.append(f"progression.json: resist_per_level unknown category '{k}'")
    for k, v in prog.get("region_scaling", {}).items():
        if k not in ("enemy_hp", "enemy_dmg", "enemy_stress", "enemy_accuracy", "enemy_resist", "reward", "xp") or not isinstance(v, (int, float)) or isinstance(v, bool) or v < 0:
            errors.append(f"progression.json: region_scaling '{k}' must be a known key with a number >= 0 (P6-52)")
    for d in prog.get("difficulties", []):
        if not (0 <= d.get("min_level", -1) <= d.get("level", -1) <= d.get("max_level", -1) <= 6):
            errors.append(f"progression.json: difficulty '{d.get('id')}' needs 0 <= min_level <= level <= max_level <= 6")
        if "min_level_cap" in d and not (isinstance(d["min_level_cap"], int) and d.get("min_level", 0) <= d["min_level_cap"] <= 6):
            errors.append(f"progression.json: difficulty '{d.get('id')}' min_level_cap must be a whole number from min_level to 6 (P6-52)")
        for k, v in (d.get("region_scaling") or {}).items():
            if k not in ("enemy_hp", "enemy_dmg", "enemy_stress", "enemy_accuracy", "enemy_resist", "reward", "xp") or not isinstance(v, (int, float)) or isinstance(v, bool) or v < 0:
                errors.append(f"progression.json: difficulty '{d.get('id')}' region_scaling '{k}' must be a known key with a number >= 0 (P6-52)")
        if "max_level_cap" in d and not (isinstance(d["max_level_cap"], int) and not isinstance(d["max_level_cap"], bool)
                                         and d.get("max_level", 0) <= d["max_level_cap"] <= 6 and d.get("min_level_cap", 0) <= d["max_level_cap"]):
            errors.append(f"progression.json: difficulty '{d.get('id')}' max_level_cap must be a whole number from max_level (and min_level_cap) to 6 (P7-07)")
        if "min_enemy_region_level" in d and not (isinstance(d["min_enemy_region_level"], int) and 0 <= d["min_enemy_region_level"] <= 6):
            errors.append(f"progression.json: difficulty '{d.get('id')}' min_enemy_region_level must be a whole number from 0 to 6 (P6-52)")
        if int(d.get("xp", 0)) <= 0:
            errors.append(f"progression.json: difficulty '{d.get('id')}' needs xp > 0")
        for k in ("enemy_hp", "enemy_dmg", "enemy_stress", "reward"):
            v = d.get(k)
            if not isinstance(v, (int, float)) or isinstance(v, bool) or v <= 0:
                errors.append(f"progression.json: difficulty '{d.get('id')}' needs {k} > 0")
        rq = d.get("reliquias")
        if not isinstance(rq, int) or isinstance(rq, bool) or rq < 0:
            errors.append(f"progression.json: difficulty '{d.get('id')}' needs reliquias (whole number >= 0, P3-16)")
        fq = d.get("fragmentos")
        if not isinstance(fq, int) or isinstance(fq, bool) or fq < 0:
            errors.append(f"progression.json: difficulty '{d.get('id')}' needs fragmentos (whole number >= 0, P6-05)")
    if not prog.get("difficulties"):
        errors.append("progression.json: no difficulties")
    # P3-16/P3-18/P3-21 building upgrades (data/upgrades.json, scripts/domain/building_upgrades.gd).
    up = load(DATA / "upgrades.json") or {}
    up_effects = {"casa_comunal": {"rank_cap", "rank_discount"},
                  "iglesia": {"relief_bonus", "cost_discount", "extra_slots"},
                  "cantina": {"relief_bonus", "cost_discount", "extra_slots"},
                  "guardabosques": {"camp_extra_class_skills", "lesson_discount"},
                  "feria": {"extra_stock", "cost_discount", "late_gear"},
                  "taller": {"weapon_rank_cap", "armor_rank_cap", "cost_discount", "extra_gear_stock", "late_gear"},
                  # P6-50: the Terminal, the Clínica (and the EBAIS) and the Pulpería.
                  "terminal": {"extra_recruits", "roster_cap", "recruit_level"},
                  "clinica": {"cost_discount", "heal_discount", "extra_treatments"},
                  "pulperia": {"extra_inventory", "cost_discount"}}
    fractions = {"rank_discount", "cost_discount", "lesson_discount", "relief_bonus", "heal_discount"}
    whole = {"extra_recruits", "roster_cap", "recruit_level", "extra_treatments", "extra_inventory", "late_gear",
             "extra_slots", "extra_stock", "extra_gear_stock", "camp_extra_class_skills"}
    max_rank = int(prog.get("skill_ranks", {}).get("max_rank", 5))
    ub = up.get("buildings")
    if not isinstance(ub, dict) or not ub:
        errors.append("upgrades.json: needs buildings {building: [tracks]}")
        ub = {}
    seen_tracks = set()
    for bid, tlist in ub.items():
        if bid not in up_effects:
            errors.append(f"upgrades.json: unknown building '{bid}' (known: {sorted(up_effects)})")
            continue
        effs = [t.get("effect") for t in tlist]
        if len(effs) != len(set(effs)):
            errors.append(f"upgrades.json: '{bid}' uses an effect twice")
        for t in tlist:
            tid, eff = t.get("id"), t.get("effect")
            where = f"upgrades.json: {bid}.{tid}"
            if not tid or tid in seen_tracks:
                errors.append(f"{where}: needs a unique id")
            seen_tracks.add(tid)
            if eff not in up_effects[bid]:
                errors.append(f"{where}: effect '{eff}' does not apply to {bid} ({sorted(up_effects[bid])})")
            if not t.get("name") or not t.get("desc"):
                errors.append(f"{where}: needs name and desc (Spanish)")
            lv = t.get("levels")
            base = t.get("base")
            if not isinstance(lv, list) or not lv or not isinstance(base, (int, float)):
                errors.append(f"{where}: needs base and a non-empty levels list")
                continue
            vals = [base] + [x.get("value") for x in lv]
            if any(not isinstance(v, (int, float)) for v in vals) or vals != sorted(vals) or len(set(vals)) != len(vals):
                errors.append(f"{where}: values must rise from base, level by level")
                continue
            for x in lv:
                if not isinstance(x.get("reliquias"), int) or x["reliquias"] < 0 or not isinstance(x.get("colones"), int) or x["colones"] < 0:
                    errors.append(f"{where}: each level needs reliquias and colones (whole numbers >= 0)")
                if "fragmentos" in x and (not isinstance(x["fragmentos"], int) or isinstance(x["fragmentos"], bool) or x["fragmentos"] < 0):
                    errors.append(f"{where}: fragmentos must be a whole number >= 0 (P6-05)")
            if eff in fractions and not all(0 <= v <= 1 for v in vals):
                errors.append(f"{where}: {eff} values are fractions 0-1")
            if eff in whole and not all(isinstance(v, int) and not isinstance(v, bool) and v >= 0 for v in vals):
                errors.append(f"{where}: {eff} values are whole numbers >= 0")
            if eff == "roster_cap" and not (vals[0] >= 8 and vals[-1] <= 60):  # structural sanity: 2-15 parties of beds
                errors.append(f"{where}: roster_cap must start at 8 or more (two parties) and stay at 60 or less")
            if eff == "recruit_level" and vals[-1] > int(prog.get("max_level", 6)):
                errors.append(f"{where}: recruit_level can't pass the highest Resolución")
            if eff == "rank_cap" and not (1 <= vals[0] and vals[-1] == max_rank):
                errors.append(f"{where}: rank_cap must start >= 1 and end at progression.json max_rank ({max_rank})")
            gear_max = ((load(DATA / "balance.json") or {}).get("taller") or {}).get("max_rank")
            if eff in ("weapon_rank_cap", "armor_rank_cap") and not (1 <= vals[0] and vals[-1] == gear_max):
                errors.append(f"{where}: {eff} must start >= 1 and end at balance.json taller.max_rank ({gear_max})")
    if not any(t.get("effect") == "roster_cap" for t in ub.get("terminal", [])):
        errors.append("upgrades.json: the terminal needs a roster_cap track (Dormitorios de Cuadrilla: the hacienda's beds, P6-50)")
    # Casa Comunal skill ranks (doc 02 §4, doc 04 §3.3); keys match skill_ranks.gd BONUS_KEYS.
    rank_keys = {"damage_min", "damage_max", "skill_accuracy", "skill_crit", "heal_min", "heal_max",
                 "stress_relief", "status_chance", "status_value", "status_mods"}
    sr = prog.get("skill_ranks", {})
    max_rank = int(sr.get("max_rank", 0))
    if max_rank < 2:
        errors.append("progression.json: skill_ranks.max_rank must be at least 2")
    costs = sr.get("costs", [])
    if len(costs) != max_rank + 1 or any(costs[r] <= costs[r - 1] for r in range(3, len(costs))) \
            or any(int(c) <= 0 for c in costs[2:]):
        errors.append("progression.json: skill_ranks.costs needs max_rank + 1 entries, rising and > 0 from rank 2")
    mres = sr.get("min_resolve", [])
    if len(mres) != max_rank + 1 or mres[2:] != sorted(mres[2:]) or any(not 0 <= int(m) <= 6 for m in mres):
        errors.append("progression.json: skill_ranks.min_resolve needs max_rank + 1 entries, non-decreasing, 0-6")
    for k in sr.get("per_rank", {}):
        if k not in rank_keys:
            errors.append(f"progression.json: skill_ranks.per_rank unknown key '{k}'")
    # Region levels (doc 05 §4): every region has one, Sótanos is the easiest.
    region_levels = {}
    for rp in sorted((DATA / "regions").glob("*.json")):
        rl = (load(rp) or {}).get("region_level")
        if not isinstance(rl, int) or rl < 0:
            errors.append(f"regions/{rp.name}: needs region_level (int >= 0)")
        else:
            region_levels[rp.stem] = rl
    if "sotanos" in region_levels and region_levels["sotanos"] != min(region_levels.values()):
        errors.append("regions: Sótanos must have the lowest region_level")
    # P7-07: a region's own per-tier enemy factors (scripts/domain/resolve_system.gd expedition).
    diff_ids = {d.get("id") for d in prog.get("difficulties", [])}
    for rp in sorted((DATA / "regions").glob("*.json")):
        dm = (load(rp) or {}).get("difficulty_mods")
        if dm is None:
            continue
        if not isinstance(dm, dict):
            errors.append(f"regions/{rp.name}: difficulty_mods must be an object (P7-07)")
            continue
        for did, mods in dm.items():
            if did.startswith("_"):
                continue
            if did not in diff_ids or not isinstance(mods, dict):
                errors.append(f"regions/{rp.name}: difficulty_mods '{did}' must be a difficulty id with an object (P7-07)")
                continue
            for k, v in mods.items():
                if k not in ("enemy_hp", "enemy_dmg", "enemy_stress") or not isinstance(v, (int, float)) or isinstance(v, bool) or not (0.5 <= v <= 2.0):
                    errors.append(f"regions/{rp.name}: difficulty_mods.{did}.{k} must be enemy_hp / enemy_dmg / enemy_stress with a factor from 0.5 to 2 (P7-07)")

    # Town events (docs/02 §12): known effect keys, valid references.
    te_raw = load(DATA / "town_events.json") or {}
    te_ids = set()
    item_map = {i.get("id"): i for i in (load(DATA / "items.json") or {}).get("items", [])}
    class_ids = {h.get("class_id") for h in (load(DATA / "heroes.json") or {}).get("heroes", [])}
    region_ids = {rp.stem for rp in (DATA / "regions").glob("*.json")}
    fx_keys = {"price_pct", "first_buy_pct", "sell_rate", "blocked_items", "closed", "service_pct", "relief_pct",
               "gift_colones", "gift_item", "idle_stress", "idle_cure_quebranto", "all_cure_quebranto",
               "idle_class_level", "add_recruits", "extra_recruits", "add_roster_free", "hire_veteran",
               "resurrect", "steal_items", "offer", "mission"}
    mission_keys = {"region", "xp_pct", "dmg_pct", "virtue_pct", "light_decay_pct", "loot_pct", "items_pct",
                    "firewood", "no_level_limits", "tough", "treasure", "quebranto_start_stress"}
    cats = {"consumable", "healing", "weapon", "armor", "accessory"}
    services = {"iglesia", "cantina", "ebais", "terminal", "pulperia_compra", "pulperia_venta", "taller_compra", "taller_venta", "feria_compra", "feria_venta", "casa_comunal", "clinica", "guardabosques"}
    # Item effects (owner 2026-11-19: every item says what it does): only keys the item card
    # describes (GameState.item_tooltip_parts); a new key needs a line there first.
    ITEM_EFFECT_KEYS = {"heal", "stress", "damage", "element", "light", "hp_risk", "cure", "cure_all", "applies"}
    for it in (load(DATA / "items.json") or {}).get("items", []):
        for k in (it.get("effects") or {}):
            if k not in ITEM_EFFECT_KEYS:
                errors.append(f"items.json: '{it.get('id')}' effect '{k}' has no description in the item card (GameState.item_tooltip_parts)")
        if it.get("usable") not in ("equip", "curio") and not it.get("effects") and not it.get("scout"):
            errors.append(f"items.json: '{it.get('id')}' is usable but has no effects to describe")
    # Enemy drops (P5-10): exactly 3 different items that exist, each 0 < chance < 1, and the
    # three together leave most kills empty-handed (at most 0.8 before multipliers).
    for eid, en in (load(DATA / "enemies.json") or {}).get("enemies", {}).items():
        dr = en.get("drops")
        where = f"enemies.json: '{eid}' drops"
        if not isinstance(dr, list) or len(dr) != 3:
            errors.append(f"{where}: needs exactly 3 {{item, chance}}")
            continue
        ids = [d.get("item") for d in dr]
        if len(set(ids)) != 3:
            errors.append(f"{where}: the 3 items must be different")
        for d in dr:
            if d.get("item") not in item_map:
                errors.append(f"{where}: unknown item '{d.get('item')}'")
            elif item_map[d.get("item")].get("cursed"):
                errors.append(f"{where}: '{d.get('item')}' is cursed (only the Feria Nocturna sells those, P3-05b)")
            elif "fragmentos" in item_map[d.get("item")]:
                errors.append(f"{where}: '{d.get('item')}' is infernal gear (only the Fragua Infernal / Puesto de Medianoche sell it, P6-50)")
            c = d.get("chance")
            if not isinstance(c, (int, float)) or not 0 < c < 1:
                errors.append(f"{where}: chance must be between 0 and 1 ({d.get('item')})")
        if sum(float(d.get("chance", 0)) for d in dr) > 0.8:
            errors.append(f"{where}: the three chances add up to more than 0.8")
    # Long-range hero skills (owner 2026-11-19): a skill used from position 3 or 4 that reaches
    # position 3 or 4 is ranged, and ranged skills reach every enemy position (1-4).
    for where, sk in skill_views:
        use, tgt = sk.get("use_ranks") or [], sk.get("target_ranks") or []
        if any(r in (3, 4) for r in use) and any(r in (3, 4) for r in tgt) and sorted(tgt) != [1, 2, 3, 4]:
            errors.append(f"{where} is long-range (used from and reaching position 3/4) but target_ranks is {tgt}, not 1-4")
    # Town view (P4-17): one building per hub service, with its cut-out picture.
    town = load(DATA / "town.json") or {}
    town_ids = set()
    if not (ROOT / str(town.get("background", "")).replace("res://", "")).exists():
        errors.append("town.json: background file missing")
    for b in town.get("buildings", []):
        bid = b.get("id")
        where = f"town.json: '{bid}'"
        if bid in town_ids:
            errors.append(f"{where} duplicate id")
        town_ids.add(bid)
        for f in ("name", "text", "art", "x", "bottom", "height"):
            if f not in b:
                errors.append(f"{where} missing '{f}'")
        if not (ROOT / str(b.get("art", "")).replace("res://", "")).exists():
            fallback = b.get("art_fallback")
            if not fallback or not (ROOT / str(fallback).replace("res://", "")).exists():
                errors.append(f"{where} art file missing ({b.get('art')})")
        for c in list(b.get("closed_by", [])) + list(b.get("note_by", {}).keys()):
            if c not in services:
                errors.append(f"{where} unknown service '{c}'")
    if town_ids != {"iglesia", "casa_comunal", "clinica", "terminal", "taller", "pulperia", "cantina", "guardabosques", "feria", "cementerio"}:
        errors.append("town.json: needs exactly the 10 hub buildings (iglesia, casa_comunal, clinica, terminal, taller, pulperia, cantina, guardabosques, feria, cementerio)")
    for ev in te_raw.get("events", []):
        eid = ev.get("id")
        where = f"town_events.json: '{eid}'"
        if eid in te_ids:
            errors.append(f"{where} duplicate id")
        te_ids.add(eid)
        for f in ("name", "text", "kind", "category", "dd"):
            if not ev.get(f):
                errors.append(f"{where} missing '{f}'")
        # Event card picture (P4-28): assets/events/<id>.png, made from art_manifest `event_<id>`.
        if eid and not (ROOT / "assets" / "events" / f"{eid}.png").exists():
            errors.append(f"{where} no picture assets/events/{eid}.png (tools/art_manifest.json 'event_{eid}')")
        if ev.get("kind") not in ("positive", "negative", "special"):
            errors.append(f"{where} invalid kind")
        fx = ev.get("effects", {})
        if not fx:
            errors.append(f"{where} has no effects")
        for k in fx:
            if k not in fx_keys:
                errors.append(f"{where} unknown effect '{k}'")
        for grp in ("price_pct", "first_buy_pct", "sell_rate"):
            for k in fx.get(grp, {}):
                if k not in cats:
                    errors.append(f"{where} {grp}: unknown category '{k}'")
        for c in fx.get("closed", []) + list(fx.get("service_pct", {})):
            if c not in services:
                errors.append(f"{where} unknown service '{c}'")
        for iid in fx.get("blocked_items", []):
            if iid not in item_map:
                errors.append(f"{where} blocks unknown item '{iid}'")
        if fx.get("gift_item") and fx["gift_item"] not in ("weapon", "armor", "accessory"):
            errors.append(f"{where} gift_item must be weapon/armor/accessory")
        for k in ("idle_class_level",):
            if k in fx and fx[k] not in class_ids:
                errors.append(f"{where} unknown class '{fx[k]}'")
        if "add_recruits" in fx and fx["add_recruits"].get("class") not in class_ids:
            errors.append(f"{where} add_recruits: unknown class")
        m = fx.get("mission", {})
        for k in m:
            if k not in mission_keys:
                errors.append(f"{where} unknown mission key '{k}'")
        if m.get("region") and m["region"] not in region_ids:
            errors.append(f"{where} unknown region '{m['region']}'")
        req = ev.get("requires", {})
        for k, v in (req.items() if isinstance(req, dict) else []):
            if k == "cleared":
                if v not in region_ids:
                    errors.append(f"{where} requires.cleared: unknown region '{v}'")
            elif k not in ("graveyard", "inventory", "quebrantos", "quebrantos_in_party") or not isinstance(v, int):
                errors.append(f"{where} requires: unknown condition '{k}' (or not a number)")
    # P6-30: one town event per region boss, drawn only after that region is cleared.
    boss_events = {ev.get("requires", {}).get("cleared") for ev in te_raw.get("events", []) if isinstance(ev.get("requires"), dict)}
    final_regions = {r.get("id") for r in (load(DATA / "regions.json") or {}).get("regions", []) if r.get("final")}
    for rid in sorted(region_ids - boss_events - final_regions):
        errors.append(f"town_events.json: region '{rid}' has no event with requires.cleared (P6-30: one per region boss)")
    if not 0 <= int(te_raw.get("chance_pct", -1)) <= 100:
        errors.append("town_events.json: chance_pct must be 0-100")

    # Quirks and diseases (P3-06, doc 02 §6).
    qraw = load(DATA / "quirks.json") or {}
    qids = set()
    kinds_count = Counter()
    for q in qraw.get("quirks", []):
        qw = f"quirks.json: '{q.get('id')}'"
        if q.get("id") in qids:
            errors.append(f"{qw} duplicate id")
        qids.add(q.get("id"))
        if q.get("kind") not in ("positive", "negative", "disease"):
            errors.append(f"{qw} kind must be positive | negative | disease")
        kinds_count[q.get("kind")] += 1
        if not q.get("name") or not q.get("desc"):
            errors.append(f"{qw} needs name and desc")
        mods = q.get("mods") or {}
        for mk, mv in mods.items():
            if mk not in stat_keys or not isinstance(mv, int):
                errors.append(f"{qw} unknown stat or non-integer '{mk}'")
        for b in q.get("refuses", []):
            if b not in ("iglesia", "cantina"):
                errors.append(f"{qw} refuses unknown building '{b}'")
        if not mods and not q.get("refuses"):
            errors.append(f"{qw} does nothing (needs mods or refuses)")
        score = sum(-v if mk == "stress_pct" else v for mk, v in mods.items())
        if q.get("kind") == "positive" and (score <= 0 or q.get("refuses")):
            errors.append(f"{qw} is positive but its mods don't help")
        if q.get("kind") in ("negative", "disease") and score > 0:
            errors.append(f"{qw} is {q.get('kind')} but its mods help")
    for k in ("positive", "negative", "disease"):
        if kinds_count[k] < 1:
            errors.append(f"quirks.json: needs at least one {k} quirk")

    # Iglesia Vieja + Cantina activities (doc 02 §7, P3-03).
    ha_raw = load(DATA / "hub_activities.json") or {}
    side_kinds = {"buff", "debuff", "lose_colones", "gain_colones", "lose_item", "extra_week", "stress"}

    def is_range(v):
        return isinstance(v, list) and len(v) == 2 and all(isinstance(x, int) and x >= 0 for x in v) and v[0] <= v[1]

    bids = [b.get("id") for b in ha_raw.get("buildings", [])]
    if sorted(bids) != ["cantina", "iglesia"]:
        errors.append("hub_activities.json: needs exactly the buildings 'iglesia' and 'cantina'")
    for bld in ha_raw.get("buildings", []):
        bw = f"hub_activities.json: '{bld.get('id')}'"
        if not bld.get("name"):
            errors.append(f"{bw} needs a name")
        acts = bld.get("activities", [])
        if len(acts) != 3:
            errors.append(f"{bw} needs 3 activities (doc 02 §7)")
        if len({a.get("id") for a in acts}) != len(acts):
            errors.append(f"{bw} duplicate activity ids")
        for act in acts:
            aw = f"{bw}.{act.get('id')}"
            if not act.get("name") or not act.get("text"):
                errors.append(f"{aw} needs name and text")
            if not isinstance(act.get("cost"), int) or act["cost"] < 0:
                errors.append(f"{aw} cost must be a whole number >= 0")
            if not isinstance(act.get("slots"), int) or act["slots"] < 1:
                errors.append(f"{aw} slots must be a whole number >= 1")
            if not is_range(act.get("relief")) or act["relief"][1] <= 0:
                errors.append(f"{aw} relief must be [min, max] with max > 0")
            sc = act.get("side_chance")
            if not isinstance(sc, (int, float)) or not 0 <= sc <= 1:
                errors.append(f"{aw} side_chance must be 0-1")
            if not act.get("side_effects"):
                errors.append(f"{aw} needs side_effects (doc 02 §7)")
            for se in act.get("side_effects", []):
                k = se.get("kind")
                sw = f"{aw} side effect '{k}'"
                if k not in side_kinds:
                    errors.append(f"{sw}: unknown kind")
                if not isinstance(se.get("weight"), int) or se["weight"] < 1:
                    errors.append(f"{sw}: weight must be a whole number >= 1")
                txt = se.get("text", "")
                need = 2 if k in ("lose_colones", "gain_colones", "lose_item", "stress") else 1
                if txt.count("%") != need:
                    errors.append(f"{sw}: text needs {need} placeholder(s) (hero name first)")
                if k in ("buff", "debuff"):
                    mods = se.get("mods") or {}
                    if not se.get("name") or not mods or not isinstance(se.get("fights"), int) or se["fights"] < 1:
                        errors.append(f"{sw}: needs name, mods and fights >= 1")
                    for mk in mods:
                        if mk not in buff_keys:
                            errors.append(f"{sw}: unknown stat '{mk}'")
                    score = sum(-v if mk == "stress_pct" else v for mk, v in mods.items())
                    if (score < 0) != (k == "debuff"):
                        errors.append(f"{sw}: mods don't match the kind (buff helps, debuff hurts)")
                if k in ("lose_colones", "gain_colones", "stress") and not is_range(se.get("amount")):
                    errors.append(f"{sw}: amount must be [min, max]")

    stress_src = (ROOT / "scripts/domain/stress_system.gd").read_text(encoding="utf-8")
    mental_ids = set()
    for const in ("AFFLICTIONS", "VIRTUDES"):
        line = next((l for l in stress_src.splitlines() if l.startswith(f"const {const}")), "")
        mental_ids |= set(x.strip(' "') for x in line.split("[", 1)[-1].rstrip("]").split(","))
    for mid, mods in statuses_raw.get("mental_mods", {}).items():
        if mid not in mental_ids:
            errors.append(f"statuses.json: mental_mods '{mid}' is not a Quebranto/Virtud")
        for mk in mods:
            if mk not in stat_keys | {"deathblow"}:
                errors.append(f"statuses.json: mental_mods '{mid}' unknown stat '{mk}'")
    heroes = as_id_map(load(heroes_path), "heroes", heroes_path)
    enemies = as_id_map(load(enemies_path), "enemies", enemies_path)

    # Heroes are men and women (owner 2026-11-19): >= 15 Tico names per sex, no name in two
    # places, a class name per sex and the sex the class's own art shows (base_sex).
    seen_names = {}
    for hid, h in heroes.items():
        if h.get("base_sex") not in ("m", "f"):
            errors.append(f"heroes.json: '{hid}' base_sex must be m | f (the sex its portrait shows)")
        cn = h.get("class_names") or {}
        if not cn.get("m") or not cn.get("f"):
            errors.append(f"heroes.json: '{hid}' needs class_names m and f")
        for sx in ("m", "f"):
            names = h.get(f"names_{sx}") or []
            if len(names) < 15:
                errors.append(f"heroes.json: '{hid}' needs at least 15 names_{sx} (has {len(names)})")
            for n in names:
                if n in seen_names:
                    errors.append(f"heroes.json: name '{n}' is in both {seen_names[n]} and {hid}")
                seen_names[n] = hid
        if "names" in h:
            errors.append(f"heroes.json: '{hid}' still has the old 'names' list (use names_m / names_f)")
        if h.get("role") not in ("warrior", "support"):
            errors.append(f"heroes.json: '{hid}' role must be warrior | support (starting party draw)")

    # Starting party (owner 2026-11-20): random classes, N warriors + M supports, no repeats.
    sp = (load(heroes_path) or {}).get("starter_party") or {}
    for role in ("warrior", "support"):
        want = sp.get(role)
        have = [hid for hid, h in heroes.items() if h.get("role") == role]
        if not isinstance(want, int) or want < 0 or want > len(have):
            errors.append(f"heroes.json: starter_party.{role} must be 0..{len(have)} (classes with that role)")
    if isinstance(sp.get("warrior"), int) and isinstance(sp.get("support"), int) and sp["warrior"] + sp["support"] != 4:
        errors.append("heroes.json: starter_party warrior + support must be 4 (a full party)")
    fixed = sp.get("fixed") or []
    if len(fixed) != 4 or len(set(fixed)) != 4 or any(f not in heroes for f in fixed):
        errors.append("heroes.json: starter_party.fixed must be 4 different class ids")

    # Class unlocks (P6-24, doc 03): 8 classes open from the start, the rest open from region
    # clears and/or a building upgrade level. The starting party comes from the open ones.
    reg_rows = (load(DATA / "regions.json") or {}).get("regions", [])
    reg_ids = {r.get("id") for r in reg_rows}
    up_tracks = {}
    for bid, tracks in ((load(DATA / "upgrades.json") or {}).get("buildings") or {}).items():
        for t in tracks if isinstance(tracks, list) else []:
            up_tracks[(bid, t.get("id"))] = len(t.get("levels", []))
    open_ids = []
    for hid, h in heroes.items():
        u = h.get("unlock")
        if not isinstance(u, dict):
            errors.append(f"heroes.json: '{hid}' needs unlock ({{}} = open from the start)")
            continue
        if not u:
            open_ids.append(hid)
            continue
        if set(u) - {"cleared", "cleared_any", "cleared_count", "upgrade"}:
            errors.append(f"heroes.json: '{hid}' unlock may use cleared / cleared_any / cleared_count / upgrade")
        for rid in list(u.get("cleared", [])) + list(u.get("cleared_any", [])):
            if rid not in reg_ids:
                errors.append(f"heroes.json: '{hid}' unlock names unknown region '{rid}'")
        cc = u.get("cleared_count", 0)
        if not isinstance(cc, int) or cc < 0 or cc > len(reg_ids):
            errors.append(f"heroes.json: '{hid}' unlock cleared_count must be 0..{len(reg_ids)}")
        if "upgrade" in u:
            up = u["upgrade"]
            key = (up.get("building"), up.get("track")) if isinstance(up, dict) else None
            if key not in up_tracks:
                errors.append(f"heroes.json: '{hid}' unlock upgrade names an unknown building/track")
            elif not isinstance(up.get("level"), int) or not 1 <= up["level"] <= up_tracks[key]:
                errors.append(f"heroes.json: '{hid}' unlock upgrade level must be 1..{up_tracks[key]}")
    if len(open_ids) != 8:
        errors.append(f"heroes.json: doc 03 wants 8 classes open from the start (unlock {{}}), found {len(open_ids)}")
    for f in fixed:
        if f in heroes and f not in open_ids:
            errors.append(f"heroes.json: starter_party.fixed class '{f}' is locked at the start")
    for role in ("warrior", "support"):
        n_open = sum(1 for hid in open_ids if heroes[hid].get("role") == role)
        if isinstance(sp.get(role), int) and n_open < sp[role]:
            errors.append(f"heroes.json: only {n_open} {role} classes are open at the start; starter_party.{role} wants {sp[role]}")

    # Owner rule (2026-11-07): one basic attack + 1-3 specials; one special magical or ailment.
    # P6-06: a boss's Veterano / Campeón variant must follow the same rules once merged.
    def merged_skills(en: dict, upto: str) -> list:
        out = [dict(x) for x in en.get("skills", [])]
        for tier in ("veterano", "campeon")[: ("veterano", "campeon").index(upto) + 1]:
            b = (en.get("tiers") or {}).get(tier) or {}
            out += [dict(x) for x in b.get("add_skills", [])]
            rep = b.get("replace_skills") or {}
            out = [dict(rep[x.get("id")]) if x.get("id") in rep else x for x in out]
        return out

    tier_views = []
    for eid, en in enemies.items():
        tier_views.append((eid, en, en.get("skills", [])))
        tiers = en.get("tiers")
        if tiers is None:
            continue
        if not isinstance(tiers, dict) or set(tiers) - {"veterano", "campeon"}:
            errors.append(f"enemies.json: '{eid}' tiers keys must be veterano / campeon")
            continue
        for tier, b in tiers.items():
            if not isinstance(b, dict) or set(b) - {"text", "add_skills", "replace_skills", "phases", "summon", "cycle", "telegraph", "status_resist", "prot"}:
                errors.append(f"enemies.json: '{eid}' tiers.{tier} has unknown keys")
                continue
            before = merged_skills(en, "veterano") if tier == "campeon" else en.get("skills", [])
            for old_id in (b.get("replace_skills") or {}):
                if old_id not in {x.get("id") for x in before}:
                    errors.append(f"enemies.json: '{eid}' tiers.{tier} replaces unknown skill '{old_id}'")
            cy_skill = (b.get("cycle") or {}).get("skill", (en.get("cycle") or {}).get("skill"))
            if cy_skill and cy_skill not in {x.get("id") for x in merged_skills(en, tier)}:
                errors.append(f"enemies.json: '{eid}' tiers.{tier} cycle skill is not one of its skills")
            for ph in b.get("phases", []):
                if not isinstance(ph, dict) or not isinstance(ph.get("at_hp_pct"), int) or not 1 <= ph["at_hp_pct"] <= 99:
                    errors.append(f"enemies.json: '{eid}' tiers.{tier} phases need at_hp_pct 1-99")
                else:
                    check_applies(f"enemies.json: '{eid}' tiers.{tier} phase", ph.get("self_applies"))
            tier_views.append((f"{eid} ({tier})", en, merged_skills(en, tier)))
    for eid, en, eskills in tier_views:
        basics = [x for x in eskills if x.get("basic")]
        specials = [x for x in eskills if not x.get("basic")]
        if len(basics) != 1:
            errors.append(f"enemies.json: '{eid}' needs exactly one basic attack (has {len(basics)})")
        if not 1 <= len(specials) <= 3:
            errors.append(f"enemies.json: '{eid}' needs 1-3 special abilities (has {len(specials)})")
        if specials and not any(x.get("type") == "magical" or x.get("applies") for x in specials):
            errors.append(f"enemies.json: '{eid}' needs a magical or ailment special")
        known_el = {"fuego", "hielo", "rayo", "agua", "tierra", "viento", "sagrado", "oscuridad"}
        if not en.get("elements"):
            errors.append(f"enemies.json: '{eid}' needs elemental affinities (owner rule)")
        cat_ids = {c["id"] for c in statuses_raw.get("resist_categories", [])}
        for st in (en.get("status_resist") or {}):
            if st not in ailments and st not in cat_ids:
                errors.append(f"enemies.json: '{eid}' resists unknown status '{st}'")
        for e in en.get("elements", {}):
            if e not in known_el:
                errors.append(f"enemies.json: '{eid}' has unknown element '{e}'")
        for x in eskills:
            if x.get("element") and x["element"] not in known_el:
                errors.append(f"enemies.json: '{eid}.{x.get('id')}' has unknown element")
            if x.get("type") not in ("physical", "magical"):
                errors.append(f"enemies.json: '{eid}.{x.get('id')}' has invalid type")
            check_applies(f"enemies.json: '{eid}.{x.get('id')}'", x.get("applies"))
            check_applies(f"enemies.json: '{eid}.{x.get('id')}' self", x.get("self_applies"))
            if not x.get("name"):
                errors.append(f"enemies.json: '{eid}.{x.get('id')}' has no name")

    def is_int(v) -> bool:
        return isinstance(v, int) and not isinstance(v, bool)

    # P6-04 hero engine keys (doc 03 nos. 11-16): self_move, after_move, multi-target attacks,
    # pierce_pct, vs_large_pct, on_kill, trinket_boost_pct, expedition_buff.
    def check_engine_keys(where: str, sk: dict) -> None:
        attack = sk.get("kind") == "attack"
        for k in ("self_move", "after_move", "pierce_pct", "vs_large_pct", "on_kill"):
            if k in sk and not attack:
                errors.append(f"{where}: {k} only on attacks")
        if sk.get("target") == "enemies" and (not attack or not sk.get("target_ranks")):
            errors.append(f"{where}: target 'enemies' needs kind attack and target_ranks")
        if "self_move" in sk:
            mv = sk["self_move"]
            if not is_int(mv) or mv == 0 or not -3 <= mv <= 3:
                errors.append(f"{where}: self_move must be a non-zero int in -3..3 (negative = forward)")
            elif not sk.get("use_ranks"):
                errors.append(f"{where}: self_move needs use_ranks")
            elif (mv < 0 and min(sk["use_ranks"]) == 1) or (mv > 0 and max(sk["use_ranks"]) == 4):
                errors.append(f"{where}: self_move can't move from every use_ranks position (lunge from 2+, retreat from 3-)")
        am = sk.get("after_move")
        if am is not None and not (isinstance(am, dict) and am and all(k in ("crit", "accuracy", "dmg_pct") and is_int(v) and v > 0 for k, v in am.items())):
            errors.append(f"{where}: after_move must be {{crit|accuracy|dmg_pct: int > 0}}")
        for k, lo, hi in (("pierce_pct", 1, 100), ("vs_large_pct", 1, 300), ("trinket_boost_pct", 1, 200)):
            if k in sk and not (is_int(sk[k]) and lo <= sk[k] <= hi):
                errors.append(f"{where}: {k} must be a whole number in {lo}..{hi}")
        ok = sk.get("on_kill")
        if ok is not None:
            if not isinstance(ok, dict) or not (set(ok) <= {"heal_min", "heal_max", "stress_relief", "marked_only"}) \
                    or not ("heal_min" in ok or "stress_relief" in ok):
                errors.append(f"{where}: on_kill needs heal_min/heal_max and/or stress_relief (+ marked_only)")
            elif "heal_min" in ok and not (is_int(ok["heal_min"]) and is_int(ok.get("heal_max", ok["heal_min"])) and 0 < ok["heal_min"] <= ok.get("heal_max", ok["heal_min"])):
                errors.append(f"{where}: on_kill heal_min..heal_max must be 0 < min <= max")
        if "trinket_boost_pct" in sk and (sk.get("kind") != "buff" or not is_int(sk.get("turns"))):
            errors.append(f"{where}: trinket_boost_pct only on buff skills, with turns")
        eb = sk.get("expedition_buff")
        if eb is not None:
            if sk.get("kind") == "attack":
                errors.append(f"{where}: expedition_buff only on support skills")
            if not isinstance(eb, dict) or not eb.get("name") or not eb.get("mods") or not is_int(eb.get("fights")) or eb["fights"] < 1:
                errors.append(f"{where}: expedition_buff needs name, mods and fights >= 1")
            else:
                for mk, mv in eb["mods"].items():
                    if mk not in buff_keys or not is_int(mv):
                        errors.append(f"{where}: expedition_buff unknown stat or non-integer '{mk}'")

    for where, sk in skill_views:
        if sk.get("kind") not in ("attack", "heal", "buff"):
            errors.append(f"{where} has invalid kind '{sk.get('kind')}'")
        if sk.get("target", "self") not in ("enemy", "enemies", "self", "ally", "party"):
            errors.append(f"{where} has invalid target '{sk.get('target')}'")
        check_applies(where, sk.get("applies"))
        check_applies(f"{where} self", sk.get("self_applies"))
        for c in sk.get("cure", []):
            if c not in status_defs:
                errors.append(f"{where} cures unknown status '{c}'")
        vf = sk.get("vs_family")
        if vf is not None and not (isinstance(vf, dict) and vf and all(f in ENEMY_FAMILIES and isinstance(v, int) and v > 0 for f, v in vf.items())):
            errors.append(f"{where} vs_family must be {{family: pct > 0}} with known families")
        if vf is not None and sk.get("kind") != "attack":
            errors.append(f"{where} vs_family only on attacks")
        check_engine_keys(where, sk)
        for k in sk.get("rank_bonus", {}):
            if k not in rank_keys:
                errors.append(f"{where} rank_bonus unknown key '{k}'")
    res_ids = {c["id"] for c in statuses_raw.get("resist_categories", [])}
    # Owner rule (2026-11-11): every class has its own skills, starting with its own basic
    # attack (the first skill, kind attack). No skill id is shared by two classes.
    skill_owner = {}
    for hid, hero in heroes.items():
        # P3-17 (owner 2026-11-23): 4 skills a recruit knows and brings, plus 3 to learn at the
        # Casa Comunal; every skill belongs to exactly one class.
        if len(hero.get("skill_ids", [])) != 4:
            errors.append(f"heroes.json: hero '{hid}' needs 4 skill_ids (has {len(hero.get('skill_ids', []))})")
        extra = hero.get("extra_skill_ids", [])
        if len(extra) != 3:
            errors.append(f"heroes.json: hero '{hid}' needs 3 extra_skill_ids (has {len(extra)})")
        for sid in extra:
            if sid not in skills:
                errors.append(f"heroes.json: hero '{hid}' references unknown extra skill '{sid}'")
            elif sid in hero.get("skill_ids", []):
                errors.append(f"heroes.json: hero '{hid}' lists '{sid}' in both skill_ids and extra_skill_ids")
        for sid in hero.get("skill_ids", []) + extra:
            if sid in skill_owner and skill_owner[sid] != hid:
                errors.append(f"heroes.json: skill '{sid}' is used by both '{skill_owner[sid]}' and '{hid}'")
            skill_owner.setdefault(sid, hid)
    for sid in skills:
        if sid not in skill_owner:
            errors.append(f"skills.json: '{sid}' belongs to no class (skill_ids or extra_skill_ids)")
    for where, sk in skill_views:
        if sk.get("element") and sk["element"] not in known_el:
            errors.append(f"{where} has unknown element '{sk['element']}'")
        if sk.get("element") and sk.get("kind") != "attack":
            errors.append(f"{where} element only on attacks")
        first = hero.get("skill_ids", [None])[0] if hero.get("skill_ids") else None
        if skills.get(first, {}).get("kind") != "attack":
            errors.append(f"heroes.json: hero '{hid}' must start with its basic attack (first skill, kind attack)")

    # Forced moves (P1-03b): move_target / shuffle_target only on skills that hit one unit on
    # the other side; status "resist" aliases must name a resist category.
    cat_ids_all = {c["id"] for c in statuses_raw.get("resist_categories", [])}
    for sid_, st_ in status_defs.items():
        if "resist" in st_ and st_["resist"] not in cat_ids_all:
            errors.append(f"statuses.json: '{sid_}' resist alias '{st_['resist']}' is not a resist category")

    def check_moves(where: str, x: dict, single: bool) -> None:
        if "move_target" in x:
            mt = x["move_target"]
            if not isinstance(mt, int) or isinstance(mt, bool) or mt == 0 or not -3 <= mt <= 3:
                errors.append(f"{where}: move_target must be a non-zero int in -3..3")
        if "shuffle_target" in x and not isinstance(x["shuffle_target"], bool):
            errors.append(f"{where}: shuffle_target must be true/false")
        if ("move_target" in x or x.get("shuffle_target")) and not single:
            errors.append(f"{where}: move_target/shuffle_target only on single-target skills that hit the other side")

    for where_, sk_ in skill_views:
        check_moves(where_, sk_, sk_.get("target") == "enemy")
    for eid_, en_ in enemies.items():
        for x in en_.get("skills", []):
            check_moves(f"enemies.json: '{eid_}.{x.get('id')}'", x, x.get("target", "single") not in ("party", "allies"))

    # Formation (P1-03a): battlefield positions 1-4 (1 = front). See scripts/domain/formation.gd.
    def positions_ok(v):
        return isinstance(v, list) and len(v) > 0 and all(isinstance(p, int) and 1 <= p <= 4 for p in v) \
            and len(set(v)) == len(v)

    for where, sk in skill_views:
        if not positions_ok(sk.get("use_ranks")):
            errors.append(f"{where} needs use_ranks (positions 1-4)")
        if sk.get("target") in ("enemy", "enemies") and not positions_ok(sk.get("target_ranks")):
            errors.append(f"{where} (enemy target) needs target_ranks (positions 1-4)")
        if sk.get("target") not in ("enemy", "enemies") and "target_ranks" in sk:
            errors.append(f"{where} has target_ranks but does not target an enemy")
    for hid, hero in heroes.items():
        if not positions_ok(hero.get("ranks")):
            errors.append(f"heroes.json: '{hid}' needs ranks (preferred positions 1-4)")
            continue
        # Never stuck: from one of its own positions the class can hit enemy position 1.
        if not any(skills.get(s, {}).get("kind") == "attack"
                   and set(skills[s].get("use_ranks", [])) & set(hero["ranks"])
                   and 1 in skills[s].get("target_ranks", [])
                   for s in hero.get("skill_ids", []) if s in skills):
            errors.append(f"heroes.json: '{hid}' has no attack that reaches enemy position 1 from its own positions")
    def _is_negative_status(a):
        return status_defs.get(a.get("status"), {}).get("kind") == "negative"

    # P2-04 enemy gimmicks (doc 05 §2.6); rules in scripts/combat/combat_controller.gd.
    for eid, en in enemies.items():
        where = f"enemies.json: '{eid}'"
        g = en.get("grudge")
        if g is not None and not (isinstance(g.get("dmg_pct"), int) and g["dmg_pct"] > 0 and isinstance(g.get("max"), int) and g["max"] >= 1):
            errors.append(f"{where} grudge needs dmg_pct > 0 and max >= 1")
        # P6-03 (doc 05 §2): every enemy belongs to a family; large ones take two positions;
        # phases trigger once at a PV threshold and may bring mirror images.
        if en.get("family") not in ENEMY_FAMILIES:
            errors.append(f"{where} family must be one of {sorted(ENEMY_FAMILIES)}")
        if "size" in en and en["size"] not in (1, 2):
            errors.append(f"{where} size must be 1 or 2")
        if "illusion" in en:
            errors.append(f"{where} illusion is set by mirror images at run time, not in data")
        for ph in en.get("phases", []) if isinstance(en.get("phases", []), list) else [None]:
            if not isinstance(ph, dict) or not isinstance(ph.get("at_hp_pct"), int) or not 1 <= ph["at_hp_pct"] <= 99:
                errors.append(f"{where} phases need at_hp_pct 1-99")
                continue
            phase_keys = {"at_hp_pct", "text", "self_applies", "prot", "clones", "light", "shuffle_party", "stress_party", "spawn"}
            if set(ph) - phase_keys:
                errors.append(f"{where} phase has unknown keys {sorted(set(ph) - phase_keys)}")
            # P6-42: phases that change the arena (Luz, the party's order, stress) or call more enemies.
            if "light" in ph and not (isinstance(ph["light"], int) and ph["light"] != 0):
                errors.append(f"{where} phase light must be a non-zero whole number (Luz change)")
            if "shuffle_party" in ph and ph["shuffle_party"] is not True:
                errors.append(f"{where} phase shuffle_party must be true when present")
            if "stress_party" in ph and not (isinstance(ph["stress_party"], int) and ph["stress_party"] > 0):
                errors.append(f"{where} phase stress_party must be a whole number > 0")
            if "spawn" in ph and not (isinstance(ph["spawn"], list) and 1 <= len(ph["spawn"]) <= 3 and all(x in enemies for x in ph["spawn"])):
                errors.append(f"{where} phase spawn must list 1-3 known enemy ids")
            check_applies(f"{where} phase", ph.get("self_applies"))
            cl = ph.get("clones")
            if cl is not None and not (isinstance(cl, dict) and isinstance(cl.get("count"), int) and 1 <= cl["count"] <= 3
                                       and isinstance(cl.get("hp_pct"), int) and 1 <= cl["hp_pct"] <= 100
                                       and isinstance(cl.get("stress_on_hit", 0), int) and cl.get("stress_on_hit", 0) >= 0):
                errors.append(f"{where} phase clones need count 1-3, hp_pct 1-100, stress_on_hit >= 0")
        # P6-42 final arc: a council (members react when one of them dies) and an objective enemy.
        co = en.get("council")
        if co is not None:
            if not (isinstance(co, dict) and co.get("id") and co.get("text") and isinstance(co.get("heal_pct", 0), int) and 0 <= co.get("heal_pct", 0) <= 100):
                errors.append(f"{where} council needs id, text and heal_pct 0-100")
            else:
                check_applies(f"{where} council", co.get("self_applies"))
                if sum(1 for o in enemies.values() if (o.get("council") or {}).get("id") == co["id"]) < 2:
                    errors.append(f"{where} council '{co['id']}' has no other member")
        if "ends_fight" in en and en["ends_fight"] is not True:
            errors.append(f"{where} ends_fight must be true when present")
        if "pack" in en and not (isinstance(en["pack"], int) and 2 <= en["pack"] <= 4):
            errors.append(f"{where} pack must be 2-4")
        if "on_hit_light" in en and not (isinstance(en["on_hit_light"], int) and en["on_hit_light"] < 0):
            errors.append(f"{where} on_hit_light must be a negative whole number")
        if "riposte_when_marked" in en and not isinstance(en["riposte_when_marked"], bool):
            errors.append(f"{where} riposte_when_marked must be true/false")
        # P2-05 bosses: summons, a skill on a beat, fleeing mini-bosses, anti-guard skills.
        sm = en.get("summon")
        if sm is not None and not (sm.get("id") in enemies and isinstance(sm.get("every"), int) and sm["every"] >= 1
                                   and isinstance(sm.get("max_alive"), int) and 1 <= sm["max_alive"] <= 3 and sm.get("text")
                                   and isinstance(sm.get("max_total"), int) and 1 <= sm["max_total"] <= 4):
            errors.append(f"{where} summon needs a known id, every >= 1, max_alive 1-3, max_total 1-4 (so the fight ends) and text")
        cy = en.get("cycle")
        if cy is not None and not (cy.get("skill") in {x.get("id") for x in en.get("skills", [])} and isinstance(cy.get("every"), int) and cy["every"] >= 2):
            errors.append(f"{where} cycle needs one of its own skills and every >= 2")
        if "flee_after" in en and not (isinstance(en["flee_after"], int) and en["flee_after"] >= 1):
            errors.append(f"{where} flee_after must be a whole number >= 1")
        for x in en.get("skills", []):
            if "vs_guard_pct" in x and not (isinstance(x["vs_guard_pct"], int) and x["vs_guard_pct"] > 0):
                errors.append(f"{where}.{x.get('id')} vs_guard_pct must be a whole number > 0")
            if "vs_stress_pct" in x and not (isinstance(x["vs_stress_pct"], int) and x["vs_stress_pct"] > 0):
                errors.append(f"{where}.{x.get('id')} vs_stress_pct must be a whole number > 0 (P6-12: +% damage per 50 target stress)")
        rf = en.get("reinforce")
        if rf is not None:
            if not (isinstance(rf.get("after_round"), int) and rf["after_round"] >= 1 and isinstance(rf.get("count"), int) and 1 <= rf["count"] <= 3):
                errors.append(f"{where} reinforce needs after_round >= 1 and count 1-3")
            if not rf.get("ids") or any(i not in enemies for i in rf.get("ids", [])):
                errors.append(f"{where} reinforce ids must be known enemies")
    for eid, en in enemies.items():
        if not positions_ok(en.get("ranks")):
            errors.append(f"enemies.json: '{eid}' needs ranks (preferred positions 1-4)")
        reach1 = False
        for x in en.get("skills", []):
            where = f"enemies.json: '{eid}.{x.get('id')}'"
            if "use_ranks" in x and not positions_ok(x["use_ranks"]):
                errors.append(f"{where} use_ranks must be positions 1-4")
            if x.get("target", "single") == "party":
                reach1 = reach1 or "use_ranks" not in x
                continue
            if x.get("target") == "allies":
                # P2-04: buffs allies in ally_ranks (no damage); doesn't count as reaching the heroes.
                if not positions_ok(x.get("ally_ranks")):
                    errors.append(f"{where} (allies) needs ally_ranks (positions 1-4)")
                if not x.get("applies") or any(_is_negative_status(a) for a in (x["applies"] if isinstance(x["applies"], list) else [x["applies"]])):
                    errors.append(f"{where} (allies) needs positive applies")
                continue
            if not positions_ok(x.get("target_ranks")):
                errors.append(f"{where} (single target) needs target_ranks (positions 1-4)")
            elif 1 in x["target_ranks"] and "use_ranks" not in x:
                reach1 = True
        # Never stuck: from any position, the enemy can hit the hero in position 1 (or everyone).
        if not reach1:
            errors.append(f"enemies.json: '{eid}' needs a skill usable anywhere that reaches hero position 1 (or a party skill)")
    for hid, hero in heroes.items():
        for k in hero.get("status_resist", {}):
            if k not in res_ids:
                errors.append(f"heroes.json: '{hid}' resists unknown category '{k}'")
        for sid in hero.get("skill_ids", []):
            if sid not in skills:
                errors.append(f"heroes.json: hero '{hid}' references unknown skill '{sid}'")
        # Owner rule (2026-11-07): every class has a skill that helps an ally or the party.
        if not any(skills.get(s, {}).get("target") in ("ally", "party") for s in hero.get("skill_ids", [])):
            errors.append(f"heroes.json: hero '{hid}' has no ally or party skill")
        # Camping (P3-07, owner 2026-11-19): 2 shared camp skills always; the class has 6
        # camp skills of its own, class_skills_per_camp of them drawn at every fogata.
        cids = hero.get("camp_skill_ids", [])
        if len(cids) != 2:
            errors.append(f"heroes.json: hero '{hid}' needs 2 shared camp_skill_ids (has {len(cids)})")
        for cid in cids:
            csk = camp_skills.get(cid)
            if csk is None:
                errors.append(f"heroes.json: hero '{hid}' references unknown camp skill '{cid}'")
            elif "*" not in csk.get("classes", []):
                errors.append(f"heroes.json: hero '{hid}' camp_skill_ids must be shared skills (classes \"*\"); '{cid}' is a class skill")
        own = [c for c in camp_skills.values() if hero.get("class_id") in c.get("classes", [])]
        if len(own) != 6:
            errors.append(f"camp_skills.json: class '{hero.get('class_id')}' needs 6 class camp skills (has {len(own)})")
        if not any(c.get("target") in ("ally", "others", "party") for c in own):
            errors.append(f"camp_skills.json: class '{hero.get('class_id')}' needs a camp skill that helps others")

    for region_path in sorted((DATA / "regions").glob("*.json")):
        rel = region_path.relative_to(ROOT)
        region = load(region_path)
        if region is None:
            continue
        gen = region.get("generator")
        if gen is not None:
            for key in ("enemy_pool", "elite_pool"):
                for eid in gen.get(key, []):
                    if eid not in enemies:
                        errors.append(f"{rel}: generator.{key} references unknown enemy '{eid}'")
            boss = gen.get("boss_enemy_id")
            if boss not in enemies:
                errors.append(f"{rel}: generator.boss_enemy_id '{boss}' is not an enemy")
            lo, hi = (gen.get("rooms") or [0, 0])[:2]
            if not (3 <= lo <= hi):
                errors.append(f"{rel}: generator.rooms must be [min, max] with 3 <= min <= max")
            continue
        nodes = {}
        for n in region.get("nodes", []):
            nid = n.get("id")
            if not nid:
                errors.append(f"{rel}: node without id")
                continue
            if nid in nodes:
                errors.append(f"{rel}: duplicate node id '{nid}'")
            nodes[nid] = n
            if n.get("type") == "combat":
                eid = n.get("enemy_id", "")
                if eid not in enemies:
                    errors.append(f"{rel}: node '{nid}' references unknown enemy '{eid}'")
        for key in ("start_node", "objective_node"):
            if region.get(key) not in nodes:
                errors.append(f"{rel}: {key} '{region.get(key)}' is not a node")
        adj: dict[str, set] = {nid: set() for nid in nodes}
        for e in region.get("edges", []):
            a, b = e.get("from"), e.get("to")
            if a not in nodes or b not in nodes:
                errors.append(f"{rel}: edge {a}->{b} references a missing node")
                continue
            adj[a].add(b)
            adj[b].add(a)
        start = region.get("start_node")
        if start in nodes:
            seen = {start}
            q = deque([start])
            while q:
                cur = q.popleft()
                for nxt in adj[cur]:
                    if nxt not in seen:
                        seen.add(nxt)
                        q.append(nxt)
            for nid in nodes:
                if nid not in seen:
                    errors.append(f"{rel}: node '{nid}' unreachable from start")

    for png in sorted((ROOT / "assets").rglob("*.png")):
        meta = png.with_suffix(".metadata.json")
        if not meta.exists():
            warnings.append(f"{png.relative_to(ROOT)}: no .metadata.json (placeholder?)")
    # P8-04: press material (store screenshots, capsules) is committed too; every picture says
    # where it came from (a game screenshot and its tool, or the key art it was cut from).
    for png in sorted((ROOT / "docs" / "press").rglob("*.png")):
        meta = png.with_suffix(".metadata.json")
        if not meta.exists():
            errors.append(f"{png.relative_to(ROOT)}: no .metadata.json (press pictures need one)")
        else:
            try:
                kind = json.loads(meta.read_text(encoding="utf-8")).get("kind", "")
            except (ValueError, OSError):
                kind = ""
            if kind not in ("game_screenshot", "derived"):
                errors.append(f"{meta.relative_to(ROOT)}: 'kind' must be game_screenshot or derived")

    items_path = DATA / "items.json"
    items_raw = load(items_path)
    items = as_id_map(items_raw, "items", items_path)
    for iid, it in items.items():
        elements = set((items_raw or {}).get("elements", []))
        if it.get("usable") == "equip":
            if it.get("slot") not in ("weapon", "armor", "accessory"):
                errors.append(f"items.json: '{iid}' has invalid slot '{it.get('slot')}'")
            if it.get("element") and it["element"] not in elements:
                errors.append(f"items.json: '{iid}' has unknown element '{it['element']}'")
            for e in it.get("resist", {}):
                if e not in elements:
                    errors.append(f"items.json: '{iid}' resists unknown element '{e}'")
            res_cats = {c["id"] for c in statuses_raw.get("resist_categories", [])}
            for k in it.get("status_resist", {}):
                if k not in res_cats:
                    errors.append(f"items.json: '{iid}' resists unknown category '{k}'")
            check_applies(f"items.json: '{iid}' on_hit", it.get("on_hit"))
            check_applies(f"items.json: '{iid}' start_status", it.get("start_status"))
            for st in it.get("immune", []):
                if st not in ailments:
                    errors.append(f"items.json: '{iid}' immune to unknown ailment '{st}'")
            # P3-05b cursed trinkets: accessories with a strong bonus and a real drawback.
            if it.get("cursed"):
                bad = any(v < 0 for v in it.get("bonus", {}).values()) or any(v < 0 for v in it.get("status_resist", {}).values()) \
                    or any(v > 1 for v in it.get("resist", {}).values()) or bool(it.get("curse"))
                good = any(v > 0 for v in it.get("bonus", {}).values()) or any(v > 0 for v in it.get("status_resist", {}).values())
                if it.get("slot") != "accessory" or not bad or not good:
                    errors.append(f"items.json: cursed '{iid}' must be an accessory with a bonus and a drawback (a curse rule, a negative bonus or status resist, or an element weakness > 1)")
            # P9-51 curse rules: known keys with values that make sense, only on cursed trinkets.
            if "curse" in it:
                cu = it["curse"]
                if not it.get("cursed"):
                    errors.append(f"items.json: '{iid}' has a curse but is not cursed: true")
                if not isinstance(cu, dict) or not cu:
                    errors.append(f"items.json: '{iid}' curse must be {{rule: value}}")
                    cu = {}
                for k, v in cu.items():
                    kind = CURSE_RULE_KEYS.get(k)
                    if kind is None:
                        errors.append(f"items.json: '{iid}' unknown curse rule '{k}' (known: {sorted(CURSE_RULE_KEYS)})")
                    elif kind == "flag" and v is not True:
                        errors.append(f"items.json: '{iid}' curse.{k} must be true")
                    elif kind == "pos" and (not _is_int(v) or v < 1):
                        errors.append(f"items.json: '{iid}' curse.{k} must be a whole number >= 1")
                    elif kind == "neg_pct" and (not _is_int(v) or not -90 <= v <= -1):
                        errors.append(f"items.json: '{iid}' curse.{k} must be a whole % from -90 to -1")
            # P6-50 late gear: infernal pieces cost Fragmentos too; never cursed.
            if "fragmentos" in it:
                fr = it["fragmentos"]
                if not isinstance(fr, int) or isinstance(fr, bool) or fr < 1:
                    errors.append(f"items.json: '{iid}' fragmentos must be a whole number >= 1")
                if it.get("cursed"):
                    errors.append(f"items.json: '{iid}' can't be both cursed and infernal")
            continue
        fx = it.get("effects", {})
        if fx.get("element") and fx["element"] not in elements:
            errors.append(f"items.json: '{iid}' damage element '{fx['element']}' unknown")
        check_applies(f"items.json: '{iid}'", fx.get("applies"))
        for c in fx.get("cure", []):
            if c not in status_defs:
                errors.append(f"items.json: '{iid}' cures unknown status '{c}'")
        if "fragmentos" in it:
            errors.append(f"items.json: '{iid}' fragmentos is only for equipment (P6-50 late gear)")
        if it.get("usable") not in ("explore", "combat", "both", "curio"):
            errors.append(f"items.json: '{iid}' has invalid usable '{it.get('usable')}'")
        if it.get("target") not in ("ally", "party", "enemy", "none"):
            errors.append(f"items.json: '{iid}' has invalid target '{it.get('target')}'")
        if int(it.get("uses_per_node", 1)) < 1 or int(it.get("max_stack", 1)) < 1:
            errors.append(f"items.json: '{iid}' needs uses_per_node >= 1 and max_stack >= 1")
    for e in (items_raw or {}).get("starter_inventory", []):
        if e.get("id") not in items:
            errors.append(f"items.json: starter_inventory references unknown item '{e.get('id')}'")
    # P2-01 / P2-09: event outcomes (curios.json, traps.json) use one vocabulary
    # (GameState.apply_event_outcome); every key, status, stat and item must exist.
    outcome_keys = {"heal_party", "stress_party", "colones", "damage_random", "damage_party", "add_item",
                    "reveal_neighbors", "reveal_map", "random_equipment", "applies", "buff", "debuff",
                    "ambush", "weight", "text", "light", "stress_random", "reliquias", "fragmentos",
                    "shuffle_party", "send_back", "lose_hero"}

    def check_outcome(where: str, o) -> None:
        if not isinstance(o, dict):
            errors.append(f"{where}: outcome must be an object")
            return
        for k in o:
            if k not in outcome_keys:
                errors.append(f"{where}: unknown outcome key '{k}'")
        for k in ("light", "stress_random", "stress_party", "heal_party", "damage_random", "damage_party"):
            if k in o and not isinstance(o[k], int):
                errors.append(f"{where}: '{k}' must be a whole number")
        check_applies(where, o.get("applies"))
        for bk in ("buff", "debuff"):
            b = o.get(bk)
            if b is None:
                continue
            if not b.get("name") or not b.get("mods") or not isinstance(b.get("fights"), int) or b["fights"] < 1:
                errors.append(f"{where}: {bk} needs name, mods and fights >= 1")
            for mk in b.get("mods", {}):
                if mk not in buff_keys:
                    errors.append(f"{where}: unknown stat '{mk}' in {bk} mods")
        amb = o.get("ambush")
        if amb is not None and amb is not True and not (isinstance(amb, list) and len(amb) == 2 and 1 <= amb[0] <= amb[1] <= 4):
            errors.append(f"{where}: ambush must be true or [min, max] enemies (1-4)")
        add = o.get("add_item")
        if add is not None and add.get("id") not in items:
            errors.append(f"{where}: add_item references unknown item '{add.get('id')}'")

    # P6-02 region hazards (doc 05 §1): see scripts/domain/region_hazards.gd.
    for rp in sorted((DATA / "regions").glob("*.json")):
        hz_ids = set()
        for h in (load(rp) or {}).get("hazards", []):
            where = f"regions/{rp.name}: hazard '{h.get('id')}'"
            if not h.get("id") or h.get("id") in hz_ids:
                errors.append(f"{where}: needs a unique id")
            hz_ids.add(h.get("id"))
            if set(h) - {"id", "name", "text", "trigger", "chance_pct", "min_light", "max_light", "outcome", "enemy_applies", "ambush_pct"}:
                errors.append(f"{where}: unknown keys")
            if not h.get("name") or not h.get("text"):
                errors.append(f"{where}: needs name and text")
            trig = h.get("trigger")
            if trig not in ("move", "fight_start", "camp"):
                errors.append(f"{where}: trigger must be move / fight_start / camp")
            if not isinstance(h.get("chance_pct"), int) or not 1 <= h["chance_pct"] <= 100:
                errors.append(f"{where}: chance_pct must be 1-100")
            for lk in ("min_light", "max_light"):
                if lk in h and not (isinstance(h[lk], int) and 0 <= h[lk] <= 100):
                    errors.append(f"{where}: {lk} must be 0-100")
            if "outcome" in h:
                if trig == "camp":
                    errors.append(f"{where}: camp hazards use ambush_pct, not outcome")
                check_outcome(where, h["outcome"])
            if "enemy_applies" in h:
                if trig != "fight_start":
                    errors.append(f"{where}: enemy_applies only on fight_start hazards")
                check_applies(where, h["enemy_applies"])
            if trig == "camp" and not (isinstance(h.get("ambush_pct"), int) and h["ambush_pct"] > 0):
                errors.append(f"{where}: camp hazards need ambush_pct > 0")
            if trig in ("move", "fight_start") and not h.get("outcome") and not h.get("enemy_applies"):
                errors.append(f"{where}: does nothing (no outcome / enemy_applies)")

    curios_raw = load(DATA / "curios.json") or {}
    curio_ids = set()
    for c in curios_raw.get("curios", []):
        where = f"curios.json: '{c.get('id')}'"
        if c.get("id") in curio_ids:
            errors.append(f"{where}: duplicate id")
        curio_ids.add(c.get("id"))
        for f in ("name", "text"):
            if not c.get(f):
                errors.append(f"{where}: needs '{f}'")
        if c.get("key_item") and c["key_item"] not in items:
            errors.append(f"{where}: key_item '{c['key_item']}' is not an item")
        if c.get("key_item"):
            kos = c.get("key_outcomes") or ([c["key_outcome"]] if c.get("key_outcome") else [])
            for o in kos:
                check_outcome(where + " key_outcomes", o)
            if len(kos) < 2:
                errors.append(f"{where}: the key item option needs at least 2 key_outcomes (owner 2026-11-19: no fixed results)")
            if not c.get("key_text"):
                errors.append(f"{where}: key_item needs key_text")
        # Owner 2026-11-19: every option has at least 2 possible results.
        for ch in c.get("choices") or []:
            if len(ch.get("outcomes", [])) < 2:
                errors.append(f"{where}: choice '{ch.get('label')}' needs at least 2 outcomes")
        if c.get("blind") and len(c["blind"]) < 2:
            errors.append(f"{where}: the Examinar table needs at least 2 outcomes")
        # P2-02: a curio is either examined blind or a choice event (doc 07 §5), not both.
        choices = c.get("choices")
        if bool(choices) == bool(c.get("blind")):
            errors.append(f"{where}: needs either a blind outcome table or choices (not both)")
        for k, o in enumerate(c.get("blind", [])):
            check_outcome(f"{where} blind[{k}]", o)
            if not o.get("text"):
                errors.append(f"{where} blind[{k}]: needs text")
        if choices:
            if len(choices) < 2:
                errors.append(f"{where}: a choice event needs at least 2 choices")
            if all(ch.get("item") or ch.get("cost") for ch in choices):
                errors.append(f"{where}: at least one choice must be free (it is the way out)")
        for k, ch in enumerate(choices or []):
            cw = f"{where} choices[{k}]"
            if not ch.get("label") or not ch.get("outcomes"):
                errors.append(f"{cw}: needs label and outcomes")
            if ch.get("item") and ch["item"] not in items:
                errors.append(f"{cw}: item '{ch['item']}' is not an item")
            if "cost" in ch and (not isinstance(ch["cost"], int) or ch["cost"] < 1):
                errors.append(f"{cw}: cost must be a whole number >= 1")
            for j, o in enumerate(ch.get("outcomes", [])):
                check_outcome(f"{cw} outcomes[{j}]", o)
                if not o.get("text"):
                    errors.append(f"{cw} outcomes[{j}]: needs text")
    # P2-10: conditions for choice events, with a fallback curio when they fail.
    curio_map = {c.get("id"): c for c in curios_raw.get("curios", [])}
    for c in curios_raw.get("curios", []):
        req = c.get("requires")
        if req is None:
            continue
        where = f"curios.json: '{c.get('id')}' requires"
        if not isinstance(req, dict) or not req or any(k not in ("after_fight", "max_light", "min_light") for k in req):
            errors.append(f"{where}: only after_fight, max_light, min_light")
            continue
        if "after_fight" in req and req["after_fight"] is not True:
            errors.append(f"{where}: after_fight must be true")
        for k in ("max_light", "min_light"):
            if k in req and not (isinstance(req[k], int) and 0 <= req[k] <= 100):
                errors.append(f"{where}: {k} must be 0-100")
        fb = curio_map.get(c.get("fallback"))
        if fb is None or fb.get("requires") or fb.get("id") == c.get("id"):
            errors.append(f"{where}: needs a fallback curio without requires")
        if not c.get("missing_text"):
            errors.append(f"{where}: needs missing_text")
    traps_raw = load(DATA / "traps.json") or {}
    trap_ids = set()
    for k in ("disarm_min", "disarm_max", "disarm_relief", "careful_light", "careful_trigger_pct"):
        if not isinstance(traps_raw.get(k), int) or not 0 <= traps_raw[k] <= 100:
            errors.append(f"traps.json: '{k}' must be a whole number 0-100")
    for t in traps_raw.get("traps", []):
        where = f"traps.json: '{t.get('id')}'"
        if t.get("id") in trap_ids:
            errors.append(f"{where}: duplicate id")
        trap_ids.add(t.get("id"))
        for f in ("name", "text", "fail_text"):
            if not t.get(f):
                errors.append(f"{where}: needs '{f}'")
        if not isinstance(t.get("difficulty"), int) or not 0 <= t["difficulty"] <= 100:
            errors.append(f"{where}: difficulty must be a whole number 0-100")
        check_outcome(where + " effects", t.get("effects", {}))
    enemy_ids_all = set(enemies)
    # P6-30: at least 120 dungeon events (curios + traps), every one in some region's pool,
    # and each region draws from at least 25 of them.
    pooled = set()
    for rp in sorted((DATA / "regions").glob("*.json")):
        gen = (load(rp) or {}).get("generator") or {}
        pool = set(gen.get("curios", [])) | set(gen.get("traps", []))
        pooled |= pool
        if len(pool) < 25:
            errors.append(f"regions/{rp.name}: P6-30 wants at least 25 room events (curios + traps) in the pools, has {len(pool)}")
    if len(curio_ids | trap_ids) < 120:
        errors.append(f"curios.json + traps.json: P6-30 wants at least 120 dungeon events, has {len(curio_ids | trap_ids)}")
    for eid in sorted((curio_ids | trap_ids) - pooled):
        errors.append(f"curios/traps: '{eid}' is in no region's generator pool")
    for rp in sorted((DATA / "regions").glob("*.json")):
        reg = load(rp) or {}
        gen = reg.get("generator") or {}
        for cid in gen.get("curios", []):
            if cid not in curio_ids:
                errors.append(f"regions/{rp.name}: generator.curios references unknown curio '{cid}'")
        for tid in gen.get("traps", []):
            if tid not in trap_ids:
                errors.append(f"regions/{rp.name}: generator.traps references unknown trap '{tid}'")
        for sq in gen.get("squads", []):
            if not isinstance(sq, list) or not 1 <= len(sq) <= 4 or any(e not in enemy_ids_all for e in sq):
                errors.append(f"regions/{rp.name}: generator.squads entry {sq} must list 1-4 known enemies")
        if gen.get("squads") and not (isinstance(gen.get("squad_template_pct"), int) and 0 <= gen["squad_template_pct"] <= 100):
            errors.append(f"regions/{rp.name}: generator.squad_template_pct must be 0-100 when squads are listed")
        rm = gen.get("roaming")
        if rm is not None:
            diffs = {d.get("id") for d in (load(DATA / "progression.json") or {}).get("difficulties", [])}
            bc = rm.get("bounty_colones")
            if rm.get("enemy_id") not in enemy_ids_all or any(e not in enemy_ids_all for e in rm.get("escort", [])):
                errors.append(f"regions/{rp.name}: roaming enemy_id / escort must be known enemies")
            if not isinstance(rm.get("chance_pct"), dict) or any(k not in diffs or not 0 <= v <= 100 for k, v in rm["chance_pct"].items()):
                errors.append(f"regions/{rp.name}: roaming chance_pct must be {{difficulty id: 0-100}}")
            if not (isinstance(rm.get("move_every"), int) and rm["move_every"] >= 1) or not rm.get("encounter_text"):
                errors.append(f"regions/{rp.name}: roaming needs move_every >= 1 and encounter_text")
            if not (isinstance(bc, list) and len(bc) == 2 and 0 <= bc[0] <= bc[1]):
                errors.append(f"regions/{rp.name}: roaming bounty_colones must be [min, max]")
            if not enemies.get(rm.get("enemy_id"), {}).get("flee_after"):
                errors.append(f"regions/{rp.name}: the roaming mini-boss needs flee_after (doc 05 §3.2: it escapes if not killed fast)")
        if rp.stem == "sotanos" and len(gen.get("squads", [])) < 3:
            errors.append(f"regions/{rp.name}: P2-04 wants at least 3 mixed squads")
        if rp.stem == "sotanos" and len(set(gen.get("curios", [])) | set(gen.get("traps", []))) < 30:
            errors.append(f"regions/{rp.name}: P2-02 wants at least 30 room events (curios + traps) in the pools")
        for n in reg.get("nodes", []):
            if n.get("type") == "trap" and n.get("trap_id") not in trap_ids:
                errors.append(f"regions/{rp.name}: trap node '{n.get('id')}' needs a known trap_id")
    if "gallo_pinto" not in items:
        errors.append("items.json: 'gallo_pinto' is the food item (camp meal, travel hunger) and must exist")
    # P1-18, P5-02e: two recommended provision kits per region (the hub offers to buy what
    # either lacks): "short" for a run straight to the boss, "full" for exploring every room.
    for rp in sorted((DATA / "regions").glob("*.json")):
        kits = (load(rp) or {}).get("provisions", {})
        if not isinstance(kits, dict) or set(kits) != {"short", "full"}:
            errors.append(f"regions/{rp.name}: provisions must be {{\"short\": {{item_id: qty}}, \"full\": {{item_id: qty}}}}")
            continue
        for kit, prov in kits.items():
            if not isinstance(prov, dict) or not prov:
                errors.append(f"regions/{rp.name}: provisions.{kit} must be {{item_id: qty}}")
                continue
            for iid, qty in prov.items():
                if iid not in items:
                    errors.append(f"regions/{rp.name}: provisions.{kit} references unknown item '{iid}'")
                if not isinstance(qty, int) or qty < 1:
                    errors.append(f"regions/{rp.name}: provisions.{kit} '{iid}' needs a whole number >= 1")
        if isinstance(kits["short"], dict) and isinstance(kits["full"], dict):
            for iid, qty in kits["short"].items():
                if isinstance(qty, int) and isinstance(kits["full"].get(iid), int) and kits["full"][iid] < qty:
                    errors.append(f"regions/{rp.name}: provisions.full '{iid}' can't be less than provisions.short")
                if iid not in kits["full"]:
                    errors.append(f"regions/{rp.name}: provisions.full is missing '{iid}' from provisions.short")

    manifest_path = ROOT / "tools" / "art_manifest.json"
    manifest = load(manifest_path)
    if manifest:
        seen_ids: set = set()
        for a in manifest.get("assets", []):
            aid, out = a.get("id"), a.get("out", "")
            if aid in seen_ids:
                errors.append(f"art_manifest.json: duplicate id '{aid}'")
            seen_ids.add(aid)
            if not out.startswith("assets/"):
                errors.append(f"art_manifest.json: '{aid}' writes outside assets/ ({out})")
            elif not (ROOT / out).exists():
                warnings.append(f"art_manifest.json: '{aid}' not generated yet ({out})")

    check_balance(errors)
    check_domain_magic_numbers(errors)
    check_dice(errors)
    check_sfx(errors)
    check_region_list(errors)
    check_story(errors)
    validate_records.check(errors)
    validate_residents.check(errors)
    validate_accounts.check(errors)
    validate_town.check(errors)
    glossary_ids = check_glossary(errors)
    check_hints(errors, glossary_ids)
    check_telegraphs(errors, enemies, merged_skills)
    check_combos(errors)
    check_arenas(errors)
    check_barks(errors, set(classes_of_heroes()))
    check_modifiers(errors)
    check_curse_rules(errors)
    check_clauses(errors)
    check_item_sets(errors, items_raw, statuses_raw)
    check_specializations(errors, heroes, skills, statuses_raw)
    check_missions(errors, items, set(enemies), check_outcome)
    check_descent(errors, items)
    check_class_quests(errors, items, heroes, set(enemies), check_outcome)
    check_i18n(errors, warnings)
    check_fx(errors)
    fams = (load(DATA / "enemies.json") or {}).get("families", {})
    if set(fams) != ENEMY_FAMILIES or not all(isinstance(v, str) and v for v in fams.values()):
        errors.append(f"enemies.json: families must name exactly {sorted(ENEMY_FAMILIES)} in Spanish")

    for w in warnings:
        print(f"WARN  {w}")
    for e in errors:
        print(f"ERROR {e}")
    print(
        f"\n{len(heroes)} heroes, {len(skills)} skills, {len(enemies)} enemies, {len(items)} items, "
        f"{len(list((DATA / 'regions').glob('*.json')))} regions — "
        f"{len(errors)} error(s), {len(warnings)} warning(s)"
    )
    return 1 if errors else 0


# --- P9-10: data/missions.json (scripts/domain/missions.gd, scripts/state/mission_state.gd) ---
MISSION_EFFECTS = {"survey", "clue", "lure", "call", "rescue"}
MISSION_OPTION_KEYS = {"id", "label", "text", "item", "qty", "light", "effect", "outcome", "risk", "fight", "advance",
                       "pay_pct", "tally", "stay"}
QUEST_EFFECTS = {"hero", "unload"}
QUEST_OPTION_KEYS = {"ending", "if_took", "if_not", "pick"}
MISSION_RISK_KEYS = {"pct", "text", "outcome", "effect", "pay_pct", "advance", "fight"}


def check_missions(errors: list, items: dict, enemies: set, check_outcome) -> None:
    d = load(DATA / "missions.json")
    if not isinstance(d, dict):
        errors.append("missions.json: missing or invalid")
        return

    def whole(v, low=0) -> bool:
        return isinstance(v, int) and not isinstance(v, bool) and v >= low

    if not whole(d.get("offers", {}).get("per_week"), 1):
        errors.append("missions.json: offers.per_week must be a whole number >= 1")
    lengths = [l.get("id") for l in d.get("lengths", [])]
    if len(set(lengths)) != len(lengths) or not lengths:
        errors.append("missions.json: lengths need unique ids")
    if not any(l.get("min_week") == 1 for l in d.get("lengths", [])):
        errors.append("missions.json: one length must be on offer from week 1")
    for l in d.get("lengths", []):
        where = f"missions.json: length '{l.get('id')}'"
        r = l.get("rooms")
        if not (isinstance(r, list) and len(r) == 2 and whole(r[0], 8) and whole(r[1], r[0]) and r[1] <= 40):
            errors.append(f"{where}: rooms must be [min, max] from 8 to 40")
        for k in ("camps", "firewood", "elites", "min_combat", "extra_links", "reliquias", "item_pct"):
            if not whole(l.get(k)):
                errors.append(f"{where}: {k} must be a whole number >= 0")
        for k in ("min_far", "weight", "min_week"):
            if not whole(l.get(k), 1):
                errors.append(f"{where}: {k} must be a whole number >= 1")
        for k in ("xp_mult", "reward_mult", "provisions_mult"):
            if not isinstance(l.get(k), (int, float)) or l[k] <= 0:
                errors.append(f"{where}: {k} must be > 0")
        if not l.get("name"):
            errors.append(f"{where}: needs a name")

    # P9-98b: how much harder than a boss hunt's the enemies of an encargo are, per tier.
    tiers = {t.get("id") for t in (load(DATA / "progression.json") or {}).get("difficulties", [])}
    mods = d.get("difficulty_mods")
    if not isinstance(mods, dict) or not all(isinstance(m, dict) and m for m in mods.values()):
        errors.append("missions.json: difficulty_mods must be an object of {difficulty: {enemy_hp / enemy_dmg / enemy_stress: factor}}")
        mods = {}
    for did, m in mods.items():
        if did not in tiers:
            errors.append(f"missions.json: difficulty_mods '{did}' is not a difficulty")
        for k, v in m.items():
            if k not in ("enemy_hp", "enemy_dmg", "enemy_stress") or not isinstance(v, (int, float)) or isinstance(v, bool) or not (0.5 <= v <= 2.0):
                errors.append(f"missions.json: difficulty_mods.{did}.{k} must be enemy_hp / enemy_dmg / enemy_stress with a factor from 0.5 to 2")

    regions = {r["id"]: r for r in (load(DATA / "regions.json") or {}).get("regions", [])}
    regular = [rid for rid, r in regions.items() if not r.get("final")]
    flavor = d.get("regions", {})
    if set(flavor) != set(regular):
        errors.append(f"missions.json: regions must name exactly the regular regions {sorted(regular)}")
    ids = [t.get("id") for t in d.get("types", [])]
    if len(set(ids)) != len(ids) or "jefe" not in ids:
        errors.append("missions.json: types need unique ids and the boss hunt 'jefe'")
    if len(ids) - 1 < 1:
        errors.append("missions.json: needs a type besides the boss hunt")
    check_mission_types(errors, d.get("types", []), "missions.json", items, enemies, check_outcome, lengths, regular, flavor)


def check_mission_types(errors: list, types: list, file: str, items: dict, enemies: set, check_outcome, lengths: list,
                        regular: list, flavor: dict, story: bool = False) -> None:
    """The mission types of missions.json, and (`story`) the missions of class_quests.json (P9-30)."""
    fight_keys = {"pool", "count", "extra", "surprise", "text"} | ({"enemy_ids", "elite", "name"} if story else set())
    effects = MISSION_EFFECTS | (QUEST_EFFECTS if story else set())
    option_keys = MISSION_OPTION_KEYS | (QUEST_OPTION_KEYS if story else set())

    def whole(v, low=0) -> bool:
        return isinstance(v, int) and not isinstance(v, bool) and v >= low

    def per_length(where: str, v, low=1) -> None:
        if not isinstance(v, dict) or set(v) != set(lengths) or not all(whole(x, low) for x in v.values()):
            errors.append(f"{where}: needs a whole number >= {low} for each length {lengths}")

    def fight(where: str, f) -> None:
        if isinstance(f, dict) and "enemy_ids" in f and not set(f) - fight_keys:
            if not 1 <= len(f["enemy_ids"]) <= 4 or set(f["enemy_ids"]) - enemies or "pool" in f:
                errors.append(f"{where}: fight.enemy_ids must name 1-4 known enemies, without a pool")
        elif not isinstance(f, dict) or f.get("pool") not in ("enemy_pool", "elite_pool") or set(f) - fight_keys:
            errors.append(f"{where}: fight needs pool enemy_pool / elite_pool (and only count, extra, surprise, text)")
        elif not 1 <= f.get("count", 1) + f.get("extra", 0) <= 4 or f.get("surprise", "") not in ("", "party", "enemies"):
            errors.append(f"{where}: fight takes 1-4 enemies and surprise party / enemies")

    def effect(where: str, fx) -> None:
        if not isinstance(fx, dict) or not fx or set(fx) - effects:
            errors.append(f"{where}: effect must be one of {sorted(effects)}")
        elif "hero" in fx and (not isinstance(fx["hero"], dict) or not fx["hero"] or set(fx["hero"]) - {"stress", "damage", "heal"}
                               or not all(isinstance(v, int) for v in fx["hero"].values())):
            errors.append(f"{where}: effect.hero takes whole stress / damage / heal")

    for t in types:
        where = f"{file}: type '{t.get('id')}'"
        for k in ("name", "text", "objective", "tracker", "done_text"):
            if not t.get(k):
                errors.append(f"{where}: needs {k}")
        for iid in t.get("provisions", {}):
            if iid not in items:
                errors.append(f"{where}: provisions name unknown item '{iid}'")
        if t.get("id") == "jefe":
            continue
        if ("goal" in t) == ("goal_pct" in t):
            errors.append(f"{where}: needs either goal or goal_pct")
        per_length(f"{where} goal", t.get("goal", t.get("goal_pct")))
        if "goal_pct" in t and not all(whole(v, 1) and v <= 90 for v in t["goal_pct"].values()):
            errors.append(f"{where}: goal_pct may ask for at most 90% of the rooms")
        if "light_tax" in t:
            per_length(f"{where} light_tax", t["light_tax"])
        if "carry_slots" in t and not (whole(t["carry_slots"], 1) and t["carry_slots"] * max(t["goal"].values()) <= 12):
            errors.append(f"{where}: carry_slots must be >= 1 and leave half of the alforja free")
        fk = t.get("flavor")
        if fk:
            for rid in regular:
                rows = flavor.get(rid, {}).get(fk, [])
                if not rows or not all(r.get("name") and r.get("text") for r in rows):
                    errors.append(f"{where}: region '{rid}' needs '{fk}' rows with name and text")
                if fk == "presa" and not all(r.get("enemy_id") in enemies for r in rows):
                    errors.append(f"{where}: region '{rid}' hunts an unknown enemy")
        if any("%s" in t.get(k, "") for k in ("objective", "tracker")) and not fk:
            errors.append(f"{where}: %s in a text needs a flavor")
        pr = t.get("prey")
        if pr is not None:
            per_length(f"{where} prey clues", pr.get("clues"))
            per_length(f"{where} prey escort", pr.get("escort"), 0)
            for k in ("hp_pct", "move_every", "flee_after", "hurt_max_pct"):
                if not whole(pr.get(k), 1):
                    errors.append(f"{where}: prey {k} must be a whole number >= 1")
            trails = next((s["count"] for s in t.get("spots", []) if s.get("kind") == "rastro"), {})
            if any(trails.get(l, 0) < pr["clues"].get(l, 0) for l in lengths):
                errors.append(f"{where}: needs at least as many rastro rooms as clues")
        gu = t.get("guest")
        if gu is not None:
            for k in ("hp", "hit_pct", "carried_dmg_pct", "camp_heal_pct", "heal_pct", "death_stress", "leave_stress", "whole_min_pct", "whole_bonus_pct"):
                if not whole(gu.get(k), 1) or (k.endswith("_pct") and gu[k] > 100):
                    errors.append(f"{where}: guest {k} must be a whole number >= 1 (and a % at most 100)")
            if gu.get("heal_item") not in items or not gu.get("carry_mods") or not t.get("tracker_back"):
                errors.append(f"{where}: guest needs a heal_item, carry_mods and the type a tracker_back")
        ch = t.get("chase")
        if ch is not None:
            per_length(f"{where} chase max", ch.get("max"))
            if not any(whole(ch.get(k), 1) for k in ("per_carried", "per_move")) or not ch.get("text") \
                    or not (isinstance(ch.get("count"), list) and len(ch["count"]) == 2 and 1 <= ch["count"][0] <= ch["count"][1] <= 4):
                errors.append(f"{where}: chase needs per_carried or per_move, max, count [min, max] and text")
        kinds = {s.get("kind") for s in t.get("spots", [])}
        if kinds != set(t.get("rooms", {})):
            errors.append(f"{where}: every spot kind needs its rooms entry and the other way round")
        for s in t.get("spots", []):
            if s.get("count") != "goal":
                per_length(f"{where} spot '{s.get('kind')}' count", s.get("count"))
            if not 0 <= s.get("min_share", 0) <= 1:
                errors.append(f"{where}: min_share must be 0-1")
            for rid in regular:
                labels = flavor.get(rid, {}).get("labels", {}).get(s.get("kind"), [])
                if not labels or not all(isinstance(x, str) and x for x in labels):
                    errors.append(f"{where}: region '{rid}' needs labels for '{s.get('kind')}'")
        for kind, room in t.get("rooms", {}).items():
            rw = f"{where} room '{kind}'"
            if not room.get("name") or not room.get("text"):
                errors.append(f"{rw}: needs name and text")
            opts = room.get("options", [])
            if len(opts) < 2 or len({o.get("id") for o in opts}) != len(opts):
                errors.append(f"{rw}: needs at least 2 options with unique ids")
            if not any(not o.get("item") and not o.get("light") for o in opts):
                errors.append(f"{rw}: needs an option that costs no item and no Luz (nobody may get stuck)")
            for o in opts:
                ow = f"{rw} option '{o.get('id')}'"
                if set(o) - option_keys:
                    errors.append(f"{ow}: unknown keys {sorted(set(o) - option_keys)}")
                if not o.get("label") or not o.get("text"):
                    errors.append(f"{ow}: needs label and text")
                if o.get("item") and o["item"] not in items:
                    errors.append(f"{ow}: unknown item '{o['item']}'")
                if o.get("tally") and o["tally"].count("%d") != 1:
                    errors.append(f"{ow}: tally needs one %d")
                if "effect" in o:
                    effect(ow, o["effect"])
                if "outcome" in o:
                    check_outcome(ow, o["outcome"])
                if "fight" in o:
                    fight(ow, o["fight"])
                r = o.get("risk")
                if r is not None:
                    if set(r) - MISSION_RISK_KEYS or not whole(r.get("pct"), 1) or r["pct"] > 95 or not r.get("text"):
                        errors.append(f"{ow}: risk needs pct 1-95 and text, and only {sorted(MISSION_RISK_KEYS)}")
                    if "effect" in r:
                        effect(ow + " risk", r["effect"])
                    if "outcome" in r:
                        check_outcome(ow + " risk", r["outcome"])
                    if "fight" in r:
                        fight(ow + " risk", r["fight"])


# --- P9-30: data/class_quests.json (scripts/domain/class_quests.gd, scripts/state/quest_state.gd) ---
QUEST_CLASSES_PENDING: set = set()  # classes whose story is not written yet


def check_class_quests(errors: list, items: dict, heroes: dict, enemies: set, check_outcome) -> None:
    """One story per class: its mission (a mission type with plain numbers), both endings and their accessories."""
    quests = (load(DATA / "class_quests.json") or {}).get("quests", [])
    ids = [q.get("id") for q in quests]
    if len(set(ids)) != len(ids) or set(ids) | QUEST_CLASSES_PENDING != set(heroes) or set(ids) & QUEST_CLASSES_PENDING:
        errors.append(f"class_quests.json: needs one quest per class (missing or wrong: {sorted(set(heroes) ^ set(ids) ^ QUEST_CLASSES_PENDING)})")
    regular = [r["id"] for r in (load(DATA / "regions.json") or {}).get("regions", []) if not r.get("final")]
    lengths = {l["id"]: l for l in (load(DATA / "missions.json") or {}).get("lengths", [])}
    given: dict = {}
    for q in quests:
        where = f"class_quests.json: '{q.get('id')}'"
        n = q.get("length")
        if n not in lengths or q.get("region") not in regular:
            errors.append(f"{where}: needs a length of missions.json and a regular region")
            continue
        for k in ("text", "again"):
            if "{name}" not in str(q.get(k, "")):
                errors.append(f"{where}: {k} must name the hero ({{name}})")
        m = json.loads(json.dumps(q.get("mission", {})))
        kinds = m.get("rooms", {})
        steps = m.get("goal", 0)
        if not isinstance(steps, int) or steps < 2 or len(m.get("bullets", [])) != steps:
            errors.append(f"{where}: goal must be >= 2 with one bullet per step")
            continue
        # The same shape as missions.json (ClassQuests.all does this when the game loads).
        for k in ("goal", "light_tax"):
            if k in m:
                m[k] = {n: m[k]}
        for s in m.get("spots", []):
            s["count"] = {n: s.get("count", 1)}
        if "chase" in m:
            m["chase"]["max"] = {n: m["chase"]["max"]}
        for k in ("clues", "escort"):
            if "prey" in m:
                m["prey"][k] = {n: m["prey"][k]}
        m["id"] = q["id"]
        check_mission_types(errors, [m], "class_quests.json", items, enemies, check_outcome, [n], [q["region"]],
                            {q["region"]: {"labels": m.get("labels", {}), **m.get("flavors", {})}}, story=True)
        spots = {s["kind"]: s["count"][n] for s in m.get("spots", [])}
        if sum(spots.values()) > lengths[n]["rooms"][0] - 3 - lengths[n]["camps"]:
            errors.append(f"{where}: too many story rooms for a map of {lengths[n]['rooms'][0]} rooms")
        # The steps add up, and the last one is the room with the endings.
        made = sum(c for k, c in spots.items() if not kinds.get(k, {}).get("optional")) + ("prey" in m)
        if made != steps:
            errors.append(f"{where}: goal is {steps} but the rooms (and the prey) give {made} steps")
        option_ids = {o["id"] for r in kinds.values() for o in r.get("options", [])}
        if len(option_ids) != sum(len(r.get("options", [])) for r in kinds.values()):
            errors.append(f"{where}: option ids must be unique in the whole quest")
        found = {}
        # What the event panel and the card hold at the biggest text size (P7-04).
        for what, text, most in [("text", q.get("text", ""), 520)] + [(f"room '{k}'", r.get("text", ""), 420) for k, r in kinds.items()]:
            if len(text) > most:
                errors.append(f"{where}: {what} is {len(text)} characters long (at most {most})")
        for kind, r in kinds.items():
            if r.get("opens_at", 0) and not r.get("sealed_text"):
                errors.append(f"{where} room '{kind}': opens_at needs a sealed_text")
            free = []
            for o in r.get("options", []):
                ow = f"{where} option '{o['id']}'"
                gate = {o.get("if_took"), o.get("if_not")} - {None}
                if gate - option_ids:
                    errors.append(f"{ow}: if_took / if_not name an unknown option")
                rescue = "rescue" in o.get("effect", {})
                if not r.get("optional") and not o.get("advance") and not rescue and not o.get("stay"):
                    errors.append(f"{ow}: must advance (or stay, or rescue): otherwise the story can't be finished")
                if o.get("risk", {}).get("advance") is False:
                    errors.append(f"{ow}: a risk may not take the step away")
                if not o.get("item") and not o.get("light") and not gate and not o.get("stay"):
                    free.append(o["id"])
                if "ending" in o:
                    found[o["ending"]] = kind
                    if r.get("opens_at", 0) != steps - 1:
                        errors.append(f"{ow}: the endings belong in the last room (opens_at {steps - 1})")
                elif r.get("opens_at", 0) == steps - 1:
                    errors.append(f"{ow}: every way out of the last room is an ending")
            if not free:
                errors.append(f"{where} room '{kind}': needs an option always open (no item, Luz, condition or stay)")
        ends = q.get("endings", {})
        if set(found) != {"a", "b"} or set(ends) != {"a", "b"}:
            errors.append(f"{where}: needs the endings a and b, both reachable")
        for k, e in ends.items():
            if not e.get("text") or not e.get("after"):
                errors.append(f"{where} ending '{k}': needs text and after")
            it = items.get(e.get("item"), {})
            if it.get("class_only") != q["id"] or e["item"] in given:
                errors.append(f"{where} ending '{k}': item must be an accessory of its own with class_only '{q['id']}'")
            given[e.get("item")] = q["id"]
    for iid, it in items.items():
        if "class_only" not in it:
            continue
        if iid not in given:
            errors.append(f"items.json: '{iid}' is class_only but no story gives it")
        if it.get("slot") != "accessory" or it.get("price") != 0 or it.get("cursed") or it.get("set") or "fragmentos" in it:
            errors.append(f"items.json: '{iid}' class_only must be a plain accessory with price 0 (it is never sold)")


# --- P1-06: data/balance.json ------------------------------------------------------------
# Every key the code reads (scripts/domain/balance.gd paths) and what it may hold:
# "chance" 0-1, "pct" 0-100 points, "pos" > 0 number, "int>=0" whole number, "mult" > 0.
# Enemy families (doc 05 §2, P6-03).
ENEMY_FAMILIES = {"espantos", "culto", "bestias", "penados", "infernales"}

BALANCE_KEYS = {
    "combat.hit_base": "chance", "combat.hit_per_point": "chance", "combat.hit_min": "chance",
    "combat.hit_max": "chance", "combat.initiative_jitter": "int>=0", "combat.crit_cap": "chance",
    "combat.crit_mult": "mult", "combat.prot_cap": "pct", "combat.guard_mult": "chance",
    "combat.miss_stress": "int>=0", "combat.encarrerado_turns": "int>=0", "combat.enemy_base_crit": "pct",
    "combat.drag_round": "pos", "combat.drag_round_boss": "pos", "combat.drag_stress": "int>=0",
    "combat.drag_stress_step": "int>=0", "combat.retreat_chance": "chance", "combat.retreat_stress": "int>=0",
    "telegraph.power_pct": "int>=0",
    "arenas.chance": "chance",
    "accounts.listen_stress": "int>=0", "accounts.interest_pct": "pct", "accounts.interest_max": "pct",
    "accounts.name_map_share": "chance",
    "town.repaired_share": "chance", "town.thriving_share": "chance",
    "crits.party_relief": "int>=0", "crits.enemy_crit_stress": "int>=0",
    "death.base": "pct", "death.check_penalty": "int>=0", "death.collapse_penalty": "int>=0",
    "stress.resolve_threshold": "pos", "stress.colapso": "pos", "stress.colapso_survive": "int>=0",
    "stress.quebranto_chance": "chance", "stress.virtud_reset": "int>=0",
    "stress.stress_resist_min": "int", "stress.stress_resist_max": "pct", "stress.status_resist_cap": "pct",
    "afflictions.paranoia_refuse": "chance", "afflictions.cobardia_skip": "chance",
    "afflictions.cobardia_stress": "int>=0", "afflictions.ira_ciega_chance": "chance",
    "afflictions.ira_ciega_self_stress": "int>=0", "afflictions.bravata_chance": "chance",
    "afflictions.bravata_light": "int>=0", "afflictions.desesperanza_chance": "chance",
    "afflictions.desesperanza_stress": "int>=0", "afflictions.serenidad_mult": "mult",
    "afflictions.esperanza_relief": "int>=0", "afflictions.vigor_regen": "int>=0",
    "afflictions.abnegacion_chance": "chance",
    "enemies.boss_hp_mult": "mult", "enemies.elite_hp_mult": "mult",
    "hub.start_colones": "int>=0", "hub.sell_rate": "chance", "hub.heal_cost_per_hp": "int>=0",
    "hub.heal_min_cost": "int>=0", "hub.idle_stress_relief": "int>=0", "hub.idle_hp_relief_pct": "int>=0", "hub.skill_learn_cost": "int>=0",
    "upgrades.elite_reliquia_chance": "chance", "upgrades.veteran_recruit_chance": "chance", "fragmentos.roaming_kill": "int>=0",
    "camp.known_at_hire": "pos", "camp.learn_price": "int>=0", "camp.fix_price": "int>=0",
    "camp.shared_swap_price": "int>=0",
    "limits.inventory_slots": "pos", "limits.recruit_pool": "pos",
    "limits.graveyard_cap": "pos", "limits.expedition_log": "pos", "limits.hero_name_max": "pos", "specializations.min_level": "pos", "quests.min_level": "pos", "quests.retry_weeks": "pos", "cemetery.flowers_stress": "pos", "light.max": "pos", "light.snuff": "int>=0",
    "residents.new_per_week": "pos", "residents.wait_weeks": "pos",
    "hunger.every_moves": "pos", "hunger.hp_pct": "pct", "hunger.stress": "int>=0",
    "quirks.positive_chance": "chance", "quirks.negative_chance": "chance", "quirks.disease_chance": "chance",
    "quirks.max_positive": "pos", "quirks.max_negative": "pos",
    "quirks.recruit_positive_chance": "chance", "quirks.recruit_negative_chance": "chance",
    "drops.chance_mult.aprendiz": "mult", "drops.chance_mult.veterano": "mult", "drops.chance_mult.campeon": "mult",
    "drops.max_total_chance": "chance",
    "feria.stock_size": "pos", "feria.cheap_price": "int>=0", "feria.pricey_min_weight": "chance",
    "feria.full_stock_week": "pos", "feria.cursed_chance": "chance",
    "taller.stock_weapons": "pos", "taller.stock_armor": "pos", "taller.cheap_price": "int>=0",
    "taller.pricey_min_weight": "chance", "taller.full_stock_week": "pos",
    "taller.max_rank": "pos", "taller.top_rank_fragmentos": "int>=0", "taller.weapon_damage_per_rank": "int>=0",
    "taller.weapon_accuracy_per_rank": "int>=0", "taller.armor_prot_per_rank": "int>=0", "taller.armor_hp_per_rank": "int>=0",
    "scouting.max_pct": "pos",
    "bonds.fight_chance": "chance", "bonds.camp_chance": "chance", "bonds.max_per_hero": "pos",
    "bonds.pleito_chance": "chance", "bonds.pleito_chance_tense": "chance", "bonds.tense_stress": "pos",
    "bonds.compadres_accuracy": "int>=0", "bonds.compadres_dodge": "int>=0", "bonds.compadres_stress_pct": "int",
    "bonds.pleito_accuracy": "int", "bonds.pleito_dodge": "int", "bonds.pleito_stress_pct": "int>=0",
    "bonds.grief_stress": "int>=0", "bonds.camp_relief": "int>=0", "bonds.camp_sting": "int>=0",
    "bonds.care_ease_chance": "chance", "bonds.ease_one_chance": "chance", "bonds.cantina_chance": "chance",
}

# P1-17: every Luz tier needs these keys (numbers are percent points / stress; may be negative).
LIGHT_TIER_KEYS = ("id", "name", "min", "hero_accuracy", "enemy_dmg_pct", "enemy_crit", "stress_pct", "loot_pct",
                   "party_surprised_pct", "enemies_surprised_pct", "trap_pct", "move_stress",
                   "move_stress_all", "low")


def check_balance(errors: list) -> None:
    bal = load(DATA / "balance.json")
    if not bal:
        errors.append("balance.json: missing or invalid")
        return

    def get(path):
        node = bal
        for part in path.split("."):
            if not isinstance(node, dict) or part not in node:
                return None
            node = node[part]
        return node

    for path, kind in BALANCE_KEYS.items():
        v = get(path)
        num = isinstance(v, (int, float)) and not isinstance(v, bool)
        ok = num and {
            "chance": lambda x: 0 <= x <= 1,
            "pct": lambda x: 0 <= x <= 100,
            "pos": lambda x: x > 0,
            "int>=0": lambda x: x >= 0 and float(x).is_integer(),
            "int": lambda x: float(x).is_integer(),
            "mult": lambda x: x > 0,
        }[kind](v)
        if not ok:
            errors.append(f"balance.json: '{path}' must be {kind} (is {v!r})")
    if (get("combat.hit_min") or 0) >= (get("combat.hit_max") or 0):
        errors.append("balance.json: combat.hit_min must be below combat.hit_max")
    if not (0 < (get("stress.resolve_threshold") or 0) < (get("stress.colapso") or 0)):
        errors.append("balance.json: need 0 < stress.resolve_threshold < stress.colapso")
    if (get("stress.colapso_survive") or 0) >= (get("stress.colapso") or 0):
        errors.append("balance.json: stress.colapso_survive must be below stress.colapso")
    sp = get("death.stress_penalties")
    if not isinstance(sp, list) or not sp or any(not isinstance(p, list) or len(p) != 2 for p in sp) \
            or [p[0] for p in sp] != sorted(p[0] for p in sp):
        errors.append("balance.json: death.stress_penalties must be [[stress, points], ...] sorted by stress")
    sc = get("enemies.squad_hp_scale")
    if not isinstance(sc, list) or len(sc) != 5 or any(not isinstance(x, (int, float)) or x <= 0 for x in sc):
        errors.append("balance.json: enemies.squad_hp_scale needs 5 positive numbers (squad size 0-4)")
    # P3-06 Clínica prices (doc 04 §3.5): 3 resolve tiers; tier_levels: 2 rising resolve levels.
    tl = get("quirks.tier_levels")
    if not isinstance(tl, list) or len(tl) != 2 or tl != sorted(tl) or any(not isinstance(x, int) or not 1 <= x <= 6 for x in tl):
        errors.append("balance.json: quirks.tier_levels must be 2 rising resolve levels (1-6)")
    for k in ("remove_negative_cost", "positive_cost", "disease_cost"):
        v = get(f"quirks.{k}")
        if not isinstance(v, list) or len(v) != 3 or any(not isinstance(x, int) or x < 0 for x in v):
            errors.append(f"balance.json: quirks.{k} must be 3 whole prices (one per resolve tier)")
    # P3-14: EBAIS / Iglesia / Cantina price × this by resolve tier (one per tier, rising, from 1).
    rc = get("taller.rank_costs")
    if not isinstance(rc, list) or len(rc) != int(get("taller.max_rank") or 0) + 1 \
            or any(not isinstance(c, int) or c < 0 for c in rc) or rc[2:] != sorted(rc[2:]):
        errors.append("balance.json: taller.rank_costs needs max_rank + 1 whole numbers >= 0, rising from rank 2 (P3-05d)")
    # P9-11c: a bond helps (compadres) or hurts (pleito), a little: at most 2 points, 10% stress (doc 10 has the sim).
    for k, sign in (("compadres", 1), ("pleito", -1)):
        for stat, most in (("accuracy", 2), ("dodge", 2), ("stress_pct", 10)):
            v = (get(f"bonds.{k}_{stat}") or 0) * sign * (-1 if stat == "stress_pct" else 1)
            if not 0 <= v <= most:
                errors.append(f"balance.json: bonds.{k}_{stat} must {'help' if sign > 0 else 'hurt'} by at most {most}")
    tpm = get("hub.tier_price_mult")
    if not isinstance(tpm, list) or len(tpm) != 3 or tpm != sorted(tpm) or any(not isinstance(x, (int, float)) or x < 1 for x in tpm):
        errors.append("balance.json: hub.tier_price_mult must be 3 rising multipliers >= 1 (one per resolve tier)")
    dmg = get("afflictions.ira_ciega_damage")
    if not isinstance(dmg, list) or len(dmg) != 2 or dmg[0] > dmg[1] or dmg[0] < 0:
        errors.append("balance.json: afflictions.ira_ciega_damage must be [min, max]")
    tiers = get("light.tiers")
    if not isinstance(tiers, list) or not tiers:
        errors.append("balance.json: light.tiers must be a non-empty list")
    else:
        mins = [t.get("min") for t in tiers if isinstance(t, dict)]
        if mins != sorted(mins, reverse=True) or len(set(mins)) != len(mins) or mins[-1] != 0:
            errors.append("balance.json: light.tiers must be brightest first with distinct mins, the last at 0")
        for t in tiers:
            missing = [k for k in LIGHT_TIER_KEYS if k not in t]
            if missing:
                errors.append(f"balance.json: light tier '{t.get('id')}' is missing {missing}")
            elif not 0 <= t["party_surprised_pct"] + t["enemies_surprised_pct"] <= 100:
                errors.append(f"balance.json: light tier '{t['id']}' surprise chances must add up to 0-100")
    # Every Balance path used in scripts must be listed above (so it is checked).
    used = set()
    for gd in (ROOT / "scripts").rglob("*.gd"):
        used |= set(re.findall(r'BalanceScript\.(?:num|int_of|arr|value)\("([a-z_.]+)"\)', gd.read_text(encoding="utf-8")))
    arrays = {"death.stress_penalties", "enemies.squad_hp_scale", "afflictions.ira_ciega_damage", "light.tiers",
              "quirks.tier_levels", "hub.tier_price_mult", "taller.rank_costs"}
    for path in sorted(used - set(BALANCE_KEYS) - arrays):
        errors.append(f"balance.json: scripts read '{path}' but the validator doesn't check it (add it to BALANCE_KEYS)")


# Region list and unlocks (P6-01): data/regions.json lists every region file once, in
# campaign order; unlocks name known regions; the first region is open; every region is
# generated, names its boss, and its optional backgrounds exist.
def check_region_list(errors: list) -> None:
    raw = load(DATA / "regions.json")
    if raw is None:
        return
    rows = raw.get("regions", [])
    ids = [r.get("id") for r in rows]
    if len(set(ids)) != len(ids):
        errors.append("regions.json: duplicate region id")
    files = {rp.stem for rp in (DATA / "regions").glob("*.json")}
    for rp in sorted(files - set(ids)):
        errors.append(f"regions.json: data/regions/{rp}.json is not listed")
    if sum(1 for r in rows if r.get("final")) > 1:
        errors.append("regions.json: only one region can be final (P6-42)")
    if rows and rows[0].get("unlock"):
        errors.append("regions.json: the first region must be open from the start (unlock {})")
    for r in rows:
        rid = r.get("id")
        path = ROOT / str(r.get("path", "")).replace("res://", "")
        if not path.exists():
            errors.append(f"regions.json: '{rid}' path {r.get('path')} does not exist")
            continue
        reg = load(path) or {}
        if reg.get("region_id") != rid:
            errors.append(f"regions.json: '{rid}' file has region_id '{reg.get('region_id')}'")
        u = r.get("unlock", {})
        if not isinstance(u, dict) or set(u) - {"cleared", "cleared_any", "cleared_count", "story", "closed_by"}:
            errors.append(f"regions.json: '{rid}' unlock must use cleared / cleared_any / cleared_count / story / closed_by")
        elif any(k in u and not (isinstance(u[k], str) and u[k]) for k in ("story", "closed_by")):
            errors.append(f"regions.json: '{rid}' unlock story / closed_by must name a story flag")
        else:
            for other in list(u.get("cleared", [])) + list(u.get("cleared_any", [])):
                if other not in ids or other == rid:
                    errors.append(f"regions.json: '{rid}' unlock names unknown region '{other}'")
            if not isinstance(u.get("cleared_count", 0), int) or u.get("cleared_count", 0) < 0:
                errors.append(f"regions.json: '{rid}' cleared_count must be a whole number >= 0")
        if "final" in r and r["final"] is not True:
            errors.append(f"regions.json: '{rid}' final must be true when present")
        if "wip" in r and not isinstance(r["wip"], bool):
            errors.append(f"regions.json: '{rid}' wip must be true/false")
        if not reg.get("name") or not reg.get("boss_name"):
            errors.append(f"regions/{path.name}: needs name and boss_name")
        gen = reg.get("generator")
        if not isinstance(gen, dict):
            errors.append(f"regions/{path.name}: must be generated (a generator block), not a hand map")
        else:
            for key in ("enemy_pool", "elite_pool", "curios", "traps", "labels", "boss_enemy_id"):
                if not gen.get(key):
                    errors.append(f"regions/{path.name}: generator.{key} is missing or empty")
        for key in ("background", "combat_background"):
            if key in reg and not (ROOT / str(reg[key]).replace("res://", "")).exists():
                errors.append(f"regions/{path.name}: {key} {reg[key]} does not exist")


# In-game glossary (P7-03): data/glossary.json. Mirrors scripts/ui/glossary_card.gd's generated
# ids (status_<id>, element_<id>, family_<id>, dificultad_<id>, luz_<tier>, building_<id>) so
# every `see` link resolves and every status and element has an entry; {balance.path}
# placeholders must name a BALANCE_KEYS path.
GLOSSARY_GENERATORS = {"statuses", "elements", "families", "difficulties", "light", "buildings"}
GLOSSARY_ELEMENTS = {"fuego", "hielo", "rayo", "agua", "tierra", "viento", "sagrado", "oscuridad"}
GLOSSARY_PLACEHOLDER = re.compile(r"\{([a-z_]+(?:\.[a-z_]+)+)(%?)\}")


def check_glossary(errors: list) -> set:
    g = load(DATA / "glossary.json")
    if not isinstance(g, dict):
        errors.append("glossary.json: missing or invalid")
        return set()
    cats = g.get("categories")
    if not isinstance(cats, list) or not cats:
        errors.append("glossary.json: categories must be a non-empty list of {id, name}")
        return set()
    cat_ids = []
    for c in cats:
        if not isinstance(c, dict) or not c.get("id") or not isinstance(c.get("name"), str) or not c["name"]:
            errors.append(f"glossary.json: bad category {c!r} (needs id and a Spanish name)")
            continue
        cat_ids.append(c["id"])
    if len(set(cat_ids)) != len(cat_ids):
        errors.append("glossary.json: duplicate category id")
    gen = g.get("generated", {})
    if not isinstance(gen, dict) or set(gen) != GLOSSARY_GENERATORS:
        errors.append(f"glossary.json: generated must map exactly {sorted(GLOSSARY_GENERATORS)} to categories")
        gen = gen if isinstance(gen, dict) else {}
    for k, v in gen.items():
        if v not in cat_ids:
            errors.append(f"glossary.json: generated.{k} names unknown category '{v}'")

    # Generated ids, as glossary_card.gd builds them.
    generated = {}
    statuses = (load(DATA / "statuses.json") or {}).get("statuses", {})
    for sid, st in statuses.items():
        generated[f"status_{sid}"] = gen.get("statuses")
        if not (isinstance(st, dict) and st.get("name") and st.get("description")):
            errors.append(f"glossary: status '{sid}' needs a name and a description for its Glosario entry")
    gs_src = (ROOT / "scripts/autoload/game_state.gd").read_text(encoding="utf-8")
    m = re.search(r"const ELEMENT_NAMES := \{(.*?)\}", gs_src, re.S)
    if not m or set(re.findall(r'"([a-z]+)":', m.group(1))) != GLOSSARY_ELEMENTS:
        errors.append("glossary: GameState.ELEMENT_NAMES must name exactly the 8 elements the Glosario covers")
    el_text = g.get("element_text", {})
    if not isinstance(el_text, dict) or set(el_text) != GLOSSARY_ELEMENTS or not all(isinstance(v, str) and v for v in el_text.values()):
        errors.append(f"glossary.json: element_text needs a Spanish text for exactly {sorted(GLOSSARY_ELEMENTS)}")
    for el in GLOSSARY_ELEMENTS:
        generated[f"element_{el}"] = gen.get("elements")
    fam_text = g.get("family_text", {})
    if not isinstance(fam_text, dict) or set(fam_text) != ENEMY_FAMILIES or not all(isinstance(v, str) and v for v in fam_text.values()):
        errors.append(f"glossary.json: family_text needs a Spanish text for exactly {sorted(ENEMY_FAMILIES)}")
    for fam in ENEMY_FAMILIES:
        generated[f"family_{fam}"] = gen.get("families")
    for d in (load(DATA / "progression.json") or {}).get("difficulties", []):
        generated[f"dificultad_{d.get('id')}"] = gen.get("difficulties")
    for t in ((load(DATA / "balance.json") or {}).get("light", {}) or {}).get("tiers", []):
        generated[f"luz_{t.get('id')}"] = gen.get("light")
    for b in (load(DATA / "town.json") or {}).get("buildings", []):
        generated[f"building_{b.get('id')}"] = gen.get("buildings")

    def check_text(where: str, text) -> None:
        if not isinstance(text, str):
            errors.append(f"glossary.json: {where} must be text")
            return
        for m in GLOSSARY_PLACEHOLDER.finditer(text):
            path, pct = m.group(1), m.group(2)
            if path not in BALANCE_KEYS:
                errors.append(f"glossary.json: {where} names unknown balance key {{{path}}}")
            elif pct and BALANCE_KEYS[path] != "chance":
                errors.append(f"glossary.json: {where} {{{path}%}} is only for 0-1 chances")
        if re.search(r"\{[^}]*\}", GLOSSARY_PLACEHOLDER.sub("", text)):
            errors.append(f"glossary.json: {where} has a malformed {{placeholder}}")

    entries = g.get("entries")
    if not isinstance(entries, list):
        errors.append("glossary.json: entries must be a list")
        return set()
    hand = {}
    for e in entries:
        if not isinstance(e, dict) or not e.get("id"):
            errors.append(f"glossary.json: entry without id: {e!r}"[:160])
            continue
        eid = e["id"]
        if eid in hand:
            errors.append(f"glossary.json: duplicate entry id '{eid}'")
        hand[eid] = e
        extra = set(e) - {"id", "category", "title", "text", "bullets", "see"}
        if extra:
            errors.append(f"glossary.json: '{eid}' has unknown keys {sorted(extra)}")
        if eid in generated:
            # Adds to a generated entry: no category or title of its own.
            if "category" in e or "title" in e:
                errors.append(f"glossary.json: '{eid}' extends a generated entry; drop category / title")
        else:
            if e.get("category") not in cat_ids:
                errors.append(f"glossary.json: '{eid}' category must be one of {cat_ids}")
            if not isinstance(e.get("title"), str) or not e["title"]:
                errors.append(f"glossary.json: '{eid}' needs a title")
            if not isinstance(e.get("text"), str) or not e["text"].strip():
                errors.append(f"glossary.json: '{eid}' needs a text")
        check_text(f"'{eid}' text", e.get("text", ""))
        bullets = e.get("bullets", [])
        if not isinstance(bullets, list):
            errors.append(f"glossary.json: '{eid}' bullets must be a list")
            bullets = []
        for b in bullets:
            if isinstance(b, dict):
                if set(b) - {"text", "tone"} or b.get("tone", "") not in ("", "good", "bad"):
                    errors.append(f"glossary.json: '{eid}' bullet {b!r} must be text or {{text, tone: good|bad}}")
                check_text(f"'{eid}' bullet", b.get("text"))
            else:
                check_text(f"'{eid}' bullet", b)
    every = set(generated) | set(hand)
    for eid, e in hand.items():
        see = e.get("see", [])
        if not isinstance(see, list):
            errors.append(f"glossary.json: '{eid}' see must be a list of entry ids")
            continue
        for s in see:
            if s not in every:
                errors.append(f"glossary.json: '{eid}' see '{s}' is not an entry")
            elif s == eid:
                errors.append(f"glossary.json: '{eid}' sees itself")
    # Generated entries link to these hand entries (glossary_card.gd).
    for need in ("elementos", "lentes", "enemigos_grandes", "dificultad", "resolucion", "luz", "reliquias", "empujones"):
        if need not in hand:
            errors.append(f"glossary.json: generated entries link to '{need}'; keep that hand entry")
    # Every category has something to show.
    filled = {e.get("category") for eid, e in hand.items() if eid not in generated} | {v for v in generated.values()}
    for cid in cat_ids:
        if cid not in filled:
            errors.append(f"glossary.json: category '{cid}' has no entries")
    return every


# Tutorial hints (P7-02): data/hints.json. Unique ids, known triggers (each fired somewhere in
# scripts/ and each with a hint), Spanish title and text whose {balance.path} placeholders exist,
# and a "Ver en el Glosario" link that names a Glosario entry.
HINT_KEYS = {"id", "trigger", "title", "text", "glossary"}
HINT_MIN = 15
HINT_FIRE = re.compile(r'(?:HintCardScript\.(?:fire|inline)\([^,()]+,\s*|_hint\()"([a-z_]+)"\s*[,)]')


# P9-11: what the heroes say (data/barks.json, scripts/domain/barks.gd): known triggers that
# the game fires, known classes / Quebrantos / Virtudes, both sexes for a line that has one,
# short enough for the bubble, and pools big enough that no line repeats back to back.
BARK_KEYS = {"id", "trigger", "class", "sex", "affliction", "virtud", "bond", "text"}
BARK_TRIGGER_KEYS = {"priority", "chance", "who", "mood", "where"}
BARK_SETTINGS = {"cooldown_s", "gather_s", "urgent_priority", "recent", "class_weight", "mood_chance",
                 "read_base_s", "read_per_char_s", "read_floor_base_s", "read_floor_per_char_s"}
BARK_MAX = 60  # characters: one line across the heroes' half at the largest text size
BARK_CLASS_MIN = 5  # lines of its own per class and trigger, for a man and for a woman (owner 2026-12-26, P4-04d)
BARK_NAMED = {"ally_dead", "bond_compadres", "bond_pleito"}  # triggers whose lines may use {name}
BARK_BY = {"quebranto": "affliction", "quebrado": "affliction"}  # lines only for one of these
# "estoy cansado / cansada": a line for both sexes can't give the speaker's away.
BARK_GENDERED = re.compile(r"\b(?:estoy|ando|qued[oé]|soy|sigo|me siento|voy)\s+(?:muy |tan |medio |bien |ya )?"
                           r"\w+(?:ad|id|os|ert|unt|nt|iv|ol|uert)[oa]\b", re.I)


def classes_of_heroes() -> list:
    raw = load(DATA / "heroes.json") or {}
    return [h.get("id") for h in (raw.get("heroes", []) if isinstance(raw, dict) else raw)]


def check_barks(errors: list, classes: set) -> None:
    bd = load(DATA / "barks.json")
    if not isinstance(bd, dict):
        errors.append("barks.json: missing or invalid")
        return
    st = bd.get("settings")
    if not isinstance(st, dict) or set(st) != BARK_SETTINGS or any(not isinstance(v, (int, float)) or v < 0 for v in st.values()):
        errors.append(f"barks.json: settings must be numbers >= 0 for exactly {sorted(BARK_SETTINGS)}")
    trig = bd.get("triggers") if isinstance(bd.get("triggers"), dict) else {}
    lines = bd.get("lines") if isinstance(bd.get("lines"), list) else []
    if not trig or not lines:
        errors.append("barks.json: needs triggers {id: …} and lines [...]")
        return
    for tid, t in trig.items():
        if not isinstance(t, dict) or set(t) != BARK_TRIGGER_KEYS or not isinstance(t["priority"], int) \
                or not 0 < t["chance"] <= 1 or t["who"] not in ("self", "other", "any") or not isinstance(t["mood"], bool):
            errors.append(f"barks.json: trigger '{tid}' needs priority (int), chance (0-1], who (self|other|any), mood (bool) and where")
    src = (ROOT / "scripts" / "domain" / "stress_system.gd").read_text(encoding="utf-8")
    known = {}
    for key, const in (("affliction", "AFFLICTIONS"), ("virtud", "VIRTUDES")):
        m = re.search(rf"const {const} := (\[[^\]]*\])", src)
        known[key] = set(json.loads(m.group(1))) if m else set()
    known["class"], known["sex"], known["bond"] = classes, {"m", "f"}, {"compadres", "pleito"}
    ids, texts, ok = set(), {}, []
    for l in lines:
        if not isinstance(l, dict) or not l.get("id") or not isinstance(l.get("text"), str) or not l["text"].strip():
            errors.append(f"barks.json: every line needs an id and a text: {l!r}"[:160])
            continue
        lid, text = l["id"], l["text"]
        if lid in ids:
            errors.append(f"barks.json: duplicate id '{lid}'")
        ids.add(lid)
        if text in texts:
            errors.append(f"barks.json: '{lid}' says the same as '{texts[text]}'")
        texts[text] = lid
        if set(l) - BARK_KEYS:
            errors.append(f"barks.json: '{lid}' has unknown keys {sorted(set(l) - BARK_KEYS)}")
        if l.get("trigger") not in trig:
            errors.append(f"barks.json: '{lid}' trigger '{l.get('trigger')}' is not in triggers")
            continue
        for key, options in known.items():
            # P4-04d: `affliction` may be a list, for a line that fits several Quebrantos.
            for v in (l[key] if key == "affliction" and isinstance(l.get(key), list) else [l[key]] if key in l else []):
                if v not in options:
                    errors.append(f"barks.json: '{lid}' has unknown {key} '{v}'")
        need = BARK_BY.get(l["trigger"])
        if need and need not in l:
            errors.append(f"barks.json: '{lid}' ({l['trigger']}) must say which {need}")
        if len(text) > BARK_MAX:
            errors.append(f"barks.json: '{lid}' has {len(text)} characters (max {BARK_MAX})")
        rest = text.replace("{name}", "") if l["trigger"] in BARK_NAMED else text
        if "{" in rest or "}" in rest:
            errors.append(f"barks.json: '{lid}': only {{name}}, and only in {sorted(BARK_NAMED)}")
        if "sex" not in l and BARK_GENDERED.search(text):
            errors.append(f"barks.json: '{lid}' gives the speaker's sex away ('{BARK_GENDERED.search(text).group(0)}'): reword it or write an m and an f line")
        ok.append(l)
    # Every hero always has something else to say: at least 2 lines per trigger they can say
    # (per Quebranto / Virtud too), the same number of lines for men and women.
    def pool(tid, cls, sex, **mind):
        return [l for l in ok if l["trigger"] == tid and l.get("class", cls) == cls and l.get("sex", sex) == sex
                and all(mind.get(k) in l[k] if isinstance(l.get(k), list) else l.get(k, mind.get(k)) == mind.get(k)
                        for k in ("affliction", "virtud", "bond"))]
    for tid in trig:
        minds = [{BARK_BY[tid]: v} for v in sorted(known[BARK_BY[tid]])] if tid in BARK_BY else \
            ([{"virtud": v} for v in sorted(known["virtud"])] if tid == "virtud" else [{}])
        for mind in minds:
            for cls in sorted(classes):
                m, f = len(pool(tid, cls, "m", **mind)), len(pool(tid, cls, "f", **mind))
                if min(m, f) < 2:
                    errors.append(f"barks.json: '{cls}' has fewer than 2 lines for {tid} {mind or ''}: they would repeat")
                if m != f:
                    errors.append(f"barks.json: '{cls}' {tid}: {m} lines for men, {f} for women (write both)")
    for cls in sorted(classes):
        for sex in ("m", "f"):
            for tid in trig:
                own = [l for l in ok if l["trigger"] == tid and l.get("class") == cls and l.get("sex", sex) == sex]
                if len(own) < BARK_CLASS_MIN:
                    errors.append(f"barks.json: '{cls}' ({sex}) has {len(own)} lines of its own for {tid} (needs {BARK_CLASS_MIN})")
    # P4-04d: the skill each class is known for: one it has from the start, not the basic attack.
    signs = bd.get("signatures") if isinstance(bd.get("signatures"), dict) else {}
    heroes = {h.get("id"): h for h in (load(DATA / "heroes.json") or {}).get("heroes", [])}
    for cls in sorted(classes | set(signs)):
        if signs.get(cls) not in (heroes.get(cls) or {}).get("skill_ids", [])[1:]:
            errors.append(f"barks.json: signatures '{cls}' must be a skill the class has when hired, not its basic attack")
    # Every trigger is fired by the game, and the game fires only known triggers.
    fired = {"quebrado"} if any(t.get("mood") for t in trig.values() if isinstance(t, dict)) else set()
    for gd in (ROOT / "scripts").rglob("*.gd"):
        fired |= set(re.findall(r'\b(?:_bark|_barks\.say|say)\("([a-z_]+)"', gd.read_text(encoding="utf-8")))
    for t in sorted(set(trig) - fired):
        errors.append(f"barks.json: nothing fires trigger '{t}' (_bark / say in scripts/)")
    for t in sorted(fired - set(trig)):
        errors.append(f"barks.json: scripts fire unknown trigger '{t}'")


def check_hints(errors: list, glossary_ids: set) -> None:
    hd = load(DATA / "hints.json")
    if not isinstance(hd, dict):
        errors.append("hints.json: missing or invalid")
        return
    trig = hd.get("triggers")
    if not isinstance(trig, dict) or not trig or not all(isinstance(v, str) and v for v in trig.values()):
        errors.append("hints.json: triggers must map each trigger id to where the game fires it")
        trig = trig if isinstance(trig, dict) else {}
    hints = hd.get("hints")
    if not isinstance(hints, list):
        errors.append("hints.json: hints must be a list")
        return
    if len(hints) < HINT_MIN:
        errors.append(f"hints.json: at least {HINT_MIN} hints (P7-02), found {len(hints)}")
    ids, used = set(), set()
    for h in hints:
        if not isinstance(h, dict) or not h.get("id"):
            errors.append(f"hints.json: hint without id: {h!r}"[:160])
            continue
        hid = h["id"]
        if hid in ids:
            errors.append(f"hints.json: duplicate hint id '{hid}'")
        ids.add(hid)
        extra = set(h) - HINT_KEYS
        if extra:
            errors.append(f"hints.json: '{hid}' has unknown keys {sorted(extra)}")
        if h.get("trigger") not in trig:
            errors.append(f"hints.json: '{hid}' trigger '{h.get('trigger')}' is not in triggers")
        used.add(h.get("trigger"))
        for k in ("title", "text"):
            if not isinstance(h.get(k), str) or not h[k].strip():
                errors.append(f"hints.json: '{hid}' needs a {k}")
        text = h.get("text", "") if isinstance(h.get("text"), str) else ""
        for m in GLOSSARY_PLACEHOLDER.finditer(text):
            path, pct = m.group(1), m.group(2)
            if path not in BALANCE_KEYS:
                errors.append(f"hints.json: '{hid}' names unknown balance key {{{path}}}")
            elif pct and BALANCE_KEYS[path] != "chance":
                errors.append(f"hints.json: '{hid}' {{{path}%}} is only for 0-1 chances")
        if re.search(r"\{[^}]*\}", GLOSSARY_PLACEHOLDER.sub("", text)):
            errors.append(f"hints.json: '{hid}' has a malformed {{placeholder}}")
        if "glossary" in h and h["glossary"] not in glossary_ids:
            errors.append(f"hints.json: '{hid}' glossary '{h['glossary']}' is not a Glosario entry")
    for t in trig:
        if t not in used:
            errors.append(f"hints.json: trigger '{t}' has no hint")
    # Every trigger is fired by the game, and the game fires only known triggers.
    fired = set()
    for f in (ROOT / "scripts").rglob("*.gd"):
        fired |= set(HINT_FIRE.findall(f.read_text(encoding="utf-8")))
    hub = (ROOT / "scripts/hacienda/hacienda_hub.gd").read_text(encoding="utf-8")
    town_ids = {b.get("id") for b in (load(DATA / "town.json") or {}).get("buildings", [])}
    for t in trig:
        if t.startswith("building_"):
            if t[len("building_"):] not in town_ids:
                errors.append(f"hints.json: trigger '{t}' names no building in town.json")
            elif 'HintCardScript.fire(self, "building_" + bid)' not in hub:
                errors.append(f"hints.json: trigger '{t}': open_building no longer fires building_<id>")
        elif t not in fired:
            errors.append(f"hints.json: trigger '{t}' is never fired in scripts/ (HintCardScript.fire / inline, _hint)")
    for t in sorted(fired - set(trig)):
        errors.append(f"hints.json: scripts fire unknown trigger '{t}'")


# Sound effects (P4-04a): data/sfx.json ids -> files; every file exists with its .metadata.json
# (source and license), buses are known, and every Sfx.play("id") / _sfx("id") in scripts/ is defined.
# Narrative chapters (P6-40, doc 05 §5): a prologue, chapters from 0 clears up, and exactly one
# memory and one mutation per region in regions.json (known families, known stat mods).
STORY_MOD_KEYS = {"hp_pct", "dmg_pct", "speed", "dodge", "prot"}


def check_story(errors: list) -> None:
    st = load(DATA / "story.json")
    if st is None:
        errors.append("story.json: missing")
        return
    reg_rows_all = (load(DATA / "regions.json") or {}).get("regions", [])
    # The final-arc region (P6-42) is not a regular clear: no memory, mutation or component.
    reg_ids = [r.get("id") for r in reg_rows_all if not r.get("final")]
    final_ids = [r.get("id") for r in reg_rows_all if r.get("final")]
    pro = st.get("prologue") or {}
    if not (pro.get("id") and pro.get("title") and pro.get("text")):
        errors.append("story.json: prologue needs id, title and text")
    chs = st.get("chapters") or []
    at = [c.get("at_clears") for c in chs]
    if not chs or at[0] != 0 or any(not isinstance(a, int) for a in at) or at != sorted(set(at)) or at[-1] > len(reg_ids):
        errors.append(f"story.json: chapters need at_clears 0, then increasing, at most {len(reg_ids)}")
    for c in chs:
        if not (c.get("id") and c.get("title") and c.get("text")):
            errors.append(f"story.json: chapter '{c.get('id')}' needs id, title and text")
    # P6-41: the Portal key: three components from known regions and difficulties.
    po = st.get("portal") or {}
    diff_ids = [d.get("id") for d in (load(DATA / "progression.json") or {}).get("difficulties", [])]
    cn = po.get("clears_needed")
    if not isinstance(cn, int) or not 1 <= cn <= len(reg_ids):
        errors.append(f"story.json: portal.clears_needed must be 1..{len(reg_ids)}")
    comps = po.get("components") or []
    if len(comps) != 3 or len({c.get("id") for c in comps}) != 3:
        errors.append("story.json: portal needs 3 components with different ids (doc 05 §5)")
    for c in comps:
        if not (c.get("name") and c.get("text")):
            errors.append(f"story.json: component '{c.get('id')}' needs name and text")
        if not c.get("regions") or any(r not in reg_ids for r in c.get("regions", [])):
            errors.append(f"story.json: component '{c.get('id')}' regions must be known region ids")
        if c.get("min_difficulty") not in diff_ids:
            errors.append(f"story.json: component '{c.get('id')}' min_difficulty must be one of {diff_ids}")
    for key, need in (("fragments", ("id", "title", "date", "text")), ("mutations", ("id", "name", "text", "family", "mods"))):
        rows = st.get(key) or []
        seen = [r.get("region") for r in rows]
        for rid in reg_ids:
            if seen.count(rid) != 1:
                errors.append(f"story.json: region '{rid}' needs exactly one entry in {key} (has {seen.count(rid)})")
        for r in rows:
            if r.get("region") not in reg_ids:
                errors.append(f"story.json: {key} '{r.get('id')}' names unknown region '{r.get('region')}'")
            for k in need:
                if not r.get(k):
                    errors.append(f"story.json: {key} '{r.get('id')}' needs {k}")
            if key == "mutations":
                if r.get("family") not in ENEMY_FAMILIES:
                    errors.append(f"story.json: mutation '{r.get('id')}' family must be one of {sorted(ENEMY_FAMILIES)}")
                mods = r.get("mods") or {}
                if not isinstance(mods, dict) or not mods or set(mods) - STORY_MOD_KEYS or any(not isinstance(v, int) or v == 0 for v in mods.values()):
                    errors.append(f"story.json: mutation '{r.get('id')}' mods must be non-zero whole numbers among {sorted(STORY_MOD_KEYS)}")
    # P6-42: the final arc: acts with known bosses in the final region, endings with text.
    fi = st.get("finale")
    if final_ids or fi:
        fi = fi or {}
        if fi.get("region") not in final_ids:
            errors.append(f"story.json: finale.region must be the region marked final in regions.json ({final_ids})")
        enemies = (load(DATA / "enemies.json") or {}).get("enemies", {})
        acts = fi.get("acts") or []
        if not acts or len({a.get("id") for a in acts}) != len(acts):
            errors.append("story.json: finale needs acts with different ids")
        for a in acts:
            for k in ("id", "title", "boss_name", "boss_label", "intro", "after"):
                if not a.get(k):
                    errors.append(f"story.json: act '{a.get('id')}' needs {k}")
            for eid in [a.get("boss_enemy_id")] + list(a.get("boss_escort", [])):
                if eid not in enemies:
                    errors.append(f"story.json: act '{a.get('id')}' names unknown enemy '{eid}'")
        ends = fi.get("endings") or []
        if len(ends) < 2 or len({e.get("id") for e in ends}) != len(ends):
            errors.append("story.json: finale needs at least 2 endings with different ids (a branching finale)")
        if ends and all(e.get("requires") for e in ends):
            errors.append("story.json: at least one ending must need nothing")
        for e in ends:
            for k in ("id", "choice", "title", "text"):
                if not e.get(k):
                    errors.append(f"story.json: ending '{e.get('id')}' needs {k}")
            if set(e) - {"id", "choice", "title", "text", "requires", "hint", "colones", "colones_pct", "end_mutations"}:
                errors.append(f"story.json: ending '{e.get('id')}' has unknown keys {sorted(set(e) - {'id', 'choice', 'title', 'text', 'requires', 'hint', 'colones', 'colones_pct', 'end_mutations'})}")
            rq = e.get("requires")
            if rq is not None:
                if not isinstance(rq, dict) or set(rq) != {"memories"} or not isinstance(rq["memories"], int) or not 1 <= rq["memories"] <= len(st.get("fragments") or []):
                    errors.append(f"story.json: ending '{e.get('id')}' requires must be {{memories: 1..{len(st.get('fragments') or [])}}}")
                if not e.get("hint"):
                    errors.append(f"story.json: ending '{e.get('id')}' with requires needs a hint")
            if not isinstance(e.get("colones", 0), int) or not isinstance(e.get("colones_pct", 0), int) or not -100 <= e.get("colones_pct", 0) <= 100:
                errors.append(f"story.json: ending '{e.get('id')}' colones must be a whole number, colones_pct -100..100")
        if not fi.get("epilogue_title") or not fi.get("sealed_text"):
            errors.append("story.json: finale needs epilogue_title and sealed_text")


def check_sfx(errors: list) -> None:
    raw = load(DATA / "sfx.json")
    if raw is None:
        return
    sounds = raw.get("sounds", {})
    for sid, snd in sounds.items():
        if snd.get("bus") not in ("SFX", "UI", "Music", "Voice"):
            errors.append(f"sfx.json: '{sid}' has unknown bus '{snd.get('bus')}'")
        if not snd.get("files"):
            errors.append(f"sfx.json: '{sid}' has no files")
        for f in snd.get("files", []):
            path = ROOT / f.replace("res://", "")
            if not path.exists():
                errors.append(f"sfx.json: '{sid}' file missing: {f}")
            elif not Path(str(path) + ".metadata.json").exists():
                errors.append(f"sfx.json: '{sid}' file has no .metadata.json: {f}")
    used = set()
    for gd in (ROOT / "scripts").rglob("*.gd"):
        txt = gd.read_text(encoding="utf-8")
        for line in txt.splitlines():
            m = re.search(r'(?:Sfx\.play|_sfx|_act)\((.*)$', line)
            if m:
                # The first argument and every "else" branch of a conditional id.
                used |= set(re.findall(r'(?:^|\belse \(?)"([a-z_]+)"', m.group(1)))
    for sid in sorted(used - set(sounds)):
        errors.append(f"sfx.json: scripts play '{sid}' but it isn't defined")


# "No magic balance numbers left in scripts/domain/" (P1-06). Flags numeric consts and
# numeric .get(..., N) fallbacks other than 0/1; a line may opt out with "# structural".
MAGIC_ALLOW = {"MAX_LEVEL"}


# P8-06 live-ops seasons: data/modifiers.json. Keys match scripts/domain/modifiers.gd EFFECT_KEYS.
MODIFIER_EFFECT_KEYS = {"light_decay_pct", "drop_pct", "loot_pct", "stress_pct", "price_pct",
                        "event_gold_pct", "reliquias_bonus", "enemy_hp_pct"}
MODIFIER_PRICE_CATS = {"consumable", "healing", "weapon", "armor", "accessory"}
MODIFIER_KEYS = {"id", "name", "desc", "enabled", "weeks", "start_week", "effects"}
# P8-06 trinket sets: data/item_sets.json; bonus keys are the gear bonus keys.
SET_BONUS_KEYS = {"damage", "accuracy", "crit", "dodge", "speed", "hp_max", "prot", "stress_resist"}
SET_KEYS = {"id", "name", "desc", "pieces", "bonus", "status_resist", "resist"}


# P9-21: every boss, elite and roaming mini-boss announces one special (`telegraph`), which must
# exist, not be the basic attack, and hit the heroes, at every difficulty.
# Class combos (P9-20): data/combos.json, rules in scripts/domain/combos.gd.
COMBO_EFFECTS = {"dmg_pct": (1, 100), "crit": (1, 50), "party_relief": (1, 10), "heal_min": (1, 20), "heal_max": (1, 20)}


def check_combos(errors: list) -> None:
    combos = (load(DATA / "combos.json") or {}).get("combos", [])
    skills = load(DATA / "skills.json")["skills"]
    skills = {s["id"]: s for s in skills} if isinstance(skills, list) else skills
    heroes = load(DATA / "heroes.json")
    classes = heroes.get("classes", heroes.get("heroes", []))
    classes = list(classes.values()) if isinstance(classes, dict) else classes
    statuses = load(DATA / "statuses.json")["statuses"]
    if len(combos) < 12:
        errors.append(f"combos.json: {len(combos)} combos, at least 12 needed (P9-20)")
    for field in ("id", "name"):
        vals = [c.get(field) for c in combos]
        if len(set(vals)) != len(vals) or not all(vals):
            errors.append(f"combos.json: every combo needs its own {field}")
    hire = {s for c in classes for s in c.get("skill_ids", [])}
    pairs = set()
    for c in combos:
        where = f"combos.json: '{c.get('id')}'"
        if set(c) != {"id", "name", "opening", "skill", "text", "effect"} or not c.get("text"):
            errors.append(f"{where} must have exactly id, name, opening, skill, text, effect")
            continue
        if not statuses.get(c["opening"], {}).get("kind") == "negative":
            errors.append(f"{where}: opening '{c['opening']}' is not a negative status")
        if c["skill"] not in hire or skills.get(c["skill"], {}).get("kind") != "attack":
            errors.append(f"{where}: '{c['skill']}' must be an attack some class knows at hire")
        if (c["opening"], c["skill"]) in pairs:
            errors.append(f"{where}: another combo already pairs {c['opening']} with {c['skill']}")
        pairs.add((c["opening"], c["skill"]))
        fx = c["effect"]
        if not fx or set(fx) - set(COMBO_EFFECTS) - {"applies"} or ("heal_min" in fx) != ("heal_max" in fx):
            errors.append(f"{where}: effect must use {sorted(COMBO_EFFECTS)} (heal_min with heal_max) or applies")
            continue
        for k, (lo, hi) in COMBO_EFFECTS.items():
            if k in fx and not (_is_int(fx[k]) and lo <= fx[k] <= hi):
                errors.append(f"{where}: {k} must be a whole number {lo}-{hi}")
        if fx.get("heal_min", 0) > fx.get("heal_max", 0):
            errors.append(f"{where}: heal_min is above heal_max")
        ap = fx.get("applies")
        if ap is not None and not (isinstance(ap, dict) and statuses.get(ap.get("status"), {}).get("kind") == "negative" and 0 < ap.get("chance", 0) <= 1):
            errors.append(f"{where}: applies needs a negative status and a chance up to 1")
    openings = {c.get("opening") for c in combos}
    for cl in classes:
        kit = cl.get("skill_ids", [])
        if not any(c.get("skill") in kit for c in combos):
            errors.append(f"combos.json: class '{cl['id']}' finishes no combo with a skill it knows at hire")
        aps = [a for s in kit for a in (lambda x: x if isinstance(x, list) else [x] if x else [])(skills.get(s, {}).get("applies"))
               if skills.get(s, {}).get("kind") == "attack"]
        if not any(a.get("status") in openings for a in aps):
            errors.append(f"combos.json: class '{cl['id']}' opens no combo for a companion with a skill it knows at hire")


# Fights where the place matters (P9-22): data/arenas.json, rules in scripts/domain/arena.gd.
ARENA_MODS = {"accuracy", "dodge", "speed", "crit", "prot", "dmg_pct"}


def check_arenas(errors: list) -> None:
    arenas = (load(DATA / "arenas.json") or {}).get("arenas", [])
    regions = [r["id"] for r in load(DATA / "regions.json")["regions"] if not r.get("final")]
    statuses = load(DATA / "statuses.json")["statuses"]
    for field in ("id", "name"):
        vals = [a.get(field) for a in arenas]
        if len(set(vals)) != len(vals) or not all(vals):
            errors.append(f"arenas.json: every place needs its own {field}")
    for r in regions:
        n = sum(a.get("region") == r for a in arenas)
        if n < 2:
            errors.append(f"arenas.json: region '{r}' has {n} places, 2 needed (P9-22)")

    def pos_ok(p) -> bool:
        return p is None or p == "last" or (isinstance(p, list) and p and set(p) <= {1, 2, 3, 4})

    def harm_ok(where: str, h: dict, extra: set) -> None:
        if set(h) - {"damage", "element", "applies", "text"} - extra or not h.get("text") or not ({"damage", "stress", "applies"} & set(h)):
            errors.append(f"{where} needs a text and damage, stress or applies")
        d = h.get("damage")
        if d is not None and not (isinstance(d, list) and len(d) == 2 and all(_is_int(x) for x in d) and 0 < d[0] <= d[1] <= 12):
            errors.append(f"{where}: damage must be [min, max], at most 12")
        if h.get("element") and h["element"] not in GLOSSARY_ELEMENTS:
            errors.append(f"{where}: unknown element '{h['element']}'")
        ap = h.get("applies")
        if ap is not None and not (statuses.get(ap.get("status"), {}).get("kind") == "negative" and 0 < ap.get("chance", 0) <= 1):
            errors.append(f"{where}: applies needs a negative status and a chance up to 1")

    for a in arenas:
        where = f"arenas.json: '{a.get('id')}'"
        if set(a) - {"id", "name", "region", "text", "hint", "mods", "elements", "round", "on_move"} or not a.get("text") or not a.get("hint"):
            errors.append(f"{where}: unknown key, or no text or hint")
        if a.get("region") not in regions:
            errors.append(f"{where}: unknown regular region '{a.get('region')}'")
        if not ({"mods", "elements", "round", "on_move"} & set(a)):
            errors.append(f"{where} has no rule")
        for m in a.get("mods", []):
            if not pos_ok(m.get("positions")) or not m.get("mods") or set(m["mods"]) - ARENA_MODS or not all(_is_int(v) and v for v in m["mods"].values()):
                errors.append(f"{where}: mods need positions 1-4, \"last\" or none, and whole numbers of {sorted(ARENA_MODS)}")
        for el, v in a.get("elements", {}).items():
            if el not in GLOSSARY_ELEMENTS or not 0.5 <= v <= 1.5:
                errors.append(f"{where}: elements needs known elements and multipliers 0.5-1.5")
        if "round" in a:
            harm_ok(f"{where} round", a["round"], {"every", "positions", "stress"})
            if not _is_int(a["round"].get("every")) or a["round"]["every"] < 1 or not pos_ok(a["round"].get("positions")):
                errors.append(f"{where} round: every must be at least 1 and positions 1-4 or \"last\"")
        if "on_move" in a:
            harm_ok(f"{where} on_move", a["on_move"], set())


def check_telegraphs(errors: list, enemies: dict, merged_skills) -> None:
    need = {}
    for rp in sorted((DATA / "regions").glob("*.json")):
        gen = (load(rp) or {}).get("generator") or {}
        need[gen.get("boss_enemy_id")] = f"the boss of {rp.stem}"
        for eid in gen.get("elite_pool", []):
            need.setdefault(eid, f"an elite of {rp.stem}")
        if gen.get("roaming"):
            need.setdefault(gen["roaming"].get("enemy_id"), f"the roaming mini-boss of {rp.stem}")
    for act in ((load(DATA / "story.json") or {}).get("finale") or {}).get("acts", []):
        need[act.get("boss_enemy_id")] = f"the boss of {act.get('id')}"
    for eid, why in need.items():
        if eid in enemies and not enemies[eid].get("telegraph"):
            errors.append(f"enemies.json: '{eid}' needs a telegraph ({why}; P9-21)")
    for eid, en in enemies.items():
        base = en.get("telegraph")
        if base is None:
            if any((b or {}).get("telegraph") for b in (en.get("tiers") or {}).values()):
                errors.append(f"enemies.json: '{eid}' tiers change a telegraph it doesn't have")
            continue
        spec = dict(base) if isinstance(base, dict) else {}
        views = [("", en.get("skills", []), {})]
        for tier in ("veterano", "campeon"):
            if tier in (en.get("tiers") or {}):
                views.append((f" ({tier})", merged_skills(en, tier), (en["tiers"][tier] or {}).get("telegraph") or {}))
        for label, skills, over in views:
            spec.update(over)
            where = f"enemies.json: '{eid}'{label} telegraph"
            if set(spec) - {"skill", "text", "power_pct"} or not spec.get("skill") or not spec.get("text"):
                errors.append(f"{where} must be {{skill, text, power_pct?}}")
                continue
            sk = next((x for x in skills if x.get("id") == spec["skill"]), None)
            if sk is None:
                errors.append(f"{where}: '{spec['skill']}' is not one of its skills")
            elif sk.get("basic") or sk.get("target") not in ("single", "party"):
                errors.append(f"{where}: '{spec['skill']}' must be a special that hits the heroes")
            pw = spec.get("power_pct", 0)
            if not _is_int(pw) or not 0 <= pw <= 200:
                errors.append(f"{where}: power_pct must be a whole number 0-200")


def _is_int(v) -> bool:
    return isinstance(v, int) and not isinstance(v, bool)


# P9-51: the curse rules scripts/domain/curse_rules.gd knows (FLAGS + NUMBERS).
CURSE_RULE_KEYS = {
    "no_guard": "flag", "no_support": "flag", "no_retreat": "flag", "pull_front": "flag",
    "extra_rations": "pos", "light_per_fight": "pos", "colones_per_fight": "pos", "party_stress": "pos",
    "heal_pct": "neg_pct", "marked_turns": "pos",
}


def check_curse_rules(errors: list) -> None:
    src = (ROOT / "scripts/domain/curse_rules.gd").read_text(encoding="utf-8")
    known = set()
    for name in ("FLAGS", "NUMBERS"):
        m = re.search(rf"const {name} := \[(.*?)\]", src, re.S)
        known |= set(re.findall(r'"([a-z_]+)"', m.group(1))) if m else set()
    if known != set(CURSE_RULE_KEYS):
        errors.append("curse_rules.gd: FLAGS + NUMBERS must match CURSE_RULE_KEYS in tools/validate_data.py")


# P9-12a, Otra vuelta: data/clauses.json. Keys match scripts/domain/clauses.gd EFFECT_KEYS. Every
# value is a loss for the player, so it is always > 0; the ones that take a share stay under 100.
CLAUSE_EFFECT_KEYS = {"foe_hp_pct", "foe_dmg_pct", "cost_pct", "light_decay_pct", "stress_pct", "beds",
                      "reliquias_pct", "pay_pct", "hunger_moves", "death_pct"}
CLAUSE_SHARES = {"reliquias_pct", "pay_pct", "death_pct"}


def check_clauses(errors: list) -> None:
    d = load(DATA / "clauses.json")
    if not isinstance(d, dict) or not isinstance(d.get("clauses"), list) or not d["clauses"]:
        errors.append("clauses.json: missing or invalid (needs a clauses list)")
        return
    src = (ROOT / "scripts/domain/clauses.gd").read_text(encoding="utf-8")
    m = re.search(r"const EFFECT_KEYS := \[(.*?)\]", src, re.S)
    if not m or set(re.findall(r'"([a-z_]+)"', m.group(1))) != CLAUSE_EFFECT_KEYS:
        errors.append("clauses.gd: EFFECT_KEYS must match CLAUSE_EFFECT_KEYS in tools/validate_data.py")
    seen, sums, last = set(), {}, 0
    for c in d["clauses"]:
        if not isinstance(c, dict) or not c.get("id"):
            errors.append(f"clauses.json: clause without id: {c!r}"[:160])
            continue
        cid = c["id"]
        if cid in seen:
            errors.append(f"clauses.json: duplicate id '{cid}'")
        seen.add(cid)
        if set(c) != {"id", "name", "desc", "level", "effects"}:
            errors.append(f"clauses.json: '{cid}' needs exactly id, name, desc, level, effects")
            continue
        for k in ("name", "desc"):
            if not isinstance(c[k], str) or not c[k].strip():
                errors.append(f"clauses.json: '{cid}' needs a Spanish {k}")
        if re.search("maldici", f"{c['name']} {c['desc']}", re.I):
            errors.append(f"clauses.json: '{cid}' says 'maldición', which is what a cursed trinket has")
        if not _is_int(c["level"]) or not 1 <= c["level"] <= 5:
            errors.append(f"clauses.json: '{cid}' level must be 1-5")
        elif c["level"] < last:
            errors.append(f"clauses.json: '{cid}': clauses go from the easiest to the hardest")
        else:
            last = c["level"]
        if not isinstance(c["effects"], dict) or not c["effects"]:
            errors.append(f"clauses.json: '{cid}' needs effects")
            continue
        for k, v in c["effects"].items():
            if k not in CLAUSE_EFFECT_KEYS:
                errors.append(f"clauses.json: '{cid}' unknown effect '{k}' (known: {sorted(CLAUSE_EFFECT_KEYS)})")
            elif not _is_int(v) or v < 1:
                errors.append(f"clauses.json: '{cid}' {k} must be a whole number >= 1")
            else:
                sums[k] = sums.get(k, 0) + v
    for k in CLAUSE_SHARES:
        if sums.get(k, 0) >= 100:
            errors.append(f"clauses.json: all the clauses together take {sums[k]}% of {k}")


# P9-12b, El Pozo sin Fondo: data/descent.json and its row in missions.json `special`.
DESCENT_GROWTH = {"enemy_hp", "enemy_dmg", "enemy_stress", "enemy_accuracy", "enemy_resist", "reward"}
DESCENT_STAGE = {"from", "difficulty", "elites", "squad_size", "min_combat", "strangers", "porton"}


def check_descent(errors: list, items: dict) -> None:
    missions = load(DATA / "missions.json") or {}
    special = {t.get("id"): t for t in missions.get("special", [])}
    weekly = {t.get("id") for t in missions.get("types", [])}
    for tid in special:
        if tid in weekly:
            errors.append(f"missions.json: special type '{tid}' is also one of the week's")
    row = special.get("pozo", {})
    for k in ("name", "text", "objective", "tracker", "done_text"):
        if not isinstance(row.get(k), str) or not row[k].strip():
            errors.append(f"missions.json: special 'pozo' needs {k}")
    d = load(DATA / "descent.json")
    if not isinstance(d, dict):
        errors.append("descent.json: missing or invalid")
        return

    def whole(v, low=0) -> bool:
        return _is_int(v) and v >= low

    def span(v, low, high) -> bool:
        return isinstance(v, list) and len(v) == 2 and whole(v[0], low) and whole(v[1], v[0]) and v[1] <= high

    f = d.get("floor", {})
    # Stairs or guardian, a camp, the entrance, elites and fights all need a room of their own.
    if not span(f.get("rooms"), 7, 14):
        errors.append("descent.json: floor.rooms must be [min, max] from 7 to 14")
    if not whole(f.get("min_far"), 2) or not whole(f.get("extra_links")):
        errors.append("descent.json: floor needs min_far >= 2 and extra_links >= 0")
    for k in ("colones", "colones_step", "xp", "reliquias", "guardian_colones", "guardian_reliquias"):
        if not whole(d.get("pay", {}).get(k)):
            errors.append(f"descent.json: pay.{k} must be a whole number >= 0")
    for k in ("camp_every", "guardian_every"):
        if not whole(d.get(k), 1):
            errors.append(f"descent.json: {k} must be a whole number >= 1")
    growth = d.get("growth", {})
    if set(growth) != DESCENT_GROWTH:
        errors.append(f"descent.json: growth needs exactly {sorted(DESCENT_GROWTH)}")
    for k, v in growth.items():
        if not (isinstance(v, list) and len(v) == 3 and all(isinstance(x, (int, float)) and x >= 0 for x in v) and v[1] + v[2] > 0):
            errors.append(f"descent.json: growth.{k} needs [base, step, curve], and must grow")
    difficulties = {x.get("id") for x in (load(DATA / "progression.json") or {}).get("difficulties", [])}
    last = 0
    for st in d.get("stages", []):
        where = f"descent.json: stage from {st.get('from')}"
        if set(st) != DESCENT_STAGE:
            errors.append(f"{where}: needs exactly {sorted(DESCENT_STAGE)}")
            continue
        if not whole(st["from"], last + 1) or (last == 0 and st["from"] != 1):
            errors.append(f"{where}: stages start at floor 1 and go up")
        else:
            last = st["from"]
        if st["difficulty"] not in difficulties:
            errors.append(f"{where}: unknown difficulty '{st['difficulty']}'")
        if not span(st["squad_size"], 1, 4):
            errors.append(f"{where}: squad_size must be [min, max] from 1 to 4")
        for k in ("elites", "min_combat", "strangers", "porton"):
            if not whole(st[k]):
                errors.append(f"{where}: {k} must be a whole number >= 0")
    if last == 0:
        errors.append("descent.json: needs stages")
    if set(d.get("provisions", {})) != {"short", "full"}:
        errors.append("descent.json: provisions needs the kits short and full")
    for kit in [d.get("supplies", {}), *d.get("provisions", {}).values()]:
        for iid, n in kit.items():
            if iid not in items or not whole(n, 1):
                errors.append(f"descent.json: '{iid}' × {n} is not an item and a whole number >= 1")
    texts = [*d.get("landings", []), *d.get("labels", {}).get("bajada", [])]
    if not d.get("landings") or not d.get("labels", {}).get("bajada") or not all(isinstance(t, str) and t.strip() for t in texts):
        errors.append("descent.json: needs landings and labels.bajada, none empty")


def check_modifiers(errors: list) -> None:
    d = load(DATA / "modifiers.json")
    if not isinstance(d, dict) or not isinstance(d.get("modifiers"), list):
        errors.append("modifiers.json: missing or invalid (needs a modifiers list)")
        return
    if d.get("selection") not in ("first_enabled", "rotation"):
        errors.append("modifiers.json: selection must be 'first_enabled' or 'rotation'")
    if not _is_int(d.get("rotation_start_week", 1)) or d.get("rotation_start_week", 1) < 1:
        errors.append("modifiers.json: rotation_start_week must be a whole number >= 1")
    # P9-03: normal weeks after each season in rotation (0 = back to back).
    if not _is_int(d.get("rotation_gap_weeks", 0)) or d.get("rotation_gap_weeks", 0) < 0:
        errors.append("modifiers.json: rotation_gap_weeks must be a whole number >= 0")
    src = (ROOT / "scripts/domain/modifiers.gd").read_text(encoding="utf-8")
    m = re.search(r"const EFFECT_KEYS := \[(.*?)\]", src, re.S)
    if not m or set(re.findall(r'"([a-z_]+)"', m.group(1))) != MODIFIER_EFFECT_KEYS:
        errors.append("modifiers.gd: EFFECT_KEYS must match MODIFIER_EFFECT_KEYS in tools/validate_data.py")
    seen = set()
    for mod in d["modifiers"]:
        if not isinstance(mod, dict) or not mod.get("id"):
            errors.append(f"modifiers.json: modifier without id: {mod!r}"[:160])
            continue
        mid = mod["id"]
        if mid in seen:
            errors.append(f"modifiers.json: duplicate id '{mid}'")
        seen.add(mid)
        extra = set(mod) - MODIFIER_KEYS
        if extra:
            errors.append(f"modifiers.json: '{mid}' has unknown keys {sorted(extra)}")
        for k in ("name", "desc"):
            if not isinstance(mod.get(k), str) or not mod[k].strip():
                errors.append(f"modifiers.json: '{mid}' needs a Spanish {k}")
        if not isinstance(mod.get("enabled"), bool):
            errors.append(f"modifiers.json: '{mid}' enabled must be true or false")
        w = mod.get("weeks")
        if not _is_int(w) or w < 0 or (d.get("selection") == "rotation" and w < 1):
            errors.append(f"modifiers.json: '{mid}' weeks must be a whole number >= 0 (>= 1 in rotation)")
        if "start_week" in mod and (not _is_int(mod["start_week"]) or mod["start_week"] < 1):
            errors.append(f"modifiers.json: '{mid}' start_week must be a whole number >= 1")
        fx = mod.get("effects")
        if not isinstance(fx, dict) or not fx:
            errors.append(f"modifiers.json: '{mid}' needs effects")
            continue
        for k, v in fx.items():
            if k not in MODIFIER_EFFECT_KEYS:
                errors.append(f"modifiers.json: '{mid}' unknown effect '{k}' (known: {sorted(MODIFIER_EFFECT_KEYS)})")
            elif k in ("price_pct", "enemy_hp_pct"):
                allowed = MODIFIER_PRICE_CATS if k == "price_pct" else ENEMY_FAMILIES
                if not isinstance(v, dict) or not v:
                    errors.append(f"modifiers.json: '{mid}' {k} must be {{key: %}}")
                    continue
                for kk, vv in v.items():
                    if kk not in allowed:
                        errors.append(f"modifiers.json: '{mid}' {k} key '{kk}' must be one of {sorted(allowed)}")
                    if not _is_int(vv) or vv < -100:
                        errors.append(f"modifiers.json: '{mid}' {k}.{kk} must be a whole % >= -100")
            elif k == "reliquias_bonus":
                if not _is_int(v) or v < 1:
                    errors.append(f"modifiers.json: '{mid}' reliquias_bonus must be a whole number >= 1")
            elif not _is_int(v) or v < -100:
                errors.append(f"modifiers.json: '{mid}' {k} must be a whole % >= -100")


SPEC_KEYS = {"id", "class", "name", "desc", "bonus", "status_resist", "skills"}


def _spec_paths() -> list:
    d = load(DATA / "specializations.json")
    return [p for p in d.get("paths", []) if isinstance(p, dict)] if isinstance(d, dict) else []


def spec_skill_views(errors: list, skills: dict) -> list:
    """(label, skill) for every skill a path changes, merged as specializations.gd does."""
    out = []
    for p in _spec_paths():
        for sid, over in (p.get("skills") or {}).items():
            where = f"specializations.json: '{p.get('id')}' {sid}"
            if sid not in skills or not isinstance(over, dict):
                errors.append(f"{where}: unknown skill or not an object")
                continue
            if set(over) & {"id", "name"}:
                errors.append(f"{where}: a path never renames a skill")
            out.append((where, {k: v for k, v in {**skills[sid], **over}.items() if v is not None}))
    return out


def check_specializations(errors: list, heroes: dict, skills: dict, statuses_raw) -> None:
    """P9-31: two paths per class; each changes 1-2 of the class's own skills (one of them known
    at hire) and a stat, and leaves the class able to fight and to help someone."""
    paths = _spec_paths()
    if not paths:
        errors.append("specializations.json: missing or invalid (needs a paths list)")
        return
    res_cats = {c["id"] for c in (statuses_raw or {}).get("resist_categories", [])}
    seen, names, by_class = set(), set(), {}
    for p in paths:
        pid, cls = p.get("id"), p.get("class")
        where = f"specializations.json: '{pid}'"
        if not pid or pid in seen:
            errors.append(f"{where}: missing or duplicate id")
        seen.add(pid)
        if set(p) - SPEC_KEYS:
            errors.append(f"{where}: unknown keys {sorted(set(p) - SPEC_KEYS)}")
        for k in ("name", "desc"):
            if not isinstance(p.get(k), str) or not p[k].strip():
                errors.append(f"{where}: needs a Spanish {k}")
        if p.get("name") in names:
            errors.append(f"{where}: two paths are called '{p.get('name')}'")
        names.add(p.get("name"))
        hero = heroes.get(cls)
        if hero is None:
            errors.append(f"{where}: unknown class '{cls}'")
            continue
        by_class.setdefault(cls, []).append(p)
        changed = p.get("skills") or {}
        starters, mine = hero.get("skill_ids", []), hero.get("skill_ids", []) + hero.get("extra_skill_ids", [])
        if not 1 <= len(changed) <= 2:
            errors.append(f"{where}: changes {len(changed)} skills (1 or 2)")
        for sid, over in changed.items():
            if sid not in mine:
                errors.append(f"{where}: '{sid}' is not one of the class's 7 skills")
            if isinstance(over, dict) and not str(over.get("description", "")).strip():
                errors.append(f"{where}: '{sid}' needs its own description")
        if not any(sid in starters for sid in changed):
            errors.append(f"{where}: must change at least one of the 4 skills known at hire")
        if not (p.get("bonus") or p.get("status_resist")):
            errors.append(f"{where}: needs a bonus or status_resist")
        for k, v in (p.get("bonus") or {}).items():
            if k not in SET_BONUS_KEYS or not _is_int(v):
                errors.append(f"{where}: bonus.{k} must be a whole number of {sorted(SET_BONUS_KEYS)}")
        for k, v in (p.get("status_resist") or {}).items():
            if k not in res_cats or not _is_int(v):
                errors.append(f"{where}: status_resist.{k} must be a whole number of a known category")
        kit = [{**skills.get(s, {}), **(changed.get(s) or {})} for s in starters]
        if not any(k.get("kind") == "attack" and set(k.get("use_ranks") or []) & set(hero.get("ranks", []))
                   and 1 in (k.get("target_ranks") or []) for k in kit):
            errors.append(f"{where}: leaves the class with no attack that reaches enemy position 1")
        if kit and kit[0].get("kind") != "attack":
            errors.append(f"{where}: the basic attack must stay an attack")
        if not any(k.get("target") in ("ally", "party") for k in kit):
            errors.append(f"{where}: leaves the class with no ally or party skill")
    for hid in heroes:
        got = by_class.get(hid, [])
        if len(got) != 2:
            errors.append(f"specializations.json: class '{hid}' needs 2 paths (has {len(got)})")


def check_item_sets(errors: list, items_raw, statuses_raw) -> None:
    d = load(DATA / "item_sets.json")
    if not isinstance(d, dict) or not isinstance(d.get("sets"), list):
        errors.append("item_sets.json: missing or invalid (needs a sets list)")
        return
    items = {it.get("id"): it for it in (items_raw or {}).get("items", []) if isinstance(it, dict)}
    elements = set((items_raw or {}).get("elements", []))
    res_cats = {c["id"] for c in (statuses_raw or {}).get("resist_categories", [])}
    set_ids = set()
    for st in d["sets"]:
        if not isinstance(st, dict) or not st.get("id"):
            errors.append(f"item_sets.json: set without id: {st!r}"[:160])
            continue
        sid = st["id"]
        if sid in set_ids:
            errors.append(f"item_sets.json: duplicate id '{sid}'")
        set_ids.add(sid)
        extra = set(st) - SET_KEYS
        if extra:
            errors.append(f"item_sets.json: '{sid}' has unknown keys {sorted(extra)}")
        for k in ("name", "desc"):
            if not isinstance(st.get(k), str) or not st[k].strip():
                errors.append(f"item_sets.json: '{sid}' needs a Spanish {k}")
        pieces = st.get("pieces")
        if not _is_int(pieces) or pieces < 2:
            errors.append(f"item_sets.json: '{sid}' pieces must be a whole number >= 2")
            pieces = 2
        if pieces > 2:
            errors.append(f"item_sets.json: '{sid}' needs {pieces} pieces, but a hero wears only 2 accessories")
        members = [iid for iid, it in items.items() if it.get("set") == sid]
        if len(members) < pieces:
            errors.append(f"item_sets.json: '{sid}' needs {pieces} pieces; items.json has {len(members)} with set '{sid}'")
        if not (st.get("bonus") or st.get("status_resist") or st.get("resist")):
            errors.append(f"item_sets.json: '{sid}' needs a bonus, status_resist or resist")
        for k, v in (st.get("bonus") or {}).items():
            if k not in SET_BONUS_KEYS:
                errors.append(f"item_sets.json: '{sid}' unknown bonus key '{k}' (known: {sorted(SET_BONUS_KEYS)})")
            if not _is_int(v):
                errors.append(f"item_sets.json: '{sid}' bonus.{k} must be a whole number")
        for k, v in (st.get("status_resist") or {}).items():
            if k not in res_cats:
                errors.append(f"item_sets.json: '{sid}' resists unknown category '{k}'")
            if not _is_int(v):
                errors.append(f"item_sets.json: '{sid}' status_resist.{k} must be a whole number")
        for e, v in (st.get("resist") or {}).items():
            if e not in elements:
                errors.append(f"item_sets.json: '{sid}' resists unknown element '{e}'")
            if not isinstance(v, (int, float)) or isinstance(v, bool) or v < 0:
                errors.append(f"item_sets.json: '{sid}' resist.{e} must be a multiplier >= 0")
    for iid, it in items.items():
        if "set" not in it:
            continue
        if it["set"] not in set_ids:
            errors.append(f"items.json: '{iid}' names unknown set '{it['set']}' (data/item_sets.json)")
        if it.get("slot") != "accessory":
            errors.append(f"items.json: '{iid}' has a set but is not an accessory (sets are trinkets)")
        if it.get("cursed") or "fragmentos" in it:
            errors.append(f"items.json: '{iid}' set pieces are ordinary Feria accessories (not cursed, not infernal)")


def check_fx(errors: list) -> None:
    """P9-70 / P9-72: the look-only data (combat effects, weather, candlelight)."""
    sys.path.insert(0, str(ROOT / "tools"))
    import validate_fx  # noqa: E402

    validate_fx.check(errors, ROOT)


def check_i18n(errors: list, warnings: list) -> None:
    """P7-05a: UI text goes through tr()/I18n.t(); locale/messages.pot follows the code."""
    sys.path.insert(0, str(ROOT / "tools"))
    import extract_strings  # noqa: E402

    extract_strings.check(errors, warnings)
    if not (ROOT / "locale" / "es_CR.po").exists():
        errors.append("locale/es_CR.po missing: run python3 tools/extract_strings.py")
    # P9-90a: a broken translation (placeholders, tags, plurals) is an error; unfinished is not.
    import check_translation  # noqa: E402

    check_translation.check(errors, warnings)


def check_domain_magic_numbers(errors: list) -> None:
    const_re = re.compile(r'^const ([A-Z_]+) := (-?[0-9.]+|\[[-0-9., \[\]]+\])\s*(#.*)?$')
    get_re = re.compile(r'\.get\("[^"]+", (-?[0-9.]+|\[[-0-9., ]+\])\)')
    for gd in sorted((ROOT / "scripts" / "domain").glob("*.gd")):
        for n, line in enumerate(gd.read_text(encoding="utf-8").splitlines(), 1):
            if "# structural" in line or line.lstrip().startswith("#"):
                continue
            m = const_re.match(line)
            if m and m.group(1) not in MAGIC_ALLOW:
                errors.append(f"{gd.relative_to(ROOT)}:{n}: balance const {m.group(1)} belongs in data (or mark '# structural')")
            for g in get_re.finditer(line):
                if g.group(1) not in ("0", "1", "0.0", "1.0", "-1"):
                    errors.append(f"{gd.relative_to(ROOT)}:{n}: numeric fallback {g.group(0)} duplicates data (use Balance.req or mark '# structural')")


# P9-13: everything that rolls during an expedition uses its own dice (scripts/domain/dice.gd), or a fight
# would not start over the same after loading. "# look only" excuses a roll that decides nothing.
DICE_FILES = ["scripts/combat/combat_controller.gd", "scripts/state/expedition_state.gd", "scripts/state/mission_state.gd",
              "scripts/expedition/expedition_screen.gd", "scripts/expedition/mission_flow.gd", "scripts/expedition/run_keeper.gd"]


def check_dice(errors: list) -> None:
    roll = re.compile(r"(?<![.\w])(randi|randf|randi_range|randf_range|randfn|randomize)\(|\.(shuffle|pick_random)\(")
    files = [f for f in sorted((ROOT / "scripts" / "domain").glob("*.gd")) if f.name != "dice.gd"] + [ROOT / f for f in DICE_FILES]
    for gd in files:
        for n, line in enumerate(gd.read_text(encoding="utf-8").splitlines(), 1):
            code = line.replace("Dice.shuffle(", "")
            if line.lstrip().startswith("#") or "# look only" in line:
                continue
            if roll.search(code):
                errors.append(f"{gd.relative_to(ROOT)}:{n}: roll through Dice (Dice.randi(), Dice.shuffle(list)…; scripts/domain/dice.gd)")


if __name__ == "__main__":
    sys.exit(main())
