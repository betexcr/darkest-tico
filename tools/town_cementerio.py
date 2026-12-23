#!/usr/bin/env python3
"""
The Cementerio of the painted town (P9-42), added to town_painted.png without repainting the
rest. A graveyard 80 pixels tall has to read at a glance, which text-to-image never gave, so it
is drawn by hand on the empty slope between the Clínica and the Cantina (stone wall, iron gate,
whitewashed vaults with crosses, one lantern) and Stable Diffusion img2img then paints over the
drawing in the painting's own brushwork (tools/town_paint.py --cementerio).
"""

from __future__ import annotations

import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

## The square of the painting that is worked on, and how much larger the painter sees it.
TILE = (672, 372, 848, 548)
## What of it is the building's cut-out (tile units). data/town.json must place it there:
## x 760, bottom 540, height 118.
BOX = (4, 50, 172, 168)
K = 3  # 176 px -> 528 (img2img wants multiples of 8)
PROMPT = (
    "small old village graveyard on a hill at night, whitewashed stone tombs with crosses, "
    "low stone wall, iron gate, one warm lantern, fog, dark gothic oil painting, folk horror, "
    "painterly brushstrokes, game art"
)
NEGATIVE = "people, house, church, trees, moon, sky, "
STRENGTH = 0.45
SEED = 5210
SS = 3


def _hill(x: float) -> float:
    """The ground line of the graveyard (tile units, 0-176): a low mound."""
    return 104 - 34 * math.exp(-((x - 92) / 58) ** 2)


def sketch(painted: Image.Image):
    """(the tile with the drawing on it, K times larger; the graveyard's alpha at the same size)."""
    x0, y0, x1, y1 = TILE
    n = x1 - x0
    big = painted.crop(TILE).resize((n * K, n * K), Image.LANCZOS).convert("RGBA")
    f = K * SS
    lay = Image.new("RGBA", (n * f, n * f), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    rnd = random.Random(SEED)

    def p(*q):
        return [(a * f, b * f) for a, b in q]

    base_y = 172  # (the Cantina's roof covers the foot)
    # Mound: dark grass, a little lighter toward the lantern.
    xs = [4 + i * 2 for i in range(85)]
    d.polygon(p(*[(x, _hill(x)) for x in xs], (176, base_y), (0, base_y)), fill=(29, 25, 17, 255))
    for _ in range(2600):
        x = rnd.uniform(4, 172)
        y = rnd.uniform(_hill(x), base_y)
        near = math.exp(-(((x - 75) / 32) ** 2 + ((y - 112) / 24) ** 2))
        k = rnd.uniform(0.6, 1.25)
        c = (int((37 + 70 * near) * k), int((34 + 48 * near) * k), int((20 + 14 * near) * k), 255)
        h = rnd.uniform(1, 3.4)
        d.line(p((x, y), (x + rnd.uniform(-1, 1), y - h)), fill=c, width=f // 3)

    def light(x, y):
        return 0.27 + 0.62 * math.exp(-(((x - 75) / 34) ** 2 + ((y - 102) / 30) ** 2))

    def col(rgb, l):
        # Lantern gold near it, night blue away from it.
        w = max(0.0, min(1.0, (l - 0.24) / 0.5))
        tint = [0.84 + 0.20 * w, 0.90 - 0.08 * w, 1.0 - 0.46 * w]
        return (*[max(0, min(255, int(v * l * t))) for v, t in zip(rgb, tint)], 255)

    def cross(x, y, h, l):
        t = h * 0.17
        lean = rnd.uniform(-0.09, 0.09) * h
        up = (x + lean, y - h)
        arm = (x + lean * 0.76, y - h * 0.76)
        for o, c in ((0.55, (96, 92, 88)), (0.0, (205, 196, 176))):  # a dark side, then the face
            d.line(p((x + o, y), (up[0] + o, up[1])), fill=col(c, l), width=max(1, int(t * f)))
            d.line(p((arm[0] - h * 0.31 + o, arm[1] + lean * 0.12), (arm[0] + h * 0.31 + o, arm[1] - lean * 0.12)), fill=col(c, l), width=max(1, int(t * f)))

    def vault(x, y, w, h):
        """A whitewashed box tomb seen slightly from above, on a plinth, with a cross at its head."""
        l = light(x, y)
        d.ellipse([(x - w * 0.8) * f, (y - 1.6) * f, (x + w * 0.95) * f, (y + 2.4) * f], fill=(8, 8, 9, 255))
        for ww, y0, y1 in ((w / 2 + 1.3, y + 1.0, y - 1.2), (w / 2, y - 1.2, y - h)):
            d.polygon(p((x - ww, y0), (x + ww, y0), (x + ww, y1), (x - ww, y1)), fill=col((184, 172, 148), l))
            d.polygon(p((x + ww, y0), (x + ww + 2.4, y0 - 1.6), (x + ww + 2.4, y1 - 1.6), (x + ww, y1)), fill=col((92, 87, 82), l))
        top = y - h
        d.polygon(p((x - w / 2 - 0.8, top), (x + w / 2 + 0.8, top), (x + w / 2 + 3.0, top - 2.2), (x - w / 2 + 2.0, top - 2.2)), fill=col((222, 210, 186), l))
        d.rounded_rectangle([(x - w * 0.24) * f, (top + h * 0.2) * f, (x + w * 0.24) * f, (y - h * 0.2) * f], radius=f, fill=col((84, 76, 68), l))
        for _ in range(9):  # damp running down the whitewash
            sx = rnd.uniform(x - w / 2, x + w / 2)
            sy = rnd.uniform(top, y - h * 0.4)
            d.line(p((sx, sy), (sx + rnd.uniform(-0.3, 0.3), min(y + 0.8, sy + rnd.uniform(1.5, h * 0.7)))), fill=(*col((120, 112, 96), l)[:3], 150), width=f // 2)
        cross(x + 0.6, top - 1.6, h * rnd.uniform(0.95, 1.35), l)

    for x, y, w, h in [(92, 80, 12, 8), (117, 82, 11, 7.5), (64, 85, 11, 7.5), (140, 90, 11, 7), (39, 95, 11, 7),
                       (104, 99, 15, 10), (52, 106, 14, 9.5), (131, 107, 14, 9), (26, 113, 13, 8.5), (154, 114, 12, 8)]:
        vault(x, y, w, h)
    for x, y, h in [(79, 91, 13), (90, 113, 11), (117, 118, 11), (38, 119, 10), (143, 120, 9), (158, 99, 9)]:
        cross(x, y, h, light(x, y))
    # Wall of rubble with a pale coping, gate pillars and an open iron gate.
    for a, b in [(8, 63), (87, 168)]:
        x = a
        while x < b:
            w = rnd.uniform(4, 8)
            for r in range(4):
                xx = x + (r % 2) * 2.6
                l = light(xx, 122) * rnd.uniform(0.6, 1.0)
                if xx < b - 1.5:
                    d.rounded_rectangle([xx * f, (125 + r * 6) * f, min(b, xx + w - 0.5) * f, (130.5 + r * 6) * f], radius=f, fill=col((92, 84, 74), l))
            x += w
        for i in range(int(b - a)):
            up = rnd.uniform(-0.3, 0.3)
            d.rectangle([(a + i) * f, (121.8 + up) * f, (a + i + 1.05) * f, 125.4 * f], fill=col((176, 162, 136), light(a + i, 118) * rnd.uniform(0.85, 1.0)))
    for x in (65, 85):
        l = light(x, 112)
        d.rectangle([(x - 3.8) * f, 110 * f, (x + 3.8) * f, 148 * f], fill=col((168, 154, 128), l))
        d.rectangle([(x + 1.8) * f, 110 * f, (x + 3.8) * f, 148 * f], fill=col((118, 108, 92), l * 0.8))
        d.polygon(p((x - 5.2, 110), (x + 5.2, 110), (x, 105)), fill=col((206, 192, 162), l))
        for _ in range(26):
            sx, sy = rnd.uniform(x - 3.6, x + 3.6), rnd.uniform(111, 144)
            d.line(p((sx, sy), (sx, sy + rnd.uniform(1, 6))), fill=(*col((112, 100, 82), l)[:3], 130), width=f // 2)
        cross(x, 105.5, 8, l)
    # Path up the middle and the iron arch.
    d.polygon(p((68, 150), (82, 150), (81, 112), (77, 104), (74, 104), (74, 112)), fill=(96, 74, 46, 255))
    d.arc([65 * f, 94 * f, 85 * f, 120 * f], 180, 360, fill=(22, 20, 22, 255), width=int(f * 1.2))
    for i in range(4):
        d.line(p((69.5 + i * 1.7, 117 - i * 1.0), (69.5 + i * 1.7, 146)), fill=(20, 19, 22, 255), width=f // 2)
    # Lantern under the arch.
    d.rectangle([73.4 * f, 95.5 * f, 76.6 * f, 100 * f], fill=(255, 214, 120, 255))
    lay = lay.resize((n * K, n * K), Image.LANCZOS)
    big.alpha_composite(lay)
    arr = np.asarray(big.convert("RGB"), np.float32) / 255.0
    yy, xx = np.mgrid[0:n * K, 0:n * K] / float(K)
    d2 = (xx - 75) ** 2 + (yy - 98) ** 2
    halo = 0.62 * np.exp(-d2 / (2 * 2.2 ** 2)) + 0.26 * np.exp(-d2 / (2 * 8 ** 2)) + 0.09 * np.exp(-d2 / (2 * 24 ** 2))
    arr = 1 - (1 - arr) * (1 - halo[..., None] * np.array([1.0, 0.72, 0.34]))
    img = Image.fromarray((np.clip(arr, 0, 1) * 255).astype("uint8"))
    alpha = lay.getchannel("A").filter(ImageFilter.GaussianBlur(1.0))
    # The mound melts into the slope on both sides and at the foot.
    fade = np.clip(xx / 18, 0, 1) * np.clip((176 - xx) / 22, 0, 1) * np.clip((168 - yy) / 14, 0, 1)
    fade = Image.fromarray((fade * 255).astype("uint8"))
    alpha = Image.fromarray((np.asarray(alpha, np.float32) * (np.asarray(fade, np.float32) / 255.0)).astype("uint8"))
    return img, alpha


def patch(painted: Image.Image, tile_painted: Image.Image, alpha: Image.Image, front: Image.Image | None = None) -> Image.Image:
    """The painting with the graveyard in it; outside its soft mask nothing changes, nor where `front`
    (the buildings nearer than it, as an L mask of the whole picture) stands."""
    x0, y0, x1, y1 = TILE
    n = x1 - x0
    mask = np.asarray(alpha.filter(ImageFilter.GaussianBlur(4)).resize((n, n), Image.LANCZOS), np.float32)[..., None] / 255.0
    old = np.asarray(painted.crop(TILE).convert("RGB"), np.float32)
    new = np.asarray(tile_painted.convert("RGB").resize((n, n), Image.LANCZOS), np.float32)
    if front is not None:
        mask = mask * (1 - np.asarray(front.crop(TILE).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1)), np.float32)[..., None] / 255.0)
    out = painted.convert("RGB").copy()
    out.paste(Image.fromarray((old * (1 - mask) + new * mask).astype("uint8")), (x0, y0))
    return out
