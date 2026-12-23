#!/usr/bin/env python3
"""
Build assets/fonts/tico_symbols.ttf (P8-11): the symbols Godot's default font (Open Sans)
lacks, cut out of DejaVu Sans, so ₡, ✔, ⚠ and the arrows look the same on every system.

Setup:  pip install fonttools   and DejaVuSans.ttf (Debian: fonts-dejavu-core)
Usage:  python tools/build_symbol_font.py [--source /path/to/DejaVuSans.ttf]

New symbol in the game? tests/test_symbol_font.gd fails and names it: add it to SYMBOLS and
run this again. Licence: assets/fonts/LICENSE-DejaVu.txt (shipped with the game).
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "fonts" / "tico_symbols.ttf"
SYMBOLS = "₡←↑→↓↔▲▸▼▾◆◇○●★⚠✎✔✕✗✝✿"
FAMILY = "Tico Symbols"


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("--source", default="/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")
    args = ap.parse_args()
    from fontTools import subset
    from fontTools.ttLib import TTFont

    font = TTFont(args.source, recalcTimestamp=False)
    cmap = font.getBestCmap()
    missing = [c for c in SYMBOLS if ord(c) not in cmap]
    if missing:
        print(f"{args.source} has no glyph for: {' '.join(missing)}", file=sys.stderr)
        return 1
    if "FFTM" in font:  # FontForge's timestamps, nothing the game needs
        del font["FFTM"]
    options = subset.Options()
    options.layout_features = []
    options.name_IDs = ["*"]
    cutter = subset.Subsetter(options)
    cutter.populate(text=SYMBOLS)
    cutter.subset(font)
    for record in font["name"].names:
        if record.nameID in (1, 4, 16):
            record.string = FAMILY
        elif record.nameID == 6:
            record.string = FAMILY.replace(" ", "")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    font.save(OUT)
    print(f"{OUT.relative_to(ROOT)}: {len(SYMBOLS)} symbols, {OUT.stat().st_size / 1024:.0f} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
