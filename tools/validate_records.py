"""Checks for what the hacienda remembers (P9), called by tools/validate_data.py:
  - data/epitaphs.json (Cementerio, P9-40): a line per class, per region and per way to die.
"""
import json
import re
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "data"
GENDERED = re.compile(r"\{[^{}|]*\|[^{}|]*\}")
TICK_STATUSES = ("sangrado", "veneno", "quemado")  # status_effects.gd TICK_DAMAGE


def _load(name: str):
    path = DATA / name
    try:
        return json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    except json.JSONDecodeError:
        return {}


def _ids(raw, key: str) -> dict:
    raw = raw.get(key, raw) if isinstance(raw, dict) else raw
    return raw if isinstance(raw, dict) else {x.get("id"): x for x in raw if isinstance(x, dict)}


def check(errors: list) -> None:
    enemies = _ids(_load("enemies.json"), "enemies")
    heroes = _ids(_load("heroes.json"), "heroes")
    regions = {r.get("id") for r in _load("regions.json").get("regions", [])}
    check_epitaphs(errors, enemies, heroes, regions)


def _check_text(errors: list, where: str, text) -> None:
    if not isinstance(text, str) or not text.strip():
        errors.append(f"{where}: needs a text")
    elif re.search(r"[{}]", GENDERED.sub("", text)):
        errors.append(f"{where}: braces must be {{masculine|feminine}}")


def check_epitaphs(errors: list, enemies: dict, heroes: dict, regions: set) -> None:
    data = _load("epitaphs.json")
    causes = {f"family_{e.get('family')}" for e in enemies.values()} | {f"status_{s}" for s in TICK_STATUSES} \
        | {"trap", "curio", "hazard", "ally", "colapso", "unknown"}
    for part, need in (("class", set(heroes)), ("region", regions), ("cause", causes)):
        have = data.get(part, {})
        for k in sorted(need - set(have)):
            errors.append(f"epitaphs.json: {part} '{k}' has no epitaph")
        for k in sorted(set(have) - need):
            if not (part == "cause" and k.startswith("enemy_") and k[len("enemy_"):] in enemies):
                errors.append(f"epitaphs.json: {part} '{k}' is unknown")
        for k, lines in have.items():
            if not lines:
                errors.append(f"epitaphs.json: {part} '{k}' is empty")
            for i, line in enumerate(lines):
                _check_text(errors, f"epitaphs.json: {part} '{k}' line {i + 1}", line.get("text"))
