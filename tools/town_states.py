#!/usr/bin/env python3
"""
The three states of every town building (P9-42): run-down, repaired, thriving. Called by
tools/town_paint.py; the repaired state is town_painted.png as it is.

Each state is the SAME painting changed in place, so composition, perspective and light stay
put and a building fits its neighbours whatever state they are in:
  1. `edit()` changes the pixels of each building (tools/town_states.json says where its windows,
     lamps, walls and roof are): in ruin the lamps go out, walls stain and peel, openings are
     boarded up, tiles are missing and weeds grow; thriving, every window is lit, the paint is
     fresh and there are flowers.
  2. `crop()` cuts each building out with its own soft edge; behind a nearer building nothing
     changes, so one building's state never shows on another.
"""

from __future__ import annotations

import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SPEC = ROOT / "tools" / "town_states.json"
STATES = ("rundown", "thriving")
SS = 4  # details are drawn this much larger, then scaled down

WARM = np.array([1.0, 0.70, 0.30])
LUM = np.array([0.3, 0.59, 0.11])


def spec() -> dict:
    return json.loads(SPEC.read_text(encoding="utf-8"))


# --- small helpers -----------------------------------------------------------------------

def blur(a, r: float):
    from scipy import ndimage

    return ndimage.gaussian_filter(a, (r, r, 0) if a.ndim == 3 else r)


def noise(shape, rng, sx: float, sy: float):
    """Smooth noise 0-1, grain sx by sy pixels."""
    from scipy import ndimage

    n = ndimage.gaussian_filter(rng.random(shape), (sy, sx))
    lo, hi = np.percentile(n, 2), np.percentile(n, 98)
    return np.clip((n - lo) / max(hi - lo, 1e-6), 0, 1)


def poly_mask(size, polys, soft: float = 0.8):
    im = Image.new("L", size, 0)
    d = ImageDraw.Draw(im)
    for p in polys:
        d.polygon([tuple(q) for q in p], fill=255)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(soft)), dtype=np.float32) / 255.0


def rect_mask(size, rects, soft: float = 0.7):
    return poly_mask(size, [[(x0, y0), (x1, y0), (x1, y1), (x0, y1)] for x0, y0, x1, y1 in rects], soft)


def lumi(a):
    return a @ LUM


def over(a, layer: Image.Image):
    """Composites an SS-times larger RGBA drawing over the picture."""
    small = np.asarray(layer.resize((a.shape[1], a.shape[0]), Image.LANCZOS), dtype=np.float32) / 255.0
    al = small[..., 3:4]
    return a * (1 - al) + small[..., :3] * al


def visible(order: list, size) -> dict:
    """How much of each building is seen: its cut-out minus what stands in front of it.
    `order` lists (id or None, x, y, alpha image) back to front."""
    W, H = size
    out = {}
    front = np.zeros((H, W), np.float32)
    for bid, x, y, alpha in reversed(order):
        full = Image.new("L", size, 0)
        full.paste(alpha, (x, y))
        a = np.asarray(full, np.float32) / 255.0
        if bid is not None:
            out[bid] = a * (1 - front)
        front = np.maximum(front, a)
    return out


# --- run-down -------------------------------------------------------------------------------

def _plank(d: ImageDraw.ImageDraw, rnd, x0, y0, x1, y1, thick, tone):
    """One nailed board from (x0, y0) to (x1, y1), with grain, a lit top edge and a shadow."""
    ang = math.atan2(y1 - y0, x1 - x0)
    nx, ny = -math.sin(ang), math.cos(ang)
    def quad(off0, off1):
        return [((x0 + nx * off0) * SS, (y0 + ny * off0) * SS), ((x1 + nx * off0) * SS, (y1 + ny * off0) * SS),
                ((x1 + nx * off1) * SS, (y1 + ny * off1) * SS), ((x0 + nx * off1) * SS, (y0 + ny * off1) * SS)]
    d.polygon(quad(thick * 0.55, thick * 0.5 + 1.6), fill=(4, 4, 6, 150))
    base = [int(c * tone) for c in (52, 44, 37)]
    d.polygon(quad(-thick / 2, thick / 2), fill=(*base, 255))
    steps = max(2, int(thick * 1.6))
    for i in range(steps):
        o = -thick / 2 + thick * (i + rnd.random()) / steps
        k = rnd.uniform(0.62, 1.22)
        a, b = sorted((rnd.uniform(0, 0.7), rnd.uniform(0.3, 1.0)))
        pa = ((x0 + (x1 - x0) * a + nx * o) * SS, (y0 + (y1 - y0) * a + ny * o) * SS)
        pb = ((x0 + (x1 - x0) * b + nx * o) * SS, (y0 + (y1 - y0) * b + ny * o) * SS)
        d.line([pa, pb], fill=(*[min(255, int(c * k)) for c in base], 200), width=max(1, SS // 2))
    d.line([quad(-thick / 2, 0)[0], quad(-thick / 2, 0)[1]], fill=(*[min(255, int(c * 1.3)) for c in base], 200), width=max(1, SS // 2))
    for t in (0.07, 0.93):
        px, py = (x0 + (x1 - x0) * t) * SS, (y0 + (y1 - y0) * t) * SS
        d.ellipse([px - 1.6, py - 1.6, px + 1.6, py + 1.6], fill=(12, 10, 10, 255))


def _boards(d, rnd, rect):
    x0, y0, x1, y1 = rect
    w, h = x1 - x0, y1 - y0
    thick = min(5.6, max(3.2, min(w, h) * 0.24))
    n = max(2, round(h / (thick * 2.5)))
    for i in range(n):
        if n > 3 and rnd.random() < 0.2:
            continue  # one is missing
        y = y0 + h * (i + 0.5) / n + rnd.uniform(-1.6, 1.6)
        tilt = rnd.choice([rnd.uniform(-0.05, 0.05), rnd.uniform(-0.14, 0.14)]) * w
        _plank(d, rnd, x0 - rnd.uniform(1, 3), y - tilt, x1 + rnd.uniform(1, 3), y + tilt, thick * rnd.uniform(0.85, 1.12), rnd.uniform(0.78, 1.12))
    if h > w * 1.2 and rnd.random() < 0.6:
        lean = rnd.choice([(0.8, 0.3), (0.25, 0.7)])
        _plank(d, rnd, x0 - 1, y0 + h * lean[0], x1 + 1, y0 + h * lean[1], thick, 0.95)


def _weeds(d, rnd, x0, x1, y):
    x = x0
    while x < x1:
        x += rnd.uniform(0.8, 5.0) if rnd.random() < 0.8 else rnd.uniform(6, 16)
        tall = rnd.uniform(3, 8) if rnd.random() < 0.75 else rnd.uniform(8, 15)
        k = rnd.uniform(0.6, 1.25)
        col = (int(30 * k), int(33 * k), int(21 * k), 235)
        lean = rnd.uniform(-0.45, 0.45) * tall
        yb = y + rnd.uniform(-1.5, 2.5)
        pts = [(x * SS, yb * SS), ((x + lean * 0.35) * SS, (yb - tall * 0.6) * SS), ((x + lean) * SS, (yb - tall) * SS)]
        d.line(pts, fill=col, width=rnd.choice([2, 3, 4]))


def rundown(a, vis, s: dict, seed: int):
    """The building left to itself: no light, stains, bare adobe, boards, moss, weeds."""
    H, W = vis.shape
    size = (W, H)
    rng = np.random.default_rng(seed)
    rnd = random.Random(seed)
    lit = rect_mask(size, s.get("lit", []), 1.0)
    lum = lumi(a)
    # Lamp glow is the only light on these walls: squash it to a dusk level, keep the texture.
    low = blur(lum[..., None], 5)[..., 0]
    detail = lum - low
    ceil = 0.21
    level = ceil * (1 - np.exp(-low / ceil)) + 0.012
    new = np.clip(level + detail * np.clip(level / np.maximum(low, 0.02), 0.45, 1.0) * 0.95, 0.004, 1)
    chroma = a - lum[..., None]
    ratio = (new / np.maximum(lum, 0.02))[..., None]
    out = new[..., None] * np.array([0.93, 0.99, 1.09]) + chroma * np.minimum(ratio, 1.0) * 0.62
    # Dead windows: black panes with a trace of what was there.
    pane = np.clip(0.026 + lumi(out)[..., None] * 0.20, 0, 1) * np.array([0.85, 0.95, 1.15])
    out = out * (1 - lit[..., None]) + pane * lit[..., None]
    # Somebody is still in: a weak light behind an opening or two.
    leak = rect_mask(size, s.get("leak", []), 0.8)
    if leak.max() > 0:
        tex = np.clip(0.75 + (lum - low) * 2.2, 0.4, 1.3)
        glow = 0.40 * leak * tex * (0.7 + 0.5 * noise((H, W), rng, 3, 3))
        out = out * (1 - leak[..., None] * 0.7) + glow[..., None] * np.array([1.0, 0.62, 0.24])
        spill = blur(leak[..., None], 7)[..., 0] * 0.13 + blur(leak[..., None], 16)[..., 0] * 0.10
        out = out + spill[..., None] * np.array([1.0, 0.60, 0.24]) * (0.35 + 3.0 * np.minimum(lumi(out), 0.3))[..., None]
    # Damp and dirt: broad stains and streaks running down.
    stain = noise((H, W), rng, 9, 14)
    streak = noise((H, W), rng, 1.1, 13)
    dirt = 0.32 * np.clip(stain * 1.5 - 0.45, 0, 1) + 0.30 * np.clip(streak * 1.9 - 0.95, 0, 1)
    # (only on lit surfaces: on the dark roofs streaks would read as rain in the air)
    out *= (1 - dirt * np.clip(level / 0.09 - 0.35, 0, 1))[..., None]
    if s.get("walls"):
        # Plaster fallen off: bare adobe with a dark lower lip.
        wall = poly_mask(size, s["walls"], 1.5)
        n = noise((H, W), rng, 11, 9) * 0.5 + noise((H, W), rng, 3.2, 2.6) * 0.36 + noise((H, W), rng, 1.1, 0.9) * 0.14
        cut = np.percentile(n[wall > 0.5], 87) if (wall > 0.5).any() else 1.0
        holes = s.get("lit", []) + s.get("boards", []) + s.get("leak", []) + s.get("openings", [])
        bare = np.clip((n - cut) / 0.045, 0, 1) * wall * (1 - rect_mask(size, [[r[0] - 3, r[1] - 3, r[2] + 3, r[3] + 3] for r in holes], 1.2))
        lip = np.clip(np.roll(bare, 1, axis=0) - bare, 0, 1)
        adobe = lumi(out)[..., None] * np.array([1.02, 0.72, 0.52]) * (0.62 + 0.3 * noise((H, W), rng, 2.4, 0.7))[..., None]
        out = out * (1 - bare[..., None]) + adobe * bare[..., None]
        out *= (1 - 0.55 * lip)[..., None]
    if s.get("roof"):
        roof = poly_mask(size, s["roof"], 1.5)
        moss = np.clip(noise((H, W), rng, 5, 2.4) * 1.8 - 0.85, 0, 1) * roof
        out = out * (1 - 0.55 * moss[..., None]) + np.array([0.066, 0.083, 0.047]) * 0.75 * moss[..., None]
        n = noise((H, W), rng, 3.0, 1.6)
        hole = np.clip((n - np.percentile(n, 95)) / 0.03, 0, 1) * roof
        out *= (1 - 0.7 * hole)[..., None]
    layer = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for r in s.get("boards", []):
        _boards(d, rnd, r)
    for x0, x1, y in s.get("weeds", []):
        _weeds(d, rnd, x0, x1, y)
    return np.clip(over(np.clip(out, 0, 1), layer), 0, 1)


# --- thriving -------------------------------------------------------------------------------

def _flowers(d, rnd, x0, x1, y, h):
    """Leaves first, then blooms (veranera, geranium) lit from the lamps."""
    area = (x1 - x0) * max(h, 4)
    for _ in range(int(area * 0.9)):
        x, yy = rnd.uniform(x0, x1), y - abs(rnd.gauss(0, 0.5)) * h
        k = rnd.uniform(0.55, 1.5)
        r = rnd.uniform(0.7, 1.7)
        d.ellipse([(x - r) * SS, (yy - r * 0.6) * SS, (x + r) * SS, (yy + r * 0.6) * SS], fill=(int(38 * k), int(58 * k), int(26 * k), 235))
    hues = [(196, 58, 92), (206, 92, 116), (204, 70, 44), (222, 156, 66), (222, 198, 168)]
    main = rnd.sample(hues, 2)
    for _ in range(max(6, int(area * 0.22))):
        x, yy = rnd.uniform(x0 + 0.5, x1 - 0.5), y - abs(rnd.gauss(0, 0.52)) * h
        c = rnd.choice(main if rnd.random() < 0.85 else hues)
        k = rnd.uniform(0.5, 1.0)
        r = rnd.uniform(0.5, 1.15)
        d.ellipse([(x - r) * SS, (yy - r) * SS, (x + r) * SS, (yy + r) * SS], fill=(*[int(v * k) for v in c], 245))


def thriving(a, vis, s: dict, seed: int):
    """The building at its best: every window lit, fresh paint, lamps and flowers."""
    H, W = vis.shape
    size = (W, H)
    rng = np.random.default_rng(seed)
    rnd = random.Random(seed)
    lum = lumi(a)
    out = a.copy()
    if s.get("walls"):
        # Fresh paint: dark stains lift toward the wall around them.
        wall = poly_mask(size, s["walls"], 1.5)[..., None]
        soft = blur(out, 5)
        clean = np.maximum(out, out * 0.45 + soft * 0.55)
        out = out * (1 - wall) + clean * wall
    # More light on everything, the colours a bit fuller.
    # (not on the darkest pixels: those are the hill behind the outline, and a pale rim would show)
    seen = np.clip((blur(lum[..., None], 1.2)[..., 0] - 0.065) / 0.07, 0, 1)
    gain = 1.0 + seen * (0.18 + 0.32 * np.exp(-lum / 0.16))
    out = out * gain[..., None]
    g = lumi(out)[..., None]
    out = g + (out - g) * 1.14
    yy, xx = np.mgrid[0:H, 0:W]
    lit = rect_mask(size, s.get("lit", []), 0.8)[..., None]
    out = out * (1 + 0.26 * lit) + 0.05 * lit * WARM
    for x0, y0, x1, y1 in s.get("unlit", []):
        m = rect_mask(size, [[x0, y0, x1, y1]], 0.7)
        t = np.clip((yy - y0) / max(y1 - y0, 1), 0, 1)
        wob = 0.75 + 0.45 * noise((H, W), rng, 1.6, 1.8)
        inside = lum[int(y0):int(y1), int(x0):int(x1)]
        lo, hi = np.percentile(inside, 25), np.percentile(inside, 92)
        tex = 1.1 - 0.75 * np.clip((lum - lo) / max(hi - lo, 0.02), 0, 1)  # panes glow, bars stay dark
        glow = (1.12 - 0.40 * t) * wob * np.maximum(tex, 0.42)
        out = out * (1 - m[..., None] * 0.85) + (glow * m)[..., None] * np.array([1.0, 0.66, 0.22]) * 0.85
    halo = np.zeros((H, W))
    for x, y, r in s.get("lamps", []):
        d2 = (xx - x) ** 2 + (yy - y) ** 2
        halo += 0.55 * np.exp(-d2 / (2 * (r * 0.42) ** 2)) + 0.20 * np.exp(-d2 / (2 * (r * 2.6) ** 2))
    glow = halo[..., None] * np.array([1.0, 0.76, 0.40])
    out = 1 - (1 - np.clip(out, 0, 1)) * (1 - np.clip(glow, 0, 0.92))
    layer = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for x0, x1, y, h in s.get("flowers", []):
        _flowers(d, rnd, x0, x1, y, h)
    layer = layer.filter(ImageFilter.GaussianBlur(SS * 0.3))
    fl = over(out, layer)
    # Flowers take the light where they stand.
    al = np.asarray(layer.getchannel("A").resize(size, Image.LANCZOS), np.float32)[..., None] / 255.0
    around = np.clip(lumi(blur(out, 7))[..., None] * 3.0 + 0.30, 0.34, 1.15)
    return np.clip(out * (1 - al) + (fl - out * (1 - al)) * around, 0, 1)


EDIT = {"rundown": rundown, "thriving": thriving}


## How far a state's picture runs past the cut-out: in ruin enough to cover the rim of the old
## light; thriving hardly, or the fog behind would light up too.
REACH = {"rundown": (3, 1.4), "thriving": (1, 1.0)}


# --- whole picture and crops ------------------------------------------------------------------

def spread(vis, px: int, soft: float):
    """A building's visible mask grown a little and softened: the painting's outline strays a few
    pixels from the cut-out's, and a rim of the old light would show."""
    from scipy import ndimage

    return np.clip(ndimage.gaussian_filter(ndimage.grey_dilation(vis, size=(2 * px + 1, 2 * px + 1)), soft), 0, 1)


def edit(painted: Image.Image, state: str, vis: dict, order_ids: list) -> Image.Image:
    """The whole town with every building in `state`."""
    a = np.asarray(painted.convert("RGB"), np.float32) / 255.0
    sp = spec()
    out = a.copy()
    front = np.zeros(a.shape[:2], np.float32)
    masks = {}
    for bid in reversed(order_ids):  # nearest first: a far one never touches a nearer one
        m = spread(vis[bid], *REACH[state]) * (1 - front)
        masks[bid] = m
        front = np.maximum(front, np.clip(vis[bid] * 1.0, 0, 1))
    for i, bid in enumerate(order_ids):
        s = sp["buildings"].get(bid)
        if s is None:
            continue
        e = EDIT[state](a, vis[bid], s, int(sp["seed"]) + sum(map(ord, bid)))
        m = masks[bid][..., None]
        out = out * (1 - m) + e * m
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype("uint8"))


def crop(whole: Image.Image, state: str, rect, base_alpha: Image.Image, vis_b) -> Image.Image:
    """A building in its state: the same rect as its repaired crop, the edge a little wider."""
    x, y, w, h = rect
    m = spread(vis_b, *REACH[state])[y:y + h, x:x + w]
    base = np.asarray(base_alpha, np.float32) / 255.0
    # Fade to nothing at the rect's border, so a wide edge never ends in a straight line.
    fy = np.clip(np.minimum(np.arange(h), np.arange(h)[::-1]) / 3.0, 0, 1)[:, None]
    fx = np.clip(np.minimum(np.arange(w), np.arange(w)[::-1]) / 3.0, 0, 1)[None, :]
    al = np.maximum(m * fy * fx, base)
    out = whole.crop((x, y, x + w, y + h)).convert("RGBA")
    out.putalpha(Image.fromarray((np.clip(al, 0, 1) * 255 + 0.5).astype("uint8")))
    return out


# --- neighbours ---------------------------------------------------------------------------------

## The people of data/town_growth.json: hero sprites small and in the dark, lit from the houses.
PEOPLE = ["abuela", "campesino", "maestra_rural", "maestra_rural_m", "cafetalera", "montador"]
PEOPLE_H = 156  # twice the size they are drawn at, for larger windows


def person(sprite: str) -> Image.Image:
    im = Image.open(ROOT / "assets" / "sprites" / sprite / "idle.png").convert("RGBA")
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    w = max(1, round(im.width * PEOPLE_H / im.height))
    im = im.resize((w, PEOPLE_H), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3:4]
    g = lumi(rgb)[..., None]
    rgb = (g + (rgb - g) * 0.7) * np.array([0.62, 0.50, 0.38]) + np.array([0.012, 0.010, 0.012])
    # A thin warm rim on the shoulders and the hat, from the lamps behind.
    inner = np.asarray(im.getchannel("A").filter(ImageFilter.GaussianBlur(2.2)), np.float32)[..., None] / 255.0
    rgb = rgb + np.clip(1 - inner, 0, 1) * al * np.array([0.42, 0.27, 0.11]) * np.linspace(1.0, 0.25, PEOPLE_H)[:, None, None]
    out = np.concatenate([np.clip(rgb, 0, 1), al], axis=-1)
    return Image.fromarray((out * 255 + 0.5).astype("uint8"), "RGBA")
