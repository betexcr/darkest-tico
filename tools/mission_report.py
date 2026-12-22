#!/usr/bin/env python3
"""Tables from the campaign bot's expedition rows (P9-10e).

    godot --headless --path . -s tools/playtest_campaign.gd -- ... --rows rows.jsonl
    python3 tools/mission_report.py rows.jsonl [more.jsonl ...] [--by region] [--curve]

One row per difficulty, mission type and length: how often it is cleared (with a 95% interval and the
difference with the boss hunt of the same difficulty), what it costs the party, and what it brings:
  net     colones per expedition: found, paid and what the loot sells for, less the items spent and the
          EBAIS for the wounds
  worth   net + RELIQUIA per Reliquia + XP per point of experience of each hero (the bot's own prices when
          it compares the week's encargos), as a share of the boss hunt's
  worth per risk   that share divided by the share of expeditions lost, both against the boss hunt
--by region: cleared % per region. --curve: colones in hand by week (whole campaigns).
"""
import json
import math
import sys
from collections import defaultdict

RELIQUIA = 400
XP = 60
TIERS = ["aprendiz", "veterano", "campeon"]
TYPES = ["jefe", "explorar", "altares", "santos", "caza", "vecino"]
LENGTHS = ["", "corta", "media", "larga"]


def mean(rows, key):
    return sum(float(r.get(key, 0) or 0) for r in rows) / max(len(rows), 1)


def wilson(won, n):
    p, z = won / n, 1.96
    den = 1 + z * z / n
    mid = (p + z * z / (2 * n)) / den
    half = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / den
    return 100 * (mid - half), 100 * (mid + half)


def won(r):
    return r.get("result") == "objective"


def stats(rows):
    n = len(rows)
    w = sum(map(won, rows))
    nets = [r.get("gained", 0) - r.get("used", 0) - r.get("bill", 0) for r in rows]
    net = sum(nets) / n
    sd = math.sqrt(sum((x - net) ** 2 for x in nets) / max(n - 1, 1))
    worth = net + RELIQUIA * mean(rows, "reliquias") + XP * mean(rows, "xp")
    return {"n": n, "clear": 100 * w / n, "ci": wilson(w, n), "deaths": mean(rows, "deaths"), "net": net, "net_se": sd / math.sqrt(n), "worth": worth}


def table(rows):
    cells = defaultdict(list)
    for r in rows:
        cells[(r.get("difficulty"), r.get("mission", "jefe"), r.get("length", ""))].append(r)
    for tier in TIERS:
        if not any(k[0] == tier for k in cells):
            continue
        boss = stats(cells[(tier, "jefe", "")]) if cells.get((tier, "jefe", "")) else None
        print(f"\n### {tier}\n")
        print("| Mission | n | Cleared (95%) | vs boss | Deaths | Rooms | Moves | Fights | Stress: + / top | Found ₡ | Spent ₡ | EBAIS ₡ | Net ₡ (± s.e.) | XP | Reliquias | Worth vs boss |")
        print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
        for t in TYPES:
            for length in LENGTHS:
                c = cells.get((tier, t, length))
                if not c:
                    continue
                s = stats(c)
                vs = f"{s['clear'] - boss['clear']:+.0f}" if boss and t != "jefe" else ""
                share = f"{100 * s['worth'] / boss['worth']:.0f}%" if boss and boss["worth"] > 0 else ""
                print(f"| {t}{' ' + length if length else ''} | {s['n']} | {s['clear']:.0f}% ({s['ci'][0]:.0f}–{s['ci'][1]:.0f}) | {vs} | {s['deaths']:.2f}"
                      f" | {mean(c, 'rooms_seen'):.0f}/{mean(c, 'rooms_total'):.0f} | {mean(c, 'moves'):.0f} | {mean(c, 'fights'):.1f}"
                      f" | {mean(c, 'stress_up'):+.0f} / {mean(c, 'max_stress'):.0f} | {mean(c, 'gained'):.0f} | {mean(c, 'used'):.0f} | {mean(c, 'bill'):.0f}"
                      f" | {s['net']:.0f} ± {s['net_se']:.0f} | {mean(c, 'xp'):.1f} | {mean(c, 'reliquias'):.1f} | {share} |")
        lengths(tier, cells, boss)


def lengths(tier, cells, boss):
    """The five types together, per length."""
    print("\n| All five types | n | Cleared (95%) | Deaths | Net ₡ | Worth vs boss | Lost on the way: Retirada / a death / gave up / fell |")
    print("|---|---:|---:|---:|---:|---:|---|")
    for length in LENGTHS:
        c = [r for t in TYPES for r in cells.get((tier, t, length), []) if (t == "jefe") == (length == "")]
        if not c:
            continue
        s = stats(c)
        lost = [r for r in c if not won(r)]
        fled = sum(1 for r in lost if r.get("fled_fight"))
        gave = sum(1 for r in lost if r.get("gave_up"))
        fell = sum(1 for r in lost if r.get("result") == "defeat")
        stuck = sum(1 for r in lost if r.get("result") == "stuck")
        share = f"{100 * s['worth'] / boss['worth']:.0f}%" if boss and boss["worth"] > 0 else ""
        print(f"| {length or 'boss hunt'} | {s['n']} | {s['clear']:.0f}% ({s['ci'][0]:.0f}–{s['ci'][1]:.0f}) | {s['deaths']:.2f} | {s['net']:.0f} | {share}"
              f" | {fled} / {len(lost) - fled - gave - fell - stuck} / {gave} / {fell}{f' (stuck {stuck})' if stuck else ''} |")


def by_region(rows):
    regions = list(dict.fromkeys(r.get("region") for r in rows))
    print("\n| Difficulty · length | " + " | ".join(regions) + " |")
    print("|---|" + "---:|" * len(regions))
    for tier in TIERS:
        for length in LENGTHS:
            out = []
            for g in regions:
                c = [r for r in rows if r.get("difficulty") == tier and r.get("length", "") == length and r.get("region") == g]
                out.append(f"{100 * sum(map(won, c)) / len(c):.0f}% ({len(c)})" if c else "—")
            if any(x != "—" for x in out):
                print(f"| {tier} · {length or 'boss hunt'} | " + " | ".join(out) + " |")


def main():
    args = sys.argv[1:]
    rows = []
    for a in args:
        if not a.startswith("--"):
            with open(a, encoding="utf-8") as f:
                rows += [json.loads(x) for x in f if x.strip()]
    table(rows)
    if "--by-region" in args or "--by" in args:
        by_region(rows)


if __name__ == "__main__":
    main()
