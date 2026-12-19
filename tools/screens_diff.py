#!/usr/bin/env python3
"""Compare two screenshot sets from tools/screens.gd (P7-08) and list the screens that changed.

    python3 tools/screens_diff.py BASELINE_DIR NEW_DIR [--threshold 0.5] [--tolerance 24]
                                  [--loose fight,map] [--loose-threshold 2]
                                  [--diff-dir DIR] [--report PATH]

For every <name>.png in either folder it measures the share of pixels whose colour moved by
more than --tolerance (0-255, the largest of the R/G/B differences; small values absorb
font anti-aliasing and animation jitter) and calls the screen "changed" when that share is
over --threshold percent. Screens with fighters on the stage breathe (idle animations), so
the ones named in --loose (default: fight, fight_enemy, battle_card, map, alforja) use
--loose-threshold instead (default 2%; two runs of the same build differ by up to ~1%
there). Screens only in one folder are "new" / "gone"; a size change is
"changed". With --diff-dir it writes <name>.png per changed screen: the new picture dimmed,
changed pixels in magenta, for a quick look. --report writes the table as Markdown.

Exit code: 0 nothing changed beyond the threshold, 1 something did (so a release script can
stop and ask a human to look), 2 bad arguments. Needs Pillow (pip install pillow); numpy is
used when present.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image, ImageChops
except ImportError:  # pragma: no cover
    print("screens_diff: needs Pillow (pip install pillow)", file=sys.stderr)
    sys.exit(2)

try:
    import numpy as np
except ImportError:  # pragma: no cover
    np = None


def changed_mask(a: Image.Image, b: Image.Image, tolerance: int) -> Image.Image:
    """Mode "L" mask: 255 where any channel moved by more than `tolerance`."""
    diff = ImageChops.difference(a.convert("RGB"), b.convert("RGB"))
    r, g, bl = diff.split()
    biggest = ImageChops.lighter(ImageChops.lighter(r, g), bl)
    return biggest.point(lambda v: 255 if v > tolerance else 0)


def changed_share(mask: Image.Image) -> float:
    if np is not None:
        arr = np.asarray(mask)
        return float((arr > 0).mean()) * 100.0
    hist = mask.histogram()
    total = mask.width * mask.height
    return 100.0 * hist[255] / total if total else 0.0


def diff_picture(new: Image.Image, mask: Image.Image) -> Image.Image:
    dim = Image.blend(new.convert("RGB"), Image.new("RGB", new.size, (0, 0, 0)), 0.6)
    magenta = Image.new("RGB", new.size, (255, 0, 255))
    return Image.composite(magenta, dim, mask)


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("baseline", type=Path)
    ap.add_argument("new", type=Path)
    ap.add_argument("--threshold", type=float, default=0.5, help="percent of pixels that may change (default 0.5)")
    ap.add_argument("--tolerance", type=int, default=24, help="per-channel colour change ignored (default 24)")
    ap.add_argument("--loose", default="fight,fight_enemy,battle_card,map,alforja",
                    help="comma-separated screens with idle animations (default: %(default)s)")
    ap.add_argument("--loose-threshold", type=float, default=2.0, help="their threshold in percent (default 2)")
    ap.add_argument("--diff-dir", type=Path, default=None)
    ap.add_argument("--report", type=Path, default=None)
    args = ap.parse_args(argv)
    for d in (args.baseline, args.new):
        if not d.is_dir():
            print(f"screens_diff: {d} is not a folder", file=sys.stderr)
            return 2
    names = sorted({p.stem for p in args.baseline.glob("*.png")} | {p.stem for p in args.new.glob("*.png")})
    if not names:
        print("screens_diff: no .png files in either folder", file=sys.stderr)
        return 2
    if args.diff_dir:
        args.diff_dir.mkdir(parents=True, exist_ok=True)
    loose = {n.strip() for n in args.loose.split(",") if n.strip()}
    rows = []  # (name, status, share)
    for name in names:
        a_path, b_path = args.baseline / f"{name}.png", args.new / f"{name}.png"
        if not a_path.exists():
            rows.append((name, "new", 100.0))
            continue
        if not b_path.exists():
            rows.append((name, "gone", 100.0))
            continue
        a, b = Image.open(a_path), Image.open(b_path)
        if a.size != b.size:
            rows.append((name, f"changed (size {a.size[0]}x{a.size[1]} → {b.size[0]}x{b.size[1]})", 100.0))
            continue
        mask = changed_mask(a, b, args.tolerance)
        share = changed_share(mask)
        limit = args.loose_threshold if name in loose else args.threshold
        status = "changed" if share > limit else "same"
        rows.append((name, status, share))
        if status == "changed" and args.diff_dir:
            diff_picture(b, mask).save(args.diff_dir / f"{name}.png")
    flagged = [r for r in rows if r[1] != "same"]
    width = max(len(r[0]) for r in rows)
    print(f"screens_diff: {len(rows)} screens, {len(flagged)} changed beyond {args.threshold}% "
          f"(tolerance {args.tolerance})")
    for name, status, share in rows:
        mark = "  " if status == "same" else "* "
        print(f"{mark}{name.ljust(width)}  {share:6.2f}%  {status}{'  (loose)' if name in loose else ''}")
    if args.report:
        lines = ["# Screenshot diff", "", f"`{args.baseline}` → `{args.new}`: {len(flagged)} of {len(rows)} screens "
                 f"changed beyond {args.threshold}% of pixels (tolerance {args.tolerance}).", "",
                 "| Screen | Pixels changed | Status |", "|---|---|---|"]
        lines += [f"| `{n}` | {s:.2f}% | {st} |" for n, st, s in rows]
        args.report.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return 1 if flagged else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
