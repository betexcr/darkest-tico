#!/usr/bin/env python3
"""Rough drawings of simple objects that the image model gets wrong from words alone (a domino, a playing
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


SKETCHES = {"domino": domino, "ace": ace, "horseshoe": horseshoe, "nail": nail, "keys": keys, "radio": radio, "cowbell": cowbell, "spur": spur,
            "handbell": handbell, "chalk": chalk, "bulb": bulb, "cartridge": cartridge, "brush": brush, "candy": candy,
            "mallet": mallet, "gourd": gourd, "splinter": splinter, "dark_cowbell": dark_cowbell}


if __name__ == "__main__":
    sheet = Image.new("RGB", (4 * 260, -(-len(SKETCHES) // 4) * 260))
    for i, f in enumerate(SKETCHES.values()):
        sheet.paste(f().resize((256, 256)), ((i % 4) * 260, (i // 4) * 260))
    sheet.save(sys.argv[1])
