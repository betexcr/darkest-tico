#!/usr/bin/env python3
"""
Summarise a telemetry log (P5-01) for balance work (P5-02).

    python3 tools/telemetry_report.py [path/to/telemetry.jsonl] [--weeks]
    python3 tools/telemetry_report.py --targets [path] [--no-fail]

--weeks adds the week-by-week money table when the log holds soak sessions or bot campaigns
(it is always printed for a player's log).

--targets (P7-09) prints only the Beta exit metrics of doc 06 §4 (TARGETS below: the same
bands as the table there) with PASS / FAIL / NO DATA each, and exits 1 when any is FAIL
(--no-fail: always 0). A metric with no data in the log never fails.

The game writes `user://telemetry.jsonl` (one JSON object per line, field "kind"):
  - session      game started (save version, week)
  - mission_end  result (objective | defeat | flee), difficulty, rooms, fights, loot, party
  - stress_spike a hero reached the resolve check (quebranto / virtud) or collapsed
  - week         end of a week: colones now, colones in / out during the week, roster
                 ("week" is already the next one: the end of week 1 says week 2)
  - campaign_start (P7-09) a new campaign (Nueva campaña, the hub's DEV reset, each bot
                 campaign): colones, roster
  - crash_detected (P8-02) the session before this one did not quit cleanly
  - campaign_end (bot, P6-51) how far a bot campaign got: regions cleared per difficulty,
                 portal components, Portón acts, ending, week, Reliquias spent / left
  - ghost        (P10-07) a ghost with an account: met | heard | settled | killed, who it was, its interest
  - soak_session (tools/soak_campaigns.gd, P6-51) one bot campaign in its own process:
                 ok | crash | timeout | script_error; the report prints the crash-free rate
Without a path it looks in Godot's user folder for this project (Linux, macOS, Windows).
`tools/playtest_campaign.gd -- --telemetry <path>` writes the same log from bot campaigns, and
`tools/soak_campaigns.gd -- --out <path>` runs many of them, one process each.
"""
import json
import os
import sys
from collections import Counter, defaultdict
from pathlib import Path

PROJECT_NAME = "Darkest Tico"


def default_path() -> Path:
    name = PROJECT_NAME
    for line in (Path(__file__).resolve().parent.parent / "project.godot").read_text(encoding="utf-8").splitlines():
        if line.startswith("config/name="):
            name = line.split("=", 1)[1].strip().strip('"')
    if sys.platform.startswith("win"):
        base = Path(os.environ.get("APPDATA", "")) / "Godot" / "app_userdata"
    elif sys.platform == "darwin":
        base = Path.home() / "Library" / "Application Support" / "Godot" / "app_userdata"
    else:
        base = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")) / "godot" / "app_userdata"
    return base / name / "telemetry.jsonl"


def load(path: Path) -> list:
    rows = []
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = line.strip()
        if not line:
            continue
        try:
            rows.append(json.loads(line))
        except json.JSONDecodeError:
            print(f"(skipping unreadable line {n})")
    return rows


def pct(a: int, b: int) -> str:
    return f"{100.0 * a / b:.0f}%" if b else "—"


# --- Beta exit targets (P7-09, doc 06 §4) ---------------------------------------------------
# Each target: id, what it measures, the band (lo / hi: None = open), the unit. Doc 06 §4 has
# the same table (tools/test_telemetry_report.py checks they agree): change both together.
TARGETS = [
    {"id": "week2", "name": "Campaigns that reach week 2 (churn proxy)", "lo": 0.75, "hi": None, "unit": "%"},
    {"id": "bank_slope", "name": "Bank slope, median campaign", "lo": -250, "hi": 1500, "unit": "₡/week"},
    {"id": "broke", "name": "Campaigns that go broke (a week ends under 10% of the starting colones)", "lo": None, "hi": 0.15, "unit": "%"},
    {"id": "class_top", "name": "Most-picked class, share of winning parties", "lo": None, "hi": 0.65, "unit": "%"},
    {"id": "class_count", "name": "Distinct classes in winning parties", "lo": 8, "hi": None, "unit": ""},
    {"id": "deaths", "name": "Heroes lost per expedition", "lo": 0.05, "hi": 0.25, "unit": ""},
    {"id": "crash_free", "name": "Crash-free sessions", "lo": 0.98, "hi": None, "unit": "%"},
]
BROKE_SHARE = 0.10


def fmt_value(v, unit: str) -> str:
    if unit == "%":
        return f"{100.0 * v:.0f}%" if abs(100.0 * v - round(100.0 * v)) < 0.05 else f"{100.0 * v:.1f}%"
    if unit == "₡/week":
        return f"{v:+,.0f} ₡/week".replace(",", " ")
    if isinstance(v, float) and not v.is_integer():
        return f"{v:.2f}"
    return f"{int(v)}"


def band_text(t: dict) -> str:
    lo, hi, u = t["lo"], t["hi"], t["unit"]
    if lo is not None and hi is not None:
        return f"{fmt_value(lo, u)} to {fmt_value(hi, u)}"
    if lo is not None:
        return f"≥ {fmt_value(lo, u)}"
    return f"≤ {fmt_value(hi, u)}"


def start_colones() -> int:
    data = json.loads((Path(__file__).resolve().parent.parent / "data" / "balance.json").read_text(encoding="utf-8"))
    return int(data.get("hub", {}).get("start_colones", 0))


def split_campaigns(rows: list) -> list:
    """The log cut into campaigns, oldest first. A campaign starts at a campaign_start line and
    ends at a campaign_end line (bot); in older logs without them, the week going down starts a
    new one. soak_session lines (written by the soak's parent process) belong to none.
    The game's lines carry the save slot they belong to (P9-80), so playing two campaigns in
    turns doesn't mix them; lines without one (older builds, bots) go with slot 1, where the
    old single save was moved."""
    by_slot = defaultdict(list)
    for i, r in enumerate(rows):
        by_slot[int(r.get("slot", 1) or 1)].append((i, r))
    found = [c for numbered in by_slot.values() for c in _split_slot(numbered)]
    return [[r for _, r in c] for c in sorted(found, key=lambda c: c[0][0])]


def _split_slot(numbered: list) -> list:
    out, cur, last_week = [], [], 0
    for i, r in numbered:
        kind = r.get("kind", "?")
        if kind in ("soak_session", "crash_detected"):
            continue
        week = int(r.get("week", 0) or 0)
        if cur and (kind == "campaign_start" or week < last_week):
            out.append(cur)
            cur, last_week = [], 0
        cur.append((i, r))
        last_week = max(last_week, week)
        if kind == "campaign_end":
            out.append(cur)
            cur, last_week = [], 0
    if cur:
        out.append(cur)
    return out


def slope(points: list):
    """Least-squares slope of (week, colones); None with fewer than two weeks."""
    if len({w for w, _ in points}) < 2:
        return None
    n = len(points)
    mx = sum(w for w, _ in points) / n
    my = sum(c for _, c in points) / n
    return sum((w - mx) * (c - my) for w, c in points) / sum((w - mx) ** 2 for w, _ in points)


def median(xs: list):
    xs = sorted(xs)
    n = len(xs)
    return None if n == 0 else (xs[n // 2] if n % 2 else (xs[n // 2 - 1] + xs[n // 2]) / 2.0)


def compute_targets(rows: list) -> dict:
    """Each target id → {"value": number or None, "detail": str}."""
    res = {}
    camps = split_campaigns(rows)
    reached = [c for c in camps if max(int(r.get("week", 0) or 0) for r in c) >= 2]
    res["week2"] = {"value": len(reached) / len(camps) if camps else None,
                    "detail": f"{len(reached)} of {len(camps)} campaigns"}

    slopes, broke, with_weeks = [], 0, 0
    floor = BROKE_SHARE * start_colones()
    for c in camps:
        # The starting colones are the bank at the end of "week 0".
        pts = [(0, int(r["colones"])) for r in c if r.get("kind") == "campaign_start" and "colones" in r]
        weeks = [r for r in c if r.get("kind") == "week"]
        # A week line is written after the week changes: its colones are the bank at the end of
        # week ("week" - 1).
        pts += [(int(r.get("week", 1)) - 1, int(r.get("colones", 0))) for r in weeks]
        s = slope(pts)
        if s is not None:
            slopes.append(s)
        if weeks:
            with_weeks += 1
            if any(int(r.get("colones", 0)) < floor for r in weeks):
                broke += 1
    m = median(slopes)
    res["bank_slope"] = {"value": m, "detail": (f"{len(slopes)} campaigns, from {min(slopes):+.0f} to {max(slopes):+.0f}"
                                                if slopes else "no campaign with two weeks")}
    res["broke"] = {"value": broke / with_weeks if with_weeks else None,
                    "detail": f"{broke} of {with_weeks} campaigns under {floor:.0f} ₡"}

    missions = [r for r in rows if r.get("kind") == "mission_end"]
    wins = [m for m in missions if m.get("result") == "objective"]
    picks = Counter()
    for m in wins:
        picks.update({str(h.get("hero", "?")) for h in m.get("party", [])})
    if picks:
        top, n = picks.most_common(1)[0]
        res["class_top"] = {"value": n / len(wins), "detail": f"{top} in {n} of {len(wins)} winning parties"}
    else:
        res["class_top"] = {"value": None, "detail": "no winning party"}
    res["class_count"] = {"value": len(picks) if wins else None,
                          "detail": ", ".join(f"{k} {v}" for k, v in picks.most_common()) or "no winning party"}

    deaths = sum(sum(1 for h in m.get("party", []) if h.get("dead")) for m in missions)
    res["deaths"] = {"value": deaths / len(missions) if missions else None,
                     "detail": f"{deaths} in {len(missions)} expeditions"}

    sessions = sum(1 for r in rows if r.get("kind") in ("session", "soak_session"))
    crashes = sum(1 for r in rows if r.get("kind") == "crash_detected")
    crashes += sum(1 for r in rows if r.get("kind") == "soak_session" and r.get("result") != "ok")
    res["crash_free"] = {"value": (sessions - crashes) / sessions if sessions else None,
                         "detail": f"{max(sessions - crashes, 0)} of {sessions} sessions"
                                   + ("" if sessions else " (a bot run logs sessions only through tools/soak_campaigns.gd)")}
    return res


def verdict(t: dict, value) -> str:
    if value is None:
        return "NO DATA"
    if t["lo"] is not None and value < t["lo"] - 1e-9:
        return "FAIL"
    if t["hi"] is not None and value > t["hi"] + 1e-9:
        return "FAIL"
    return "PASS"


def print_targets(rows: list) -> int:
    """Prints the targets table; returns the number of FAILs."""
    res = compute_targets(rows)
    print("## Beta exit targets (doc 06 §4)\n")
    print("| Metric | Value | Band | Result | Detail |")
    print("|---|---:|---|---|---|")
    fails = 0
    for t in TARGETS:
        r = res[t["id"]]
        v = verdict(t, r["value"])
        fails += v == "FAIL"
        shown = fmt_value(r["value"], t["unit"]) if r["value"] is not None else "—"
        print(f"| {t['name']} (`{t['id']}`) | {shown} | {band_text(t)} | **{v}** | {r['detail']} |")
    print(f"\n{fails} target(s) failed." if fails else "\nEvery measured target passed.")
    return fails


def print_ghosts(rows: list) -> None:
    """P10-07: what this player did with the ghosts, expedition by expedition, and the first one settled."""
    print("## Ghosts with an account (P10)\n")
    print("| Expedition | Met | Heard | Settled | Killed |")
    print("|---:|---:|---:|---:|---:|")
    trip, count, total, first = 1, Counter(), Counter(), None
    kinds = defaultdict(Counter)

    def flush() -> None:
        if count:
            print(f"| {trip} | {count['met']} | {count['heard']} | {count['settled']} | {count['killed']} |")

    for r in rows:
        if r.get("kind") == "ghost":
            what = r.get("what", "?")
            count[what] += 1
            total[what] += 1
            kinds[r.get("id", "?")][what] += 1
            if what == "settled" and first is None:
                first = (trip, r)
        elif r.get("kind") == "mission_end":
            flush()
            trip, count = trip + 1, Counter()
    flush()
    print(f"| **all** | {total['met']} | {total['heard']} | {total['settled']} | {total['killed']} |")
    print("\n| Ghost | Met | Heard | Settled | Killed |")
    print("|---|---:|---:|---:|---:|")
    for k, c in sorted(kinds.items()):
        print(f"| {k} | {c['met']} | {c['heard']} | {c['settled']} | {c['killed']} |")
    if first:
        print(f"\nFirst settled: expedition {first[0]}, {first[1].get('person') or first[1].get('id')}.\n")
    else:
        print("\nNever settled one.\n")


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = Path(args[0]) if args else default_path()
    if not path.exists():
        print(f"No telemetry at {path}")
        return 1
    rows = load(path)
    by_kind = defaultdict(list)
    for r in rows:
        by_kind[r.get("kind", "?")].append(r)
    print(f"# Telemetry — {path}\n")
    print(f"{len(rows)} events: " + ", ".join(f"{k} {len(v)}" for k, v in sorted(by_kind.items())) + "\n")
    if "--targets" in sys.argv:
        fails = print_targets(rows)
        return 1 if fails and "--no-fail" not in sys.argv else 0

    missions = by_kind["mission_end"]
    if missions:
        print("## Missions\n")
        print("| Region · difficulty | Missions | Objective | Defeat | Fled | Success |")
        print("|---|---:|---:|---:|---:|---:|")
        diffs = defaultdict(Counter)
        for m in missions:
            diffs[f"{m.get('region', '?')} · {m.get('difficulty', '?')}"][m.get("result", "?")] += 1
        total = Counter()
        for d, c in sorted(diffs.items()):
            n = sum(c.values())
            total.update(c)
            print(f"| {d} | {n} | {c['objective']} | {c['defeat']} | {c['flee']} | {pct(c['objective'], n)} |")
        n = sum(total.values())
        print(f"| **all** | {n} | {total['objective']} | {total['defeat']} | {total['flee']} | **{pct(total['objective'], n)}** |")
        deaths = sum(sum(1 for h in m.get("party", []) if h.get("dead")) for m in missions)
        print(f"\nHeroes lost: {deaths} ({deaths / len(missions):.2f} per mission). Doc 04 target: 55–70% success.\n")

    if by_kind["ghost"]:
        print_ghosts(rows)

    spikes = by_kind["stress_spike"]
    if spikes:
        print("## Stress spikes\n")
        c = Counter(s.get("result", "?") for s in spikes)
        print(", ".join(f"{k}: {v}" for k, v in c.most_common()))
        print(f"In an expedition: {sum(1 for s in spikes if s.get('in_mission'))} of {len(spikes)}.\n")

    soak = by_kind["soak_session"]
    if soak:
        print("## Soak sessions (crashes)\n")
        c = Counter(s.get("result", "?") for s in soak)
        ok = c["ok"]
        print(f"**Crash-free: {pct(ok, len(soak))}** ({ok} of {len(soak)} sessions; P6-53 target > 98%). "
              + ", ".join(f"{k} {v}" for k, v in c.most_common()) + ".")
        secs = [int(s.get("seconds", 0)) for s in soak]
        print(f"Session time: median {sorted(secs)[len(secs) // 2] / 60:.1f} min, total {sum(secs) / 3600:.1f} h.\n")
        bad = [s for s in soak if s.get("result") != "ok"]
        if bad:
            print("| Seed | Result | Exit | SCRIPT ERRORs | Week | First error | Log |")
            print("|---:|---|---:|---:|---:|---|---|")
            for s in bad:
                print(f"| {s.get('seed')} | {s.get('result')} | {s.get('exit_code')} | {s.get('script_errors', 0)} | {s.get('week')} "
                      f"| {str(s.get('first_error', '')).replace('|', '/')[:140]} | {s.get('log', '')} |")
            print()

    camps = by_kind["campaign_end"]
    if camps:
        print("## Campaign progress (bot)\n")
        print("| Seed | Campaign | Weeks | Regions cleared (A/V/C clears) | Components | Portón acts | Ending | Deaths | ₡ | Reliquias spent / left | Upgrades |")
        print("|---:|---:|---:|---|---:|---|---|---:|---:|---|---:|")
        for p in camps:
            regs = ", ".join(f"{rid} {d.get('aprendiz', 0)}/{d.get('veterano', 0)}/{d.get('campeon', 0)}"
                             for rid, d in (p.get("regions") or {}).items() if isinstance(d, dict))
            print(f"| {p.get('seed')} | {p.get('campaign')} | {p.get('last_week')} | {regs or 'none'} | {len(p.get('components', []))} "
                  f"| {p.get('acts_done', 0)}/{p.get('acts', 0)} | {p.get('ending') or '—'} | {p.get('deaths', 0)} | {p.get('colones', 0)} "
                  f"| {p.get('reliquias_spent', 0)} / {p.get('reliquias', 0)} | {p.get('upgrade_levels', 0)} |")
        won = [p for p in camps if p.get("won")]
        print(f"\nReached the finale: {len(won)} of {len(camps)}"
              + (f" (weeks {', '.join(str(p.get('last_week')) for p in won)})" if won else "") + ".\n")

    weeks = by_kind["week"]
    if weeks and ("--weeks" in sys.argv or not (soak or camps)):
        print("## Weeks\n")
        print("| Week | Colones | In | Out | Net | Roster | Fallen |")
        print("|---:|---:|---:|---:|---:|---:|---:|")
        for w in weeks:
            i, o = int(w.get("colones_in", 0)), int(w.get("colones_out", 0))
            print(f"| {w.get('week')} | {w.get('colones')} | {i} | {o} | {i - o:+d} | {w.get('roster')} | {w.get('fallen', 0)} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
