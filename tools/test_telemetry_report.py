#!/usr/bin/env python3
"""
Checks tools/telemetry_report.py --targets (P7-09) on small made-up logs, and that the bands in
TARGETS are the ones in doc 06 §4's table.

    python3 tools/test_telemetry_report.py
"""
import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import telemetry_report as tr  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent


def hero(cls: str, dead: bool = False) -> dict:
    return {"hero": cls, "dead": dead}


def campaign(weeks: list, wins: list, start: int = 5000, end: bool = True) -> list:
    """A bot-style campaign: campaign_start, one mission_end and one week line per entry of
    `weeks` (the bank at that week's end), campaign_end."""
    rows = [{"kind": "campaign_start", "week": 1, "colones": start, "roster": 4}]
    for k, bank in enumerate(weeks):
        party = wins[k] if k < len(wins) else [hero("a"), hero("b"), hero("c"), hero("d")]
        rows.append({"kind": "mission_end", "week": k + 1, "result": "objective", "party": party})
        rows.append({"kind": "week", "week": k + 2, "colones": bank})
    if end:
        rows.append({"kind": "campaign_end", "week": len(weeks) + 1})
    return rows


class TargetsTest(unittest.TestCase):
    def test_doc_06_lists_the_same_bands(self):
        text = (ROOT / "docs" / "06-production-roadmap.md").read_text(encoding="utf-8")
        rows = {m.group(1): m.group(2).strip() for m in re.finditer(r"^\s*\| `(\w+)` \|[^|]*\|([^|]*)\|", text, re.M)}
        for t in tr.TARGETS:
            self.assertIn(t["id"], rows, f"doc 06 §4 has no row for {t['id']}")
            self.assertEqual(rows[t["id"]], tr.band_text(t), f"band of {t['id']}")
        self.assertEqual(set(rows), {t["id"] for t in tr.TARGETS})

    def test_split_campaigns(self):
        rows = campaign([5000, 5500], []) + campaign([4000], [])
        self.assertEqual(len(tr.split_campaigns(rows)), 2)
        # An old log without campaign_start: the week going down starts a new campaign.
        old = [{"kind": "week", "week": 2}, {"kind": "week", "week": 3}, {"kind": "session", "week": 1}]
        self.assertEqual(len(tr.split_campaigns(old)), 2)
        # P9-80: two save slots played in turns are two campaigns; lines without a slot are slot 1's.
        turns = [{"kind": "week", "week": 9}, {"kind": "campaign_start", "week": 1, "slot": 2}, {"kind": "week", "week": 10, "slot": 1},
                 {"kind": "week", "week": 2, "slot": 2}, {"kind": "week", "week": 11, "slot": 1}]
        self.assertEqual([[r["week"] for r in c] for c in tr.split_campaigns(turns)], [[9, 10, 11], [1, 2]])
        # soak_session lines belong to no campaign.
        self.assertEqual(len(tr.split_campaigns(rows + [{"kind": "soak_session", "week": 9, "result": "ok"}])), 2)

    def test_values(self):
        diverse = [[hero(c) for c in "abcd"], [hero(c) for c in "efgh"], [hero(c, c == "i") for c in "ijkl"]]
        rows = campaign([6000, 7000, 8000], diverse) + campaign([5000, 300], [])
        rows.append({"kind": "campaign_start", "week": 1, "colones": 5000, "roster": 4})  # quit in week 1
        rows += [{"kind": "session", "week": 1}] * 49 + [{"kind": "crash_detected", "week": 1}]
        res = tr.compute_targets(rows)
        self.assertAlmostEqual(res["week2"]["value"], 2 / 3)
        self.assertAlmostEqual(res["broke"]["value"], 1 / 2)
        # Slopes: +1000 ₡/week and (5000, 5000, 300) → -2350; the median of two is their mean.
        self.assertAlmostEqual(res["bank_slope"]["value"], (1000 - 2350) / 2)
        # Wins: 5 parties; a, b, c, d are in 3 of them.
        self.assertAlmostEqual(res["class_top"]["value"], 3 / 5)
        self.assertEqual(res["class_count"]["value"], 12)
        self.assertAlmostEqual(res["deaths"]["value"], 1 / 5)
        self.assertAlmostEqual(res["crash_free"]["value"], 48 / 49)

    def test_verdicts(self):
        by_id = {t["id"]: t for t in tr.TARGETS}
        self.assertEqual(tr.verdict(by_id["deaths"], 0.0), "FAIL")
        self.assertEqual(tr.verdict(by_id["deaths"], 0.15), "PASS")
        self.assertEqual(tr.verdict(by_id["crash_free"], 0.98), "PASS")
        self.assertEqual(tr.verdict(by_id["class_top"], 0.9), "FAIL")
        self.assertEqual(tr.verdict(by_id["week2"], None), "NO DATA")

    def test_empty_log_has_no_data(self):
        res = tr.compute_targets([])
        self.assertTrue(all(r["value"] is None for r in res.values()))


if __name__ == "__main__":
    unittest.main()
