"""Rough drawings of the accessories and three armors (P8-13), for `"sketch"` in art_manifest.json; see item_sketches.py.
What can hang, hangs on the same iron hook as the armor."""
import math
import random

from PIL import Image, ImageDraw

from item_sketches import BONE, BONE_DARK, BRASS, BRASS_DARK, BRASS_LIGHT, INK, IRON, IRON_DARK, IRON_LIGHT, K, RUST, Pad, _hanger, _tone, _vest
from weapon_sketches import LEATHER, WOOD, WOOD_DARK, WOOD_LIGHT, _arc, _drop, _glow, _smoke, _soft

GOLD, GOLD_LIGHT, GOLD_DARK = (200, 154, 64), (250, 216, 130), (112, 76, 30)
CHERRY, LEAF, PAPER = (176, 30, 34), (62, 108, 56), (206, 184, 138)


def _hook(p, y=40):
    p.line([(256, 0), (256, y)], IRON, 9)
    p.d.arc([234 * K, (y - 4) * K, 278 * K, (y + 44) * K], 270, 170, fill=IRON_LIGHT, width=8 * K)


def _cord(p, pts, color, w=8):
    p.line(pts, _tone(color, 0.45), w + 5)
    p.line(pts, color, w)


def _beads(p, pts, r, color, every=1, spots=None):
    for i, (x, y) in enumerate(pts):
        if i % every:
            continue
        c = (spots or {}).get(i, color)
        p.oval(x, y, r + 2, r + 2, _tone(c, 0.35))
        p.oval(x, y, r, r, c)
        p.oval(x - r * 0.3, y - r * 0.35, r * 0.3, r * 0.3, _tone(c, 1.0) if sum(c) > 700 else tuple(min(255, v + 110) for v in c))


def _loop(top, bottom, width, n=30):
    """A necklace hanging from a point: down one side and up the other."""
    out = []
    for i in range(n + 1):
        t = math.pi * i / n
        w = width * math.sin(t) ** 0.8 if 0 < i < n else 0
        out.append((256 - w, top + (bottom - top) * (1 - math.cos(t)) / 2))
    left = out
    right = [(512 - x, y) for x, y in reversed(out)]
    return left, right


def _necklace(p, color, bottom=340, width=104, w=6, top=78):
    left, right = _loop(top, bottom, width)
    _cord(p, left, color, w)
    _cord(p, right, color, w)
    return left, right


def _leaf(p, x, y, a, l, color=LEAF, wide=0.34):
    a = math.radians(a)
    dx, dy = math.cos(a) * l, math.sin(a) * l
    nx, ny = -dy * wide, dx * wide
    p.poly([(x, y), (x + dx * 0.45 + nx, y + dy * 0.45 + ny), (x + dx, y + dy), (x + dx * 0.45 - nx, y + dy * 0.45 - ny)], color)
    p.line([(x, y), (x + dx * 0.9, y + dy * 0.9)], _tone(color, 1.5), 3)


# --- Religious things and charms ---

def _scapular(p, cloth, cord):
    _hook(p)
    for s in (-1, 1):
        _cord(p, [(256, 80), (256 + s * 62, 190), (256 + s * 88, 262)], cord, 7)
        x, y = 256 + s * 88, 326
        p.box(x - 66, y - 78, x + 66, y + 84, 5, _tone(cloth, 0.45))
        p.box(x - 62, y - 76, x + 62, y + 78, 5, cloth)
        for i in range(9):  # stitches round the edge
            t = -52 + i * 13
            for a, b in (((x + t, y - 66), (x + t + 7, y - 66)), ((x + t, y + 68), (x + t + 7, y + 68)), ((x - 52, y + t * 1.2), (x - 52, y + t * 1.2 + 7)), ((x + 52, y + t * 1.2), (x + 52, y + t * 1.2 + 7))):
                p.line([a, b], (222, 204, 160), 3)


def scapular():
    p = Pad()
    _scapular(p, (120, 76, 46), (150, 104, 66))
    p.box(126, 280, 210, 372, 3, (226, 214, 184))
    p.line([(168, 294), (168, 358)], (150, 34, 34), 11)
    p.line([(148, 314), (188, 314)], (150, 34, 34), 11)
    p.box(302, 280, 386, 372, 3, (226, 214, 184))
    p.poly([(344, 358), (314, 322), (314, 304), (328, 296), (344, 308), (360, 296), (374, 304), (374, 322)], (164, 36, 36))  # a sacred heart
    p.line([(344, 288), (344, 304)], GOLD, 6)
    return p.done()


def scapular_ash():
    p = Pad()
    _scapular(p, (84, 58, 44), (74, 60, 54))
    for x in (168, 344):
        p.line([(x, 288), (x, 366)], (196, 192, 188), 9)
        p.line([(x - 24, 314), (x + 24, 314)], (196, 192, 188), 9)

    def ash(d):
        rnd = random.Random(4)
        for _ in range(60):
            x, y, r = rnd.choice((168, 344)) + rnd.randint(-56, 56), rnd.randint(300, 400), rnd.randint(6, 18)
            d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=130)

    _soft(p, (156, 152, 150), 5, ash)
    for a, b in (((110, 404), (150, 398)), ((302, 402), (330, 406)), ((372, 398), (404, 390))):  # embers in the burnt hem
        p.line([a, b], (240, 100, 30), 6)
    _smoke(p, 130, 250, 7, 1)
    _smoke(p, 396, 240, 7, -1)
    return p.done()


def caravaca_cross():
    p = Pad()
    _hook(p)
    _necklace(p, GOLD, 196, 60, 5)
    p.oval(256, 196, 15, 15, None, GOLD_LIGHT, 6)
    for w, c in ((37, GOLD_DARK), (27, GOLD), (7, GOLD_LIGHT)):
        o = -7 if w == 7 else 0
        p.line([(256 + o, 222), (256 + o, 462)], c, w)
        p.line([(202, 272 + o), (310, 272 + o)], c, w)
        p.line([(166, 340 + o), (346, 340 + o)], c, w)
    for x, y in ((256, 222), (196, 272), (316, 272), (160, 340), (352, 340), (256, 466)):
        p.oval(x, y, 20, 20, GOLD, GOLD_DARK, 5)
        p.oval(x - 4, y - 5, 6, 6, GOLD_LIGHT)
    p.oval(256, 340, 15, 15, (150, 24, 30), GOLD_LIGHT, 4)
    p.oval(256, 272, 10, 10, (150, 24, 30), GOLD_LIGHT, 3)
    return p.done()


def pilgrim_medal():
    p = Pad()
    _hook(p)
    blue = (54, 96, 170)
    p.poly([(214, 84), (298, 84), (298, 206), (256, 230), (214, 206)], blue)  # the ribbon
    p.poly([(242, 84), (270, 84), (270, 224), (256, 230), (242, 224)], (222, 220, 210))
    p.box(204, 74, 308, 98, 5, IRON_LIGHT, IRON_DARK, 4)
    p.oval(256, 240, 14, 14, None, IRON_LIGHT, 6)
    silver = (170, 174, 180)
    p.oval(256, 356, 90, 110, _tone(silver, 0.4))
    p.oval(256, 354, 84, 104, silver)
    p.oval(256, 354, 68, 88, _tone(silver, 0.62), _tone(silver, 1.3), 5)
    for i in range(16):  # rays and a church front, no faces
        a = math.pi * i / 8
        p.line([(256 + 34 * math.cos(a), 334 + 34 * math.sin(a)), (256 + 56 * math.cos(a), 334 + 60 * math.sin(a))], _tone(silver, 1.25), 5)
    p.poly([(220, 410), (220, 354), (236, 334), (256, 306), (276, 334), (292, 354), (292, 410)], _tone(silver, 1.3))
    p.line([(256, 284), (256, 310)], _tone(silver, 1.4), 6)
    p.line([(247, 293), (265, 293)], _tone(silver, 1.4), 6)
    p.poly([(246, 410), (246, 378), (256, 366), (266, 378), (266, 410)], _tone(silver, 0.4))
    return p.done()


def negrita_medal():
    p = Pad()
    _hook(p)
    _necklace(p, GOLD, 214, 92, 5)
    p.oval(256, 218, 14, 14, None, GOLD_LIGHT, 6)
    p.oval(256, 344, 92, 116, GOLD_DARK)
    p.oval(256, 342, 86, 110, GOLD)
    p.oval(256, 342, 68, 91, (26, 24, 30), GOLD_LIGHT, 4)
    for i in range(22):  # a crowned little statue in a bell-shaped gown, rays all round it, no face
        a = 2 * math.pi * i / 22
        p.line([(256 + 40 * math.cos(a), 336 + 54 * math.sin(a)), (256 + 56 * math.cos(a), 336 + 76 * math.sin(a))], GOLD, 5)
    p.poly([(244, 304), (268, 304), (280, 330), (288, 362), (302, 396), (256, 406), (210, 396), (224, 362), (232, 330)], GOLD_LIGHT)
    p.poly([(250, 310), (262, 310), (268, 350), (274, 396), (238, 396), (244, 350)], (72, 104, 168))
    p.oval(256, 292, 13, 15, (74, 66, 66))
    p.poly([(242, 284), (238, 262), (248, 272), (256, 256), (264, 272), (274, 262), (270, 284)], GOLD_LIGHT)
    for i in range(24):
        a = math.pi * i / 12
        p.oval(256 + 77 * math.cos(a), 342 + 100 * math.sin(a), 4, 4, GOLD_LIGHT)
    return p.done()


def deer_eye():
    p = Pad()
    red = (178, 30, 34)
    _hook(p)
    _necklace(p, red, 176, 74, 8)
    _beads(p, [(256, 176), (256, 204)], 13, red)
    p.oval(256, 312, 106, 94, (34, 18, 14))
    p.oval(256, 310, 99, 87, (112, 56, 30))

    def shade(d):  # one round polished seed, darker below
        d.ellipse([172 * K, 330 * K, 340 * K, 410 * K], fill=190)

    _soft(p, (54, 26, 18), 16, shade)
    _soft(p, (196, 122, 70), 12, lambda d: d.ellipse([190 * K, 240 * K, 280 * K, 290 * K], fill=190))
    p.line(_arc(256, 310, 90, 79, -58, 58), (22, 15, 14), 19)  # the dark band round its edge
    p.oval(218, 262, 17, 11, (246, 214, 176))
    _beads(p, [(256, 416)], 13, red)
    for i in range(-4, 5):  # tassel
        p.line([(256, 430), (256 + i * 5, 456), (256 + i * 7, 498)], _tone(red, 0.75 + (i % 3) * 0.25), 6)
    return p.done()


def sea_bean():
    p = Pad()
    p.oval(256, 256, 178, 146, (30, 16, 12))
    p.oval(256, 256, 172, 140, (132, 72, 40))
    _soft(p, (196, 124, 74), 20, lambda d: d.ellipse([140 * K, 126 * K, 330 * K, 206 * K], fill=210))  # a fat polished seed
    _soft(p, (74, 38, 24), 18, lambda d: d.ellipse([130 * K, 330 * K, 390 * K, 420 * K], fill=210))
    seed = Image.new("L", p.im.size, 0)
    ImageDraw.Draw(seed).ellipse([84 * K, 116 * K, 428 * K, 396 * K], fill=255)
    bare = p.im.copy()
    band = _arc(256, 232, 200, 40, 0, 180)
    p.line(band, (218, 168, 108), 74)  # the black band all round its middle, between two pale lines
    p.line(band, (54, 40, 38), 58)
    p.line(_arc(256, 226, 180, 38, 50, 130), (120, 100, 96), 7)
    p.im = Image.composite(p.im, bare, seed)
    p.d = ImageDraw.Draw(p.im)
    p.oval(186, 160, 34, 15, (252, 228, 200))
    p.oval(232, 148, 10, 6, (252, 228, 200))
    return p.done(-14)


def jet_bracelet():
    p = Pad()
    jet = (34, 34, 42)
    pts = _arc(256, 244, 158, 128, 0, 360, 24)[:-1]
    _cord(p, pts + pts[:1], (150, 30, 32), 5)
    _beads(p, pts, 21, jet, 1, {6: (178, 30, 34), 5: GOLD, 7: GOLD})
    p.oval(256, 398, 9, 9, None, GOLD_LIGHT, 5)
    p.poly([(236, 410), (276, 410), (284, 452), (268, 476), (242, 476), (230, 452)], jet)  # the jet charm
    p.line([(246, 418), (242, 456)], (150, 150, 164), 5)
    p.box(232, 404, 280, 420, 4, GOLD, GOLD_DARK, 3)
    return p.done()


def red_ribbon():
    p = Pad()
    red = (190, 28, 34)
    for s in (-1, 1):
        pts = [(256, 226), (256 + s * 60, 150), (256 + s * 130, 128), (256 + s * 156, 180), (256 + s * 120, 232), (256, 232)]
        p.line(pts, _tone(red, 0.4), 42)
        p.line(pts, red if s < 0 else _tone(red, 0.85), 33)
        p.line([(x, y - 9) for x, y in pts[:4]], _tone(red, 1.5), 6)
        tail = [(256, 240), (256 + s * 40, 310), (256 + s * 30, 380), (256 + s * 74, 456)]
        p.line(tail, _tone(red, 0.4), 40)
        p.line(tail, _tone(red, 0.92), 31)
        p.line([(x - 8, y) for x, y in tail[:-1]], _tone(red, 1.45), 5)
    p.box(226, 200, 286, 262, 17, _tone(red, 0.45))
    p.box(230, 202, 280, 256, 15, _tone(red, 1.1))
    p.line([(240, 210), (246, 246)], _tone(red, 1.6), 6)
    return p.done(-6)


def rue_pouch():
    p = Pad()
    _hook(p)
    cloth = (150, 122, 84)
    _necklace(p, (120, 40, 36), 196, 76, 7)
    for x, a, l in ((236, -118, 92), (250, -98, 118), (264, -78, 112), (280, -58, 90), (228, -140, 70), (290, -38, 66), (256, -90, 84)):  # rue
        ex, ey = x + math.cos(math.radians(a)) * l, 206 + math.sin(math.radians(a)) * l
        p.line([(x, 206), (ex, ey)], (70, 108, 58), 5)
        for t in (0.45, 0.7, 1.0):
            for d in (-46, 0, 46):
                _leaf(p, x + (ex - x) * t, 206 + (ey - 206) * t, a + d, 26, (92, 140, 72), 0.4)
    p.poly([(208, 186), (304, 186), (292, 224), (342, 300), (356, 392), (316, 452), (196, 452), (156, 392), (170, 300), (220, 224)], _tone(cloth, 0.45))
    p.poly([(214, 190), (298, 190), (286, 226), (332, 302), (346, 390), (310, 444), (202, 444), (166, 390), (180, 302), (226, 226)], cloth)
    for x0, x1 in ((232, 200), (248, 240), (266, 280), (278, 316)):
        p.line([(x0, 234), (x1, 330)], _tone(cloth, 0.65), 6)
    p.line([(212, 224), (300, 224)], (150, 40, 38), 15)
    p.line([(286, 226), (318, 268), (310, 304)], (150, 40, 38), 7)
    p.line([(250, 334), (250, 404)], (90, 60, 40), 7)
    p.line([(226, 358), (274, 358)], (90, 60, 40), 7)
    return p.done()


def _fang(p, x, y, l, w, color, bend=26):
    outer = [(x - w, y), (x - w * 0.92, y + l * 0.4), (x - w * 0.5 + bend * 0.3, y + l * 0.75), (x + bend, y + l)]
    inner = [(x + w, y), (x + w * 1.05, y + l * 0.4), (x + w * 0.9, y + l * 0.72), (x + bend, y + l)]
    p.poly(outer + inner[::-1], _tone(color, 0.5))
    p.poly([(a + 5, b) for a, b in outer[:-1]] + [outer[-1]] + [(a - 7, b) for a, b in inner[::-1][1:]], color)
    p.line([(a + 14, b + 6) for a, b in outer[:-1]], tuple(min(255, v + 80) for v in color), 7)


def black_fang():
    p = Pad()
    _hook(p)
    _necklace(p, LEATHER, 176, 86, 9)
    ts = [i / 16 for i in range(17)]

    def side(s):
        return [(238 + s * 50 * math.cos(t * 1.54) + 78 * t * t, 206 + 270 * t) for t in ts]  # a thick curved tooth, black at the root, worn pale at the tip
    p.poly(side(-1) + side(1)[::-1], INK)
    for i, t in enumerate(ts[:-1]):
        k = 40 + 130 * t ** 1.6
        a, b = side(-0.88), side(0.88)
        p.poly([a[i], b[i], b[i + 1], a[i + 1]], (int(k * 1.02), int(k), int(k * 1.04)))
    p.line(side(-0.5)[1:12], (178, 176, 190), 8)
    p.box(182, 184, 296, 234, 11, BRASS_DARK)
    p.box(186, 188, 288, 228, 9, BRASS)
    p.line([(194, 198), (280, 198)], BRASS_LIGHT, 6)
    _beads(p, [(190, 156), (322, 156)], 15, (170, 24, 28))
    return p.done()


def segua_tooth():
    p = Pad()
    _hook(p)
    red = (166, 30, 34)
    _necklace(p, red, 206, 58, 6)
    p.line([(268, 200), (300, 232), (292, 270)], red, 5)
    p.line([(244, 200), (216, 236), (222, 262)], red, 5)
    _fang(p, 252, 214, 266, 32, (208, 182, 116), 36)
    for y in (216, 228, 240):
        p.line([(218, y), (288, y - 3)], red, 9)
    p.line([(246, 300), (252, 360)], (120, 92, 50), 4)
    p.line([(262, 330), (266, 380)], (120, 92, 50), 3)
    _drop(p, 290, 492, 1.0, (120, 14, 18))
    return p.done()


def croc_teeth():
    p = Pad()
    _hook(p)
    left, right = _necklace(p, LEATHER, 330, 168, 9)
    pts = left[5:] + right[1:-5]
    for i, (x, y) in enumerate(pts):
        if i % 4 == 0:
            c = (222, 210, 172) if i % 8 else (204, 188, 146)
            l = 62 + 46 * max(0, 1 - abs(x - 256) / 170)
            a = math.radians(90 + (256 - x) * -0.16)
            nx, ny = -math.sin(a) * 15, math.cos(a) * 15
            tip = (x + math.cos(a) * l, y + math.sin(a) * l)
            p.poly([(x - nx * 1.15, y - ny * 1.15), tip, (x + nx * 1.15, y + ny * 1.15)], (76, 62, 44))
            p.poly([(x - nx, y - ny), (tip[0], tip[1] - 5), (x + nx, y + ny)], c)
            p.line([(x - 4, y + 9), ((x * 2 + tip[0]) / 3 - 2, (y * 2 + tip[1]) / 3)], (252, 246, 224), 5)
            p.oval(x, y, 13, 9, LEATHER, _tone(LEATHER, 0.5), 3)
        elif i % 4 == 2:
            _beads(p, [(x, y)], 10, (46, 100, 74))
    return p.done()


def bone_rosary():
    p = Pad()
    _hook(p)
    left, right = _loop(80, 300, 124, 26)
    pts = left + right[1:-1]
    _cord(p, pts, (70, 54, 46), 4)
    _beads(p, pts, 12, BONE, 1, {i: (150, 124, 90) for i in range(5, 60, 8)})
    _beads(p, [(256, 322), (256, 346)], 12, BONE)
    for w, c in ((29, INK), (21, IRON), (5, IRON_LIGHT)):
        p.line([(256, 374), (256, 490)], c, w)
        p.line([(214, 412), (298, 412)], c, w)
    for x, y in ((256, 372), (210, 412), (302, 412), (256, 492)):
        p.oval(x, y, 13, 13, IRON, IRON_DARK, 4)
    return p.done()


def pocket_watch(open_lid=False):
    p = Pad()
    metal, light, dark = (GOLD, GOLD_LIGHT, GOLD_DARK) if not open_lid else ((140, 116, 76), (214, 190, 140), (62, 46, 30))
    for i, (x, y) in enumerate([(262 + 12 * i, 92 - 9 * i) for i in range(5)] + [(322 + 15 * i, 58 + 21 * i) for i in range(7)] + [(426 - 3 * i, 206 + 22 * i) for i in range(9)]):  # chain
        p.oval(x, y, 11, 8 if i % 2 else 12, None, metal, 5)
    cy = 296
    if open_lid:  # the lid stands open above the dial
        p.oval(196, 122, 112, 98, dark)
        p.oval(194, 120, 104, 90, metal)
        p.oval(194, 120, 86, 72, _tone(metal, 0.6), light, 4)
        p.box(196, 196, 248, 216, 4, dark)
    p.box(236, cy - 184, 276, cy - 146, 7, metal, dark, 4)
    p.oval(256, cy - 192, 23, 19, None, light, 8)
    p.oval(256, cy, 158, 158, dark)
    p.oval(254, cy - 2, 150, 150, metal)
    p.line(_arc(254, cy - 2, 142, 142, 190, 280), light, 8)
    p.oval(256, cy, 124, 124, (222, 210, 178), dark, 5)
    for i in range(12):
        a = math.pi * i / 6
        r = 88 if i % 3 == 0 else 97
        p.line([(256 + 110 * math.sin(a), cy - 110 * math.cos(a)), (256 + r * math.sin(a), cy - r * math.cos(a))], INK, 8 if i % 3 == 0 else 5)
    h, m = (-0.12, 0.52) if open_lid else (-1.05, 1.05)
    p.line([(256, cy), (256 + 56 * math.sin(h), cy - 56 * math.cos(h))], INK, 11)
    p.line([(256, cy), (256 + 88 * math.sin(m), cy - 88 * math.cos(m))], INK, 7)
    p.oval(256, cy, 10, 10, dark)
    if open_lid:
        for pts in ([(196, cy + 88), (232, cy + 30), (222, cy - 10), (276, cy - 58), (330, cy - 78)], [(232, cy + 30), (296, cy + 48), (346, cy + 34)], [(276, cy - 58), (266, cy - 110)]):
            p.line(pts, (70, 70, 74), 4)
            p.line([(x + 3, y + 2) for x, y in pts], (250, 250, 250), 2)
    else:
        p.line(_arc(256, cy, 104, 104, 200, 250), (252, 250, 240), 7)
    return p.done()


def notary_watch():
    return pocket_watch(True)


# --- Things to wear ---

def _hat(p, color, band, straw=False):
    _hook(p, 30)
    p.oval(256, 336, 214, 84, _tone(color, 0.45))
    p.oval(256, 326, 210, 80, color)
    p.oval(256, 320, 160, 52, _tone(color, 0.7))
    p.poly([(150, 320), (166, 200), (196, 120), (236, 96), (256, 110), (276, 96), (316, 120), (346, 200), (362, 320), (256, 350)], _tone(color, 0.6))
    p.poly([(156, 316), (172, 202), (202, 126), (238, 104), (256, 118), (272, 104), (304, 126), (330, 202), (342, 318), (256, 344)], _tone(color, 1.12))
    p.line([(256, 118), (250, 190)], _tone(color, 0.7), 9)
    p.poly([(158, 270), (354, 270), (362, 320), (256, 350), (150, 320)], band)
    p.line([(160, 274), (256, 298), (352, 274)], _tone(band, 1.6), 5)
    if straw:
        for i in range(-8, 9):  # woven straw
            p.line([(256 + i * 9, 128 + abs(i) * 5), (256 + i * 11, 268)], _tone(color, 0.8), 3)
        for y in range(140, 268, 14):
            p.line([(186 - (y - 140) * 0.18, y), (326 + (y - 140) * 0.18, y)], _tone(color, 0.8), 3)
        for r in (0.98, 0.9, 0.82):
            p.line(_arc(256, 326, 210 * r, 80 * r, 5, 175), _tone(color, 0.75), 4)
        for i in range(0, 180, 6):
            a = math.radians(i)
            p.line([(256 + 172 * math.cos(a), 326 + 62 * math.sin(a)), (256 + 206 * math.cos(a), 326 + 78 * math.sin(a))], _tone(color, 0.8), 3)
    else:
        for r in (0.96, 0.88):
            p.line(_arc(256, 326, 210 * r, 80 * r, 0, 180), _tone(color, 0.6), 4)


def canvas_hat():
    p = Pad()
    _hat(p, (136, 128, 92), (74, 60, 42))
    for s in (-1, 1):
        p.oval(256 + s * 60, 214, 6, 6, BRASS_LIGHT, BRASS_DARK, 2)
        _cord(p, [(256 + s * 120, 352), (256 + s * 92, 430), (256 + s * 10, 476)], (92, 70, 48), 6)
    _beads(p, [(256, 478)], 12, WOOD)
    return p.done()


def straw_hat():
    p = Pad()
    _hat(p, (216, 178, 104), (44, 30, 28), True)
    return p.done()


def red_cap():
    p = Pad()
    _hook(p, 30)
    red = (194, 30, 36)
    p.poly([(120, 290), (128, 200), (170, 130), (240, 100), (310, 118), (356, 176), (372, 290)], _tone(red, 0.5))
    p.poly([(126, 286), (136, 202), (176, 138), (240, 108), (304, 126), (346, 180), (360, 286)], red)
    for x0, x1, x2 in ((238, 196, 182), (242, 268, 276)):
        p.line([(240, 110), ((x0 + x1) / 2, 190), (x2, 286)], _tone(red, 0.6), 5)
    p.poly([(140, 196), (176, 138), (212, 116), (180, 180), (166, 286), (128, 286)], _tone(red, 1.25))
    p.oval(240, 106, 13, 8, _tone(red, 0.8))
    p.poly([(126, 284), (362, 284), (440, 316), (470, 356), (440, 372), (340, 346), (220, 330), (124, 318)], _tone(red, 0.4))  # brim
    p.poly([(130, 286), (360, 286), (434, 320), (458, 352), (430, 360), (340, 334), (220, 318), (130, 308)], (34, 62, 140))
    p.poly([(214, 190), (290, 190), (290, 236), (252, 266), (214, 236)], (226, 226, 222))  # a plain crest in the flag's colours
    p.poly([(222, 198), (282, 198), (282, 232), (252, 256), (222, 232)], (34, 62, 140))
    p.line([(224, 220), (280, 220)], (226, 226, 222), 15)
    p.line([(224, 220), (280, 220)], red, 8)
    return p.done()


def motocross_helmet():
    p = Pad()
    c = (174, 172, 166)
    p.poly([(96, 250), (106, 160), (160, 92), (250, 66), (340, 92), (392, 160), (404, 226), (330, 214), (246, 230), (218, 300), (232, 352), (330, 380), (424, 352), (452, 380), (440, 424), (330, 452), (210, 446), (130, 400), (100, 330)], _tone(c, 0.45))
    p.poly([(106, 250), (116, 166), (166, 102), (250, 76), (334, 102), (382, 164), (392, 214), (328, 204), (238, 222), (206, 300), (222, 362), (330, 390), (428, 364), (442, 384), (430, 414), (330, 440), (214, 434), (140, 392), (110, 326)], c)
    p.poly([(240, 224), (328, 206), (396, 220), (420, 300), (422, 352), (330, 378), (230, 352), (212, 300)], (20, 18, 20))  # the open front, no one inside
    p.poly([(250, 240), (330, 222), (380, 234), (330, 252), (262, 268)], (54, 48, 48))
    p.poly([(236, 84), (330, 84), (468, 116), (476, 134), (380, 166), (300, 134)], _tone((170, 44, 36), 0.6))  # peak
    p.poly([(240, 86), (328, 88), (460, 120), (376, 154), (300, 126)], (170, 44, 36))
    p.poly([(112, 230), (190, 130), (216, 146), (150, 250), (128, 330)], (170, 44, 36))  # stripe
    p.poly([(134, 300), (160, 290), (190, 380), (170, 392)], (40, 72, 130))
    for x, y, r in ((186, 200, 25), (160, 340, 18), (280, 414, 16)):  # dents
        p.oval(x, y, r, r * 0.75, _tone(c, 0.55))
        p.line(_arc(x, y, r, r * 0.75, 30, 150), _tone(c, 1.4), 4)
    rnd = random.Random(7)
    for _ in range(26):
        x, y = rnd.choice(((rnd.randint(130, 230), rnd.randint(120, 330)), (rnd.randint(220, 420), rnd.randint(396, 430))))
        p.line([(x, y), (x + rnd.randint(8, 24), y + rnd.randint(-9, 9))], _tone(c, 0.6), 2)
    for x in (270, 306, 342, 378):
        p.line([(x, 398), (x + 3, 424)], (40, 38, 40), 9)
    return p.done()


def rubber_boots():
    p = Pad()
    c = (46, 48, 54)
    for dx, k in ((96, 0.75), (0, 1.0)):
        q = lambda pts: [(x + dx, y - (18 if dx else 0)) for x, y in pts]
        p.poly(q([(126, 78), (232, 78), (228, 300), (250, 348), (322, 380), (344, 420), (338, 452), (120, 452), (116, 400), (130, 300)]), _tone(c, 0.4 * k))
        p.poly(q([(132, 84), (224, 84), (220, 304), (244, 356), (316, 388), (334, 424), (124, 424), (124, 400), (138, 300)]), _tone(c, k))
        p.poly(q([(150, 108), (160, 108), (162, 300), (156, 380), (150, 380), (154, 300)]), _tone(c, 2.3 * k))
        p.line(q([(262, 372), (308, 396)]), _tone(c, 2.9 * k), 9)
        p.line(q([(130, 92), (226, 92)]), _tone(c, 1.8), 13)
        p.poly(q([(118, 428), (338, 428), (342, 454), (242, 454), (236, 442), (190, 442), (184, 456), (116, 456)]), (24, 24, 28))
        mud = (100, 70, 44)
        p.poly(q([(124, 424), (130, 388), (160, 404), (190, 380), (220, 402), (262, 392), (290, 408), (330, 412), (334, 428)]), _tone(mud, k))
        for x, y in ((180, 340), (150, 320), (210, 352), (240, 376)):
            p.oval(*q([(x, y)])[0], 8, 6, _tone(mud, k))
    return p.done()


def canvas_shoes():
    p = Pad()
    _hook(p)
    lace, c = (222, 216, 200), (92, 98, 112)
    for s in (-1, 1):
        _cord(p, [(256, 78), (256 + s * 42, 150), (256 + s * 88, 214)], lace, 6)
        q = lambda pts: [(256 + s * (x), y) for x, y in pts]
        p.poly(q([(56, 206), (124, 206), (142, 300), (164, 400), (150, 470), (92, 482), (48, 460), (40, 380), (50, 290)]), _tone(c, 0.4))
        p.poly(q([(62, 212), (118, 212), (134, 300), (152, 392), (90, 404), (50, 384), (58, 290)]), c if s < 0 else _tone(c, 0.82))
        p.poly(q([(52, 388), (92, 406), (154, 394), (150, 462), (94, 474), (54, 454)]), (206, 198, 178))  # rubber toe cap
        p.line(q([(54, 402), (92, 418), (154, 406)]), (150, 40, 36), 5)
        p.poly(q([(74, 218), (108, 218), (112, 300), (80, 300)]), (30, 28, 32))
        for i in range(5):
            y = 246 + i * 26
            p.line(q([(66, y), (122, y + 12)]), lace, 7)
            p.line(q([(66, y + 12), (122, y)]), lace, 7)
        p.oval(*q([(134, 340)])[0], 11, 8, (128, 100, 70))  # dust
        p.oval(*q([(70, 372)])[0], 14, 7, (128, 100, 70))
    p.oval(256, 100, 13, 11, lace, (120, 112, 100), 3)
    return p.done()


def work_gloves():
    p = Pad()
    _hook(p)
    c = (170, 118, 66)
    for s in (-1, 1):  # a pair, empty, hanging by the cuffs with the fingers down
        _cord(p, [(256, 82), (256 + s * 74, 128)], LEATHER, 7)
        k = 1.0 if s < 0 else 0.84
        q = lambda pts: [(256 + s * x, y) for x, y in pts]
        p.poly(q([(24, 124), (128, 124), (136, 214), (18, 214)]), _tone(c, 0.7 * k))
        for i, (x, l) in enumerate(((36, 96), (62, 122), (90, 126), (116, 104))):
            p.line(q([(x, 310), (x - 3 + i * 2, 310 + l)]), _tone(c, 0.4), 30)
            p.line(q([(x, 310), (x - 3 + i * 2, 310 + l)]), _tone(c, k), 23)
            p.line(q([(x - 5, 316), (x - 7 + i * 2, 300 + l)]), _tone(c, 1.35 * k), 4)
        p.line(q([(22, 262), (4 if s < 0 else 12, 300), (6 if s < 0 else 14, 350)]), _tone(c, 0.4), 32)
        p.line(q([(22, 262), (4 if s < 0 else 12, 300), (6 if s < 0 else 14, 350)]), _tone(c, 0.92 * k), 25)
        p.poly(q([(20, 210), (134, 210), (132, 326), (24, 326)]), _tone(c, k))
        p.line(q([(20, 212), (134, 212)]), _tone(c, 0.45), 8)
        for x in (52, 76, 102):
            p.line(q([(x, 232), (x, 300)]), _tone(c, 0.65), 4)
        p.line(q([(30, 138), (122, 138)]), _tone(c, 1.4), 4)
    return p.done()


def _coil_belt(p, color, w=46):
    pts = [(256 + (92 + i * 1.05) * math.cos(math.radians(i * 6)), 250 + (80 + i * 0.92) * math.sin(math.radians(i * 6))) for i in range(74)]
    p.line(pts, _tone(color, 0.35), w * 0.62 + 7)
    p.line(pts, color, w * 0.62)
    for i in range(0, 72, 2):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        n = math.hypot(x0 - 256, y0 - 250)
        ux, uy = (x0 - 256) / n, (y0 - 250) / n
        for d in (-10, 10):
            p.line([(x0 + ux * d, y0 + uy * d), (x1 + ux * d, y1 + uy * d)], _tone(color, 1.7), 3)
    return pts


def leather_belt():
    p = Pad()
    c = (126, 72, 38)
    pts = _coil_belt(p, c, 66)
    x, y = pts[-1]
    p.box(x - 48, y - 46, x + 48, y + 54, 12, None, BRASS_DARK, 21)
    p.box(x - 45, y - 44, x + 45, y + 50, 11, None, BRASS, 14)
    p.box(x - 42, y - 41, x + 42, y + 47, 10, None, BRASS_LIGHT, 4)
    p.line([(x - 40, y + 3), (x + 36, y + 3)], BRASS_LIGHT, 9)
    for i in (30, 36, 42, 48):
        p.oval(*pts[i], 6, 6, BRASS_LIGHT, BRASS_DARK, 2)
    return p.done()


def rope_coil():
    p = Pad()
    _hook(p)
    c = (206, 178, 120)
    for i, dx in enumerate((-46, 44, -28, 26, -10, 8)):  # hanging loops of cabuya
        left, right = _loop(78, 398 + (i % 3) * 22, 92 - i * 7)
        pts = [(x + dx * (0.2 + 0.8 * (y - 78) / 360), y) for x, y in left + right[1:]]
        p.line(pts, _tone(c, 0.4), 23)
        p.line(pts, _tone(c, 0.85 + 0.05 * i), 16)
        for j in range(0, len(pts) - 1):
            (x0, y0), (x1, y1) = pts[j], pts[j + 1]
            n = math.hypot(x1 - x0, y1 - y0) or 1
            ux, uy = -(y1 - y0) / n * 7, (x1 - x0) / n * 7
            p.line([(x0 + ux, y0 + uy), (x1 - ux, y1 - uy)], _tone(c, 0.5), 3)
    for i in range(6):  # bound at the middle
        p.line([(180, 212 + i * 13), (332, 206 + i * 13)], _tone(c, 1.12 if i % 2 else 0.8), 13)
    p.line([(318, 270), (356, 330), (346, 396)], c, 13)
    for d in (-12, -4, 4, 12):
        p.line([(346, 392), (346 + d, 430)], _tone(c, 1.1), 4)
    return p.done()


def knit_scarf():
    p = Pad()
    _hook(p)
    red, cream, green = (150, 44, 40), (216, 204, 174), (52, 92, 70)
    for s, y1 in ((-1, 396), (1, 440)):
        q = lambda pts: [(256 + s * x, y) for x, y in pts]
        p.poly(q([(0, 80), (40, 92), (112, 190), (120, y1), (22, y1), (16, 200), (0, 130)]), _tone(red, 0.45))
        p.poly(q([(0, 86), (36, 98), (104, 192), (112, y1 - 4), (30, y1 - 4), (24, 200), (0, 136)]), red if s < 0 else _tone(red, 0.85))
        for y, c, w in ((236, cream, 23), (270, green, 23), (y1 - 74, cream, 23), (y1 - 40, green, 23)):
            p.line(q([(38, y), (102, y)]), c, w)
        for y in range(200, y1, 11):  # knit stitches
            for x in range(36, 108, 12):
                p.line(q([(x, y), (x + 5, y + 7), (x + 10, y)]), (74, 24, 26), 2)
        for x in range(34, 114, 10):
            p.line(q([(x, y1 - 4), (x + (x % 3) - 1, y1 + 34)]), cream, 6)
    return p.done()


def bandana():
    p = Pad()
    red, white = (186, 32, 34), (232, 226, 212)
    _hook(p)
    p.poly([(256, 84), (170, 132), (76, 208), (150, 330), (256, 470), (362, 330), (436, 208), (342, 132)], _tone(red, 0.45))
    p.poly([(256, 92), (174, 138), (86, 210), (156, 326), (256, 458), (356, 326), (426, 210), (338, 138)], red)
    for a, b in (((104, 214), (256, 432)), ((408, 214), (256, 432))):  # printed border
        for i in range(9):
            t = i / 8
            p.oval(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 8, 8, white)
        p.line([(a[0] + (22 if a[0] < 256 else -22), a[1] + 6), (b[0], b[1] - 36)], white, 4)
    for x, y in ((256, 230), (196, 226), (316, 226), (226, 292), (286, 292), (256, 350)):  # paisley dots
        p.oval(x, y, 15, 19, None, white, 5)
        p.oval(x, y + 3, 5, 6, white)
    for x0, x1 in ((240, 196), (272, 316)):
        _soft(p, _tone(red, 0.5), 5, lambda d, x0=x0, x1=x1: d.line([x0 * K, 130 * K, x1 * K, 206 * K], fill=170, width=9 * K))
    p.oval(256, 112, 30, 25, _tone(red, 0.75), _tone(red, 0.4), 5)
    return p.done()


def embroidered_cloth():
    p = Pad()
    linen, red = (226, 218, 198), (178, 36, 44)
    p.poly([(256, 40), (468, 256), (256, 472), (44, 256)], _tone(linen, 0.5))
    p.poly([(256, 52), (456, 256), (256, 460), (56, 256)], linen)
    for (ax, ay), (bx, by) in zip(((256, 52), (456, 256), (256, 460), (56, 256)), ((456, 256), (256, 460), (56, 256), (256, 52))):
        for i in range(13):  # lace edge and red running stitch
            t = i / 13
            x, y = ax + (bx - ax) * t, ay + (by - ay) * t
            p.oval(x, y, 11, 11, linen, _tone(linen, 0.65), 3)
            u, v = 256 + (x - 256) * 0.84, 256 + (y - 256) * 0.84
            p.oval(u, v, 4, 4, red)

    def rose(x, y, r):
        for a in range(0, 360, 60):
            p.oval(x + r * 0.62 * math.cos(math.radians(a)), y + r * 0.62 * math.sin(math.radians(a)), r * 0.5, r * 0.5, red, _tone(red, 0.6), 3)
        p.oval(x, y, r * 0.36, r * 0.36, (226, 176, 70))

    for x, y, a in ((256, 340, 40), (256, 340, 140), (256, 172, -40), (256, 172, -140), (340, 256, -50), (340, 256, 50), (172, 256, 130), (172, 256, 230)):
        _leaf(p, x, y, a, 48)
    rose(256, 256, 50)
    for x, y in ((256, 348), (256, 164), (348, 256), (164, 256)):
        rose(x, y, 27)
    p.line([(256, 60), (256, 120)], _tone(linen, 0.8), 5)
    p.line([(64, 256), (126, 256)], _tone(linen, 0.8), 5)
    return p.done(-8)


def black_tie():
    p = Pad()
    c = (46, 46, 56)
    _hook(p)
    p.line([(236, 134), (214, 104), (256, 78), (298, 104), (276, 134)], _tone(c, 0.7), 25)
    p.line([(236, 134), (214, 104), (256, 78), (298, 104), (276, 134)], _tone(c, 1.2), 17)
    p.poly([(272, 178), (318, 380), (298, 414), (266, 392), (258, 186)], _tone(c, 0.55))  # the narrow end behind
    p.poly([(234, 174), (276, 174), (304, 410), (256, 486), (206, 410)], _tone(c, 0.4))
    p.poly([(238, 178), (270, 178), (296, 408), (252, 474), (212, 408)], c)
    p.poly([(238, 178), (250, 178), (238, 420), (214, 408)], _tone(c, 2.0))
    p.poly([(218, 126), (294, 126), (278, 184), (234, 184)], _tone(c, 0.4))
    p.poly([(224, 130), (288, 130), (274, 180), (238, 180)], _tone(c, 1.5))
    for y in range(220, 430, 34):
        p.line([(226, y + 18), (290, y)], (84, 84, 98), 4)
    return p.done()


def patch_quilt():
    p = Pad()
    _hanger(p, y=60, half=150)
    colors = [(158, 48, 42), (52, 84, 136), (206, 164, 74), (70, 110, 72), (136, 84, 130), (196, 112, 56), (214, 198, 164), (66, 118, 126)]
    x0, y0, w, h = 96, 112, 160, 88
    p.box(x0 - 7, y0 - 8, x0 + 2 * w + 7, y0 + 4 * h + 12, 9, (60, 44, 36))
    for i, c in enumerate(colors):  # eight patches, one for each
        x, y = x0 + (i % 2) * w, y0 + (i // 2) * h
        p.box(x + 2, y + 2, x + w - 2, y + h - 2, 3, c)
        if i % 3 == 0:
            for k in range(4):
                p.line([(x + 14, y + 16 + k * 18), (x + w - 14, y + 16 + k * 18)], _tone(c, 1.35), 5)
        elif i % 3 == 1:
            for k in range(12):
                p.oval(x + 22 + (k % 4) * 38, y + 20 + (k // 4) * 24, 6, 6, _tone(c, 1.6))
        else:
            for k in range(6):
                p.line([(x + 18 + k * 25, y + 8), (x + 18 + k * 25, y + h - 8)], _tone(c, 0.7), 5)
        for k in range(8):  # hand stitches
            p.line([(x + 10 + k * 19, y - 6), (x + 14 + k * 19, y + 7)], (232, 224, 204), 3)
            if k < 5:
                p.line([(x - 6, y + 12 + k * 17), (x + 7, y + 15 + k * 17)], (232, 224, 204), 3)
    for x in (146, 256, 366):
        p.line([(x, 118), (x + 6, 460)], (40, 30, 26), 3)
    return p.done()


def bullfight_cloth():
    p = Pad()
    red = (184, 30, 34)
    p.line([(70, 96), (442, 70)], WOOD_DARK, 25)
    p.line([(70, 96), (442, 70)], WOOD, 17)
    p.line([(80, 90), (432, 66)], WOOD_LIGHT, 4)
    p.poly([(110, 88), (404, 70), (424, 240), (452, 420), (398, 446), (372, 420), (330, 474), (286, 440), (230, 484), (190, 440), (140, 462), (88, 420), (104, 240)], _tone(red, 0.45))
    p.poly([(116, 94), (398, 76), (414, 240), (438, 412), (396, 432), (370, 406), (328, 460), (286, 426), (230, 470), (190, 426), (142, 448), (100, 414), (112, 240)], red)
    for x0, x1 in ((150, 138), (204, 196), (262, 262), (318, 330), (366, 388)):
        p.line([(x0, 104), ((x0 + x1) / 2 + 8, 260), (x1, 410)], _tone(red, 0.6), 13)
        p.line([(x0 + 15, 108), ((x0 + x1) / 2 + 23, 260), (x1 + 15, 400)], _tone(red, 1.3), 6)
    for x, y, w, h, c in ((150, 250, 62, 56, (132, 82, 50)), (300, 176, 56, 52, (116, 40, 60)), (320, 330, 50, 46, (150, 110, 70))):
        p.box(x, y, x + w, y + h, 4, c, _tone(c, 0.5), 4)
        for k in range(4):
            for yy in (y, y + h):
                p.line([(x + 9 + k * (w - 18) / 3, yy - 7), (x + 9 + k * (w - 18) / 3, yy + 7)], (226, 214, 190), 3)
    p.poly([(236, 330), (262, 310), (258, 372)], INK)  # a horn's tear
    return p.done()


# --- Tools and small things ---

def spectacles():
    p = Pad()
    for s in (-1, 1):  # the arms fold back behind
        _cord(p, [(256 + s * 176, 246), (256 + s * 196, 196), (256 + s * 150, 130), (256 + s * 60, 116)], GOLD_DARK, 8)
        p.oval(256 + s * 96, 278, 84, 82, (54, 66, 76))
        p.poly([(256 + s * 96 - 50, 316), (256 + s * 96 + 14, 214), (256 + s * 96 + 40, 226), (256 + s * 96 - 26, 330)], (118, 140, 152))
        p.oval(256 + s * 96, 278, 88, 86, None, GOLD_DARK, 15)
        p.oval(256 + s * 96, 278, 86, 84, None, GOLD, 8)
        p.line(_arc(256 + s * 96, 278, 84, 82, 200, 280), GOLD_LIGHT, 5)
        p.oval(256 + s * 182, 252, 10, 12, GOLD, GOLD_DARK, 3)
    _cord(p, [(192, 262), (226, 236), (256, 228), (286, 236), (320, 262)], GOLD, 9)  # the bridge
    return p.done(-6)


def metal_whistle():
    p = Pad()
    _hook(p)
    c = (170, 174, 180)
    _necklace(p, (60, 60, 66), 226, 84, 8)
    p.oval(256, 236, 16, 16, None, IRON_LIGHT, 7)
    p.oval(212, 356, 88, 88, _tone(c, 0.4))
    p.poly([(196, 262), (430, 262), (434, 326), (290, 340)], _tone(c, 0.4))
    p.oval(212, 354, 80, 80, c)
    p.poly([(200, 270), (424, 270), (426, 316), (282, 330)], c)
    p.line([(216, 280), (416, 280)], (238, 242, 246), 9)
    p.poly([(262, 266), (312, 266), (300, 304), (270, 304)], (18, 16, 18))  # the slot
    p.oval(212, 354, 54, 54, _tone(c, 0.72), _tone(c, 1.3), 5)
    p.oval(200, 340, 24, 24, (150, 104, 60), (70, 46, 30), 4)  # the pea
    p.line([(396, 268), (398, 318)], _tone(c, 0.5), 6)
    return p.done()


def gold_ring():
    p = Pad()
    p.oval(256, 312, 142, 134, GOLD_DARK)
    p.oval(256, 310, 136, 128, GOLD)
    p.oval(256, 312, 104, 98, (16, 13, 14), GOLD_DARK, 7)
    p.line(_arc(256, 310, 122, 114, 150, 250), GOLD_LIGHT, 10)
    p.line(_arc(256, 310, 122, 114, 20, 60), GOLD_LIGHT, 6)
    p.poly([(206, 190), (306, 190), (290, 214), (222, 214)], GOLD_DARK)
    p.poly([(212, 186), (224, 140), (288, 140), (300, 186), (256, 206)], (120, 14, 22))  # a small garnet
    p.poly([(224, 140), (256, 130), (288, 140), (274, 164), (238, 164)], (206, 52, 58))
    p.poly([(238, 164), (274, 164), (256, 204)], (170, 26, 34))
    p.line([(234, 144), (250, 140)], (255, 200, 200), 5)
    for x in (212, 300):
        p.line([(x, 194), (x + (8 if x < 256 else -8), 158)], GOLD_LIGHT, 8)
    return p.done()


def thermos():
    p = Pad()
    c = (46, 92, 74)
    _smoke(p, 246, 70, 5, 1, (180, 176, 172))
    p.box(196, 58, 316, 148, 13, _tone(IRON_LIGHT, 0.5))
    p.box(202, 62, 306, 142, 11, (176, 176, 172))
    p.line([(218, 72), (218, 134)], (240, 240, 236), 11)
    for y in (92, 110, 128):
        p.line([(204, y), (304, y)], (110, 110, 110), 4)
    p.box(176, 142, 336, 482, 23, _tone(c, 0.45))
    p.box(182, 146, 326, 476, 21, c)
    p.box(182, 172, 326, 196, 2, (176, 176, 172))
    p.box(182, 430, 326, 456, 2, (176, 176, 172))
    p.line([(204, 208), (204, 420)], _tone(c, 1.9), 15)
    p.line([(312, 208), (312, 420)], _tone(c, 0.6), 13)
    for x, y in ((250, 240), (290, 390), (236, 350)):  # dents
        p.oval(x, y, 15, 10, _tone(c, 0.65))
        p.line(_arc(x, y, 15, 10, 20, 160), _tone(c, 1.5), 3)
    p.line([(334, 200), (384, 220), (386, 372), (334, 392)], IRON_DARK, 27)
    p.line([(334, 200), (384, 220), (386, 372), (334, 392)], (150, 150, 148), 17)
    return p.done(7)


def carbide_lamp():
    p = Pad()
    strap = (110, 66, 38)
    pts = _arc(256, 236, 196, 148, 170, 370)
    p.line(pts, _tone(strap, 0.4), 45)
    p.line(pts, strap, 35)
    p.line(_arc(256, 230, 190, 142, 190, 350), _tone(strap, 1.5), 4)
    p.box(196, 350, 316, 478, 15, BRASS_DARK)  # the water and carbide can
    p.box(202, 354, 304, 472, 13, BRASS)
    p.line([(220, 366), (220, 460)], BRASS_LIGHT, 9)
    for y in (386, 440):
        p.line([(202, y), (306, y)], BRASS_DARK, 6)
    p.oval(256, 256, 128, 128, BRASS_DARK)
    p.oval(256, 254, 120, 120, BRASS)
    p.oval(256, 256, 98, 98, (92, 70, 40))  # a deep polished bowl
    _soft(p, (226, 190, 110), 20, lambda d: d.ellipse([186 * K, 186 * K, 326 * K, 326 * K], fill=220))
    p.line(_arc(256, 254, 109, 109, 190, 290), BRASS_LIGHT, 9)
    p.oval(256, 312, 15, 12, IRON, IRON_DARK, 4)
    _glow(p, [(256, 250), (256, 280)], (255, 180, 60), 60, 14, 220)
    p.poly([(238, 304), (226, 276), (240, 246), (252, 196), (268, 240), (286, 276), (274, 304)], (246, 146, 36))
    p.poly([(246, 304), (240, 282), (254, 244), (270, 282), (264, 304)], (255, 240, 170))
    return p.done()


def _cherries(p, spots, seed=5):
    rnd = random.Random(seed)
    for x, y in spots:
        c = rnd.choice([CHERRY, (150, 22, 28), (200, 48, 40), (206, 96, 40)])
        p.oval(x, y, 19, 18, _tone(c, 0.4))
        p.oval(x, y - 1, 16, 15, c)
        p.oval(x - 5, y - 6, 5, 4, (250, 190, 180))


def coffee_basket():
    p = Pad()
    c = (176, 126, 72)
    _cord(p, [(98, 250), (60, 350), (110, 440)], (150, 60, 46), 19)  # the waist strap
    _cord(p, [(414, 250), (452, 350), (402, 440)], (150, 60, 46), 19)
    p.poly([(92, 208), (420, 208), (382, 440), (340, 470), (172, 470), (130, 440)], _tone(c, 0.4))
    for r in range(9):  # basket weave
        y = 226 + r * 27
        half = 158 - r * 5
        for i in range(-6, 6):
            x0, x1 = 256 + half * i / 6, 256 + half * (i + 1) / 6
            lit = (1.2 if (i + r) % 2 else 0.8) * (1.0 - 0.05 * max(0, i))
            p.box(x0 + 1, y, x1 - 1, y + 23, 7, _tone(c, lit))
    p.oval(256, 208, 172, 50, _tone(c, 0.45))
    rnd = random.Random(12)
    spots = sorted(((256 + 150 * rnd.uniform(-1, 1), 190 + 34 * rnd.uniform(-1, 1)) for _ in range(120)), key=lambda q: q[1])
    _cherries(p, [q for q in spots if ((q[0] - 256) / 152) ** 2 + ((q[1] - 196) / 44) ** 2 < 1] + [(200, 156), (250, 146), (300, 154), (226, 168), (276, 168)])
    for x, y, a in ((180, 168, 200), (330, 166, -20)):
        _leaf(p, x, y, a, 62)
    p.line(_arc(256, 208, 170, 48, 0, 180), _tone(c, 1.3), 17)
    for i in range(0, 180, 12):
        a = math.radians(i)
        p.line([(256 + 170 * math.cos(a), 200 + 48 * math.sin(a)), (256 + 170 * math.cos(a) + 8, 218 + 48 * math.sin(a))], _tone(c, 0.55), 5)
    return p.done()


def measuring_box():
    p = Pad()
    c = (164, 112, 64)
    p.poly([(96, 218), (256, 160), (416, 218), (256, 292)], (40, 26, 20))
    _cherries(p, [(256 + (i - j) * 21, 192 + (i + j) * 8.6 - (6 if (i + j) % 2 else 0)) for i in range(7) for j in range(7)])
    p.poly([(96, 218), (256, 292), (256, 466), (104, 382)], c)
    p.poly([(416, 218), (256, 292), (256, 466), (408, 382)], _tone(c, 0.66))
    for t in (0.33, 0.66):
        p.line([(97, 218 + 164 * t), (256, 292 + 174 * t)], _tone(c, 0.65), 5)
        p.line([(415, 218 + 164 * t), (256, 292 + 174 * t)], _tone(c, 0.45), 5)
    p.line([(96, 218), (256, 292), (416, 218)], _tone(c, 1.4), 13)
    p.line([(96, 218), (256, 160), (416, 218)], _tone(c, 0.9), 10)
    for x, ya, yb in ((256, 296, 464), (102, 226, 380), (410, 226, 380)):  # iron corners
        p.line([(x, ya), (x, yb)], IRON_DARK, 23)
        p.line([(x, ya), (x, yb)], IRON, 15)
        for t in (0.15, 0.5, 0.85):
            p.oval(x, ya + (yb - ya) * t, 5, 5, IRON_LIGHT)
    return p.done()


def rusty_spur():
    p = Pad()
    c = (128, 78, 52)
    pts = _arc(290, 214, 138, 108, 60, 300)
    p.line(pts, _tone(c, 0.4), 35)
    p.line(pts, c, 25)
    p.line(_arc(290, 208, 138, 108, 180, 290), (206, 146, 104), 6)
    for x, y in (pts[0], pts[-1]):
        p.oval(x, y, 23, 23, IRON, IRON_DARK, 6)
    strap = (92, 54, 36)
    a, b = pts[0], pts[-1]
    p.line([a, (420, 330), (440, 420)], _tone(strap, 0.45), 35)  # broken strap
    p.line([a, (420, 330), (440, 420)], strap, 27)
    p.line([b, (430, 96), (456, 150)], _tone(strap, 0.45), 35)
    p.line([b, (430, 96), (456, 150)], strap, 27)
    for x, y in ((440, 420), (456, 150)):
        for d in (-10, 0, 10):
            p.line([(x + d, y), (x + d * 1.3, y + 22)], strap, 5)
    p.line([(156, 230), (124, 320)], _tone(c, 0.4), 33)
    p.line([(156, 230), (124, 320)], c, 23)
    star = []
    for i in range(24):  # long cruel spikes
        t, r = math.pi * i / 12, 104 if i % 2 == 0 else 34
        star.append((120 + r * math.cos(t), 380 + r * math.sin(t)))
    p.poly([(120 + (x - 120) * 1.06, 380 + (y - 380) * 1.06) for x, y in star], INK)
    p.poly(star, _tone(c, 1.15))
    p.oval(120, 380, 24, 24, IRON, IRON_DARK, 6)
    _drop(p, 60, 470, 1.2, (134, 16, 18))
    return p.done()


def feather_bell():
    p = Pad()
    _hook(p)
    _cord(p, [(256, 82), (256, 210)], (96, 70, 48), 8)
    for a, l, c in ((128, 170, (54, 50, 58)), (112, 200, (84, 74, 76)), (68, 200, (54, 50, 58)), (52, 170, (92, 76, 66))):  # dark feathers behind
        r = math.radians(a)
        ex, ey = 256 + math.cos(r) * l, 196 + math.sin(r) * l
        nx, ny = -math.sin(r) * 23, math.cos(r) * 23
        mx, my = 256 + math.cos(r) * l * 0.6, 196 + math.sin(r) * l * 0.6
        p.poly([(256, 196), (mx + nx, my + ny), (ex, ey), (mx - nx, my - ny)], c)
        p.line([(256, 196), (ex, ey)], (170, 160, 150), 4)
    for a in (170, 10, 190, -10):
        _leaf(p, 256, 200, a, 116, (150, 96, 48), 0.24)
    c = (164, 128, 62)
    p.oval(256, 312, 92, 92, _tone(c, 0.35))
    p.oval(254, 308, 85, 85, c)
    p.oval(222, 270, 25, 19, (244, 218, 150))
    p.line([(170, 310), (340, 310)], _tone(c, 0.45), 13)
    p.line([(172, 302), (338, 302)], _tone(c, 1.45), 4)
    p.line([(256, 330), (256, 386)], INK, 13)  # the slit of a jingle bell
    p.oval(256, 330, 13, 13, INK)
    p.oval(256, 384, 12, 12, INK)
    p.oval(256, 210, 23, 21, None, c, 9)
    for x, y in ((300, 260), (200, 350), (312, 350)):
        p.oval(x, y, 15, 10, (84, 104, 76))
    return p.done()


def devil_coin():
    p = Pad()
    c = (164, 166, 170)
    _glow(p, _arc(256, 256, 176, 176, 0, 360), (226, 30, 20), 40, 20, 190)
    p.oval(256, 256, 174, 174, _tone(c, 0.4))
    p.oval(254, 253, 168, 168, c)
    for i in range(60):
        a = math.pi * i / 30
        p.line([(256 + 158 * math.cos(a), 255 + 158 * math.sin(a)), (256 + 168 * math.cos(a), 255 + 168 * math.sin(a))], _tone(c, 0.55), 4)
    p.oval(256, 255, 146, 146, _tone(c, 0.8), _tone(c, 1.3), 5)
    for s in (-1, 1):  # laurel
        pts = _arc(256, 262, 108, 108, 90, 90 + s * 130, 12)
        p.line(pts, _tone(c, 0.5), 7)
        for i, (x, y) in enumerate(pts[1:]):
            _leaf(p, x, y, (90 + s * (i + 1) * 10.8) + s * 50, 34, _tone(c, 1.25), 0.3)
            _leaf(p, x, y, (90 + s * (i + 1) * 10.8) + s * 130, 34, _tone(c, 1.1), 0.3)
    star = [(256 + (66 if i % 2 == 0 else 27) * math.sin(math.pi * i / 5), 250 - (66 if i % 2 == 0 else 27) * math.cos(math.pi * i / 5)) for i in range(10)]
    p.poly([(x + 4, y + 5) for x, y in star], _tone(c, 0.4))
    p.poly(star, _tone(c, 1.35))
    p.line(_arc(254, 253, 162, 162, 200, 260), (244, 244, 246), 7)
    for a in (20, 80, 140, 310):
        x, y = 256 + 172 * math.cos(math.radians(a)), 256 + 172 * math.sin(math.radians(a))
        p.oval(x, y, 9, 9, (240, 70, 40))
    return p.done(-10)


def goblin_spoon():
    p = Pad()
    c = (160, 108, 62)
    path = [(256, 190), (270, 232), (246, 276), (258, 316)]
    p.line(path, _tone(c, 0.4), 39)
    p.line(path, c, 29)
    p.oval(256, 108, 70, 92, _tone(c, 0.4))
    p.oval(254, 106, 64, 85, c)
    p.oval(256, 112, 47, 66, _tone(c, 0.5))
    p.line(_arc(254, 106, 58, 78, 170, 270), _tone(c, 1.5), 6)
    p.poly([(212, 380), (118, 330), (194, 440)], _tone(c, 0.95))  # the carved head, with long pointed ears
    p.poly([(300, 380), (394, 330), (318, 440)], _tone(c, 0.8))
    p.oval(256, 408, 78, 80, _tone(c, 0.45))
    p.oval(254, 405, 72, 74, _tone(c, 1.1))
    p.poly([(196, 366), (258, 296), (314, 366), (256, 350)], (112, 44, 34))  # pointed cap
    for x in (226, 284):
        p.oval(x, 394, 17, 14, (236, 220, 170), WOOD_DARK, 4)
        p.oval(x + 2, 396, 6, 7, INK)
    p.poly([(250, 398), (278, 432), (240, 432)], _tone(c, 0.72))
    p.line(_arc(255, 440, 40, 21, 5, 175), INK, 9)
    return p.done(-22)


def black_lantern():
    p = Pad()
    _hook(p)
    c = (62, 62, 70)
    p.d.arc([176 * K, 66 * K, 336 * K, 260 * K], 180, 360, fill=IRON, width=9 * K)
    p.poly([(196, 176), (226, 130), (286, 130), (316, 176)], c)
    p.box(238, 112, 274, 134, 5, _tone(c, 1.4))
    p.box(180, 174, 332, 196, 5, _tone(c, 1.5), INK, 4)
    p.poly([(194, 196), (318, 196), (334, 396), (178, 396)], (14, 11, 20))  # black glass
    _glow(p, [(256, 350), (256, 290)], (92, 60, 150), 70, 18, 190)
    p.poly([(232, 372), (222, 336), (244, 300), (252, 254), (268, 304), (290, 336), (280, 372)], (28, 20, 44))
    p.poly([(244, 370), (240, 344), (256, 312), (270, 344), (268, 370)], (150, 110, 214))
    p.line([(206, 210), (196, 384)], (140, 140, 160), 7)
    for x0, x1 in ((194, 178), (318, 334), (236, 230), (276, 282)):
        p.line([(x0, 196), (x1, 396)], _tone(c, 1.2), 9)
    p.line([(186, 296), (326, 296)], _tone(c, 1.2), 7)
    p.poly([(168, 394), (344, 394), (356, 446), (156, 446)], c)
    p.line([(172, 400), (340, 400)], _tone(c, 2.0), 7)
    p.box(146, 440, 366, 466, 7, _tone(c, 0.8), INK, 4)
    _smoke(p, 146, 330, 13, 1, (34, 26, 46))
    _smoke(p, 368, 340, 13, -1, (34, 26, 46))
    return p.done()


def flashlight():
    p = Pad()
    c = (124, 128, 126)
    _glow(p, [(256, 40), (256, 41)], (255, 224, 140), 170, 30, 190)
    p.poly([(178, 62), (334, 62), (318, 150), (290, 186), (222, 186), (194, 150)], _tone(c, 0.4))
    p.poly([(184, 66), (328, 66), (310, 148), (284, 180), (226, 180), (200, 148)], c)
    p.line([(204, 80), (218, 150)], _tone(c, 1.7), 10)
    p.oval(256, 62, 78, 24, IRON_DARK)
    p.oval(256, 62, 68, 18, (255, 240, 190))
    p.box(218, 182, 294, 470, 12, _tone(c, 0.4))
    p.box(222, 184, 286, 464, 10, c)
    p.line([(236, 196), (236, 450)], _tone(c, 1.7), 9)
    for y in list(range(300, 440, 13)):  # grip rings
        p.line([(222, y), (288, y)], _tone(c, 0.55), 5)
    p.box(240, 214, 272, 268, 7, (30, 30, 32), IRON_DARK, 3)
    p.box(246, 220, 266, 240, 4, (180, 40, 34))
    p.box(212, 456, 300, 482, 7, _tone(c, 0.8), IRON_DARK, 4)
    for x, y in ((276, 390), (232, 290), (300, 110)):
        p.oval(x, y, 12, 8, _tone(c, 0.55))
    return p.done(-128)


# --- Paper ---

def holy_card():
    p = Pad()
    p.box(126, 46, 392, 474, 12, _tone(PAPER, 0.45))
    p.box(120, 40, 384, 466, 12, (222, 206, 168))
    for i in range(12):  # scalloped border
        for x in (130, 374):
            p.oval(x, 58 + i * 35.5, 7, 7, GOLD)
    for i in range(7):
        for y in (52, 454):
            p.oval(148 + i * 34.5, y, 7, 7, GOLD)
    p.box(150, 74, 354, 400, 90, (108, 148, 170), GOLD_DARK, 6)
    p.poly([(153, 288), (351, 270), (351, 344), (340, 376), (310, 396), (194, 396), (164, 376), (153, 344)], (118, 132, 62))
    p.oval(252, 150, 35, 35, (252, 224, 130))
    for i in range(14):
        a = math.pi * i / 7
        p.line([(252 + 44 * math.cos(a), 150 + 44 * math.sin(a)), (252 + 64 * math.cos(a), 150 + 64 * math.sin(a))], (252, 224, 130), 5)
    for dx, c in ((0, (226, 214, 190)), (74, (150, 92, 54))):  # the two oxen
        x = 180 + dx
        p.box(x, 262, x + 62, 300, 13, _tone(c, 0.6))
        p.box(x, 260, x + 60, 294, 13, c)
        p.oval(x - 5, 264, 17, 15, c)
        p.line([(x - 12, 252), (x - 24, 236)], BONE, 5)
        p.line([(x + 2, 250), (x + 8, 234)], BONE, 5)
        for lx in (8, 22, 42, 54):
            p.line([(x + lx, 292), (x + lx, 322)], _tone(c, 0.75), 7)
    p.line([(312, 282), (344, 330)], WOOD_DARK, 7)  # the plow
    p.poly([(326, 324), (346, 324), (334, 344)], IRON)
    for y in (344, 360, 376):
        p.line([(176, y), (330, y - 6)], (96, 74, 42), 5)
    for y in (418, 434):
        p.line([(176, y), (330, y)], (150, 124, 86), 4)
    p.poly([(384, 40), (384, 78), (350, 40)], (30, 24, 22))
    p.poly([(384, 78), (350, 40), (356, 72)], (190, 170, 128))
    return p.done(-7)


def _scroll(p, paper, ribbon, seal=False):
    p.box(70, 196, 442, 326, 44, _tone(paper, 0.45))
    p.box(76, 200, 436, 316, 40, paper)
    p.line([(110, 218), (400, 218)], _tone(paper, 1.22), 13)
    p.line([(110, 300), (400, 300)], _tone(paper, 0.7), 11)
    for x in (100, 412):  # rolled ends
        p.oval(x, 260, 25, 58, _tone(paper, 0.8), _tone(paper, 0.5), 4)
        p.oval(x, 260, 14, 38, None, _tone(paper, 0.5), 4)
        p.oval(x, 260, 6, 18, _tone(paper, 0.35))
    p.line([(256, 200), (256, 316)], _tone(ribbon, 0.6), 41)
    p.line([(256, 200), (256, 316)], ribbon, 33)
    p.line([(248, 204), (248, 312)], _tone(ribbon, 1.6), 5)
    for s in (-1, 1):
        tail = [(256, 290), (256 + s * 44, 366), (256 + s * 34, 440)]
        p.line(tail, _tone(ribbon, 0.5), 31)
        p.line(tail, ribbon, 23)
    if seal:
        for i in range(10):
            a = math.pi * i / 5
            p.oval(256 + 40 * math.cos(a), 260 + 40 * math.sin(a), 16, 16, (120, 14, 18))
        p.oval(256, 260, 46, 46, (164, 24, 28))
        p.oval(256, 260, 31, 31, (130, 16, 20), (214, 70, 64), 4)
        p.line([(244, 246), (268, 274)], (222, 90, 80), 6)
        p.line([(268, 246), (244, 274)], (222, 90, 80), 6)
    else:
        for s in (-1, 1):
            loop = [(256, 262), (256 + s * 52, 216), (256 + s * 84, 244), (256 + s * 58, 282), (256, 264)]
            p.line(loop, _tone(ribbon, 0.5), 23)
            p.line(loop, _tone(ribbon, 1.15), 15)
        p.oval(256, 262, 20, 18, ribbon, _tone(ribbon, 0.5), 5)


def sealed_contract():
    p = Pad()
    _scroll(p, (188, 158, 106), (40, 36, 44), True)
    for x, y in ((150, 250), (360, 262), (180, 290), (330, 232)):
        p.oval(x, y, 13, 8, (150, 118, 74))
    return p.done(-24)


def diploma_scroll():
    p = Pad()
    _scroll(p, (228, 216, 186), (178, 32, 36))
    return p.done(24)


def _book(p, cover, spine, pages=(214, 200, 164)):
    p.poly([(104, 92), (356, 60), (412, 404), (160, 448)], _tone(cover, 0.35))
    p.poly([(360, 74), (396, 96), (438, 400), (404, 400)], pages)
    p.poly([(156, 440), (404, 398), (438, 402), (190, 456)], _tone(pages, 0.8))
    for i in range(4):
        p.line([(368 + i * 8, 84 + i * 5), (410 + i * 8, 396)], _tone(pages, 0.6), 2)
    p.poly([(100, 86), (350, 54), (404, 396), (154, 438)], cover)
    p.poly([(100, 86), (138, 81), (192, 432), (154, 438)], spine)
    p.line([(140, 82), (194, 430)], _tone(cover, 0.5), 5)
    p.line([(150, 88), (342, 64)], _tone(cover, 1.5), 4)


def twine_notebook():
    p = Pad()
    c = (92, 74, 58)
    _book(p, c, (60, 46, 38))
    p.poly([(178, 144), (328, 125), (340, 200), (190, 220)], (216, 200, 160))
    for i in range(4):  # tally marks
        p.line([(204 + i * 17, 152 - i * 2), (210 + i * 17, 200 - i * 2)], INK, 6)
        p.line([(290 + i * 11, 142 - i), (296 + i * 11, 186 - i)], INK, 5) if i < 3 else None
    p.line([(196, 196), (274, 146)], INK, 6)
    twine = (206, 172, 112)
    for a, b in (((130, 280), (384, 246)), ((240, 68), (296, 416))):
        p.line([a, b], _tone(twine, 0.4), 14)
        p.line([a, b], twine, 9)
    for s in (-1, 1):
        _cord(p, [(268, 262), (268 + s * 44, 226), (268 + s * 62, 256), (268 + s * 34, 282), (268, 264)], twine, 7)
        _cord(p, [(268, 264), (268 + s * 26, 316), (268 + s * 46, 350)], twine, 7)
    return p.done()


def logbook():
    p = Pad()
    c = (44, 62, 58)
    _book(p, c, (170, 34, 36))
    p.poly([(194, 128), (326, 111), (338, 186), (206, 204)], (222, 208, 170))
    for i in range(3):
        p.line([(212, 144 + i * 18), (320 + i * 2, 130 + i * 18)], (90, 78, 62), 4)
    _cord(p, [(356, 72), (418, 120), (446, 200), (420, 262)], (206, 196, 170), 5)  # the pen on its string
    p.line([(424, 262), (330, 330), (250, 384)], INK, 23)
    p.line([(424, 262), (330, 330), (262, 376)], (34, 58, 130), 15)
    p.line([(404, 268), (320, 330)], (130, 160, 230), 4)
    p.poly([(270, 384), (258, 364), (232, 396)], BRASS_LIGHT)
    return p.done()


def recipe_book():
    p = Pad()
    c = (134, 62, 46)
    for x, y, a, l in ((370, 120, -40, 90), (394, 190, -12, 84), (404, 270, 10, 88), (300, 70, -80, 70), (408, 340, 24, 70)):  # herbs pressed between the pages
        _leaf(p, x, y, a, l, (104, 128, 70), 0.3)
        _leaf(p, x, y + 10, a + 26, l * 0.7, (134, 140, 78), 0.3)
    _book(p, c, (90, 38, 32))
    p.oval(270, 236, 82, 82, (222, 208, 170), _tone(c, 0.5), 5)
    p.line([(270, 300), (270, 180)], (70, 104, 54), 7)
    for y, l in ((282, 40), (256, 44), (228, 40), (202, 32)):
        _leaf(p, 270, y, -28, l, (82, 122, 62))
        _leaf(p, 270, y, 208, l, (82, 122, 62))
    _leaf(p, 270, 190, -90, 32, (82, 122, 62))
    return p.done()


def pay_envelope():
    p = Pad()
    c = (176, 132, 82)
    p.poly([(84, 146), (424, 146), (440, 390), (72, 390)], _tone(c, 0.4))
    p.poly([(90, 150), (418, 150), (432, 382), (80, 382)], c)
    p.poly([(80, 382), (200, 270), (312, 270), (432, 382)], _tone(c, 1.12))
    p.line([(80, 382), (200, 270)], _tone(c, 0.6), 5)
    p.line([(432, 382), (312, 270)], _tone(c, 0.6), 5)
    p.poly([(90, 150), (418, 150), (276, 292), (234, 292)], _tone(c, 0.9))
    p.line([(90, 150), (236, 292), (274, 292), (418, 150)], _tone(c, 0.5), 7)
    for x, y in ((150, 342), (188, 354), (340, 346), (366, 330)):  # coins pushing through the paper
        p.oval(x, y, 23, 21, None, _tone(c, 0.72), 5)
        p.line(_arc(x, y, 21, 19, 190, 290), _tone(c, 1.35), 4)
    for i in range(9):
        a = math.pi * i / 4.5
        p.oval(255 + 27 * math.cos(a), 284 + 27 * math.sin(a), 13, 13, (128, 18, 20))
    p.oval(255, 284, 33, 33, (168, 28, 30), (90, 12, 14), 4)
    p.oval(247, 276, 10, 8, (230, 110, 100))
    p.line([(100, 160), (150, 160)], _tone(c, 1.4), 4)
    return p.done(-9)


def medical_folder():
    p = Pad()
    c = (206, 172, 112)
    p.poly([(98, 96), (212, 86), (228, 112), (404, 98), (428, 420), (118, 446)], _tone(c, 0.4))
    p.poly([(120, 116), (396, 92), (416, 400), (140, 424)], (230, 226, 212))  # the papers inside
    p.poly([(102, 100), (208, 91), (222, 118), (382, 106), (404, 414), (124, 438)], c)
    p.line([(110, 270), (396, 250)], _tone(c, 0.65), 7)  # the folds
    p.line([(240, 118), (262, 426)], _tone(c, 0.65), 7)
    p.line([(110, 278), (396, 258)], _tone(c, 1.2), 4)
    p.oval(318, 340, 53, 49, None, (134, 86, 46), 9)  # coffee ring
    p.oval(352, 392, 6, 5, (134, 86, 46))
    p.poly([(140, 146), (222, 139), (226, 204), (144, 211)], (236, 230, 214))
    for i in range(3):
        p.line([(152, 160 + i * 15), (214 - i * 9, 155 + i * 15)], (90, 86, 80), 4)
    p.oval(312, 182, 46, 34, None, (48, 84, 140), 7)  # a blue office stamp (never a red cross: the emblem is protected)
    p.line([(284, 174), (340, 170)], (48, 84, 140), 6)
    p.line([(284, 192), (340, 188)], (48, 84, 140), 6)
    p.line(_arc(168, 100, 13, 32, 180, 360), IRON_LIGHT, 6)
    p.line([(155, 100), (155, 140)], IRON_LIGHT, 6)
    p.line([(181, 100), (181, 128)], IRON_LIGHT, 6)
    return p.done(-6)


# --- Glass, metal and odds ---

def _bottle(p, glass, full=None):
    p.box(222, 60, 290, 200, 11, _tone(glass, 0.6))
    p.poly([(222, 176), (290, 176), (346, 246), (352, 286), (352, 452), (336, 474), (176, 474), (160, 452), (160, 286), (166, 246)], _tone(glass, 0.6))
    inner = [(230, 186), (282, 186), (334, 250), (340, 288), (340, 446), (328, 462), (184, 462), (172, 446), (172, 288), (178, 250)]
    p.poly(inner, glass)
    if full:
        p.poly([(174, 262), (338, 262), (340, 288), (340, 446), (328, 462), (184, 462), (172, 446), (172, 288)], full)


def anger_bottle():
    p = Pad()
    red = (164, 18, 22)
    _glow(p, [(256, 330), (256, 400)], (190, 24, 20), 190, 26, 150)
    _bottle(p, (58, 40, 44), red)
    rnd = random.Random(9)
    for _ in range(34):  # it boils on its own
        x, y, r = rnd.randint(188, 324), rnd.randint(256, 446), rnd.randint(4, 13)
        p.oval(x, y, r, r, (214, 50, 40), (250, 140, 110), 3)
    for x in (194, 224, 256, 290, 318):
        p.oval(x, 260, 17, 12, (222, 70, 54))
    p.line([(188, 276), (188, 430)], (240, 170, 160), 9)
    wax = (34, 28, 34)
    p.box(210, 40, 302, 122, 15, wax)  # black wax over the cork
    for x, l in ((218, 58), (240, 84), (262, 46), (286, 74)):
        p.line([(x, 112), (x, 112 + l)], wax, 17)
    p.line([(226, 52), (226, 116)], (120, 108, 122), 7)
    return p.done()


def empty_bottle():
    p = Pad()
    _bottle(p, (78, 100, 100))
    p.poly([(186, 270), (326, 270), (326, 450), (186, 450)], (42, 54, 56))  # empty: the dark wall shows through
    p.poly([(236, 192), (276, 192), (318, 256), (194, 256)], (48, 60, 62))
    p.line([(186, 268), (186, 444)], (220, 236, 234), 11)
    p.line([(236, 84), (236, 182)], (220, 236, 234), 8)
    p.line([(326, 280), (326, 440)], (150, 176, 174), 6)
    p.oval(256, 454, 74, 11, (120, 148, 146))
    p.box(216, 96, 296, 114, 7, (120, 148, 146))
    p.box(228, 28, 284, 94, 7, (110, 74, 44))
    p.box(230, 30, 272, 90, 6, (180, 134, 86))
    for x, y in ((240, 48), (260, 62), (246, 78), (266, 42)):
        p.oval(x, y, 4, 3, (110, 74, 44))
    p.line([(200, 236), (238, 192)], (220, 236, 234), 6)
    return p.done()


def rag_doll():
    p = Pad()
    cloth, dress = (186, 164, 128), (88, 104, 128)
    for i in range(-9, 10):  # long black yarn hair
        x = 256 + i * 9
        p.line([(256 + i * 5, 74), (x + i * 2, 150), (x + i * 3, 250 + (i % 3) * 14)], (30, 26, 32) if i % 2 else (64, 58, 68), 10)
    for s in (-1, 1):
        p.line([(256 + s * 40, 228), (256 + s * 108, 300)], _tone(cloth, 0.45), 37)
        p.line([(256 + s * 40, 228), (256 + s * 108, 300)], cloth, 28)
        p.line([(256 + s * 28, 390), (256 + s * 34, 474)], _tone(cloth, 0.45), 37)
        p.line([(256 + s * 28, 390), (256 + s * 34, 474)], cloth, 28)
        p.line([(256 + s * 22, 446), (256 + s * 46, 446)], (120, 92, 62), 5)
    p.poly([(212, 206), (300, 206), (352, 404), (160, 404)], _tone(dress, 0.45))
    p.poly([(216, 210), (296, 210), (342, 396), (170, 396)], dress)
    for x in (206, 238, 274, 306):
        p.line([(256 + (x - 256) * 0.6, 226), (x, 390)], _tone(dress, 0.65), 6)
    p.box(270, 300, 312, 340, 3, (150, 100, 70), (226, 214, 190), 3)
    p.poly([(170, 396), (182, 360), (214, 382), (252, 356), (296, 384), (330, 364), (342, 396)], (96, 74, 50))  # river mud
    p.oval(256, 142, 70, 68, _tone(cloth, 0.45))
    p.oval(255, 140, 64, 62, cloth)
    for x, c in ((230, (28, 26, 32)), (282, (96, 60, 40))):  # button eyes
        p.oval(x, 138, 15, 15, c, (150, 140, 130), 3)
        for dx, dy in ((-4, -4), (4, 4), (4, -4), (-4, 4)):
            p.oval(x + dx, 138 + dy, 2, 2, (214, 206, 190))
    p.line([(234, 174), (278, 174)], (110, 40, 40), 5)  # stitched mouth
    for x in (240, 252, 264, 274):
        p.line([(x, 168), (x, 181)], (110, 40, 40), 4)
    for i in range(-6, 7):
        p.line([(256, 72), (256 + i * 11, 98 + abs(i) * 5)], (34, 30, 36) if i % 2 else (70, 64, 74), 11)
    p.line([(222, 156), (218, 196)], (120, 150, 170), 5)
    return p.done()


def gate_key():
    p = Pad()
    _hook(p)
    _necklace(p, (176, 30, 34), 186, 70, 7)
    c = (64, 64, 74)
    for s in (-1, 0, 1):  # ornate bow
        x, y = (256 + s * 46, 232) if s else (256, 196)
        p.oval(x, y, 35, 35, None, INK, 21)
        p.oval(x, y, 33, 33, None, c, 14)
        p.line(_arc(x, y, 29, 29, 190, 290), (190, 190, 204), 5)
    p.oval(256, 236, 16, 16, (180, 24, 28), INK, 5)
    p.line([(256, 262), (256, 470)], INK, 33)
    p.line([(256, 262), (256, 470)], c, 23)
    p.line([(250, 272), (250, 460)], (190, 190, 204), 5)
    for y in (276, 294):
        p.box(232, y, 280, y + 11, 5, _tone(c, 1.5), INK, 3)
    p.poly([(262, 384), (338, 384), (338, 418), (316, 418), (316, 404), (298, 404), (298, 430), (338, 430), (338, 466), (262, 466)], INK)
    p.poly([(264, 388), (332, 388), (332, 412), (322, 412), (322, 398), (292, 398), (292, 436), (332, 436), (332, 460), (264, 460)], _tone(c, 1.3))
    return p.done()


def glass_marble():
    p = Pad()
    p.oval(256, 264, 170, 170, (20, 34, 30))
    p.oval(256, 262, 164, 164, (74, 116, 98))
    p.oval(256, 262, 146, 146, (40, 78, 66))
    for a0, c, w in ((0, (240, 168, 44), 44), (120, (60, 170, 90), 38), (240, (250, 214, 110), 25)):  # the swirl inside
        pts = []
        for i in range(26):
            t = i / 25
            a = math.radians(a0 + t * 230)
            pts.append((256 + 118 * t * math.cos(a), 262 + 118 * t * math.sin(a) * 0.8))
        for i, (x, y) in enumerate(pts):
            r = w * 0.5 * math.sin(math.pi * (i + 3) / 30) + 4
            p.oval(x, y, r, r, c)
    p.oval(196, 180, 44, 25, (236, 248, 244))
    p.oval(178, 214, 13, 10, (236, 248, 244))
    p.line(_arc(256, 262, 146, 146, 20, 90), (170, 220, 200), 9)
    p.poly([(384, 170), (404, 186), (398, 210), (378, 194)], (210, 230, 222))  # a chip
    return p.done()


def burnt_fuse():
    p = Pad()
    ceramic, copper = (216, 206, 188), (182, 102, 56)
    for y0, y1 in ((66, 150), (362, 446)):
        p.box(186, y0, 326, y1, 11, _tone(copper, 0.4))
        p.box(192, y0 + 3, 314, y1 - 4, 9, copper)
        p.line([(208, y0 + 10), (208, y1 - 12)], (250, 190, 140), 11)
        p.line([(194, (y0 + y1) / 2), (312, (y0 + y1) / 2)], _tone(copper, 0.55), 6)
    for y0, y1 in ((24, 70), (442, 488)):
        p.box(234, y0, 278, y1, 5, _tone(copper, 0.5))
        p.box(238, y0 + 2, 268, y1 - 2, 4, _tone(copper, 1.15))
        p.oval(254, (y0 + y1) / 2, 7, 7, INK)
    p.box(198, 146, 314, 366, 9, _tone(ceramic, 0.45))
    p.box(202, 148, 304, 364, 8, ceramic)
    p.line([(218, 156), (218, 356)], (250, 246, 236), 13)
    p.box(236, 186, 280, 326, 17, (34, 26, 24), (130, 118, 100), 5)  # the burnt window
    p.line([(258, 194), (252, 226), (262, 244)], (230, 130, 60), 5)
    p.line([(256, 318), (262, 290), (250, 272)], (230, 130, 60), 5)

    def soot(d):
        for x, y, r in ((284, 200, 25), (276, 330, 31), (232, 250, 19), (300, 140, 25), (220, 370, 21)):
            d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=170)

    _soft(p, (30, 24, 24), 9, soot)
    p.line([(214, 250), (232, 270), (226, 300)], (90, 80, 70), 4)
    return p.done(-32)


def dial_phone():
    p = Pad()
    c = (52, 54, 60)
    for i in range(15):  # coiled cord
        p.oval(74 + i * 6, 330 + 60 * math.sin(i / 5), 13, 17, None, _tone(c, 1.5), 6)
    p.poly([(158, 214), (354, 214), (430, 404), (424, 448), (88, 448), (82, 404)], _tone(c, 0.35))
    p.poly([(164, 220), (348, 220), (418, 402), (410, 434), (100, 434), (94, 402)], c)
    p.line([(176, 232), (112, 396)], _tone(c, 2.6), 9)
    p.box(80, 432, 432, 458, 8, _tone(c, 0.7), INK, 3)
    for s in (-1, 1):
        p.box(256 + s * 66 - 17, 176, 256 + s * 66 + 17, 224, 6, _tone(c, 1.3), INK, 4)
    p.line([(120, 166), (180, 136), (332, 136), (392, 166)], INK, 53)  # handset
    p.line([(120, 166), (180, 136), (332, 136), (392, 166)], c, 43)
    p.line([(140, 142), (190, 122), (322, 122)], _tone(c, 2.8), 7)
    for x in (112, 400):
        p.oval(x, 188, 47, 36, INK)
        p.oval(x, 185, 42, 31, _tone(c, 1.15))
        p.line(_arc(x, 185, 34, 24, 190, 290), _tone(c, 2.6), 5)
    p.oval(256, 330, 88, 84, INK)
    p.oval(256, 328, 83, 79, (176, 178, 180))
    for i in range(10):
        a = math.radians(60 - i * 30)
        x, y = 256 + 59 * math.cos(a), 328 + 56 * math.sin(a)
        p.oval(x, y, 13, 13, (28, 28, 32), (96, 98, 102), 3)
    p.oval(256, 328, 29, 28, (226, 218, 198), IRON_DARK, 5)
    p.line([(318, 384), (334, 396)], IRON_LIGHT, 11)
    p.line([(354, 250), (372, 296), (362, 330)], (16, 15, 18), 3)
    return p.done()


def brass_token():
    p = Pad()
    p.oval(256, 256, 176, 176, BRASS_DARK)
    p.oval(254, 253, 170, 170, BRASS)
    p.line(_arc(254, 253, 160, 160, 190, 280), BRASS_LIGHT, 11)
    p.oval(256, 256, 142, 142, _tone(BRASS, 0.75), BRASS_LIGHT, 6)
    p.oval(256, 140, 23, 23, (14, 12, 13), BRASS_DARK, 7)
    p.line([(262, 206), (262, 366)], BRASS_DARK, 39)  # one engraved stroke
    p.line([(256, 204), (256, 362)], BRASS_LIGHT, 25)
    p.line([(256, 206), (224, 236)], BRASS_LIGHT, 17)
    p.line([(218, 366), (296, 366)], BRASS_LIGHT, 19)
    for i in range(40):
        a = math.pi * i / 20
        p.oval(256 + 155 * math.cos(a), 254 + 155 * math.sin(a), 5, 5, BRASS_DARK)
    for x, y, r in ((350, 330, 25), (160, 210, 19), (320, 190, 15), (180, 350, 21)):
        p.oval(x, y, r, r * 0.7, (104, 100, 58))
    return p.done(-10)


def chayo_flower():
    p = Pad()
    stem = (74, 104, 58)
    p.line([(256, 250), (266, 360), (250, 482)], _tone(stem, 0.5), 17)
    p.line([(256, 250), (266, 360), (250, 482)], stem, 11)
    _leaf(p, 264, 350, -20, 126, (58, 92, 52), 0.3)
    _leaf(p, 264, 390, 200, 118, (66, 100, 56), 0.3)
    pink = (196, 44, 104)
    for ring, (n, r, l, c) in enumerate(((11, 66, 74, _tone(pink, 0.6)), (9, 46, 62, _tone(pink, 0.85)), (7, 28, 48, pink), (5, 12, 32, _tone(pink, 1.3)))):
        for i in range(n):
            a = 360 * i / n + ring * 17
            ra = math.radians(a)
            x, y = 256 + r * math.cos(ra), 186 + r * math.sin(ra) * 0.95
            _leaf(p, x - math.cos(ra) * 16, y - math.sin(ra) * 16, a, l, c, 0.52)
    p.oval(256, 186, 20, 19, (222, 170, 70), (130, 80, 40), 4)
    p.line([(184, 398), (340, 330)], IRON_DARK, 9)  # the pin
    p.line([(184, 398), (340, 330)], IRON_LIGHT, 5)
    p.oval(344, 328, 11, 11, (232, 228, 218), IRON_DARK, 3)
    return p.done()


def fish_scale():
    p = Pad()
    red = (190, 62, 60)

    def shape(k):  # broad and round, the root scalloped; every growth ring shares the root
        cx, cy = 256, 376
        pts = [(cx + k * (x - cx), cy + k * (y - cy)) for x, y in _arc(256, 236, 168, 176, 150, 390, 50)]
        root = [(392, 366), (352, 420), (322, 396), (290, 440), (256, 408), (222, 440), (190, 396), (160, 420), (120, 366)]
        return pts + [(cx + k * (x - cx), cy + k * (y - cy)) for x, y in root]

    p.poly(shape(1.04), (88, 26, 30))
    p.poly(shape(1.0), red)
    _soft(p, (238, 150, 130), 26, lambda d: d.ellipse([150 * K, 90 * K, 330 * K, 230 * K], fill=190))
    _soft(p, (120, 30, 40), 24, lambda d: d.ellipse([180 * K, 330 * K, 340 * K, 430 * K], fill=200))
    for k in (0.92, 0.84, 0.76, 0.68, 0.6, 0.52, 0.44, 0.36, 0.28):  # fine growth rings
        p.line(shape(k)[:51], (222, 110, 98), 3)
    for x in range(-5, 6):  # ridges fanning from the root
        p.line([(256 + x * 9, 392), (256 + x * 22, 330)], (150, 42, 48), 4)
    p.line(_arc(256, 236, 152, 160, 196, 262), (255, 226, 214), 9)
    p.oval(330, 150, 18, 9, (250, 214, 204))
    return p.done(16)


def hair_lock():
    p = Pad()
    rnd = random.Random(3)
    tones = [(196, 142, 80), (214, 166, 104), (168, 112, 58), (142, 90, 48), (228, 194, 142)]

    def curve(a, b, c, n=12):
        ts = [i / n for i in range(n + 1)]
        return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]) for t in ts]

    for k in range(21):  # soft wisps of fur, each curling into its own point
        t = -1 + 2 * ((k * 8) % 21) / 20
        tip = (270 + t * 104 + rnd.randint(-8, 8), 470 - abs(t) * 90 + rnd.randint(-24, 12))
        mid = (244 + t * 176, 270)
        c = tones[k % 5]
        for j in range(22):
            u = -1 + 2 * j / 21
            pts = curve((256 + t * 26 + u * 4, 150), (mid[0] + u * 34, mid[1] + rnd.randint(-8, 8)), (tip[0] + u * 2, tip[1] - abs(u) * 14))
            p.line(pts, _tone(c, (0.62 if abs(u) > 0.8 else rnd.uniform(0.85, 1.15))), 3)
    for x, y, r in ((206, 262, 17), (262, 244, 15), (312, 274, 17), (234, 324, 16), (288, 340, 16), (186, 338, 12), (334, 344, 12), (256, 396, 12)):  # the dark spots of the coat

        def spot(d, x=x, y=y, r=r):
            d.ellipse([(x - r) * K, (y - r * 1.4) * K, (x + r) * K, (y + r * 1.4) * K], fill=215)

        _soft(p, (48, 30, 22), 5, spot)
    for k in range(46):
        t = rnd.uniform(-1, 1)
        p.line([(256 + t * 20, 134), (256 + t * 46, 78 + abs(t) * 16 + rnd.randint(-12, 12))], rnd.choice(tones), 4)
    for y in (120, 132, 144, 156):
        p.line([(222, y + 3), (290, y - 3)], (104, 52, 32), 11)
    p.line([(288, 140), (344, 160), (366, 210)], (104, 52, 32), 7)
    p.line([(288, 144), (336, 182), (340, 236)], (104, 52, 32), 7)
    return p.done(8)


# --- The three armors that showed the wrong thing ---

def leather_apron():
    p = Pad()
    c = (120, 72, 42)
    _hook(p, 26)
    p.line([(200, 150), (230, 88), (256, 62), (282, 88), (312, 150)], _tone(c, 0.5), 17)
    p.line([(200, 150), (230, 88), (256, 62), (282, 88), (312, 150)], _tone(c, 1.1), 11)
    for s in (-1, 1):
        _cord(p, [(256 + s * 124, 262), (256 + s * 158, 340), (256 + s * 150, 420)], c, 10)
    p.poly([(188, 144), (324, 144), (338, 226), (388, 262), (396, 440), (372, 478), (300, 466), (220, 482), (140, 470), (116, 440), (124, 262), (174, 226)], _tone(c, 0.45))
    p.poly([(194, 150), (318, 150), (330, 230), (380, 268), (386, 436), (366, 466), (300, 454), (220, 470), (146, 458), (126, 436), (132, 268), (182, 230)], c)
    for pts in ([(200, 156), (190, 232), (140, 272), (134, 430)], [(312, 156), (322, 232), (372, 272), (378, 430)], [(200, 158), (312, 158)]):
        p.line(pts, _tone(c, 1.5), 4)
    p.box(176, 316, 336, 408, 7, _tone(c, 1.18), _tone(c, 0.5), 5)
    p.line([(256, 316), (256, 408)], _tone(c, 0.5), 5)
    p.line([(296, 330), (296, 262)], IRON_LIGHT, 9)  # tongs in the pocket
    p.line([(312, 330), (308, 262)], IRON, 9)
    for x, y in ((194, 156), (318, 156), (132, 270), (380, 270), (180, 320), (332, 320)):
        p.oval(x, y, 7, 7, BRASS_LIGHT, BRASS_DARK, 3)

    def burns(d):
        for x, y, r in ((210, 250, 25), (300, 206, 17), (160, 380, 19), (350, 350, 23), (240, 446, 29), (340, 446, 25), (150, 440, 21)):
            d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=190)

    _soft(p, (28, 20, 18), 7, burns)
    for x, y in ((210, 250), (350, 352), (246, 440)):
        p.oval(x, y, 6, 5, (238, 106, 34))
    return p.done()


def griddle_armor():
    p = Pad()
    _hanger(p, y=66, half=92)
    strap, iron = (124, 74, 42), (66, 66, 72)
    for s in (-1, 1):
        p.line([(256 + s * 74, 96), (256 + s * 62, 180)], _tone(strap, 0.45), 45)
        p.line([(256 + s * 74, 96), (256 + s * 62, 180)], strap, 35)
        p.box(256 + s * 70 - 21, 112, 256 + s * 70 + 21, 136, 4, None, IRON_LIGHT, 6)
        for y in (250, 400):
            p.line([(256 + s * 90, y), (256 + s * 162, y + 8)], _tone(strap, 0.45), 33)
            p.line([(256 + s * 90, y), (256 + s * 162, y + 8)], _tone(strap, 0.85), 25)
    p.line([(256, 300), (256, 372)], strap, 60)
    for y, r in ((236, 106), (398, 90)):  # two round griddles, one above the other
        p.oval(256, y, r + 7, r * 0.95 + 7, INK)
        p.oval(256, y, r, r * 0.95, iron)
        p.oval(256, y, r * 0.83, r * 0.78, _tone(iron, 0.72), _tone(iron, 1.6), 5)
        p.line(_arc(256, y, r * 0.93, r * 0.88, 195, 285), (186, 186, 194), 8)
        for s in (-1, 1):  # their loop handles
            p.d.arc([(256 + s * r - 23) * K, (y - 23) * K, (256 + s * r + 23) * K, (y + 23) * K], 0, 360, fill=_tone(iron, 1.4), width=9 * K)
        _soft(p, RUST, 9, lambda d, y=y, r=r: d.ellipse([(286 - r * 0.3) * K, (y + r * 0.05) * K, (286 + r * 0.3) * K, (y + r * 0.6) * K], fill=150))
    return p.done()


def oxcart_armor():
    wood = (186, 74, 40)
    p = _vest((70, 44, 30), (24, 18, 16))
    for i in range(5):  # painted planks
        x = 152 + i * 42
        top = 156 if i in (0, 4) else 232 if i == 2 else 190
        p.box(x, top, x + 40, 452, 5, _tone(wood, 0.4))
        p.box(x + 1, top + 1, x + 37, 448, 4, _tone(wood, 1.0 if i % 2 else 0.88))
    for y in (424,):
        p.line([(152, y), (360, y)], IRON_DARK, 19)
        p.line([(152, y), (360, y)], IRON, 12)
        for i in range(5):
            p.oval(172 + i * 42, y, 5, 5, IRON_LIGHT)
    cx, cy = 256, 326  # the mandala of Sarchí
    blue, yellow, green, white, orange = (40, 92, 160), (238, 190, 62), (46, 132, 82), (236, 228, 206), (226, 116, 40)
    p.oval(cx, cy, 88, 88, white)
    p.oval(cx, cy, 82, 82, blue)
    for i in range(16):
        a = 22.5 * i
        r = math.radians(a)
        _leaf(p, cx + 34 * math.cos(r), cy + 34 * math.sin(r), a, 46, yellow if i % 2 else orange, 0.24)
    for i in range(8):
        r = math.radians(45 * i + 11)
        p.oval(cx + 73 * math.cos(r), cy + 73 * math.sin(r), 7, 7, white)
    p.oval(cx, cy, 39, 39, green, white, 5)
    for i in range(8):
        r = math.radians(45 * i)
        p.oval(cx + 21 * math.cos(r), cy + 21 * math.sin(r), 10, 10, yellow)
    p.oval(cx, cy, 13, 13, (190, 36, 34), white, 4)
    for s in (-1, 1):  # painted scrolls on the shoulders
        p.line(_arc(256 + s * 78, 196, 21, 24, 30, 330), yellow, 7)
        p.line(_arc(256 + s * 78, 196, 10, 12, 30, 330), white, 5)
        p.line([(256 + s * 60, 118), (256 + s * 62, 160)], LEATHER, 21)
    return p.done()


SKETCHES = {f.__name__: f for f in (
    scapular, scapular_ash, caravaca_cross, pilgrim_medal, negrita_medal, deer_eye, sea_bean, jet_bracelet, red_ribbon, rue_pouch, black_fang,
    segua_tooth, croc_teeth, bone_rosary, pocket_watch, notary_watch, canvas_hat, straw_hat, red_cap, motocross_helmet, rubber_boots, canvas_shoes,
    work_gloves, leather_belt, rope_coil, knit_scarf, bandana, embroidered_cloth, black_tie, patch_quilt, bullfight_cloth, spectacles, metal_whistle,
    gold_ring, thermos, carbide_lamp, coffee_basket, measuring_box, rusty_spur, feather_bell, devil_coin, goblin_spoon, black_lantern, flashlight,
    holy_card, sealed_contract, diploma_scroll, twine_notebook, logbook, recipe_book, pay_envelope, medical_folder, anger_bottle, empty_bottle,
    rag_doll, gate_key, glass_marble, burnt_fuse, dial_phone, brass_token, chayo_flower, fish_scale, hair_lock, leather_apron, griddle_armor,
    oxcart_armor)}
