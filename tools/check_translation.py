#!/usr/bin/env python3
"""Checks and fills a translation catalog, locale/<lang>.po (P9-90a).

    python3 tools/check_translation.py                     # per data file: done, untranslated, fuzzy;
                                                           # then every broken translation (exit 1)
    python3 tools/check_translation.py --list items        # the untranslated entries of data/items.json
    python3 tools/check_translation.py --todo items,skills --out /tmp/b.json [--limit 200]
                                                           # a numbered batch to translate (below)
    python3 tools/check_translation.py --merge /tmp/b.json /tmp/answers.txt
    python3 tools/check_translation.py --merge /tmp/more.json
    --lang <code>  another catalog (default en)
    --all  batch the translated ones too, shown with their current text (a review pass)
--list and --todo include the fuzzy entries, with the guess to confirm after "->" (the game
ignores fuzzy ones, so they need an answer too).

A file name is the one in the msgctxt: `items`, `regions/bosque`...; `code` is every string
of scripts/ and scenes/ (no `data:` context).

Checks (an entry left empty is never an error; the game shows the Spanish):
  - errors, also run by tools/validate_data.py: the printf placeholders in the same order
    (GDScript has no positional ones), the {balance.path} numbers, the BBCode tags, the
    line breaks at the start and the end, a "Title\\nbody" tooltip that lost its title line,
    a "%d" missing from the plural, a missing plural form;
  - warnings: a "Title — body" text that lost its dash, other line-break differences,
    outer spaces, Spanish left inside (¿ ¡), a translation identical to a long source.

Translating in batches (much cheaper than editing the .po by hand): --todo prints numbered
lines, `12 | Agua bendita`, and saves which entry each number is. Answer in a text file with
the same numbers, `12 | Holy water`: one line each, "\\n" for a line break, "singular || plural"
for the two forms of a plural. --merge puts the answers in the .po and refuses the broken ones
(the rest go in). The JSON form is {key: translation}: the key is the msgctxt alone for a data
text and the msgid for a code string (or "msgctxt\\u0004msgid"), and a plural's value is a
list. Entries are found by (msgctxt, msgid), the way extract_strings.py merges, so neither the
batches nor the .po depend on the order of messages.pot.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import extract_strings as ex  # noqa: E402

SEP = "\u0004"  # gettext's own separator between msgctxt and msgid
CODE = "code"
_BRACE = re.compile(r"\{[A-Za-z0-9_.%]+\}")
_TAG = re.compile(r"\[/?(?:b|i|u|s|color|font_size|center|img|url|code|right|hint|ul|ol|cell|table)(?:=[^\]]*)?\]")
_DASH_TITLE = re.compile(r"^[^—\n.]{1,60} — \S")
_TITLE_LINE = re.compile(r"^[^\n]{1,70}\n[^\n]")
## Rules for code, not text for the player (their own shape is checked in RULES).
RULES = {"i18n:articles", "i18n:contractions", "i18n:percent"}


def file_of(ctx: str) -> str:
    return ctx.split(":")[1] if ctx.startswith("data:") else CODE


def key_of(e: dict) -> str:
    return e["ctx"] if e["ctx"].startswith("data:") else (e["ctx"] + SEP if e["ctx"] else "") + e["msgid"]


def _printf(s: str) -> list[str]:
    return ex._FORMAT.findall(s)


def _edges(s: str) -> tuple[int, int]:
    return len(s) - len(s.lstrip("\n")), len(s) - len(s.rstrip("\n"))


def problems(e: dict, strs: list[str]) -> tuple[list[str], list[str]]:
    """(errors, warnings) of one translated entry."""
    errs, warns = [], []
    if e["ctx"] in RULES:
        for part in strs[0].split("|"):
            if e["ctx"] == "i18n:contractions" and part and part.count("=") != 1:
                errs.append("each contraction is from=to")
        return errs, warns
    forms = [(e["msgid"], strs[0])]
    if e["plural"] is not None:
        if len(strs) < 2 or not all(strs):
            return ["a plural needs its two forms"], warns
        forms.append((e["plural"], strs[1]))
    for src, dst in forms:
        a, b = _printf(src), _printf(dst)
        if a != b:
            errs.append(f"placeholders {b or 'none'}, the source has {a or 'none'} (same order)")
        if sorted(_BRACE.findall(src)) != sorted(_BRACE.findall(dst)):
            errs.append(f"{{numbers}} {sorted(_BRACE.findall(dst))}, the source has {sorted(_BRACE.findall(src))}")
        if sorted(_TAG.findall(src)) != sorted(_TAG.findall(dst)):
            errs.append(f"BBCode {_TAG.findall(dst)}, the source has {_TAG.findall(src)}")
        if _edges(src) != _edges(dst):
            errs.append("line breaks at the start or the end differ")
        elif _TITLE_LINE.match(src.strip("\n")) and not _TITLE_LINE.match(dst.strip("\n")):
            errs.append('"Title\\nbody" lost its title line')
        elif src.count("\n") != dst.count("\n"):
            warns.append(f"{dst.count(chr(10))} line breaks, the source has {src.count(chr(10))}")
        if _DASH_TITLE.match(src) and not _DASH_TITLE.match(dst):
            warns.append('"Title — body" lost its dash')
        if (src[:1] == " ") != (dst[:1] == " ") or (src[-1:] == " ") != (dst[-1:] == " "):
            errs.append("a space at the start or the end differs (the code joins these)")
        if re.search(r"[¿¡]", dst):
            warns.append("Spanish punctuation (¿ ¡)")
        if src == dst and len(src) > 40:
            warns.append("same as the Spanish")
    return errs, warns


def catalog_path(lang: str) -> Path:
    return ex.LOCALE / f"{lang}.po"


def translated(e: dict) -> bool:
    return any(e["msgstr"]) and not e["fuzzy"]


def check(errors: list, warnings: list) -> None:
    """For tools/validate_data.py: broken translations are errors, unfinished ones only a count."""
    for po in sorted(ex.LOCALE.glob("*.po")):
        if po == ex.PO_SOURCE:
            continue
        entries = ex.read_po(po)
        done = 0
        for e in entries:
            if translated(e):
                done += 1
                for p in problems(e, e["msgstr"])[0]:
                    errors.append(f"locale/{po.name}: {key_of(e)[:90]!r}: {p}")
        if done < len(entries):
            warnings.append(f"locale/{po.name}: {len(entries) - done} of {len(entries)} texts untranslated or "
                            "fuzzy (python3 tools/check_translation.py)")


def esc(s: str) -> str:
    return s.replace("\\", "\\\\").replace("\n", "\\n").replace("\t", "\\t")


def unesc(s: str) -> str:
    return re.sub(r"\\(.)", lambda m: {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), s)


def write_po(path: Path, entries: list[dict], updates: dict) -> None:
    """Rewrites only the changed entries of the .po, so the diff is the translation alone."""
    blocks = path.read_text(encoding="utf-8").split("\n\n")
    todo = dict(updates)
    for i, block in enumerate(blocks):
        tmp = _parse_block(block)
        if tmp is None or (tmp["ctx"], tmp["msgid"]) not in todo:
            continue
        strs = todo.pop((tmp["ctx"], tmp["msgid"]))
        lines = block.split("\n")
        cut = next(k for k, l in enumerate(lines) if l.startswith("msgstr"))
        head = []
        for l in lines[:cut]:
            if l.startswith("#,"):
                flags = [f.strip() for f in l[2:].split(",") if f.strip() != "fuzzy"]
                if not flags:
                    continue
                l = "#, " + ", ".join(flags)
            head.append(l)
        if tmp["plural"] is not None:
            head += [f"msgstr[{k}] " + ex.po_quote(s) for k, s in enumerate(strs)]
        else:
            head.append("msgstr " + ex.po_quote(strs[0]))
        blocks[i] = "\n".join(head)
    path.write_text("\n\n".join(blocks).rstrip("\n") + "\n\n", encoding="utf-8")


def _parse_block(block: str) -> dict | None:
    out: dict = {"ctx": "", "msgid": "", "plural": None}
    names = {"msgctxt": "ctx", "msgid": "msgid", "msgid_plural": "plural"}
    parts: dict[str, list[str]] = {}
    field = None
    for l in block.split("\n"):
        m = re.match(r'(msgctxt|msgid_plural|msgid|msgstr\S*)\s+(".*")$', l)
        if m:
            field = m.group(1)
            parts[field] = [m.group(2)]
        elif l.startswith('"') and field:
            parts[field].append(l)
    for k, v in parts.items():
        if k in names:
            out[names[k]] = ex._unquote(v)
    return out if out["msgid"] else None


def cmd_report(lang: str) -> int:
    entries = ex.read_po(catalog_path(lang))
    rows: dict[str, list[int]] = {}
    broken = 0
    for e in entries:
        r = rows.setdefault(file_of(e["ctx"]), [0, 0, 0])
        r[0 if translated(e) else 2 if e["fuzzy"] else 1] += 1
    print(f"{'file':<26}{'done':>6}{'empty':>7}{'fuzzy':>7}")
    for f, (d, m, z) in rows.items():
        print(f"{f:<26}{d:>6}{m:>7}{z:>7}")
    print(f"{'total':<26}" + "".join(f"{sum(r[k] for r in rows.values()):>{w}}" for k, w in ((0, 6), (1, 7), (2, 7))))
    for e in entries:
        if not translated(e):
            continue
        errs, warns = problems(e, e["msgstr"])
        broken += len(errs)
        for kind, ps in (("ERROR", errs), ("warn", warns)):
            for p in ps:
                print(f"{kind}: {key_of(e)[:100]!r}: {p}")
    print(f"{broken} broken")
    return 1 if broken else 0


def _pick(entries: list[dict], files: str, every: bool = False) -> list[dict]:
    want = {f.strip() for f in files.split(",")}
    return [e for e in entries if file_of(e["ctx"]) in want
            and (every or not translated(e))]


def _source(e: dict) -> str:
    return esc(e["msgid"]) + (" || " + esc(e["plural"]) if e["plural"] is not None else "")


def cmd_list(lang: str, files: str) -> int:
    for e in _pick(ex.read_po(catalog_path(lang)), files):
        print(f"{e['ctx'] or CODE} | {_source(e)}")
    return 0


def cmd_todo(lang: str, files: str, every: bool, out: str, limit: int) -> int:
    picked = _pick(ex.read_po(catalog_path(lang)), files, every)[:limit or None]
    batch = {str(n): [e["ctx"], e["msgid"]] for n, e in enumerate(picked, 1)}
    Path(out).write_text(json.dumps({"lang": lang, "batch": batch}, ensure_ascii=False, indent=0), encoding="utf-8")
    prev = ""
    for n, e in enumerate(picked, 1):
        group = e["ctx"].rsplit(":", 1)[0]
        if group != prev:  # the ids say what the text belongs to
            print(f"# {group}")
            prev = group
        field = e["ctx"].rsplit(":", 1)[-1] if e["ctx"].startswith("data:") else ""
        now = "  ->  " + " || ".join(esc(s) for s in e["msgstr"]) if any(e["msgstr"]) else ""
        print(f"{n} | {_source(e)}{now}" + (f"   ({field})" if field not in ("", "name", "description") else ""))
    return 0


def cmd_merge(lang: str, files: list[str]) -> int:
    first = json.loads(Path(files[0]).read_text(encoding="utf-8"))
    answers: dict = {}  # (ctx, msgid) or key -> translation
    if isinstance(first.get("batch"), dict):
        lang = first.get("lang", lang)
        for f in files[1:]:
            for no, line in enumerate(Path(f).read_text(encoding="utf-8").splitlines(), 1):
                if not line.strip() or line.startswith("# "):
                    continue
                m = re.match(r"(\d+) \| ?(.*)$", line)
                if not m or m.group(1) not in first["batch"]:
                    print(f"{f}:{no}: not '<number> | <text>': {line[:60]!r}")
                    continue
                answers[tuple(first["batch"][m.group(1)])] = [unesc(p) for p in m.group(2).split(" || ")]
    else:
        for f in files:
            answers.update(json.loads(Path(f).read_text(encoding="utf-8")))
    path = catalog_path(lang)
    entries = ex.read_po(path)
    by_key = {}
    for e in entries:
        for k in (key_of(e), e["ctx"] + SEP + e["msgid"], (e["ctx"], e["msgid"])):
            by_key[k] = e
    updates, bad = {}, 0
    for k, v in answers.items():
        strs = v if isinstance(v, list) else [v]
        e = by_key.get(k)
        if e is None:
            print(f"not in the catalog: {k!r}")
            bad += 1
            continue
        if not any(strs):
            continue
        errs, warns = problems(e, strs)
        if e["plural"] is None and len(strs) > 1:
            errs.append("two forms for a text with no plural")
        for p in warns:
            print(f"warn: {key_of(e)[:90]!r}: {p}")
        if errs:
            bad += 1
            print(f"REFUSED: {key_of(e)[:90]!r}: {'; '.join(errs)}")
            continue
        updates[(e["ctx"], e["msgid"])] = strs
    write_po(path, entries, updates)
    print(f"{len(updates)} translations into locale/{path.name}, {bad} refused")
    return 1 if bad else 0


def main(argv: list[str]) -> int:
    def opt(name: str, default: str = "") -> str:
        return argv[argv.index(name) + 1] if name in argv else default
    lang = opt("--lang", "en")
    if "--merge" in argv:
        files = []
        for a in argv[argv.index("--merge") + 1:]:
            if a.startswith("--"):
                break
            files.append(a)
        return cmd_merge(lang, files)
    if "--todo" in argv:
        return cmd_todo(lang, opt("--todo"), "--all" in argv, opt("--out", "batch.json"), int(opt("--limit", "0")))
    if "--list" in argv:
        return cmd_list(lang, opt("--list"))
    return cmd_report(lang)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
