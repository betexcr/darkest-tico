#!/usr/bin/env python3
"""Rough drawings of simple objects (and two scenes) that the image model gets wrong from words alone (a domino, a playing
card, a horseshoe...). An entry of art_manifest.json with `"sketch": "<name>"` starts from one of these:
sd_local.py paints over it (img2img, `sketch_strength`, 0.55 by default) instead of starting from noise.

  python tools/item_sketches.py out.png      all of them on one sheet
"""
import math
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

K = 2  # drawn this much larger, then reduced
IRON, IRON_LIGHT, IRON_DARK = (92, 84, 80), (158, 146, 134), (44, 38, 38)
RUST, BRASS, BRASS_LIGHT, BRASS_DARK = (124, 70, 42), (160, 122, 58), (226, 190, 110), (84, 58, 28)
BONE, BONE_DARK, INK = (214, 200, 164), (150, 132, 98), (22, 18, 20)


def _xy(p):
    return [(x * K, y * K) for x, y in p]


class Pad:
    def __init__(self):
        self.im = Image.new("RGB", (512 * K, 512 * K), (14, 12, 14))
        self.d = ImageDraw.Draw(self.im)
        for r in range(250, 0, -5):  # a faint glow behind the object
            c = int(14 + (250 - r) * 0.13)
            self.oval(256, 256, r, r, (c, c - 3, c - 4))

    def oval(self, x, y, rx, ry, fill=None, line=None, w=1):
        self.d.ellipse([(x - rx) * K, (y - ry) * K, (x + rx) * K, (y + ry) * K], fill=fill, outline=line, width=w * K)

    def poly(self, pts, fill):
        self.d.polygon(_xy(pts), fill=fill)

    def line(self, pts, fill, w):
        self.d.line(_xy(pts), fill=fill, width=int(w * K), joint="curve")
        for x, y in (pts[0], pts[-1]):
            self.oval(x, y, w / 2, w / 2, fill)

    def box(self, x0, y0, x1, y1, r, fill, line=None, w=1):
        self.d.rounded_rectangle([x0 * K, y0 * K, x1 * K, y1 * K], r * K, fill=fill, outline=line, width=w * K)

    def done(self, angle=0.0):
        im = self.im.rotate(angle, resample=Image.BICUBIC, fillcolor=(14, 12, 14)).resize((512, 512), Image.LANCZOS)
        rnd = random.Random(7)  # a little grain, so the model has something to paint with
        px = im.load()
        for y in range(512):
            for x in range(512):
                n = rnd.randint(-9, 9)
                px[x, y] = tuple(max(0, min(255, c + n)) for c in px[x, y])
        return im.filter(ImageFilter.GaussianBlur(0.8))


def domino():
    p = Pad()
    p.box(166, 66, 362, 466, 24, BONE_DARK)
    p.box(158, 56, 350, 454, 24, BONE)
    p.line([(172, 255), (336, 255)], INK, 6)
    for top in (56, 255):
        for x in (202, 306):
            for y in (46, 100, 154):
                p.oval(x, top + y, 17, 17, INK)
    return p.done(-14)


def ace():
    p = Pad()
    p.box(142, 62, 378, 462, 18, BONE_DARK)
    p.box(134, 54, 370, 452, 18, BONE)

    def spade(x, y, s):
        p.oval(x - 34 * s, y + 18 * s, 36 * s, 36 * s, INK)
        p.oval(x + 34 * s, y + 18 * s, 36 * s, 36 * s, INK)
        p.poly([(x, y - 80 * s), (x - 67 * s, y + 6 * s), (x, y + 40 * s), (x + 67 * s, y + 6 * s)], INK)
        p.poly([(x, y + 14 * s), (x - 26 * s, y + 90 * s), (x + 26 * s, y + 90 * s)], INK)

    spade(252, 250, 1.0)
    for x, y in ((162, 116), (342, 390)):
        spade(x, y, 0.2)
    for x, y in ((162, 80), (342, 426)):
        p.line([(x - 9, y + 13), (x, y - 13), (x + 9, y + 13)], INK, 5)
        p.line([(x - 5, y + 4), (x + 5, y + 4)], INK, 4)
    return p.done(10)


def horseshoe():
    p = Pad()
    p.oval(256, 60, 10, 10, IRON_LIGHT)  # the nail it hangs from

    def u(rx, ry, col, w, dy=0):
        pts = [(256 + rx * math.cos(a), 240 + dy - ry * math.sin(a)) for a in [math.pi * i / 40 for i in range(-9, 50)]]
        p.line(pts, col, w)

    u(130, 150, IRON_DARK, 62, 6)
    u(130, 150, IRON, 54)
    u(138, 158, RUST, 10)
    u(118, 138, IRON_LIGHT, 5)
    for i in (-3, 4, 11, 29, 36, 43):
        a = math.pi * i / 40
        p.oval(256 + 130 * math.cos(a), 240 - 150 * math.sin(a), 8, 8, INK)
    return p.done()


def nail():
    p = Pad()
    p.poly([(238, 130), (278, 130), (274, 300), (262, 380), (240, 452), (244, 374), (244, 300)], IRON_DARK)
    p.poly([(240, 130), (264, 130), (262, 300), (254, 380), (240, 448), (244, 300)], IRON)
    p.line([(248, 140), (250, 300), (246, 400)], IRON_LIGHT, 4)
    p.line([(266, 170), (264, 320)], RUST, 6)
    p.poly([(196, 88), (318, 80), (326, 116), (302, 140), (216, 144), (190, 122)], IRON_DARK)
    p.poly([(196, 88), (318, 80), (322, 110), (194, 118)], IRON_LIGHT)
    return p.done(-38)


def _key(p, x, y, angle, col, light, size):
    c, s = math.cos(angle), math.sin(angle)

    def at(u, v):
        return x + (u * c - v * s) * size, y + (u * s + v * c) * size

    w = int(13 * size)
    p.line([at(0, 0), at(190, 0)], col, w)
    p.line([at(10, -3), at(180, -3)], light, 3)
    for u, h in ((150, 34), (170, 26), (186, 36)):
        p.line([at(u, 0), at(u, h)], col, int(11 * size))
    cx, cy = at(-6, 0)
    p.oval(cx, cy, 28 * size, 28 * size, None, col, int(11 * size))


def keys():
    p = Pad()
    p.oval(256, 170, 104, 104, None, IRON_DARK, 18)
    p.oval(256, 168, 102, 102, None, IRON_LIGHT, 7)
    for k, (deg, col, light) in enumerate([(128, BRASS_DARK, BRASS), (112, IRON, IRON_LIGHT), (52, BRASS_DARK, BRASS), (70, IRON, IRON_LIGHT), (90, BRASS, BRASS_LIGHT)]):
        a = math.radians(deg)
        _key(p, 256 + 104 * math.cos(a), 170 + 104 * math.sin(a), a, col, light, 0.92 + 0.03 * k)
    return p.done()


def radio():
    p = Pad()
    p.line([(356, 160), (420, 34)], IRON_LIGHT, 6)
    p.box(92, 158, 432, 420, 22, (40, 26, 22))
    p.box(84, 150, 424, 410, 22, (112, 50, 40))
    p.box(98, 164, 410, 396, 14, (62, 32, 28))
    p.oval(190, 286, 82, 82, INK, BRASS, 6)
    for dy in range(-64, 65, 16):
        h = math.sqrt(74 ** 2 - dy ** 2)
        p.line([(190 - h, 286 + dy), (190 + h, 286 + dy)], BRASS_DARK, 5)
    p.box(292, 184, 396, 250, 6, BONE, BRASS, 5)
    for x in range(304, 392, 14):
        p.line([(x, 198), (x, 214)], INK, 3)
    p.line([(338, 190), (338, 244)], (170, 40, 30), 4)
    for x in (318, 370):
        p.oval(x, 322, 25, 25, BRASS, BRASS_DARK, 4)
        p.line([(x, 322), (x + 10, 306)], INK, 4)
    return p.done(4)


def cowbell():
    p = Pad()
    p.line([(212, 122), (216, 62), (296, 62), (300, 122)], IRON_DARK, 20)
    p.line([(212, 120), (217, 64), (295, 64), (300, 120)], IRON_LIGHT, 7)
    p.oval(256, 412, 23, 34, IRON_LIGHT)  # the clapper
    p.poly([(186, 118), (326, 118), (392, 392), (120, 392)], BRASS_DARK)
    p.poly([(190, 122), (268, 122), (276, 388), (128, 388)], BRASS)
    p.poly([(202, 130), (226, 130), (196, 380), (152, 380)], BRASS_LIGHT)
    p.oval(256, 392, 137, 24, INK, BRASS_DARK, 7)
    p.oval(256, 408, 21, 28, IRON)
    p.line([(172, 200), (340, 200)], RUST, 6)
    return p.done(-9)


def spur():
    p = Pad()
    pts = [(300 + 130 * math.cos(a), 190 + 104 * math.sin(a)) for a in [math.radians(d) for d in range(60, 301, 8)]]
    p.line(pts, IRON_DARK, 32)
    p.line(pts, IRON_LIGHT, 15)
    for x, y in (pts[0], pts[-1]):
        p.oval(x, y, 21, 21, BRASS, BRASS_DARK, 5)
    p.line([(176, 204), (128, 330)], IRON_DARK, 28)
    p.line([(173, 206), (126, 328)], IRON_LIGHT, 11)
    star = []
    for i in range(20):
        a, r = math.pi * i / 10, 86 if i % 2 == 0 else 38
        star.append((124 + r * math.cos(a), 372 + r * math.sin(a)))
    p.poly(star, BRASS)
    p.oval(124, 372, 25, 25, BRASS_LIGHT, BRASS_DARK, 5)
    p.oval(124, 372, 7, 7, INK)
    for x, y in ((40, 288), (214, 300), (222, 446), (34, 452)):
        p.line([(x - 9, y), (x + 9, y)], (255, 170, 60), 4)
        p.line([(x, y - 9), (x, y + 9)], (255, 170, 60), 4)
    return p.done()


def handbell():
    p = Pad()
    p.line([(256, 56), (256, 176)], (62, 38, 24), 34)
    p.line([(248, 62), (248, 170)], (112, 74, 46), 9)
    p.oval(256, 178, 30, 14, BRASS_DARK)
    p.oval(256, 414, 24, 30, IRON_LIGHT)
    right = [(256 + x, y) for x, y in ((40, 184), (68, 206), (80, 260), (90, 316), (112, 362), (146, 396))]
    left = [(512 - x, y) for x, y in reversed(right)]
    p.poly(right + left, BRASS_DARK)
    p.poly([(x - 34 if x > 256 else x + 4, y) for x, y in right + left], BRASS)
    p.poly([(206, 200), (228, 194), (196, 392), (132, 392)], BRASS_LIGHT)
    p.oval(256, 396, 147, 24, INK, BRASS, 8)
    p.oval(256, 410, 22, 26, IRON)
    return p.done(12)


def chalk():
    p = Pad()
    p.oval(256, 256, 176, 176, None, (150, 150, 144), 9)  # the circle it drew
    p.poly([(148, 330), (330, 148), (366, 184), (184, 366)], (178, 174, 164))
    p.poly([(148, 330), (330, 148), (348, 166), (166, 348)], (236, 232, 222))
    p.oval(348, 166, 25, 25, (248, 246, 238))
    p.oval(166, 348, 24, 24, (160, 156, 146))
    for x, y in ((130, 392), (152, 404), (112, 372), (176, 398), (140, 420)):
        p.oval(x, y, 5, 4, (200, 196, 186))
    return p.done()


def bulb():
    p = Pad()
    p.oval(256, 196, 112, 112, (112, 96, 62))
    p.poly([(172, 270), (340, 270), (300, 350), (212, 350)], (112, 96, 62))
    p.oval(256, 196, 100, 100, (70, 60, 44))
    p.poly([(186, 262), (326, 262), (290, 346), (222, 346)], (70, 60, 44))
    p.line([(236, 344), (228, 216), (242, 190), (256, 214), (270, 190), (284, 216), (276, 344)], (255, 190, 84), 5)
    p.line([(186, 156), (206, 124), (236, 108)], (236, 226, 200), 9)
    p.box(208, 344, 304, 440, 10, BRASS_DARK)
    for y in (360, 384, 408, 430):
        p.line([(210, y + 4), (302, y - 4)], BRASS_LIGHT, 8)
    p.box(232, 438, 280, 462, 8, IRON_DARK)
    return p.done(16)


def cartridge():
    p = Pad()
    p.box(190, 72, 322, 440, 12, (92, 22, 20))
    p.box(196, 72, 290, 440, 10, (158, 40, 34))
    p.box(208, 80, 232, 330, 8, (206, 92, 80))
    p.oval(256, 78, 66, 18, (110, 28, 26))
    p.box(186, 326, 326, 446, 6, BRASS_DARK)
    p.box(192, 326, 292, 446, 6, BRASS)
    p.box(206, 330, 230, 442, 4, BRASS_LIGHT)
    p.box(174, 436, 338, 462, 6, BRASS, BRASS_DARK, 4)
    return p.done(24)


def brush():
    p = Pad()
    p.poly([(246, 40), (266, 40), (276, 200), (270, 316), (242, 316), (236, 200)], (112, 70, 40))
    p.line([(250, 50), (246, 200), (249, 310)], (168, 116, 72), 5)
    p.box(236, 304, 276, 364, 4, IRON_LIGHT, IRON_DARK, 3)
    p.line([(238, 326), (274, 326)], IRON_DARK, 3)
    p.poly([(236, 362), (276, 362), (288, 404), (256, 476), (224, 404)], (40, 86, 158))
    p.poly([(242, 364), (254, 364), (252, 456), (232, 404)], (104, 150, 214))
    return p.done(-42)


def candy():
    p = Pad()
    p.poly([(176, 256), (56, 176), (80, 256), (50, 334)], (176, 178, 162))
    p.poly([(336, 256), (456, 176), (432, 256), (462, 334)], (196, 198, 182))
    for a, b in (((170, 250), (70, 204)), ((170, 262), (68, 310)), ((342, 250), (444, 204)), ((342, 262), (446, 310))):
        p.line([a, b], (112, 116, 100), 4)
    p.oval(256, 256, 98, 98, (222, 222, 204))
    for k in range(6):
        a = math.pi * k / 3
        p.poly([(256, 256), (256 + 97 * math.cos(a), 256 + 97 * math.sin(a)), (256 + 97 * math.cos(a + 0.5), 256 + 97 * math.sin(a + 0.5))], (48, 122, 74))
    p.line([(196, 214), (220, 186), (250, 176)], (250, 250, 240), 9)
    return p.done(-12)


def mallet():
    p = Pad()
    p.line([(256, 190), (256, 470)], (104, 66, 38), 20)
    p.line([(251, 194), (251, 464)], (176, 126, 78), 5)
    p.oval(256, 128, 86, 78, (96, 24, 26))
    p.oval(246, 120, 72, 64, (146, 42, 40))
    for k in range(-3, 4):
        p.line([(176 + abs(k) * 8, 128 + k * 18), (256, 120 + k * 22), (336 - abs(k) * 8, 128 + k * 18)], (190, 78, 66), 4)
    p.box(236, 194, 276, 222, 6, (70, 24, 24))
    return p.done(38)


def gourd():
    p = Pad()
    p.oval(256, 300, 158, 132, (74, 42, 24))
    p.oval(248, 296, 144, 122, (122, 72, 40))
    p.oval(204, 316, 52, 66, (158, 100, 58))
    p.oval(256, 226, 154, 48, (168, 116, 70))
    p.oval(256, 228, 138, 38, (44, 22, 14))
    p.oval(240, 224, 74, 14, (92, 50, 30))
    return p.done()


def splinter():
    p = Pad()
    p.poly([(206, 36), (238, 78), (262, 48), (296, 110), (312, 330), (282, 476), (256, 408), (232, 456), (204, 300)], (92, 42, 28))
    p.poly([(208, 42), (236, 86), (262, 60), (278, 112), (286, 330), (262, 400), (232, 440), (212, 300)], (156, 80, 52))
    for x in (222, 240, 262, 274):
        p.line([(x, 120), (x + 4, 260), (x, 390)], (116, 56, 38), 3)
    p.poly([(207, 196), (302, 180), (306, 226), (208, 244)], (38, 92, 150))
    p.poly([(208, 244), (306, 226), (308, 250), (209, 268)], (222, 122, 40))
    return p.done(-28)


def dark_cowbell():
    im = cowbell()
    grey = im.convert("L").convert("RGB")
    return Image.blend(im, grey, 0.8).point(lambda v: int(v * 0.72))


def scale():
    p = Pad()

    def fan(k, col):  # one fish scale: a wide round fan that narrows to its root
        pts = [(256 + 168 * k * math.cos(a), 290 - 178 * k * math.sin(a)) for a in [math.pi * i / 24 for i in range(-3, 28)]]
        p.poly(pts + [(256 - 44 * k, 290 + 160 * k), (256 + 44 * k, 290 + 160 * k)], col)

    for k, col in ((1.0, (104, 24, 30)), (0.94, (186, 52, 50)), (0.80, (166, 40, 48)), (0.66, (206, 84, 72)), (0.52, (180, 56, 70)), (0.38, (222, 124, 104))):
        fan(k, col)
    for i in range(-4, 5):
        p.line([(256 + i * 7, 430), (256 + i * 36, 140 + abs(i) * 14)], (232, 150, 130), 2)
    p.line([(150, 210), (186, 160), (236, 134)], (250, 226, 214), 9)
    return p.done(14)


def tuft():
    p = Pad()
    rnd = random.Random(3)
    for k in range(260):
        t = rnd.uniform(-1, 1)
        x = 256 + t * 150 + rnd.uniform(-14, 14)
        y = 96 + abs(t) * 70 + rnd.uniform(-34, 34)
        col = rnd.choice([(196, 142, 80), (214, 166, 104), (168, 112, 58), (150, 96, 50), (226, 190, 136)])
        p.line([(256 + t * 34, 352), (256 + t * 96, 226), (x, y)], col, 7)
    for x, y in ((206, 170), (262, 142), (318, 178), (236, 226), (292, 236), (170, 212), (344, 226), (262, 282)):
        p.oval(x, y, 15, 21, (40, 26, 20))
    for t in range(-6, 7):
        p.line([(256 + t * 5, 368), (256 + t * 9, 444 - abs(t) * 4)], (176, 124, 68), 7)
    for y in (344, 358, 372):
        p.line([(216, y), (296, y - 4)], (92, 48, 28), 12)
    p.line([(292, 362), (350, 398), (362, 448)], (92, 48, 28), 8)
    p.line([(292, 362), (330, 420), (322, 462)], (92, 48, 28), 8)
    return p.done(8)


def knots():
    p = Pad()
    rope, light, dark = (150, 118, 76), (198, 166, 116), (78, 56, 34)
    path = [(256 + (46 + a * 13) * math.cos(a), 256 + (46 + a * 13) * 0.86 * math.sin(a)) for a in [i * 0.08 for i in range(158)]]
    p.line(path, dark, 34)
    p.line(path, rope, 26)
    for i in range(0, len(path) - 2, 2):
        (x, y), (u, v) = path[i], path[i + 2]
        n = math.hypot(u - x, v - y) or 1.0
        px, py = -(v - y) / n * 11, (u - x) / n * 11
        p.line([(x + px, y + py), (u - px, v - py)], dark, 3)
    step, last = 62, None
    for x, y in path:
        if last is None or math.hypot(x - last[0], y - last[1]) >= step:
            last = (x, y)
            p.oval(x, y, 27, 25, dark)
            p.oval(x - 2, y - 2, 22, 20, rope)
            p.line([(x - 15, y - 9), (x + 13, y + 11)], light, 8)
            p.line([(x - 13, y + 10), (x + 14, y - 10)], dark, 4)
    return p.done()


def well_shaft():
    """The bottom of the Pozo: a round stone shaft seen from inside, a stair along the wall, a rope and its bucket."""
    p = Pad()
    p.box(0, 0, 512, 512, 0, (24, 28, 30))
    rnd = random.Random(11)
    top, rows = 0, 13
    for r in range(rows):
        y0, y1 = top + r * 31, top + (r + 1) * 31
        sag = (r - 3) * 5.0  # courses bend with the round wall
        cols = 14
        for c in range(cols):
            a0, a1 = math.pi * (c + 0.5 * (r % 2)) / cols, math.pi * (c + 1 + 0.5 * (r % 2)) / cols
            x0, x1 = 256 - 300 * math.cos(a0), 256 - 300 * math.cos(a1)
            b0, b1 = sag * math.sin(a0), sag * math.sin(a1)
            lit = 0.45 + 0.75 * math.sin((a0 + a1) / 2) * (1 - r * 0.035)
            g = (62 + rnd.randint(-10, 10)) * lit
            col = (int(g * 0.92), int(g * (1.14 if rnd.random() < 0.3 else 1.02)), int(g))
            p.poly([(x0 + 2, y0 + b0 + 2), (x1 - 2, y0 + b1 + 2), (x1 - 2, y1 + b1 - 2), (x0 + 2, y1 + b0 - 2)], col)
    p.poly([(0, 396), (120, 424), (256, 434), (392, 424), (512, 396), (512, 512), (0, 512)], (44, 52, 54))
    for k in range(7):
        p.oval(256, 470, 250 - k * 34, 34 - k * 4, None, (62 + k * 3, 74 + k * 3, 76 + k * 3), 2)
    for k in range(11):  # the stair climbs the wall to the right
        x, y = 262 + k * 24, 410 - k * 33
        p.box(x, y, x + 62, y + 12, 1, (126, 126, 114))
        p.box(x, y + 12, x + 62, y + 34, 1, (36, 38, 38))
    p.line([(170, 0), (170, 318)], (150, 122, 80), 5)
    p.poly([(140, 340), (200, 340), (192, 396), (148, 396)], (98, 66, 40))
    p.oval(170, 340, 30, 8, (30, 20, 16), (128, 92, 58), 3)
    p.line([(142, 340), (170, 314), (198, 340)], (128, 120, 110), 3)
    return p.done()


def stove_monster():
    """Fogón endemoniado: a clay stove whose firebox is a mouth, with ember eyes and arms of burning logs."""
    p = Pad()
    clay, clay_light, clay_dark = (132, 78, 54), (172, 110, 78), (72, 42, 32)
    fire, glow = (246, 126, 34), (255, 214, 96)
    p.box(0, 0, 512, 512, 0, (28, 20, 20))
    p.box(0, 430, 512, 512, 0, (46, 32, 26))
    for sx in (-1, 1):  # arms: two logs each, burning at the hands
        def x(v, side=sx):
            return 256 + side * v
        p.line([(x(140), 270), (x(190), 330)], (52, 32, 24), 44)
        p.line([(x(190), 330), (x(200), 210)], (74, 46, 32), 40)
        p.line([(x(194), 322), (x(202), 218)], (120, 76, 48), 8)
        for dx, dy in ((-26, -40), (-6, -62), (18, -52), (34, -28)):
            p.line([(x(200), 212), (x(200 + dx), 212 + dy)], (52, 32, 24), 15)
            p.oval(x(200 + dx), 212 + dy, 10, 14, fire)
            p.oval(x(200 + dx), 208 + dy, 5, 8, glow)
    p.poly([(106, 462), (124, 150), (388, 150), (406, 462)], clay_dark)
    p.poly([(120, 456), (136, 158), (366, 158), (382, 456)], clay)
    p.poly([(120, 456), (136, 158), (176, 158), (164, 456)], clay_light)
    p.box(104, 128, 408, 166, 10, clay_light, clay_dark, 4)
    for cx in (190, 322):  # two pots' holes with flames on top
        p.poly([(cx - 44, 132), (cx - 26, 70), (cx - 10, 104), (cx + 4, 40), (cx + 18, 100), (cx + 34, 66), (cx + 44, 132)], fire)
        p.poly([(cx - 20, 132), (cx, 78), (cx + 20, 132)], glow)
    for sx in (-1, 1):
        ex = 256 + sx * 58
        p.poly([(ex - 40 * sx, 236), (ex + 44 * sx, 196), (ex + 36 * sx, 246), (ex - 14 * sx, 262)], (26, 12, 12))
        p.oval(ex + 6 * sx, 232, 20, 16, fire)
        p.oval(ex + 6 * sx, 232, 9, 9, glow)
    p.poly([(146, 296), (190, 318), (256, 326), (322, 318), (366, 296), (346, 390), (300, 428), (212, 428), (166, 390)], (26, 10, 8))
    p.poly([(168, 340), (256, 350), (344, 340), (330, 388), (294, 418), (218, 418), (182, 388)], fire)
    p.poly([(206, 368), (256, 358), (306, 368), (284, 410), (228, 410)], glow)
    for k in range(7):
        t = 164 + k * 27
        y = 308 + 16 * math.sin(math.pi * k / 6)
        p.poly([(t, y), (t + 24, y + 2), (t + 12, y + 34)], (206, 176, 138))
    for a in (((150, 180), (176, 216), (160, 250)), ((356, 420), (338, 440), (352, 456)), ((250, 168), (262, 190), (252, 206))):
        p.line(list(a), fire, 4)
    return p.done()


def land_map():
    p = Pad()
    p.poly([(66, 126), (180, 104), (296, 128), (446, 104), (452, 396), (300, 420), (184, 394), (72, 418)], BONE_DARK)
    p.poly([(60, 116), (174, 94), (174, 384), (66, 408)], (206, 186, 142))
    p.poly([(174, 94), (290, 118), (294, 408), (174, 384)], (186, 164, 120))
    p.poly([(290, 118), (440, 94), (446, 384), (294, 408)], (212, 192, 148))
    p.line([(82, 176), (130, 190), (176, 230), (232, 236), (290, 284), (354, 292), (434, 340)], (66, 104, 128), 9)
    for x, y in ((102, 256), (132, 282), (96, 312), (142, 330), (116, 352), (318, 160), (346, 178), (330, 206)):
        p.poly([(x - 13, y + 12), (x, y - 17), (x + 13, y + 12)], (70, 92, 58))
        p.line([(x, y + 12), (x, y + 20)], (72, 50, 34), 4)
    for x, y in ((212, 152), (244, 142), (262, 166)):
        p.line([(x - 18, y + 14), (x, y - 14), (x + 18, y + 14)], (92, 70, 48), 5)
    old = [(196, 374), (222, 318), (268, 330), (330, 356), (398, 376)]
    for a, b in zip(old, old[1:]):  # the old, crossed-out line
        p.line([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)], (120, 100, 74), 4)
    p.line([(192, 366), (206, 286), (262, 208), (336, 246), (410, 214), (424, 130)], (176, 30, 26), 9)
    for x, y in ((206, 286), (262, 208), (336, 246), (410, 214)):
        p.oval(x, y, 9, 9, (176, 30, 26))
    p.oval(394, 322, 24, 24, None, (92, 70, 48), 4)
    p.poly([(394, 290), (402, 322), (394, 354), (386, 322)], (92, 70, 48))
    return p.done(-5)


# --- Empty garments on an iron hook (P8-08): from words alone the model puts a person inside them,
# or cuts the garment off. All 37 armor icons start from one of these, so they are framed alike. ---

WOOD, WOOD_DARK = (128, 78, 42), (70, 40, 24)


def _hanger(p, y=96, half=96):
    """An iron hook at the top with a wooden clothes hanger on it; the garment is drawn over it."""
    p.line([(256, 6), (256, 40)], IRON, 9)
    p.d.arc([238 * K, 34 * K, 274 * K, 74 * K], 270, 170, fill=IRON_LIGHT, width=6 * K)
    p.line([(256, 72), (256, y)], IRON, 5)
    p.line([(256 - half, y + 44), (256, y), (256 + half, y + 44)], WOOD_DARK, 18)
    p.line([(256 - half, y + 40), (256, y - 4), (256 + half, y + 40)], WOOD, 10)


def _tone(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def _folds(p, xs, y0, y1, color, spread=1.0):
    """Hanging folds: a dark line with a lit edge next to it."""
    for i, x in enumerate(xs):
        x1 = 256 + (x - 256) * spread
        p.line([(x, y0), ((x + x1) / 2 + 5, (y0 + y1) / 2), (x1, y1)], _tone(color, 0.55), 9)
        p.line([(x + 9, y0 + 8), ((x + x1) / 2 + 14, (y0 + y1) / 2), (x1 + 10, y1 - 6)], _tone(color, 1.35), 5)


VEST_L = [(214, 112), (168, 134), (150, 150), (166, 214), (150, 262), (146, 440), (254, 452), (254, 236)]
VEST_R = [(512 - x, y) for x, y in VEST_L]


def _vest(color, inside):
    p = Pad()
    _hanger(p)
    p.poly([(206, 118), (306, 118), (300, 250), (212, 250)], inside)
    p.poly(VEST_L, color)
    p.poly(VEST_R, _tone(color, 0.86))
    return p


def vest_quilted():
    c = (44, 62, 108)
    p = _vest(c, (22, 26, 40))
    for y in range(166, 446, 34):  # padded rows
        for a, b in ((156, 250), (262, 356)):
            p.line([(a, y), (b, y + 3)], _tone(c, 0.5), 5)
            p.line([(a, y + 8), (b, y + 11)], _tone(c, 1.4), 4)
    p.line([(256, 240), (256, 450)], (16, 18, 28), 5)
    for y in (270, 320, 370, 420):
        p.oval(264, y, 6, 6, BRASS_LIGHT)
    p.poly([(296, 196), (326, 196), (326, 222), (311, 238), (296, 222)], BRASS_LIGHT)
    return p.done()


def vest_adobe():
    p = _vest((92, 58, 40), (36, 24, 20))
    rnd = random.Random(3)
    for r, y in enumerate(range(150, 440, 48)):
        for x0 in (160, 208, 260, 308):
            t = rnd.uniform(0.82, 1.12)
            j = rnd.randint(-3, 3)
            p.box(x0 + j, y, x0 + 42 + j, y + 42, 5, _tone((104, 52, 32), t))
            p.box(x0 + j, y, x0 + 38 + j, y + 37, 5, _tone((178, 96, 58), t))
            p.line([(x0 + 8, y + 9), (x0 + 20, y + 7)], (214, 140, 96), 3)
            p.line([(x0 + 19 + j, y + 38), (x0 + 19 + j, y + 49)], (216, 190, 140), 3)  # stitches
    return p.done()


def _poncho(color, edge, bands):
    p = Pad()
    _hanger(p, half=80)
    left, right, tip = (62, 344), (450, 344), (256, 452)
    body = [(228, 112), (170, 138), (110, 220), left, (150, 420), tip, (362, 420), right, (402, 220), (342, 138), (284, 112), (256, 150)]
    for i in range(26):  # fringe
        t = i / 25
        x = 62 + 388 * t
        y = 344 + (108 - abs(t - 0.5) * 216) * 1.0
        p.line([(x, y - 6), (x + (-3 if i % 2 else 3), y + 30)], edge, 5)
    p.poly(body, color)
    for f, c, w in bands:  # stripes that follow the hem
        a, b = (256 - 194 * f, 130 + 214 * f), (256 + 194 * f, 130 + 214 * f)
        m = (256, 150 + 302 * f)
        p.line([a, ((a[0] + m[0]) / 2 - 6, (a[1] + m[1]) / 2 + 10), m, ((b[0] + m[0]) / 2 + 6, (b[1] + m[1]) / 2 + 10), b], c, w)
    p.poly([(228, 112), (284, 112), (256, 158)], (18, 15, 16))  # the empty neck
    return p


def poncho_striped():
    red, cream = (138, 40, 36), (214, 198, 164)
    return _poncho(red, cream, [(0.42, cream, 20), (0.6, (70, 22, 24), 14), (0.76, cream, 26), (0.92, (70, 22, 24), 12)]).done()


def poncho_ash():
    p = _poncho((112, 110, 110), (150, 146, 142), [(0.62, (78, 76, 78), 14), (0.8, (150, 146, 142), 12), (0.95, (62, 60, 62), 12)])
    fog = Image.new("L", p.im.size, 0)  # smoke: blurred, or it comes out as metal rods
    d = ImageDraw.Draw(fog)
    for x, y in ((118, 210), (396, 200), (340, 120)):
        for i in range(12):
            cx, r = x + 14 * math.sin(i * 0.8), 12 + i * 2.4
            d.ellipse([(cx - r) * K, (y - i * 15 - r) * K, (cx + r) * K, (y - i * 15 + r) * K], fill=130 - i * 8)
    p.im.paste((150, 148, 154), (0, 0), fog.filter(ImageFilter.GaussianBlur(14 * K)))
    rnd = random.Random(5)
    for _ in range(60):
        x, y = rnd.randint(130, 380), rnd.randint(170, 400)
        p.oval(x, y, 3, 2, (190, 186, 180))
    return p.done()


def cape_rubber():
    c = (40, 44, 50)
    p = Pad()
    _hanger(p, half=86)
    p.poly([(226, 108), (164, 138), (120, 250), (84, 430), (170, 452), (256, 444), (342, 452), (428, 430), (392, 250), (348, 138), (286, 108)], c)
    p.poly([(214, 104), (298, 104), (320, 150), (256, 196), (192, 150)], _tone(c, 1.5))  # collar, hood folded back
    p.poly([(230, 108), (282, 108), (256, 146)], (8, 8, 10))
    for x, x1 in ((176, 126), (216, 196), (300, 318), (338, 386)):
        p.line([(x, 170), ((x + x1) / 2 + 4, 300), (x1, 436)], (14, 15, 18), 12)
        p.line([(x + 10, 176), ((x + x1) / 2 + 15, 300), (x1 + 12, 430)], (178, 190, 200), 6)
    p.line([(256, 196), (256, 444)], (12, 12, 14), 5)
    for y in (220, 262, 304):
        p.oval(264, y, 5, 5, (190, 196, 200))
    for x, y in ((112, 462), (180, 474), (262, 466), (344, 476), (404, 462)):  # drops
        p.oval(x, y, 3, 7, (170, 184, 196))
    return p.done()


def _cloak(color, edge):
    """A long open cloak on a hook, its empty hood fallen flat behind the hook."""
    p = Pad()
    p.poly([(196, 170), (206, 104), (256, 62), (306, 104), (316, 170), (256, 206)], _tone(color, 0.75))
    p.poly([(212, 168), (222, 116), (256, 84), (290, 116), (300, 168), (256, 192)], _tone(color, 0.45))
    p.line([(224, 124), (256, 152), (288, 124)], _tone(color, 1.2), 5)
    p.line([(256, 6), (256, 44)], IRON, 9)
    p.d.arc([234 * K, 40 * K, 278 * K, 88 * K], 270, 170, fill=IRON_LIGHT, width=8 * K)
    p.poly([(200, 166), (150, 212), (112, 330), (92, 462), (238, 470), (250, 200)], color)
    p.poly([(312, 166), (362, 212), (400, 330), (420, 462), (274, 470), (262, 200)], _tone(color, 0.86))
    p.poly([(250, 200), (262, 200), (276, 470), (236, 470)], (8, 7, 9))
    _folds(p, (176, 214, 300, 338), 220, 456, color, 1.35)
    p.line([(250, 204), (238, 468)], edge, 5)
    p.line([(262, 204), (274, 468)], edge, 5)
    return p


def cloak_cofradia():
    p = _cloak((46, 42, 52), (30, 27, 34))
    v = (134, 58, 168)
    p.line([(204, 186), (256, 216), (308, 186)], v, 10)
    p.line([(250, 216), (240, 300)], v, 7)
    p.line([(262, 216), (272, 300)], v, 7)
    for x in (240, 272):
        p.poly([(x - 8, 300), (x + 8, 300), (x + 12, 336), (x - 12, 336)], v)
    p.line([(256, 222), (256, 274)], (216, 218, 224), 8)
    p.line([(240, 238), (272, 238)], (216, 218, 224), 8)
    return p.done()


def cloak_waxed():
    c = (112, 76, 44)
    p = _cloak(c, _tone(c, 0.6))
    for y in (226, 262, 298):
        p.box(242, y, 270, y + 8, 3, BRASS_LIGHT)
    return p.done()


def plate_basalt():
    p = Pad()
    _hanger(p, y=84, half=92)
    strap, stone = (112, 66, 38), (74, 74, 80)
    for s in (-1, 1):
        p.line([(256 + s * 78, 116), (256 + s * 74, 176)], _tone(strap, 0.6), 46)
        p.line([(256 + s * 78, 116), (256 + s * 74, 176)], strap, 36)
        for y in (262, 350):  # side straps with buckles
            p.line([(256 + s * 112, y), (256 + s * 160, y + 8)], _tone(strap, 0.8), 22)
            p.box(256 + s * 140 - 12, y - 10, 256 + s * 140 + 12, y + 24, 4, None, IRON_LIGHT, 5)
    body = [(156, 164), (210, 160), (232, 196), (280, 196), (302, 160), (356, 164), (384, 224), (366, 300), (362, 446), (256, 466), (150, 446), (146, 300), (128, 224)]
    p.poly(body, (188, 70, 20))  # the glow between the slabs
    slabs = [[(160, 168), (208, 164), (232, 202), (252, 202), (252, 262), (136, 252), (133, 226)], [(150, 262), (250, 270), (248, 330), (150, 326)],
             [(152, 334), (206, 336), (204, 396), (154, 392)], [(214, 338), (252, 338), (252, 398), (212, 396)], [(154, 400), (252, 406), (252, 460), (154, 442)]]
    for k, pts in enumerate(slabs):
        for s in (-1, 1):
            q = pts if s < 0 else [(512 - x, y) for x, y in pts]
            t = 0.8 + ((k * 3 + (s > 0)) % 4) * 0.12
            p.poly(q, _tone(stone, t * 0.6))
            cx, cy = sum(x for x, _ in q) / len(q), sum(y for _, y in q) / len(q)
            p.poly([(cx + (x - cx) * 0.86, cy + (y - cy) * 0.82 - 3) for x, y in q], _tone(stone, t))
            p.line([(cx - 24, cy - 8), (cx + 4, cy + 4), (cx + 22, cy - 6)], _tone(stone, t * 0.5), 3)
    return p.done()


def vest_fur():
    c = (38, 36, 42)
    p = _vest(c, (12, 10, 12))
    rnd = random.Random(9)
    for y in range(150, 456, 12):  # shaggy locks, hanging down
        for x in list(range(150, 252, 11)) + list(range(264, 366, 11)):
            if y < 236 and abs(x - 256) < 36 - (y - 150) * 0.35:
                continue
            j = rnd.randint(-5, 5)
            p.line([(x + j, y), (x + j + rnd.randint(-7, 7), y + 24)], _tone(c, rnd.uniform(0.5, 2.3)), 4)
    for sx in (-1, 1):  # chains over the shoulders
        for i in range(7):
            x, y = 256 + sx * (48 + i * 10), 118 + i * 9 + (i % 2) * 2
            p.oval(x, y, 9, 6, None, IRON_LIGHT, 4)
    return p.done()


def apron():
    c = (112, 152, 184)
    p = Pad()
    p.line([(256, 6), (256, 34)], IRON, 9)
    p.d.arc([238 * K, 28 * K, 274 * K, 68 * K], 270, 170, fill=IRON_LIGHT, width=6 * K)
    p.line([(204, 150), (232, 90), (256, 62), (280, 90), (308, 150)], _tone(c, 0.8), 11)  # neck strap over the hook
    p.line([(140, 262), (104, 330), (96, 410)], _tone(c, 0.7), 9)
    p.line([(372, 262), (408, 330), (416, 410)], _tone(c, 0.7), 9)
    p.poly([(196, 146), (316, 146), (328, 226), (378, 262), (392, 470), (120, 470), (134, 262), (184, 226)], c)
    p.line([(196, 150), (316, 150)], _tone(c, 1.3), 6)
    p.line([(270, 158), (270, 200)], (236, 236, 230), 13)  # a pen standing in the pocket: white barrel, dark blue cap and clip
    p.line([(270, 158), (270, 180)], (20, 30, 90), 15)
    p.line([(280, 164), (280, 196)], (20, 30, 90), 4)
    p.box(212, 188, 300, 252, 6, _tone(c, 1.12), _tone(c, 0.78), 4)
    p.line([(214, 194), (298, 194)], _tone(c, 1.3), 7)
    p.box(160, 316, 352, 410, 6, _tone(c, 1.1), _tone(c, 0.78), 4)
    p.line([(256, 316), (256, 410)], _tone(c, 0.78), 4)
    p.line([(162, 321), (350, 321)], _tone(c, 1.3), 6)
    for x0, x1 in ((150, 142), (362, 372)):
        p.line([(x0, 284), (x1, 460)], _tone(c, 0.85), 8)
    return p.done()


def vest_rope():
    c = (176, 142, 92)
    p = _vest(_tone(c, 0.5), (30, 24, 18))
    for r, y in enumerate(range(146, 446, 26)):  # braids: slanted strands, the slant turning every row
        for x in list(range(156, 250, 19)) + list(range(268, 360, 19)):
            if y < 230 and abs(x - 256) < 42 - (y - 146) * 0.4:
                continue
            d = 9 if r % 2 else -9
            p.line([(x - d, y), (x + d, y + 20)], _tone(c, 0.6), 15)
            p.line([(x - d, y), (x + d, y + 20)], c, 10)
            p.line([(x - d + 2, y + 2), (x + d - 2, y + 14)], _tone(c, 1.35), 3)
    for x in (170, 200, 230, 282, 312, 342):  # loose ends with a knot
        p.line([(x, 446), (x, 482)], c, 9)
        p.oval(x, 462, 9, 8, _tone(c, 1.2))
    return p.done()


def lace_veil():
    c = (34, 34, 40)
    lace = (112, 112, 122)
    p = Pad()
    p.line([(256, 6), (256, 54)], IRON, 9)
    p.d.arc([232 * K, 46 * K, 280 * K, 100 * K], 270, 170, fill=IRON_LIGHT, width=8 * K)
    body = [(238, 96), (274, 96), (320, 190), (372, 300), (432, 392), (344, 440), (256, 474), (168, 440), (80, 392), (140, 300), (192, 190)]
    p.poly(body, c)
    hem = [(80, 392), (168, 440), (256, 474), (344, 440), (432, 392)]
    for (x0, y0), (x1, y1) in zip(hem, hem[1:]):  # scalloped edge
        for i in range(6):
            t = i / 6
            p.oval(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 13, 13, c, lace, 4)
    for x0, y0, x1, y1 in ((238, 100, 80, 392), (274, 100, 432, 392)):
        for i in range(1, 20):
            t = i / 20
            p.oval(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 8, 8, None, lace, 3)
    for x, y in ((256, 190), (222, 262), (290, 262), (186, 334), (256, 334), (326, 334), (150, 396), (221, 410), (291, 410), (362, 396)):
        for k in range(6):  # lace flowers
            a = k * math.pi / 3
            p.oval(x + 12 * math.cos(a), y + 12 * math.sin(a), 7, 7, None, lace, 3)
        p.oval(x, y, 4, 4, (150, 150, 160))
    _folds(p, (246, 266), 120, 440, (52, 52, 60), 6.0)
    return p.done()


def _coat(color, inside, length=440, flare=1.0, cuff=None, sleeve=390, under=True):
    """An open-necked coat with its empty sleeves hanging straight down."""
    p = Pad()
    _hanger(p)
    hem = 96 * flare
    for s in (-1, 1):  # sleeves
        c = _tone(color, 0.92 if s < 0 else 0.76)
        p.poly([(256 + s * 78, 122), (256 + s * 112, 146), (256 + s * 150, 270), (256 + s * 160, sleeve), (256 + s * 114, sleeve + 6), (256 + s * 100, 250)], c)
        p.poly([(256 + s * 160, sleeve - 16), (256 + s * 114, sleeve - 10), (256 + s * 114, sleeve + 6), (256 + s * 160, sleeve)], cuff or _tone(color, 0.55))
        p.line([(256 + s * 122, 190), (256 + s * 136, sleeve - 30)], _tone(color, 1.25), 5)
    if under:
        p.poly([(212, 112), (300, 112), (262, 250), (250, 250)], inside)
    p.poly([(210, 108), (172, 128), (150, 170), (158, 280), (256 - hem - 4, length), (254, length + 8), (254, 240)], color)
    p.poly([(302, 108), (340, 128), (362, 170), (354, 280), (256 + hem + 4, length), (258, length + 8), (258, 240)], _tone(color, 0.86))
    p.line([(256, 240), (256, length + 6)], _tone(color, 0.4), 5)
    for s in (-1, 1):
        p.line([(256 + s * 98, 180), (256 + s * 92, 300), (256 + s * (hem - 6), length - 6)], _tone(color, 0.5), 6)
    return p


def _lapels(p, color):
    for s in (-1, 1):
        p.poly([(256 + s * 46, 106), (256 + s * 66, 158), (256 + s * 48, 172), (256 + s * 56, 186), (256 + s * 2, 256)], color)
        p.line([(256 + s * 66, 158), (256 + s * 48, 172), (256 + s * 56, 186), (256 + s * 2, 256)], _tone(color, 0.5), 4)


def coat_doctor():
    c = (206, 204, 196)
    p = _coat(c, (40, 40, 44), 466, 1.12)
    _lapels(p, (228, 226, 218))
    for x in (178, 278):
        p.box(x, 330, x + 58, 392, 4, _tone(c, 1.08), _tone(c, 0.55), 4)
    p.line([(200, 340), (196, 290), (212, 262), (230, 290), (226, 340)], (40, 44, 52), 8)  # stethoscope in the pocket
    p.line([(226, 336), (236, 400), (222, 428)], (40, 44, 52), 7)
    p.oval(220, 436, 13, 13, (190, 194, 200), (70, 72, 78), 4)
    p.box(286, 214, 332, 252, 3, _tone(c, 1.08), _tone(c, 0.55), 3)
    for y in (280, 320, 360, 400):
        p.oval(264, y, 5, 5, (120, 116, 108))
    return p.done()


def jacket_fringe():
    c = (152, 98, 52)
    p = _coat(c, (30, 22, 18), 372, 0.98)
    _lapels(p, _tone(c, 1.12))
    for s in (-1, 1):
        for i in range(12):  # fringe from the yoke and along the sleeves
            x = 256 + s * (28 + i * 6.4)
            p.line([(x, 218), (x + (i % 3 - 1) * 2, 276)], _tone(c, 1.3 if i % 2 else 0.6), 4)
        p.line([(256 + s * 22, 216), (256 + s * 104, 212)], _tone(c, 0.5), 6)
        for i in range(17):
            y = 176 + i * 12.5
            x = 256 + s * (118 + i * 2.6)
            p.line([(x, y), (x + s * 30, y + 28)], _tone(c, 1.25 if i % 2 else 0.6), 4)
    for i in range(27):
        x = 160 + i * 7.4
        p.line([(x, 368), (x + (i % 3 - 1) * 2, 418)], _tone(c, 1.25 if i % 2 else 0.6), 4)
    return p.done()


def suit_beekeeper():
    c = (214, 210, 196)
    p = Pad()
    p.line([(256, 0), (256, 14)], IRON, 9)
    p.oval(256, 60, 100, 17, (150, 122, 74))  # straw hat on the hook, veil hanging empty under it
    p.poly([(212, 58), (220, 18), (292, 18), (300, 58)], (184, 152, 96))
    p.poly([(178, 66), (334, 66), (322, 158), (190, 158)], (34, 34, 34))
    for x in range(186, 334, 12):
        p.line([(x, 70), (x + (256 - x) * 0.09, 156)], (92, 92, 88), 2)
    for y in range(78, 156, 12):
        p.line([(182, y), (330, y)], (92, 92, 88), 2)
    for s in (-1, 1):
        p.poly([(256 + s * 60, 160), (256 + s * 96, 172), (256 + s * 136, 280), (256 + s * 142, 352), (256 + s * 104, 356), (256 + s * 84, 260)], _tone(c, 0.86))
        p.line([(256 + s * 142, 344), (256 + s * 104, 348)], (120, 112, 92), 10)
        p.poly([(256 + s * 2, 330), (256 + s * 78, 330), (256 + s * 80, 486), (256 + s * 18, 486)], _tone(c, 0.94))
        p.line([(256 + s * 80, 480), (256 + s * 18, 480)], (120, 112, 92), 10)
        p.line([(256 + s * 48, 350), (256 + s * 50, 470)], _tone(c, 0.65), 6)
    p.poly([(190, 156), (322, 156), (346, 180), (336, 344), (176, 344), (166, 180)], c)
    p.line([(256, 160), (256, 350)], (110, 104, 88), 7)
    p.line([(176, 300), (336, 300)], (150, 142, 118), 9)
    for x in (190, 278):
        p.box(x, 212, x + 46, 256, 4, _tone(c, 1.08), _tone(c, 0.6), 3)
    return p.done()


def vest_tins():
    hide = (104, 74, 50)
    p = _vest(hide, (20, 16, 14))
    for s in (-1, 1):  # a clear vest shape: bound edges, shoulders and arm holes stay free of tins
        k = 1.0 if s < 0 else 0.86
        p.poly([(256 + s * 46, 104), (256 + s * 100, 128), (256 + s * 122, 156), (256 + s * 104, 226), (256 + s * 124, 270), (256 + s * 126, 456), (256 + s * 3, 464), (256 + s * 3, 246)], _tone(hide, k))
        p.line([(256 + s * 46, 106), (256 + s * 4, 246), (256 + s * 4, 460)], _tone(hide, 0.5), 9)
        p.line([(256 + s * 122, 156), (256 + s * 104, 226), (256 + s * 124, 270)], _tone(hide, 0.5), 9)
    metal = [(158, 154, 146), (168, 98, 54), (142, 138, 132), (186, 126, 74)]
    for r, y in enumerate((168, 216, 264, 312, 360, 408)):  # flattened sardine tins, overlapping like scales
        for s in (-1, 1):
            for q in range(2 if r > 1 else 1):
                x = 256 + s * ((76 if r == 0 else 70) if r < 2 else 36 + q * 54)
                c = metal[(r * 3 + q + (s > 0) * 2) % 4]
                p.box(x - 27, y + 3, x + 27, y + 49, 12, _tone(c, 0.35))
                p.box(x - 27, y, x + 26, y + 45, 12, c, _tone(c, 1.35), 3)
                p.box(x - 18, y + 9, x + 17, y + 36, 7, _tone(c, 0.82), _tone(c, 0.55), 2)
                p.line([(x - 23, y + 2), (x - 23, y - 7)], (210, 204, 194), 3)  # wire
                p.line([(x + 22, y + 2), (x + 22, y - 7)], (210, 204, 194), 3)
    return p.done()


def bib_overalls(c=(214, 172, 40), done=True):
    p = Pad()
    _hanger(p, half=80)
    for s in (-1, 1):
        p.line([(256 + s * 46, 104), (256 + s * 44, 176)], _tone(c, 0.8), 17)
        p.poly([(256 + s * 2, 330), (256 + s * 84, 300), (256 + s * 92, 486), (256 + s * 16, 486)], _tone(c, 0.95 if s < 0 else 0.8))
        p.line([(256 + s * 58, 340), (256 + s * 60, 474)], _tone(c, 1.35), 6)
        p.line([(256 + s * 34, 350), (256 + s * 38, 474)], _tone(c, 0.55), 7)
        p.line([(256 + s * 92, 480), (256 + s * 16, 480)], _tone(c, 0.6), 9)
    p.poly([(204, 170), (308, 170), (322, 244), (342, 280), (342, 344), (256, 356), (170, 344), (170, 280), (190, 244)], c)
    p.line([(204, 172), (308, 172)], _tone(c, 1.35), 7)
    p.box(220, 196, 292, 246, 5, _tone(c, 1.12), _tone(c, 0.55), 4)
    p.line([(172, 284), (340, 284)], _tone(c, 0.55), 6)
    p.line([(256, 290), (256, 356)], _tone(c, 0.5), 5)
    for s in (-1, 1):
        p.box(256 + s * 44 - 11, 168, 256 + s * 44 + 11, 188, 3, (196, 196, 190), (80, 78, 72), 3)
        p.line([(256 + s * 72, 300), (256 + s * 46, 326)], _tone(c, 0.5), 6)
    return p.done() if done else p


def vest_safety():
    c = (232, 92, 26)
    p = _vest(c, (24, 18, 16))
    silver = (206, 210, 212)
    for y in (300, 372):
        for a, b in ((160, 252), (260, 352)):
            p.line([(a, y), (b, y)], (222, 220, 60), 34)
            p.line([(a, y), (b, y)], silver, 20)
    for s in (-1, 1):
        p.line([(256 + s * 66, 132), (256 + s * 66, 284)], (222, 220, 60), 30)
        p.line([(256 + s * 66, 132), (256 + s * 66, 284)], silver, 17)
    p.line([(256, 238), (256, 450)], (40, 26, 20), 6)
    return p.done()


def jacket_bolero():
    c, silver = (52, 50, 62), (206, 208, 216)
    p = _coat(c, (96, 24, 28), 430, 1.04, None, 424)
    p.poly([(214, 110), (298, 110), (280, 428), (232, 428)], (20, 16, 18))  # open front, nothing inside
    for s in (-1, 1):
        for i in range(13):  # silver embroidery down both edges
            y = 136 + i * 22
            p.oval(256 + s * (56 - i * 1.4), y, 10, 9, None, silver, 4)
            p.oval(256 + s * (74 - i * 1.4), y + 10, 5, 5, silver)
        p.line([(256 + s * 44, 112), (256 + s * 26, 426)], silver, 5)
        for i in range(4):  # silver buttons
            p.oval(256 + s * 36, 250 + i * 44, 8, 8, silver, (110, 110, 118), 3)
        for i in range(4):  # shoulder and cuff
            p.oval(256 + s * (100 + i * 7), 146 + i * 20, 8, 8, None, silver, 3)
            p.oval(256 + s * 137, 404 - i * 19, 9, 8, None, silver, 3)
        p.line([(256 + s * 114, 420), (256 + s * 160, 416)], silver, 6)
    return p.done()


def coat_frost():
    c, wool, ice = (62, 92, 66), (208, 200, 180), (206, 226, 238)
    p = _coat(c, wool, 440, 1.1, wool)
    rnd = random.Random(4)
    for s in (-1, 1):  # fleece collar
        for i in range(12):
            for _ in range(3):
                p.oval(256 + s * (52 - i * 3.6) + rnd.randint(-9, 9), 112 + i * 11 + rnd.randint(-5, 5), 11, 10, _tone(wool, rnd.uniform(0.75, 1.1)))
    for y in (280, 326, 372):
        p.line([(238, y), (274, y)], (110, 72, 40), 11)  # toggles
    for x in (172, 282):
        p.box(x, 340, x + 56, 396, 5, _tone(c, 1.15), _tone(c, 0.5), 4)
    for s in (-1, 1):  # frost on the shoulders, icicles at the hems
        for _ in range(45):
            t = rnd.random()
            p.oval(256 + s * (60 + 70 * t), 128 + 62 * t + rnd.randint(-4, 24), 4, 3, ice)
    for i in range(16):
        x = 156 + i * 13
        p.poly([(x - 5, 440), (x + 5, 440), (x, 456 + (i * 7) % 24)], ice)
    return p.done()


def wetsuit():
    c, blue = (46, 50, 58), (52, 128, 190)
    p = Pad()
    _hanger(p, half=74)
    for s in (-1, 1):
        p.poly([(256 + s * 60, 116), (256 + s * 92, 138), (256 + s * 122, 250), (256 + s * 132, 340), (256 + s * 100, 344), (256 + s * 80, 240)], _tone(c, 0.95))
        p.line([(256 + s * 98, 160), (256 + s * 114, 332)], blue, 9)
        p.poly([(256 + s * 1, 320), (256 + s * 72, 300), (256 + s * 74, 400), (256 + s * 62, 490), (256 + s * 22, 490)], _tone(c, 0.95))
        p.line([(256 + s * 64, 306), (256 + s * 66, 400), (256 + s * 56, 484)], blue, 9)
        p.line([(256 + s * 40, 330), (256 + s * 40, 470)], (120, 128, 140), 5)
    p.poly([(222, 100), (290, 100), (346, 136), (326, 240), (330, 318), (256, 338), (182, 318), (186, 240), (166, 136)], c)
    p.poly([(228, 96), (284, 96), (276, 128), (236, 128)], (14, 14, 16))
    p.line([(228, 98), (236, 128), (276, 128), (284, 98)], (110, 116, 126), 7)
    p.line([(256, 130), (256, 270)], (176, 182, 190), 5)
    for s in (-1, 1):
        p.line([(256 + s * 62, 130), (256 + s * 46, 220), (256 + s * 62, 312)], blue, 11)
        p.line([(256 + s * 24, 150), (256 + s * 22, 240)], (112, 120, 132), 5)
    return p.done()


def costume_mascarada():
    p = Pad()
    _hanger(p, y=76, half=70)
    red, yellow, green, blue = (184, 44, 40), (222, 176, 48), (52, 134, 76), (50, 92, 168)
    for s in (-1, 1):  # empty puffed sleeves with ribbons
        p.poly([(256 + s * 50, 112), (256 + s * 104, 122), (256 + s * 132, 176), (256 + s * 156, 280), (256 + s * 164, 336), (256 + s * 114, 342), (256 + s * 90, 230)], blue)
        p.oval(256 + s * 96, 154, 34, 36, _tone(blue, 1.25))
        p.line([(256 + s * 166, 332), (256 + s * 112, 340)], yellow, 15)
        p.line([(256 + s * 134, 232), (256 + s * 98, 244)], yellow, 9)
        for i, c in enumerate((red, yellow, green)):
            p.line([(256 + s * (124 + i * 14), 340), (256 + s * (120 + i * 17), 402 + i * 7)], c, 8)
    p.poly([(202, 112), (310, 112), (334, 244), (424, 488), (88, 488), (178, 244)], red)
    for i, c in enumerate((yellow, green, blue, yellow)):  # flounces
        y = 298 + i * 48
        w = 78 + (y - 244) * 0.37
        p.line([(256 - w, y), (256 + w, y)], c, 20)
        for k in range(int(w * 2 / 24) + 1):
            p.oval(256 - w + 6 + k * 24, y + 11, 12, 9, _tone(c, 0.8))
    p.line([(180, 246), (332, 246)], yellow, 13)
    p.line([(256, 140), (256, 240)], yellow, 9)
    for y in (160, 188, 216):
        p.oval(256, y, 11, 11, green, yellow, 4)
    for i in range(8):  # collar ruffle round an empty neck
        a = math.pi * i / 7
        p.oval(256 - 56 * math.cos(a), 114 + 24 * math.sin(a), 15, 14, (226, 214, 190) if i % 2 else yellow)
    p.oval(256, 110, 36, 14, (14, 10, 12))
    return p.done()


def plate_leather():
    c = (134, 80, 42)
    p = Pad()
    p.line([(256, 6), (256, 44)], IRON, 9)
    p.d.arc([234 * K, 40 * K, 278 * K, 88 * K], 270, 170, fill=IRON_LIGHT, width=8 * K)
    for s in (-1, 1):
        p.line([(256 + s * 4, 84), (256 + s * 84, 150)], _tone(c, 0.6), 30)
        p.line([(256 + s * 4, 84), (256 + s * 84, 150)], _tone(c, 0.95), 20)
        p.box(256 + s * 58 - 13, 118, 256 + s * 58 + 13, 142, 4, None, BRASS_LIGHT, 5)
        for y in (250, 330):  # side straps with buckles
            p.line([(256 + s * 120, y), (256 + s * 168, y + 12)], _tone(c, 0.7), 18)
            p.box(256 + s * 148 - 11, y - 6, 256 + s * 148 + 11, y + 24, 4, None, BRASS_LIGHT, 5)
    body = [(152, 142), (206, 134), (256, 186), (306, 134), (360, 142), (382, 220), (368, 340), (346, 440), (166, 440), (144, 340), (130, 220)]
    p.poly(body, _tone(c, 0.5))
    p.poly([(256 + (x - 256) * 0.95, 290 + (y - 290) * 0.96) for x, y in body], c)
    p.line([(256, 196), (256, 432)], _tone(c, 0.5), 7)
    p.line([(264, 200), (264, 430)], _tone(c, 1.4), 4)
    for s in (-1, 1):
        p.line([(256 + s * 22, 250), (256 + s * 70, 274), (256 + s * 114, 240)], _tone(c, 0.5), 7)
        p.line([(256 + s * 22, 258), (256 + s * 70, 282), (256 + s * 114, 248)], _tone(c, 1.4), 4)
    for y in (330, 384):
        p.line([(146, y), (366, y)], _tone(c, 0.55), 6)
    for x, y in ((160, 160), (352, 160), (146, 220), (366, 220), (152, 310), (360, 310), (166, 362), (346, 362), (174, 424), (338, 424)):
        p.oval(x, y, 6, 6, BRASS_LIGHT, BRASS_DARK, 2)
    return p.done()


def robe_monk():
    c, cord = (112, 76, 50), (222, 212, 184)
    p = _coat(c, _tone(c, 0.35), 480, 1.2, None, 372, under=False)
    p.poly([(206, 112), (306, 112), (340, 440), (354, 484), (158, 484), (172, 440)], c)
    p.poly([(178, 118), (212, 96), (300, 96), (334, 118), (320, 170), (256, 206), (192, 170)], _tone(c, 1.2))  # hood fallen back
    p.poly([(216, 104), (296, 104), (282, 146), (256, 160), (230, 146)], _tone(c, 0.3))
    _folds(p, (196, 228, 284, 312), 330, 474, c, 1.25)
    p.line([(172, 306), (256, 314), (340, 306)], _tone(cord, 0.6), 17)
    p.line([(172, 304), (256, 312), (340, 304)], cord, 11)
    for x, y in ((226, 446), (244, 420)):
        p.line([(236, 314), (x, y)], cord, 9)
        for k in (0.45, 0.65, 0.85):  # the three knots
            p.oval(236 + (x - 236) * k, 314 + (y - 314) * k, 9, 8, _tone(cord, 0.85), _tone(cord, 0.5), 2)
    return p.done()


def vest_tactical():
    c = (62, 66, 68)
    p = Pad()
    _hanger(p, half=80)
    for s in (-1, 1):
        p.line([(256 + s * 62, 112), (256 + s * 66, 190)], _tone(c, 0.8), 40)
        p.box(256 + s * 65 - 17, 150, 256 + s * 65 + 17, 168, 3, (30, 32, 34), (130, 134, 138), 3)
    p.poly([(182, 172), (330, 172), (362, 214), (362, 440), (150, 440), (150, 214)], c)
    p.box(188, 188, 324, 250, 6, _tone(c, 1.35), _tone(c, 0.5), 4)
    p.box(206, 202, 306, 234, 3, (28, 30, 32))
    for y in (262, 276):
        p.line([(158, y), (354, y)], _tone(c, 1.5), 6)
    for i in range(3):  # magazine pouches
        x = 160 + i * 66
        p.box(x, 296, x + 58, 376, 6, _tone(c, 1.25), _tone(c, 0.45), 4)
        p.box(x - 2, 290, x + 60, 322, 6, _tone(c, 1.5), _tone(c, 0.45), 4)
        p.oval(x + 29, 314, 4, 4, (170, 174, 178))
    for x in (160, 262):
        p.box(x, 388, x + 90, 432, 6, _tone(c, 1.2), _tone(c, 0.45), 4)
        p.line([(x + 6, 402), (x + 84, 402)], _tone(c, 0.5), 4)
    return p.done()


def shirt_chain():
    p = Pad()
    _hanger(p)
    link = (150, 150, 158)
    shape = [(208, 108), (170, 126), (116, 160), (84, 262), (138, 282), (160, 220), (152, 410), (360, 410), (352, 220), (374, 282), (428, 262), (396, 160), (342, 126), (304, 108), (286, 150), (226, 150)]
    p.poly(shape, (30, 30, 34))
    mask = Image.new("L", p.im.size, 0)
    ImageDraw.Draw(mask).polygon(_xy(shape), fill=255)
    mail = p.im.copy()
    d = ImageDraw.Draw(mail)
    for r, y in enumerate(range(104, 416, 7)):  # fine mail, shaded like cloth so it does not come out as a print
        for x in range(80 + (r % 2) * 5, 440, 10):
            t = 0.62 + 0.3 * math.sin(x / 17 + y / 90) - (0.18 if x > 256 else 0)
            d.arc([(x - 6) * K, (y - 5) * K, (x + 6) * K, (y + 6) * K], 0, 200, fill=_tone(link, t), width=3 * K)
    p.im.paste(mail, (0, 0), mask)

    def chain(pts, n):  # heavy gate chain: links flat and edge-on by turns
        seg = [math.dist(u, v) for u, v in zip(pts, pts[1:])]
        for i in range(n):
            t = sum(seg) * i / (n - 1)
            for (u, v), l in zip(zip(pts, pts[1:]), seg):
                if t <= l + 0.01:
                    break
                t -= l
            x, y = u[0] + (v[0] - u[0]) * t / l, u[1] + (v[1] - u[1]) * t / l
            dx, dy = (v[0] - u[0]) / l * 13, (v[1] - u[1]) / l * 13
            if i % 2:
                p.line([(x - dx, y - dy), (x + dx, y + dy)], (92, 88, 90), 9)
            else:
                p.line([(x - dx, y - dy), (x + dx, y + dy)], (24, 22, 24), 25)
                p.line([(x - dx, y - dy), (x + dx, y + dy)], (188, 184, 186), 21)
                p.line([(x - dx * 0.8, y - dy * 0.8), (x + dx * 0.8, y + dy * 0.8)], (34, 32, 36), 8)

    chain([(166, 134), (214, 236), (256, 286)], 11)
    chain([(346, 134), (298, 236), (256, 286)], 11)
    chain([(154, 372), (256, 390), (358, 372)], 13)
    p.box(228, 288, 284, 344, 6, (150, 104, 48), (214, 172, 92), 5)  # the padlock of the gate
    p.d.arc([238 * K, 258 * K, 274 * K, 316 * K], 180, 360, fill=(190, 190, 196), width=8 * K)
    p.oval(256, 312, 7, 8, INK)
    p.line([(256, 314), (256, 328)], INK, 6)
    return p.done()


def chasuble():
    c, gold, gold_dark = (232, 226, 208), (216, 172, 74), (140, 98, 34)
    p = Pad()
    _hanger(p, half=88)
    p.poly([(224, 110), (160, 140), (92, 290), (104, 400), (172, 468), (256, 482), (340, 468), (408, 400), (420, 290), (352, 140), (288, 110), (256, 146)], c)
    rim = [(160, 142), (94, 290), (106, 400), (174, 466), (256, 480), (338, 466), (406, 400), (418, 290), (352, 142)]
    p.line(rim, gold, 13)
    for x, x1 in ((178, 142), (206, 186), (306, 326), (334, 370)):  # soft folds: dark ones come out as ribbons
        p.line([(x, 200), (x1, 440)], (206, 198, 178), 8)
    p.line([(256, 150), (256, 474)], gold_dark, 50)
    p.line([(256, 150), (256, 474)], gold, 42)
    p.line([(160, 148), (256, 246), (352, 148)], gold_dark, 34)
    p.line([(160, 148), (256, 246), (352, 148)], gold, 27)
    for y in range(290, 470, 34):
        p.oval(256, y, 11, 11, None, gold_dark, 4)
    p.oval(256, 238, 38, 38, (244, 238, 220), gold_dark, 5)
    p.line([(256, 212), (256, 264)], (150, 36, 34), 11)
    p.line([(236, 230), (276, 230)], (150, 36, 34), 11)
    p.poly([(224, 108), (288, 108), (256, 144)], (20, 16, 16))
    return p.done()


def cassock():
    c = (52, 52, 58)
    p = _coat(c, INK, 482, 1.18, (222, 220, 212), under=False)
    p.poly([(210, 108), (302, 108), (300, 300), (212, 300)], c)
    p.box(222, 98, 290, 124, 5, (34, 34, 38))
    p.box(242, 98, 270, 124, 2, (232, 230, 222))  # the white collar
    p.line([(256, 126), (256, 480)], (18, 18, 20), 5)
    for y in range(142, 470, 21):
        p.oval(263, y, 4, 4, (150, 150, 156))
    for x, y, w, h, t in ((176, 300, 50, 54, (104, 84, 66)), (288, 366, 58, 50, (84, 96, 112)), (182, 408, 44, 40, (122, 108, 88)), (292, 196, 40, 42, (96, 74, 62))):
        p.box(x, y, x + w, y + h, 3, t, _tone(t, 0.55), 4)  # patches, a few stitches inside the edge
        for i in range(4):
            xx, yy = x + 9 + i * (w - 18) / 3, y + 9 + i * (h - 18) / 3
            for q in ([(xx - 3, y + 8), (xx + 3, y + 8)], [(xx - 3, y + h - 8), (xx + 3, y + h - 8)], [(x + 8, yy - 3), (x + 8, yy + 3)], [(x + w - 8, yy - 3), (x + w - 8, yy + 3)]):
                p.line(q, _tone(t, 1.6), 3)
    return p.done()


def vest_cowhide():
    c = (142, 88, 46)
    p = _vest(c, (40, 26, 18))
    for s in (-1, 1):
        k = 1.0 if s < 0 else 0.86
        p.line([(256 + s * 42, 114), (256 + s * 3, 236), (256 + s * 3, 446)], _tone(c, 0.55), 9)
        for i in range(13):  # rough stitching
            y = 246 + i * 15.5
            p.line([(256 + s * 12, y), (256 + s * 22, y + 7)], (222, 194, 146), 4)
        p.box(256 + s * 58 - 34, 330, 256 + s * 58 + 34, 392, 5, _tone(c, 1.15 * k), _tone(c, 0.5), 4)
        p.poly([(256 + s * 58 - 36, 326), (256 + s * 58 + 36, 326), (256 + s * 58 + 30, 350), (256 + s * 58, 360), (256 + s * 58 - 30, 350)], _tone(c, 1.3 * k))
        p.oval(256 + s * 58, 348, 5, 5, BRASS_LIGHT)
        p.line([(256 + s * 98, 170), (256 + s * 90, 260), (256 + s * 104, 430)], _tone(c, 0.6), 6)
    for y in (270, 312):
        p.line([(236, y), (278, y + 6)], (90, 54, 30), 9)
    return p.done()


def shirt_cotton():
    c = (220, 208, 176)
    p = _coat(c, (60, 50, 40), 424, 1.02, None, 384, under=False)
    p.poly([(210, 108), (302, 108), (304, 300), (208, 300)], c)
    p.poly([(224, 106), (288, 106), (262, 222), (250, 222)], (58, 48, 38))  # open neck with a cord
    p.poly([(206, 104), (228, 102), (252, 200), (228, 178)], _tone(c, 1.1))
    p.poly([(306, 104), (284, 102), (260, 200), (284, 178)], _tone(c, 1.0))
    for y in (156, 180, 204):
        p.line([(238, y), (274, y + 10)], (120, 88, 54), 4)
        p.line([(274, y), (238, y + 10)], (120, 88, 54), 4)
    p.line([(256, 222), (256, 424)], c, 9)
    _folds(p, (190, 226, 286, 318), 270, 414, c, 1.08)
    return p.done()


def jacket_wind():
    c = (44, 152, 160)
    p = _coat(c, (20, 40, 46), 402, 1.0, (34, 70, 84), 390, under=False)
    p.poly([(210, 108), (302, 108), (304, 300), (208, 300)], c)
    p.poly([(204, 112), (218, 84), (294, 84), (308, 112), (284, 150), (256, 162), (228, 150)], _tone(c, 1.2))  # stand-up hood collar
    p.poly([(220, 96), (292, 96), (278, 132), (256, 142), (234, 132)], (16, 34, 40))
    p.poly([(156, 212), (356, 212), (354, 250), (158, 250)], (224, 222, 206))  # a light band across the chest
    p.line([(256, 150), (256, 400)], (190, 196, 200), 7)
    p.line([(160, 398), (352, 398)], (34, 70, 84), 15)
    for s in (-1, 1):
        p.line([(256 + s * 72, 300), (256 + s * 44, 352)], (24, 84, 92), 7)
        p.line([(256 + s * 20, 146), (256 + s * 22, 196)], (232, 232, 224), 4)
    return p.done()


def cloak_procession():
    c, gold = (104, 42, 142), (218, 174, 76)
    p = _cloak(c, gold)
    for a, b in (((250, 202), (237, 468)), ((262, 202), (275, 468)), ((92, 460), (236, 470)), ((276, 470), (420, 460))):
        p.line([a, b], gold, 13)
    for s in (-1, 1):  # gold scrolls along the edges, tassels at the neck
        for i in range(8):
            p.oval(256 + s * (30 + i * 1.6), 232 + i * 31, 8, 10, None, gold, 4)
        p.line([(256 + s * 8, 206), (256 + s * 40, 178)], gold, 9)
        p.line([(256 + s * 8, 208), (256 + s * 12, 262)], gold, 6)
        p.poly([(256 + s * 12 - 9, 292), (256 + s * 12 + 9, 292), (256 + s * 12, 258)], gold)
    p.oval(256, 206, 14, 14, gold, BRASS_DARK, 4)
    return p.done()


def tunic_sack():
    c = (168, 130, 82)
    p = Pad()
    _hanger(p, half=92)
    p.poly([(150, 128), (362, 128), (372, 210), (360, 236), (376, 462), (136, 462), (152, 236), (140, 210)], c)
    p.poly([(214, 122), (298, 122), (280, 160), (256, 168), (232, 160)], (24, 18, 14))
    rnd = random.Random(2)
    for _ in range(2600):  # rough cloth: short loose threads, a drawn grid comes out as a net
        x, y = rnd.randint(150, 360), rnd.randint(140, 458)
        p.line([(x, y), (x + rnd.choice((0, 7)), y + rnd.choice((0, 7)))], _tone(c, rnd.uniform(0.75, 1.2)), 1)
    for s in (-1, 1):  # holes cut for the arms
        p.oval(256 + s * 88, 204, 23, 42, _tone(c, 0.6))
        p.oval(256 + s * 88, 204, 17, 36, (16, 12, 10))
        for i in range(8):  # frayed edge
            t = i * math.pi / 4
            p.line([(256 + s * 88 + 19 * math.cos(t), 204 + 38 * math.sin(t)), (256 + s * 88 + 28 * math.cos(t), 204 + 48 * math.sin(t))], _tone(c, 1.2), 3)
    green = (52, 74, 50)  # a faded coffee branch, no words
    p.line([(256, 262), (250, 390)], green, 8)
    for x, y, k in ((226, 300, -1), (282, 292, 1), (222, 346, -1), (284, 340, 1)):
        p.poly([(252, y + 14), (x, y - 8), (x + k * 26, y), (x + k * 2, y + 18)], green)
    for x, y in ((240, 372), (262, 366), (250, 386), (236, 390), (266, 386)):
        p.oval(x, y, 9, 9, (138, 44, 34))
    for i in range(24):
        x = 142 + i * 10
        p.line([(x, 460), (x + (i % 3 - 1) * 4, 474 + (i * 5) % 12)], _tone(c, 0.9), 4)
    return p.done()


def jacket_denim():
    c, thread = (62, 98, 152), (206, 150, 82)
    p = _coat(c, (36, 40, 52), 388, 0.98, _tone(c, 1.2), 384, under=False)
    p.poly([(210, 108), (302, 108), (304, 300), (208, 300)], c)
    p.poly([(222, 102), (290, 102), (256, 150)], (28, 30, 38))
    for s in (-1, 1):
        p.poly([(256 + s * 34, 98), (256 + s * 70, 122), (256 + s * 50, 176), (256 + s * 4, 148)], _tone(c, 1.25))
        p.line([(256 + s * 98, 206), (256 + s * 6, 206)], thread, 4)
        p.box(256 + s * 52 - 29, 210, 256 + s * 52 + 29, 266, 4, _tone(c, 1.1), thread, 3)
        p.poly([(256 + s * 52 - 32, 208), (256 + s * 52 + 32, 208), (256 + s * 52 + 28, 226), (256 + s * 52, 240), (256 + s * 52 - 28, 226)], _tone(c, 1.35))
        p.oval(256 + s * 52, 228, 5, 5, BRASS_LIGHT)
        p.line([(256 + s * 30, 270), (256 + s * 22, 364)], thread, 3)
        p.line([(256 + s * 76, 270), (256 + s * 70, 364)], thread, 3)
    p.line([(256, 150), (256, 386)], _tone(c, 0.5), 6)
    p.line([(160, 378), (352, 378)], _tone(c, 1.2), 24)
    for y in (180, 226, 272, 318, 378):
        p.oval(265, y, 6, 6, BRASS_LIGHT, BRASS_DARK, 2)
    return p.done()


def overalls_ice():
    c = (46, 74, 132)
    p = Pad()
    _hanger(p, half=78)
    for s in (-1, 1):
        p.poly([(256 + s * 62, 114), (256 + s * 96, 134), (256 + s * 128, 250), (256 + s * 138, 330), (256 + s * 98, 336), (256 + s * 82, 240)], _tone(c, 0.9))
        p.line([(256 + s * 138, 324), (256 + s * 98, 330)], _tone(c, 1.35), 13)
        p.poly([(256 + s * 1, 320), (256 + s * 82, 300), (256 + s * 88, 488), (256 + s * 18, 488)], _tone(c, 0.95 if s < 0 else 0.82))
        p.line([(256 + s * 52, 340), (256 + s * 54, 476)], _tone(c, 0.5), 7)
        p.line([(256 + s * 88, 482), (256 + s * 18, 482)], _tone(c, 1.35), 10)
    p.poly([(218, 104), (294, 104), (350, 132), (334, 250), (338, 324), (256, 338), (174, 324), (178, 250), (162, 132)], c)
    p.poly([(222, 102), (290, 102), (256, 148)], (18, 22, 34))
    for s in (-1, 1):
        p.poly([(256 + s * 36, 98), (256 + s * 64, 120), (256 + s * 44, 168), (256 + s * 3, 148)], _tone(c, 1.3))
        p.box(256 + s * 46 - 24, 188, 256 + s * 46 + 24, 238, 4, _tone(c, 1.15), _tone(c, 0.5), 4)
    p.line([(256, 150), (256, 330)], (180, 184, 190), 5)
    p.box(196, 176, 232, 190, 2, (230, 190, 60))  # a yellow badge
    p.line([(172, 284), (340, 284)], (124, 78, 42), 25)  # tool belt
    p.box(240, 268, 272, 300, 4, None, BRASS_LIGHT, 6)
    for x in (178, 296):
        p.box(x, 288, x + 40, 344, 6, (146, 92, 50), (76, 46, 26), 4)
    p.line([(190, 290), (186, 250)], (200, 52, 40), 11)  # pliers and a screwdriver
    p.line([(204, 290), (208, 250)], (200, 52, 40), 11)
    p.line([(316, 290), (316, 246)], (232, 184, 50), 13)
    return p.done()


def coat_trench():
    c = (184, 152, 104)
    p = _coat(c, (54, 42, 32), 484, 1.24, _tone(c, 0.8), 384)
    _lapels(p, _tone(c, 1.15))
    for s in (-1, 1):
        p.poly([(256 + s * 48, 104), (256 + s * 84, 118), (256 + s * 70, 150), (256 + s * 40, 136)], _tone(c, 1.25))
        p.line([(256 + s * 74, 126), (256 + s * 108, 142)], _tone(c, 0.65), 12)  # shoulder straps
        for y in (222, 266, 360, 404):
            p.oval(256 + s * 24, y, 7, 7, (84, 54, 32), (40, 26, 18), 2)
        p.line([(256 + s * 78, 366), (256 + s * 58, 414)], _tone(c, 0.55), 7)
        p.line([(256 + s * 150, 352), (256 + s * 112, 356)], _tone(c, 0.6), 9)
    p.line([(160, 308), (352, 308)], _tone(c, 0.5), 27)  # belt, its loose end hanging
    p.line([(160, 308), (352, 308)], _tone(c, 0.9), 20)
    p.box(240, 290, 276, 326, 4, None, (92, 58, 34), 7)
    p.line([(286, 314), (304, 378)], _tone(c, 0.85), 16)
    return p.done()


def coat_fire():
    c, lime, silver = (52, 50, 54), (222, 226, 50), (214, 216, 218)
    p = _coat(c, (90, 40, 30), 446, 1.1, (30, 30, 32), 388, under=False)
    p.poly([(210, 108), (302, 108), (304, 300), (208, 300)], c)
    p.poly([(206, 110), (222, 86), (290, 86), (306, 110), (282, 148), (256, 156), (230, 148)], (128, 46, 32))
    p.poly([(224, 98), (288, 98), (256, 136)], (24, 18, 18))
    for y in (232, 404):
        p.line([(162, y), (350, y)], lime, 34)
        p.line([(162, y), (350, y)], silver, 14)
    for s in (-1, 1):
        a, b = (256 + s * 148, 330), (256 + s * 108, 334)
        p.line([a, b], lime, 32)
        p.line([a, b], silver, 13)
        p.box(256 + s * 60 - 30, 318, 256 + s * 60 + 30, 376, 5, _tone(c, 1.35), _tone(c, 0.5), 4)
    p.line([(256, 152), (256, 446)], (18, 18, 20), 7)
    for y in (184, 276, 350):  # metal clasps
        p.line([(236, y), (276, y)], silver, 11)
    return p.done()


SKETCHES = {"domino": domino, "ace": ace, "horseshoe": horseshoe, "nail": nail, "keys": keys, "radio": radio, "cowbell": cowbell, "spur": spur,
            "handbell": handbell, "chalk": chalk, "bulb": bulb, "cartridge": cartridge, "brush": brush, "candy": candy,
            "mallet": mallet, "gourd": gourd, "splinter": splinter, "dark_cowbell": dark_cowbell,
            "scale": scale, "tuft": tuft, "knots": knots, "well_shaft": well_shaft, "stove_monster": stove_monster, "land_map": land_map,
            "vest_quilted": vest_quilted, "vest_adobe": vest_adobe, "poncho_striped": poncho_striped, "poncho_ash": poncho_ash,
            "cape_rubber": cape_rubber, "cloak_cofradia": cloak_cofradia, "cloak_waxed": cloak_waxed, "plate_basalt": plate_basalt, "vest_fur": vest_fur,
            "apron": apron, "vest_rope": vest_rope, "lace_veil": lace_veil, "coat_doctor": coat_doctor, "jacket_fringe": jacket_fringe,
            "suit_beekeeper": suit_beekeeper, "vest_tins": vest_tins, "bib_overalls": bib_overalls, "vest_safety": vest_safety,
            "jacket_bolero": jacket_bolero, "coat_frost": coat_frost, "wetsuit": wetsuit, "costume_mascarada": costume_mascarada,
            "plate_leather": plate_leather, "robe_monk": robe_monk, "vest_tactical": vest_tactical, "shirt_chain": shirt_chain,
            "chasuble": chasuble, "cassock": cassock, "vest_cowhide": vest_cowhide,
            "shirt_cotton": shirt_cotton, "jacket_wind": jacket_wind, "cloak_procession": cloak_procession, "tunic_sack": tunic_sack,
            "jacket_denim": jacket_denim, "overalls_ice": overalls_ice, "coat_trench": coat_trench, "coat_fire": coat_fire}



def all_sketches():
    """These, the weapons (weapon_sketches.py), the accessories (accessory_sketches.py), the Pulpería's goods (consumable_sketches.py) and the scenes (scene_sketches.py)."""
    import accessory_sketches
    import consumable_sketches
    import scene_sketches
    import weapon_sketches

    return {**SKETCHES, **weapon_sketches.SKETCHES, **accessory_sketches.SKETCHES, **consumable_sketches.SKETCHES, **scene_sketches.SKETCHES}


if __name__ == "__main__":
    from item_sketches import all_sketches as every  # the weapons and accessories import this file by name

    found = every()
    sheet = Image.new("RGB", (12 * 260, -(-len(found) // 12) * 260))
    for i, f in enumerate(found.values()):
        im = f()
        im.thumbnail((256, 256))
        sheet.paste(im, ((i % 12) * 260, (i // 12) * 260))
    sheet.save(sys.argv[1])
