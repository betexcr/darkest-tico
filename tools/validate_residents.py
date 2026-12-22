"""Checks for data/residents.json (P9-41, doc 02 §12.3), called by tools/validate_data.py: one resident per
building with a story of at least 4 steps, an answer that is always possible, effects within modest
limits, references that exist, texts that fit the card and a portrait in the art manifest.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

## The same list as scripts/domain/residents.gd `met`: key -> kind of value.
CONDITIONS = {"week": int, "clears": int, "deaths": int, "colones_under": int, "no_deaths": bool, "fallen_last_week": bool,
              "cleared": list, "not_cleared": list, "story": list, "not_story": list, "heard": list, "not_heard": list,
              "event": list, "chose": dict}
## What a step may wait for: things every campaign gets to (an `optional` step may wait for anything).
STEP_GATES = {"week", "clears", "cleared", "story", "heard", "chose"}
EFFECTS = {"colones", "reliquias", "stress", "give", "item", "sale"}
## A favour, not an income: the most one answer may give or take.
MAX_COLONES, MAX_STRESS, MAX_SALE, MAX_RELIQUIAS, MAX_ITEM_PRICE = 400, 5, 20, 1, 450
MIN_STEPS, MAX_STEP_CHARS, MAX_LINE, MAX_CHOICE = 4, 640, 330, 60
FALLEN = re.compile(r"\{[^{}]*\}")


def _load(name: str):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def check(errors: list) -> None:
    def err(where: str, what: str) -> None:
        errors.append(f"residents.json: {where}: {what}")

    residents = _load("residents.json").get("residents", [])
    town = {b["id"]: b for b in _load("town.json")["buildings"]}
    items = {i["id"]: i for i in _load("items.json")["items"]}
    regions = {r["id"] for r in _load("regions.json")["regions"]}
    events = {e["id"] for e in _load("town_events.json")["events"]}
    story = _load("story.json")
    flags = {f"frag_{r}" for r in regions} | {f"comp_{c['id']}" for c in story["portal"]["components"]} \
        | {f"porton_{a['id']}" for a in story["finale"]["acts"]} | {f"ending_{e['id']}" for e in story["finale"]["endings"]} \
        | {"porton_key", "final_arc_open", "campaign_won", "pact_ended"}
    heroes = {n for h in _load("heroes.json")["heroes"] for n in h["names_m"] + h["names_f"]}
    art = {a["id"]: a for a in json.loads((ROOT / "tools/art_manifest.json").read_text(encoding="utf-8"))["assets"]}
    steps = {f"{r['id']}.{s['id']}": {c["id"] for c in s["choices"]} for r in residents for s in r["steps"]}

    def cond(where: str, c, allowed=None) -> None:
        for k, v in (c or {}).items():
            if k not in CONDITIONS or not isinstance(v, CONDITIONS[k]):
                err(where, f"bad condition {k}: {v!r}")
            elif allowed is not None and k not in allowed:
                err(where, f"a step can't wait for '{k}' (it may never come): make it optional")
            elif k in ("cleared", "not_cleared"):
                bad = set(v) - regions
            elif k in ("story", "not_story"):
                bad = set(v) - flags
            elif k in ("heard", "not_heard"):
                bad = set(v) - set(steps)
            elif k == "event":
                bad = set(v) - events
            elif k == "chose":
                bad = {f"{s}={o}" for s, want in v.items() for o in (want if isinstance(want, list) else [want]) if o not in steps.get(s, set())}
            else:
                bad = set()
            if k in CONDITIONS and isinstance(v, CONDITIONS[k]) and (allowed is None or k in allowed) and bad:
                err(where, f"{k} names unknown {sorted(bad)}")

    def text(where: str, s, most: int, when=None) -> None:
        if not isinstance(s, str) or not s.strip():
            err(where, "needs a text")
            return
        if len(s) > most:
            err(where, f"{len(s)} characters (max {most})")
        marks = FALLEN.findall(s)
        if marks and not ({"deaths", "fallen_last_week"} & set(when or {})):
            err(where, f"{marks[0]} needs a `when` with deaths or fallen_last_week")
        if any(m != "{fallen}" and not re.fullmatch(r"\{[^{}|]*\|[^{}|]*\}", m) for m in marks):
            err(where, f"unknown placeholder in {s[:40]!r}")

    ids, seen = [r["id"] for r in residents], {}
    if len(set(ids)) != len(ids):
        errors.append("residents.json: repeated resident id")
    for r in residents:
        rid = r["id"]
        if r.get("building") not in town or r["building"] in seen:
            err(rid, f"building '{r.get('building')}' is unknown or already has a resident")
        seen[r["building"]] = rid
        for k in ("name", "label", "voice", "summary"):
            text(f"{rid} {k}", r.get(k), 300)
        if r.get("sex") not in ("m", "f"):
            err(rid, "sex must be m or f")
        if r["name"] in heroes:
            err(rid, f"'{r['name']}' is also a hero's name")
        if not (ROOT / str(r.get("art_fallback", "")).replace("res://", "")).is_file():
            err(rid, "art_fallback does not exist")
        a = art.get(f"portrait_{rid}", {})
        if a.get("out") != f"assets/portraits/{rid}.png" or a.get("size") != [512, 512]:
            err(rid, f"needs portrait_{rid} in tools/art_manifest.json (assets/portraits/{rid}.png, 512x512)")
        for c in town.get(r["building"], {}).get("closed_by", []):
            if c not in r.get("closed_by", []):
                err(rid, f"closed_by must list '{c}' like its building")
        must = [s for s in r["steps"] if not s.get("optional") and not s.get("requires", {}).get("chose")]
        if len(must) < MIN_STEPS:
            err(rid, f"{len(must)} steps everyone sees, needs {MIN_STEPS}")
        if len({s["id"] for s in r["steps"]}) != len(r["steps"]):
            err(rid, "repeated step id")
        if not any(c.get("effects") for s in r["steps"] for c in s["choices"]):
            err(rid, "needs a choice with an effect")
        for s in r["steps"]:
            where = f"{rid}.{s['id']}"
            text(f"{where} title", s.get("title"), 40)
            cond(where, s.get("requires"), None if s.get("optional") else STEP_GATES)
            if not isinstance(s.get("wait", 1), int) or s.get("wait", 1) < 1:
                err(where, "wait must be 1 or more weeks")
            for i, l in enumerate(s["lines"]):
                cond(f"{where} line {i + 1}", l.get("when"))
                text(f"{where} line {i + 1}", l.get("text"), MAX_LINE, {**s.get("requires", {}), **l.get("when", {})})
            if not any(not l.get("when") for l in s["lines"]):
                err(where, "needs a line without `when`")
            # Of the lines about one earlier choice only one shows; count the longest of each.
            tall, groups = 0, {}
            for l in s["lines"]:
                if "chose" in l.get("when", {}) or "deaths" in l.get("when", {}) or "no_deaths" in l.get("when", {}):
                    g = json.dumps(sorted(l["when"].get("chose", {"deaths": 0})))
                    groups[g] = max(groups.get(g, 0), len(l["text"]))
                else:
                    tall += len(l["text"])
            if tall + sum(groups.values()) > MAX_STEP_CHARS + 150:
                err(where, f"{tall + sum(groups.values())} characters in all, too long for its card")
            if not 1 <= len(s["choices"]) <= 3 or len({c["id"] for c in s["choices"]}) != len(s["choices"]):
                err(where, "needs 1 to 3 choices with their own ids")
            free = False
            for c in s["choices"]:
                w = f"{where} choice {c['id']}"
                fx = c.get("effects", {})
                text(w, c.get("choice"), MAX_CHOICE)
                text(f"{w} after", c.get("after"), MAX_LINE)
                free = free or (fx.get("colones", 0) >= 0 and "give" not in fx and "item" not in fx)
                if set(fx) - EFFECTS:
                    err(w, f"unknown effects {sorted(set(fx) - EFFECTS)}")
                for k, most in (("colones", MAX_COLONES), ("stress", MAX_STRESS), ("reliquias", MAX_RELIQUIAS)):
                    if k in fx and (not isinstance(fx[k], int) or fx[k] == 0 or abs(fx[k]) > most or (k == "reliquias" and fx[k] < 0)):
                        err(w, f"{k} {fx[k]} is out of range (up to {most})")
                for k in ("item", "give"):
                    if k in fx and (fx[k] not in items or items[fx[k]].get("slot") or items[fx[k]].get("price", 0) > MAX_ITEM_PRICE):
                        err(w, f"{k} '{fx[k]}' must be a consumable of {MAX_ITEM_PRICE} ₡ or less")
                if "sale" in fx:
                    sale = fx["sale"]
                    if sale.get("at") not in ("iglesia", "cantina", "clinica", "pulperia", "taller", "feria") or not -MAX_SALE <= sale.get("pct", 0) < 0:
                        err(w, f"sale {sale} must be at a building with prices, -1 to -{MAX_SALE} %")
            if not free and len(s["choices"]) > 1:
                err(where, "one choice must always be possible (no price, no item)")
        idle = r.get("idle", [])
        for i, l in enumerate(idle):
            cond(f"{rid} idle {i + 1}", l.get("when"))
            text(f"{rid} idle {i + 1}", l.get("text"), 200, l.get("when"))
        if sum(1 for l in idle if not l.get("when")) < 2 or sum(1 for l in idle if l.get("when")) < 4:
            err(rid, "needs 2 usual idle lines and 4 that react to the campaign")
        if not any((l.get("when") or {}).get("story") == ["campaign_won"] for l in idle) \
                or not any((l.get("when") or {}).get("fallen_last_week") for l in idle):
            err(rid, "needs an idle line for campaign_won and one for fallen_last_week")
    for b in sorted(set(town) - set(seen)):
        errors.append(f"residents.json: building '{b}' has no resident")
    met = (ROOT / "scripts/domain/residents.gd").read_text(encoding="utf-8")
    for k in CONDITIONS:
        if f'"{k}"' not in met:
            errors.append(f"residents.json: condition '{k}' is not in scripts/domain/residents.gd")


if __name__ == "__main__":
    found: list = []
    check(found)
    print("\n".join(found) or "ok")
