#!/usr/bin/env python3
"""The notes of a GitHub release, from CHANGELOG.md (P8-09, doc 14 §2).

    python3 tools/release_notes.py                 # the version in project.godot
    python3 tools/release_notes.py --version 0.8.0-beta --out notes.md

Prints how to install the game (Spanish) and the version's section up to its "### Dev notes",
which stay in the changelog. Exits 1 when the version has no section or it has no player notes.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

INSTALL = """## Cómo jugar

**Windows 10/11 (64 bits)**
1. Descargá `DarkestTico-{v}-windows.zip` (abajo, en *Assets*).
2. Extraé **todo** el zip en una carpeta. Los dos archivos, `DarkestTico.exe` y `DarkestTico.pck`, tienen que quedar juntos.
3. Abrí `DarkestTico.exe`. Si Windows dice *"Windows protegió su PC"*, tocá **Más información** y después **Ejecutar de todas formas**: sale porque el juego no está firmado.

**Linux (x86_64):** extraé `DarkestTico-{v}-linux.tar.gz` y abrí `DarkestTico.x86_64`.

**Mac (macOS 11 o más nuevo, con chip de Apple o Intel)**
1. Descargá `DarkestTico-{v}-macos.zip` y abrilo: sale la aplicación *Darkest Tico*. Pasala a la carpeta *Aplicaciones*.
2. Abrila. La primera vez la Mac no la deja, porque el juego no está registrado con Apple: cerrá el aviso con **Listo** (no la mandés al basurero).
3. En **Ajustes del Sistema → Privacidad y seguridad**, bajá hasta el aviso de *Darkest Tico* y tocá **Abrir de todos modos** (*Open Anyway*). Solo hay que hacerlo una vez.

**¿Algo salió mal?** En el juego, *Ajustes → Reportar problema* guarda un .zip en el escritorio. Adjuntalo en la [página de reportes](https://github.com/betexcr/darkest-tico/issues/new/choose). Los reportes son públicos y el juego no manda nada solo.
"""


def project_version() -> str:
    text = (ROOT / "project.godot").read_text(encoding="utf-8")
    m = re.search(r'^config/version="(.+)"$', text, re.M)
    if not m:
        sys.exit("release_notes.py: no config/version in project.godot")
    return m.group(1)


def player_notes(changelog: str, version: str) -> str:
    """The version's section, without its heading and its dev notes."""
    m = re.search(rf"^## \[{re.escape(version)}\][^\n]*\n(.*?)(?=^## \[|\Z)", changelog, re.M | re.S)
    if not m:
        sys.exit(f"release_notes.py: CHANGELOG.md has no section [{version}]")
    notes = m.group(1).split("### Dev notes")[0].strip()
    if "### Para jugadores" not in notes:
        sys.exit(f"release_notes.py: [{version}] has no '### Para jugadores'")
    return notes


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--version", default="")
    ap.add_argument("--out", default="", help="write here instead of printing")
    args = ap.parse_args()
    version = args.version or project_version()
    changelog = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8")
    text = INSTALL.format(v=version) + "\n## Qué trae\n\n" + player_notes(changelog, version) + "\n"
    if args.out:
        Path(args.out).write_text(text, encoding="utf-8", newline="\n")
    else:
        sys.stdout.reconfigure(encoding="utf-8")
        print(text)


if __name__ == "__main__":
    main()
