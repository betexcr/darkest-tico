#!/usr/bin/env python3
"""
Summarise a telemetry log (P5-01) for balance work (P5-02).

    python3 tools/telemetry_report.py [path/to/telemetry.jsonl] [--weeks]

--weeks adds the week-by-week money table when the log holds soak sessions or bot campaigns
(it is always printed for a player's log).

The game writes `user://telemetry.jsonl` (one JSON object per line, field "kind"):
  - session      game started (save version, week)
  - mission_end  result (objective | defeat | flee), difficulty, rooms, fights, loot, party
  - stress_spike a hero reached the resolve check (quebranto / virtud) or collapsed
  - week         end of a week: colones now, colones in / out during the week, roster
  - campaign_end (bot, P6-51) how far a bot campaign got: regions cleared per difficulty,
                 portal components, Portón acts, ending, week, Reliquias spent / left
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
