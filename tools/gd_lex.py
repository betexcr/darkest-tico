"""Tiny GDScript lexer for the i18n tools (P7-05a).

Only what the string tools need: string literals (with their prefix and position), comments,
identifiers, numbers and punctuation. Not a parser.

    from gd_lex import tokenize
    for tok in tokenize(source):
        tok.kind   # "str", "id", "num", "op", "comment", "nl"
        tok.text   # raw source text of the token
        tok.value  # decoded string value (kind "str")
        tok.prefix # "", "&", "^", "r" (kind "str")
        tok.line   # 1-based line
        tok.start, tok.end  # offsets in the source
"""
from __future__ import annotations

import re
from dataclasses import dataclass

_ID = re.compile(r"[A-Za-z_][A-Za-z_0-9]*")
_NUM = re.compile(r"0x[0-9A-Fa-f_]+|0b[01_]+|\d[\d_]*(\.\d[\d_]*)?([eE][-+]?\d+)?|\.\d[\d_]*([eE][-+]?\d+)?")
_OPS = ["**=", "<<=", ">>=", "...", "==", "!=", "<=", ">=", "&&", "||", "+=", "-=", "*=", "/=",
        "%=", "&=", "|=", "^=", "<<", ">>", "->", ":=", "**", "::"]
_ESC = {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"', "'": "'", "0": "\0",
        "a": "\a", "b": "\b", "f": "\f", "v": "\v", "\n": ""}


@dataclass
class Tok:
    kind: str
    text: str
    start: int
    end: int
    line: int
    value: str = ""
    prefix: str = ""


def _decode(body: str, raw: bool) -> str:
    if raw:
        return body
    out = []
    i = 0
    while i < len(body):
        c = body[i]
        if c == "\\" and i + 1 < len(body):
            n = body[i + 1]
            if n == "u" and i + 5 < len(body) + 1:
                out.append(chr(int(body[i + 2:i + 6], 16)))
                i += 6
                continue
            if n == "U":
                out.append(chr(int(body[i + 2:i + 8], 16)))
                i += 8
                continue
            out.append(_ESC.get(n, n))
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def tokenize(src: str) -> list[Tok]:
    toks: list[Tok] = []
    i = 0
    line = 1
    n = len(src)
    while i < n:
        c = src[i]
        if c == "\n":
            toks.append(Tok("nl", c, i, i + 1, line))
            line += 1
            i += 1
            continue
        if c in " \t\r":
            i += 1
            continue
        if c == "\\" and i + 1 < n and src[i + 1] == "\n":  # line continuation
            i += 2
            line += 1
            continue
        if c == "#":
            j = src.find("\n", i)
            j = n if j < 0 else j
            toks.append(Tok("comment", src[i:j], i, j, line))
            i = j
            continue
        prefix = ""
        k = i
        if c in "&^r" and i + 1 < n and src[i + 1] in "\"'":
            prefix = c
            k = i + 1
        if src[k] in "\"'" if k < n else False:
            q = src[k]
            triple = src[k:k + 3] == q * 3
            delim = q * 3 if triple else q
            j = k + len(delim)
            start_line = line
            while j < n:
                if src[j] == "\\" and prefix != "r":
                    j += 2
                    continue
                if src.startswith(delim, j):
                    break
                if src[j] == "\n":
                    line += 1
                j += 1
            body = src[k + len(delim):j]
            j += len(delim)
            toks.append(Tok("str", src[i:j], i, j, start_line, _decode(body, prefix == "r"), prefix))
            i = j
            continue
        m = _ID.match(src, i)
        if m:
            toks.append(Tok("id", m.group(0), i, m.end(), line))
            i = m.end()
            continue
        m = _NUM.match(src, i)
        if m and m.group(0):
            toks.append(Tok("num", m.group(0), i, m.end(), line))
            i = m.end()
            continue
        for op in _OPS:
            if src.startswith(op, i):
                toks.append(Tok("op", op, i, i + len(op), line))
                i += len(op)
                break
        else:
            toks.append(Tok("op", c, i, i + 1, line))
            i += 1
    return toks


def escape(value: str) -> str:
    """A GDScript double-quoted literal for `value`."""
    out = value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")
    return '"' + out + '"'
