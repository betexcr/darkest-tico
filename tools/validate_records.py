"""Checks for what the hacienda remembers (P9), called by tools/validate_data.py:
  - data/epitaphs.json (Cementerio, P9-40): a line per class, per region and per way to die.
  - data/bestiary.json (Bestiario, P9-60): lore for every enemy, the kills that open each part,
    and every boss and roaming mini-boss listed as rare.
  - data/achievements.json (Logros, P9-82): about 30, unique ids and store ids, facts that
    scripts/autoload/achievements.gd really gathers, and a test that unlocks each.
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
    check_bestiary(errors, enemies)
    check_achievements(errors, regions)


def _check_text(errors: list, where: str, text) -> None:
    if not isinstance(text, str) or not text.strip():
        errors.append(f"{where}: needs a text")
    elif re.search(r"[{}]", GENDERED.sub("", text)):
        errors.append(f"{where}: braces must be {{masculine|feminine}}")


def check_epitaphs(errors: list, enemies: dict, heroes: dict, regions: set) -> None:
    data = _load("epitaphs.json")
    causes = {f"family_{e.get('family')}" for e in enemies.values()} | {f"status_{s}" for s in TICK_STATUSES} \
        | {"trap", "curio", "mission", "hazard", "ally", "colapso", "unknown"}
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


def _boss_ids() -> set:
    out = set()
    for path in (DATA / "regions").glob("*.json"):
        gen = json.loads(path.read_text(encoding="utf-8")).get("generator", {})
        out |= {gen.get("boss_enemy_id"), (gen.get("roaming") or {}).get("enemy_id")}
    for act in (_load("story.json").get("finale") or {}).get("acts", []):
        out.add(act.get("boss_enemy_id"))
        out |= {i for i in act.get("boss_escort", []) if isinstance(i, str) and i.startswith("notario_")}
    return out - {None, ""}


def check_bestiary(errors: list, enemies: dict) -> None:
    data = _load("bestiary.json")
    lore = data.get("lore", {})
    for i in sorted(set(enemies) - set(lore)):
        errors.append(f"bestiary.json: enemy '{i}' has no lore")
    for i in sorted((set(lore) | set(data.get("rare", []))) - set(enemies)):
        errors.append(f"bestiary.json: '{i}' is not an enemy")
    for i, row in lore.items():
        text = row.get("text", "") if isinstance(row, dict) else ""
        if not text.strip():
            errors.append(f"bestiary.json: lore '{i}' needs a text")
        elif len(text) > 260:
            errors.append(f"bestiary.json: lore '{i}' is too long for its page ({len(text)} > 260 characters)")
    for kind in ("normal", "rare"):
        row = data.get("reveal", {}).get(kind, {})
        for part in ("elements", "lore", "drops"):
            if not isinstance(row.get(part), int) or row[part] < 1:
                errors.append(f"bestiary.json: reveal.{kind}.{part} must be a whole number of kills")
    for i in sorted(_boss_ids() - set(data.get("rare", []))):
        errors.append(f"bestiary.json: '{i}' is a boss or a roaming mini-boss, list it in rare")


def check_achievements(errors: list, regions) -> None:
    rows = _load("achievements.json").get("achievements", [])
    code = (DATA.parent / "scripts/autoload/achievements.gd").read_text(encoding="utf-8")
    facts = set(re.findall(r'"([a-z_]+)":', code)) | set(re.findall(r'out\["([a-z_]+)"\]', code)) | {"moment"}
    facts |= {f"cleared_{r}" for r in regions}
    test = (DATA.parent / "tests/test_achievements.gd").read_text(encoding="utf-8")
    if len(rows) < 30:
        errors.append(f"achievements.json: {len(rows)} achievements, doc 02 §13.3 asks for 30 or more")
    seen: set = set()
    for a in rows:
        i = a.get("id", "?")
        for key in (i, a.get("store_id", "")):
            if not key or key in seen:
                errors.append(f"achievements.json: '{i}' needs its own id and store_id")
            seen.add(key)
        for key in ("name", "text"):
            if not str(a.get(key, "")).strip():
                errors.append(f"achievements.json: '{i}' has no {key}")
        when = a.get("when", {})
        if not when:
            errors.append(f"achievements.json: '{i}' has no conditions")
        for fact, want in when.items():
            if fact not in facts:
                errors.append(f"achievements.json: '{i}' asks for '{fact}', a fact achievements.gd doesn't gather")
            if isinstance(want, dict) and set(want) != {"max"}:
                errors.append(f"achievements.json: '{i}': a condition is a number, a text, true/false or {{max}}")
        if when.get("moment") not in (None, "fight", "expedition", "ending", "town"):
            errors.append(f"achievements.json: '{i}' has an unknown moment '{when['moment']}'")
        if f'"{i}"' not in test:
            errors.append(f"tests/test_achievements.gd never unlocks '{i}'")
