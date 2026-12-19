#!/usr/bin/env python3
"""Steam capsules from the press key art, and the Windows exe icon (P8-04).

    python3 tools/press_capsules.py              # capsules into docs/press/capsules/
    python3 tools/press_capsules.py --icon       # assets/icon.png + assets/icon.ico
    python3 tools/press_capsules.py --font path/to/Font.ttf --src-dir assets/press

Capsules are cut (centre crop to the target ratio, then a Lanczos resize) from the two
Stable Diffusion pictures in tools/art_manifest.json:
  assets/press/key_art.png       (press_key_art, 768x432)      -> header, small, main, library hero
  assets/press/capsule_tall.png  (press_capsule_tall, 512x768) -> vertical / library capsule
The game title is drawn on every capsule except the library hero (Steam asks for no text
there; its logo goes on top as the separate library_logo.png). Each output gets a
.metadata.json (kind "derived") naming its source and the font, as tools/validate_data.py
requires for docs/press/.

Quality caveat: the sources are small CPU renders, so every capsule except the small one is
an upscale (the library hero is 5x). Fine for a review page; regenerate the key art bigger
(or run an upscaler) before the store goes public. doc 10 "Builds", docs/press/README.md.

Needs Pillow (`pip install pillow`; the SD venv has it). No Stable Diffusion here.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

try:
    from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance
except ImportError:  # pragma: no cover
    sys.exit("press_capsules.py needs Pillow: pip install pillow (or use the SD venv's python)")

TITLE = "Darkest Tico"
GOLD = (233, 196, 122)
INK = (12, 8, 6)

# name: (source key, size, title placement or None, Steam use)
CAPSULES = {
    "header_capsule": ("key", (920, 430), "bottom", "Store header capsule"),
    "small_capsule": ("key", (462, 174), "fill", "Small capsule (search, lists)"),
    "main_capsule": ("key", (1232, 706), "bottom_left", "Main capsule (front page)"),
    "vertical_capsule": ("tall", (600, 900), "bottom", "Library capsule (vertical)"),
    "library_hero": ("key", (3840, 1240), None, "Library hero (no text; the logo goes on top)"),
}
SOURCES = {"key": "key_art.png", "tall": "capsule_tall.png"}
# Fonts to try when --font is not given: one shipped in the repo first, then common system
# serif bolds. The owner should pick a licensed display font for the public page.
FONT_CANDIDATES = [
    *sorted(str(p) for p in (ROOT / "assets" / "fonts").glob("*.[ot]tf")),
    "/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",
    "C:/Windows/Fonts/georgiab.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
]


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()[:16]


def commit() -> str:
    try:
        return subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, capture_output=True,
                              text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def rel(p: Path) -> str:
    try:
        return str(p.resolve().relative_to(ROOT))
    except ValueError:
        return p.name  # a stand-in outside the repo: never write its full path


def pick_font(path: str | None) -> str:
    for cand in ([path] if path else FONT_CANDIDATES):
        if cand and Path(cand).exists():
            return cand
    sys.exit("No font found: pass --font path/to/Font.ttf")


def cover(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Centre crop to the target ratio, then resize (Lanczos)."""
    w, h = img.size
    tw, th = size
    if w / h > tw / th:
        cw = round(h * tw / th)
        box = ((w - cw) // 2, 0, (w - cw) // 2 + cw, h)
    else:
        ch = round(w * th / tw)
        top = max(0, min(h - ch, (h - ch) // 3))  # keep a bit more sky than ground
        box = (0, top, w, top + ch)
    out = img.crop(box).resize(size, Image.LANCZOS)
    if out.width > (box[2] - box[0]) * 1.5:
        out = out.filter(ImageFilter.UnsharpMask(radius=2, percent=60, threshold=3))
    return out


def title_layer(size: tuple[int, int], font_path: str, place: str) -> Image.Image:
    """Transparent layer with the title: gold letters, dark outline and a soft shadow."""
    w, h = size
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    target_w = {"fill": 0.9, "bottom": 0.72, "bottom_left": 0.6}[place] * w
    fs = 10
    font = ImageFont.truetype(font_path, fs)
    while True:
        nxt = ImageFont.truetype(font_path, fs + 2)
        if nxt.getbbox(TITLE)[2] > target_w or fs > h * 0.5:
            break
        fs += 2
        font = nxt
    l, t, r, b = font.getbbox(TITLE)
    tw, th = r - l, b - t
    if place == "fill":
        x, y = (w - tw) // 2, (h - th) // 2
    elif place == "bottom":
        x, y = (w - tw) // 2, h - th - round(h * 0.09)
    else:
        x, y = round(w * 0.05), h - th - round(h * 0.08)
    x -= l
    y -= t
    stroke = max(2, fs // 18)
    shadow = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).text((x + stroke, y + stroke * 2), TITLE, font=font, fill=(0, 0, 0, 200),
                                stroke_width=stroke * 2, stroke_fill=(0, 0, 0, 200))
    layer.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(max(2, fs // 10))))
    ImageDraw.Draw(layer).text((x, y), TITLE, font=font, fill=GOLD + (255,), stroke_width=stroke,
                               stroke_fill=INK + (255,))
    return layer


def darken_band(img: Image.Image, place: str) -> Image.Image:
    """A gradient behind the title so it reads on any part of the painting."""
    if place == "fill":
        return ImageEnhance.Brightness(img).enhance(0.72)
    w, h = img.size
    grad = Image.new("L", (1, h))
    for yy in range(h):
        f = max(0.0, (yy / h - 0.5) / 0.5)
        grad.putpixel((0, yy), int(170 * f))
    shade = Image.new("RGB", (w, h), (0, 0, 0))
    return Image.composite(shade, img, grad.resize((w, h)))


def write_meta(png: Path, data: dict) -> None:
    png.with_suffix(".metadata.json").write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n",
                                                 encoding="utf-8")


def capsules(src_dir: Path, out_dir: Path, font_path: str) -> int:
    missing = [src_dir / f for f in SOURCES.values() if not (src_dir / f).exists()]
    if missing:
        names = ", ".join(rel(m) for m in missing)
        print(f"press_capsules: the key art is not there yet ({names}).\n"
              "  Generate press_key_art / press_capsule_tall from tools/art_manifest.json first\n"
              "  (the owner picks the take), then run this again.", file=sys.stderr)
        return 2
    out_dir.mkdir(parents=True, exist_ok=True)
    srcs = {k: Image.open(src_dir / f).convert("RGB") for k, f in SOURCES.items()}
    for name, (key, size, place, use) in CAPSULES.items():
        src = srcs[key]
        img = cover(src, size)
        if place:
            img = darken_band(img, place).convert("RGBA")
            img.alpha_composite(title_layer(size, font_path, place))
            img = img.convert("RGB")
        out = out_dir / f"{name}.png"
        img.save(out, optimize=True)
        scale = max(size[0] / src.width, size[1] / src.height)
        write_meta(out, {
            "kind": "derived",
            "note": "Cut from the press key art by tools/press_capsules.py; not a new SD render.",
            "use": use,
            "source": rel(src_dir / SOURCES[key]),
            "source_sha256_16": sha(src_dir / SOURCES[key]),
            "size": list(size),
            "upscale": round(scale, 2),
            "title": TITLE if place else "",
            "font": Path(font_path).name if place else "",
            "tool": "tools/press_capsules.py",
            "commit": commit(),
        })
        print(f"  {rel(out)}  {size[0]}x{size[1]}  (x{scale:.2f} from {SOURCES[key]})")
    # Library logo: the title alone on transparency, laid over the library hero by Steam.
    logo = title_layer((1280, 720), font_path, "fill")
    bbox = logo.getbbox()
    if bbox:
        pad = 24
        logo = logo.crop((max(0, bbox[0] - pad), max(0, bbox[1] - pad), min(1280, bbox[2] + pad),
                          min(720, bbox[3] + pad)))
    out = out_dir / "library_logo.png"
    logo.save(out, optimize=True)
    write_meta(out, {"kind": "derived", "note": "The title drawn on transparency by tools/press_capsules.py.",
                     "use": "Library logo (over the library hero)", "source": "", "size": list(logo.size),
                     "title": TITLE, "font": Path(font_path).name, "tool": "tools/press_capsules.py",
                     "commit": commit()})
    print(f"  {rel(out)}  {logo.width}x{logo.height}")
    return 0


def icon(src: Path, box: tuple[int, int, int, int]) -> int:
    """assets/icon.png (256, Godot's config/icon) and assets/icon.ico (16-256, the exe)."""
    if not src.exists():
        print(f"press_capsules: icon source missing: {rel(src)}", file=sys.stderr)
        return 2
    img = Image.open(src).convert("RGB").crop(box).resize((256, 256), Image.LANCZOS)
    img = ImageEnhance.Contrast(ImageEnhance.Brightness(img).enhance(1.25)).enhance(1.2)
    # Rounded dark frame so the head reads at 16 px on light and dark taskbars.
    mask = Image.new("L", (256, 256), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 255, 255), radius=40, fill=255)
    out = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    ImageDraw.Draw(out).rounded_rectangle((2, 2, 253, 253), radius=38, outline=GOLD + (255,), width=6)
    png = ROOT / "assets" / "icon.png"
    ico = ROOT / "assets" / "icon.ico"
    out.save(png, optimize=True)
    out.save(ico, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    meta = {"kind": "derived", "note": "Cropped from an existing SD portrait by tools/press_capsules.py --icon; "
            "not a new SD render.", "source": rel(src), "source_sha256_16": sha(src), "crop": list(box),
            "tool": "tools/press_capsules.py --icon", "commit": commit()}
    # One sidecar for both files (icon.png and icon.ico share the stem).
    write_meta(png, {**meta, "use": "icon.png: Godot application/config/icon (window, taskbar); "
                     "icon.ico: Windows exe icon (export_presets.cfg application/icon)",
                     "files": {"icon.png": [256, 256], "icon.ico": [16, 24, 32, 48, 64, 128, 256]}})
    print(f"  {rel(png)}\n  {rel(ico)}")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--src-dir", default=str(ROOT / "assets" / "press"))
    ap.add_argument("--out", default=str(ROOT / "docs" / "press" / "capsules"))
    ap.add_argument("--font", default=None)
    ap.add_argument("--icon", action="store_true", help="make assets/icon.png and assets/icon.ico instead")
    ap.add_argument("--icon-src", default=str(ROOT / "assets" / "enemies" / "cadejo_negro.png"))
    ap.add_argument("--icon-box", default="136,28,376,268", help="crop box x0,y0,x1,y1 in the icon source")
    a = ap.parse_args()
    if a.icon:
        return icon(Path(a.icon_src), tuple(int(v) for v in a.icon_box.split(",")))
    return capsules(Path(a.src_dir), Path(a.out), pick_font(a.font))


if __name__ == "__main__":
    sys.exit(main())
