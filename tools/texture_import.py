#!/usr/bin/env python3
"""Texture import settings from data/perf_budget.json `textures` (P7-06).

The *.import files are not in git (.gitignore), so the import settings live in
data/perf_budget.json and this tool writes them into each picture's .import file:

    python3 tools/texture_import.py            # rewrite the .import files that differ
    python3 tools/texture_import.py --check    # list them; exit 1 if any differs
    python3 tools/texture_import.py --list     # every picture, its rule and its settings

Then `godot --headless --path . --import` reimports the changed pictures (Godot notices that
the .import file changed). tools/build.sh does both before every export, so a build always
carries these settings, whatever the editor on that machine had. A picture without a .import
file yet (art added since the last import) gets Godot's defaults on its first import; run the
tool and the import again after that (build.sh imports, applies, then imports again).

Each rule in `textures.rules` has a `glob` (fnmatch on the path from the project root, e.g.
"assets/sprites/*") and the settings it sets: `compress` ("lossless" | "lossy"), `quality`
(lossy quality 0-1), `mipmaps` (bool), `size_limit` (largest side in pixels, 0 = none). The
first matching rule wins; `textures.default` covers the rest. Only these keys are touched:
the uid, the paths and every other parameter stay as Godot wrote them. The source PNGs and
their .metadata.json are never changed.
"""
from __future__ import annotations

import fnmatch
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUDGET = ROOT / "data" / "perf_budget.json"
MODES = {"lossless": 0, "lossy": 1}


def load_rules() -> tuple[list, dict]:
    data = json.loads(BUDGET.read_text(encoding="utf-8"))
    tex = data.get("textures", {})
    return tex.get("rules", []), tex.get("default", {})


def wanted(rel: str, rules: list, default: dict) -> tuple[dict, str]:
    rule = default
    name = "default"
    for r in rules:
        if fnmatch.fnmatch(rel, r["glob"]):
            rule, name = r, r["glob"]
            break
    params = {
        "compress/mode": str(MODES[rule.get("compress", "lossless")]),
        "mipmaps/generate": "true" if rule.get("mipmaps", False) else "false",
        "process/size_limit": str(int(rule.get("size_limit", 0))),
    }
    if rule.get("compress", "lossless") == "lossy":
        params["compress/lossy_quality"] = repr(float(rule.get("quality", 0.85)))
    return params, name


def read_params(text: str) -> dict:
    out: dict = {}
    section = ""
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("[") and s.endswith("]"):
            section = s[1:-1]
        elif section == "params" and "=" in s:
            k, v = s.split("=", 1)
            out[k] = v
    return out


def apply(text: str, params: dict) -> str:
    lines = text.splitlines()
    section = ""
    seen: set = set()
    out = []
    for line in lines:
        s = line.strip()
        if s.startswith("[") and s.endswith("]"):
            section = s[1:-1]
        elif section == "params" and "=" in s:
            k = s.split("=", 1)[0]
            if k in params:
                line = f"{k}={params[k]}"
                seen.add(k)
        out.append(line)
    missing = [k for k in params if k not in seen]
    if missing:
        # Add what the file lacks at the end of [params].
        idx = len(out)
        in_params = False
        for i, line in enumerate(out):
            s = line.strip()
            if s == "[params]":
                in_params = True
                idx = len(out)
            elif in_params and s.startswith("["):
                idx = i
                break
        while idx > 0 and out[idx - 1].strip() == "":
            idx -= 1
        out[idx:idx] = [f"{k}={params[k]}" for k in missing]
    return "\n".join(out) + "\n"


def differs(have: dict, want: dict) -> list:
    bad = []
    for k, v in want.items():
        h = have.get(k)
        if k == "compress/lossy_quality" and h is not None:
            try:
                if abs(float(h) - float(v)) < 1e-6:
                    continue
            except ValueError:
                pass
        if h != v:
            bad.append(f"{k}={h} (want {v})")
    return bad


def main(argv: list) -> int:
    check = "--check" in argv
    listing = "--list" in argv
    rules, default = load_rules()
    changed = 0
    missing = 0
    total = 0
    for png in sorted((ROOT / "assets").rglob("*.png")):
        rel = png.relative_to(ROOT).as_posix()
        total += 1
        imp = png.with_name(png.name + ".import")
        params, rule = wanted(rel, rules, default)
        if not imp.exists():
            missing += 1
            if listing or check:
                print(f"  no import yet  {rel}")
            continue
        text = imp.read_text(encoding="utf-8")
        have = read_params(text)
        if 'importer="texture"' not in text:
            continue
        bad = differs(have, params)
        if listing:
            print(f"  {rel}  [{rule}]  {'ok' if not bad else ', '.join(bad)}")
        if not bad:
            continue
        changed += 1
        if check:
            if not listing:
                print(f"  differs  {rel}: {', '.join(bad)}")
        else:
            imp.write_text(apply(text, params), encoding="utf-8")
    verb = "differ" if check else "rewritten"
    print(f"texture_import: {total} pictures, {changed} .import files {verb}, {missing} not imported yet")
    return 1 if check and changed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
