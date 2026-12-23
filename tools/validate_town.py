"""Checks for the changing town (P9-42, doc 02 §1.1), called by tools/validate_data.py: every
painted building has its run-down and thriving pictures at the size of its rect, thresholds in
order, ground patches and decor inside the town, people with a picture, metadata for every PNG.
"""
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
TOWN = ROOT / "assets" / "town"
STATES = ("rundown", "thriving")
KINDS = {"bulbs": {"from", "to", "sag", "n"}, "papel": {"from", "to", "sag", "n"}, "people": {"art", "x", "bottom", "height"}}
OPTIONAL = {"regions", "kind", "flip"}
## The town the player sees: left of the roster, above the bottom bar.
VISIBLE = (900, 656)


def _load(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def _png_size(path: Path):
    return struct.unpack(">II", path.read_bytes()[16:24])


def _hex(value) -> bool:
    v = str(value).lstrip("#")
    return len(v) in (6, 8) and all(c in "0123456789abcdefABCDEF" for c in v)


def check(errors: list) -> None:
    def err(what: str) -> None:
        errors.append(f"town_growth.json: {what}")

    d = _load(DATA / "town_growth.json")
    town = {b["id"]: b for b in _load(DATA / "town.json")["buildings"]}
    rects = _load(TOWN / "painted" / "layout.json")["rects"]
    share = _load(DATA / "balance.json")["town"]
    if not 0 < share["repaired_share"] < share["thriving_share"] <= 1:
        errors.append("balance.json: town.repaired_share must be above 0 and below town.thriving_share (at most 1)")
    for bid, r in rects.items():
        if bid not in town:
            errors.append(f"layout.json: '{bid}' is not a building of town.json")
        for name in [bid] + [f"{bid}_{s}" for s in STATES]:
            png = TOWN / "painted" / f"{name}.png"
            if not png.exists():
                errors.append(f"town picture missing: assets/town/painted/{name}.png (tools/town_paint.py --states)")
                continue
            if list(_png_size(png)) != [int(r[2]), int(r[3])]:
                errors.append(f"assets/town/painted/{name}.png is not the size of its rect in layout.json: its edges would not fit the painting")
    for bid, b in town.items():
        if bid not in rects and not b.get("art_fallback"):
            errors.append(f"town.json: '{bid}' is not in the painted town (tools/town_paint.py)")
    for png in sorted(TOWN.rglob("*.png")):
        if not png.with_suffix(".metadata.json").exists():
            errors.append(f"{png.relative_to(ROOT)}: no .metadata.json")
    for bid, g in d.get("ground", {}).items():
        if bid not in town:
            err(f"ground '{bid}' is not a building of town.json")
        if len(g.get("rect", [])) != 4 or not all(_hex(g.get(s)) for s in STATES):
            err(f"ground '{bid}' needs rect [x, y, w, h] and a colour for {' and '.join(STATES)}")
    regular = [r for r in _load(DATA / "regions.json")["regions"] if not r.get("final") and not r.get("wip")]
    seen = set()
    last = 0
    for i, row in enumerate(d.get("decor", [])):
        where = f"decor[{i}]"
        need = KINDS.get(row.get("kind"))
        if need is None:
            err(f"{where}: unknown kind '{row.get('kind')}'")
            continue
        if not need <= set(row) or not set(row) <= need | OPTIONAL:
            err(f"{where}: a '{row['kind']}' has the keys {sorted(need)} (and {sorted(OPTIONAL)})")
            continue
        n = row.get("regions")
        if not isinstance(n, int) or not 1 <= n <= len(regular):
            err(f"{where}: regions must be 1-{len(regular)}")
            continue
        if n < last:
            err(f"{where}: rows go in order of regions (new ones fade in at the end)")
        last = n
        seen.add(n)
        points = [row["from"], row["to"]] if "from" in row else [[row["x"], row["bottom"]]]
        if any(not (0 <= x <= VISIBLE[0] and 0 <= y <= VISIBLE[1]) for x, y in points):
            err(f"{where}: outside the visible town (0-{VISIBLE[0]}, 0-{VISIBLE[1]})")
        if "art" in row and not (ROOT / row["art"].replace("res://", "")).exists():
            err(f"{where}: picture missing ({row['art']})")
    if seen != set(range(1, len(regular) + 1)):
        err(f"every regular region cleared must add something: decor rows for {sorted(set(range(1, len(regular) + 1)) - seen)} missing")
