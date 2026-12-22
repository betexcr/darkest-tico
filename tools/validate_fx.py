"""Checks of the look-only data (P9-70, P9-72), called by tools/validate_data.py.

data/combat_fx.json: every element and skill kind has an effect, every id a table names exists,
every layer has known keys, textures and colours.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

ELEMENTS = {"fuego", "hielo", "rayo", "agua", "tierra", "viento", "sagrado", "oscuridad"}
KINDS = {"attack", "heal", "buff", "physical", "magical", "allies"}
MOMENTS = {"crit", "death", "miss", "guard", "phase", "al_borde"}
GROW = {"shrink", "grow", "pop", "flat"}
COMMON = {"type", "at", "life", "delay", "add"}
LAYER_KEYS = {
    "particles": COMMON | {"tex", "n", "vary", "burst", "dir", "spread", "speed", "grav", "damp", "pull", "swirl", "ring",
                           "area", "size", "grow", "spin", "turn", "align", "colors"},
    "glow": COMMON | {"tex", "size", "stretch", "rot", "spin", "move", "rise", "color"},
    "slash": COMMON | {"count", "len", "width", "bend", "gap", "rot", "color", "core"},
    "bolt": COMMON | {"from", "to", "width", "branches", "flicks", "color", "core"},
}
PAIRS = {"at", "speed", "grav", "area", "size", "stretch", "move", "from"}
COLOR_RE = re.compile(r"^(#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?|@(light|dark)?(:(0(\.\d+)?|1(\.0+)?))?)$")
MAX_PARTICLES = 80


def _load(path: Path, errors: list) -> dict:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        errors.append(f"{path.name}: cannot load JSON ({exc})")
        return {}


def _num(v) -> bool:
    return isinstance(v, (int, float)) and not isinstance(v, bool)


def textures(root: Path) -> set:
    m = re.search(r"^const IDS := \[(.*?)\]", (root / "scripts/ui/fx_textures.gd").read_text(encoding="utf-8"), re.M | re.S)
    return set(re.findall(r'"(\w+)"', m.group(1))) if m else set()


def check(errors: list, root: Path) -> None:
    check_combat_fx(errors, root)
    check_atmosphere(errors, root)


# P9-72 data/atmosphere.json
WEATHER_KEYS = (LAYER_KEYS["particles"] - {"type", "at", "delay", "burst", "ring", "area"}) | {"place", "front"}
MAX_WEATHER = 220


def check_atmosphere(errors: list, root: Path) -> None:
    name = "atmosphere.json"
    d = _load(root / "data" / name, errors)
    if not d:
        return
    tex = textures(root)
    light = d.get("light", {})

    def num(v, lo: float, hi: float, where: str) -> None:
        if not (_num(v) and lo <= v <= hi):
            errors.append(f"{name}: {where} must be a number in {lo}-{hi}")

    def color(v, where: str) -> None:
        if not isinstance(v, str) or not re.match(r"^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$", v):
            errors.append(f"{name}: {where} is not a colour: {v!r}")

    def pair(v, where: str) -> None:
        if not (isinstance(v, list) and len(v) == 2 and all(_num(x) for x in v)):
            errors.append(f"{name}: {where} must be two numbers")

    num(light.get("min_fighters"), 0.5, 1, "light.min_fighters")
    for at in ("map", "fight"):
        pair(light.get("candle", {}).get(at), f"light.candle.{at}")
    # One look per tier, and darker tiers really are darker.
    order = [t["id"] for t in sorted(_load(root / "data/balance.json", errors)["light"]["tiers"], key=lambda t: -t["min"])]
    rows = light.get("tiers", {})
    if set(rows) != set(order):
        errors.append(f"{name}: light.tiers must be exactly {order}")
        return
    for tid, row in rows.items():
        for key, lo, hi in (("reach", 0.3, 3), ("glow", 0, 1.5), ("dark", 0.05, 1), ("fighters", 0.5, 1), ("flicker", 0, 1)):
            num(row.get(key), lo, hi, f"light.tiers.{tid}.{key}")
        color(row.get("warm"), f"light.tiers.{tid}.warm")
    for a, b in zip(order, order[1:]):
        for key in ("reach", "dark", "fighters"):
            if not rows[a].get(key, 0) > rows[b].get(key, 0):
                errors.append(f"{name}: light.tiers.{b}.{key} must be lower than in '{a}'")

    def scene(row: dict, where: str, extra: set) -> None:
        for key in set(row) - {"mist", "weather"} - extra:
            errors.append(f"{name}: {where} has unknown key '{key}'")
        for key in extra & set(row):
            color(row[key], f"{where}.{key}")
        mist = row.get("mist", {})
        if mist:
            color(mist.get("color"), f"{where}.mist.color")
            pair(mist.get("speed"), f"{where}.mist.speed")
            num(mist.get("low"), 0, 1, f"{where}.mist.low")
        layers = row.get("weather", [])
        if not layers:
            errors.append(f"{name}: {where} has no weather")
        if sum(int(x.get("n", 0)) for x in layers) > MAX_WEATHER:
            errors.append(f"{name}: {where} has more than {MAX_WEATHER} particles")
        for k, x in enumerate(layers):
            at = f"{where}.weather[{k}]"
            for key in set(x) - WEATHER_KEYS:
                errors.append(f"{name}: {at} has unknown key '{key}'")
            for key in PAIRS & set(x):
                pair(x[key], f"{at}.{key}")
            for c in x.get("colors", []):
                color(c, f"{at}.colors")
            if x.get("tex") not in tex:
                errors.append(f"{name}: {at} names unknown texture '{x.get('tex')}'")
            if x.get("place") not in {"top", "full", "floor"}:
                errors.append(f"{name}: {at}.place must be top, full or floor")
            if x.get("grow", "flat") not in GROW:
                errors.append(f"{name}: {at}.grow must be one of {sorted(GROW)}")
            num(x.get("life"), 0.2, 12, f"{at}.life")
            num(x.get("n"), 1, MAX_WEATHER, f"{at}.n")

    regions = {r["id"] for r in _load(root / "data/regions.json", errors).get("regions", [])}
    for rid in sorted(regions ^ set(d.get("regions", {}))):
        errors.append(f"{name}: regions must have exactly the regions of regions.json ('{rid}')")
    for rid, row in d.get("regions", {}).items():
        scene(row, f"regions.{rid}", {"grade", "floor"})
    seasons = {m["id"] for m in _load(root / "data/modifiers.json", errors).get("modifiers", [])}
    for sid, row in d.get("town", {}).get("seasons", {}).items():
        if sid not in seasons:
            errors.append(f"{name}: town.seasons has unknown season '{sid}'")
        scene(row, f"town.seasons.{sid}", {"tint"})


def check_combat_fx(errors: list, root: Path) -> None:
    name = "combat_fx.json"
    d = _load(root / "data" / name, errors)
    if not d:
        return
    tex = textures(root)
    effects = d.get("effects", {})

    def known(eid, where: str) -> None:
        if eid not in effects:
            errors.append(f"{name}: {where} names unknown effect '{eid}'")

    def color(v, where: str) -> None:
        if not isinstance(v, str) or not COLOR_RE.match(v):
            errors.append(f"{name}: {where} is not a colour: {v!r}")

    for e in sorted(ELEMENTS - set(d.get("elements", {}))):
        errors.append(f"{name}: element '{e}' has no effect")
    for e, row in d.get("elements", {}).items():
        if e not in ELEMENTS:
            errors.append(f"{name}: unknown element '{e}'")
        known(row.get("impact"), f"elements.{e}")
        color(row.get("color"), f"elements.{e}.color")
    for k in sorted(KINDS - set(d.get("kinds", {}))):
        errors.append(f"{name}: skill kind '{k}' has no effect")
    for k, row in d.get("kinds", {}).items():
        if not row.get("weapon") and "impact" not in row:
            errors.append(f"{name}: kinds.{k} needs 'weapon' or 'impact'")
        for key in ("cast", "impact"):
            if key in row:
                known(row[key], f"kinds.{k}.{key}")
        if "color" in row:
            color(row["color"], f"kinds.{k}.color")
    hits = d.get("hits", {})
    known(hits.get("default"), "hits.default")
    ids = {
        "skills": {s["id"] for s in _load(root / "data/skills.json", errors).get("skills", [])},
        "classes": {h["id"] for h in _load(root / "data/heroes.json", errors).get("heroes", [])},
    }
    for table in ("skills", "classes", "families"):
        for key, eid in hits.get(table, {}).items():
            known(eid, f"hits.{table}.{key}")
            if table in ids and key not in ids[table]:
                errors.append(f"{name}: hits.{table} has unknown id '{key}'")
    statuses = set(_load(root / "data/statuses.json", errors).get("statuses", {}))
    for need in ("_good", "_bad"):
        if need not in d.get("statuses", {}):
            errors.append(f"{name}: statuses needs '{need}'")
    for sid, row in d.get("statuses", {}).items():
        if sid not in statuses and not sid.startswith("_") and sid != "guardia":
            errors.append(f"{name}: statuses has unknown status '{sid}'")
        known(row.get("effect"), f"statuses.{sid}")
        color(row.get("color"), f"statuses.{sid}.color")
    for sid, eid in d.get("ticks", {}).items():
        known(eid, f"ticks.{sid}")
        if sid not in statuses:
            errors.append(f"{name}: ticks has unknown status '{sid}'")
    for m in sorted(MOMENTS - set(d.get("moments", {}))):
        errors.append(f"{name}: moment '{m}' has no effect")
    for m, eid in d.get("moments", {}).items():
        known(eid, f"moments.{m}")
    cam = d.get("camera", {})
    for m in sorted({"crit", "al_borde", "phase"} ^ set(cam)):
        errors.append(f"{name}: camera needs exactly crit, al_borde and phase ('{m}')")
    for m, row in cam.items():
        color(row.get("veil"), f"camera.{m}.veil")
        for key, lo, hi in (("scene", 1, 1.2), ("fighter", 1, 1.3), ("in", 0.02, 0.4), ("hold", 0, 0.8), ("out", 0.05, 1), ("dim", 0, 0.7)):
            if not (_num(row.get(key)) and lo <= row[key] <= hi):
                errors.append(f"{name}: camera.{m}.{key} must be a number in {lo}-{hi}")
    for eid, eff in effects.items():
        color(eff.get("color"), f"effects.{eid}.color")
        layers = eff.get("layers", [])
        if not layers:
            errors.append(f"{name}: effect '{eid}' has no layers")
        if sum(int(x.get("n", 0)) for x in layers) > MAX_PARTICLES:
            errors.append(f"{name}: effect '{eid}' has more than {MAX_PARTICLES} particles")
        for k, layer in enumerate(layers):
            where = f"effects.{eid}[{k}]"
            keys = LAYER_KEYS.get(layer.get("type"))
            if keys is None:
                errors.append(f"{name}: {where} has unknown type '{layer.get('type')}'")
                continue
            for key, v in layer.items():
                if key not in keys:
                    errors.append(f"{name}: {where} has unknown key '{key}'")
                elif key in PAIRS and not (isinstance(v, list) and len(v) == 2 and all(_num(x) for x in v)):
                    errors.append(f"{name}: {where}.{key} must be two numbers")
                elif key in ("color", "core"):
                    color(v, f"{where}.{key}")
                elif key == "colors":
                    for c in v:
                        color(c, f"{where}.colors")
            if "tex" in keys and layer.get("tex", "soft") not in tex:
                errors.append(f"{name}: {where} names unknown texture '{layer.get('tex')}'")
            if layer.get("grow", "flat") not in GROW:
                errors.append(f"{name}: {where}.grow must be one of {sorted(GROW)}")
            if not (_num(layer.get("life")) and 0 < layer["life"] <= 1.5 and 0 <= layer.get("delay", 0) <= 1):
                errors.append(f"{name}: {where} needs life in 0-1.5 s and delay in 0-1 s")
