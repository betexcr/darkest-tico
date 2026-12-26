"""Rough 16:9 drawings for the pictures of traps and curiosities (P8-15) that words alone get wrong, for `"sketch"` in
art_manifest.json; see item_sketches.py. A backdrop per region (cellar, forest, cane field, ruined town, volcano), then the
one thing the picture is about, big and lit.

  python tools/scene_sketches.py out.png [name ...]      all of them (or some) on one sheet
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

from item_sketches import BONE, BONE_DARK, BRASS, BRASS_DARK, BRASS_LIGHT, INK, IRON, IRON_DARK, IRON_LIGHT, K, RUST, Pad, _tone

W, H = 768, 432
WOOD, WOOD_DARK, WOOD_LIGHT = (112, 70, 38), (52, 32, 20), (164, 112, 64)
STONE, STONE_DARK, STONE_LIGHT = (92, 86, 80), (44, 40, 40), (140, 130, 116)
FLAME, EMBER, LAVA = (255, 214, 120), (232, 92, 28), (255, 150, 40)
CANE, CANE_DARK = (120, 128, 56), (44, 58, 30)
MOSS, MOSS_DARK, LEAF = (70, 100, 46), (26, 44, 28), (54, 112, 52)
NIGHT, MOON = (16, 26, 48), (206, 220, 232)
CLAY, CLAY_DARK, CLAY_LIGHT = (156, 88, 52), (84, 44, 28), (206, 136, 88)


class Scene(Pad):
    """A wide Pad: the same strokes on a 768x432 canvas."""

    def __init__(self, top, bottom):
        self.im = Image.new("RGB", (W * K, H * K), top)
        self.d = ImageDraw.Draw(self.im)
        for y in range(0, H, 4):
            t = y / H
            self.d.rectangle([0, y * K, W * K, (y + 4) * K], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
        self.r = random.Random(11)

    def add(self, draw, blur=0):
        """Add light: `draw(d)` paints on black, blurred, and is added to the picture."""
        lay = Image.new("RGB", self.im.size, (0, 0, 0))
        draw(ImageDraw.Draw(lay))
        if blur:
            small = lay.resize((W // 2, H // 2)).filter(ImageFilter.GaussianBlur(blur / 2))
            lay = small.resize(self.im.size, Image.BICUBIC)
        self.im = ImageChops.add(self.im, lay)
        self.d = ImageDraw.Draw(self.im)

    def glow(self, x, y, r, color, ry=None):
        ry = ry or r
        self.add(lambda d: d.ellipse([(x - r * 0.6) * K, (y - ry * 0.6) * K, (x + r * 0.6) * K, (y + ry * 0.6) * K], fill=color), r * 0.4)

    def mist(self, y, h, color=(60, 72, 76), n=9):
        def f(d):
            for i in range(n):
                x, w = self.r.randint(-60, W), self.r.randint(160, 380)
                yy = y + self.r.randint(-h // 3, h // 3)
                d.ellipse([x * K, (yy - h / 3) * K, (x + w) * K, (yy + h / 3) * K], fill=color)
        self.add(f, 26)

    def shade(self, amount=0.55):
        """Dark corners."""
        m = Image.new("L", (W // 4, H // 4), int(255 * (1 - amount)))
        ImageDraw.Draw(m).ellipse([W // 40, H // 40 - 6, W // 4 - W // 40, H // 4 - H // 40 + 6], fill=255)
        m = m.filter(ImageFilter.GaussianBlur(16)).resize(self.im.size, Image.BICUBIC)
        self.im = ImageChops.multiply(self.im, Image.merge("RGB", (m, m, m)))
        self.d = ImageDraw.Draw(self.im)

    def done(self, shade=0.5):
        if shade:
            self.shade(shade)
        im = self.im.resize((W, H), Image.LANCZOS)
        px = np.asarray(im, np.int16) + np.random.RandomState(7).randint(-9, 10, (H, W, 1))  # grain to paint with
        im = Image.fromarray(np.clip(px, 0, 255).astype(np.uint8))
        return im.filter(ImageFilter.GaussianBlur(0.8))


# --- backdrops ---------------------------------------------------------------------------------------------------------

def cellar(floor=300, light=(0.5, 0.45), warm=(70, 44, 20), seed=1):
    """A stone wall and a paved floor, lit from one spot."""
    s = Scene((34, 28, 26), (30, 24, 20))
    r = random.Random(seed)
    for i, y in enumerate(range(0, floor, 44)):
        for x in range(-90 + (i % 2) * 45, W, 90):
            c = r.randint(-6, 8)
            s.box(x + 2, y + 2, x + 87, max(y + 3, min(floor, y + 42)), 5, (44 + c, 37 + c, 33 + c))
    s.d.rectangle([0, floor * K, W * K, H * K], fill=(38, 30, 24))
    for k in range(5):
        y = floor + (H - floor) * (k / 5) ** 1.4
        s.line([(0, y), (W, y)], (22, 17, 15), 2)
    for k in range(-8, 9):
        s.line([(W / 2 + k * 52, floor), (W / 2 + k * 130, H)], (22, 17, 15), 2)
    s.glow(light[0] * W, light[1] * H, 330, warm, 250)
    return s


def forest(floor=300, mist=(30, 54, 48), trail=False, seed=2):
    s = Scene((12, 34, 34), (18, 30, 20))
    r = random.Random(seed)
    s.glow(W * 0.5, H * 0.3, 380, (34, 62, 56), 220)
    for layer, (c, w) in enumerate((((24, 48, 46), 14), ((16, 34, 32), 24), ((10, 20, 18), 38))):
        for _ in range(9 - 2 * layer):
            x = r.randint(-10, W + 10)
            if layer and 190 < x < W - 190:
                continue
            s.line([(x, -10), (x + r.randint(-14, 14), floor + 14 * layer)], c, w)
        s.mist(floor - 30, 90, tuple(v // 2 for v in mist), 5)
    s.d.rectangle([0, floor * K, W * K, H * K], fill=(24, 38, 20))
    if trail:
        s.poly([(W * 0.44, floor), (W * 0.56, floor), (W * 0.86, H), (W * 0.14, H)], (62, 48, 32))
    for _ in range(90):
        x, y = r.randint(0, W), r.randint(floor, H)
        s.line([(x, y), (x + r.randint(-9, 9), y - r.randint(8, 20))], r.choice([(40, 66, 30), (30, 52, 26), (56, 80, 36)]), 3)
    for _ in range(14):
        fern(s, r.choice([r.randint(-10, 150), r.randint(W - 150, W + 10)]), r.randint(floor + 10, H), r.randint(40, 80), (30, 62, 34))
    return s


def fern(s, x, y, size, color):
    for a in range(-70, 71, 28):
        pts = [(x + math.sin(math.radians(a)) * size * t, y - math.cos(math.radians(a)) * size * t * (1.25 - 0.55 * t)) for t in (0, 0.4, 0.75, 1)]
        s.line(pts, color, 6)


def cane(s, x, y, h, color=CANE, lean=0, leaves=True, w=8):
    """One stalk of sugarcane with its joints and leaves."""
    s.line([(x, y), (x + lean, y - h)], color, w)
    for k in range(1, int(h // 26)):
        t = k * 26 / h
        s.line([(x + lean * t - w / 2, y - h * t), (x + lean * t + w / 2, y - h * t)], _tone(color, 0.55), 2)
    if leaves:
        for a in (-1, 1, -0.6, 0.7):
            s.line([(x + lean, y - h + 6), (x + lean + 26 * a, y - h - 30), (x + lean + 62 * a, y - h - 8)], _tone(color, 0.8), 4)


def field(floor=290, sky=(18, 28, 54), glow=(60, 40, 24), wall=True, gap=(200, 568), seed=3, moon=True):
    """A sugarcane field at night with a clearing in front."""
    s = Scene(sky, (44, 34, 30))
    r = random.Random(seed)
    if moon:
        s.oval(610, 66, 30, 30, MOON)
        s.glow(610, 66, 130, (40, 48, 62))
    if wall:
        for x in range(-10, W + 20, 15):
            cane(s, x, floor + 6, r.randint(110, 160), (44, 56, 34), r.randint(-14, 14), w=6)
    s.d.rectangle([0, floor * K, W * K, H * K], fill=(58, 42, 28))
    for k in range(-7, 8):
        s.line([(W / 2 + k * 40, floor), (W / 2 + k * 150, H)], (40, 28, 20), 7)
    for x in list(range(-10, gap[0], 26)) + list(range(gap[1], W + 20, 26)):
        cane(s, x, r.randint(floor + 60, H + 30), r.randint(190, 260), r.choice([CANE_DARK, (62, 74, 36), (78, 86, 42)]), r.randint(-18, 18), w=9)
    s.glow(W / 2, floor + 20, 280, glow, 150)
    return s


def house(s, x0, x1, top, base, color=(120, 112, 104), door=True, roof=(70, 40, 32)):
    s.poly([(x0, top), (x1, top), (x1, base), (x0, base)], color)
    s.poly([(x0 - 12, top + 6), (x0 + 14, top - 34), (x1 - 14, top - 34), (x1 + 12, top + 6)], roof)
    if door:
        m = (x0 + x1) / 2
        s.box(m - 15, base - 72, m + 15, base, 3, (34, 26, 24))


def town(floor=290, seed=4, houses=True):
    """A ruined colonial plaza by moonlight."""
    s = Scene((14, 24, 50), (40, 48, 66))
    r = random.Random(seed)
    s.oval(604, 62, 34, 34, MOON)
    s.glow(604, 62, 150, (44, 56, 76))
    if houses:
        house(s, -30, 130, 170, floor, (74, 78, 90))
        house(s, 120, 214, 196, floor, (62, 66, 80))
        house(s, 566, 660, 200, floor, (62, 66, 80))
        house(s, 648, 800, 176, floor, (76, 78, 88))
    s.mist(floor - 14, 60, (34, 42, 56))
    s.d.rectangle([0, floor * K, W * K, H * K], fill=(58, 60, 70))
    for _ in range(150):
        x, y = r.randint(0, W), floor + int((H - floor) * r.random() ** 0.8)
        z = 8 + 22 * (y - floor) / (H - floor)
        c = r.randint(-10, 12)
        s.oval(x, y, z, z * 0.45, (64 + c, 66 + c, 78 + c), (36, 38, 48), 1)
    return s


def nave(floor=300):
    """Inside a ruined church without its roof."""
    s = Scene((18, 30, 58), (40, 44, 56))
    s.oval(384, 56, 34, 34, MOON)
    s.glow(384, 56, 170, (44, 56, 76))
    for x0, x1 in ((0, 180), (W - 180, W)):
        s.poly([(x0, 20 if x0 else 60), (x1, 60 if x0 else 100), (x1, floor), (x0, floor)], (66, 66, 76))
        for x in (x0 + 34, x0 + 112):
            s.box(x, 120, x + 44, 250, 20, (24, 36, 62))
    s.poly([(180, 100), (250, 150), (300, 120), (360, 176), (430, 130), (500, 160), (588, 96), (588, floor), (180, floor)], (52, 54, 66))
    s.d.rectangle([0, floor * K, W * K, H * K], fill=(62, 60, 66))
    for k in range(5):
        y = floor + (H - floor) * (k / 5) ** 1.4
        s.line([(0, y), (W, y)], (36, 36, 44), 2)
    for k in range(-8, 9):
        s.line([(W / 2 + k * 52, floor), (W / 2 + k * 130, H)], (36, 36, 44), 2)
    return s


def volcano(floor=280, cone=True, glow=(110, 36, 10), seed=5):
    s = Scene((38, 22, 24), (62, 30, 22))
    r = random.Random(seed)
    if cone:
        s.poly([(150, floor), (330, 100), (420, 100), (620, floor)], (32, 24, 26))
        s.glow(376, 92, 130, (150, 50, 14), 60)
        for k in range(6):
            s.oval(380 + k * 16, 80 - k * 18, 26 + k * 7, 17 + k * 4, (66, 48, 48))
    s.d.rectangle([0, floor * K, W * K, H * K], fill=(44, 38, 38))
    for _ in range(70):
        x, y = r.randint(0, W), r.randint(floor, H)
        z = 5 + 20 * (y - floor) / (H - floor)
        s.poly([(x - z, y), (x - z * 0.4, y - z * 0.7), (x + z * 0.6, y - z * 0.5), (x + z, y)], r.choice([(58, 50, 50), (32, 28, 30), (72, 62, 60)]))
    s.glow(W / 2, floor + 30, 300, glow, 140)
    return s


def cave(warm=(90, 32, 10)):
    """A black rock wall and floor lit by embers."""
    s = Scene((30, 24, 26), (40, 30, 28))
    r = random.Random(6)
    for _ in range(120):
        x, y, z = r.randint(-20, W), r.randint(-20, H), r.randint(20, 60)
        c = r.randint(-8, 10)
        s.poly([(x, y), (x + z, y + r.randint(-14, 14)), (x + z * 0.8, y + z * 0.7), (x - z * 0.2, y + z * 0.5)], (40 + c, 32 + c, 32 + c))
    s.glow(W / 2, 230, 330, warm, 230)
    return s


SKETCHES = {}


def scene(f):
    SKETCHES[f.__name__.strip("_")] = f
    return f


# --- things that several scenes use ------------------------------------------------------------------------------------

def candle(s, x, y, h=46, w=9, color=(214, 196, 150), lit=True):
    s.box(x - w, y - h, x + w, y, 3, color)
    s.oval(x, y - h, w, 4, _tone(color, 1.12))
    s.line([(x, y - h), (x, y - h - 7)], INK, 2)
    if lit:
        flame(s, x, y - h - 6, 9)


def flame(s, x, y, size):
    s.glow(x, y - size, size * 7, (110, 66, 22))
    s.poly([(x - size * 0.6, y - size * 0.5), (x, y - size * 2.6), (x + size * 0.6, y - size * 0.5), (x, y)], EMBER)
    s.oval(x, y - size * 0.7, size * 0.5, size * 0.8, FLAME)


def lantern(s, x, y, size=1.0):
    q = lambda v: v * size
    s.glow(x, y - q(30), q(150), (100, 62, 24))
    s.d.arc([(x - q(20)) * K, (y - q(96)) * K, (x + q(20)) * K, (y - q(52)) * K], 180, 360, fill=IRON_LIGHT, width=4 * K)
    s.box(x - q(20), y - q(8), x + q(20), y, 3, IRON_DARK)
    s.box(x - q(16), y - q(58), x + q(16), y - q(8), 6, (236, 176, 84))
    s.oval(x, y - q(28), q(7), q(14), (255, 238, 180))
    s.box(x - q(20), y - q(70), x + q(20), y - q(56), 4, IRON_DARK)


def table(s, x0, x1, y, h=26, legs=None):
    s.poly([(x0 + 30, y - 40), (x1 - 30, y - 40), (x1, y), (x0, y)], WOOD)
    s.line([(x0 + 24, y - 26), (x1 - 24, y - 26)], WOOD_DARK, 2)
    s.box(x0, y, x1, y + h, 3, WOOD_DARK)
    s.line([(x0, y), (x1, y)], WOOD_LIGHT, 3)
    for x in (x0 + 26, x1 - 26):
        s.line([(x, y + h), (x, legs or H + 10)], WOOD_DARK, 20)


def person(s, x, base, h, coat, hat=None, skin=(150, 104, 74), hood=False, trousers=(40, 34, 32)):
    """A standing figure `h` tall; returns the hand positions."""
    q = h / 100
    for a in (-1, 1):
        s.line([(x + a * 7 * q, base - 44 * q), (x + a * 9 * q, base - 2 * q)], trousers, 11 * q)
        s.line([(x + a * 8 * q, base - 2 * q), (x + a * 15 * q, base - 1 * q)], INK, 6 * q)
        s.line([(x + a * 13 * q, base - 76 * q), (x + a * 20 * q, base - 58 * q), (x + a * 17 * q, base - 42 * q)], _tone(coat, 0.75), 8 * q)
        s.oval(x + a * 17 * q, base - 41 * q, 3.6 * q, 3.6 * q, skin)
    s.poly([(x - 14 * q, base - 80 * q), (x + 14 * q, base - 80 * q), (x + 16 * q, base - 38 * q), (x - 16 * q, base - 38 * q)], coat)
    s.oval(x, base - 90 * q, 7 * q, 9 * q, skin)
    if hood:
        s.oval(x, base - 90 * q, 12 * q, 14 * q, _tone(coat, 0.9))
        s.oval(x, base - 88 * q, 7 * q, 9 * q, INK)
    if hat:
        s.oval(x, base - 96 * q, 19 * q, 4 * q, hat)
        s.box(x - 8 * q, base - 107 * q, x + 8 * q, base - 96 * q, 4, hat)
        s.line([(x - 8 * q, base - 97.5 * q), (x + 8 * q, base - 97.5 * q)], _tone(hat, 0.5), 2 * q)
    return (x - 17 * q, base - 41 * q), (x + 17 * q, base - 41 * q)


def ox(s, x, y, q=1.0, color=(196, 188, 174), flip=False):
    """An ox seen from the side, its hooves at y."""
    f = -1 if flip else 1
    P = lambda *a: [(x + f * u * q, y - v * q) for u, v in a]
    dark = _tone(color, 0.6)
    for u in (-70, -48, 44, 64):
        s.line(P((u, 60), (u, 4)), dark if u in (-48, 64) else color, 15 * q)
        s.line(P((u, 5), (u + 4, 3)), INK, 13 * q)
    s.poly(P((-88, 118), (-60, 128), (30, 124), (66, 136), (92, 120), (86, 62), (40, 44), (-50, 46), (-84, 62)), color)
    s.poly(P((-88, 118), (-84, 62), (-50, 46), (40, 44), (86, 62), (40, 60), (-50, 62)), dark)
    s.line(P((-88, 114), (-98, 60)), dark, 6 * q)
    s.poly(P((74, 134), (104, 138), (138, 100), (128, 86), (110, 92), (84, 84)), color)
    s.oval(x + f * 134 * q, y - 92 * q, 11 * q, 9 * q, _tone(color, 0.7))
    s.oval(x + f * 114 * q, y - 118 * q, 4 * q, 4 * q, INK)
    s.line(P((98, 136), (88, 150), (100, 172)), BONE, 8 * q)
    s.line(P((108, 134), (124, 148), (118, 172)), BONE, 8 * q)


def wheel(s, x, y, r, squash=1.0):
    """The painted wheel of a Sarchi oxcart."""
    s.oval(x, y, r * squash, r, INK)
    s.oval(x, y, r * squash * 0.95, r * 0.95, (196, 74, 30))
    s.oval(x, y, r * squash * 0.82, r * 0.82, (226, 178, 62))
    for k in range(16):
        a, b, c = (math.tau * (k + v) / 16 for v in (0, 0.5, 1))
        P = lambda t, m: (x + math.cos(t) * r * m * squash, y + math.sin(t) * r * m)
        s.poly([P(a, 0.3), P(b, 0.8), P(c, 0.3)], (190, 40, 34) if k % 2 else (36, 92, 120))
    s.oval(x, y, r * squash * 0.34, r * 0.34, (232, 222, 190))
    s.oval(x, y, r * squash * 0.22, r * 0.22, (36, 110, 74))
    s.oval(x, y, r * squash * 0.1, r * 0.1, INK)


def barrel(s, x, y, w, h):
    s.poly([(x - w * 0.42, y - h), (x + w * 0.42, y - h), (x + w * 0.5, y - h / 2), (x + w * 0.42, y), (x - w * 0.42, y), (x - w * 0.5, y - h / 2)], WOOD)
    for k in (-0.24, 0, 0.24):
        s.line([(x + k * w, y - h), (x + k * w * 1.15, y - h / 2), (x + k * w, y)], WOOD_DARK, 2)
    for v in (0.14, 0.86):
        s.line([(x - w * 0.45, y - h * v), (x + w * 0.45, y - h * v)], IRON, 7)
    s.oval(x, y - h, w * 0.42, h * 0.09, WOOD_LIGHT, WOOD_DARK, 2)


# --- Sotanos -------------------------------------------------------------------------------------------------------------

@scene
def altar_roto():
    """A massive stone block broken in two: the halves lean away from a wide gap, small candles stand on top."""
    s = cellar(300)
    s.oval(384, 410, 300, 20, (14, 11, 10))
    top = _tone(STONE_LIGHT, 0.95)
    for sg in (-1, 1):
        P = lambda *q: [(384 + sg * (u + 26), v + (u - 100) * -0.13) for u, v in q]
        s.poly(P((0, 250), (30, 290), (10, 330), (26, 392), (232, 404), (232, 250)), STONE)
        s.poly(P((186, 250), (232, 250), (232, 404), (186, 402)), _tone(STONE, 0.65))
        s.poly(P((-6, 206), (14, 226), (2, 252), (254, 252), (254, 214), (240, 206)), top)
        for u in (60, 120):
            s.line(P((u, 262), (u + 4, 392)), _tone(STONE, 0.7), 4)
    for x, y, z in ((372, 404, 22), (398, 400, 17), (350, 412, 14), (424, 412, 15)):
        rock(s, x, y, z, z, STONE_LIGHT, False)
    for x, y, h in ((186, 230, 40), (236, 222, 58), (288, 214, 34), (486, 216, 52), (552, 226, 36)):
        s.line([(x - 4, y), (x - 5, y + 34)], (20, 17, 20), 9)
        candle(s, x, y, h, 9, (24, 20, 25))
    return s.done()


@scene
def caja_abuelo():
    s = cellar(292)
    s.oval(400, 390, 210, 18, (16, 12, 10))
    s.poly([(214, 232), (566, 232), (584, 262), (584, 386), (214, 386)], WOOD)
    s.box(214, 252, 584, 388, 6, WOOD, WOOD_DARK, 4)
    s.poly([(204, 250), (222, 178), (260, 156), (540, 156), (578, 178), (596, 250)], WOOD_LIGHT)
    s.poly([(204, 250), (212, 214), (588, 214), (596, 250)], _tone(WOOD_LIGHT, 0.8))
    for x in (262, 536):
        s.line([(x, 160), (x, 386)], IRON_DARK, 18)
    s.box(364, 232, 436, 262, 4, IRON)
    s.d.arc([380 * K, 244 * K, 420 * K, 292 * K], 180, 360, fill=IRON_LIGHT, width=8 * K)
    s.box(370, 270, 430, 322, 8, BRASS, BRASS_DARK, 3)
    s.oval(400, 290, 6, 7, INK)
    s.line([(400, 292), (400, 308)], INK, 5)
    lantern(s, 140, 384, 1.3)
    return s.done()


@scene
def pozo_seco():
    s = cellar(270)
    s.box(276, 270, 492, 400, 10, STONE)
    for i, y in enumerate(range(300, 400, 30)):
        for x in range(262 + (i % 2) * 26, 520, 52):
            s.box(x, y, x + 48, y + 27, 6, STONE_LIGHT if (x + i) % 3 else STONE)
    s.oval(384, 292, 134, 44, STONE_LIGHT, STONE_DARK, 3)
    s.oval(384, 294, 104, 31, INK)
    s.glow(384, 304, 60, (150, 110, 30), 26)
    s.oval(392, 304, 12, 6, (255, 222, 120))
    for x in (258, 510):
        s.line([(x, 316), (x, 96)], WOOD, 16)
    s.line([(236, 98), (532, 98)], WOOD_LIGHT, 20)
    s.line([(340, 104), (344, 180), (336, 206)], (176, 144, 92), 7)
    s.poly([(306, 206), (368, 206), (360, 256), (314, 256)], WOOD_LIGHT)
    s.line([(308, 222), (366, 222)], IRON, 6)
    return s.done()


@scene
def arbol_amarillo():
    s = cellar(306, (0.5, 0.3), (74, 60, 16))
    s.line([(388, 380), (380, 280), (396, 190)], (112, 78, 50), 44)
    for a, b in (((384, 260), (270, 150)), ((392, 220), (500, 130)), ((394, 200), (390, 90)), ((384, 250), (330, 110)), ((392, 230), (450, 96))):
        s.line([a, b], (112, 78, 50), 15)
    for u in (-90, -44, 50, 96):
        s.line([(386, 366), (386 + u, 398)], (112, 78, 50), 15)
    r = random.Random(3)
    for _ in range(330):
        a, m = r.random() * math.tau, r.random() ** 0.6
        x, y = 388 + math.cos(a) * 190 * m, 128 + math.sin(a) * 92 * m
        s.oval(x, y, r.randint(6, 14), r.randint(5, 11), r.choice([(242, 196, 34), (255, 222, 80), (206, 150, 20)]))
    for _ in range(90):
        s.oval(r.gauss(388, 150), r.randint(330, 420), 6, 3, (236, 190, 40))
    return s.done()


@scene
def radio_vieja():
    s = cellar(300)
    table(s, 100, 668, 370)
    s.glow(384, 220, 230, (80, 50, 18))
    s.box(212, 122, 556, 350, 60, WOOD_DARK)
    s.box(218, 126, 550, 344, 56, WOOD)
    s.box(236, 146, 532, 236, 34, (164, 130, 84))
    for x in range(250, 530, 12):
        s.line([(x, 150), (x, 232)], (112, 82, 50), 2)
    s.box(300, 140, 312, 238, 3, WOOD_LIGHT)
    s.box(456, 140, 468, 238, 3, WOOD_LIGHT)
    s.box(294, 256, 474, 318, 8, (255, 206, 104), BRASS_DARK, 4)
    for x in range(310, 466, 13):
        s.line([(x, 268), (x, 282 if x % 2 else 290)], (120, 60, 20), 2)
    s.line([(402, 262), (402, 312)], (190, 30, 20), 4)
    for x in (260, 508):
        s.oval(x, 290, 22, 22, BRASS_DARK)
        s.oval(x, 288, 17, 17, BRASS_LIGHT)
    return s.done()


@scene
def sacos_de_cafe():
    s = cellar(286)
    sack, lit = (150, 116, 70), (190, 152, 96)
    for x, y in ((250, 392), (400, 396), (556, 392), (324, 312), (478, 314), (400, 236)):
        s.poly([(x - 82, y - 14), (x - 76, y - 70), (x - 52, y - 84), (x + 46, y - 84), (x + 70, y - 70), (x + 82, y - 16), (x + 60, y), (x - 62, y)], _tone(sack, 0.5))
        s.poly([(x - 76, y - 18), (x - 70, y - 66), (x - 50, y - 78), (x + 44, y - 78), (x + 64, y - 66), (x + 74, y - 20), (x + 56, y - 6), (x - 58, y - 6)], sack)
        s.line([(x - 50, y - 70), (x + 44, y - 70)], lit, 10)
        for a in (-1, 1):
            s.poly([(x + a * 66, y - 66), (x + a * 92, y - 88), (x + a * 84, y - 58)], lit)
        for k in (-40, -14, 14, 40):
            s.line([(x + k, y - 62), (x + k * 1.2, y - 12)], _tone(sack, 0.82), 3)
    r = random.Random(4)
    s.poly([(270, 340), (322, 352), (300, 392), (252, 384)], (30, 16, 10))
    for _ in range(420):
        t = r.random()
        x, y = r.gauss(270 - 90 * t, 16 + 52 * t), 356 + 60 * t + r.randint(-6, 8)
        s.oval(x, y, 6, 4, r.choice([(74, 40, 22), (50, 26, 16), (106, 62, 36)]))
    return s.done()


@scene
def trapiche_viejo():
    s = cellar(300, (0.5, 0.4))
    for x in (196, 572):
        s.box(x - 20, 60, x + 20, 392, 4, WOOD_DARK)
    s.box(166, 70, 602, 108, 5, WOOD)
    s.box(166, 330, 602, 372, 5, WOOD)
    for x, h in ((290, 100), (384, 84), (478, 100)):
        s.box(x - 42, h, x + 42, 334, 14, WOOD_LIGHT, WOOD_DARK, 4)
        for y in range(int(h) + 16, 334, 22):
            s.line([(x - 38, y), (x + 38, y)], WOOD, 5)
        for k in range(-3, 4):
            s.box(x + k * 12 - 4, 176, x + k * 12 + 4, 214, 2, WOOD_DARK)
    s.box(368, 20, 400, 90, 4, WOOD)
    for y, a in ((262, -20), (276, 10), (290, 26)):
        s.line([(60, y + a), (300, y), (700, y - a)], (176, 160, 84), 9)
    wheel_c = (660, 250)
    s.oval(*wheel_c, 88, 88, None, WOOD_DARK, 18)
    for k in range(4):
        a = k * math.pi / 4 + 0.2
        s.line([(660 - math.cos(a) * 80, 250 - math.sin(a) * 80), (660 + math.cos(a) * 80, 250 + math.sin(a) * 80)], WOOD, 9)
    return s.done()


@scene
def tinajas_de_guaro():
    s = cellar(286)
    for x, q in ((150, 0.86), (620, 0.88), (300, 1.04), (468, 1.0)):
        y = 392
        s.oval(x, y, 84 * q, 12, (16, 12, 10))
        s.oval(x, y - 90 * q, 86 * q, 92 * q, CLAY_DARK)
        s.oval(x - 6 * q, y - 94 * q, 78 * q, 86 * q, CLAY)
        s.glow(x - 30 * q, y - 122 * q, 62 * q, (70, 44, 26), 24 * q)
        s.box(x - 40 * q, y - 202 * q, x + 40 * q, y - 168 * q, 8, CLAY)
        for a in range(-4, 5):
            s.line([(x + a * 9 * q, y - 196 * q), (x + a * 13 * q, y - 236 * q + abs(a) * 5)], (206, 180, 110), 9 * q)
        s.line([(x - 40 * q, y - 192 * q), (x + 40 * q, y - 192 * q)], (120, 84, 44), 7)
    s.oval(390, 414, 130, 12, (92, 74, 52))
    return s.done()


def saint(s, x, y, h, robe, face=(182, 146, 110)):
    q = h / 100
    s.poly([(x - 10 * q, y - 74 * q), (x + 10 * q, y - 74 * q), (x + 21 * q, y), (x - 21 * q, y)], robe)
    s.poly([(x - 10 * q, y - 74 * q), (x - 2 * q, y - 74 * q), (x - 8 * q, y), (x - 21 * q, y)], _tone(robe, 0.65))
    s.oval(x, y - 84 * q, 8 * q, 11 * q, face)
    s.oval(x, y - 52 * q, 8 * q, 6 * q, face)
    s.d.arc([(x - 17 * q) * K, (y - 104 * q) * K, (x + 17 * q) * K, (y - 68 * q) * K], 150, 390, fill=BRASS_LIGHT, width=int(3 * q) * K)


@scene
def nicho_de_santos():
    s = cellar(420, (0.5, 0.5))
    s.box(196, 40, 572, 392, 160, STONE_LIGHT)
    s.box(218, 62, 550, 392, 140, (26, 20, 20))
    s.glow(384, 250, 170, (92, 58, 22))
    s.box(180, 330, 588, 432, 4, (150, 136, 112))
    s.poly([(196, 322), (572, 322), (588, 344), (180, 344)], (222, 210, 182))
    for x in range(190, 580, 32):
        s.oval(x + 12, 386, 9, 30, (208, 196, 166))
    saint(s, 384, 324, 190, (76, 96, 130))
    saint(s, 288, 326, 140, (140, 62, 48))
    saint(s, 480, 326, 146, (112, 92, 54))
    for x, h in ((336, 30), (432, 24), (246, 18), (526, 28)):
        candle(s, x, 336, h, 8, (232, 218, 180))
    return s.done()


@scene
def ropero_de_la_abuela():
    s = cellar(330)
    s.box(252, 30, 516, 396, 8, WOOD_DARK)
    s.box(262, 52, 506, 384, 4, WOOD)
    s.poly([(236, 52), (300, 24), (384, 6), (468, 24), (532, 52)], WOOD_LIGHT)
    s.line([(384, 56), (384, 382)], WOOD_DARK, 4)
    s.oval(384, 190, 74, 112, BRASS_DARK)
    s.oval(384, 190, 62, 100, (112, 124, 124))
    s.poly([(344, 236), (404, 106), (428, 122), (372, 270)], (176, 186, 180))
    for x in (296, 472):
        s.box(x - 20, 80, x + 20, 356, 5, _tone(WOOD, 0.75), WOOD_LIGHT, 2)
    s.oval(456, 300, 7, 7, BRASS_LIGHT)
    s.line([(456, 306), (456, 318)], INK, 4)
    for x in (274, 494):
        s.box(x - 12, 384, x + 12, 410, 3, WOOD_DARK)
    return s.done()


@scene
def libreta_de_deudas():
    s = cellar(200, (0.5, 0.6))
    s.poly([(0, 210), (W, 210), (W, H), (0, H)], WOOD_DARK)
    for y in (250, 310, 380):
        s.line([(0, y), (W, y)], _tone(WOOD_DARK, 0.7), 3)
    s.glow(384, 300, 260, (90, 56, 22))
    s.poly([(170, 226), (384, 238), (598, 226), (660, 396), (384, 412), (108, 396)], (74, 34, 22))
    s.poly([(186, 218), (380, 232), (380, 398), (128, 384)], (216, 194, 146))
    s.poly([(582, 218), (388, 232), (388, 398), (640, 384)], (226, 206, 160))
    for k in range(9):
        y = 246 + k * 15
        s.line([(184 - k * 5, y - 4), (364, y + 4)], (110, 90, 66), 2)
        s.line([(406, y + 4), (586 + k * 5, y - 4)], (110, 90, 66), 2)
    r = random.Random(8)
    for x, y, z in ((540, 340, 26), (572, 362, 12), (506, 322, 9), (250, 356, 15), (556, 312, 7)):
        s.oval(x, y, z, z * 0.6, (128, 14, 14))
    s.line([(440, 346), (470, 334), (486, 350), (520, 336)], (128, 14, 14), 5)
    s.box(664, 244, 720, 300, 12, (30, 34, 44))
    s.oval(692, 246, 20, 7, INK)
    s.line([(694, 246), (738, 120)], (230, 222, 204), 5)
    s.poly([(708, 200), (724, 110), (756, 84), (746, 150)], (222, 214, 196))
    return s.done()


@scene
def carreta_pintada():
    s = cellar(318)
    s.poly([(250, 196), (640, 196), (656, 262), (262, 262)], (188, 62, 34))
    s.line([(252, 200), (640, 200)], (240, 196, 84), 9)
    for x in range(280, 640, 44):
        s.oval(x, 230, 13, 13, (240, 196, 84))
        s.oval(x, 230, 7, 7, (38, 106, 76))
    for x in range(260, 640, 32):
        s.line([(x, 196), (x - 4, 150)], (188, 62, 34), 7)
    s.line([(270, 262), (40, 330)], (206, 120, 44), 16)
    s.oval(450, 408, 210, 14, (14, 11, 10))
    wheel(s, 450, 286, 116)
    return s.done()


@scene
def pila_de_lavar():
    s = cellar(300)
    c = (128, 126, 118)
    s.box(150, 256, 618, 414, 6, _tone(c, 0.7))
    s.poly([(196, 196), (572, 196), (626, 262), (142, 262)], _tone(c, 1.2))
    s.poly([(226, 206), (440, 206), (458, 252), (186, 252)], (22, 34, 40))
    s.glow(324, 230, 70, (60, 84, 88), 26)
    s.oval(324, 229, 40, 21, (120, 150, 156))  # a pale face looking up from under the water
    s.oval(324, 229, 34, 17, (150, 178, 180))
    for x in (312, 337):
        s.oval(x, 225, 6, 4, (20, 28, 34))
    s.oval(324, 237, 7, 3, (20, 28, 34))
    s.poly([(284, 220), (268, 246), (292, 250), (290, 232)], (30, 40, 46))
    s.poly([(364, 220), (382, 246), (356, 250), (358, 232)], (30, 40, 46))
    s.poly([(470, 206), (560, 206), (596, 252), (482, 252)], c)
    for k in range(6):
        s.line([(474 + k * 2, 212 + k * 7), (564 + k * 6, 212 + k * 7)], _tone(c, 0.6), 3)
    s.line([(250, 60), (250, 128), (306, 128), (322, 136), (322, 158)], IRON_LIGHT, 13)
    s.oval(282, 108, 16, 6, BRASS)
    s.line([(282, 110), (282, 126)], BRASS, 7)
    return s.done()


@scene
def horno_de_lena():
    s = cellar(310, (0.42, 0.6), (90, 44, 14))
    s.box(120, 300, 560, 410, 8, STONE)
    s.d.chord([144 * K, 110 * K, 536 * K, 500 * K], 180, 360, fill=CLAY_DARK)
    s.d.chord([150 * K, 118 * K, 516 * K, 494 * K], 180, 360, fill=CLAY)
    s.oval(280, 200, 70, 50, CLAY_LIGHT)
    s.box(100, 304, 580, 416, 8, STONE, STONE_DARK, 3)
    s.oval(340, 268, 76, 62, (46, 20, 14))
    s.d.rectangle([250 * K, 304 * K, 430 * K, 340 * K], fill=STONE)
    s.glow(340, 286, 130, (190, 70, 16), 80)
    r = random.Random(5)
    for _ in range(46):
        s.oval(r.randint(282, 398), r.randint(276, 302), r.randint(6, 12), 7, r.choice([EMBER, LAVA, (130, 28, 14)]))
    for i, (x, y) in enumerate(((624, 402), (672, 402), (720, 402), (648, 366), (696, 366), (672, 330))):
        s.oval(x, y, 25, 20, WOOD_DARK)
        s.oval(x, y, 21, 16, WOOD_LIGHT)
        s.oval(x, y, 10, 8, WOOD, WOOD_DARK, 1)
    return s.done()


HAT = (44, 34, 28)


def abuelo(s, x, y, q, skin=(176, 124, 86), coat=(52, 40, 34), eyes=INK, hair=(170, 166, 158)):
    """Bust of the grandfather: wide hat, thick grey mustache, no beard. (x, y) is the chin."""
    s.poly([(x - 120 * q, y + 130 * q), (x - 92 * q, y + 34 * q), (x - 30 * q, y + 6 * q), (x + 30 * q, y + 6 * q), (x + 92 * q, y + 34 * q), (x + 120 * q, y + 130 * q)], coat)
    s.poly([(x - 26 * q, y + 8 * q), (x + 26 * q, y + 8 * q), (x, y + 74 * q)], (206, 196, 174))
    s.box(x - 20 * q, y - 24 * q, x + 20 * q, y + 18 * q, 8, _tone(skin, 0.75))
    s.oval(x, y - 44 * q, 40 * q, 50 * q, skin)
    for a in (-1, 1):
        s.box(x + a * 38 * q - 7 * q, y - 74 * q, x + a * 38 * q + 7 * q, y - 36 * q, 6, hair)
        s.oval(x + a * 16 * q, y - 54 * q, 8 * q, 3.4 * q, (206, 190, 168))
        s.oval(x + a * 16 * q, y - 54 * q, 3.4 * q, 3.4 * q, eyes)
        s.line([(x + a * 8 * q, y - 64 * q), (x + a * 27 * q, y - 67 * q)], hair, 6 * q)
    s.line([(x, y - 56 * q), (x + 3 * q, y - 34 * q), (x - 5 * q, y - 32 * q)], _tone(skin, 0.65), 5 * q)
    s.poly([(x - 34 * q, y - 14 * q), (x - 18 * q, y - 30 * q), (x, y - 26 * q), (x + 18 * q, y - 30 * q), (x + 34 * q, y - 14 * q), (x + 16 * q, y - 14 * q), (x, y - 18 * q), (x - 16 * q, y - 14 * q)], (196, 192, 184))
    s.oval(x, y - 78 * q, 100 * q, 17 * q, HAT)
    s.box(x - 44 * q, y - 138 * q, x + 44 * q, y - 76 * q, int(16 * q), _tone(HAT, 1.3))
    s.line([(x - 43 * q, y - 90 * q), (x + 43 * q, y - 90 * q)], (96, 54, 30), 9 * q)


@scene
def retrato_del_abuelo():
    s = cellar(431, (0.5, 0.45))
    s.box(228, 8, 540, 424, 6, BRASS_DARK)
    s.box(236, 16, 532, 416, 6, BRASS_LIGHT)
    s.box(254, 34, 514, 398, 4, BRASS, BRASS_DARK, 5)
    s.box(268, 48, 500, 384, 2, (58, 42, 28))
    s.glow(384, 190, 120, (50, 34, 16))
    keep = s.im.copy()
    abuelo(s, 384, 252, 1.12)
    cut = Image.new("L", s.im.size, 0)
    ImageDraw.Draw(cut).rectangle([268 * K, 48 * K, 500 * K, 384 * K], fill=255)
    s.im = Image.composite(s.im, keep, cut)
    s.d = ImageDraw.Draw(s.im)
    return s.done()


@scene
def campana_de_capilla():
    s = cellar(350, (0.5, 0.5))
    s.box(0, 40, W, 86, 4, WOOD)
    s.line([(0, 44), (W, 44)], WOOD_LIGHT, 4)
    s.box(352, 24, 416, 104, 4, IRON_DARK)
    bell(s, 384, 100, 1.0)
    s.line([(384, 320), (390, 370), (380, 432)], (186, 154, 100), 9)
    return s.done()


def cast_bell(s, prof, X):
    """A smooth round bell: `prof` is (half width, height) from top to mouth, X maps (u, v) to the canvas."""
    n = 44
    for k in range(n):
        a, b = -1 + 2 * k / n, -1 + 2 * (k + 1) / n + 0.02
        lit = math.exp(-((a - 0.25) / 0.28) ** 2) * 0.75 + math.exp(-((a + 0.72) / 0.2) ** 2) * 0.2 + 0.5 - 0.22 * a * a
        s.poly([X(a * u, v) for u, v in prof] + [X(b * u, v) for u, v in reversed(prof)], _tone(BRASS, lit))


def bell(s, x, y, q):
    """A bronze bell hanging from (x, y)."""
    X = lambda u, v: (x + u * q, y + v * q)
    s.line([X(0, -4), X(0, 20)], BRASS_DARK, 22 * q)
    s.oval(x, y + 6 * q, 20 * q, 14 * q, None, BRASS_DARK, 7)
    cast_bell(s, ((20, 14), (44, 18), (58, 32), (65, 56), (69, 90), (76, 130), (90, 160), (114, 190)), X)
    for v, u in ((60, 65), (68, 66), (146, 82), (154, 86)):
        s.d.arc([(x - u * q) * K, (y + (v - 9) * q) * K, (x + u * q) * K, (y + (v + 9) * q) * K], 0, 180, fill=BRASS_DARK, width=int(3 * q * K))
    s.oval(x, y + 192 * q, 114 * q, 17 * q, BRASS)
    s.oval(x, y + 195 * q, 98 * q, 11 * q, (30, 18, 12))
    s.oval(x, y + 206 * q, 17 * q, 17 * q, BRASS_DARK)


@scene
def hongos_de_luz():
    s = cellar(330, (0.5, 0.5), (16, 50, 24))
    s.line([(-20, 150), (W + 20, 250)], WOOD_DARK, 58)
    s.line([(-20, 136), (W + 20, 236)], WOOD, 24)
    s.line([(150, 432), (210, 150)], WOOD_DARK, 46)
    for x, y, q in ((250, 166, 1.2), (330, 176, 0.8), (396, 186, 1.5), (490, 198, 1.0), (560, 206, 1.35), (120, 146, 0.9), (640, 220, 0.8), (188, 290, 0.9), (176, 350, 1.1)):
        s.glow(x, y - 40 * q, 100 * q, (24, 92, 44))
        s.line([(x, y), (x + 3, y - 36 * q)], (190, 220, 170), 11 * q)
        s.oval(x + 3, y - 40 * q, 30 * q, 15 * q, (150, 240, 160))
        s.oval(x + 3, y - 34 * q, 27 * q, 7 * q, (84, 170, 104))
        s.oval(x - 5, y - 45 * q, 11 * q, 5 * q, (226, 255, 214))
    r = random.Random(9)
    for _ in range(26):
        x, y = r.randint(40, W - 40), r.randint(40, 400)
        s.glow(x, y, 14, (110, 150, 40))
        s.oval(x, y, 2, 2, (240, 255, 170))
    return s.done()


@scene
def grieta_que_susurra():
    s = cellar(380, (0.5, 0.5), (44, 40, 38))
    c = [(380, -10), (396, 40), (372, 84), (402, 136), (376, 190), (408, 240), (380, 290), (400, 336), (388, 392)]
    w = [30, 40, 46, 58, 66, 62, 52, 40, 22]
    s.poly([(x - k - 7, y) for (x, y), k in zip(c, w)] + [(x + k + 7, y) for (x, y), k in reversed(list(zip(c, w)))], _tone(STONE_LIGHT, 0.9))
    s.poly([(x - k, y) for (x, y), k in zip(c, w)] + [(x + k, y) for (x, y), k in reversed(list(zip(c, w)))], (5, 6, 9))
    for pts in (((430, 130), (478, 108), (520, 118), (570, 84)), ((340, 190), (296, 206), (262, 190), (206, 220)), ((440, 246), (492, 270), (530, 262), (590, 300)), ((352, 90), (310, 62), (270, 70))):
        s.line(pts, INK, 7)
    for x, y, z in ((330, 398, 17), (440, 404, 21), (470, 394, 12), (300, 410, 12)):
        rock(s, x, y, z, z, STONE, False)
    for y in (150, 220):
        s.add(lambda d: d.line([(388 * K, y * K), (440 * K, (y - 12) * K), (500 * K, (y + 8) * K), (580 * K, (y - 14) * K)], fill=(40, 54, 62), width=18 * K), 10)
    return s.done()


@scene
def tumba_del_perro():
    s = cellar(290)
    s.oval(384, 392, 240, 44, (58, 40, 26))
    s.oval(384, 378, 200, 34, (92, 64, 40))
    s.box(368, 70, 400, 384, 3, WOOD_LIGHT, WOOD_DARK, 3)
    s.box(276, 128, 492, 160, 3, WOOD_LIGHT, WOOD_DARK, 3)
    red = (168, 34, 28)
    s.oval(384, 206, 74, 62, None, _tone(red, 0.45), 27)
    s.oval(384, 206, 72, 60, None, red, 21)
    s.box(352, 128, 416, 160, 3, WOOD_LIGHT)
    for a in range(20, 170, 25):
        s.oval(384 + math.cos(math.radians(a)) * 62, 206 + math.sin(math.radians(a)) * 50, 4, 4, BRASS_LIGHT)
    s.box(300, 186, 330, 222, 4, None, BRASS_LIGHT, 6)
    s.oval(384, 290, 25, 25, BRASS_LIGHT, BRASS_DARK, 4)
    s.oval(384, 268, 7, 7, None, BRASS_DARK, 4)
    for x, c in ((210, (236, 200, 70)), (244, (222, 222, 214)), (520, (222, 222, 214)), (556, (236, 200, 70)), (590, (196, 80, 120))):
        s.line([(x, 398), (x, 368)], LEAF, 5)
        s.oval(x, 362, 11, 9, c)
    return s.done()


@scene
def estante_de_botica():
    s = cellar(431, (0.5, 0.5))
    s.box(120, 14, 648, 424, 4, WOOD_DARK)
    r = random.Random(12)
    C = [(60, 130, 90), (176, 104, 34), (60, 98, 150), (156, 48, 40), (120, 70, 130), (190, 170, 90)]
    for y in (140, 266, 392):
        s.box(130, y - 112, 638, y, 2, (30, 20, 16))
        s.glow(384, y - 40, 230, (62, 40, 18), 60)
        x = 152
        while x < 610:
            w, h, c = r.choice([30, 38, 46]), r.randint(56, 92), r.choice(C)
            s.box(x, y - h, x + w, y - 2, 8, _tone(c, 0.7))
            s.box(x + 3, y - h * 0.8, x + w - 3, y - 4, 6, c)
            s.box(x + w * 0.3, y - h - 14, x + w * 0.7, y - h + 4, 2, (150, 110, 66))
            s.box(x + 4, y - h * 0.55, x + w - 4, y - h * 0.2, 2, (222, 206, 164))
            s.line([(x + 6, y - h + 10), (x + 6, y - 14)], tuple(min(255, v + 90) for v in c), 3)
            x += w + r.randint(6, 14)
        s.box(120, y, 648, y + 14, 2, WOOD_LIGHT)
    return s.done()


@scene
def caminante_perdido():
    s = cellar(310, (0.55, 0.5))
    a, b = person(s, 384, 408, 350, (150, 128, 92), None, (150, 102, 70), trousers=(66, 54, 44))
    s.oval(384, 72, 72, 15, (190, 156, 92))
    s.poly([(352, 72), (358, 34), (410, 30), (418, 72)], (206, 172, 104))
    s.poly([(436, 62), (456, 76), (420, 84)], (40, 30, 24))
    for x, y in ((362, 190), (400, 230), (380, 262)):
        s.poly([(x, y), (x + 16, y + 6), (x + 5, y + 22)], (90, 70, 50))
    lantern(s, b[0] + 6, b[1] + 100, 1.05)
    return s.done()


@scene
def mercado_clandestino():
    s = cellar(270, (0.5, 0.65))
    c = (54, 46, 52)
    s.poly([(280, 330), (300, 190), (340, 130), (428, 130), (468, 190), (488, 330)], c)
    s.oval(384, 116, 52, 62, c)
    s.oval(384, 124, 32, 42, (8, 6, 8))
    s.poly([(270, 340), (320, 268), (448, 268), (498, 340)], _tone(c, 0.7))
    s.oval(330, 290, 14, 10, (140, 98, 70))
    s.oval(438, 290, 14, 10, (140, 98, 70))
    for x, q, col in ((170, 1.1, (124, 56, 44)), (598, 1.1, (60, 84, 96)), (478, 0.8, (138, 112, 62))):
        s.oval(x, 372, 84 * q, 46 * q, _tone(col, 0.6))
        s.oval(x, 366, 78 * q, 42 * q, col)
        s.poly([(x - 14, 332), (x - 34, 296), (x, 320), (x + 34, 296), (x + 14, 332)], _tone(col, 1.2))
        s.line([(x - 18, 332), (x + 18, 332)], _tone(col, 0.5), 8)
    candle(s, 340, 404, 56, 11, (230, 212, 168))
    return s.done()


@scene
def vision_del_abuelo():
    s = cellar(330, (0.5, 0.4), (30, 46, 60))
    s.glow(384, 200, 280, (44, 70, 84), 220)
    abuelo(s, 384, 196, 1.15, skin=(150, 160, 156), coat=(66, 84, 92))
    coat = (44, 60, 70)
    s.poly([(236, 440), (252, 280), (300, 226), (468, 226), (516, 280), (532, 440)], coat)
    s.poly([(352, 214), (416, 214), (404, 300), (384, 320), (364, 300)], (22, 30, 38))
    s.poly([(340, 216), (372, 204), (384, 226), (396, 204), (428, 216), (392, 246), (376, 246)], (110, 34, 34))
    s.line([(344, 222), (376, 330), (376, 440)], (24, 32, 40), 7)
    s.line([(424, 222), (392, 330), (392, 440)], (24, 32, 40), 7)
    s.line([(278, 262), (250, 336), (330, 352)], _tone(coat, 1.35), 34)
    s.line([(490, 262), (520, 336), (446, 352)], _tone(coat, 1.35), 34)
    for k in range(4):  # the coiled whip, hanging from his fist
        s.oval(400 + k * 2, 366, 84 - k * 9, 50 - k * 7, None, (150, 88, 44) if k % 2 else (104, 58, 28), 8)
    s.line([(446, 352), (560, 214)], (150, 88, 44), 15)
    s.oval(336, 352, 18, 14, (150, 160, 156))
    s.oval(442, 352, 18, 14, (150, 160, 156))
    s.mist(410, 80, (50, 70, 78), 8)
    return s.done()


@scene
def mesa_de_domino():
    s = cellar(250, (0.5, 0.4))
    for x, y in ((120, 330), (648, 330)):
        sg = 1 if x < 384 else -1
        s.box(x - 12, y - 170, x + 12, y + 100, 4, WOOD_DARK)
        s.poly([(x, y - 20), (x + sg * 90, y - 30), (x + sg * 96, y - 6), (x, y + 6)], WOOD)
        for v in (150, 116, 82):
            s.line([(x, y - v), (x + sg * 34, y - v - 10)], WOOD_LIGHT, 12)
        s.line([(x + sg * 36, y - 176), (x + sg * 36, y - 30)], WOOD, 14)
    for x in (300, 420):
        s.box(x, 110, x + 74, 126, 4, WOOD_LIGHT)
        s.box(x, 140, x + 74, 154, 4, WOOD)
        for u in (4, 70):
            s.line([(x + u, 104), (x + u, 220)], WOOD_DARK, 10)
    s.poly([(236, 206), (532, 206), (620, 372), (148, 372)], WOOD)
    s.box(148, 372, 620, 396, 3, WOOD_DARK)
    s.glow(384, 270, 220, (110, 74, 30), 90)
    def tile(x, y, w, h):
        s.box(x + 3, y + 4, x + w + 3, y + h + 4, 4, INK)
        s.box(x, y, x + w, y + h, 4, (236, 228, 204))
        if w > h:
            s.line([(x + w / 2, y + 3), (x + w / 2, y + h - 3)], INK, 2)
            for u in (0.16, 0.34, 0.66, 0.84):
                s.oval(x + w * u, y + h / 2, 4, 3, INK)
        else:
            s.line([(x + 3, y + h / 2), (x + w - 3, y + h / 2)], INK, 2)
            for v in (0.25, 0.75):
                s.oval(x + w / 2, y + h * v, 4, 3, INK)
    for x in (238, 306, 374, 442):
        tile(x, 276, 62, 30)
    tile(510, 262, 34, 52)
    tile(204, 262, 28, 52)
    tile(360, 330, 66, 32)
    s.line([(384, 0), (384, 40)], IRON, 5)
    s.poly([(330, 78), (356, 38), (412, 38), (438, 78)], (60, 84, 60))
    s.oval(384, 82, 26, 14, (255, 230, 160))
    s.glow(384, 90, 160, (100, 68, 26))
    return s.done()


def corridor(warm=(60, 40, 20)):
    """A stone corridor going away from us."""
    s = Scene((22, 18, 18), (26, 20, 18))
    s.poly([(0, 0), (300, 130), (300, 268), (0, H)], (48, 40, 36))
    s.poly([(W, 0), (468, 130), (468, 268), (W, H)], (48, 40, 36))
    s.poly([(0, H), (300, 268), (468, 268), (W, H)], (54, 44, 36))
    s.poly([(0, 0), (300, 130), (468, 130), (W, 0)], (28, 22, 22))
    for t in (0.12, 0.3, 0.5, 0.72, 1):
        x = 300 * (1 - t) if t < 1 else 0
        for a, b in (((x, 130 * (1 - t)), (x, 268 + (H - 268) * t)), ((W - x, 130 * (1 - t)), (W - x, 268 + (H - 268) * t))):
            s.line([a, b], (26, 20, 20), 3)
        s.line([(x, 268 + (H - 268) * t), (W - x, 268 + (H - 268) * t)], (30, 24, 22), 3)
    for v in (0.2, 0.4, 0.6, 0.8):
        s.line([(0, H * v), (300, 130 + 138 * v)], (28, 22, 22), 3)
        s.line([(W, H * v), (468, 130 + 138 * v)], (28, 22, 22), 3)
    s.box(300, 130, 468, 268, 60, (12, 10, 14))
    s.glow(384, 210, 260, warm, 160)
    return s


@scene
def llanto_en_el_pasillo():
    s = corridor((40, 50, 60))
    s.glow(384, 190, 170, (60, 78, 92), 170)
    s.poly([(352, 130), (416, 130), (424, 210), (466, 372), (302, 372), (344, 210)], (200, 208, 208))
    for x in (330, 360, 392, 424, 444):
        s.line([(384 + (x - 384) * 0.4, 190), (x, 366)], (140, 152, 158), 5)
    s.poly([(338, 190), (346, 82), (384, 58), (422, 82), (430, 190), (412, 206), (356, 206)], (22, 20, 26))
    s.oval(384, 108, 20, 26, (176, 178, 176))
    s.line([(350, 150), (366, 128), (378, 118)], (184, 192, 192), 13)
    s.line([(418, 150), (402, 128), (390, 118)], (184, 192, 192), 13)
    s.oval(384, 118, 17, 11, (170, 172, 170))
    s.mist(376, 60, (48, 58, 66), 7)
    return s.done()


@scene
def duendes_juguetones():
    s = cellar(300)
    def gnome(x, base, q, hat, coat, hand):
        s.poly([(x - 34 * q, base), (x - 26 * q, base - 64 * q), (x + 26 * q, base - 64 * q), (x + 34 * q, base)], coat)
        s.oval(x, base - 78 * q, 27 * q, 25 * q, (186, 130, 88))
        for a in (-1, 1):
            s.poly([(x + a * 24 * q, base - 84 * q), (x + a * 46 * q, base - 94 * q), (x + a * 26 * q, base - 68 * q)], (186, 130, 88))
            s.oval(x + a * 10 * q, base - 82 * q, 5 * q, 6 * q, (250, 236, 170))
            s.oval(x + a * 10 * q, base - 82 * q, 2.4 * q, 3 * q, INK)
        s.d.chord([(x - 15 * q) * K, (base - 82 * q) * K, (x + 15 * q) * K, (base - 58 * q) * K], 10, 170, fill=(90, 24, 20))
        s.oval(x, base - 73 * q, 6 * q, 5 * q, (206, 120, 90))
        s.oval(x, base - 98 * q, 62 * q, 10 * q, hat)
        s.poly([(x - 28 * q, base - 98 * q), (x - 18 * q, base - 128 * q), (x + 18 * q, base - 128 * q), (x + 28 * q, base - 98 * q)], _tone(hat, 1.2))
        s.line([(x + hand * 26 * q, base - 50 * q), (x + hand * 52 * q, base - 84 * q)], coat, 13 * q)
        s.oval(x + hand * 54 * q, base - 88 * q, 8 * q, 8 * q, (186, 130, 88))
    gnome(384, 330, 1.35, (176, 146, 84), (60, 96, 60), 1)
    gnome(170, 330, 1.15, (150, 116, 66), (138, 48, 38), -1)
    gnome(604, 330, 1.15, (164, 130, 74), (52, 74, 110), 1)
    for x in (276, 494):
        barrel(s, x, 410, 130, 160)
    barrel(s, 90, 420, 120, 110)
    barrel(s, 690, 420, 120, 110)
    return s.done()


@scene
def procesion_de_animas():
    s = corridor((40, 34, 24))
    for x, y, q in ((400, 262, 0.4), (366, 284, 0.55), (426, 306, 0.75), (330, 336, 1.0), (476, 372, 1.3), (246, 404, 1.6)):
        s.add(lambda d: d.polygon([((x + u * q) * K, (y + v * q) * K) for u, v in ((-10, -150), (12, -150), (34, 10), (-34, 10))], fill=(34, 44, 50)), 7)
        candle(s, x, y - 62 * q, 40 * q, 6 * q, (232, 218, 180))
    s.mist(400, 60, (34, 40, 44), 7)
    return s.done()


@scene
def vigas_inestables():
    s = corridor((70, 46, 22))
    for q in (0.5, 0.75, 1.1):
        x0, x1, y = 384 - 230 * q, 384 + 230 * q, 190 - 130 * q
        for x in (x0, x1):
            s.line([(x, y), (x, 240 + 190 * q)], WOOD_DARK, 30 * q)
        s.poly([(x0 - 30 * q, y - 18 * q), (384 - 10, y + 26 * q), (384 - 26, y + 60 * q), (x0 - 30 * q, y + 18 * q)], WOOD_LIGHT)
        s.poly([(x1 + 30 * q, y - 22 * q), (384 + 16, y + 34 * q), (384 + 2, y + 66 * q), (x1 + 30 * q, y + 16 * q)], WOOD)
        for u in (-12, 0, 12):
            s.line([(384 + u, y + 30 * q), (384 + u * 2, y + 74 * q)], WOOD_LIGHT, 4 * q)
    r = random.Random(2)
    for _ in range(46):
        x, y = r.gauss(384, 70), r.randint(110, 380)
        s.oval(x, y, r.randint(3, 9), r.randint(3, 8), STONE_LIGHT)
    s.add(lambda d: d.polygon([(330 * K, 80 * K), (440 * K, 80 * K), (520 * K, 400 * K), (250 * K, 400 * K)], fill=(52, 42, 30)), 26)
    return s.done()


@scene
def alambre_de_pua():
    """Three thin sagging wires with small barbs across a passage that goes back into the dark."""
    s = cellar(270, (0.5, 0.5))
    s.box(250, 60, 518, 300, 120, (12, 10, 10))
    s.d.rectangle([250 * K, 180 * K, 518 * K, 300 * K], fill=(12, 10, 10))
    s.glow(384, 330, 260, (74, 44, 18), 160)
    r = random.Random(3)
    for y0, sag in ((262, 26), (304, 34), (350, 22)):
        f = lambda x: y0 + sag * (1 - ((x - 384) / 330) ** 2) + 3 * math.sin(x / 23)
        s.line([(x, f(x)) for x in range(54, 716, 12)], (150, 84, 46), 5)
        s.line([(x, f(x) - 3) for x in range(54, 716, 12)], (206, 140, 92), 2)
        for x in range(84 + r.randint(0, 30), 700, 62):
            y = f(x)
            for _ in range(2):
                a = r.uniform(0.7, 2.4)
                s.line([(x - 13 * math.cos(a), y - 13 * math.sin(a)), (x + 13 * math.cos(a), y + 13 * math.sin(a))], (206, 140, 92), 3)
            s.oval(x, y, 5, 5, (120, 64, 36))
    for x in (44, 724):
        s.poly([(x - 20, 206), (x + 16, 196), (x + 22, 410), (x - 24, 410)], WOOD)
        s.line([(x + 10, 210), (x + 14, 404)], WOOD_DARK, 9)
    return s.done()


@scene
def escalera_resbalosa():
    s = Scene((20, 16, 16), (28, 24, 20))
    s.poly([(0, 0), (250, 70), (250, 250), (0, H)], (50, 44, 40))
    s.poly([(W, 0), (518, 70), (518, 250), (W, H)], (50, 44, 40))
    s.box(250, 60, 518, 300, 60, (8, 8, 10))
    for i in range(8):
        t = i / 7
        y, y2 = 190 + 230 * t ** 1.3, 190 + 230 * ((i + 1) / 7) ** 1.3
        half = 120 + 250 * t ** 1.2
        s.poly([(384 - half, y), (384 + half, y), (384 + half + 14, y + (y2 - y) * 0.55), (384 - half - 14, y + (y2 - y) * 0.55)], (108, 116, 88))
        s.poly([(384 - half - 14, y + (y2 - y) * 0.55), (384 + half + 14, y + (y2 - y) * 0.55), (384 + half + 14, y2), (384 - half - 14, y2)], (48, 46, 40))
        r = random.Random(i)
        for _ in range(9):
            x = 384 + r.uniform(-half, half) * 0.92
            s.oval(x, y + (y2 - y) * 0.3, 30 * (0.4 + t), 7 * (0.4 + t), (92, 150, 52))
            s.line([(x, y + (y2 - y) * 0.5), (x, y + (y2 - y) * 0.95)], (74, 124, 44), 7 * (0.4 + t))
    s.glow(384, 330, 230, (44, 48, 20), 130)
    return s.done()


@scene
def piso_hundido():
    s = cellar(200, (0.5, 0.5))
    for i in range(10):
        a, b = -160 + i * 110, -420 + i * 160
        s.poly([(384 + (a - 384) * 0.62, 200), (384 + (a + 106 - 384) * 0.62, 200), (b + 156, H), (b, H)], WOOD if i % 2 else _tone(WOOD, 0.82))
        s.line([(384 + (a - 384) * 0.62, 200), (b, H)], WOOD_DARK, 4)
    s.poly([(250, 262), (300, 248), (330, 262), (372, 240), (420, 256), (470, 244), (530, 270), (560, 320), (520, 352), (500, 390), (440, 372), (392, 398), (330, 372), (276, 384), (232, 330)], (10, 10, 14))
    for y in (316, 338, 358):
        s.line([(290, y), (370, y - 6), (440, y + 4), (506, y - 4)], (58, 92, 108), 5)
    s.glow(390, 336, 90, (24, 44, 54), 34)
    for x, y, a, b in ((300, 250, 318, 300), (420, 256, 408, 306), (470, 246, 486, 292), (330, 374, 344, 340), (440, 374, 430, 344)):
        s.line([(x, y), (a, b)], WOOD_LIGHT, 17)
    return s.done()


@scene
def pared_de_bahareque():
    """A mud wall, nothing else: swollen, rough, evenly lit; low on the right the mud has fallen off crooked, tied canes."""
    s = Scene((74, 52, 34), (58, 40, 26))
    mud = (134, 94, 58)
    r = random.Random(8)
    s.d.rectangle([0, 0, W * K, 360 * K], fill=_tone(mud, 0.84))
    s.add(lambda d: d.ellipse([90 * K, 60 * K, 420 * K, 330 * K], fill=(26, 18, 10)), 60)
    for _ in range(420):  # trowel marks, straw and damp
        x, y = r.randint(0, 768), r.randint(0, 356)
        s.oval(x, y, r.randint(8, 30), r.randint(4, 12), _tone(mud, r.uniform(0.7, 1.02)))
        if _ % 3 == 0:
            s.line([(x, y), (x + r.randint(-12, 12), y + r.randint(-7, 7))], (186, 154, 92), 2)
    hole = [(470, 196), (500, 160), (548, 172), (590, 138), (640, 158), (668, 210), (650, 262), (676, 316), (636, 352), (560, 350), (520, 330), (470, 340), (440, 296), (462, 250)]
    s.poly([(x - 7, y - 7) for x, y in hole], _tone(mud, 1.25))
    s.poly(hole, (24, 16, 11))
    for k, x in enumerate(range(470, 672, 27)):
        t = r.randint(-9, 9)
        lo, hi = (206, 336) if k in (0, 7) else (178, 346)
        s.line([(x, lo + r.randint(-8, 22)), (x + t, (lo + hi) / 2), (x + t / 2, hi - r.choice([0, 0, 60]))], r.choice([(150, 122, 70), (172, 142, 84), (126, 100, 58)]), 13)
    for y in (216, 296):
        s.line([(462, y), (560, y + 9), (660, y - 3)], (112, 86, 50), 12)
        for x in range(484, 660, 54):
            s.line([(x - 8, y - 9), (x + 8, y + 15)], (196, 170, 118), 4)
    for x, y, w, h in ((500, 186, 30, 20), (640, 190, 26, 30), (560, 340, 60, 20), (462, 314, 24, 26), (654, 330, 26, 22), (580, 160, 26, 14)):
        s.oval(x, y, w, h, _tone(mud, 0.85))
    s.d.rectangle([0, 360 * K, W * K, H * K], fill=(36, 27, 21))
    for _ in range(60):
        x = r.choice([r.randint(430, 710), r.randint(40, 720)])
        s.oval(x, r.randint(356, 414), r.randint(5, 26), r.randint(4, 14), _tone(mud, r.uniform(0.5, 1.0)))
    return s.done()


@scene
def corriente_negra():
    s = cellar(431, (0.5, 0.7), (50, 36, 20))
    for i in range(8):
        s.box(150 + i * 12, 110 + i * 40, 618 - i * 12 + i * 24, 150 + i * 40, 2, _tone(STONE, 0.75 + i * 0.05), STONE_DARK, 3)
    s.box(220, -10, 548, 118, 4, (6, 6, 8))
    lay = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(lay)
    for a, ph, w in ((0, 0.0, 60), (-1, 1.4, 44), (1, 2.6, 44), (-0.5, 3.6, 30), (0.6, 4.4, 30)):  # black smoke pouring down
        pts = [(384 + a * (30 + 180 * t) + math.sin(t * 7 + ph) * (14 + 40 * t), 30 + 400 * t) for t in [i / 40 for i in range(41)]]
        for i, (x, y) in enumerate(pts):
            z = w * (0.6 + i / 50)
            d.ellipse([x - z, y - z * 0.5, x + z, y + z * 0.5], fill=235)
    lay = lay.filter(ImageFilter.GaussianBlur(11)).resize(s.im.size, Image.BICUBIC)
    s.im = Image.composite(Image.new("RGB", s.im.size, (10, 9, 14)), s.im, lay)
    s.d = ImageDraw.Draw(s.im)
    for a, ph in ((-0.6, 0.4), (0.1, 1.8), (0.7, 3.0)):
        s.line([(384 + a * (30 + 180 * t) + math.sin(t * 7 + ph) * (10 + 34 * t), 60 + 350 * t) for t in [i / 30 for i in range(31)]], (58, 56, 70), 4)
    for x, y in ((90, 300), (170, 400), (610, 400), (690, 300)):
        s.box(x - 11, y - 52, x + 11, y, 3, (222, 206, 164))
        s.glow(x + (24 if x > 384 else -24), y - 62, 60, (96, 56, 18))
        sg = 1 if x > 384 else -1
        s.poly([(x - 5, y - 54), (x + 5, y - 56), (x + sg * 42, y - 74), (x + sg * 20, y - 58)], FLAME)
    return s.done()


@scene
def cepo_oxidado():
    s = cellar(210, (0.5, 0.65))
    r = random.Random(3)
    straw = [(176, 146, 78), (140, 112, 56), (206, 178, 104)]
    def hay(n, y0, y1):
        for _ in range(n):
            x, y = r.randint(40, W - 40), r.randint(y0, y1)
            s.line([(x, y), (x + r.randint(-46, 46), y + r.randint(-10, 10))], r.choice(straw), 4)
    hay(260, 250, 420)
    s.oval(384, 320, 200, 72, None, IRON_DARK, 26)
    s.oval(384, 316, 196, 68, None, (150, 80, 44), 17)
    for i in range(18):
        a = math.tau * (i + 0.5) / 18
        x, y = 384 + math.cos(a) * 190, 316 + math.sin(a) * 62
        lean = -math.cos(a) * 12
        up = 34 if math.sin(a) < 0 else 38
        s.poly([(x - 15, y + 5), (x + 15, y + 5), (x + lean, y - up)], (178, 104, 60))
        s.line([(x + lean, y - up + 5), (x, y)], (214, 150, 96), 3)
    s.oval(384, 320, 50, 18, (118, 66, 38), IRON_DARK, 3)
    s.line([(186, 320), (90, 320)], (150, 80, 44), 20)
    s.line([(582, 320), (680, 320)], (150, 80, 44), 20)
    hay(70, 340, 424)
    return s.done()


@scene
def barriles_sueltos():
    s = cellar(300)
    s.poly([(0, 190), (420, 190), (W, 400), (W, H), (0, H)], (72, 60, 50))
    s.line([(0, 190), (420, 190), (W, 400)], (120, 104, 84), 6)
    def drum(x, y, z):
        s.oval(x, y, z, z, WOOD_DARK)
        s.oval(x, y, z * 0.93, z * 0.93, IRON)
        s.oval(x, y, z * 0.84, z * 0.84, WOOD_LIGHT)
        for u in (-0.5, -0.18, 0.16, 0.48):
            v = math.sqrt(0.7 - u * u) * z
            s.line([(x + u * z, y - v), (x + u * z, y + v)], WOOD_DARK, 3)
        s.oval(x, y + z * 0.4, z * 0.12, z * 0.12, INK)
    for x, y in ((70, 136), (182, 136), (294, 136), (126, 42), (238, 42)):
        drum(x, y, 54)
    drum(500, 172, 56)
    drum(640, 300, 62)
    for k in range(3):
        s.line([(400 + k * 14, 120 + k * 18), (436 + k * 10, 128 + k * 18)], (150, 130, 104), 5)
    return s.done()


@scene
def vapor_de_cava():
    s = cellar(320, (0.5, 0.4), (36, 50, 14))
    for x, w, h in ((110, 170, 210), (650, 170, 210), (260, 140, 170), (510, 140, 170)):
        barrel(s, x, 380, w, h)
    s.poly([(330, 396), (430, 388), (432, 408), (332, 414)], (50, 96, 60))
    s.poly([(430, 392), (462, 392), (462, 402), (432, 404)], (50, 96, 60))
    s.oval(300, 412, 60, 9, (70, 30, 40))
    for x, y in ((180, 280), (330, 200), (470, 250), (600, 190), (384, 330), (120, 160), (680, 320)):
        s.add(lambda d: d.ellipse([(x - 120) * K, (y - 40) * K, (x + 120) * K, (y + 40) * K], fill=(66, 104, 24)), 26)
    return s.done()


# --- Bosque --------------------------------------------------------------------------------------------------------------

def trunk(s, x, w0, w1, top=-10, base=400, color=(78, 58, 40), roots=True, moss=True):
    s.poly([(x - w1, top), (x + w1, top), (x + w0 * 0.9, base - 90), (x + w0, base), (x - w0, base), (x - w0 * 0.9, base - 90)], color)
    s.poly([(x + w1 * 0.3, top), (x + w1, top), (x + w0 * 0.9, base - 90), (x + w0, base), (x + w0 * 0.4, base)], _tone(color, 0.6))
    r = random.Random(int(x))
    for _ in range(16):
        u = r.uniform(-0.8, 0.8)
        y = r.randint(int(top) + 10, base - 60)
        s.line([(x + u * w1, y), (x + u * w1 * 1.05, y + r.randint(20, 60))], _tone(color, 0.5), 4)
    if roots:
        for a in (-1, 1):
            for v, z in ((1.9, 24), (1.4, 26)):
                s.line([(x + a * w0 * 0.6, base - 50), (x + a * w0 * 1.1, base - 14), (x + a * w0 * v, base + 12)], color, z)
    if moss:
        for _ in range(22):
            u = r.uniform(-1, 0.7)
            s.oval(x + u * w1, r.randint(int(top) + 10, base - 20), r.randint(8, 22), r.randint(5, 12), r.choice([MOSS, (92, 122, 54), (52, 82, 40)]))


@scene
def nido_de_quetzal():
    s = forest(360)
    trunk(s, 250, 110, 92, base=450, roots=False)
    s.oval(270, 190, 52, 66, (12, 10, 10))
    for k in range(9):
        s.line([(222 + k * 11, 236 + (k % 2) * 6), (236 + k * 11, 246)], (150, 118, 66), 6)
    s.line([(300, 262), (430, 254), (560, 236)], (84, 62, 42), 22)
    for u, c in ((0, (26, 150, 84)), (14, (22, 120, 92)), (-10, (40, 170, 96))):
        s.line([(420 + u, 230), (440 + u, 300), (430 + u * 1.6, 420)], c, 11)
    s.poly([(372, 170), (414, 140), (452, 170), (450, 230), (420, 256), (388, 236)], (30, 140, 80))
    s.poly([(374, 190), (396, 184), (416, 250), (392, 238)], (200, 34, 34))
    s.poly([(420, 160), (458, 178), (452, 244), (424, 220)], (22, 108, 66))
    s.oval(394, 140, 30, 28, (44, 168, 96))
    s.poly([(384, 116), (404, 102), (420, 122)], (70, 190, 110))
    s.poly([(368, 138), (346, 146), (370, 152)], (232, 198, 70))
    s.oval(384, 136, 5, 5, INK)
    s.glow(410, 190, 120, (22, 44, 30))
    return s.done()


@scene
def ceiba_hueca():
    s = forest(330)
    c = (122, 108, 90)
    trunk(s, 384, 150, 104, base=380, color=c, roots=False, moss=False)
    for a in (-1, 1):
        for x1, y1, h in ((330, 404, 190), (230, 420, 230), (140, 430, 250)):
            s.poly([(384 + a * 70, 380 - h), (384 + a * x1, y1), (384 + a * (x1 - 60), y1 + 4), (384 + a * 60, 396)], _tone(c, 0.65 + h / 900))
    s.oval(384, 330, 66, 96, _tone(c, 0.45))
    s.oval(384, 336, 54, 84, (6, 6, 6))
    for x in (300, 470, 340, 440):
        s.oval(x, 120, 30, 13, MOSS)
    return s.done()


def rock(s, x, y, w, h, color=STONE, moss=True):
    s.poly([(x - w, y), (x - w * 0.9, y - h * 0.6), (x - w * 0.4, y - h), (x + w * 0.4, y - h * 0.95), (x + w * 0.92, y - h * 0.5), (x + w, y)], _tone(color, 0.62))
    s.poly([(x - w * 0.86, y - h * 0.2), (x - w * 0.82, y - h * 0.58), (x - w * 0.36, y - h * 0.94), (x + w * 0.3, y - h * 0.9), (x + w * 0.5, y - h * 0.4), (x + w * 0.2, y - h * 0.1)], color)
    if moss:
        s.oval(x - w * 0.2, y - h * 0.9, w * 0.5, h * 0.14, MOSS)
        s.oval(x - w * 0.66, y - h * 0.56, w * 0.2, h * 0.12, (92, 122, 54))


def boulder(s, x, y, w, h, color, seed=1, moss=True):
    """A rough natural rock: uneven outline, planes of light, cracks. `rock` has straight sides."""
    r = random.Random(seed)
    P = []
    for k in range(22):
        a = math.tau * k / 22
        q = r.uniform(0.9, 1.06)
        v = math.sin(a)
        P.append((x + w * q * math.cos(a), y + (h * 0.45 if v > 0 else h) * q * v))
    s.poly(P, _tone(color, 0.55))
    s.poly([(x + (a - x) * 0.93 - w * 0.03, y + (b - y) * 0.93 - h * 0.03) for a, b in P], _tone(color, 0.85))
    s.poly([(x - w * 0.8, y - h * 0.28), (x - w * 0.55, y - h * 0.74), (x - w * 0.1, y - h * 0.9), (x + w * 0.2, y - h * 0.76), (x - w * 0.05, y - h * 0.4), (x - w * 0.4, y - h * 0.2)], _tone(color, 1.15))
    for _ in range(26):
        a, q = r.random() * math.tau, r.random() ** 0.5 * 0.8
        u, v = x + w * q * math.cos(a), y + h * q * math.sin(a) * (0.4 if math.sin(a) > 0 else 1)
        s.oval(u, v, r.uniform(4, w * 0.09), r.uniform(3, h * 0.07), _tone(color, r.choice([0.65, 0.75, 1.05])))
    if moss:
        for _ in range(16):
            s.oval(x + r.uniform(-0.75, 0.5) * w, y - h * r.uniform(0.5, 0.85), r.uniform(8, w * 0.14), r.uniform(4, h * 0.08), r.choice([MOSS, (84, 110, 52), (62, 86, 42)]))


@scene
def ojo_de_agua():
    s = forest(250)
    for x, y, w, h in ((180, 300, 90, 70), (590, 300, 90, 76), (300, 270, 70, 60), (470, 268, 74, 56)):
        rock(s, x, y, w, h)
    s.oval(384, 336, 214, 62, (30, 74, 84))
    s.oval(384, 330, 196, 52, (64, 140, 148))
    s.oval(384, 322, 120, 28, (134, 208, 206))
    for z in (24, 48, 78):
        s.oval(384, 320, z, z * 0.32, None, (226, 250, 246), 4)
    for u in (-20, 0, 18):
        s.oval(384 + u, 304 - abs(u) * 0.3, 12, 9, (236, 252, 250))
    s.glow(384, 318, 170, (40, 78, 80), 70)
    for x, y, w, h in ((110, 412, 110, 74), (660, 412, 110, 76), (260, 424, 80, 40), (520, 424, 90, 40)):
        rock(s, x, y, w, h)
    fern(s, 60, 330, 130, (48, 104, 50))
    fern(s, 710, 330, 130, (48, 104, 50))
    return s.done()


@scene
def cruz_de_camino():
    s = forest(300, trail=True)
    s.oval(270, 392, 110, 22, (52, 62, 34))
    s.line([(270, 392), (270, 80)], WOOD_LIGHT, 30)
    s.line([(172, 156), (368, 156)], WOOD_LIGHT, 28)
    s.line([(276, 388), (276, 86)], WOOD, 8)
    s.oval(270, 156, 34, 30, None, (120, 96, 56), 9)
    r = random.Random(5)
    for _ in range(34):  # a low heap of dry flowers; thin stalks turned into letters
        x = r.randint(200, 340)
        s.oval(x, 392 - r.randint(0, 22) * (1 - abs(x - 270) / 90), 13, 9, r.choice([(150, 96, 60), (170, 130, 80), (132, 62, 58)]))
    candle(s, 392, 396, 50, 12, (214, 204, 170), lit=False)
    return s.done()


@scene
def rancho_de_montanero():
    s = forest(310)
    s.poly([(210, 190), (560, 190), (560, 380), (210, 380)], WOOD)
    for x in range(210, 561, 26):
        s.line([(x, 190), (x, 380)], WOOD_DARK, 4)
    s.poly([(170, 200), (250, 96), (524, 96), (604, 200)], (150, 84, 50))
    for k in range(15):
        s.line([(252 + k * 19.4, 98), (174 + k * 30.6, 198)], (104, 56, 36), 5)
    for x, y in ((300, 140), (440, 160), (400, 120)):
        s.oval(x, y, 32, 12, (180, 172, 160))
    s.box(338, 226, 432, 380, 2, (16, 12, 12))
    s.poly([(338, 226), (290, 214), (290, 392), (338, 380)], WOOD_LIGHT)
    s.poly([(356, 330), (424, 330), (430, 344), (350, 344)], WOOD_LIGHT)
    s.box(382, 314, 398, 330, 3, (200, 196, 184))
    s.glow(388, 300, 60, (70, 44, 18))
    s.box(470, 236, 526, 286, 2, (20, 18, 20), WOOD_LIGHT, 5)
    return s.done()


def orchid(s, x, y, q, c):
    for a in (90, 210, 330):
        s.oval(x + math.cos(math.radians(a)) * 13 * q, y - math.sin(math.radians(a)) * 13 * q, 10 * q, 11 * q, _tone(c, 0.8))
    for a in (20, 160):
        s.oval(x + math.cos(math.radians(a)) * 14 * q, y - math.sin(math.radians(a)) * 12 * q, 14 * q, 10 * q, c)
    s.oval(x, y + 8 * q, 8 * q, 11 * q, (200, 40, 120))
    s.oval(x, y, 4 * q, 4 * q, (250, 214, 90))


@scene
def orquideas_raras():
    s = forest(340)
    trunk(s, 360, 120, 84, base=410)
    s.line([(400, 150), (560, 70), (700, 60)], (78, 58, 40), 36)
    s.line([(320, 190), (180, 110), (70, 110)], (78, 58, 40), 32)
    s.glow(370, 190, 270, (44, 26, 56), 170)
    r = random.Random(6)
    P = [(300, 120), (390, 90), (420, 180), (330, 220), (400, 270), (300, 310), (450, 330), (500, 100), (590, 78), (660, 90), (240, 150), (160, 120), (96, 124), (360, 40), (350, 350), (452, 240)]
    for i, (x, y) in enumerate(P):
        for a in (-1, 1):
            s.line([(x, y + 12), (x + a * 26, y + 32)], (74, 128, 56), 9)
        orchid(s, x, y, r.uniform(1.0, 1.5), [(190, 120, 226), (238, 230, 244), (154, 84, 208)][i % 3])
    return s.done()


@scene
def piedra_del_sapo():
    s = forest(300, trail=True)
    c = (128, 130, 120)
    s.oval(384, 402, 250, 22, (14, 20, 12))
    s.oval(480, 316, 150, 98, _tone(c, 0.72))  # back
    s.oval(400, 330, 130, 84, _tone(c, 0.9))
    s.oval(300, 252, 132, 86, c)  # head
    for x in (226, 370):
        s.oval(x, 178, 44, 38, _tone(c, 1.15))
        s.oval(x, 182, 26, 24, _tone(c, 0.55))
        s.line([(x - 24, 182), (x + 24, 182)], (34, 36, 32), 7)
    s.line([(184, 268), (232, 296), (300, 304), (368, 296), (420, 264)], (34, 36, 32), 10)
    s.oval(250, 390, 66, 22, _tone(c, 1.05))
    s.oval(420, 394, 66, 22, _tone(c, 1.05))
    s.oval(590, 368, 62, 40, _tone(c, 0.85))
    s.oval(500, 226, 60, 12, MOSS)
    s.oval(580, 282, 34, 12, MOSS)
    return s.done()


@scene
def laguna_de_la_segua():
    s = forest(210)
    s.oval(400, 250, 400, 72, (20, 42, 52))
    s.oval(420, 240, 330, 44, (52, 88, 98))
    s.oval(400, 226, 90, 9, (150, 184, 190))
    s.poly([(0, 330), (200, 288), (420, 316), (768, 290), (768, 432), (0, 432)], (76, 58, 40))
    for x, y, q in ((120, 410, 1.5), (224, 392, 1.35), (318, 376, 1.2), (404, 358, 1.05), (478, 342, 0.92), (544, 328, 0.8)):
        s.d.arc([(x - 24 * q) * K, (y - 13 * q) * K, (x + 24 * q) * K, (y + 13 * q) * K], 200, 520, fill=(24, 16, 12), width=int(10 * q) * K)
        s.d.arc([(x - 27 * q) * K, (y - 16 * q) * K, (x + 27 * q) * K, (y + 16 * q) * K], 200, 520, fill=(124, 98, 68), width=int(3 * q) * K)
    s.mist(214, 90, (54, 74, 78), 10)
    return s.done()


@scene
def campamento_de_cazadores():
    s = forest(300)
    trunk(s, 150, 46, 32, base=380, roots=False)
    trunk(s, 640, 50, 36, base=390, roots=False)
    s.poly([(176, 170), (300, 262), (420, 286), (540, 254), (616, 170), (560, 300), (430, 336), (280, 310)], (170, 148, 104))
    s.poly([(360, 278), (420, 286), (404, 330), (420, 372), (380, 346), (352, 322)], (22, 26, 20))
    for x in (260, 320, 470, 530):
        s.line([(x, 250), (x + 6, 316)], (124, 104, 70), 5)
    s.line([(150, 160), (180, 172)], (190, 170, 120), 7)
    s.line([(640, 160), (614, 172)], (190, 170, 120), 7)
    s.line([(704, 402), (672, 250)], WOOD, 20)
    s.line([(676, 268), (650, 130)], IRON_LIGHT, 9)
    for x, y, tip in ((270, 400, 0), (330, 410, 1), (470, 398, 0), (524, 412, 1)):
        if tip:
            s.box(x - 26, y - 14, x + 20, y + 10, 5, (164, 160, 150))
            s.oval(x + 20, y - 2, 7, 12, (30, 28, 28), (200, 196, 186), 2)
        else:
            s.box(x - 14, y - 36, x + 14, y, 3, (164, 160, 150))
            s.box(x - 14, y - 26, x + 14, y - 10, 1, (150, 58, 44))
            s.oval(x, y - 36, 14, 5, (30, 28, 28), (200, 196, 186), 2)
    return s.done()


@scene
def ofrenda_del_viejo():
    """Seen from close: a flat rock with dry tobacco leaves, a plain brown tapa de dulce and one big old silver coin
    standing against it, turned to us (lying flat it was only a pale smudge)."""
    s = forest(150)
    for y, h in ((150, 60), (176, 50)):  # mist over the edge of the clearing, or it turns into a wall
        s.mist(y, h, (44, 62, 58), 12)
    s.glow(400, 230, 300, (62, 60, 32), 190)
    s.poly([(0, 336), (70, 286), (190, 268), (400, 262), (590, 268), (710, 290), (768, 330), (768, 432), (0, 432)], (66, 66, 58))
    s.poly([(0, 350), (84, 296), (196, 276), (400, 270), (584, 276), (700, 300), (768, 342), (768, 404), (560, 418), (240, 418), (0, 404)], (108, 106, 94))
    r = random.Random(3)
    for _ in range(190):
        x, y = r.randint(20, 748), r.randint(290, 408)
        s.oval(x, y, r.randint(6, 30), r.randint(2, 7), r.choice([(96, 94, 84), (120, 118, 104), (86, 86, 76), (100, 108, 78)]))
    for _ in range(46):  # moss on its edges
        x = r.choice([r.randint(0, 150), r.randint(620, 768), r.randint(0, 768)])
        s.oval(x, r.randint(270, 290) if 150 < x < 620 else r.randint(286, 420), r.randint(12, 40), r.randint(6, 13), r.choice([MOSS, (84, 110, 52), (62, 86, 42)]))
    s.oval(230, 368, 150, 20, (62, 60, 52))
    for a, c in ((-0.62, (112, 74, 36)), (-0.4, (150, 104, 50)), (-0.18, (128, 86, 40)), (0.04, (100, 66, 32))):  # tobacco
        x, y = 128, 356
        q = lambda l, w: (x + l * math.cos(a) - w * math.sin(a), y + l * math.sin(a) * 0.8 + w * math.cos(a))
        s.poly([q(-54, 0), q(-10, -16), q(50, -32), q(120, -24), q(184, 0), q(120, 22), q(50, 29), q(-10, 15)], c)
        s.line([q(-60, 0), q(172, 0)], _tone(c, 0.6), 5)
        for l in (30, 74, 118):
            s.line([q(l, 0), q(l + 20, -18)], _tone(c, 0.7), 3)
            s.line([q(l, 0), q(l + 20, 16)], _tone(c, 0.7), 3)
    c = (134, 74, 34)  # the tapa de dulce: smooth solid sugar, soft shadows (stripes turn it into a bucket or a stump)
    s.oval(424, 368, 112, 22, (50, 44, 38))
    for k in range(40):  # one round block, light from the left
        t = k / 39
        x = 324 + t * 182
        top = 352 + (x - 324) * 126 / 182
        s.poly([(top - 2, 228), (top + 5, 228), (x + 7, 358 + 18 * math.sin(math.pi * t)), (x - 3, 358 + 18 * math.sin(math.pi * t))], _tone(c, 1.45 - 1.0 * t if t > 0.18 else 1.05 + 1.2 * t))
    s.oval(414, 228, 65, 17, _tone(c, 1.5))
    s.oval(408, 226, 48, 11, _tone(c, 1.7))
    for x, y, w in ((300, 372, 30), (346, 388, 19), (268, 390, 13)):  # a broken lump and crumbs
        s.oval(x + 3, y + w * 0.6, w * 1.2, w * 0.3, (50, 44, 38))
        s.poly([(x - w, y + w * 0.4), (x - w * 0.7, y - w * 0.6), (x + w * 0.2, y - w * 0.9), (x + w, y - w * 0.2), (x + w * 0.8, y + w * 0.6), (x - w * 0.2, y + w * 0.7)], _tone(c, 1.0))
        s.poly([(x - w * 0.7, y - w * 0.6), (x + w * 0.2, y - w * 0.9), (x + w, y - w * 0.2), (x, y - w * 0.05)], _tone(c, 1.6))
    cx, cy = 566, 316  # the coin
    s.oval(cx + 8, 374, 74, 13, (46, 44, 40))
    s.oval(cx + 7, cy + 2, 60, 63, (84, 88, 94))
    s.oval(cx, cy, 60, 63, (186, 192, 198))
    s.oval(cx, cy, 51, 54, (128, 134, 142))
    s.oval(cx, cy, 47, 50, (198, 204, 208))
    s.oval(cx - 2, cy - 16, 17, 20, (132, 138, 146))  # an old worn head on it
    s.poly([(cx - 30, cy + 36), (cx - 22, cy + 12), (cx - 2, cy + 4), (cx + 18, cy + 12), (cx + 27, cy + 36), (cx, cy + 45)], (132, 138, 146))
    s.line([(cx - 44, cy - 28), (cx - 52, cy), (cx - 46, cy + 26)], (244, 248, 250), 6)
    s.glow(cx - 20, cy - 24, 60, (52, 54, 56))
    return s.done()


@scene
def colmena_de_jicotes():
    s = forest(350)
    s.line([(-10, 70), (300, 96), (780, 60)], (84, 62, 42), 34)
    s.line([(470, 80), (600, 140), (690, 150)], (84, 62, 42), 15)
    s.glow(384, 210, 210, (90, 58, 14))
    s.box(364, 86, 404, 130, 8, (150, 104, 48))
    for y, rx, ry in ((136, 60, 30), (172, 92, 36), (212, 106, 38), (252, 96, 36), (288, 66, 28)):
        s.oval(384, y, rx, ry, (136, 88, 34))
        s.oval(378, y - 5, rx * 0.94, ry * 0.8, (206, 148, 62))
    s.oval(392, 240, 20, 17, (30, 18, 10))
    for x, y0, y1 in ((360, 300, 350), (396, 306, 384), (424, 292, 330)):
        s.line([(x, y0), (x, y1)], (255, 186, 50), 9)
        s.oval(x, y1 + 4, 8, 11, (255, 200, 70))
    r = random.Random(8)
    for _ in range(26):
        x, y = 384 + r.choice((-1, 1)) * r.randint(110, 260), r.randint(110, 340)
        s.oval(x - 3, y - 7, 9, 5, (170, 180, 176))
        s.oval(x, y, 10, 6, (226, 168, 40))
        s.line([(x - 2, y - 5), (x - 2, y + 5)], INK, 3)
        s.line([(x + 4, y - 4), (x + 4, y + 4)], INK, 3)
    return s.done()


@scene
def rebozo_en_la_quebrada():
    """The shawl is caught on one side of a rough boulder and trails into the current."""
    s = forest(170)
    s.poly([(430, 164), (470, 168), (462, 190), (530, 212), (640, 236), (700, 282), (780, 312), (780, 440), (-10, 440), (-10, 356), (60, 320), (150, 292), (170, 262), (290, 236), (390, 208), (414, 186)], (34, 70, 78))
    r = random.Random(14)
    for _ in range(70):
        x, y = r.randint(10, 750), r.randint(250, 424)
        s.line([(x, y), (x + 14, y - 3), (x + r.randint(30, 74), y + r.randint(-4, 7))], r.choice([(78, 126, 130), (130, 172, 172), (52, 94, 100)]), 4)
    for k, (x, y, w, h) in enumerate(((90, 300, 84, 58), (674, 280, 92, 64), (560, 236, 46, 34), (262, 252, 44, 30), (712, 398, 80, 56), (36, 408, 70, 50))):
        boulder(s, x, y, w, h, (86, 90, 84), k + 3)
    boulder(s, 400, 318, 222, 190, (112, 114, 106), 21)
    for x in range(196, 640, 26):  # foam where the water meets the rock
        s.oval(x, 396 - 40 * abs((x - 400) / 230) ** 2 + r.randint(-5, 5), 20, 6, (158, 190, 188))
    c = (32, 27, 38)
    top = [(296, 178), (334, 142), (392, 130), (448, 140), (494, 168)]
    hem = [(506, 230), (478, 268), (446, 258), (420, 300), (384, 294), (352, 344), (318, 346), (280, 398), (222, 412), (164, 420), (204, 382), (236, 330), (258, 260)]
    s.poly(top + hem, c)
    for pts in (((330, 148), (300, 230), (268, 320), (206, 402)), ((368, 136), (340, 220), (322, 296), (262, 392)), ((408, 132), (388, 200), (376, 280)), ((446, 142), (436, 200), (440, 254)), ((478, 160), (482, 206), (486, 250))):
        s.line(pts, (88, 78, 104), 7)
        s.line([(x + 11, y + 3) for x, y in pts], (13, 11, 17), 7)
    for (x0, y0), (x1, y1) in zip(hem[:-3], hem[1:-3]):
        for k in range(5):
            x, y = x0 + (x1 - x0) * k / 5, y0 + (y1 - y0) * k / 5
            s.line([(x, y), (x - 3, y + 14), (x - 9, y + 27)], c, 4)
    return s.done()


@scene
def caseta_del_guardaparques():
    s = forest(320)
    g = (66, 112, 72)
    s.poly([(180, 160), (590, 160), (590, 384), (180, 384)], g)
    for y in range(184, 384, 24):
        s.line([(180, y), (590, y)], _tone(g, 0.7), 3)
    r = random.Random(5)
    for _ in range(20):
        s.oval(r.randint(190, 580), r.randint(176, 376), r.randint(7, 20), r.randint(4, 9), (150, 128, 96))
    s.poly([(144, 172), (214, 84), (556, 84), (626, 172)], (74, 60, 50))
    s.line([(144, 172), (626, 172)], (120, 98, 76), 8)
    s.box(226, 206, 316, 384, 2, (36, 60, 42), (110, 90, 62), 5)
    s.oval(304, 300, 5, 5, BRASS_LIGHT)
    s.box(356, 206, 556, 318, 2, (92, 62, 28), (190, 170, 124), 8)
    s.glow(456, 256, 120, (90, 60, 24), 60)
    s.box(364, 296, 548, 312, 1, WOOD_DARK)
    s.box(392, 246, 476, 296, 4, (54, 58, 54))
    s.oval(414, 270, 14, 14, (24, 24, 24))
    s.box(436, 256, 470, 268, 2, (255, 214, 110))
    s.line([(466, 246), (484, 212)], IRON_LIGHT, 3)
    s.poly([(496, 296), (500, 278), (540, 278), (544, 296)], (222, 212, 184))
    return s.done()


@scene
def fogon_de_lena():
    s = forest(230)
    s.oval(384, 342, 180, 60, (30, 26, 24))
    s.glow(384, 334, 190, (150, 56, 14), 80)
    r = random.Random(9)
    for x0, y0, x1, y1 in ((300, 356, 440, 312), (330, 312, 470, 356), (384, 300, 392, 368)):
        s.line([(x0, y0), (x1, y1)], (44, 30, 26), 20)
        s.line([(x0 + 14, y0 - 4), (x1 - 14, y1 - 4)], (170, 64, 24), 5)
    for _ in range(50):
        s.oval(r.gauss(384, 48), r.gauss(340, 13), r.randint(4, 9), r.randint(3, 6), r.choice([EMBER, LAVA, (160, 40, 16)]))
    for i in range(15):
        a = math.tau * i / 15
        rock(s, 384 + math.cos(a) * 186, 352 + math.sin(a) * 62 + 8, 32, 32, (110, 102, 94), False)
    s.line([(530, 270), (740, 300)], (96, 68, 44), 46)
    s.oval(530, 270, 14, 23, (176, 132, 84), WOOD_DARK, 2)
    for k in range(3):
        s.add(lambda d: d.line([(u * K, v * K) for u, v in ((384 + k * 8, 310), (366 + k * 14, 220), (404 + k * 6, 130), (380 + k * 14, 20))], fill=(42, 46, 46), width=26 * K), 14)
    return s.done()


@scene
def arbol_de_los_zapatos():
    s = forest(340)
    c = (84, 64, 48)
    trunk(s, 384, 74, 46, top=170, base=400, color=c, moss=False)
    B = [((384, 200), (250, 120), (90, 90)), ((384, 190), (320, 80), (240, 20)), ((390, 190), (460, 80), (560, 20)), ((390, 210), (520, 130), (690, 96)), ((384, 190), (390, 90), (384, 0)), ((250, 120), (150, 150), (60, 170)), ((520, 130), (620, 160), (710, 180))]
    for b in B:
        s.line(b, c, 22)
    r = random.Random(3)
    C = [(120, 74, 44), (40, 34, 36), (150, 58, 44), (170, 140, 96), (76, 88, 104), (190, 182, 168)]
    for b in B:
        for t in (0.35, 0.55, 0.75, 0.95):
            (x0, y0), (x1, y1), (x2, y2) = b
            x = (1 - t) ** 2 * x0 + 2 * t * (1 - t) * x1 + t * t * x2
            y = (1 - t) ** 2 * y0 + 2 * t * (1 - t) * y1 + t * t * y2
            for a in (-1, 1):
                l, k = r.randint(34, 90), r.choice(C)
                X, Y = x + a * r.randint(6, 14), y + l
                s.line([(x, y), (X, Y - 14)], (190, 178, 150), 2)
                s.poly([(X - 8, Y - 16), (X + 7, Y - 16), (X + 8, Y - 2), (X + a * 26, Y + 6), (X + a * 27, Y + 13), (X - a * 9, Y + 13)], k)
                s.line([(X - a * 9, Y + 14), (X + a * 27, Y + 14)], INK, 4)
    return s.done()


@scene
def raices_traicioneras():
    s = forest(200, trail=True)
    c = (112, 82, 54)
    for y, w, a in ((410, 40, 1), (356, 34, -1), (308, 28, 1), (268, 21, -1), (236, 15, 1)):
        pts = [(x, y + math.sin(x / 70 + y) * w * 0.8 + a * (x - 384) * 0.05) for x in range(-20, W + 30, 30)]
        s.line([(x, v + w * 0.35) for x, v in pts], (22, 18, 14), w * 1.1)
        s.line(pts, c, w)
        s.line([(x, v - w * 0.25) for x, v in pts], _tone(c, 1.4), w * 0.25)
        for x in (180, 460, 620):
            s.line([(x, y), (x + a * 46, y - w * 0.9), (x + a * 96, y + w)], c, w * 0.5)
        for x in range(70, 760, 150):
            s.oval(x + w, y - w * 0.1, w * 1.1, w * 0.3, MOSS)
    return s.done()


@scene
def puente_de_bejucos():
    s = Scene((20, 48, 46), (60, 92, 84))
    s.poly([(0, 60), (170, 130), (240, 432), (0, 432)], (24, 40, 26))
    s.poly([(W, 60), (598, 130), (528, 432), (W, 432)], (24, 40, 26))
    s.poly([(250, 150), (330, 110), (440, 110), (518, 150), (480, 210), (290, 210)], (28, 52, 44))
    s.mist(300, 220, (56, 82, 76), 12)
    pts = lambda sg: [(384 + sg * (40 + 220 * t ** 1.4), 178 + 250 * t ** 1.2 + 26 * math.sin(t * math.pi)) for t in [i / 14 for i in range(15)]]
    L, R = pts(-1), pts(1)
    for i in range(14):
        if i in (4, 7, 11):
            continue
        a, b = L[i], R[i]
        z = (L[i + 1][1] - a[1]) * 0.66
        s.poly([a, b, (b[0] + z * 0.6, b[1] + z), (a[0] - z * 0.6, a[1] + z)], (126, 92, 56) if i % 3 else (92, 116, 58))
        s.line([(a[0] - z * 0.6, a[1] + z), (b[0] + z * 0.6, b[1] + z)], WOOD_DARK, 4)
    for sg, side in ((-1, L), (1, R)):
        top = [(x + sg * 8 * (1 + i * 0.32), y - 40 - i * 11) for i, (x, y) in enumerate(side)]
        s.line(side, (98, 80, 46), 9)
        s.line(top, (118, 104, 54), 12)
        for i in range(0, 15, 2):
            s.line([top[i], side[i]], (98, 90, 48), 5)
            s.oval(top[i][0], top[i][1], 12, 8, LEAF)
    for x in (40, 110, 660, 730):
        fern(s, x, 200, 100, (44, 92, 46))
    return s.done()


@scene
def barro_hondo():
    s = forest(190)
    # a mud hole with a wandering edge: a straight trail was painted as a boardwalk
    s.poly([(350, 200), (420, 194), (452, 226), (520, 240), (560, 284), (668, 300), (700, 352), (780, 372), (780, 440), (-10, 440), (-10, 384), (80, 352), (96, 306), (210, 288), (236, 244), (312, 232)], (86, 62, 40))
    r = random.Random(7)
    for _ in range(26):
        t = r.random()
        x, y = 384 + r.uniform(-1, 1) * (60 + 250 * t), 200 + 220 * t
        s.oval(x, y, 20 + 46 * t, 5 + 9 * t, r.choice([(66, 46, 30), (112, 84, 56), (120, 112, 100)]))
    for x, y, q in ((330, 250, 0.6), (420, 282, 0.8), (320, 324, 1.0), (560, 396, 1.3)):
        s.oval(x, y, 24 * q, 15 * q, (30, 20, 14))
        s.oval(x + 3, y + 26 * q, 14 * q, 9 * q, (30, 20, 14))
    s.oval(436, 388, 74, 20, (44, 30, 20))
    s.poly([(404, 262), (462, 256), (470, 344), (520, 366), (526, 390), (400, 390)], (40, 34, 34))
    s.oval(433, 260, 30, 9, (14, 12, 12), (90, 78, 70), 3)
    s.line([(418, 280), (420, 370)], (96, 84, 76), 8)
    s.oval(452, 394, 96, 15, (92, 66, 44))
    for _ in range(90):
        x, y = r.randint(0, W), r.randint(0, 400)
        s.line([(x, y), (x - 5, y + 20)], (84, 104, 106), 2)
    return s.done()


@scene
def rama_podrida():
    s = forest(310, trail=True)
    c = (112, 84, 56)
    trunk(s, 60, 80, 62, base=400)
    s.poly([(100, 60), (330, 110), (560, 170), (690, 250), (670, 262), (540, 216), (320, 180), (100, 150)], c)
    s.poly([(100, 120), (320, 160), (540, 206), (670, 256), (540, 222), (320, 184), (100, 154)], _tone(c, 0.5))
    s.poly([(156, 62), (190, 76), (174, 110), (196, 160), (166, 158), (150, 110)], (24, 16, 12))
    for x in (150, 162, 176, 190):
        s.line([(x, 80), (x + 8, 104)], (190, 150, 100), 4)
    for a, b in (((420, 130), (480, 70)), ((520, 160), (600, 110)), ((470, 190), (500, 270)), ((600, 210), (640, 310)), ((340, 170), (350, 240))):
        s.line([a, b], c, 13)
    for x, y in ((260, 104), (350, 122), (440, 144), (540, 172), (620, 214)):
        s.oval(x, y, 40, 11, MOSS)
        s.line([(x, y + 40), (x + 2, y + 96)], (74, 100, 50), 5)
    for x, y in ((300, 178), (410, 196), (500, 214)):
        s.oval(x, y, 18, 7, (206, 176, 120))
    return s.done()


@scene
def hoyo_de_cazador():
    s = forest(190, trail=True)
    s.poly([(320, 190), (450, 190), (740, 432), (30, 432)], (78, 58, 38))
    s.oval(384, 330, 206, 74, (52, 38, 24))
    s.oval(384, 332, 190, 64, (6, 6, 6))
    for a, b in (((190, 300), (560, 390)), ((200, 366), (570, 290)), ((300, 262), (330, 400)), ((440, 262), (470, 398)), ((180, 332), (590, 336))):
        s.line([a, b], (118, 88, 54), 9)
    r = random.Random(6)
    for _ in range(190):
        a, m = r.random() * math.tau, r.random() ** 0.35
        x, y = 384 + math.cos(a) * 224 * m, 332 + math.sin(a) * 82 * m
        if 320 < x < 440 and 300 < y < 360:
            continue
        t = r.random() * 3
        d1, d2 = math.cos(t) * 20, math.sin(t) * 9
        s.poly([(x - d1, y - d2), (x + d2, y - 8), (x + d1, y + d2), (x - d2, y + 8)], r.choice([(134, 86, 40), (96, 100, 44), (164, 118, 54), (84, 56, 32)]))
    return s.done()


@scene
def nube_de_esporas():
    s = forest(290)
    s.line([(-20, 340), (W + 20, 300)], (74, 54, 38), 108)
    s.line([(-20, 306), (W + 20, 268)], (108, 82, 56), 30)
    for x in (100, 420, 690):
        s.oval(x, 296 - x * 0.05, 70, 14, MOSS)
    for x, y, q in ((150, 306, 1.2), (220, 298, 1.7), (300, 300, 1.2), (372, 290, 2.0), (450, 292, 1.3), (530, 284, 1.8), (610, 282, 1.2), (260, 350, 1.1), (480, 344, 1.2)):
        s.line([(x, y), (x, y - 34 * q)], (232, 216, 150), 11 * q)
        s.d.chord([(x - 26 * q) * K, (y - 62 * q) * K, (x + 26 * q) * K, (y - 14 * q) * K], 180, 360, fill=(240, 190, 40))
        s.oval(x, y - 38 * q, 26 * q, 5 * q, (190, 140, 40))
        s.oval(x - 8 * q, y - 53 * q, 8 * q, 4 * q, (255, 232, 130))
    for x, y in ((240, 180), (380, 130), (520, 170), (310, 90), (460, 70), (620, 130), (160, 130)):
        s.glow(x, y, 120, (96, 78, 14), 80)
    r = random.Random(5)
    for _ in range(170):
        s.oval(r.gauss(390, 170), r.gauss(140, 66), r.uniform(1.5, 4), r.uniform(1.5, 4), (255, 226, 100))
    return s.done()


@scene
def lazo_escondido():
    """A rope loop on dead leaves between roots; the trail wanders, straight edges were painted as planks."""
    s = forest(170)
    s.poly([(372, 170), (404, 172), (398, 200), (452, 226), (470, 256), (580, 290), (650, 340), (740, 380), (760, 440), (-10, 440), (30, 384), (140, 340), (176, 290), (300, 262), (338, 226), (356, 198)], (58, 44, 30))
    r = random.Random(7)
    for _ in range(300):
        y = r.randint(262, 426)
        x = 384 + r.uniform(-1, 1) * (110 + (y - 250) * 1.7)
        z = 7 + (y - 250) * 0.07
        a = r.uniform(-0.8, 0.8)
        s.poly([(x - z * math.cos(a), y - z * 0.5 * math.sin(a)), (x + 2, y - z * 0.42), (x + z * math.cos(a), y + z * 0.5 * math.sin(a)), (x - 2, y + z * 0.42)], r.choice([(118, 74, 36), (84, 82, 38), (146, 100, 48), (76, 52, 30), (96, 62, 34)]))
    for pts, w in ((((-10, 330), (90, 322), (170, 352), (250, 340), (300, 372)), 26), (((780, 330), (690, 346), (610, 330), (560, 362)), 24), (((120, 440), (200, 404), (300, 416), (390, 398)), 20)):
        s.line(pts, (52, 40, 28), w + 6)
        s.line([(x, y - 4) for x, y in pts], (92, 72, 48), w - 6)
    B = [(676 - 236 * t + 90 * math.sin(math.pi * t), 372 - 330 * math.sin(math.pi * t * 0.86)) for t in [k / 20 for k in range(21)]]
    for k, (a, b) in enumerate(zip(B, B[1:])):  # the bent sapling, one smooth curve that thins out
        s.line([a, b], (88, 74, 46), 24 - k * 0.8)
    x, y = B[-1]
    for u, v in ((-24, 26), (16, 30), (-6, 40)):
        s.poly([(x, y), (x + u - 8, y + v - 8), (x + u * 1.7, y + v * 1.5), (x + u + 8, y + v - 2)], (62, 88, 42))
    s.line([(x, y), (x - 6, (y + 300) / 2), (430, 306)], (206, 180, 122), 7)
    for w, c in ((14, (92, 72, 40)), (9, (222, 196, 136))):
        s.oval(350, 344, 122, 44, None, c, w)
        s.line([(432, 302), (446, 312), (454, 326)], c, w)
    for k in range(4):
        s.oval(437, 298 + k * 7, 12, 6, None, (222, 196, 136), 5)
    return s.done()


# --- Canaverales ---------------------------------------------------------------------------------------------------------

def stalks(s, x, y, n, length, angle=0.0, spread=0.35, seed=1, color=CANE):
    """Cut cane lying in a heap."""
    r = random.Random(seed)
    for _ in range(n):
        a = angle + r.uniform(-spread, spread)
        u, v = x + r.randint(-40, 40), y + r.randint(-26, 26)
        d = (math.cos(a) * length / 2, math.sin(a) * length / 2)
        c = r.choice([color, _tone(color, 1.25), _tone(color, 0.75), (150, 120, 62)])
        s.line([(u - d[0], v - d[1]), (u + d[0], v + d[1])], c, 9)
        for t in (-0.6, -0.2, 0.2, 0.6):
            s.oval(u + d[0] * t, v + d[1] * t, 4, 5, _tone(c, 0.55))


@scene
def carreta_de_cana():
    s = field(260)
    stalks(s, 560, 380, 34, 220, 0.1, 0.5)
    s.poly([(190, 200), (440, 120), (520, 330), (300, 392)], WOOD)
    for k in range(6):
        s.line([(200 + k * 50, 196 - k * 15), (308 + k * 42, 384 - k * 11)], WOOD_DARK, 4)
    s.line([(190, 200), (440, 120), (520, 330)], WOOD_LIGHT, 10)
    s.line([(190, 200), (50, 390)], WOOD_LIGHT, 17)
    s.line([(20, 372), (96, 410)], WOOD, 17)
    wheel(s, 330, 262, 104, 0.92)
    s.line([(440, 124), (600, 70)], WOOD, 13)
    s.oval(624, 74, 34, 74, INK)
    s.oval(618, 74, 32, 70, (196, 74, 30))
    s.oval(616, 74, 22, 54, (226, 178, 62))
    stalks(s, 600, 404, 14, 200, -0.15, 0.3, 3)
    return s.done()


@scene
def trapiche_de_bueyes():
    s = field(250)
    s.oval(384, 366, 330, 56, (40, 28, 20))
    s.oval(384, 360, 290, 44, (76, 56, 38))
    s.oval(384, 356, 220, 28, (54, 40, 28))
    s.box(290, 300, 478, 356, 4, WOOD_DARK)
    for x in (300, 468):
        s.box(x - 11, 170, x + 11, 340, 3, WOOD_DARK)
    s.box(284, 164, 484, 190, 4, WOOD)
    for x in (340, 384, 428):
        s.box(x - 20, 186, x + 20, 312, 8, WOOD_LIGHT, WOOD_DARK, 3)
        for y in range(200, 306, 18):
            s.line([(x - 17, y), (x + 17, y)], WOOD, 4)
    s.box(372, 96, 396, 190, 4, WOOD_LIGHT)
    s.line([(80, 176), (384, 112), (690, 82)], WOOD, 21)
    s.line([(80, 170), (384, 106), (690, 76)], WOOD_LIGHT, 6)
    s.line([(82, 178), (86, 260)], (176, 144, 92), 5)
    for k in range(3):
        s.d.arc([(100 - k * 10) * K, (300 - k * 6) * K, (668 + k * 10) * K, (408 + k * 6) * K], 150 - k * 6, 196, fill=(140, 116, 84), width=4 * K)
    return s.done()


COPPER, COPPER_DARK, COPPER_LIGHT = (176, 92, 48), (88, 42, 26), (232, 152, 96)


@scene
def paila_de_dulce():
    s = cellar(300, (0.5, 0.4), (72, 44, 18))
    s.box(170, 272, 598, 410, 6, (124, 68, 48))
    for i, y in enumerate(range(276, 408, 26)):
        for x in range(170 + (i % 2) * 26, 590, 52):
            s.box(x + 2, y + 2, min(596, x + 50), y + 24, 3, _tone((150, 82, 56), 0.85 + 0.15 * ((x + i) % 3)))
    s.d.pieslice([330 * K, 320 * K, 438 * K, 470 * K], 180, 360, fill=(16, 12, 12))
    s.d.chord([176 * K, 60 * K, 592 * K, 360 * K], 0, 180, fill=COPPER_DARK)
    s.d.chord([184 * K, 70 * K, 560 * K, 346 * K], 0, 180, fill=COPPER)
    s.line([(230, 262), (270, 312), (330, 334)], COPPER_LIGHT, 10)
    s.oval(384, 210, 210, 56, COPPER_LIGHT)
    s.oval(384, 212, 192, 47, COPPER_DARK)
    s.oval(384, 226, 160, 32, (48, 22, 10))
    s.oval(350, 220, 70, 9, (150, 84, 34))
    s.line([(470, 226), (600, 80)], WOOD_LIGHT, 13)
    for a in (-1, 1):
        s.d.arc([(384 + a * 226 - 26) * K, 196 * K, (384 + a * 226 + 26) * K, 250 * K], 0, 360, fill=COPPER, width=10 * K)
    return s.done()


@scene
def surco_ritual():
    s = Scene((52, 66, 34), (40, 54, 28))
    r = random.Random(2)
    for _ in range(2600):
        x, y = r.randint(0, W), r.randint(0, H)
        s.line([(x, y), (x + r.randint(-8, 8), y - r.randint(6, 15))], r.choice([(66, 88, 40), (88, 108, 50), (40, 56, 28), (108, 122, 60)]), 4)
    pts = [(384 + math.cos(t) * (18 + t * 17.5) * 1.35, 216 + math.sin(t) * (18 + t * 17.5) * 0.8) for t in [i * 0.08 for i in range(170)]]
    s.line(pts, (30, 22, 16), 25)
    s.line(pts, (128, 96, 62), 17)
    s.oval(384, 216, 34, 22, (128, 96, 62))
    s.glow(384, 210, 150, (130, 78, 24))
    candle(s, 384, 226, 30, 8, (236, 222, 180))
    return s.done(0.55)


@scene
def tumbas_de_cosecha():
    s = field(210, gap=(40, 728))
    for y, q, xs in ((250, 0.55, (230, 330, 430, 530)), (310, 0.85, (150, 300, 460, 620)), (400, 1.35, (110, 370, 640))):
        for x in xs:
            s.oval(x, y + 4, 52 * q, 11 * q, (86, 62, 42))
            s.line([(x, y), (x + 3, y - 104 * q)], (156, 152, 80), 12 * q)
            s.line([(x - 36 * q, y - 72 * q), (x + 38 * q, y - 76 * q)], (156, 152, 80), 11 * q)
            for t in (0.25, 0.5, 0.9):
                s.line([(x - 6 * q, y - 104 * q * t), (x + 8 * q, y - 104 * q * t)], (90, 84, 44), 3)
            for a in (-1, 1):
                s.line([(x - 12 * q, y - (73 + a * 11) * q), (x + 15 * q, y - (73 - a * 11) * q)], (214, 188, 130), 5 * q)
    s.mist(300, 70, (38, 44, 54), 7)
    return s.done()


@scene
def galera_de_peones():
    s = Scene((30, 24, 22), (36, 28, 24))
    s.poly([(0, 0), (290, 140), (290, 262), (0, H)], (78, 54, 36))
    s.poly([(W, 0), (478, 140), (478, 262), (W, H)], (78, 54, 36))
    s.poly([(0, H), (290, 262), (478, 262), (W, H)], (62, 46, 34))
    s.poly([(0, 0), (290, 140), (478, 140), (W, 0)], (34, 26, 24))
    s.box(290, 140, 478, 262, 1, (60, 42, 30))
    s.box(350, 166, 418, 262, 1, (86, 108, 140))
    s.glow(384, 220, 120, (50, 64, 88))
    for sg in (-1, 1):
        for t in (0.1, 0.24, 0.42, 0.64, 0.9):
            x = 384 + sg * (94 + 290 * t)
            s.line([(x, 140 - 140 * t), (x, 262 + 170 * t)], WOOD_DARK, 8 + 14 * t)
        for t in (0.17, 0.33, 0.53, 0.77):
            x = 384 + sg * (94 + 290 * t)
            for k in range(3):
                X = x + sg * k * 9 * t
                s.line([(X, 175 - 60 * t + 0), (X, 190 - 40 * t)], (26, 20, 18), 3)
        for t, c in ((0.3, (164, 140, 98)), (0.55, (134, 70, 56)), (0.95, (100, 112, 118))):
            y = 200 + 40 * t
            x0, x1 = 384 + sg * (94 + 290 * t), 384 + sg * (94 + 290 * t) - sg * (60 + 150 * t)
            m = (x0 + x1) / 2
            d = 40 + 76 * t
            s.poly([(x0, y), (x0 + (m - x0) * 0.6, y + d * 0.75), (m, y + d), (x1 + (m - x1) * 0.6, y + d * 0.75), (x1, y), (m, y + d * 0.45)], c)
            s.poly([(x0, y), (m, y + d * 0.45), (x1, y), (m, y + d * 0.6)], _tone(c, 0.55))
    for a in (-1, 0, 1):
        s.add(lambda d: d.polygon([((384 + a * 90) * K, 262 * K), ((410 + a * 90) * K, 262 * K), ((430 + a * 230) * K, H * K), ((370 + a * 230) * K, H * K)], fill=(26, 34, 48)), 8)
    return s.done()


@scene
def tanque_de_melaza():
    s = field(300)
    rust = (150, 84, 48)
    s.box(214, 80, 554, 350, 6, rust)
    s.poly([(214, 80), (290, 80), (290, 350), (214, 350)], _tone(rust, 0.6))
    s.poly([(440, 80), (490, 80), (490, 350), (440, 350)], _tone(rust, 1.3))
    s.oval(384, 80, 170, 34, _tone(rust, 1.1), IRON_DARK, 5)
    s.oval(384, 82, 144, 25, (12, 8, 6))
    for y in (150, 240, 330):
        s.line([(214, y), (554, y)], _tone(rust, 0.5), 7)
        for x in range(226, 552, 26):
            s.oval(x, y - 10, 4, 4, _tone(rust, 1.4))
    for x, y0, y1, w in ((330, 96, 380, 30), (372, 100, 390, 19), (460, 100, 300, 16), (270, 92, 250, 13)):
        s.line([(x, y0), (x + 3, y1)], (18, 10, 8), w)
        s.line([(x - w * 0.2, y0 + 10), (x - w * 0.2 + 3, y1 - 8)], (112, 70, 40), 3)
    s.oval(370, 392, 210, 30, (16, 9, 7))
    s.oval(320, 386, 80, 8, (108, 68, 40))
    return s.done()


@scene
def cruz_de_ceniza():
    s = field(300)
    trunk(s, 384, 170, 140, base=410, color=(104, 80, 58), moss=False)
    for w, c in ((38, (120, 114, 106)), (25, (222, 218, 208))):
        s.line([(380, 70), (384, 290)], c, w)
        s.line([(296, 142), (470, 138)], c, w)
    r = random.Random(3)
    for _ in range(60):
        s.oval(384 + r.gauss(0, 60), 180 + r.gauss(0, 80), 3, 5, (190, 186, 176))
    s.oval(384, 404, 110, 14, (24, 18, 14))
    s.poly([(290, 372), (336, 336), (436, 336), (482, 372), (440, 408), (328, 408)], (62, 128, 56))
    for x in range(310, 470, 20):
        s.line([(x, 344), (x - 6, 402)], (40, 90, 40), 3)
    s.line([(386, 334), (386, 410)], (214, 188, 130), 8)
    s.line([(296, 372), (478, 372)], (214, 188, 130), 8)
    return s.done()


@scene
def pulperia_del_ingenio():
    s = cellar(320, (0.5, 0.5))
    s.d.rectangle([0, 0, W * K, 250 * K], fill=(58, 42, 32))
    for x in range(0, W, 40):
        s.line([(x, 0), (x, 250)], (38, 28, 22), 3)
    r = random.Random(4)
    for y in (90, 166, 240):
        s.box(90, y, 680, y + 12, 1, WOOD_LIGHT)
        for x in range(110, 660, 44):
            if r.random() < 0.55:
                c = r.choice([(150, 54, 44), (70, 96, 90), (196, 160, 80), (150, 146, 136)])
                h = r.randint(28, 52)
                s.box(x, y - h, x + 28, y, 4, c)
                s.oval(x + 14, y - h, 14, 4, _tone(c, 1.3))
    s.glow(384, 250, 260, (74, 48, 20), 130)
    s.poly([(110, 262), (660, 262), (720, 312), (50, 312)], WOOD_LIGHT)
    s.box(50, 312, 720, 440, 2, WOOD)
    for x in range(70, 720, 60):
        s.line([(x, 316), (x, 432)], WOOD_DARK, 5)
    s.poly([(280, 304), (308, 268), (384, 274), (462, 268), (492, 304), (386, 310)], (226, 210, 168))
    s.line([(384, 274), (386, 310)], (120, 96, 66), 5)
    for k in range(4):
        s.line([(306 + k * -4, 278 + k * 7), (374, 282 + k * 7)], (110, 90, 66), 2)
        s.line([(396, 282 + k * 7), (462 + k * 5, 278 + k * 7)], (110, 90, 66), 2)
    s.poly([(500, 196), (750, 330), (732, 372), (482, 238)], (150, 60, 44))
    s.poly([(512, 212), (738, 333), (728, 354), (500, 232)], (214, 180, 110))
    s.line([(520, 196), (560, 20)], IRON, 4)
    return s.done()


@scene
def yunta_abandonada():
    s = field(250, gap=(60, 708))
    ox(s, 250, 370, 1.0, (150, 142, 130))
    ox(s, 420, 410, 1.28, (214, 206, 190))
    s.line([(380, 200), (600, 226)], WOOD_DARK, 26)
    s.line([(380, 196), (600, 222)], WOOD_LIGHT, 14)
    for x, y in ((398, 206), (560, 226)):
        s.line([(x, y), (x + 4, y + 40)], (176, 120, 66), 7)
    for x, y in ((566, 258), (364, 251)):
        s.oval(x, y, 7, 6, (240, 240, 230))
    s.mist(396, 40, (36, 40, 46), 6)
    return s.done()


@scene
def bandera_del_culto():
    s = field(300)
    s.line([(300, 420), (290, 10)], (170, 158, 86), 15)
    for y in range(40, 410, 52):
        s.line([(284, y), (304, y)], (106, 98, 50), 5)
    s.poly([(292, 30), (380, 50), (470, 34), (590, 60), (570, 120), (600, 180), (552, 210), (580, 256), (510, 238), (470, 268), (410, 236), (340, 260), (296, 240)], (22, 20, 26))
    for pts in (((330, 50), (340, 240)), ((500, 46), (490, 240))):
        s.line(pts, (48, 46, 58), 8)
    g = (214, 176, 90)
    s.d.arc([372 * K, 66 * K, 482 * K, 176 * K], 180, 360, fill=g, width=7 * K)
    s.line([(375, 120), (375, 224)], g, 7)
    s.line([(479, 120), (479, 224)], g, 7)
    for x in (396, 412, 427, 442, 458):
        s.line([(x, 78 + abs(x - 427) * 0.6), (x, 222)], g, 4)
    for y in (134, 180, 222):
        s.line([(375, y), (479, y)], g, 5)
    for y in (32, 238):
        s.line([(282, y), (306, y + 6)], (196, 170, 116), 7)
    return s.done()


@scene
def zanja_de_riego():
    s = field(210, gap=(190, 578))
    s.poly([(350, 210), (420, 210), (600, 432), (170, 432)], (88, 64, 42))
    s.poly([(364, 212), (406, 212), (540, 432), (230, 432)], (10, 16, 22))
    for y, z in ((250, 14), (300, 30), (400, 56)):
        s.line([(384 - z, y), (384 + z * 0.5, y + 2)], (56, 78, 98), 3)
    s.glow(388, 356, 80, (140, 106, 30), 44)
    s.oval(388, 356, 24, 11, (255, 220, 120))
    s.oval(388, 355, 13, 5, (255, 248, 210))
    return s.done()


@scene
def nido_de_gavilan():
    s = field(300)
    s.box(330, 210, 370, 440, 3, WOOD, WOOD_DARK, 3)
    s.box(560, 260, 590, 440, 3, WOOD, WOOD_DARK, 3)
    for y in (280, 340):
        s.line([(0, y - 6), (350, y), (575, y + 4), (W, y - 4)], IRON_LIGHT, 3)
    b = (124, 82, 50)
    s.poly([(318, 90), (372, 92), (392, 150), (380, 206), (330, 210), (306, 150)], b)
    s.poly([(372, 100), (420, 160), (430, 250), (392, 214), (366, 150)], _tone(b, 0.6))
    for y in range(118, 206, 15):
        s.line([(318, y), (356, y + 3)], (222, 196, 150), 4)
    s.oval(330, 70, 32, 29, _tone(b, 1.15))
    s.poly([(306, 58), (278, 52), (270, 70), (300, 70)], (232, 186, 60))
    s.poly([(304, 76), (278, 84), (300, 88)], (232, 186, 60))
    s.oval(320, 62, 6, 6, (250, 210, 60))
    s.oval(319, 62, 3, 3, INK)
    for x in (336, 360):
        s.line([(x, 204), (x, 216)], (232, 186, 60), 9)
    s.oval(480, 396, 140, 32, WOOD_DARK)
    r = random.Random(4)
    for _ in range(90):
        a = r.random() * math.tau
        x, y = 480 + math.cos(a) * 126, 392 + math.sin(a) * 27
        s.line([(x - 26, y + r.randint(-8, 8)), (x + 26, y + r.randint(-8, 8))], r.choice([(140, 104, 62), (96, 68, 42), (176, 140, 88)]), 4)
    s.oval(480, 384, 92, 15, (40, 28, 18))
    s.glow(480, 378, 90, (90, 68, 22), 34)
    for _ in range(34):
        x, y = r.gauss(480, 36), r.gauss(380, 5)
        s.oval(x, y, 9, 6, r.choice([BRASS_LIGHT, (232, 232, 226), (255, 214, 96), (190, 60, 60)]))
    return s.done()


@scene
def casa_del_mandador():
    s = field(330, gap=(60, 720))
    s.poly([(170, 120), (600, 120), (600, 300), (170, 300)], (132, 100, 66))
    for y in range(140, 300, 20):
        s.line([(170, y), (600, y)], WOOD, 2)
    for x in (240, 430):
        s.box(x, 170, x + 60, 226, 2, (255, 196, 96), WOOD_DARK, 6)
        s.glow(x + 30, 198, 90, (90, 56, 20))
    s.box(340, 170, 396, 296, 2, WOOD_DARK)
    s.poly([(110, 130), (220, 36), (550, 36), (660, 130)], (126, 62, 42))
    s.line([(110, 130), (660, 130)], (70, 36, 28), 10)
    s.box(120, 296, 650, 316, 2, WOOD_LIGHT)
    for x in (130, 262, 392, 520, 640):
        s.line([(x, 130), (x, 300)], WOOD_LIGHT, 10)
        s.line([(x, 316), (x, 414)], WOOD_DARK, 17)
    for x0, x1 in ((130, 262), (520, 640)):
        s.line([(x0, 250), (x1, 250)], WOOD_LIGHT, 7)
        for x in range(x0 + 14, x1, 16):
            s.line([(x, 250), (x, 296)], WOOD, 4)
    s.poly([(280, 316), (380, 316), (430, 420), (240, 420)], (72, 52, 34))
    for k in range(5):
        s.line([(278 - k * 8, 326 + k * 21), (384 + k * 10, 326 + k * 21)], WOOD_LIGHT, 7)
    s.line([(462, 220), (470, 270), (506, 270)], WOOD_DARK, 7)
    s.line([(470, 270), (464, 290)], WOOD_DARK, 5)
    s.line([(504, 270), (508, 290)], WOOD_DARK, 5)
    s.d.arc([444 * K, 256 * K, 526 * K, 298 * K], 20, 160, fill=WOOD_DARK, width=6 * K)
    return s.done()


@scene
def quema_controlada():
    s = Scene((26, 22, 34), (54, 34, 26))
    s.glow(260, 250, 330, (130, 50, 12), 130)
    r = random.Random(5)
    for x in range(420, W + 20, 15):
        cane(s, x, 300, r.randint(130, 190), (66, 74, 38), r.randint(-14, 14), w=8)
    s.d.rectangle([0, 270 * K, W * K, H * K], fill=(38, 34, 34))
    for x in range(440, W + 20, 27):
        cane(s, x, r.randint(330, 440), r.randint(200, 270), r.choice([(96, 100, 46), (76, 86, 42)]), r.randint(-16, 16), w=10)
    for _ in range(46):
        x = r.randint(0, 420)
        y = r.randint(280, 420)
        s.line([(x, y), (x + r.randint(-16, 16), y - r.randint(24, 90))], (16, 13, 13), 8)
    for _ in range(170):
        x, y = r.randint(0, 460), r.randint(290, 428)
        s.oval(x, y, r.randint(3, 11), r.randint(2, 5), r.choice([EMBER, LAVA, (150, 40, 16), (110, 104, 100), (110, 104, 100)]))
    for x in (400, 424, 440):
        flame(s, x, 330 + (x - 400), 17)
    for k in range(4):
        x = 70 + k * 100
        s.add(lambda d: d.line([(u * K, v * K) for u, v in ((x, 310), (x - 24, 210), (x + 24, 110), (x - 6, -10))], fill=(46, 42, 42), width=44 * K), 22)
    return s.done()


@scene
def brasas_ocultas():
    s = field(200, gap=(0, 768))
    s.d.rectangle([0, 200 * K, W * K, H * K], fill=(106, 102, 100))
    r = random.Random(6)
    for _ in range(260):
        x, y = r.randint(0, W), r.randint(204, H)
        s.oval(x, y, r.randint(10, 40), r.randint(3, 8), r.choice([(126, 122, 118), (88, 84, 82), (110, 104, 100), (146, 142, 136)]))
    for x, y, n in ((130, 300, 5), (330, 260, 5), (420, 370, 7), (610, 310, 6), (220, 396, 5), (680, 410, 4)):
        s.glow(x + 40, y, 100, (120, 40, 10), 40)
        pts = [(x, y)]
        for _ in range(n):
            pts.append((pts[-1][0] + r.randint(14, 34), pts[-1][1] + r.randint(-18, 18)))
        s.line(pts, (190, 50, 16), 13)
        s.line(pts, (255, 176, 70), 5)
    for x in (40, 110, 260, 480, 560, 730):
        s.line([(x, 260 + (x % 90)), (x + 12, 150 + (x % 60))], (18, 15, 15), 11)
    return s.done()


@scene
def cana_cortada_en_punta():
    s = field(190, gap=(-20, 790))
    r = random.Random(8)
    for y in range(230, 440, 14):
        for _ in range(26):
            x = r.randint(-10, W + 10)
            s.line([(x, y), (x + r.randint(-60, 60), y + r.randint(-9, 9))], r.choice([(150, 124, 70), (114, 92, 50), (178, 152, 92), (84, 66, 40)]), 5)
    for y, q, n in ((270, 0.7, 9), (330, 1.0, 8), (410, 1.5, 6)):
        for i in range(n):
            x = (i + 0.5) * W / n + r.randint(-20, 20)
            h, w, l = r.randint(66, 96) * q, 10 * q, r.randint(-14, 14) * q
            c = r.choice([(136, 146, 66), (160, 156, 82), (118, 128, 58)])
            s.poly([(x - w, y), (x + w, y), (x + w + l, y - h), (x - w + l, y - h - 34 * q)], c)
            s.poly([(x + w * 0.2, y), (x + w, y), (x + w + l, y - h), (x + w * 0.2 + l, y - h - 14 * q)], _tone(c, 0.65))
            s.poly([(x - w + l, y - h - 34 * q), (x + w + l, y - h), (x + w * 0.5 + l, y - h + 3), (x - w * 0.9 + l, y - h - 20 * q)], (240, 232, 186))
            for t in (0.3, 0.65):
                s.line([(x - w + l * t, y - h * t), (x + w + l * t, y - h * t)], _tone(c, 0.5), 3)
    return s.done()


@scene
def acequia_desbordada():
    s = field(200, gap=(120, 648))
    s.poly([(330, 200), (450, 200), (700, 432), (90, 432)], (104, 76, 48))
    s.poly([(0, 262), (W, 236), (W, 392), (0, 420)], (112, 82, 52))
    for k in range(11):  # long streaks of fast water
        c = [(150, 116, 78), (86, 60, 40), (132, 98, 62), (196, 176, 142)][k % 4]
        s.line([(x, 268 - 26 * x / W + k * 13 + 6 * math.sin(x / 60 + k * 1.7)) for x in range(-10, W + 20, 14)], c, 5 if k % 4 else 8)
    for y in (262, 402):
        s.line([(x, y - 26 * x / W + 5 * math.sin(x / 30 + y)) for x in range(-10, W + 20, 12)], (222, 210, 184), 5)
    s.line([(260, 340), (380, 322)], WOOD_DARK, 15)
    return s.done()


@scene
def trampa_del_culto():
    s = field(200, gap=(20, 748), glow=(70, 44, 22))
    s.oval(384, 330, 260, 72, None, (120, 116, 112), 30)
    s.oval(384, 330, 256, 70, None, (232, 230, 224), 17)
    s.oval(384, 330, 180, 46, None, (150, 146, 142), 7)
    s.line([(204, 330), (564, 330)], (196, 192, 186), 6)
    s.line([(384, 284), (384, 376)], (196, 192, 186), 6)
    r = random.Random(4)
    for _ in range(160):
        a = r.random() * math.tau
        s.oval(384 + math.cos(a) * r.gauss(256, 16), 330 + math.sin(a) * r.gauss(70, 7), 3, 2, (226, 224, 218))
    for x, y, h in ((384, 264, 58), (128, 338, 76), (640, 338, 76), (384, 412, 92)):
        candle(s, x, y, h, 13, (26, 22, 28))
    return s.done()


@scene
def nido_de_avispas():
    s = field(330, gap=(150, 618), moon=False)  # the nest turned into one
    for x, l in ((330, 30), (384, 0), (440, -30)):
        cane(s, x, 440, 420, (104, 114, 52), l, w=14)
    c = (128, 118, 104)
    s.glow(384, 210, 220, (60, 46, 26))
    nest = [(384, 44), (430, 66), (482, 120), (500, 186), (486, 250), (446, 304), (400, 338), (360, 332), (312, 290), (278, 232), (272, 170), (296, 108), (340, 62)]
    s.poly([(x + 8, y + 8) for x, y in nest], _tone(c, 0.45))
    s.poly(nest, _tone(c, 0.8))
    s.oval(366, 170, 78, 96, c)
    q = random.Random(9)
    for _ in range(120):  # torn paper scales, no stripes: stripes were painted as a balloon
        x, y = q.randint(284, 486), q.randint(70, 316)
        if ((x - 386) / 100) ** 2 + ((y - 192) / 128) ** 2 < 1:
            w = q.randint(12, 26)
            s.d.arc([(x - w) * K, (y - w * 0.6) * K, (x + w) * K, (y + w * 0.6) * K], 10, 170, fill=q.choice([(92, 80, 68), (168, 156, 136), (74, 62, 52)]), width=3 * K)
    s.oval(394, 306, 24, 17, (12, 9, 9))
    r = random.Random(5)
    for _ in range(34):
        x, y = 384 + r.choice((-1, 1)) * r.randint(110, 270), r.randint(70, 390)
        q = r.uniform(0.5, 1.0)
        for a in (-1, 1):
            s.oval(x + a * 6 * q, y - 9 * q, 5 * q, 11 * q, (120, 128, 130))
        s.oval(x - 9 * q, y, 10 * q, 5 * q, INK)
        s.oval(x + 4 * q, y - 1, 6 * q, 5 * q, INK)
        s.oval(x + 12 * q, y, 4 * q, 4 * q, (150, 70, 20))
    return s.done()


@scene
def rueda_de_carreta():
    s = field(250, gap=(560, 640))
    s.poly([(0, 250), (330, 262), (420, 300), (560, 432), (0, 432)], (112, 78, 48))
    s.poly([(330, 262), (420, 300), (560, 432), (440, 432), (350, 330)], (70, 46, 32))
    s.poly([(420, 300), (768, 400), (768, 432), (550, 432)], (30, 22, 18))
    for x, y in ((390, 320), (460, 380), (420, 400), (500, 410)):
        rock(s, x, y, 24, 18, (120, 88, 60), False)
    wheel(s, 318, 146, 130)
    s.line([(206, 262), (300, 276)], (60, 40, 26), 7)
    for k in range(4):
        s.d.arc([(430 + k * 26) * K, (60 + k * 34) * K, (640 + k * 26) * K, (130 + k * 34) * K], 200, 330, fill=(84, 90, 108), width=4 * K)
    return s.done()


# --- Pueblo Fantasma -----------------------------------------------------------------------------------------------------

@scene
def campana_rajada():
    s = town(250)
    s.oval(390, 398, 220, 22, (22, 24, 32))
    P = lambda *a: [(390 + u, 396 - v) for u, v in a]
    s.oval(390, 126, 30, 22, None, BRASS_DARK, 11)
    cast_bell(s, ((30, 272), (66, 266), (88, 246), (99, 210), (105, 160), (116, 100), (138, 54), (174, 14)), lambda u, v: (390 + u, 396 - v))
    for v, u in ((206, 100), (192, 102), (78, 126), (64, 133)):
        s.d.arc([(390 - u) * K, (396 - v - 14) * K, (390 + u) * K, (396 - v + 14) * K], 0, 180, fill=BRASS_DARK, width=4 * K)
    s.d.chord([216 * K, 362 * K, 564 * K, 404 * K], 0, 180, fill=BRASS_DARK)
    s.line(P((-4, 12), (18, 60), (-10, 104), (20, 150), (0, 196), (16, 240)), (12, 10, 12), 15)
    s.line(P((20, 150), (54, 172)), (12, 10, 12), 6)
    s.line(P((-10, 104), (-46, 90)), (12, 10, 12), 6)
    for x, y in ((180, 402), (590, 396), (620, 414)):
        rock(s, x, y, 28, 20, STONE_LIGHT, False)
    return s.done()


SILVER, SILVER_DARK, SILVER_LIGHT = (156, 160, 170), (74, 78, 90), (226, 230, 238)


@scene
def relicario_poseido():
    s = Scene((20, 22, 40), (40, 16, 24))
    s.d.rectangle([0, 300 * K, W * K, H * K], fill=(70, 18, 30))
    for k in range(9):
        s.line([(k * 100 - 40, 300), (k * 120 - 90, H)], (44, 10, 20), 13)
    s.glow(384, 190, 280, (110, 16, 16), 210)
    for x, w, h in ((70, 60, 300), (700, 64, 300)):
        s.box(x - w, 0, x + w, h, 6, (34, 26, 34))
        s.line([(x + (w - 12 if x < 384 else 12 - w), 0), (x + (w - 12 if x < 384 else 12 - w), h)], (62, 48, 58), 8)
    s.poly([(290, 390), (478, 390), (440, 352), (328, 352)], SILVER)
    s.line([(384, 356), (384, 290)], SILVER_DARK, 28)
    s.oval(384, 322, 34, 11, SILVER_LIGHT)
    for k in range(24):
        a = math.tau * k / 24
        l = 160 if k % 2 else 142
        s.line([(384 + math.cos(a) * 100, 180 + math.sin(a) * 100), (384 + math.cos(a) * l, 180 + math.sin(a) * l)], SILVER_LIGHT if k % 2 else SILVER, 9)
    s.oval(384, 180, 116, 116, SILVER_DARK)
    s.oval(384, 180, 109, 109, SILVER)
    for k in range(16):
        a = math.tau * k / 16
        s.oval(384 + math.cos(a) * 94, 180 + math.sin(a) * 94, 7, 7, SILVER_LIGHT)
    s.oval(384, 180, 82, 82, (34, 8, 14))  # dark behind the bone: on bright red it was painted as a flame
    s.add(lambda d: d.ellipse([318 * K, 114 * K, 450 * K, 246 * K], outline=(110, 14, 12), width=16 * K), 10)
    c = (176, 160, 122)  # a thin old finger bone, waisted and stained
    s.poly([(334, 206), (344, 184), (362, 186), (386, 178), (406, 166), (418, 150), (434, 168), (424, 182), (408, 182), (388, 192), (366, 202), (352, 216)], _tone(c, 0.55))
    s.poly([(334, 202), (344, 180), (362, 182), (386, 174), (406, 162), (418, 146), (432, 163), (422, 177), (406, 177), (386, 187), (364, 197), (350, 211)], c)
    s.line([(352, 192), (384, 182), (414, 164)], (216, 204, 168), 5)
    for x, y in ((372, 188), (398, 174), (346, 200)):
        s.line([(x, y), (x + 7, y + 6)], (84, 64, 44), 3)
    s.line([(384, 40), (384, 8)], SILVER_LIGHT, 7)
    s.line([(370, 20), (398, 20)], SILVER_LIGHT, 7)
    return s.done()


@scene
def archivo_del_cabildo():
    s = cellar(320, (0.5, 0.4), (40, 46, 56))
    r = random.Random(5)
    P = [(196, 176, 118), (176, 150, 92), (214, 198, 148), (150, 124, 80)]
    for x0, x1 in ((30, 340), (428, 738)):
        s.box(x0, 20, x1, 372, 2, WOOD_DARK)
        for y in (120, 204, 288, 366):
            s.box(x0 + 10, y - 80, x1 - 10, y, 1, (22, 18, 18))
            x = x0 + 16
            while x < x1 - 50:
                if r.random() < 0.5:
                    h = r.randint(26, 60)
                    for k in range(h // 7):
                        s.box(x + r.randint(-3, 3), y - 7 - k * 7, x + 54 + r.randint(-4, 4), y - k * 7 - 1, 1, r.choice(P))
                    s.line([(x + 27, y - h), (x + 27, y)], (120, 60, 44), 4)
                    x += 62
                else:
                    w = r.randint(14, 22)
                    s.box(x, y - r.randint(50, 70), x + w, y, 2, r.choice([(104, 58, 42), (70, 66, 54), (128, 98, 60)]))
                    x += w + 3
            s.box(x0 + 4, y, x1 - 4, y + 9, 1, WOOD)
    for _ in range(26):
        x, y, a = r.randint(150, 620), r.randint(376, 424), r.uniform(-0.6, 0.6)
        c, d = math.cos(a) * 32, math.sin(a) * 14
        s.poly([(x - c, y - d - 9), (x + c, y + d - 9), (x + c + 9, y + d + 10), (x - c + 9, y - d + 10)], r.choice(P))
    s.poly([(344, 0), (424, 0), (450, 372), (318, 372)], (44, 46, 56))
    s.box(350, 60, 418, 170, 30, (110, 134, 168))
    s.glow(384, 110, 120, (48, 62, 82))
    return s.done()


@scene
def nicho_del_santo():
    s = cellar(431, (0.5, 0.45), (34, 42, 58))
    s.box(224, 6, 544, 440, 150, STONE_LIGHT)
    s.box(248, 30, 520, 440, 130, (20, 20, 28))
    s.glow(384, 200, 190, (56, 60, 70))
    robe = (106, 72, 52)
    s.poly([(330, 150), (438, 150), (474, 440), (294, 440)], robe)
    for x in (330, 362, 398, 432):
        s.line([(384 + (x - 384) * 0.7, 180), (x, 430)], _tone(robe, 0.6), 6)
    for pts in (((350, 200), (356, 260), (344, 320)), ((420, 220), (410, 300))):
        s.line(pts, (30, 22, 20), 4)
    skin = (182, 146, 106)
    s.oval(384, 104, 36, 46, skin)
    s.poly([(346, 100), (350, 56), (384, 44), (418, 56), (422, 100), (408, 74), (360, 74)], (70, 48, 34))
    for a in (-1, 1):
        s.oval(384 + a * 14, 100, 7, 4, (232, 224, 206))
        s.oval(384 + a * 14, 100, 3, 3, INK)
        s.line([(384 + a * 50, 166), (384 + a * 90, 230), (384 + a * 54, 258)], robe, 30)
        s.oval(384 + a * 44, 258, 19, 14, skin)
        for k in range(4):
            x = 384 + a * (30 + k * 11)
            s.line([(x, 266), (x + a * 4, 306 + k * 6), (x + a * 20, 344 + k * 7), (x + a * 44, 352 + k * 2)], (226, 208, 158), 6)
    s.line([(374, 126), (394, 126)], (110, 60, 50), 4)
    s.d.arc([328 * K, 30 * K, 440 * K, 150 * K], 180, 360, fill=BRASS_LIGHT, width=6 * K)
    return s.done()


@scene
def confesionario():
    s = nave(300)
    w = (120, 76, 44)
    s.oval(384, 408, 220, 14, (26, 26, 34))
    s.box(204, 90, 564, 402, 4, _tone(w, 0.6))
    s.poly([(190, 96), (240, 60), (330, 54), (384, 14), (438, 54), (528, 60), (578, 96)], _tone(w, 1.25))
    s.line([(384, 16), (384, -4)], BRASS_LIGHT, 5)
    s.box(196, 92, 572, 112, 2, w)
    for x in (204, 318, 436, 550):
        s.box(x, 110, x + 14, 402, 2, _tone(w, 1.3))
    s.box(334, 120, 434, 250, 40, (14, 10, 14))
    s.poly([(334, 132), (366, 124), (356, 250), (334, 250)], (96, 40, 80))
    s.poly([(434, 132), (402, 124), (412, 250), (434, 250)], (96, 40, 80))
    s.box(334, 250, 434, 396, 2, w, _tone(w, 0.5), 4)
    for x0 in (222, 454):
        s.box(x0, 130, x0 + 92, 270, 30, (10, 10, 14))
        for k in range(-6, 12):
            for d in (-1, 1):
                a, b = (x0 + 4 + k * 15, 134), (x0 + 4 + k * 15 + d * 136, 266)
                s.line([(max(x0 + 4, min(x0 + 88, a[0])), 134 if x0 + 4 <= a[0] <= x0 + 88 else 134 + abs(a[0] - max(x0 + 4, min(x0 + 88, a[0])))), (max(x0 + 4, min(x0 + 88, b[0])), 266 if x0 + 4 <= b[0] <= x0 + 88 else max(134, 266 - abs(b[0] - max(x0 + 4, min(x0 + 88, b[0])))))], _tone(w, 0.95), 3)
        s.box(x0, 280, x0 + 92, 396, 2, w, _tone(w, 0.5), 4)
    s.glow(384, 200, 240, (34, 40, 54), 160)
    return s.done()


@scene
def pila_bautismal():
    s = nave(290)
    c = (142, 140, 142)
    s.oval(384, 412, 130, 15, (26, 26, 34))
    s.poly([(300, 412), (468, 412), (440, 380), (328, 380)], c)
    s.poly([(346, 384), (422, 384), (412, 300), (356, 300)], _tone(c, 0.75))
    s.d.chord([224 * K, 100 * K, 544 * K, 318 * K], 0, 180, fill=c)
    s.d.chord([224 * K, 100 * K, 400 * K, 318 * K], 90, 180, fill=_tone(c, 0.72))
    for x in range(258, 520, 32):
        s.line([(x, 226), (384 + (x - 384) * 0.5, 300)], _tone(c, 0.6), 4)
    s.oval(384, 208, 164, 44, _tone(c, 1.25))
    s.oval(384, 210, 144, 35, (20, 34, 58))
    s.oval(384, 214, 30, 11, MOON)
    s.glow(384, 212, 90, (44, 56, 76), 26)
    s.line([(280, 212), (330, 215)], (96, 120, 156), 3)
    s.line([(440, 220), (496, 214)], (96, 120, 156), 3)
    return s.done()


@scene
def procesion_de_cera():
    s = town(250)
    wax = (212, 196, 154)
    for i, (x, b, h) in enumerate(((620, 300, 130), (560, 316, 156), (484, 336, 190), (386, 362, 236), (262, 394, 292), (100, 430, 350))):
        q = h / 100
        c = _tone(wax, 0.78 + i * 0.05)
        robe = [(134, 112, 96), (150, 124, 92), (120, 106, 104)][i % 3]
        s.poly([(x - 11 * q, b - 76 * q), (x + 11 * q, b - 76 * q), (x + 20 * q, b), (x - 20 * q, b)], robe)
        s.poly([(x + 3 * q, b - 76 * q), (x + 11 * q, b - 76 * q), (x + 20 * q, b), (x + 6 * q, b)], _tone(robe, 0.6))
        s.oval(x + 1.5 * q, b - 87 * q, 11 * q, 14 * q, _tone(robe, 0.75))
        s.oval(x - 2 * q, b - 86 * q, 7.5 * q, 10 * q, c)
        for u in (-5, 0.5):
            s.oval(x + u * q, b - 88 * q, 1.7 * q, 1.5 * q, INK)
        s.line([(x - 4.5 * q, b - 80.5 * q), (x + 0.5 * q, b - 80.5 * q)], INK, 1.4 * q)
        s.line([(x + 3 * q, b - 84 * q), (x + 3.6 * q, b - 70 * q)], c, 2.6 * q)
        s.line([(x + 2 * q, b - 66 * q), (x - 7 * q, b - 54 * q)], robe, 7 * q)
        s.oval(x - 8 * q, b - 54 * q, 3 * q, 3 * q, c)
        for u in (-14, -5, 7, 15):
            s.line([(x + u * q, b - 12 * q), (x + u * q, b + 2 * q)], c, 3 * q)
        s.oval(x, b + 1, 24 * q, 4 * q, _tone(c, 0.7))
    return s.done()


@scene
def reloj_de_la_torre():
    s = Scene((14, 24, 50), (44, 54, 74))
    s.oval(100, 80, 34, 34, MOON)
    s.glow(100, 80, 150, (44, 56, 76))
    c = (112, 110, 114)
    s.box(196, -20, 572, 450, 2, c)
    r = random.Random(3)
    for i, y in enumerate(range(-20, 440, 36)):
        for x in range(170 + (i % 2) * 36, 572, 72):
            s.box(max(198, x + 2), y + 2, min(570, x + 70), y + 34, 4, _tone(c, r.uniform(0.75, 1.05)))
    for pts in (((572, 60), (520, 100), (540, 160), (572, 180)), ((196, 300), (240, 330), (222, 400), (196, 410))):
        s.poly(pts, (30, 40, 62))
    s.oval(384, 214, 180, 180, (54, 50, 56))
    s.oval(384, 214, 168, 168, (212, 200, 166))
    s.oval(384, 214, 116, 116, None, (120, 106, 84), 3)
    for k in range(12):
        a = math.tau * k / 12
        s.line([(384 + math.cos(a) * 126, 214 + math.sin(a) * 126), (384 + math.cos(a) * 156, 214 + math.sin(a) * 156)], INK, 13 if k % 3 == 0 else 8)
    h, m = math.radians((8 + 50 / 60) * 30 - 90), math.radians(300 - 90)
    s.line([(384, 214), (384 + math.cos(h) * 50 + 6, 214 + math.sin(h) * 50 - 8), (384 + math.cos(h) * 88, 214 + math.sin(h) * 88)], (24, 20, 24), 15)
    s.line([(384, 214), (384 + math.cos(m) * 80 - 6, 214 + math.sin(m) * 80 + 7), (384 + math.cos(m) * 140, 214 + math.sin(m) * 140)], (24, 20, 24), 10)
    s.oval(384, 214, 15, 15, BRASS_DARK)
    s.line([(300, 90), (330, 150), (312, 190)], (90, 80, 66), 3)
    s.mist(410, 80, (46, 56, 72), 8)
    return s.done()


@scene
def casa_del_teniente():
    s = Scene((50, 46, 50), (40, 36, 40))
    s.d.rectangle([0, 0, W * K, 300 * K], fill=(104, 88, 74))
    for x0, y0, x1, y1 in ((20, 30, 120, 110), (650, 190, 750, 280)):
        s.box(x0, y0, x1, y1, 16, (66, 46, 34))
        for x in range(x0 + 8, x1, 15):
            s.line([(x, y0 + 4), (x + 2, y1 - 4)], (160, 134, 84), 6)
    s.d.rectangle([0, 300 * K, W * K, H * K], fill=(60, 46, 38))
    s.box(570, 50, 690, 210, 4, (84, 116, 160), WOOD_DARK, 10)
    s.line([(630, 54), (630, 206)], WOOD_DARK, 6)
    s.line([(574, 130), (686, 130)], WOOD_DARK, 6)
    s.glow(630, 130, 170, (44, 56, 78))
    s.add(lambda d: d.polygon([(570 * K, 60 * K), (690 * K, 210 * K), (420 * K, H * K), (180 * K, H * K)], fill=(18, 24, 36)), 14)
    s.poly([(210, 30), (520, 40), (512, 206), (218, 200)], (210, 190, 142))
    for pts in (((240, 60), (300, 90), (290, 140), (350, 180)), ((330, 44), (380, 90), (460, 100), (506, 150)), ((224, 150), (290, 140), (380, 90))):
        s.line(pts, (120, 84, 54), 4)
    s.line([(260, 180), (340, 130), (440, 170)], (150, 40, 34), 4)
    for x, y in ((216, 36), (514, 46), (222, 194), (506, 200)):
        s.oval(x, y, 6, 6, (180, 40, 36))
    s.oval(440, 170, 9, 9, None, (150, 40, 34), 4)
    table(s, 150, 620, 310, 24)
    s.box(180, 334, 330, 432, 2, WOOD, WOOD_DARK, 4)
    s.box(440, 334, 590, 432, 2, WOOD, WOOD_DARK, 4)
    s.oval(300, 278, 62, 11, INK)
    s.poly([(250, 272), (254, 244), (276, 232), (326, 232), (348, 244), (350, 272)], (36, 48, 78))
    s.oval(300, 256, 10, 10, BRASS_LIGHT)
    s.poly([(420, 290), (440, 276), (520, 276), (524, 292)], (222, 212, 186))
    return s.done()


@scene
def carreta_de_la_romeria():
    s = town(250)
    s.oval(400, 414, 270, 14, (24, 26, 34))
    s.poly([(210, 200), (620, 200), (636, 272), (222, 272)], (188, 62, 34))
    for x in range(236, 620, 42):
        s.oval(x, 236, 13, 13, (240, 196, 84))
        s.oval(x, 236, 7, 7, (38, 106, 150))
    s.line([(212, 204), (620, 204)], (240, 196, 84), 9)
    s.line([(230, 272), (30, 350)], (206, 120, 44), 16)
    for x, w in ((270, 44), (560, 48)):
        s.poly([(x - w, 136), (x + w, 136), (x + w * 0.8, 200), (x - w * 0.8, 200)], (176, 130, 72))
        for y in (152, 170, 188):
            s.line([(x - w * 0.9, y), (x + w * 0.9, y)], (120, 82, 44), 4)
    r = random.Random(6)
    for _ in range(170):
        x = r.randint(226, 612)
        y = 196 - r.random() * (74 - abs(x - 410) * 0.12) - (40 if abs(x - 270) < 44 or abs(x - 560) < 48 else 0)
        s.oval(x, y, r.randint(6, 12), r.randint(6, 11), r.choice([(236, 90, 110), (250, 216, 90), (236, 232, 224), (214, 60, 50), (180, 110, 210), LEAF]))
    for x in (374, 410, 446):
        candle(s, x, 126, 56, 8, (236, 226, 196), lit=False)
    wheel(s, 420, 300, 112)
    return s.done()


@scene
def pozo_de_los_deseos():
    s = town(250)
    s.oval(384, 408, 180, 16, (24, 26, 34))
    c = (120, 118, 122)
    s.box(244, 280, 524, 406, 10, _tone(c, 0.7))
    for i, y in enumerate(range(286, 404, 30)):
        for x in range(232 + (i % 2) * 30, 530, 60):
            s.box(max(244, x), y, min(524, x + 56), y + 27, 6, _tone(c, 0.85 + 0.12 * ((x + i) % 3)))
    s.oval(384, 282, 150, 48, _tone(c, 1.2))
    s.oval(384, 284, 116, 34, (8, 10, 16))
    s.glow(384, 294, 60, (120, 90, 26), 22)
    for x in (256, 512):
        s.line([(x, 290), (x, 110)], WOOD, 17)
    s.poly([(210, 120), (300, 56), (468, 56), (558, 120)], (116, 62, 46))
    s.line([(210, 120), (558, 120)], (60, 32, 26), 8)
    s.line([(256, 160), (512, 160)], WOOD_LIGHT, 14)
    s.line([(384, 166), (384, 264)], (186, 160, 112), 6)
    r = random.Random(3)
    for _ in range(20):
        a = r.uniform(0.1, math.pi - 0.1)
        s.oval(384 + math.cos(a) * 134, 284 + math.sin(a) * 41, 9, 5, r.choice([BRASS_LIGHT, (226, 226, 222), (206, 130, 80)]), INK, 1)
    return s.done()


@scene
def escuela_vacia():
    s = Scene((34, 38, 50), (40, 36, 40))
    s.d.rectangle([0, 0, W * K, 262 * K], fill=(84, 90, 92))
    s.d.rectangle([0, 200 * K, W * K, 262 * K], fill=(62, 56, 52))
    s.d.rectangle([0, 262 * K, W * K, H * K], fill=(78, 58, 44))
    s.box(214, 50, 554, 200, 3, (28, 50, 44), WOOD, 11)
    for k in range(6):
        s.line([(250, 76 + k * 19), (300 + (k % 3) * 14, 76 + k * 19)], (168, 178, 170), 4)
        if k < 3:
            s.line([(350, 76 + k * 19), (412, 76 + k * 19)], (168, 178, 170), 4)
    for x in (50, 630):
        s.box(x, 40, x + 90, 180, 2, (92, 124, 168), WOOD_DARK, 7)
        s.line([(x + 45, 44), (x + 45, 176)], WOOD_DARK, 5)
        s.line([(x + 4, 110), (x + 86, 110)], WOOD_DARK, 5)
        s.poly([(x + 50, 50), (x + 80, 60), (x + 66, 90), (x + 84, 100), (x + 50, 104)], (30, 40, 66))
        s.glow(x + 45, 110, 120, (36, 46, 66))
    for y, q, xs in ((286, 0.62, (200, 330, 460, 590)), (340, 0.92, (130, 310, 480, 660)), (420, 1.35, (110, 384, 660))):
        for x in xs:
            s.line([(x - 48 * q, y), (x - 44 * q, y - 50 * q)], IRON_DARK, 7 * q)
            s.line([(x + 48 * q, y), (x + 44 * q, y - 50 * q)], IRON_DARK, 7 * q)
            s.poly([(x - 48 * q, y - 72 * q), (x + 48 * q, y - 72 * q), (x + 58 * q, y - 48 * q), (x - 58 * q, y - 48 * q)], WOOD_LIGHT)
            s.box(x - 58 * q, y - 48 * q, x + 58 * q, y - 34 * q, 2, WOOD)
            s.box(x - 40 * q, y - 14 * q, x + 40 * q, y - 5 * q, 2, WOOD)
    return s.done()


@scene
def altar_del_porton():
    s = Scene((44, 46, 58), (36, 36, 46))
    s.d.rectangle([0, 0, W * K, 330 * K], fill=(132, 126, 120))
    s.d.rectangle([0, 330 * K, W * K, H * K], fill=(58, 54, 58))
    for x, y, z in ((90, 80, 60), (690, 120, 70), (60, 270, 50), (700, 280, 40)):
        s.oval(x, y, z, z * 0.7, (108, 100, 96))
    g = (22, 20, 22)
    s.d.arc([254 * K, 14 * K, 514 * K, 274 * K], 180, 360, fill=g, width=13 * K)
    s.line([(260, 144), (260, 310)], g, 13)
    s.line([(508, 144), (508, 310)], g, 13)
    for x in range(290, 500, 31):
        s.line([(x, 24 + abs(x - 384) ** 1.7 / 40), (x, 310)], g, 6)
    s.line([(384, 14), (384, 310)], g, 10)
    for y in (144, 230):
        s.line([(260, y), (508, y)], g, 8)
    s.poly([(190, 306), (578, 306), (606, 336), (162, 336)], (92, 26, 34))
    s.poly([(162, 336), (606, 336), (600, 432), (168, 432)], (62, 16, 24))
    for x in range(190, 600, 40):
        s.line([(x, 338), (x - 4, 430)], (40, 10, 16), 6)
    for x, h in ((206, 56), (256, 80), (312, 46), (456, 46), (512, 80), (562, 56)):
        candle(s, x, 326, h, 12, (30, 26, 32))
    s.poly([(350, 328), (360, 306), (410, 306), (420, 328)], BRASS_DARK)
    s.oval(385, 306, 26, 7, BRASS_LIGHT)
    return s.done()


@scene
def ropero_del_luto():
    s = cellar(340, (0.5, 0.45), (40, 48, 62))
    s.box(214, 20, 554, 408, 6, WOOD_DARK)
    s.box(230, 44, 538, 392, 2, (36, 26, 24))
    s.poly([(196, 44), (250, 16), (384, 4), (518, 16), (572, 44)], WOOD_LIGHT)
    s.poly([(214, 44), (100, 74), (100, 420), (214, 396)], WOOD)
    s.poly([(196, 70), (118, 90), (118, 230), (196, 222)], _tone(WOOD, 0.7))
    s.poly([(196, 240), (118, 250), (118, 396), (196, 376)], _tone(WOOD, 0.7))
    s.poly([(554, 44), (668, 74), (668, 420), (554, 396)], WOOD)
    s.poly([(572, 70), (650, 90), (650, 396), (572, 376)], (104, 122, 142))
    s.line([(230, 66), (538, 66)], BRASS_LIGHT, 7)
    for i, x in enumerate((266, 324, 384, 444, 502)):
        c = [(30, 28, 36), (44, 42, 52), (24, 22, 30)][i % 3]
        s.d.arc([(x - 8) * K, 56 * K, (x + 8) * K, 76 * K], 180, 90, fill=IRON_LIGHT, width=3 * K)
        s.poly([(x - 8, 78), (x + 8, 78), (x + 25, 92), (x + 19, 190), (x + 33, 376), (x - 33, 376), (x - 19, 190), (x - 25, 92)], c)
        for u in (-14, 0, 14):
            s.line([(x + u * 0.5, 196), (x + u, 370)], _tone(c, 1.9), 3)
        s.line([(x - 18, 188), (x + 18, 188)], _tone(c, 2.0), 5)
        for u in range(-9, 10, 6):
            s.oval(x + u, 88, 3.4, 5, (120, 118, 132))
    return s.done()


@scene
def fotografia_del_pueblo():
    s = cellar(120, (0.5, 0.6), (50, 48, 50))
    s.poly([(0, 110), (W, 110), (W, H), (0, H)], WOOD_DARK)
    for y in (160, 230, 320):
        s.line([(0, y), (W, y)], _tone(WOOD_DARK, 0.7), 3)
    s.glow(384, 260, 300, (52, 50, 50), 190)
    s.poly([(160, 60), (620, 60), (668, 400), (112, 400)], BRASS_DARK)
    s.poly([(168, 66), (612, 66), (656, 392), (124, 392)], BRASS)
    s.poly([(190, 88), (588, 88), (626, 366), (154, 366)], (196, 176, 138))
    s.poly([(190, 88), (588, 88), (600, 176), (178, 176)], (214, 200, 168))
    c = (120, 98, 72)
    s.poly([(330, 184), (330, 124), (350, 98), (370, 124), (370, 140), (420, 140), (420, 184)], c)
    s.poly([(190, 184), (194, 140), (300, 140), (300, 184)], _tone(c, 1.15))
    s.poly([(450, 184), (450, 144), (584, 144), (588, 184)], _tone(c, 1.15))
    r = random.Random(4)
    for y in range(196, 364, 13):
        q = 0.5 + (y - 196) / 168
        half = 200 + 34 * (y - 196) / 168
        for x in range(int(390 - half), int(390 + half), int(20 * q) + 4):
            u = x + r.randint(-4, 4)
            k = r.choice([(66, 48, 36), (96, 76, 56), (150, 126, 94), (48, 36, 30)])
            s.poly([(u - 8 * q, y + 18 * q), (u - 6 * q, y + 3 * q), (u + 6 * q, y + 3 * q), (u + 8 * q, y + 18 * q)], k)
            s.oval(u, y - 2 * q, 5 * q, 6 * q, (190, 160, 120))
            if r.random() < 0.5:
                s.oval(u, y - 6 * q, 9 * q, 2.6 * q, (70, 54, 40))
    s.poly([(154, 366), (626, 366), (656, 392), (124, 392)], BRASS)
    for pts in (((520, 100), (470, 170), (500, 230), (430, 300), (450, 364)), ((470, 170), (390, 150), (300, 200)), ((500, 230), (606, 260)), ((430, 300), (330, 330))):
        s.line(pts, (240, 244, 246), 3)
    return s.done()


@scene
def piso_de_la_nave():
    s = nave(230)
    r = random.Random(6)
    for i in range(6):
        t0, t1 = (i / 6) ** 1.4, ((i + 1) / 6) ** 1.4
        y0, y1 = 230 + 202 * t0, 230 + 202 * t1
        for k in range(-5, 5):
            f = lambda t: 70 + 90 * t
            c = _tone((128, 120, 122) if (i + k) % 2 else (92, 70, 66), r.uniform(0.85, 1.1))
            s.poly([(384 + k * f(t0), y0), (384 + (k + 1) * f(t0), y0), (384 + (k + 1) * f(t1), y1), (384 + k * f(t1), y1)], c)
    s.poly([(270, 290), (330, 270), (420, 276), (500, 268), (540, 306), (520, 350), (560, 384), (460, 400), (390, 386), (300, 404), (230, 372), (262, 330)], (6, 6, 10))
    for x, y, a in ((290, 300, 0.3), (500, 300, -0.5), (470, 382, 0.2), (300, 382, -0.3), (400, 290, 0.6)):
        c, d = math.cos(a) * 34, math.sin(a) * 30
        s.poly([(x - c, y - d), (x + d * 0.6, y - 15), (x + c, y + d), (x - d * 0.6, y + 15)], (150, 142, 142))
        s.line([(x - d * 0.6, y + 16), (x + c, y + d + 3)], (50, 46, 52), 6)
    return s.done()


@scene
def campanario_inestable():
    s = town(330, houses=False)
    house(s, -40, 200, 220, 340, (76, 78, 90))
    house(s, 600, 810, 210, 340, (70, 74, 88))
    c = (124, 118, 118)
    P = lambda *a: [(330 + u + v * 0.30, 350 - v) for u, v in a]
    s.poly(P((-84, 0), (84, 0), (76, 340), (-76, 340)), c)
    s.poly(P((20, 0), (84, 0), (76, 340), (24, 340)), _tone(c, 0.65))
    for v in range(30, 330, 34):
        s.line(P((-80, v), (80, v)), _tone(c, 0.55), 3)
    s.poly(P((-50, 190), (50, 190), (48, 282), (24, 306), (-24, 306), (-48, 282)), (14, 18, 34))
    x, y = P((0, 292))[0]
    bell(s, x - 6, y, 0.36)
    s.line(P((-90, 330), (90, 330)), _tone(c, 1.25), 12)
    s.line(P((-30, 0), (-10, 60), (-40, 110), (0, 160), (-20, 188)), INK, 8)
    s.line(P((0, 160), (50, 150), (76, 180)), INK, 5)
    for x, y, z in ((560, 90, 15), (590, 150, 20), (548, 200, 13), (610, 250, 22), (520, 280, 14), (570, 330, 24), (500, 372, 26), (620, 380, 18)):
        rock(s, x, y, z, z, (150, 142, 140), False)
    s.mist(360, 60, (44, 50, 64), 6)
    return s.done()


@scene
def reja_que_se_cierra():
    s = town(300, houses=False)
    c = (92, 92, 104)
    for x0, x1 in ((-10, 190), (578, 780)):
        s.box(x0, 150, x1, 350, 2, c)
        for i, y in enumerate(range(156, 350, 28)):
            for x in range(x0 + (i % 2) * 28, x1, 56):
                s.box(max(x0, x + 2), y, min(x1, x + 54), y + 25, 4, _tone(c, 0.75 + 0.1 * ((x + i) % 3)))
    for x in (190, 542):
        s.box(x - 6, 70, x + 42, 372, 3, _tone(c, 1.15))
        s.oval(x + 18, 58, 19, 19, _tone(c, 1.3))
    s.glow(384, 250, 190, (40, 50, 68), 130)
    iron = (30, 28, 34)
    for hinge, edge in ((232, 70), (540, 698)):
        for k in range(8):
            t = k / 7
            x = hinge + (edge - hinge) * t
            top, bot = 90 - 50 * t, 366 + 60 * t
            s.line([(x, top), (x, bot)], iron, 8 + 4 * t)
            s.line([(x - 2, top), (x - 2, bot)], (110, 108, 122), 2)
            s.poly([(x - 9 - 3 * t, top + 4), (x + 9 + 3 * t, top + 4), (x, top - 34 - 10 * t)], (110, 108, 122))
        for y0, y1 in ((112, 72), (230, 236), (350, 402)):
            s.line([(hinge, y0), (edge, y1)], iron, 11)
    return s.done()


@scene
def calle_que_se_repite():
    s = Scene((14, 24, 50), (50, 58, 78))
    s.oval(384, 60, 26, 26, MOON)
    s.glow(384, 60, 170, (44, 56, 76))
    s.poly([(0, H), (350, 238), (418, 238), (W, H)], (72, 74, 86))
    N = 6
    for i in range(N, 0, -1):
        t0, t1 = 0.62 ** i, 0.62 ** (i - 1)
        fog = 1 - i / (N + 2)
        for sg in (-1, 1):
            X = lambda t: 384 + sg * (18 + 400 * t)
            top, bot = (lambda t: 234 - 190 * t), (lambda t: 238 + 200 * t)
            c = tuple(int(a * fog + b * (1 - fog)) for a, b in zip((150, 132, 108), (60, 72, 96)))
            s.poly([(X(t0), top(t0)), (X(t1), top(t1)), (X(t1), bot(t1)), (X(t0), bot(t0))], c)
            s.poly([(X(t0), top(t0) - 26 * t0), (X(t1), top(t1) - 26 * t1), (X(t1) - sg * 40 * t1, top(t1) + 16 * t1), (X(t0) - sg * 40 * t0, top(t0) + 16 * t0)], _tone((140, 66, 48), 0.4 + fog * 0.6))
            a, b = t0 + (t1 - t0) * 0.3, t0 + (t1 - t0) * 0.62
            s.poly([(X(a), 234 - 60 * a), (X(b), 234 - 60 * b), (X(b), bot(b)), (X(a), bot(a))], _tone((52, 62, 84), 0.5 + 0.3 * (1 - fog)))
            s.line([(X(t1), top(t1)), (X(t1), bot(t1))], _tone(c, 0.55), 6 * t1 + 1)
            m = t0 + (t1 - t0) * 0.82
            s.oval(X(m) - sg * 24 * m, 234 - 80 * m, 11 * m + 1, 15 * m + 1, (255, 200, 104))
            s.glow(X(m) - sg * 24 * m, 234 - 80 * m, 70 * m + 6, (80, 54, 22))
    s.mist(240, 70, (50, 60, 78), 6)
    return s.done()


@scene
def susurros_del_atrio():
    s = town(300, houses=False)
    c = (98, 98, 112)
    s.box(-10, 60, 780, 320, 2, c)
    for x in (40, 190, 340, 490, 640):
        s.box(x, 110, x + 96, 380, 48, (16, 22, 40))
        s.d.rectangle([x * K, 312 * K, (x + 96) * K, 372 * K], fill=(58, 60, 70))
        s.d.arc([(x - 8) * K, 102 * K, (x + 104) * K, 214 * K], 180, 360, fill=_tone(c, 1.3), width=9 * K)
    for a, b in (((60, 340), (240, 250)), ((300, 380), (520, 270)), ((480, 220), (700, 330)), ((130, 180), (330, 200))):
        s.add(lambda d: d.line([(a[0] * K, a[1] * K), ((a[0] + b[0]) / 2 * K, (a[1] - 40) * K), (b[0] * K, b[1] * K)], fill=(54, 70, 88), width=36 * K), 16)
    for x, y, q in ((150, 240, 1.0), (300, 180, 0.8), (384, 292, 1.5), (560, 210, 1.1), (660, 300, 0.95), (230, 330, 0.8), (480, 370, 0.8)):
        s.glow(x, y, 80 * q, (54, 70, 86))
        s.oval(x, y - 10 * q, 32 * q, 44 * q, (150, 172, 188))
        s.poly([(x - 30 * q, y + 4 * q), (x + 30 * q, y + 4 * q), (x + 12 * q, y + 84 * q), (x - 6 * q, y + 66 * q), (x - 20 * q, y + 90 * q)], (104, 126, 146))
        for a in (-1, 1):
            s.oval(x + a * 12 * q, y - 20 * q, 7 * q, 9 * q, (20, 24, 40))
        s.oval(x, y + 12 * q, 10 * q, 16 * q, (14, 16, 30))
    return s.done()


@scene
def escalera_del_coro():
    s = nave(330)
    w = (128, 90, 56)
    s.box(372, 0, 402, 432, 3, _tone(w, 0.7))
    steps = []
    for i in range(18):
        a = math.radians(-150 + i * 46)
        steps.append((math.sin(a), i, a))
    for depth in (0, 1):
        for sn, i, a in steps:
            if (sn > 0) != bool(depth) or i in (4, 9, 13):
                continue
            y = 424 - i * 24
            x1, y1 = 387 + math.cos(a) * 170, y + sn * 40
            x2, y2 = 387 + math.cos(a + 0.6) * 170, y + math.sin(a + 0.6) * 40
            c = _tone(w, 1.15 if depth else 0.7)
            s.poly([(387, y), (x1, y1), (x2, y2)], c)
            s.poly([(x1, y1), (x2, y2), (x2, y2 + 13), (x1, y1 + 13)], _tone(c, 0.55))
            s.line([(x1, y1), (x1, y1 - 60)], _tone(w, 0.8), 6)
    for i, x0, y0 in ((4, 470, 330), (9, 280, 214), (13, 500, 118)):
        s.poly([(x0, y0), (x0 + 50, y0 + 14), (x0 + 36, y0 + 30), (x0 - 8, y0 + 16)], _tone(w, 0.9))
        s.line([(x0 + 52, y0 + 16), (x0 + 66, y0 + 8)], (206, 170, 120), 4)
    for x, y in ((250, 416), (560, 410), (600, 420)):
        s.line([(x, y), (x + 70, y - 12)], w, 12)
    return s.done()


# --- Ruinas Volcanicas ---------------------------------------------------------------------------------------------------

@scene
def altar_de_obsidiana():
    s = cave()
    o = (34, 32, 42)
    s.oval(384, 406, 250, 18, (12, 8, 8))
    s.poly([(220, 300), (548, 300), (530, 404), (238, 404)], (22, 20, 28))
    s.poly([(150, 250), (240, 196), (540, 196), (622, 250), (600, 300), (170, 300)], o)
    s.poly([(150, 250), (240, 196), (540, 196), (622, 250)], (58, 56, 72))
    s.poly([(262, 204), (330, 204), (250, 246), (178, 246)], (134, 134, 158))
    s.poly([(456, 200), (480, 200), (540, 246), (500, 246)], (110, 110, 134))
    for pts in (((290, 224), (480, 224)), ((290, 224), (260, 240)), ((480, 224), (514, 240)), ((384, 206), (384, 250)), ((384, 250), (384, 296))):
        s.line(pts, (190, 60, 24), 7)
        s.line(pts, (250, 140, 56), 2.5)
    for x in (300, 384, 468):
        s.add(lambda d: d.line([(u * K, v * K) for u, v in ((x, 190), (x - 14, 130), (x + 14, 70), (x, 10))], fill=(44, 30, 24), width=30 * K), 14)
    return s.done()


@scene
def tubo_de_lava():
    s = Scene((26, 20, 22), (34, 24, 24))
    r = random.Random(4)
    for i in range(10, 0, -1):
        z = i / 10
        c = int(28 + 36 * (1 - z))
        s.oval(384, 216 - 10 * (1 - z), 470 * z ** 1.2, 300 * z ** 1.2, (c + 22, c + 4, c))
        s.oval(384, 216 - 10 * (1 - z), 450 * z ** 1.2, 286 * z ** 1.2, (c + 4, c - 6, c - 4))
    s.glow(384, 208, 210, (190, 76, 16), 150)
    s.oval(384, 208, 40, 32, (255, 190, 90))
    s.poly([(360, 232), (408, 232), (600, 432), (168, 432)], (58, 42, 40))
    for k in range(7):
        t = (k / 7) ** 1.5
        y, half = 236 + 196 * t, 26 + 200 * t
        s.d.arc([(384 - half) * K, (y - 9 - 16 * t) * K, (384 + half) * K, (y + 9 + 16 * t) * K], 0, 180, fill=(118, 60, 40), width=int(4 + 5 * t) * K)
    return s.done()


@scene
def fragua_abandonada():
    s = cave((70, 26, 10))
    s.d.rectangle([0, 330 * K, W * K, H * K], fill=(54, 44, 42))
    s.poly([(150, 90), (210, 0), (380, 0), (440, 90)], (104, 92, 86))
    s.box(120, 90, 470, 120, 3, (132, 118, 108))
    s.box(130, 220, 460, 390, 4, (112, 98, 90))
    for i, y in enumerate(range(226, 388, 32)):
        for x in range(130 + (i % 2) * 34, 456, 68):
            s.box(x + 2, y, min(458, x + 66), y + 29, 5, _tone((126, 110, 100), 0.8 + 0.12 * ((x + i) % 3)))
    for x in (130, 430):
        s.box(x, 116, x + 30, 226, 2, (112, 98, 90))
    s.box(160, 120, 430, 222, 2, (26, 16, 16))
    s.glow(295, 200, 180, (190, 66, 14), 90)
    r = random.Random(5)
    for _ in range(80):
        s.oval(r.randint(170, 420), r.randint(194, 222), r.randint(6, 13), r.randint(5, 9), r.choice([EMBER, LAVA, (200, 50, 16), (110, 26, 16)]))
    s.oval(610, 404, 130, 13, (18, 12, 12))
    s.box(556, 340, 664, 404, 6, WOOD_DARK)
    a = (120, 118, 126)
    for sg, dx, rot in ((-1, -8, 0), (1, 10, 10)):
        s.poly([(610 + dx, 340 + rot), (610 + dx, 262 + rot), (610 + dx + sg * 70, 262 + rot * 2), (610 + dx + sg * (118 if sg < 0 else 74), 276 + rot * 2), (610 + dx + sg * 52, 300 + rot), (610 + dx + sg * 34, 312 + rot), (610 + dx + sg * 54, 340 + rot)], a)
        s.line([(610 + dx, 264 + rot), (610 + dx + sg * 70, 264 + rot * 2)], (206, 204, 212), 7)
    s.poly([(600, 254), (622, 268), (608, 300), (626, 342), (604, 342), (596, 300)], (10, 8, 10))
    return s.done()


@scene
def laguna_acida():
    s = Scene((28, 26, 40), (60, 44, 40))
    s.poly([(0, 60), (120, 90), (230, 60), (384, 110), (530, 56), (650, 96), (768, 50), (768, 300), (0, 300)], (74, 62, 60))
    for x in range(-20, W, 70):
        s.line([(x, 90), (x + 60, 200), (x + 40, 250)], (48, 40, 42), 9)
    s.oval(384, 330, 460, 118, (206, 184, 70))
    s.oval(384, 322, 420, 98, (150, 160, 90))
    s.oval(384, 316, 396, 86, (40, 178, 178))
    s.glow(384, 310, 330, (14, 60, 60), 100)
    for x in (190, 384, 560):
        s.add(lambda d: d.line([(u * K, v * K) for u, v in ((x, 290), (x - 22, 210), (x + 20, 130), (x - 10, 30))], fill=(60, 64, 62), width=54 * K), 22)
    r = random.Random(4)
    for _ in range(40):
        x = r.randint(0, W)
        s.oval(x, 418 - abs(x - 384) * 0.1 + r.randint(-8, 10), r.randint(8, 22), r.randint(4, 9), r.choice([(232, 206, 70), (196, 168, 60), (246, 230, 130)]))
    return s.done()


@scene
def nicho_de_ceniza():
    s = cave((60, 26, 12))
    s.box(204, 24, 564, 396, 150, (98, 84, 80))
    s.box(230, 50, 538, 384, 130, (22, 16, 18))
    s.glow(384, 220, 190, (96, 42, 16))
    s.box(190, 344, 578, 390, 3, (112, 98, 92))
    s.poly([(256, 344), (512, 344), (524, 374), (244, 374)], (132, 30, 34))
    for x in range(252, 524, 15):
        s.line([(x, 374), (x, 388)], BRASS_LIGHT, 4)
    s.oval(384, 338, 74, 12, CLAY_DARK)
    s.d.chord([264 * K, 130 * K, 504 * K, 344 * K], 0, 180, fill=CLAY)
    s.d.chord([264 * K, 130 * K, 360 * K, 344 * K], 90, 180, fill=CLAY_DARK)
    s.line([(286, 262), (482, 262)], CLAY_LIGHT, 7)
    s.oval(384, 236, 122, 28, CLAY_LIGHT)
    s.poly([(276, 236), (330, 192), (384, 168), (440, 194), (492, 236), (440, 254), (330, 254)], (158, 154, 152))
    s.poly([(384, 168), (440, 194), (492, 236), (440, 254), (400, 254)], (112, 108, 108))
    r = random.Random(2)
    for _ in range(50):
        s.oval(r.gauss(384, 50), r.randint(196, 250), 4, 3, r.choice([(196, 192, 188), (94, 90, 92)]))
    return s.done()


@scene
def estatua_fundida():
    s = volcano(300, cone=False)
    b, bl, bd = (128, 96, 52), (206, 164, 92), (60, 44, 32)
    s.box(270, 360, 498, 420, 4, STONE)
    s.poly([(340, 150), (428, 150), (462, 364), (306, 364)], b)
    s.poly([(340, 150), (366, 150), (346, 364), (306, 364)], bd)
    for x in (380, 408, 432):
        s.line([(386 + (x - 384) * 0.5, 180), (x, 356)], bd, 6)
    s.oval(384, 104, 36, 46, b)
    s.poly([(344, 112), (350, 62), (384, 46), (418, 62), (424, 112), (408, 84), (360, 84)], bd)
    s.oval(372, 100, 6, 4, INK)
    s.oval(398, 104, 6, 6, INK)
    s.line([(376, 126), (396, 128)], INK, 4)
    s.d.arc([320 * K, 28 * K, 448 * K, 156 * K], 180, 330, fill=bl, width=8 * K)
    for a in (-1, 1):
        s.line([(384 + a * 44, 168), (384 + a * 106, 196), (384 + a * 140, 136)], b, 32)
        for k in (-26, -9, 9, 26):
            x, y = 384 + a * 144 + k, 126
            s.line([(x * 0.5 + (384 + a * 140) * 0.5, y + 8), (x, y - 26), (x + k * 0.2 - a * 6, y - 56)], bl, 8)
    for x, y0, l in ((360, 140, 50), (404, 146, 70), (300, 200, 80), (270, 186, 54), (470, 200, 96), (500, 180, 60), (330, 330, 80), (384, 320, 90), (440, 330, 76)):
        s.line([(x, y0), (x + 2, y0 + l)], bl, 9)
        s.oval(x + 2, y0 + l, 7, 10, bl)
    s.oval(384, 420, 160, 14, bl)
    s.oval(384, 422, 130, 8, EMBER)
    return s.done()


@scene
def campamento_del_vulcanologo():
    s = volcano(290)
    t = (190, 156, 96)
    s.poly([(60, 390), (190, 150), (380, 196), (440, 390)], t)
    s.poly([(60, 390), (190, 150), (240, 390)], _tone(t, 0.6))
    s.poly([(190, 162), (150, 390), (228, 390)], (20, 14, 14))
    s.line([(300, 176), (314, 214), (304, 244), (322, 290)], (40, 28, 22), 9)
    s.line([(190, 152), (30, 400)], (176, 150, 110), 4)
    s.line([(380, 196), (500, 392)], (176, 150, 110), 4)
    s.box(484, 320, 716, 420, 2, WOOD)
    for y in (352, 386):
        s.line([(484, y), (716, y)], WOOD_DARK, 5)
    s.box(498, 298, 646, 322, 3, BRASS_DARK)
    s.box(516, 236, 620, 298, 6, (232, 224, 200))
    s.oval(516, 267, 13, 31, BRASS)
    s.oval(620, 267, 13, 31, BRASS_LIGHT)
    s.line([(526, 268), (544, 266), (552, 246), (560, 290), (568, 242), (576, 286), (584, 262), (608, 267)], (160, 34, 30), 3)
    s.line([(650, 312), (650, 222), (584, 250)], IRON_LIGHT, 6)
    s.poly([(634, 316), (650, 296), (680, 302), (712, 294), (726, 314), (682, 322)], (226, 214, 180))
    s.line([(680, 302), (682, 322)], (120, 100, 70), 3)
    return s.done()


@scene
def fumarola():
    s = volcano(260, cone=False, glow=(70, 34, 14))
    s.poly([(170, 350), (300, 326), (384, 340), (470, 318), (610, 340), (480, 356), (390, 372), (290, 358)], (8, 6, 6))
    r = random.Random(4)
    for _ in range(120):
        a = r.random() * math.tau
        x, y = 390 + math.cos(a) * r.randint(170, 250), 344 + math.sin(a) * r.randint(24, 48)
        z = r.randint(6, 15)
        s.poly([(x - z, y + 4), (x - 2, y - z * 1.3), (x + z, y + 4)], r.choice([(236, 208, 60), (204, 172, 50), (250, 234, 130)]))
    for x, w, c in ((384, 120, 74), (330, 80, 50), (450, 84, 50), (384, 60, 70)):
        s.add(lambda d: d.line([(u * K, v * K) for u, v in ((x, 346), (x - 20, 250), (x + 26, 150), (x - 16, 50), (x + 20, -30))], fill=(c, c, c), width=w * K), 26)
    return s.done()


@scene
def mina_de_azufre():
    s = Scene((60, 46, 34), (70, 54, 30))
    r = random.Random(7)
    for _ in range(70):
        x, y, z = r.randint(0, W), r.randint(10, 360), r.randint(40, 76)
        rock(s, x, y, z, z * 0.9, r.choice([(112, 96, 60), (92, 78, 54), (132, 112, 58)]), False)
    for _ in range(260):
        x, y = r.randint(0, W), r.randint(0, 330)
        s.oval(x, y, r.randint(4, 15), r.randint(3, 8), r.choice([(214, 184, 60), (186, 156, 50), (236, 212, 96)]))
    s.d.rectangle([0, 330 * K, W * K, H * K], fill=(134, 108, 50))
    s.poly([(250, 390), (262, 130), (506, 130), (518, 390)], (12, 9, 8))
    for x in (252, 502):
        s.box(x - 14, 110, x + 28, 396, 3, WOOD, WOOD_DARK, 3)
    s.box(216, 92, 566, 134, 3, WOOD_LIGHT, WOOD_DARK, 3)
    s.box(316, 180, 456, 196, 2, WOOD_DARK)
    for a in (-1, 1):
        s.line([(384 + a * 26, 330), (384 + a * 90, H)], IRON_LIGHT, 7)
    for y in (344, 366, 396):
        s.line([(384 - 40 - (y - 330), y), (384 + 40 + (y - 330), y)], WOOD_DARK, 9)
    s.poly([(560, 300), (690, 330), (668, 412), (548, 384)], IRON)
    s.poly([(560, 300), (548, 384), (524, 366), (536, 300)], IRON_DARK)
    s.line([(560, 300), (690, 330)], (176, 120, 80), 8)
    for x, y in ((694, 350), (680, 404)):
        s.oval(x, y, 19, 22, IRON_DARK, IRON_LIGHT, 5)
    for _ in range(40):
        x = r.gauss(500, 36)
        s.oval(x, 400 + r.randint(-14, 14), r.randint(8, 17), r.randint(6, 12), r.choice([(240, 212, 70), (204, 172, 50), (252, 236, 130)]))
    return s.done()


@scene
def piedra_que_late():
    s = volcano(230, cone=False, glow=(40, 14, 8))
    s.d.rectangle([0, 230 * K, W * K, H * K], fill=(98, 92, 92))
    r = random.Random(8)
    for _ in range(170):
        s.oval(r.randint(0, W), r.randint(236, H), r.randint(14, 50), r.randint(4, 9), r.choice([(116, 110, 108), (84, 78, 80), (136, 130, 126)]))
    for z, c in ((250, (60, 8, 6)), (150, (90, 14, 8))):
        s.glow(384, 270, z, c, z * 0.8)
    for z in (180, 220):
        s.oval(384, 340, z, z * 0.32, None, (150, 60, 50), 4)
    s.poly([(384, 366), (276, 262), (270, 210), (300, 174), (344, 172), (384, 206), (424, 168), (470, 174), (498, 212), (490, 264)], (150, 18, 16))
    s.poly([(384, 350), (296, 258), (290, 214), (312, 188), (346, 188), (384, 222), (420, 186), (440, 188), (400, 260)], (214, 40, 26))
    s.poly([(318, 206), (340, 200), (350, 218), (322, 240)], (255, 150, 110))
    for pts in (((384, 222), (370, 270), (396, 310)), ((440, 220), (430, 262), (460, 280))):
        s.line(pts, (255, 176, 90), 5)
    s.oval(384, 366, 150, 26, (112, 106, 104))
    s.oval(300, 352, 70, 15, (128, 122, 118))
    s.oval(470, 354, 76, 15, (104, 98, 98))
    return s.done()


@scene
def cruz_del_mirador():
    s = Scene((40, 28, 42), (110, 50, 32))
    s.poly([(0, 260), (150, 210), (384, 250), (620, 200), (768, 250), (768, 432), (0, 432)], (74, 46, 42))
    s.oval(560, 330, 330, 80, (26, 16, 18))
    s.glow(560, 340, 200, (150, 50, 14), 60)
    for x in (480, 620):
        s.add(lambda d: d.line([(u * K, v * K) for u, v in ((x, 330), (x + 24, 220), (x - 20, 110), (x + 20, -10))], fill=(50, 42, 42), width=70 * K), 26)
    s.poly([(0, 320), (250, 330), (420, 380), (460, 432), (0, 432)], (52, 42, 42))
    for a, b, w in (((290, 392), (290, 30), 38), ((160, 122), (420, 122), 36)):
        s.line([a, b], IRON_DARK, w)
        s.line([(a[0] - 6, a[1] - 6), (b[0] - 6, b[1] - 6)], (150, 148, 156), 13)
    C = [(214, 50, 50), (240, 200, 70), (70, 120, 200), (236, 232, 224), (80, 170, 100), (220, 110, 170)]
    for i, x in enumerate((172, 196, 220, 244, 336, 360, 384, 408)):
        l = 120 + 40 * (i % 3)
        s.line([(x + 34 * t * t + 9 * math.sin(t * 7 + i), 136 + l * t) for t in [k / 10 for k in range(11)]], C[i % 6], 13)
    return s.done()


@scene
def carreton_de_escoria():
    s = cave((70, 28, 10))
    s.d.rectangle([0, 340 * K, W * K, H * K], fill=(52, 42, 40))
    s.box(560, 120, 790, 370, 4, (104, 92, 86))
    s.d.pieslice([600 * K, 200 * K, 740 * K, 420 * K], 180, 360, fill=(36, 16, 14))
    s.glow(670, 290, 90, (170, 60, 14), 60)
    s.poly([(150, 200), (510, 200), (470, 336), (196, 336)], IRON)
    s.poly([(150, 200), (260, 200), (276, 336), (196, 336)], IRON_DARK)
    for x in (206, 330, 456):
        s.line([(x, 206), (330 + (x - 330) * 0.86, 332)], IRON_LIGHT, 7)
    s.line([(146, 200), (514, 200)], IRON_LIGHT, 12)
    s.line([(508, 220), (590, 176)], WOOD_LIGHT, 13)
    s.glow(330, 170, 230, (150, 54, 12), 90)
    r = random.Random(6)
    for _ in range(80):
        x = r.gauss(330, 78)
        y = 196 - max(0, 74 - abs(x - 330) * 0.44) * r.random()
        z = r.randint(11, 25)
        c = r.choice([(56, 40, 38), (90, 44, 32), EMBER, LAVA, (150, 40, 18)])
        s.poly([(x - z, y), (x - z * 0.4, y - z * 0.8), (x + z * 0.7, y - z * 0.6), (x + z, y + z * 0.2), (x, y + z * 0.5)], c)
    for x in (240, 420):
        s.oval(x, 360, 46, 46, IRON_DARK)
        s.oval(x, 360, 36, 36, (70, 56, 50))
        for k in range(4):
            a = k * math.pi / 4
            s.line([(x - math.cos(a) * 38, 360 - math.sin(a) * 38), (x + math.cos(a) * 38, 360 + math.sin(a) * 38)], IRON_LIGHT, 6)
    for x in (270, 340, 410):
        s.add(lambda d: d.line([(u * K, v * K) for u, v in ((x, 130), (x - 20, 70), (x + 20, -10))], fill=(54, 46, 44), width=44 * K), 18)
    return s.done()


@scene
def capilla_del_volcan():
    s = volcano(250, glow=(60, 20, 8))
    r = random.Random(3)
    s.d.rectangle([0, 262 * K, W * K, H * K], fill=(28, 22, 24))
    for _ in range(120):
        x, y = r.randint(-10, W), r.randint(266, H)
        z = 14 + 40 * (y - 262) / 170
        s.oval(x, y, z, z * 0.4, r.choice([(44, 36, 38), (58, 48, 48), (20, 15, 17)]))
    for pts in (((0, 330), (130, 350), (220, 330)), ((560, 340), (660, 370), (768, 350)), ((90, 420), (240, 410), (330, 428)), ((470, 424), (620, 412), (720, 430))):
        s.line(pts, (190, 56, 16), 10)
        s.line(pts, (255, 170, 60), 4)
    s.oval(388, 384, 170, 24, (92, 96, 60))
    c = (186, 176, 158)
    s.poly([(286, 220), (490, 220), (490, 384), (286, 384)], c)
    s.poly([(440, 220), (490, 220), (490, 384), (440, 384)], _tone(c, 0.65))
    for y in range(240, 384, 24):
        s.line([(286, y), (490, y)], _tone(c, 0.75), 2)
    s.poly([(266, 224), (388, 128), (510, 224)], (120, 66, 48))
    s.poly([(300, 220), (388, 152), (476, 220)], c)
    s.line([(388, 130), (388, 88)], IRON_DARK, 8)
    s.line([(372, 102), (404, 102)], IRON_DARK, 8)
    s.box(344, 262, 432, 384, 44, (70, 36, 16))
    s.d.rectangle([344 * K, 320 * K, 432 * K, 384 * K], fill=(70, 36, 16))
    s.glow(388, 330, 110, (150, 90, 30))
    candle(s, 388, 376, 40, 9, (240, 226, 186))
    return s.done()


@scene
def huesos_en_la_ceniza():
    s = volcano(190, cone=False, glow=(50, 22, 14))
    s.d.rectangle([0, 190 * K, W * K, H * K], fill=(92, 86, 86))
    r = random.Random(5)
    for _ in range(170):
        s.oval(r.randint(0, W), r.randint(196, H), r.randint(14, 50), r.randint(4, 9), r.choice([(108, 102, 100), (78, 72, 74), (126, 120, 116)]))
    b = (226, 214, 184)
    for i in range(20):
        a = math.tau * i / 20
        x, y = 384 + math.cos(a) * 262, 318 + math.sin(a) * 88
        q = 0.8 + 0.4 * (math.sin(a) + 1) / 2
        if i % 5 == 0:
            s.poly([(x - 21 * q, y - 34 * q), (x + 21 * q, y - 34 * q), (x + 12 * q, y + 2 * q), (x + 9 * q, y + 18 * q), (x - 9 * q, y + 18 * q), (x - 12 * q, y + 2 * q)], b)
            for sg in (-1, 1):
                s.line([(x + sg * 19 * q, y - 30 * q), (x + sg * 44 * q, y - 38 * q), (x + sg * 50 * q, y - 62 * q)], (170, 150, 116), 8 * q)
                s.oval(x + sg * 10 * q, y - 17 * q, 6 * q, 7 * q, (30, 24, 24))
        elif i % 5 in (1, 3):
            t = a + math.pi / 2
            d = (math.cos(t) * 32 * q, math.sin(t) * 13 * q)
            s.line([(x - d[0], y - d[1]), (x + d[0], y + d[1])], b, 9 * q)
            for sg in (-1, 1):
                s.oval(x + sg * d[0], y + sg * d[1] - 5, 8 * q, 7 * q, b)
                s.oval(x + sg * d[0], y + sg * d[1] + 5, 8 * q, 7 * q, b)
        else:
            for k in range(3):
                s.d.arc([(x - 30 * q + k * 13) * K, (y - 44 * q) * K, (x + 14 * q + k * 13) * K, (y + 14 * q) * K], 190, 330, fill=b, width=int(6 * q) * K)
    return s.done()


@scene
def grieta_incandescente():
    s = volcano(180, cone=False, glow=(60, 20, 8))
    r = random.Random(7)
    pts = [(-20, 330), (90, 300), (190, 336), (300, 296), (400, 330), (520, 288), (620, 318), (790, 280)]
    s.glow(384, 310, 460, (150, 46, 8), 110)
    s.poly([(x, y - 26) for x, y in pts] + [(x, y + 24) for x, y in reversed(pts)], (120, 26, 10))
    s.poly([(x, y - 17) for x, y in pts] + [(x, y + 15) for x, y in reversed(pts)], (236, 84, 20))
    s.line(pts, (255, 206, 104), 13)
    for a, b in (((190, 336), (150, 420)), ((400, 330), (450, 420)), ((300, 296), (330, 230)), ((620, 318), (680, 400))):
        s.line([a, b], (236, 84, 20), 9)
    s.glow(500, 214, 60, (150, 130, 80), 40)
    s.oval(500, 218, 24, 9, BRASS_DARK)
    s.poly([(486, 216), (500, 190), (514, 216)], (255, 236, 170))
    for a in range(0, 360, 45):
        l = 34 if a % 90 == 0 else 17
        s.line([(500, 204), (500 + math.cos(math.radians(a)) * l, 204 + math.sin(math.radians(a)) * l)], (255, 246, 210), 3)
    return s.done()


@scene
def derrumbe_de_piedras():
    """Round boulders, many sides each: flat-topped ones were painted as houses."""
    s = Scene((74, 54, 50), (52, 40, 38))
    s.poly([(0, 0), (330, 0), (470, 170), (640, 330), (768, 360), (768, 432), (0, 432)], (84, 70, 64))
    s.poly([(0, 60), (180, 120), (330, 260), (470, 372), (0, 400)], (66, 54, 50))
    s.poly([(0, 392), (300, 380), (768, 366), (768, 432), (0, 432)], (112, 90, 70))
    r = random.Random(6)
    for x, y in ((330, 150), (470, 260), (600, 340)):
        s.glow(x, y, 210, (58, 48, 42), 90)
    B = [(150, 60, 36), (250, 40, 28), (226, 130, 54), (340, 96, 38), (330, 216, 74), (450, 160, 44), (462, 296, 86), (560, 226, 36), (610, 330, 62), (690, 372, 40), (200, 250, 40), (300, 350, 48), (120, 170, 32), (396, 60, 20), (530, 120, 18)]
    B += [(r.randint(60, 720), r.randint(330, 410), r.randint(9, 17)) for _ in range(16)]
    for x, y, z in B:
        o = r.uniform(0, 6)
        P = [(x + z * r.uniform(0.86, 1.08) * math.cos(o + t * math.pi / 5.5), y + z * 0.88 * r.uniform(0.86, 1.08) * math.sin(o + t * math.pi / 5.5)) for t in range(11)]
        s.poly([(a + z * 0.14, b + z * 0.16) for a, b in P], (40, 32, 30))
        s.poly(P, (118, 106, 98))
        s.oval(x - z * 0.24, y - z * 0.26, z * 0.52, z * 0.44, (152, 138, 126))
        s.line([(x - z * 0.1, y + z * 0.1), (x + z * 0.3, y + z * 0.4), (x + z * 0.2, y + z * 0.7)], (70, 60, 56), max(2, z / 14))
    return s.done()


@scene
def respiradero_de_vapor():
    s = volcano(230, cone=False, glow=(80, 30, 12))
    s.oval(384, 366, 168, 48, (96, 84, 80))
    s.oval(384, 360, 140, 37, (60, 50, 50))
    s.oval(384, 362, 100, 25, (8, 6, 6))
    for w, c in ((150, 40), (90, 62), (50, 90)):
        s.add(lambda d: d.polygon([(u * K, v * K) for u, v in ((384 - w * 0.4, 364), (384 + w * 0.4, 364), (384 + w * 1.25, -20), (384 - w * 1.25, -20))], fill=(c, c, c)), 18)
    for x, y in ((300, 60), (460, 40), (384, 20), (340, 130), (430, 140)):
        s.add(lambda d: d.ellipse([(x - 60) * K, (y - 44) * K, (x + 60) * K, (y + 44) * K], fill=(48, 48, 48)), 15)
    for x, y, z in ((190, 390, 30), (580, 394, 34), (240, 350, 18), (540, 346, 20)):
        rock(s, x, y, z, z * 0.8, (92, 80, 76), False)
    return s.done()


@scene
def costra_de_lava():
    s = Scene((34, 24, 26), (50, 38, 38))
    s.d.rectangle([0, 60 * K, W * K, H * K], fill=(52, 44, 44))
    r = random.Random(5)
    for _ in range(140):
        s.oval(r.randint(0, W), r.randint(60, H), r.randint(20, 60), r.randint(5, 13), r.choice([(62, 52, 52), (40, 32, 34), (74, 62, 60)]))
    s.glow(390, 270, 270, (170, 56, 10), 130)
    s.poly([(220, 230), (310, 186), (420, 200), (520, 176), (600, 240), (580, 320), (480, 366), (370, 350), (260, 366), (190, 300)], (255, 140, 34))
    s.oval(400, 270, 120, 46, (255, 214, 110))
    plates = [((262, 236), (330, 212), (356, 262), (296, 292), (246, 276)), ((372, 214), (446, 210), (470, 252), (404, 270)), ((492, 206), (556, 236), (548, 288), (490, 268)), ((320, 304), (384, 282), (430, 312), (386, 338), (328, 336)), ((446, 292), (516, 286), (540, 316), (480, 346))]
    for q in plates:
        s.poly([(x + 3, y + 9) for x, y in q], (150, 40, 14))
        s.poly(q, (44, 34, 36))
        s.line(q[:3], (110, 90, 86), 4)
    for pts in (((190, 300), (90, 330), (20, 300)), ((220, 230), (130, 190), (110, 130)), ((520, 176), (560, 110), (640, 90)), ((600, 240), (700, 220), (768, 250)), ((580, 320), (660, 370), (650, 432)), ((260, 366), (230, 432)), ((420, 200), (400, 130), (340, 90))):
        s.line(pts, (200, 60, 18), 10)
        s.line(pts, (255, 176, 70), 4)
    return s.done()


@scene
def nube_de_azufre():
    s = Scene((66, 50, 36), (60, 46, 34))
    s.poly([(0, 0), (190, 0), (270, 200), (230, 432), (0, 432)], (58, 44, 42))
    s.poly([(W, 0), (590, 0), (500, 200), (540, 432), (W, 432)], (58, 44, 42))
    for x, sg in ((60, 1), (130, 1), (640, -1), (710, -1)):
        s.line([(x, 0), (x + sg * 40, 160), (x + sg * 20, 420)], (36, 27, 28), 13)
    s.poly([(270, 210), (500, 210), (560, 432), (210, 432)], (94, 74, 52))
    r = random.Random(6)
    lay = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(lay)
    for _ in range(90):
        t = r.random()
        x, y, z = 384 + r.gauss(0, 40 + 70 * t), 40 + 330 * t, r.randint(30, 60) * (0.6 + 0.7 * t)
        d.ellipse([x - z, y - z * 0.6, x + z, y + z * 0.6], fill=r.randint(120, 235))
    lay = lay.filter(ImageFilter.GaussianBlur(9)).resize(s.im.size, Image.BICUBIC)
    s.im = Image.composite(Image.new("RGB", s.im.size, (222, 192, 64)), s.im, lay)
    s.d = ImageDraw.Draw(s.im)
    s.glow(384, 240, 260, (40, 34, 8), 190)
    for x, a in ((170, 1), (620, -1)):
        s.line([(x, 420), (x + a * 6, 300), (x + a * 34, 210)], (28, 20, 18), 15)
        s.line([(x + a * 4, 310), (x - a * 40, 240)], (28, 20, 18), 9)
        s.line([(x + a * 22, 250), (x + a * 70, 220)], (28, 20, 18), 7)
    im = s.im.resize((W, H)).filter(ImageFilter.GaussianBlur(2.5)).resize(s.im.size, Image.BICUBIC)
    s.im, s.d = im, ImageDraw.Draw(im)
    return s.done()


@scene
def vidrio_volcanico():
    s = volcano(180, glow=(100, 30, 10))
    r = random.Random(3)
    for y, q, n in ((230, 0.6, 15), (290, 0.95, 11), (360, 1.4, 9), (430, 1.9, 7)):
        for i in range(n):
            x = (i + 0.5) * W / n + r.randint(-26, 26)
            h, w, l = r.randint(26, 62) * q, r.randint(20, 38) * q, r.randint(-30, 30) * q
            top = [(x - w, y - h * 0.25), (x - w * 0.3 + l, y - h), (x + w * 0.4 + l * 0.5, y - h * 0.62), (x + w, y - h * 0.2)]
            s.poly(top + [(x + w * 0.5, y), (x - w * 0.6, y + 3 * q)], (22, 20, 28))
            s.poly([top[0], top[1], (x - w * 0.05, y - h * 0.2)], (92, 92, 116))
            s.poly([top[1], top[2], (x - w * 0.05, y - h * 0.2)], (46, 44, 58))
            s.line([top[0], top[1], top[2]], (214, 96, 64) if i % 3 == 0 else (176, 180, 206), 2.4 * q)
    return s.done()


@scene
def lluvia_de_ceniza_caliente():
    s = Scene((74, 68, 70), (92, 70, 62))
    s.poly([(130, 270), (330, 130), (420, 130), (640, 270)], (54, 46, 48))
    for x, y, z in ((380, 110, 60), (330, 70, 70), (440, 64, 80), (250, 40, 90), (540, 36, 100), (130, 30, 90), (680, 40, 100), (390, 24, 90)):
        s.oval(x, y, z, z * 0.55, (58, 50, 54))
        s.oval(x - z * 0.2, y - z * 0.12, z * 0.7, z * 0.36, (82, 74, 76))
    s.glow(376, 130, 100, (170, 60, 16), 40)
    s.d.rectangle([0, 270 * K, W * K, H * K], fill=(84, 78, 78))
    s.poly([(350, 270), (410, 270), (620, 432), (150, 432)], (120, 110, 106))
    for x, a in ((100, 1), (670, -1)):
        s.line([(x, 390), (x + a * 6, 260), (x + a * 30, 180)], (30, 24, 24), 17)
        s.line([(x + a * 4, 280), (x - a * 44, 210)], (30, 24, 24), 9)
    r = random.Random(8)
    for _ in range(330):
        x, y, z = r.randint(0, W), r.randint(60, H), r.uniform(1.6, 4.6)
        s.oval(x, y, z, z, r.choice([(190, 184, 180), (150, 144, 142), (210, 204, 200)]))
    for _ in range(120):
        x, y, z = r.randint(0, W), r.randint(80, H), r.uniform(1.6, 4.4)
        if z > 3:
            s.glow(x, y, 20, (110, 40, 8))
        s.line([(x, y), (x - 5, y - 13)], EMBER, z)
        s.oval(x, y, z, z, LAVA)
    return s.done()


def main(out, *names):
    F = [SKETCHES[n] for n in names] if names else list(SKETCHES.values())
    cols = min(4, len(F))
    sheet = Image.new("RGB", (cols * 388, -(-len(F) // cols) * 236), (20, 20, 24))
    for i, f in enumerate(F):
        x, y = i % cols * 388, i // cols * 236
        sheet.paste(f().resize((384, 216)), (x, y + 14))
        ImageDraw.Draw(sheet).text((x + 2, y + 1), f.__name__, (255, 235, 180))
    sheet.save(out)


if __name__ == "__main__":
    main(*sys.argv[1:])
