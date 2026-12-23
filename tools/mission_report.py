#!/usr/bin/env python3
"""Tables from the campaign bot's expedition rows (P9-10e).

    godot --headless --path . -s tools/playtest_campaign.gd -- ... --rows rows.jsonl
    python3 tools/mission_report.py rows.jsonl [more.jsonl ...] [--by-region] [--curve]

One row per difficulty, mission type and length: how often it is cleared (with a 95% interval and the
difference with the boss hunt of the same difficulty), what it costs the party, and what it brings:
  net     colones per expedition: found, paid and what the loot sells for, less the items spent and the
          EBAIS for the wounds
  worth   net + RELIQUIA per Reliquia + FRAGMENTO per Fragmento (bosses only) + XP per point of experience of
          each hero (the prices the bot compares the week's encargos with), as a share of the boss hunt's
--by-region: cleared % per region too. --curve: whole campaigns instead (weeks to the ending, deaths, colones
and Reliquias by week), one group per file. --bands (P9-98): cleared % per tier against the owner's bands
(doc 01 §6), whole and by region, season, bonds and paths, with the standard error between campaigns; every
file together.
"""
import json
import math
import sys
from collections import defaultdict

RELIQUIA = 400
FRAGMENTO = 800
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
    worth = net + RELIQUIA * mean(rows, "reliquias") + FRAGMENTO * mean(rows, "fragmentos") + XP * mean(rows, "xp")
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
        print("| Mission | n | Cleared (95%) | vs boss | Deaths | Rooms | Moves | Fights | Stress: + / top | Found ₡ | Spent ₡ | EBAIS ₡ | Net ₡ (± s.e.) | XP | Reliquias | Fragm. | Worth vs boss |")
        print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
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
                      f" | {s['net']:.0f} ± {s['net_se']:.0f} | {mean(c, 'xp'):.1f} | {mean(c, 'reliquias'):.1f} | {mean(c, 'fragmentos'):.1f} | {share} |")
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


def campaigns(rows):
    """Whole campaigns (--curve): one line each, then the colones and Reliquias in hand by week, by group.
    Files are the groups: `--mission mix` rows in one, `--mission jefe` in the other."""
    groups = defaultdict(lambda: defaultdict(list))
    for r in rows:
        groups[r["file"]][(r.get("seed"), r.get("campaign", 1))].append(r)
    print("\n| Campaigns | Finished | Weeks to the ending: median (range) | Expeditions | Cleared | Deaths per expedition | Not a boss hunt | Paths / bonds / combos per expedition | Weeks with a season |")
    print("|---|---:|---:|---:|---:|---:|---:|---:|---:|")
    for name, g in groups.items():
        all_rows = [r for c in g.values() for r in c]
        weeks = sorted(c[-1]["week"] for c in g.values() if c[-1].get("ending"))
        n = len(all_rows)
        med = weeks[len(weeks) // 2] if weeks else "—"
        print(f"| {name} | {len(weeks)} of {len(g)} | {med} ({weeks[0]}–{weeks[-1]}) " if weeks else f"| {name} | 0 of {len(g)} | — ", end="")
        print(f"| {n} | {100 * sum(map(won, all_rows)) / n:.0f}% | {mean(all_rows, 'deaths'):.2f} | {100 * sum(1 for r in all_rows if r.get('mission', 'jefe') != 'jefe') / n:.0f}%"
              f" | {mean(all_rows, 'paths'):.1f} / {mean(all_rows, 'bonds'):.1f} / {mean(all_rows, 'combos'):.1f} | {100 * sum(1 for r in all_rows if r.get('season')) / n:.0f}% |")
    marks = [4, 8, 12, 16, 20, 24, 30, 36, 42, 48]
    for key, label in (("colones_end", "Colones in hand"), ("reliquias_end", "Reliquias in hand")):
        print(f"\n| {label}, mean (campaigns still going) | " + " | ".join(f"wk {w}" for w in marks) + " |")
        print("|---|" + "---:|" * len(marks))
        for name, g in groups.items():
            out = []
            for w in marks:
                v = [r[key] for c in g.values() for r in c if r["week"] == w and key in r]
                out.append(f"{sum(v) / len(v):.0f} ({len(v)})" if v else "—")
            print(f"| {name} | " + " | ".join(out) + " |")
    print("\n| Tier in campaigns | " + " | ".join(groups) + " |")
    print("|---|" + "---:|" * len(groups))
    for tier in TIERS:
        for boss in (True, False):
            out = []
            for g in groups.values():
                c = [r for x in g.values() for r in x if r.get("difficulty") == tier and (r.get("mission", "jefe") == "jefe") == boss]
                out.append(f"{100 * sum(map(won, c)) / len(c):.0f}% of {len(c)}, {mean(c, 'deaths'):.2f} deaths" if c else "—")
            print(f"| {tier}, {'boss hunts' if boss else 'other missions'} | " + " | ".join(out) + " |")


BANDS = {"aprendiz": "85–90", "veterano": "70–80", "campeon": "55–70"}


def bands(rows):
    """--bands: a campaign's expeditions go up and down together, so the error is between campaigns."""
    def cell(c):
        if not c:
            return "—"
        p = sum(map(won, c)) / len(c)
        by = defaultdict(lambda: [0, 0])
        for r in c:
            g = by[(r["file"], r.get("seed"), r.get("campaign", 1))]
            g[0] += won(r)
            g[1] += 1
        m = len(by)
        se = math.sqrt(sum((a - p * b) ** 2 for a, b in by.values()) * m / max(m - 1, 1)) / len(c)
        return f"{100 * p:.0f} ± {100 * se:.0f} ({len(c)})"

    def line(name, test):
        print(f"| {name} | " + " | ".join(cell([r for r in rows if r.get("difficulty") == t and test(r)]) for t in TIERS) + " |")

    print("\n| Cleared % ± s.e. (expeditions) | " + " | ".join(f"{t} ({BANDS[t]})" for t in TIERS) + " |")
    print("|---|" + "---:|" * len(TIERS))
    line("**all**", lambda r: True)
    line("weeks 1–8", lambda r: r["week"] <= 8)
    line("weeks 1–24", lambda r: r["week"] <= 24)
    line("boss hunts", lambda r: r.get("mission", "jefe") == "jefe")
    line("other missions", lambda r: r.get("mission", "jefe") != "jefe")
    for g in ["sotanos", "bosque", "canaverales", "pueblo_fantasma", "ruinas_volcanicas", "porton"]:
        line(g, lambda r: r["region"] == g)
    for g in sorted({r.get("season") or "" for r in rows}):
        line(g or "no season", lambda r: (r.get("season") or "") == g)
    for b in range(4):
        line(f"{b}{'+' if b == 3 else ''} bonds in the party", lambda r: min(int(r.get("bonds", 0)), 3) == b)
    for b in range(5):
        line(f"{b} paths in the party", lambda r: int(r.get("paths", 0)) == b)
    print("| deaths per expedition | " + " | ".join(f"{mean([r for r in rows if r.get('difficulty') == t], 'deaths'):.2f}" for t in TIERS) + " |")


def main():
    args = sys.argv[1:]
    rows = []
    for a in args:
        if not a.startswith("--"):
            with open(a, encoding="utf-8") as f:
                rows += [{**json.loads(x), "file": a.rsplit("/", 1)[-1].removesuffix(".jsonl")} for x in f if x.strip()]
    if not rows:
        sys.exit(__doc__)
    if "--curve" in args:
        campaigns(rows)
        return
    if "--bands" in args:
        bands(rows)
        return
    table(rows)
    if "--by-region" in args:
        by_region(rows)


if __name__ == "__main__":
    main()
