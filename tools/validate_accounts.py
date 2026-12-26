"""Checks for data/accounts.json (P10, docs/17), called by tools/validate_data.py: every ghost with an
account is an enemy with texts, needs and a price the rules know; its people don't share a name with a
hero; the curios exist; and a region still has somebody to fight once every account is closed.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

## The same lists as scripts/domain/accounts.gd `missing`, `price_lines` and `has_shortcut`.
NEEDS = {"name": bool, "position": int, "light_min": int, "hp_max_pct": int, "none_alive": str, "none_killed": str}
PRICE = {"stress": int, "colones": int, "light": int, "applies": dict}
SHORTCUTS = {"ledger", "heard_kind"}
KIND_KEYS = {"text", "hint", "after", "missing_text", "nameless", "per_difficulty", "needs", "price", "shortcut"}
MAX_TEXT = 110


def _load(name: str):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def check(errors: list) -> None:
    def err(where: str, what: str) -> None:
        errors.append(f"accounts.json: {where}: {what}")

    data = _load("accounts.json")
    enemies = _load("enemies.json")["enemies"]
    statuses = _load("statuses.json")["statuses"]
    curios = {c["id"] for c in _load("curios.json")["curios"]}
    regions = {r["id"] for r in _load("regions.json")["regions"]}
    heroes = {n for h in _load("heroes.json")["heroes"] for n in h["names_m"] + h["names_f"]}
    kinds = data["kinds"]

    for key in ("name_curios", "ledger_curios"):
        for c in set(data[key]) - curios:
            err(key, f"unknown curio '{c}'")
    for e in set(data["ledger_from"]) - set(enemies):
        err("ledger_from", f"unknown enemy '{e}'")
    for e in set(data["ledger_from"]) & set(kinds):
        err("ledger_from", f"'{e}' can be settled too: the ledger comes from killing somebody who can't be")

    for k, v in kinds.items():
        if k not in enemies:
            err(k, "unknown enemy")
        for bad in set(v) - KIND_KEYS:
            err(k, f"unknown field '{bad}'")
        for f in ("text", "hint", "after"):
            if not v.get(f):
                err(k, f"needs a '{f}'")
        for f in ("text", "hint", "after", "missing_text"):
            if len(v.get(f, "")) > MAX_TEXT:
                err(k, f"'{f}' is longer than {MAX_TEXT} characters")
        for name, known in (("needs", NEEDS), ("price", PRICE)):
            for f, x in v.get(name, {}).items():
                if f not in known or type(x) is not known[f]:
                    err(k, f"bad {name}.{f}: {x!r}")
        needs, price, short = v.get("needs", {}), v.get("price", {}), v.get("shortcut", {})
        if not price:
            err(k, "settling must cost something")
        if needs.get("name") and not (v.get("nameless") and v.get("missing_text") and data["name_curios"]):
            err(k, "wants a name: it needs nameless, a missing_text and curios that hold names")
        if not 1 <= needs.get("position", 1) <= 4:
            err(k, "needs.position goes from 1 to 4")
        for f in ("light_min", "hp_max_pct"):
            if not 0 <= needs.get(f, 0) <= 100:
                err(k, f"needs.{f} goes from 0 to 100")
        for f in ("none_alive", "none_killed"):
            if f in needs and needs[f] not in enemies:
                err(k, f"needs.{f}: unknown enemy '{needs[f]}'")
        if "applies" in price and price["applies"].get("status") not in statuses:
            err(k, "price.applies: unknown status")
        if short and short.get("when") not in SHORTCUTS:
            err(k, f"unknown shortcut '{short.get('when')}'")
        tiers = {d["id"] for d in json.loads((DATA / "progression.json").read_text(encoding="utf-8"))["difficulties"]}
        if set(short.get("except", [])) - tiers:
            err(k, "shortcut.except: unknown difficulty")

    for r, here in data["regions"].items():
        if r not in regions:
            err(r, "unknown region")
            continue
        gen = json.loads((DATA / "regions" / f"{r}.json").read_text(encoding="utf-8"))["generator"]
        everyone = [p for people in here.values() for p in people]
        if len(everyone) != len(set(everyone)):
            err(r, "two ghosts share a name")
        for p in set(everyone) & heroes:
            err(r, f"'{p}' is also a hero's name")
        for k, people in here.items():
            if k not in kinds:
                err(r, f"'{k}' has people but no entry in kinds")
            elif kinds[k].get("per_difficulty") and len(people) != 1:
                err(r, f"'{k}' pays per difficulty: exactly one person")
        for pool in ("enemy_pool", "elite_pool"):
            if not [e for e in gen.get(pool, []) if e not in here and enemies[e].get("size", 1) == 1]:
                err(r, f"nobody left in {pool} once every account is closed")
