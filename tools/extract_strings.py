#!/usr/bin/env python3
"""Localization catalog and lint for in-game text (P7-05a).

Spanish (es_CR) is the source language and the key, gettext style: code shows text with
`tr("Texto %d") % [n]` (nodes and other instance code) or `I18n.t("Texto")` (static functions
and scripts/domain/, see scripts/domain/i18n.gd). This tool collects those strings.

    python3 tools/extract_strings.py            # writes locale/messages.pot and locale/es_CR.po
    python3 tools/extract_strings.py --check    # lint only: untranslated UI literals, stale .pot
    python3 tools/extract_strings.py --audit    # every text-like literal outside tr()/I18n.t()

Sources:
  - .gd files under scripts/: the first argument of tr(), atr(), I18n.t() when it is a string
    literal, and every text-like literal on a statement marked `# i18n` (consts, which can't
    call tr(); the code translates them where it shows them).
  - .tscn files under scenes/: text, tooltip_text, title, placeholder_text, ok_button_text,
    cancel_button_text and dialog_text (Godot translates those by itself at runtime).

The lint (also run by tools/validate_data.py) fails on a text-like string literal handed
straight to a UI sink (`.text =`, `tooltip_text =`, `add_item(`, `title_label(`, `chip(`, ...)
outside tr()/I18n.t(). Exceptions: a `# notr` comment on the line (debug/DEV text),
`# notr-file` anywhere in a console-only script, or an
entry in tools/i18n_allowlist.txt ("path: literal").
"""
from __future__ import annotations

import re
import sys
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gd_lex import tokenize  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
LOCALE = ROOT / "locale"
POT = LOCALE / "messages.pot"
PO_SOURCE = LOCALE / "es_CR.po"
ALLOWLIST = ROOT / "tools" / "i18n_allowlist.txt"

TR_CALLS = {"tr", "atr", "t"}  # `t` only as I18n.t (checked below)
TSCN_PROPS = ("text", "tooltip_text", "title", "placeholder_text", "ok_button_text",
              "cancel_button_text", "dialog_text")
# Property assignments and calls whose string argument is shown to the player.
SINK_PROPS = {"text", "tooltip_text", "title", "placeholder_text", "ok_button_text",
              "cancel_button_text", "dialog_text", "tooltip_note"}
SINK_CALLS = {"add_item", "add_button", "add_cancel_button", "set_item_text", "set_item_tooltip",
              "title_label", "bullet_list", "chip", "section", "label", "_label", "text_card",
              "append_text", "add_text", "set_tab_title", "float_text", "_log", "_log_line",
              "_narrate", "_say", "_banner", "_money_row", "_open_event", "_event_button",
              "_resolve_event", "_card_dialog", "card_dialog", "_tone_label", "_bar_button",
              "_check", "_choice", "_end_expedition", "_dialog", "build"}
I18N_MARK = "# i18n"
NOTR_MARK = "# notr"
## A whole script whose text never reaches the player (console-only checks).
NOTR_FILE = "# notr-file"

_LETTERS = re.compile(r"[A-Za-zÁÉÍÓÚÜáéíóúüñÑ]{2,}")
_MARKUP = re.compile(r"\[/?[a-z_]+(=[^\]]*)?\]|#[0-9a-fA-F]{3,8}\b|%[-+0-9.]*[sdfx%]")
_ID = re.compile(r"[a-z0-9_./:\-]+")
_CAMEL = re.compile(r"[A-Z][A-Za-z0-9]*[a-z][A-Z][A-Za-z0-9]*")


def textlike(v: str) -> bool:
    """Whether a literal reads as player text (not an id, path, node name or bare markup)."""
    if len(v) <= 1 or v.startswith(("res://", "user://", "uid://", "http")):
        return False
    if _ID.fullmatch(re.sub(r"%[-+0-9.]*[sdfx]", "", v)):
        return False
    if _CAMEL.fullmatch(v):
        return False
    bare = _MARKUP.sub("", v)
    if not _LETTERS.search(bare):
        return False
    # A single plain word with no accent and no space is usually an id or node name.
    if re.fullmatch(r"[A-Za-z_]+", v) and v.islower():
        return False
    return True


def _rel(p: Path) -> str:
    return p.relative_to(ROOT).as_posix()


def _code_tokens(src: str):
    """Tokens without comments, and without newlines inside brackets."""
    toks = []
    depth = 0
    for t in tokenize(src):
        if t.kind == "comment":
            continue
        if t.kind == "op" and t.text in "([{":
            depth += 1
        elif t.kind == "op" and t.text in ")]}":
            depth = max(0, depth - 1)
        if t.kind == "nl" and depth > 0:
            continue
        toks.append(t)
    return toks


def _call_name(toks, open_idx: int) -> str:
    """Name of the call whose '(' is at open_idx ('' if none); I18n.t reads as 't'."""
    if open_idx <= 0 or toks[open_idx].text != "(" or toks[open_idx - 1].kind != "id":
        return ""
    name = toks[open_idx - 1].text
    if name == "t" and not (open_idx >= 3 and toks[open_idx - 2].text == "." and toks[open_idx - 3].text == "I18n"):
        return ""
    return name


def _stack_at(toks):
    """For each token index, the list of open-bracket indices enclosing it."""
    stacks = []
    st: list[int] = []
    for i, t in enumerate(toks):
        if t.kind == "op" and t.text in ")]}":
            if st:
                st.pop()
        stacks.append(list(st))
        if t.kind == "op" and t.text in "([{":
            st.append(i)
        if t.kind == "nl":
            st = []
    return stacks


def _marked_lines(src: str, mark: str) -> set[int]:
    """Lines of every statement that carries `mark` in a comment (a multi-line const too)."""
    all_toks = tokenize(src)
    code = _code_tokens(src)
    spans = []  # (first offset, end offset, first line, last line) per statement
    first = None
    for t in code:
        if t.kind == "nl":
            if first is not None:
                spans.append((first.start, t.start, first.line, t.line))
            first = None
        elif first is None:
            first = t
    if first is not None:
        spans.append((first.start, len(src), first.line, src.count("\n") + 1))
    out: set[int] = set()
    for c in all_toks:
        if c.kind != "comment" or not re.match(re.escape(mark) + r"\b", c.text):
            continue
        for a, b, la, lb in spans:
            if a <= c.start <= b:
                out.update(range(la, lb + 1))
                break
    return out


def scan_gd(path: Path):
    """(entries, problems, audit) for one script.

    entries: (msgid, line); problems: (line, literal) for the lint; audit: every text-like
    literal outside tr()/I18n.t() and not marked."""
    src = path.read_text(encoding="utf-8")
    toks = _code_tokens(src)
    stacks = _stack_at(toks)
    marked = _marked_lines(src, I18N_MARK)
    src_lines = src.split("\n")
    entries, problems, audit = [], [], []
    for i, t in enumerate(toks):
        if t.kind != "str" or t.prefix:
            continue
        enclosing = stacks[i]
        names = [_call_name(toks, j) for j in enclosing]
        direct = enclosing and names[-1] in TR_CALLS and toks[enclosing[-1] + 1] is t
        if direct:
            entries.append((t.value, t.line))
            continue
        if t.line in marked:
            # a const of labels: every value (not the dict keys, which are ids)
            nxt = toks[i + 1].text if i + 1 < len(toks) else ""
            if nxt != ":" and _LETTERS.search(t.value) and not t.value.startswith(("res://", "user://")):
                entries.append((t.value, t.line))
            continue
        if not textlike(t.value):
            continue
        if any(n in TR_CALLS for n in names):
            continue  # e.g. tr("a" if x else "b") — not ideal, but translated
        line_text = src_lines[t.line - 1]
        if NOTR_MARK in line_text:
            continue
        audit.append((t.line, t.value))
        if NOTR_FILE in src:
            continue
        # lint: is it handed straight to a sink?
        if enclosing and names[-1] in SINK_CALLS:
            problems.append((t.line, t.value))
            continue
        if not enclosing:
            # statement start: `<x>.text = "..."` or `text = "..."`
            k = i
            while k > 0 and toks[k - 1].kind != "nl":
                k -= 1
            j = k
            while j < i and toks[j].text not in ("=", "+=", ":="):
                j += 1
            if j < i and j > 0 and toks[j - 1].kind == "id" and toks[j - 1].text in SINK_PROPS:
                problems.append((t.line, t.value))
    return entries, problems, audit


_TSCN_RE = re.compile(r'^(%s) = "((?:[^"\\]|\\.)*)"' % "|".join(TSCN_PROPS), re.M | re.S)


def scan_tscn(path: Path):
    src = path.read_text(encoding="utf-8")
    out = []
    for m in _TSCN_RE.finditer(src):
        raw = m.group(2)
        val = raw.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")
        if textlike(val):
            out.append((val, src.count("\n", 0, m.start()) + 1))
    return out


def collect():
    """{msgid: [refs]}, lint problems [(path, line, literal)], audit list."""
    catalog: dict[str, list[str]] = {}
    problems, audit = [], []
    allow = load_allowlist()
    for gd in sorted((ROOT / "scripts").rglob("*.gd")):
        rel = _rel(gd)
        entries, probs, aud = scan_gd(gd)
        for msgid, line in entries:
            if msgid:
                catalog.setdefault(msgid, []).append(f"{rel}:{line}")
        for line, lit in probs:
            if (rel, lit) not in allow:
                problems.append((rel, line, lit))
        audit += [(rel, line, lit) for line, lit in aud]
    for sc in sorted((ROOT / "scenes").rglob("*.tscn")):
        rel = _rel(sc)
        for msgid, line in scan_tscn(sc):
            catalog.setdefault(msgid, []).append(f"{rel}:{line}")
    return catalog, problems, audit


def load_allowlist() -> set:
    out = set()
    if not ALLOWLIST.exists():
        return out
    for line in ALLOWLIST.read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.lstrip().startswith("#") or ": " not in line:
            continue
        path, lit = line.split(": ", 1)
        out.add((path.strip(), lit.encode().decode("unicode_escape").encode("latin-1").decode("utf-8")))
    return out


def po_quote(s: str) -> str:
    s = s.replace("\\", "\\\\").replace('"', '\\"').replace("\t", "\\t")
    if "\n" not in s:
        return '"' + s + '"'
    parts = s.split("\n")
    lines = ['""']
    for k, p in enumerate(parts):
        lines.append('"' + p + ("\\n" if k < len(parts) - 1 else "") + '"')
    if lines[-1] == '""':
        lines.pop()
    return "\n".join(lines)


def _header(lang: str) -> str:
    return "\n".join([
        'msgid ""',
        'msgstr ""',
        '"Project-Id-Version: Darkest Tico\\n"',
        '"MIME-Version: 1.0\\n"',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"Content-Transfer-Encoding: 8-bit\\n"',
        f'"Language: {lang}\\n"' if lang else '"Language: \\n"',
        '"X-Generator: tools/extract_strings.py\\n"',
        "",
    ])


def render(catalog: dict, lang: str) -> str:
    """The .pot (lang "") or the identity source catalog (msgstr empty = the msgid)."""
    out = ["# Darkest Tico — in-game text. Source language: Spanish (Costa Rica).",
           "# Generated by tools/extract_strings.py; do not edit by hand.", _header(lang)]
    for msgid in sorted(catalog, key=lambda s: (s.lower(), s)):
        refs = catalog[msgid]
        for k in range(0, len(refs), 4):
            out.append("#: " + " ".join(refs[k:k + 4]))
        if "%" in msgid.replace("%%", "") or "%%" in msgid:
            out.append("#, c-format")
        out.append("msgid " + po_quote(msgid))
        out.append('msgstr ""')
        out.append("")
    return "\n".join(out)


def msgids_in(path: Path) -> set:
    """msgids of an existing .pot/.po (for the stale check)."""
    if not path.exists():
        return set()
    ids = set()
    cur = None
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("msgid "):
            cur = [line[6:]]
        elif cur is not None and line.startswith('"'):
            cur.append(line)
        elif cur is not None:
            raw = "".join(c.strip()[1:-1] for c in cur)
            ids.add(raw.replace('\\"', '"').replace("\\n", "\n").replace("\\t", "\t").replace("\\\\", "\\"))
            cur = None
    ids.discard("")
    return ids


def check(errors: list, warnings: list) -> None:
    """The lint, for tools/validate_data.py."""
    catalog, problems, _ = collect()
    for path, line, lit in problems:
        errors.append(f"{path}:{line}: UI text not translated, wrap it in tr()/I18n.t() "
                      f"(or '# notr' for debug text): {lit[:60]!r}")
    have = msgids_in(POT)
    missing = [m for m in catalog if m not in have]
    if missing:
        warnings.append(f"locale/messages.pot is stale ({len(missing)} new strings, e.g. {missing[0][:40]!r}): "
                        "run python3 tools/extract_strings.py")


def main(argv: list[str]) -> int:
    catalog, problems, audit = collect()
    if "--audit" in argv:
        for path, line, lit in audit:
            print(f"{path}:{line}: {lit[:100]!r}")
        print(f"{len(audit)} literals outside tr()")
        return 0
    if "--check" in argv:
        errs, warns = [], []
        check(errs, warns)
        for w in warns:
            print("WARN", w)
        for e in errs:
            print("ERROR", e)
        print(f"{len(catalog)} strings, {len(errs)} errors")
        return 1 if errs else 0
    LOCALE.mkdir(exist_ok=True)
    POT.write_text(render(catalog, "") + "\n", encoding="utf-8")
    PO_SOURCE.write_text(render(catalog, "es_CR") + "\n", encoding="utf-8")
    print(f"{len(catalog)} strings -> {_rel(POT)}, {_rel(PO_SOURCE)}")
    for path, line, lit in problems:
        print(f"lint: {path}:{line}: {lit[:80]!r}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
