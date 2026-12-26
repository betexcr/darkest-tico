"""Rough drawings of what the Pulpería sells (P8-19), for `"sketch"` in art_manifest.json; see item_sketches.py.
Each thing stands whole and centred, seen a little from above."""
import math
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from accessory_sketches import CHERRY, GOLD, GOLD_DARK, GOLD_LIGHT, LEAF, _beads, _cord, _hook, _leaf, _loop
from item_sketches import BRASS, BRASS_DARK, BRASS_LIGHT, INK, IRON, IRON_DARK, IRON_LIGHT, K, _tone
from item_sketches import Pad as _Pad
from weapon_sketches import WOOD, WOOD_DARK, WOOD_LIGHT, _arc, _bolt, _drop, _flame, _glow, _smoke, _soft

CLOTH, SACK, STEAM = (226, 214, 184), (176, 142, 92), (190, 188, 184)
SALT, PANELA, GLASS = (236, 238, 240), (140, 78, 34), (150, 176, 180)


class Pad(_Pad):
    """These are smooth, round things: flat colours come out as a cartoon. So done() adds what a painter would: light
    from the upper left, a shadow side, worn patches and brush grain, and softer edges."""

    patches = True

    def done(self, angle=0.0):
        im = super().done(angle)
        rnd = random.Random(11)
        light = Image.new("L", (512, 512), 0)
        ImageDraw.Draw(light).ellipse([-60, -90, 400, 400], fill=150)
        light = light.filter(ImageFilter.GaussianBlur(95))
        im = ImageChops.multiply(im, Image.merge("RGB", [light.point(lambda v, k=k: min(255, k + v)) for k in (112, 104, 100)]))
        for size, depth in ((22, 80), (64, 62), (170, 44)) if self.patches else ((170, 24),):  # patches, then strokes, then grain
            spots = Image.new("L", (size, size))
            spots.putdata([255 - rnd.randint(0, depth) for _ in range(size * size)])
            spots = spots.resize((512, 512), Image.BICUBIC).rotate(33, resample=Image.BICUBIC, fillcolor=235)
            im = ImageChops.multiply(im, Image.merge("RGB", [spots] * 3))
        im = im.point(lambda v: min(255, int(v * 1.42)))
        return im.filter(ImageFilter.GaussianBlur(1.6))


def _crumbs(p, inside, n, sizes, colors, seed=3):
    """Little pieces wherever inside(x, y) holds, the higher ones first."""
    rnd, spots = random.Random(seed), []
    while len(spots) < n:
        x, y = rnd.uniform(60, 452), rnd.uniform(60, 470)
        if inside(x, y):
            spots.append((y, x))
    for y, x in sorted(spots):
        c, r = rnd.choice(colors), rnd.uniform(*sizes)
        p.oval(x, y + 2, r + 1.5, r * 0.8 + 1.5, _tone(c, 0.45))
        p.oval(x, y, r, r * 0.8, c)
        p.oval(x - r * 0.3, y - r * 0.3, r * 0.35, r * 0.25, tuple(min(255, v + 40) for v in c))


def _heap(cx, top, base, half):
    """Inside a rounded heap standing on y = base."""
    return lambda x, y: y < base and abs(x - cx) < half * math.sqrt(max(0.0, (y - top) / (base - top)))


def _mug(p, x0, x1, y0, y1, color, drink, rim=None, right=True):
    cx, rx = (x0 + x1) / 2, (x1 - x0) / 2
    ry = rx * 0.27
    s = 1 if right else -1
    hx = x1 if right else x0
    for w, c in ((30, _tone(color, 0.4)), (20, _tone(color, 0.85))):
        p.line(_arc(hx, (y0 + y1) / 2 + 4, 62 * s, (y1 - y0) * 0.29, -80, 80), c, w)
    p.oval(cx, y1, rx + 3, ry + 3, _tone(color, 0.4))
    p.box(x0 - 3, y0, x1 + 3, y1, 2, _tone(color, 0.4))
    p.box(x0, y0, x1, y1, 2, color)
    p.oval(cx, y1 - 2, rx, ry, color)
    p.box(x1 - rx * 0.4, y0 + 10, x1, y1 + 4, 8, _tone(color, 0.7))
    p.line([(x0 + rx * 0.3, y0 + ry + 14), (x0 + rx * 0.3, y1 - 6)], tuple(min(255, int(v * 1.2 + 30)) for v in color), 14)
    p.oval(cx, y0, rx + 3, ry + 3, rim or _tone(color, 1.15))
    p.oval(cx, y0 + 2, rx - 9, ry - 5, _tone(drink, 0.6))
    p.oval(cx, y0 + 6, rx - 14, ry - 9, drink)
    p.line(_arc(cx, y0 + 6, rx - 28, ry - 15, 190, 280), tuple(min(255, v + 70) for v in drink), 6)


def _tumbler(p, drink, y0=120, y1=458, top=104, bottom=78, level=172, x=256):
    """A tall glass, narrower at the foot, full up to `level`."""
    def at(y):
        return top + (bottom - top) * (y - y0) / (y1 - y0)

    p.poly([(x - top - 4, y0), (x + top + 4, y0), (x + bottom + 4, y1), (x - bottom - 4, y1)], _tone(GLASS, 0.75))
    p.oval(x, y1, bottom + 4, 21, _tone(GLASS, 0.75))
    p.poly([(x - top + 4, y0), (x + top - 4, y0), (x + bottom - 4, y1 - 12), (x - bottom + 4, y1 - 12)], (52, 58, 60))
    w = at(level) - 8
    p.oval(x, y1 - 22, bottom - 8, 17, _tone(drink, 0.8))
    p.poly([(x - w, level), (x + w, level), (x + bottom - 8, y1 - 22), (x - bottom + 8, y1 - 22)], drink)
    p.poly([(x + w * 0.5, level), (x + w, level), (x + bottom - 8, y1 - 22), (x + bottom * 0.45, y1 - 10)], _tone(drink, 0.74))
    p.oval(x, level, w, w * 0.2, tuple(min(255, int(v * 1.1 + 24)) for v in drink))
    p.oval(x, y0, top + 4, 23, None, (206, 222, 224), 6)
    p.line([(x - top + 17, y0 + 34), (x - bottom + 11, y1 - 34)], (232, 242, 244), 9)


def _cork(p, x, y0, y1, w=26):
    c = (180, 134, 86)
    p.box(x - w - 2, y0 - 2, x + w + 2, y1, 7, _tone(c, 0.5))
    p.box(x - w, y0, x + w, y1, 6, c)
    p.line([(x - w * 0.5, y0 + 8), (x - w * 0.5, y1 - 6)], _tone(c, 1.3), 6)


def _flask(p, glass, drink, body=(150, 362, 222, 470), neck=34, y_neck=86, level=250):
    """A bottle with sloping shoulders, full up to `level`."""
    x0, x1, y0, y1 = body
    shape = [(256 - neck, y_neck), (256 + neck, y_neck), (256 + neck, y0 - 62), (x1 - 8, y0), (x1, y0 + 26), (x1, y1 - 20), (x1 - 18, y1), (x0 + 18, y1), (x0, y1 - 20), (x0, y0 + 26), (x0 + 8, y0), (256 - neck, y0 - 62)]
    p.poly([(256 + (x - 256) * 1.05, y + (4 if y > 256 else -3)) for x, y in shape], _tone(glass, 0.45))
    p.poly(shape, glass)
    p.poly([(x0 + 10, level), (x1 - 10, level), (x1 - 10, y1 - 24), (x1 - 24, y1 - 10), (x0 + 24, y1 - 10), (x0 + 10, y1 - 24)], drink)
    p.poly([(x1 - 48, level), (x1 - 10, level), (x1 - 10, y1 - 24), (x1 - 24, y1 - 10), (x1 - 48, y1 - 10)], _tone(drink, 0.7))
    p.oval(256, level, (x1 - x0) / 2 - 10, 9, tuple(min(255, v + 45) for v in drink))
    p.line([(x0 + 24, y0 + 28), (x0 + 24, y1 - 34)], (236, 244, 244), 10)
    p.line([(256 - neck + 11, y_neck + 12), (256 - neck + 11, y0 - 66)], (236, 244, 244), 7)
    p.box(256 - neck - 8, y_neck - 6, 256 + neck + 8, y_neck + 14, 6, _tone(glass, 1.3), _tone(glass, 0.5), 3)


# --- Food ---

def _banana_leaf(p, cx=256, cy=316, rx=210, ry=122):
    for k, c in ((1.0, (28, 58, 30)), (0.96, (58, 116, 52))):
        p.poly([(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in _arc(cx, cy, rx, ry, 0, 360, 24)], c)
    p.line([(cx - rx + 12, cy + 14), (cx + rx - 12, cy - 14)], (128, 172, 88), 9)
    for i in range(-6, 7):
        x = cx + i * 30
        d = ry * math.sqrt(max(0.0, 1 - (i * 30 / rx) ** 2)) * 0.9
        p.line([(x, cy), (x + 14, cy - d)], (42, 90, 42), 4)
        p.line([(x, cy), (x + 14, cy + d)], (42, 90, 42), 4)


def rice_and_beans():
    p = Pad()
    _banana_leaf(p)
    rice, bean = (196, 158, 118), (58, 28, 24)
    p.poly([(116, 340)] + _arc(256, 340, 140, 190, 180, 360, 24) + [(396, 340)] + _arc(256, 340, 140, 40, 0, 180, 20), _tone(rice, 0.6))
    inside = lambda x, y: ((x - 256) / 134) ** 2 + ((y - 340) / (182 if y < 340 else 36)) ** 2 < 1
    _crumbs(p, inside, 520, (7, 10), [rice, _tone(rice, 1.15), _tone(rice, 0.86)], 5)
    _crumbs(p, inside, 44, (12, 15), [bean, (78, 34, 30)], 8)
    _crumbs(p, inside, 14, (7, 10), [(206, 44, 34)], 9)  # sweet pepper and coriander
    _crumbs(p, inside, 18, (6, 9), [(84, 154, 64)], 10)
    return p.done()


def tamal():
    p = Pad()
    leaf = (74, 104, 50)
    for dy, k in ((74, 0.72), (0, 1.0)):  # the piña: two tied together
        y = 178 + dy
        p.box(96, y, 416, y + 152, 25, _tone(leaf, 0.35))
        p.box(102, y + 4, 410, y + 144, 22, _tone(leaf, k))
        for i in range(9):  # veins of the leaf
            p.line([(118 + i * 34, y + 14), (108 + i * 34, y + 136)], _tone(leaf, k * 0.76), 4)
        p.poly([(102, y + 26), (182, y + 74), (102, y + 124)], _tone(leaf, k * 1.22))
        p.poly([(410, y + 26), (330, y + 74), (410, y + 124)], _tone(leaf, k * 1.16))
    string = (232, 214, 168)
    for x in (196, 316):
        p.line([(x, 180), (x - 4, 398)], _tone(string, 0.4), 15)
        p.line([(x, 180), (x - 4, 398)], string, 9)
    p.line([(100, 250), (412, 250)], _tone(string, 0.4), 15)
    p.line([(100, 250), (412, 250)], string, 9)
    for s in (-1, 1):  # the bow
        p.line(_arc(256 + s * 34, 226, 34, 21, 0, 360), _tone(string, 0.4), 15)
        p.line(_arc(256 + s * 34, 226, 34, 21, 0, 360), string, 9)
        p.line([(256, 246), (256 + s * 40, 300)], string, 9)
    p.oval(256, 246, 14, 13, string, _tone(string, 0.5), 4)
    _smoke(p, 210, 150, 6, 1, STEAM)
    return p.done()


def coconut_fudge():
    p = Pad()
    _banana_leaf(p, 256, 354, 204, 92)
    c = (226, 190, 130)
    for x, y in ((166, 300), (346, 300), (256, 334), (256, 208)):  # four squares, one on top
        p.poly([(x - 84, y), (x, y + 44), (x, y + 104), (x - 84, y + 58)], _tone(c, 0.82))
        p.poly([(x + 84, y), (x, y + 44), (x, y + 104), (x + 84, y + 58)], _tone(c, 0.56))
        p.poly([(x - 84, y), (x, y - 42), (x + 84, y), (x, y + 44)], _tone(c, 1.06))
        rnd = random.Random(x + y)
        for _ in range(46):  # grated coconut
            u, v = rnd.uniform(-1, 1), rnd.uniform(-1, 1)
            if abs(u) + abs(v) < 0.92:
                a = rnd.uniform(0, 3.1)
                sx, sy = x + u * 84, y + v * 43
                p.line([(sx, sy), (sx + 13 * math.cos(a), sy + 7 * math.sin(a))], (252, 242, 214), 4)
    return p.done()


def panela():
    p = Pad()
    c = PANELA
    p.oval(256, 396, 153, 47, _tone(c, 0.4))
    p.poly([(106, 392), (158, 164), (354, 164), (406, 392)], _tone(c, 0.4))
    p.oval(256, 390, 147, 42, c)
    p.poly([(110, 390), (161, 168), (351, 168), (402, 390)], c)
    p.poly([(310, 172), (351, 168), (402, 390), (330, 430)], _tone(c, 0.62))
    p.poly([(136, 380), (180, 186), (206, 190), (178, 410)], _tone(c, 1.5))
    p.oval(256, 166, 96, 29, _tone(c, 1.32))
    for y, k in ((232, 0.9), (300, 1.12), (352, 0.88)):  # marks of the wooden mould
        p.line(_arc(256, y, 150 - (392 - y) * 0.24, 22, 25, 155), _tone(c, k), 6)
    p.poly([(330, 402), (376, 356), (446, 372), (462, 430), (404, 470), (344, 452)], _tone(c, 0.4))  # a broken lump in front
    p.poly([(337, 404), (378, 362), (440, 377), (455, 428), (402, 462), (348, 446)], (196, 124, 62))
    p.poly([(378, 362), (440, 377), (424, 408), (366, 398)], (232, 172, 104))
    p.poly([(424, 408), (440, 377), (455, 428), (402, 462)], _tone(c, 0.72))
    for x, y in ((92, 444), (124, 458), (300, 470)):
        p.poly([(x - 21, y), (x - 4, y - 21), (x + 19, y - 8), (x + 13, y + 14), (x - 13, y + 15)], (188, 116, 56))
    return p.done()


def pork_rinds():
    p = Pad()
    iron = (54, 50, 52)
    for s in (-1, 1):
        p.line(_arc(256 + s * 164, 262, 34, 30, 0, 360), IRON_LIGHT, 13)
    p.poly([(94, 262), (418, 262), (392, 388), (330, 448), (182, 448), (120, 388)], _tone(iron, 0.5))
    p.poly([(100, 262), (412, 262), (386, 384), (326, 442), (186, 442), (126, 384)], iron)
    p.line([(134, 300), (152, 376), (196, 424)], _tone(iron, 2.2), 13)
    p.oval(256, 262, 162, 46, IRON_LIGHT)
    p.oval(256, 264, 150, 38, (34, 20, 14))
    rnd = random.Random(12)
    spots = [(140, 250, -25), (376, 248, 30), (206, 262, 12), (310, 264, -14), (166, 212, 40), (346, 210, -38), (256, 236, 4), (214, 184, -30), (304, 178, 24), (252, 158, -58), (262, 206, 62)]
    for x, y, deg in spots:  # crackling rind, a band of fat, dark meat, thrown in every which way
        a, w = math.radians(deg), rnd.randint(50, 62)
        ux, uy = math.cos(a), math.sin(a)
        edge = [(t / 6 * 2 - 1, rnd.uniform(-5, 5)) for t in range(7)]

        def band(v0, v1):
            return [(x + u * w * ux - (v0 + n) * uy, y + u * w * uy + (v0 + n) * ux) for u, n in edge] + [(x + u * w * ux - (v1 + n) * uy, y + u * w * uy + (v1 + n) * ux) for u, n in edge[::-1]]

        p.poly(band(-27, 33), (52, 24, 12))
        p.poly(band(-23, -6), (214, 128, 48))
        p.poly(band(-6, 7), (240, 206, 148))
        p.poly(band(7, 28), (132, 62, 30))
        for u, n in edge[1:6]:  # blisters of the rind
            p.oval(x + u * w * ux + 16 * uy, y + u * w * uy - 16 * ux, 7, 5, (250, 184, 92))
    _smoke(p, 246, 108, 5, 1, STEAM)
    return p.done()


def hot_pepper():
    p = Pad()
    for x, y, c, a in ((330, 286, (232, 128, 26), 0.9), (200, 300, (206, 32, 26), 1.12)):  # two lantern shaped ones
        body = [(0, -86), (52, -96), (92, -64), (98, -6), (74, 46), (44, 84), (10, 132), (-18, 90), (-62, 56), (-94, 4), (-92, -62), (-48, -96)]
        q = [(x + u * a, y + v * a) for u, v in body]
        p.poly([(x + (u - x) * 1.05, y + (v - y) * 1.05) for u, v in q], _tone(c, 0.35))
        p.poly(q, c)
        p.poly([(x + u * a, y + v * a) for u, v in ((44, -92), (92, -64), (98, -6), (74, 46), (44, 84), (52, 0))], _tone(c, 0.66))
        p.line([(x - 26 * a, y - 74 * a), (x - 36 * a, y + 4 * a), (x - 10 * a, y + 92 * a)], _tone(c, 0.66), 11)
        p.line([(x - 66 * a, y - 56 * a), (x - 70 * a, y + 2 * a)], (255, 206, 176), 15)
        g = (92, 146, 60)
        for t in range(-2, 3):
            p.poly([(x - 10, y - 100 * a), (x + 10, y - 100 * a), (x + t * 27 * a, y - (74 - abs(t) * -3) * a)], g)
        p.line([(x, y - 92 * a), (x + 6, y - 134 * a), (x + 32 * a, y - 164 * a)], _tone(g, 0.5), 23)
        p.line([(x, y - 92 * a), (x + 6, y - 134 * a), (x + 32 * a, y - 164 * a)], g, 15)
    return p.done()


def hot_sauce_jar():
    p = Pad()
    p.box(128, 134, 384, 474, 47, _tone(GLASS, 0.5))
    p.box(134, 138, 378, 468, 43, (128, 100, 48))  # vinegar
    rnd = random.Random(6)
    spots = sorted((rnd.uniform(196, 448), rnd.uniform(160, 352)) for _ in range(64))
    for n, (y, x) in enumerate(spots):  # packed full: chillies, onion, carrot
        kind = n % 5
        c = _tone([(186, 34, 28), (84, 124, 50), (222, 214, 190), (206, 104, 30), (200, 60, 30)][kind], rnd.uniform(0.7, 1.1))
        a = rnd.uniform(0, math.pi)
        if kind == 2:  # a curl of onion
            p.line(_arc(x, y, 23, 17, math.degrees(a), math.degrees(a) + 210), _tone(c, 0.5), 13)
            p.line(_arc(x, y, 23, 17, math.degrees(a), math.degrees(a) + 210), c, 8)
        elif kind == 3:  # a slice of carrot
            p.oval(x, y, 20, 15, c, _tone(c, 0.5), 4)
            p.oval(x, y, 8, 6, _tone(c, 1.25))
        else:  # a small whole chilli, pointed at one end
            ux, uy = math.cos(a), math.sin(a)
            body = [(x - 29 * ux, y - 29 * uy), (x - 14 * ux - 12 * uy, y - 14 * uy + 12 * ux), (x + 12 * ux - 10 * uy, y + 12 * uy + 10 * ux), (x + 34 * ux, y + 34 * uy), (x + 12 * ux + 10 * uy, y + 12 * uy - 10 * ux), (x - 14 * ux + 12 * uy, y - 14 * uy - 12 * ux)]
            p.poly([(x + (u - x) * 1.2, y + (v - y) * 1.2) for u, v in body], _tone(c, 0.35))
            p.poly(body, c)
            p.line([(x - 14 * ux + 4 * uy, y - 14 * uy - 4 * ux), (x + 12 * ux + 3 * uy, y + 12 * uy - 3 * ux)], tuple(min(255, v + 70) for v in c), 4)
    p.line([(156, 186), (156, 420)], (246, 248, 238), 12)
    p.box(142, 74, 370, 146, 13, _tone(CHERRY, 0.4))
    p.box(148, 78, 364, 140, 11, (178, 44, 38))
    for i in range(12):
        p.line([(162 + i * 17, 88), (162 + i * 17, 132)], _tone(CHERRY, 0.6), 5)
    p.oval(256, 80, 107, 21, (206, 72, 60))
    return p.done()


# --- Drinks ---

def coconut_water():
    p = Pad()
    g = (88, 146, 62)
    p.poly([(98, 250), (116, 190), (190, 146), (322, 146), (396, 190), (414, 250), (404, 350), (346, 440), (256, 474), (166, 440), (108, 350)], _tone(g, 0.4))
    p.poly([(104, 252), (122, 194), (192, 152), (320, 152), (390, 194), (408, 252), (398, 348), (342, 434), (256, 466), (170, 434), (114, 348)], g)
    p.poly([(350, 176), (390, 194), (408, 252), (398, 348), (342, 434), (256, 466), (322, 360)], _tone(g, 0.62))
    p.line([(136, 236), (130, 300), (152, 372)], (168, 208, 116), 21)
    p.oval(256, 166, 108, 47, (232, 222, 188))  # the top cut off with the machete
    p.oval(256, 166, 78, 31, (252, 250, 240), (196, 172, 126), 5)
    p.oval(256, 170, 50, 18, (150, 168, 172))
    for w, c in ((25, (120, 26, 30)), (17, (226, 60, 56))):  # a straw
        p.line([(262, 168), (318, 62), (366, 42)], c, w)
    for t in (0.2, 0.45, 0.7):
        p.line([(262 + 56 * t - 7, 168 - 106 * t - 3), (262 + 56 * t + 8, 168 - 106 * t + 4)], (250, 236, 228), 7)
    return p.done()


def cloth_coffee_maker():
    """The chorreador: a wooden stand, the cloth bag, the cup under it."""
    p = Pad()
    for x in (124, 388):
        p.line([(x, 82), (x, 452)], WOOD_DARK, 29)
        p.line([(x, 82), (x, 452)], WOOD, 21)
        p.line([(x - 5, 92), (x - 5, 440)], WOOD_LIGHT, 5)
    p.box(84, 440, 428, 480, 7, WOOD_DARK)
    p.box(88, 440, 424, 470, 6, WOOD)
    p.line([(98, 448), (412, 448)], WOOD_LIGHT, 5)
    # the bag: a limp sock of cloth gathered on a ring, folds down its length, wet and brown only at the tip
    bag = [(172, 92), (340, 92), (336, 150), (318, 206), (304, 262), (276, 312), (250, 326), (228, 306), (206, 256), (192, 200), (176, 146)]
    p.poly([(256 + (x - 256) * 1.05, y + 3) for x, y in bag], _tone(CLOTH, 0.4))
    p.poly(bag, CLOTH)
    _soft(p, (112, 66, 38), 13, lambda d: d.polygon([(v[0] * K, v[1] * K) for v in ((212, 250), (300, 246), (276, 308), (250, 322), (230, 304))], fill=235))
    for x0, x1, x2, k in ((196, 214, 240, 0.62), (228, 236, 248, 0.74), (262, 262, 256, 0.6), (292, 284, 264, 0.72), (320, 304, 272, 0.55)):
        p.line([(x0, 100), (x0 + 5, 160), (x1, 220), (x2, 296)], _tone(CLOTH, k), 8)
        p.line([(x0 + 10, 100), (x0 + 14, 160), (x1 + 6, 214)], (248, 242, 222), 6)
    p.box(100, 66, 412, 100, 7, WOOD_DARK)
    p.box(104, 68, 408, 94, 6, WOOD)
    p.oval(256, 84, 80, 14, IRON_LIGHT)
    p.oval(256, 84, 70, 9, (50, 28, 18))
    p.line([(256, 314), (256, 366)], (92, 46, 22), 7)
    _mug(p, 206, 306, 364, 438, (224, 220, 208), (64, 32, 18), (60, 90, 150))
    _smoke(p, 176, 366, 5, -1, STEAM)
    return p.done()


def strong_coffee():
    p = Pad()
    p.oval(246, 442, 190, 43, _tone((38, 72, 128), 0.5))
    p.oval(246, 434, 184, 39, (216, 218, 214))
    p.oval(246, 436, 140, 26, (164, 168, 168))
    _mug(p, 126, 356, 186, 412, (44, 82, 146), (34, 17, 12), (214, 218, 218))  # blue enamel
    for x, y in ((140, 250), (196, 366), (280, 300), (236, 240)):  # specks and a chip in the enamel
        p.oval(x, y, 6, 5, (196, 206, 216))
    p.oval(210, 398, 15, 9, (26, 24, 26))
    for x, y in ((96, 446), (134, 462), (392, 440), (420, 456)):  # beans
        p.oval(x, y, 20, 14, (36, 18, 12))
        p.oval(x - 1, y - 1, 17, 11, (98, 54, 30))
        p.line([(x - 13, y), (x + 13, y - 2)], (36, 18, 12), 4)
    _smoke(p, 206, 146, 8, 1, STEAM)
    _smoke(p, 284, 142, 7, -1, STEAM)
    return p.done()


def sugar_water():
    p = Pad()
    c = (218, 214, 202)
    _mug(p, 122, 344, 176, 430, c, (196, 118, 44), (58, 108, 72))  # white enamel with a green rim
    p.line(_arc(233, 178, 113, 33, 20, 160), (58, 108, 72), 9)
    p.poly([(330, 470), (346, 404), (408, 404), (424, 470)], _tone(PANELA, 0.45))  # a bit of tapa beside it
    p.poly([(336, 466), (350, 408), (404, 408), (418, 466)], PANELA)
    p.oval(377, 408, 28, 10, _tone(PANELA, 1.5))
    _smoke(p, 196, 138, 8, 1, STEAM)
    _smoke(p, 276, 134, 7, -1, STEAM)
    return p.done()


def linden_tea():
    p = Pad()
    p.oval(246, 438, 190, 43, (130, 120, 108))
    p.oval(246, 430, 184, 39, (232, 226, 214))
    c = (236, 230, 218)
    for w, k in ((27, 0.45), (18, 0.9)):
        p.line(_arc(352, 282, 58, 54, -80, 90), _tone(c, k), w)
    p.poly([(112, 214), (380, 214), (364, 308), (314, 392), (178, 392), (128, 308)], _tone(c, 0.5))
    p.poly([(117, 214), (375, 214), (358, 304), (310, 386), (182, 386), (134, 304)], c)
    p.poly([(318, 216), (375, 214), (358, 304), (310, 386), (276, 386)], _tone(c, 0.76))
    p.oval(246, 212, 134, 37, (248, 244, 234))
    p.oval(246, 216, 121, 29, (232, 186, 62))
    p.oval(222, 212, 56, 12, (250, 220, 120))
    for x, y in ((166, 306), (238, 326), (306, 302)):  # little blue flowers painted on it
        for i in range(5):
            a = math.radians(72 * i)
            p.oval(x + 9 * math.cos(a), y + 9 * math.sin(a), 7, 7, (78, 112, 170))
        p.oval(x, y, 5, 5, (240, 200, 90))
    _leaf(p, 420, 460, 200, 128, (112, 152, 74), 0.36)  # a sprig of tilo on the plate
    _leaf(p, 404, 452, 244, 84, (150, 184, 98), 0.3)
    for x, y in ((330, 446), (350, 458), (312, 456), (334, 466)):
        p.oval(x, y, 10, 9, (246, 230, 150))
    _smoke(p, 216, 176, 8, 1, STEAM)
    return p.done()


def ginger_lime_drink():
    p = Pad()
    _tumbler(p, (164, 88, 30))
    for x, y, r in ((220, 212, 34), (286, 238, 36), (232, 282, 32)):  # ice
        p.box(x - r, y - r, x + r, y + r, 9, (206, 150, 92))
        p.box(x - r + 6, y - r + 6, x + r - 10, y + r - 12, 7, (232, 190, 140))
    g = (106, 168, 52)
    p.oval(354, 124, 61, 61, _tone(g, 0.5))  # a slice of lime on the rim
    p.oval(354, 124, 57, 57, g)
    p.oval(354, 124, 47, 47, (222, 234, 168))
    for i in range(8):
        a = math.radians(45 * i + 10)
        p.poly([(354 + 7 * math.cos(a), 124 + 7 * math.sin(a)), (354 + 42 * math.cos(a - 0.3), 124 + 42 * math.sin(a - 0.3)), (354 + 42 * math.cos(a + 0.3), 124 + 42 * math.sin(a + 0.3))], (158, 200, 84))
    for x, y, rx, ry in ((116, 440, 47, 29), (84, 412, 27, 23), (152, 418, 25, 21), (130, 468, 25, 17)):  # a root of ginger
        p.oval(x, y, rx + 3, ry + 3, (96, 66, 34))
        p.oval(x, y, rx, ry, (206, 164, 100))
    p.oval(78, 404, 15, 13, (242, 214, 130))
    p.line(_arc(116, 440, 32, 20, 200, 330), (150, 108, 62), 4)
    return p.done()


def rice_drink():
    p = Pad()
    p.patches = False  # they turn into marble veins in a white drink
    for dx in (0, 25):  # sticks of cinnamon, standing in it
        p.line([(292 + dx, 220), (350 + dx, 42)], (74, 36, 18), 27)
        p.line([(292 + dx, 220), (350 + dx, 42)], (160, 88, 44), 20)
        p.line([(288 + dx, 214), (344 + dx, 46)], (206, 136, 76), 5)
        p.oval(350 + dx, 42, 9, 6, (62, 30, 16))
    c = (238, 224, 200)
    p.poly([(150, 124), (362, 124), (336, 460), (176, 460)], _tone(GLASS, 0.7))
    p.oval(256, 458, 81, 20, _tone(GLASS, 0.7))
    p.poly([(162, 160), (350, 160), (326, 438), (186, 438)], c)
    p.oval(256, 438, 70, 16, _tone(c, 0.85))
    p.poly([(300, 160), (350, 160), (326, 438), (290, 450)], _tone(c, 0.74))
    p.oval(256, 160, 94, 20, (250, 242, 224))
    p.oval(250, 159, 52, 9, (188, 128, 82))  # ground cinnamon
    p.line(_arc(256, 124, 106, 22, 0, 360), (206, 222, 224), 6)
    for dx in (0, 25):
        p.line([(315 + dx, 150), (350 + dx, 42)], (160, 88, 44), 20)
    p.line([(180, 190), (198, 410)], (255, 252, 244), 9)
    return p.done()


def cane_juice():
    p = Pad()
    _tumbler(p, (178, 184, 66), x=226, level=152)
    for i, (x0, y0, x1, y1) in enumerate(((392, 470, 330, 64), (450, 468, 420, 104))):  # lengths of cane
        c = (134, 158, 66) if i else (156, 124, 80)
        p.line([(x0, y0), (x1, y1)], _tone(c, 0.4), 51)
        p.line([(x0, y0), (x1, y1)], c, 43)
        p.line([(x0 - 11, y0 - 6), (x1 - 11, y1 + 6)], _tone(c, 1.5), 9)
        for t in (0.2, 0.48, 0.76):
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            p.line([(x - 23, y + 4), (x + 23, y - 3)], _tone(c, 0.45), 9)
            p.line([(x - 22, y - 5), (x + 22, y - 12)], (226, 220, 160), 6)
        p.oval(x1, y1 - 2, 27, 17, (250, 244, 204), _tone(c, 0.35), 6)
    for x, y in ((190, 154), (230, 148), (262, 157), (212, 160)):  # froth
        p.oval(x, y, 13, 6, (240, 242, 190))
    return p.done()


def moonshine():
    p = Pad()
    _flask(p, (120, 146, 142), (196, 208, 200), (142, 370, 236, 474), 32, 96, 262)
    c = (212, 178, 110)  # stopped with a corn cob
    p.box(226, 24, 286, 102, 17, _tone(c, 0.45))
    p.box(230, 26, 282, 98, 15, c)
    for i in range(5):
        for j in range(3):
            p.oval(241 + j * 15 + (i % 2) * 3, 38 + i * 13, 6, 5, (240, 212, 140), _tone(c, 0.6), 2)
    _cord(p, [(222, 118), (290, 122)], SACK, 11)
    _cord(p, [(222, 132), (290, 130)], SACK, 11)
    _cord(p, [(286, 126), (318, 160), (314, 196)], SACK, 8)
    return p.done()


# --- Bottles and jars ---

def holy_water():
    p = Pad()
    _flask(p, (142, 176, 200), (110, 168, 214), (160, 352, 226, 472), 34, 92, 254)
    _cork(p, 256, 40, 98, 25)
    for w, c in ((33, (70, 100, 130)), (23, (246, 248, 250))):
        p.line([(256, 286), (256, 430)], c, w)
        p.line([(208, 334), (304, 334)], c, w)
    return p.done()


def negrita_water():
    """The spring of the Basilica: a round blue flask with a golden cross and golden rays."""
    p = Pad()
    _glow(p, [(256, 250), (256, 370)], (120, 180, 255), 330, 34, 150)
    b = (46, 104, 190)
    p.box(222, 96, 290, 220, 9, _tone(b, 0.4))
    p.box(228, 100, 284, 220, 8, _tone(b, 1.2))
    p.oval(256, 330, 151, 145, _tone(b, 0.4))
    p.oval(256, 330, 145, 139, b)
    p.oval(280, 356, 104, 100, _tone(b, 0.72))
    p.oval(250, 322, 112, 108, _tone(b, 1.25))
    p.line(_arc(256, 330, 122, 116, 160, 235), (222, 240, 255), 15)
    p.box(210, 194, 302, 216, 7, GOLD, GOLD_DARK, 4)
    p.box(218, 54, 294, 112, 9, GOLD_DARK)
    p.box(222, 57, 290, 108, 8, GOLD)
    p.line([(236, 66), (236, 100)], GOLD_LIGHT, 8)
    p.oval(256, 42, 19, 19, GOLD, GOLD_DARK, 4)
    for i in range(16):
        a = math.radians(22.5 * i)
        r = 96 if i % 2 else 82
        p.line([(256 + 58 * math.cos(a), 332 + 58 * math.sin(a)), (256 + r * math.cos(a), 332 + r * math.sin(a))], GOLD_LIGHT, 8)
    p.oval(256, 332, 53, 53, GOLD, GOLD_DARK, 5)
    p.line([(256, 298), (256, 368)], (252, 246, 226), 15)
    p.line([(232, 322), (280, 322)], (252, 246, 226), 15)
    return p.done()


def florida_water():
    p = Pad()
    _flask(p, (132, 156, 96), (186, 196, 96), (176, 336, 196, 474), 27, 84, 216)
    p.box(222, 34, 290, 92, 8, GOLD_DARK)
    p.box(226, 37, 286, 88, 7, GOLD)
    p.line([(238, 46), (238, 80)], GOLD_LIGHT, 7)
    p.box(184, 262, 328, 424, 5, (240, 226, 190), (150, 116, 70), 4)  # a label with flowers
    for x, y, c, r in ((222, 310, (214, 74, 104), 21), (284, 326, (238, 160, 60), 20), (244, 370, (150, 92, 168), 21)):
        _leaf(p, x, y, 40, 40, (78, 128, 66), 0.32)
        _leaf(p, x, y, 200, 36, (78, 128, 66), 0.32)
        for i in range(6):
            a = math.radians(60 * i)
            p.oval(x + r * 0.62 * math.cos(a), y + r * 0.62 * math.sin(a), r * 0.52, r * 0.52, c)
        p.oval(x, y, r * 0.36, r * 0.36, (250, 226, 120))
    return p.done()


def salve():
    p = Pad()
    j = (156, 112, 70)
    p.box(132, 250, 380, 446, 33, _tone(j, 0.4))  # a clay pot of green salve
    p.box(138, 252, 374, 440, 30, j)
    p.box(306, 262, 374, 438, 26, _tone(j, 0.66))
    p.line([(164, 290), (164, 404)], _tone(j, 1.5), 13)
    p.oval(256, 246, 135, 43, _tone(j, 0.45))
    p.oval(256, 242, 129, 38, _tone(j, 1.2))
    p.oval(256, 246, 110, 29, (138, 150, 92))
    p.oval(236, 240, 62, 13, (170, 180, 122))
    c = (196, 60, 52)  # its cloth cover, off to one side
    p.poly([(330, 470), (354, 402), (420, 384), (470, 420), (462, 474), (400, 488)], _tone(c, 0.45))
    p.poly([(336, 466), (358, 406), (418, 390), (464, 422), (456, 468), (400, 482)], c)
    for i in range(4):
        p.line([(352 + i * 28, 406), (346 + i * 30, 468)], (240, 226, 206), 6)
        p.line([(350, 410 + i * 18), (456, 408 + i * 18)], (240, 226, 206), 6)
    _cord(p, [(136, 276), (256, 292), (376, 276)], SACK, 10)
    _leaf(p, 112, 460, -40, 86, (88, 138, 70), 0.3)
    _leaf(p, 96, 456, 10, 78, (110, 160, 80), 0.3)
    return p.done()


# --- Light and faith ---

def tallow_candle():
    p = Pad()
    wax = (232, 212, 160)
    p.oval(256, 440, 151, 41, BRASS_DARK)  # a tin saucer
    p.oval(256, 432, 146, 36, BRASS)
    p.oval(256, 430, 112, 23, BRASS_DARK)
    for w, c in ((23, BRASS_DARK), (14, BRASS_LIGHT)):
        p.line(_arc(404, 420, 37, 30, -120, 130), c, w)
    p.box(196, 206, 316, 434, 13, _tone(wax, 0.5))
    p.box(200, 208, 312, 428, 11, wax)
    p.box(280, 214, 312, 428, 9, _tone(wax, 0.72))
    p.oval(256, 210, 57, 17, _tone(wax, 1.08))
    for x, y0, y1, w in ((204, 212, 330, 21), (232, 216, 286, 17), (306, 214, 372, 23), (282, 216, 262, 15)):  # runs of wax
        p.line([(x, y0), (x, y1)], _tone(wax, 1.05), w)
        p.oval(x, y1 + 3, w * 0.62, w * 0.75, _tone(wax, 1.08))
    p.oval(230, 430, 47, 14, wax)
    p.line([(256, 208), (256, 180)], INK, 7)
    _flame(p, 256, 192, 0.78)
    return p.done()


def negrita_candle():
    """A tall white candle with a blue ribbon and a golden medal."""
    p = Pad()
    wax, blue = (244, 240, 230), (54, 104, 184)
    p.box(198, 170, 314, 478, 11, _tone(wax, 0.5))
    p.box(202, 172, 310, 474, 9, wax)
    p.box(280, 178, 310, 474, 7, _tone(wax, 0.74))
    p.oval(256, 174, 55, 16, (255, 252, 240))
    p.line([(212, 178), (212, 240)], (255, 252, 242), 17)
    p.line([(300, 178), (300, 222)], (255, 252, 242), 17)
    p.box(194, 288, 318, 344, 5, _tone(blue, 0.5))
    p.box(196, 290, 316, 340, 4, blue)
    p.line([(204, 300), (300, 300)], _tone(blue, 1.6), 7)
    for s in (-1, 1):  # the bow and its tails
        p.poly([(256, 316), (256 + s * 96, 270), (256 + s * 108, 318), (256 + s * 94, 360)], _tone(blue, 0.5))
        p.poly([(256, 316), (256 + s * 88, 280), (256 + s * 98, 318), (256 + s * 86, 350)], _tone(blue, 1.12))
        p.poly([(250, 330), (262, 330), (256 + s * 66, 452), (256 + s * 28, 460)], _tone(blue, 0.9))
    for i in range(12):  # the medal
        a = math.radians(30 * i)
        p.line([(256, 322), (256 + 47 * math.cos(a), 322 + 47 * math.sin(a))], GOLD_LIGHT, 8)
    p.oval(256, 322, 33, 33, GOLD, GOLD_DARK, 5)
    p.oval(256, 322, 14, 19, (84, 60, 42))
    p.line([(256, 172), (256, 146)], INK, 7)
    _flame(p, 256, 158, 0.74)
    return p.done()


def matchbox():
    p = Pad()
    blue, card, stick = (40, 86, 152), (214, 186, 136), (238, 212, 158)
    p.box(128, 60, 384, 300, 5, _tone(card, 0.45))  # the drawer, pulled up out of the sleeve
    p.box(134, 66, 378, 300, 4, card)
    p.box(150, 82, 362, 300, 3, (62, 42, 28))
    for i in range(9):  # matches side by side
        x, y = 164 + i * 23, 118 + (i * 7) % 5 * 5
        p.line([(x, y), (x, 300)], _tone(stick, 0.5), 17)
        p.line([(x, y), (x, 300)], stick, 12)
        p.oval(x, y, 12, 17, (110, 16, 16))
        p.oval(x, y, 10, 15, (214, 40, 34))
        p.oval(x - 3, y - 5, 3, 4, (255, 170, 150))
    p.box(102, 254, 410, 470, 7, _tone(blue, 0.4))
    p.box(108, 258, 404, 464, 5, blue)
    p.box(108, 258, 136, 464, 4, (96, 58, 44))  # where they strike
    p.box(376, 258, 404, 464, 4, (74, 44, 34))
    p.box(154, 282, 358, 440, 4, (242, 208, 92), (250, 236, 180), 4)
    p.poly([(256, 296), (292, 352), (286, 398), (256, 418), (226, 398), (220, 352)], (214, 62, 34))  # a flame on the lid
    p.poly([(256, 340), (274, 372), (268, 398), (256, 406), (244, 398), (238, 372)], (250, 226, 130))
    return p.done(-9)


def seed_rosary():
    p = Pad()
    _hook(p)
    left, right = _loop(80, 304, 126, 26)
    pts = left + right[1:-1]
    _cord(p, pts, (96, 40, 34), 4)
    _beads(p, pts, 13, (168, 44, 36), 1, {i: (222, 196, 140) for i in range(4, 60, 8)})  # red seeds, the big ones pale
    _beads(p, [(256, 326), (256, 350)], 13, (168, 44, 36))
    for w, c in ((33, WOOD_DARK), (24, WOOD), (6, WOOD_LIGHT)):
        p.line([(256, 380), (256, 488)], c, w)
        p.line([(212, 416), (300, 416)], c, w)
    p.oval(256, 416, 8, 8, BRASS_LIGHT, BRASS_DARK, 2)
    return p.done()


def rue_bunch():
    p = Pad()
    g = (104, 146, 92)
    rnd = random.Random(2)
    for i in range(11):  # stems fanning out, small round leaves
        a = math.radians(-90 + (i - 5) * 13)
        l = 250 - abs(i - 5) * 13
        x1, y1 = 256 + l * math.cos(a), 340 + l * math.sin(a) * 1.08
        p.line([(256, 350), (x1, y1)], _tone(g, 0.6), 7)
        for t in (0.42, 0.58, 0.74, 0.9, 1.0):
            x, y = 256 + (x1 - 256) * t, 350 + (y1 - 350) * t
            for s in (-1, 1):
                b = a + s * 0.9
                k = _tone(g, rnd.uniform(0.75, 1.35))
                p.oval(x + 19 * math.cos(b), y + 19 * math.sin(b), 14, 12, _tone(k, 0.5))
                p.oval(x + 19 * math.cos(b), y + 19 * math.sin(b), 12, 10, k)
    for x, y in ((256, 78), (178, 116), (330, 112), (226, 142), (292, 150)):  # yellow flowers
        for i in range(4):
            a = math.radians(90 * i + 20)
            p.oval(x + 9 * math.cos(a), y + 9 * math.sin(a), 8, 8, (240, 206, 66))
        p.oval(x, y, 5, 5, (150, 170, 60))
    for i in range(7):
        p.line([(256 + (i - 3) * 5, 350), (256 + (i - 3) * 17, 476)], _tone(g, 0.5), 13)
        p.line([(256 + (i - 3) * 5, 350), (256 + (i - 3) * 17, 474)], _tone(g, 0.95), 8)
    red = (196, 34, 38)  # tied with a red ribbon
    for y in (346, 360, 374):
        p.line([(226, y), (286, y - 3)], _tone(red, 0.5), 17)
        p.line([(226, y), (286, y - 3)], red, 12)
    for s in (-1, 1):
        p.line(_arc(256 + s * 40, 354, 38, 21, 0, 360), red, 11)
        p.line([(256, 362), (256 + s * 56, 424)], red, 11)
    return p.done()


# --- Remedies and tools ---

def bandage_roll():
    p = Pad()
    c = CLOTH
    p.poly([(330, 398), (452, 424), (470, 462), (180, 470), (190, 430)], _tone(c, 0.45))  # the loose end
    p.poly([(330, 400), (446, 428), (462, 456), (186, 464), (196, 430)], _tone(c, 0.9))
    for i in range(7):
        p.line([(224 + i * 34, 436), (220 + i * 36, 458)], _tone(c, 0.66), 4)
    p.box(116, 176, 366, 442, 5, _tone(c, 0.45))
    p.oval(241, 440, 125, 33, _tone(c, 0.45))
    p.box(121, 180, 361, 438, 4, c)
    p.oval(241, 436, 120, 28, c)
    p.box(300, 190, 361, 442, 13, _tone(c, 0.7))
    for i in range(8):  # weave of the sackcloth
        p.line(_arc(241, 214 + i * 29, 120, 28, 12, 168), _tone(c, 0.78), 4)
    p.line([(152, 214), (152, 436)], (246, 240, 220), 13)
    p.oval(241, 180, 123, 47, _tone(c, 0.5))
    p.oval(241, 178, 119, 43, _tone(c, 1.04))
    for k in (0.8, 0.6, 0.4, 0.2):
        p.oval(241, 178, 119 * k, 43 * k, None, _tone(c, 0.58), 5)
    return p.done()


def aloe():
    """One long leaf cut in two: the tip half and the thick half side by side, the cut ends showing the gel."""
    p = Pad()
    g, gel = (98, 158, 92), (210, 238, 180)

    def piece(x, y0, y1, w0, w1, tip):
        # from the cut at y1 (width w1) up to y0 (width w0)
        left, right = [], []
        for i in range(13):
            t = i / 12
            w = w0 + (w1 - w0) * (t ** 0.8)
            y, bend = y0 + (y1 - y0) * t, 26 * math.sin(math.pi * t * 0.9)
            left.append((x - w + bend, y))
            right.append((x + w + bend, y))
        p.poly([(u - 6, v) for u, v in left] + [(u + 6, v) for u, v in reversed(right)], _tone(g, 0.4))
        for side, k in ((left, -1), (right, 1)):  # thorns along the edges
            for u, v in side[2:12:2]:
                p.poly([(u - k * 4, v - 10), (u + k * 17, v - 13), (u - k * 4, v + 10)], (226, 220, 150))
        p.poly(left + right[::-1], g)
        mid = [((a[0] + b[0]) / 2 + (b[0] - a[0]) * 0.12, a[1]) for a, b in zip(left, right)]
        p.poly(mid + right[::-1], _tone(g, 0.68))
        p.line([(u + (b[0] - u) * 0.28, v) for (u, v), b in zip(left[1:12], right[1:12])], _tone(g, 1.5), 9)
        cx = (left[-1][0] + right[-1][0]) / 2
        p.oval(cx, y1, w1 + 5, w1 * 0.42 + 5, _tone(g, 0.5))
        p.oval(cx, y1, w1, w1 * 0.42, g)
        p.oval(cx, y1, w1 - 11, w1 * 0.42 - 8, gel)
        p.oval(cx - w1 * 0.2, y1 - 4, w1 * 0.42, w1 * 0.13, (246, 253, 234))
        for dx, l in ((-w1 * 0.3, 40), (w1 * 0.26, 27)):  # gel dripping
            p.line([(cx + dx, y1 + 12), (cx + dx, y1 + 12 + l)], gel, 11)
            p.oval(cx + dx, y1 + 16 + l, 8, 10, (240, 250, 220))

    piece(160, 40, 392, 4, 62, True)
    piece(338, 92, 392, 58, 84, False)
    p.oval(338 + 0, 92, 58, 17, _tone(g, 0.6))
    p.oval(338 + 0, 92, 50, 12, gel)
    return p.done(7)


def firecracker():
    p = Pad()
    red = (196, 40, 38)
    p.oval(256, 444, 101, 27, _tone(red, 0.4))
    p.box(155, 214, 357, 444, 4, _tone(red, 0.4))
    p.box(160, 216, 352, 440, 4, red)
    p.oval(256, 440, 96, 23, red)
    p.box(304, 222, 352, 446, 13, _tone(red, 0.62))
    for y in (262, 402):  # paper bands and string
        p.line(_arc(256, y, 95, 23, 4, 176), (240, 196, 76), 25)
        p.line(_arc(256, y, 95, 23, 4, 176), (250, 226, 140), 7)
    p.line([(186, 250), (186, 436)], _tone(red, 1.5), 11)
    for i in range(5):
        p.poly([(176 + i * 34, 356), (192 + i * 34, 322), (208 + i * 34, 356)], (250, 240, 210) if i % 2 else (52, 100, 174))
    p.oval(256, 216, 99, 26, _tone(red, 0.4))
    p.oval(256, 213, 95, 23, (226, 190, 140))
    p.oval(256, 213, 21, 7, (60, 40, 30))
    fuse = [(256, 212), (258, 170), (292, 142), (330, 130), (350, 98)]
    _cord(p, fuse, (206, 176, 120), 11)
    _glow(p, [(350, 92), (351, 90)], (255, 150, 40), 130, 22, 210)
    rnd = random.Random(5)
    for i in range(18):  # sparks
        a, l = math.radians(20 * i + rnd.randint(-8, 8)), rnd.randint(26, 66)
        p.line([(350 + 13 * math.cos(a), 90 + 13 * math.sin(a)), (350 + l * math.cos(a), 90 + l * math.sin(a))], rnd.choice([(255, 226, 120), (255, 176, 60)]), 5)
    p.oval(350, 90, 17, 17, (255, 250, 220))
    return p.done()


def grandfather_key():
    p = Pad()
    c = (176, 134, 64)
    for x, y in ((256, 82), (214, 142), (298, 142)):  # a clover bow
        p.oval(x, y, 47, 47, None, _tone(c, 0.35), 27)
        p.oval(x, y, 44, 44, None, c, 19)
        p.line(_arc(x, y, 37, 37, 180, 290), BRASS_LIGHT, 6)
    p.line([(256, 172), (256, 474)], _tone(c, 0.35), 43)
    p.line([(256, 172), (256, 474)], c, 33)
    p.line([(247, 184), (247, 466)], BRASS_LIGHT, 7)
    for y in (186, 210):
        p.box(222, y, 290, y + 16, 7, _tone(c, 1.25), _tone(c, 0.4), 4)
    p.poly([(264, 370), (374, 370), (374, 408), (344, 408), (344, 394), (318, 394), (318, 424), (374, 424), (374, 464), (264, 464)], _tone(c, 0.35))
    p.poly([(266, 375), (368, 375), (368, 402), (350, 402), (350, 388), (312, 388), (312, 430), (368, 430), (368, 458), (266, 458)], _tone(c, 1.12))
    return p.done(-38)


def rope():
    """A coil of cabuya lying flat, seen from above, one end loose."""
    p = Pad()
    c = (204, 172, 110)

    def twist(pts, w):
        p.line(pts, _tone(c, 0.35), w + 8)
        p.line(pts, c, w)
        run = 0.0
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = math.hypot(x1 - x0, y1 - y0) or 1
            run += n
            if run > 15:
                run = 0.0
                ux, uy = (x1 - x0) / n, (y1 - y0) / n
                p.line([(x1 - uy * w * 0.45 - ux * 7, y1 + ux * w * 0.45 - uy * 7), (x1 + uy * w * 0.45 + ux * 7, y1 - ux * w * 0.45 + uy * 7)], _tone(c, 0.52), 5)

    twist([(330, 400), (396, 440), (470, 446)], 27)
    for d in (-13, -5, 4, 12):
        p.line([(468, 446), (494, 446 + d)], _tone(c, 1.15), 4)
    for r, dy in ((186, 26), (150, 14), (114, 2), (78, -10)):
        twist(_arc(250, 268 + dy, r, r * 0.72, 0, 360, 100), 30)
    twist(_arc(250, 234, 178, 128, 100, 330, 80), 30)
    for i in range(5):  # bound on one side
        p.line([(68 + i * 3, 226 + i * 15), (196, 236 + i * 10)], _tone(c, 0.4 if i % 2 else 1.2), 13)
    return p.done()


def radio_battery():
    p = Pad()
    body, top = (44, 52, 70), (196, 150, 72)
    p.oval(256, 446, 109, 31, (20, 20, 24))
    p.box(147, 150, 365, 446, 3, (20, 20, 24))
    p.box(152, 152, 360, 442, 3, body)
    p.oval(256, 442, 104, 27, body)
    p.box(152, 152, 360, 244, 3, top)  # a copper top, a dark body, a red band
    p.line(_arc(256, 244, 104, 27, 0, 180), top, 7)
    p.poly([(152, 244), (360, 244)] + _arc(256, 244, 104, 27, 0, 180), top)
    p.line(_arc(256, 280, 103, 27, 2, 178), (196, 42, 36), 23)
    p.box(308, 158, 360, 456, 19, (24, 26, 36))
    p.poly([(308, 156), (360, 156), (360, 244), (308, 264)], _tone(top, 0.6))
    p.line([(180, 166), (180, 250)], (246, 214, 140), 15)
    p.line([(180, 306), (180, 446)], (116, 130, 158), 13)
    p.oval(256, 152, 108, 31, (110, 80, 36))
    p.oval(256, 148, 103, 27, (212, 200, 180))
    p.oval(256, 148, 74, 17, (150, 142, 130))
    p.box(226, 104, 286, 146, 7, (120, 92, 44))
    p.oval(256, 146, 30, 9, (150, 120, 66))
    p.oval(256, 106, 30, 11, BRASS_LIGHT)
    p.poly([(272, 318), (220, 388), (250, 388), (236, 440), (294, 366), (262, 366)], (244, 206, 80))  # a lightning bolt
    return p.done(-6)


def water_bucket():
    p = Pad()
    c = (140, 150, 158)
    for w, k in ((17, IRON_DARK), (9, IRON_LIGHT)):  # the handle up
        p.line(_arc(256, 214, 156, 166, 182, 358), k, w)
    p.box(224, 38, 288, 62, 9, WOOD, WOOD_DARK, 4)
    p.poly([(92, 212), (420, 212), (370, 462), (142, 462)], _tone(c, 0.4))
    p.oval(256, 460, 114, 23, _tone(c, 0.4))
    p.poly([(98, 212), (414, 212), (364, 456), (148, 456)], c)
    p.oval(256, 456, 108, 19, c)
    p.poly([(330, 230), (414, 212), (364, 456), (300, 472)], _tone(c, 0.62))
    p.line([(136, 262), (170, 440)], (222, 230, 236), 17)
    for y, r in ((300, 141), (396, 121)):
        p.line(_arc(256, y, r, 27, 6, 174), _tone(c, 0.55), 9)
        p.line(_arc(256, y + 7, r, 27, 6, 174), _tone(c, 1.4), 5)
    p.oval(256, 212, 162, 45, _tone(c, 1.35))
    p.oval(256, 216, 148, 36, (44, 104, 152))
    p.oval(240, 212, 100, 19, (104, 170, 212))
    p.line(_arc(236, 212, 64, 10, 170, 330), (232, 246, 252), 6)
    for x, y, s in ((92, 156, 1.9), (146, 122, 1.5), (404, 150, 1.8), (196, 154, 1.4), (346, 116, 1.3)):  # splashes
        _drop(p, x, y, s, (126, 188, 226))
    for x, y1 in ((122, 330), (386, 300)):
        p.line([(x, 226), (x + (6 if x < 256 else -8), y1)], (120, 184, 222), 11)
    return p.done()


def bare_wire():
    p = Pad()
    c = (216, 108, 28)
    for i, (r, dy) in enumerate(((150, 22), (134, 6), (118, -8))):  # an orange extension lead, coiled
        pts = _arc(232, 326 + dy, r, r * 0.74, 0, 360, 80)
        p.line(pts, _tone(c, 0.35), 31)
        p.line(pts, _tone(c, 0.85 + 0.1 * i), 22)
        p.line(_arc(228, 322 + dy, r, r * 0.74, 190, 300, 40), _tone(c, 1.6), 5)
    tail = [(360, 372), (430, 330), (424, 236), (370, 176)]
    p.line(tail, _tone(c, 0.35), 31)
    p.line(tail, c, 22)
    copper = (232, 150, 84)
    for pts, k in (([(372, 180), (346, 142), (304, 118)], (40, 42, 48)), ([(372, 180), (376, 132), (412, 92)], (200, 196, 190))):  # two wires, bare ends
        p.line(pts, INK, 19)
        p.line(pts, k, 13)
    for x, y, a in ((304, 118, 205), (412, 92, -48)):
        for d in (-17, -6, 6, 17):
            t = math.radians(a + d)
            p.line([(x, y), (x + 50 * math.cos(t), y + 50 * math.sin(t))], copper, 6)
    _bolt(p, [(262, 98), (294, 64), (318, 86), (350, 40), (374, 72), (414, 46), (436, 62)])
    _bolt(p, [(262, 98), (226, 84), (206, 112), (170, 100)])
    return p.done()


def grave_soil():
    p = Pad()
    cloth, soil = (150, 124, 90), (92, 60, 40)
    p.poly([(84, 424), (120, 316), (392, 316), (432, 420), (380, 466), (262, 480), (136, 464)], _tone(cloth, 0.4))  # an open cloth
    p.poly([(92, 420), (124, 322), (388, 322), (424, 416), (376, 460), (262, 474), (140, 458)], cloth)
    for a, b in (((120, 440), (170, 380)), ((226, 470), (236, 420)), ((388, 446), (340, 384)), ((312, 470), (300, 420))):
        p.line([a, b], _tone(cloth, 0.6), 9)
    p.poly([(116, 408)] + _arc(256, 408, 140, 186, 180, 360, 24) + [(396, 408)] + _arc(256, 408, 140, 34, 0, 180, 20), _tone(soil, 0.6))
    inside = lambda x, y: ((x - 256) / 136) ** 2 + ((y - 408) / (180 if y < 408 else 32)) ** 2 < 1
    _crumbs(p, inside, 330, (8, 15), [soil, _tone(soil, 1.3), _tone(soil, 0.75), (120, 84, 56)], 3)
    _crumbs(p, inside, 9, (10, 14), [(168, 160, 148)], 6)
    for w, c in ((41, (70, 66, 62)), (31, (206, 200, 186))):  # a little white wooden cross stuck in it
        p.line([(256, 56), (256, 268)], c, w)
        p.line([(182, 122), (330, 122)], c, w)
    p.line([(248, 62), (248, 256)], (240, 236, 224), 6)
    p.line([(270, 90), (266, 240)], (140, 132, 120), 4)
    _crumbs(p, lambda x, y: ((x - 256) / 44) ** 2 + ((y - 268) / 21) ** 2 < 1, 34, (8, 13), [soil, _tone(soil, 1.3)], 8)
    return p.done()


def sea_salt_sack():
    p = Pad()
    c = SACK
    p.poly([(120, 250), (392, 250), (420, 372), (392, 460), (256, 476), (120, 460), (92, 372)], _tone(c, 0.4))
    p.poly([(126, 252), (386, 252), (412, 372), (386, 454), (256, 468), (126, 454), (100, 372)], c)
    p.poly([(322, 254), (386, 252), (412, 372), (386, 454), (300, 466)], _tone(c, 0.66))
    for i in range(9):
        p.line([(140 + i * 29, 268), (124 + i * 33, 450)], _tone(c, 0.74), 3)
        p.line([(110, 280 + i * 20), (402, 280 + i * 20)], _tone(c, 0.8), 3)
    p.line([(140, 290), (126, 372), (146, 440)], _tone(c, 1.45), 13)
    for w, k in ((61, 0.45), (49, 1.12)):  # the rolled edge
        p.line(_arc(256, 242, 122, 23, 0, 360), _tone(c, k), w)
    _crumbs(p, _heap(256, 108, 262, 114), 260, (8, 13), [SALT, (214, 220, 226), (250, 252, 252)], 3)
    blue = (44, 98, 160)  # the sea: a painted wave
    for y in (344, 376):
        p.line([(170 + i * 9, y + 13 * math.sin(i * 0.75)) for i in range(20)], blue, 13)
    shell = (238, 200, 172)
    p.poly([(404, 470), (356, 424), (374, 396), (404, 388), (434, 396), (452, 424)], _tone(shell, 0.45))
    p.poly([(404, 464), (362, 424), (378, 400), (404, 394), (430, 400), (446, 424)], shell)
    for x in (374, 389, 404, 419, 434):
        p.line([(404, 460), (x, 402)], _tone(shell, 0.72), 4)
    _crumbs(p, lambda x, y: 60 < x < 200 and 462 < y < 482, 22, (6, 10), [SALT], 7)
    return p.done()


def salt_scoop():
    p = Pad()
    for w, c in ((49, WOOD_DARK), (38, WOOD), (9, WOOD_LIGHT)):  # a wooden scoop heaped with coarse salt
        p.line([(330, 226), (456, 84)], c, w)
    p.oval(212, 336, 157, 107, WOOD_DARK)
    p.oval(212, 330, 151, 101, WOOD)
    p.oval(212, 318, 137, 83, _tone(WOOD, 0.5))
    p.line(_arc(212, 332, 140, 94, 110, 170), WOOD_LIGHT, 9)
    rnd, spots = random.Random(9), []
    inside = lambda x, y: ((x - 212) / 128) ** 2 + ((y - 312) / (130 if y < 312 else 68)) ** 2 < 1
    while len(spots) < 150:
        x, y = rnd.uniform(70, 350), rnd.uniform(170, 400)
        if inside(x, y):
            spots.append((y, x))
    for y, x in sorted(spots) + [(456, 330), (470, 372), (440, 396), (462, 288)]:  # big square crystals
        r, a = rnd.uniform(12, 19), rnd.uniform(0, 1.5)
        q = [(x + r * math.cos(a + i * math.pi / 2), y + r * 0.86 * math.sin(a + i * math.pi / 2)) for i in range(4)]
        p.poly([(u, v + 4) for u, v in q], (112, 122, 132))
        p.poly(q, rnd.choice([SALT, (214, 222, 230), (250, 252, 254)]))
        p.poly([q[0], q[1], (x, y)], (190, 202, 212))
    return p.done()


SKETCHES = {f.__name__: f for f in (
    rice_and_beans, tamal, coconut_fudge, panela, pork_rinds, hot_pepper, hot_sauce_jar, coconut_water, cloth_coffee_maker, strong_coffee,
    sugar_water, linden_tea, ginger_lime_drink, rice_drink, cane_juice, moonshine, holy_water, negrita_water, florida_water, salve,
    tallow_candle, negrita_candle, matchbox, seed_rosary, rue_bunch, bandage_roll, aloe, firecracker, grandfather_key, rope, radio_battery,
    water_bucket, bare_wire, grave_soil, sea_salt_sack, salt_scoop)}
