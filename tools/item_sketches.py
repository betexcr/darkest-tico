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
        self.d.line(_xy(pts), fill=fill, width=w * K, joint="curve")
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


SKETCHES = {"domino": domino, "ace": ace, "horseshoe": horseshoe, "nail": nail, "keys": keys, "radio": radio, "cowbell": cowbell, "spur": spur,
            "handbell": handbell, "chalk": chalk, "bulb": bulb, "cartridge": cartridge, "brush": brush, "candy": candy,
            "mallet": mallet, "gourd": gourd, "splinter": splinter, "dark_cowbell": dark_cowbell,
            "scale": scale, "tuft": tuft, "knots": knots, "well_shaft": well_shaft, "stove_monster": stove_monster, "land_map": land_map}


if __name__ == "__main__":
    sheet = Image.new("RGB", (4 * 260, -(-len(SKETCHES) // 4) * 260))
    for i, f in enumerate(SKETCHES.values()):
        sheet.paste(f().resize((256, 256)), ((i % 4) * 260, (i // 4) * 260))
    sheet.save(sys.argv[1])
