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


def field(floor=290, sky=(18, 28, 54), glow=(60, 40, 24), wall=True, gap=(200, 568), seed=3):
    """A sugarcane field at night with a clearing in front."""
    s = Scene(sky, (44, 34, 30))
    r = random.Random(seed)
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
    s = cellar(300)
    for sg in (-1, 1):
        a = 384 + sg * 14
        s.poly([(a, 236 if sg < 0 else 246), (a + sg * 190, 176), (a + sg * 204, 206), (a + sg * 16, 268)], STONE_LIGHT)
        s.poly([(a + sg * 26, 262), (a + sg * 160, 214), (a + sg * 150, 366), (a + sg * 6, 380)], STONE)
        s.line([(a + sg * 60, 250), (a + sg * 56, 370)], STONE_DARK, 3)
    s.poly([(370, 240), (398, 250), (410, 380), (372, 384), (384, 320)], INK)
    for x, y, h in ((226, 206, 44), (274, 222, 60), (330, 240, 36), (450, 236, 52), (546, 204, 40)):
        candle(s, x, y, h, 10, (30, 26, 30))
        s.line([(x - 4, y), (x - 6, y + 46)], (24, 20, 24), 9)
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
        s.oval(x - 30 * q, y - 122 * q, 26 * q, 36 * q, CLAY_LIGHT)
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
    s.oval(324, 226, 17, 13, (170, 190, 188))
    s.oval(318, 224, 3, 3, INK)
    s.oval(331, 224, 3, 3, INK)
    s.oval(325, 232, 3, 4, INK)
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


def bell(s, x, y, q, crack=False):
    """A bronze bell hanging from (x, y)."""
    P = lambda *a: [(x + u * q, y + v * q) for u, v in a]
    s.line(P((0, 0), (0, 16)), BRASS_DARK, 24 * q)
    s.poly(P((-50, 14), (50, 14), (68, 50), (78, 130), (112, 190), (-112, 190), (-78, 130), (-68, 50)), BRASS)
    s.poly(P((-50, 14), (-24, 14), (-44, 50), (-52, 130), (-76, 190), (-112, 190), (-78, 130), (-68, 50)), BRASS_DARK)
    s.poly(P((14, 14), (30, 14), (44, 50), (50, 130), (74, 190), (44, 190), (28, 130), (24, 50)), BRASS_LIGHT)
    for v, u in ((56, 68), (134, 79)):
        s.line(P((-u, v), (u, v)), BRASS_DARK, 5 * q)
    s.oval(x, y + 192 * q, 114 * q, 17 * q, BRASS_LIGHT)
    s.oval(x, y + 195 * q, 98 * q, 11 * q, (40, 24, 14))
    s.oval(x, y + 206 * q, 17 * q, 17 * q, BRASS_DARK)
    if crack:
        s.line(P((8, 192), (-6, 150), (14, 118), (-4, 84), (10, 52)), INK, 9 * q)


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
    s = cellar(350, (0.5, 0.5), (40, 40, 44))
    s.poly([(372, 0), (404, 0), (396, 60), (430, 120), (400, 180), (438, 250), (404, 310), (416, 372), (376, 372), (366, 300), (396, 250), (352, 186), (386, 124), (358, 62)], INK)
    for a, b in (((430, 120), (500, 96)), ((352, 186), (280, 210)), ((438, 250), (510, 280)), ((358, 62), (306, 40))):
        s.line([a, b], INK, 6)
    for y in (150, 230, 300, 350):
        s.add(lambda d, y=y: d.ellipse([(330) * K, (y - 16) * K, (600) * K, (y + 26) * K], fill=(66, 78, 84)), 22)
    s.mist(384, 70, (58, 68, 74), 7)
    return s.done()


@scene
def tumba_del_perro():
    s = cellar(270)
    s.oval(384, 380, 230, 52, (58, 40, 26))
    s.oval(384, 366, 200, 40, (84, 58, 36))
    s.line([(384, 372), (384, 120)], WOOD_LIGHT, 28)
    s.line([(296, 190), (472, 190)], WOOD_LIGHT, 26)
    s.line([(384, 366), (384, 126)], WOOD, 6)
    s.oval(384, 238, 42, 50, None, (120, 40, 28), 14)
    s.oval(384, 296, 16, 16, BRASS_LIGHT, BRASS_DARK, 3)
    r = random.Random(4)
    for _ in range(26):
        x, y = r.gauss(384, 110), r.randint(356, 400)
        s.line([(x, y), (x + r.randint(-5, 5), y - 24)], LEAF, 4)
        s.oval(x, y - 28, 8, 7, r.choice([(236, 200, 70), (222, 222, 214), (196, 80, 120)]))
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
    s.poly([(250, 340), (276, 236), (492, 236), (518, 340), (540, 440), (228, 440)], (62, 80, 88))
    s.line([(278, 250), (250, 330), (330, 352)], (74, 94, 102), 34)
    s.line([(490, 250), (520, 330), (446, 352)], (74, 94, 102), 34)
    for k in range(3):
        s.oval(400, 356, 60 - k * 12, 28 - k * 6, None, (112, 66, 36), 7)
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
