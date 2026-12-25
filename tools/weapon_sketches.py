"""Rough drawings of the weapons (P8-13), for `"sketch"` in art_manifest.json; see item_sketches.py.
Weapons are drawn upright, the tip at the top, and tilted at the end so they fill the icon."""
import math
import random

from PIL import Image, ImageDraw, ImageFilter

from item_sketches import BONE, BONE_DARK, BRASS, BRASS_DARK, BRASS_LIGHT, INK, IRON, IRON_DARK, IRON_LIGHT, K, RUST, Pad, _tone, _xy

STEEL = (148, 154, 160)
WOOD, WOOD_LIGHT, WOOD_DARK = (126, 80, 46), (186, 130, 80), (66, 40, 24)
LEATHER = (112, 66, 38)
TILT = -42


def _soft(p, color, blur, draw):
    """Blurred light, smoke or shadow: draw(d) paints a mask in final coordinates times K."""
    mask = Image.new("L", p.im.size, 0)
    draw(ImageDraw.Draw(mask))
    p.im.paste(color, (0, 0), mask.filter(ImageFilter.GaussianBlur(blur * K)))
    p.d = ImageDraw.Draw(p.im)


def _glow(p, pts, color, w=60, blur=22, strength=150):
    _soft(p, color, blur, lambda d: d.line(_xy(pts), fill=strength, width=w * K, joint="curve"))


def _smoke(p, x, y, n=9, k=1, color=(150, 148, 152)):
    def draw(d):
        for i in range(n):
            cx, r = x + k * 16 * math.sin(i * 0.9), 9 + i * 2.2
            d.ellipse([(cx - r) * K, (y - i * 15 - r) * K, (cx + r) * K, (y - i * 15 + r) * K], fill=150 - i * 11)

    _soft(p, color, 8, draw)


def _grip(p, y0, y1, w=17, color=WOOD, rivets=3, x=256):
    p.box(x - w - 3, y0, x + w + 3, y1, 9, _tone(color, 0.45))
    p.box(x - w, y0 + 2, x + w, y1 - 2, 8, color)
    p.line([(x - w * 0.45, y0 + 10), (x - w * 0.45, y1 - 12)], _tone(color, 1.45), 5)
    for i in range(rivets):
        y = y0 + (y1 - y0) * (i + 1) / (rivets + 1)
        p.oval(x, y, 5, 5, BRASS_LIGHT, BRASS_DARK, 2)


def _blade(p, spine, edge, color=STEEL):
    """spine and edge are the two sides, from the handle to the tip; the edge gets a bright bevel."""
    p.poly(spine + edge[::-1], color)
    inner = [(x + (sx - x) * 0.3, y) for (x, y), (sx, _) in zip(edge, spine)]
    p.poly(edge + inner[::-1], _tone(color, 1.4))
    p.line(spine, _tone(color, 0.5), 6)


def _pole(p, y0, y1, w=9, color=WOOD, x=256):
    p.line([(x, y0), (x, y1)], _tone(color, 0.45), w * 2 + 6)
    p.line([(x, y0), (x, y1)], color, w * 2)
    p.line([(x - w * 0.4, y0 + 6), (x - w * 0.4, y1 - 6)], _tone(color, 1.4), max(3, w // 2))


def _wrap(p, y0, y1, w, color, step=9, x=256):
    for i in range(int((y1 - y0) / step)):
        y = y0 + i * step
        p.line([(x - w, y + 5), (x + w, y)], color, step - 2)
        p.line([(x - w, y + step - 1), (x + w, y + step - 6)], _tone(color, 0.5), 2)


def _flame(p, x, y, s=1.0):
    _glow(p, [(x, y - 40 * s), (x, y - 90 * s)], (220, 90, 20), int(120 * s), 34, 130)
    for k, c in ((1.0, (206, 62, 16)), (0.72, (244, 138, 28)), (0.42, (255, 222, 110))):
        a = s * k
        p.poly([(x - 46 * a, y), (x - 58 * a, y - 44 * a), (x - 34 * a, y - 84 * a), (x - 30 * a, y - 126 * a), (x - 8 * a, y - 100 * a), (x + 6 * a, y - 172 * a),
                (x + 24 * a, y - 112 * a), (x + 42 * a, y - 124 * a), (x + 40 * a, y - 74 * a), (x + 58 * a, y - 40 * a), (x + 44 * a, y)], c)


def _bolt(p, pts):
    _glow(p, pts, (90, 150, 255), 22, 10, 170)
    p.line(pts, (150, 200, 255), 7)
    p.line(pts, (240, 248, 255), 3)


def _drop(p, x, y, s=1.0, color=(150, 190, 220)):
    p.poly([(x, y - 15 * s), (x - 7 * s, y + 2 * s), (x + 7 * s, y + 2 * s)], color)
    p.oval(x, y + 4 * s, 7.5 * s, 7.5 * s, color)
    p.oval(x - 2 * s, y + 3 * s, 2 * s, 3 * s, (240, 248, 252))


def _links(p, pts, n, color, size=1.0, hot=()):
    """A chain along a path: links flat and edge-on by turns."""
    seg = [math.dist(u, v) for u, v in zip(pts, pts[1:])]
    total = sum(seg)
    spots = []
    for i in range(n):
        t = total * i / (n - 1)
        for (u, v), l in zip(zip(pts, pts[1:]), seg):
            if t <= l + 0.01:
                break
            t -= l
        spots.append((u[0] + (v[0] - u[0]) * t / l, u[1] + (v[1] - u[1]) * t / l, (v[0] - u[0]) / l, (v[1] - u[1]) / l))
    for turn in (1, 0):
        for i, (x, y, dx, dy) in enumerate(spots):
            if i % 2 != turn:
                continue
            c = (244, 92, 28) if i in hot else color
            a, b = (x - dx * 13 * size, y - dy * 13 * size), (x + dx * 13 * size, y + dy * 13 * size)
            if turn:
                p.line([a, b], _tone(c, 0.4), 13 * size)
                p.line([a, b], _tone(c, 0.8), 8 * size)
            else:
                p.line([a, b], _tone(c, 0.3), 29 * size)
                p.line([a, b], c, 24 * size)
                p.line([(x - dx * 10 * size, y - dy * 10 * size), (x + dx * 10 * size, y + dy * 10 * size)], (18, 15, 16), 10 * size)


def _arc(x, y, rx, ry, a0, a1, n=40):
    return [(x + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), y + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


# --- Blades ---

def _machete(p, color=STEEL, wide=1.0):
    _blade(p, [(240, 362), (236, 200), (232, 90), (246, 26)], [(274, 362), (276 + 8 * wide, 200), (282 + 16 * wide, 90), (270 + 6 * wide, 34)], color)
    p.line([(246, 350), (243, 110)], _tone(color, 0.75), 4)


def machete():
    p = Pad()
    _machete(p)
    _grip(p, 352, 486, 19)
    for x, y in ((262, 300), (268, 170), (258, 120), (270, 240)):
        p.oval(x, y, 5, 8, RUST)
    return p.done(TILT)


def machete_blessed():
    p = Pad()
    _glow(p, [(256, 60), (256, 340)], (232, 190, 96), 90, 34, 120)
    _machete(p, (176, 178, 172))
    for w, c in ((13, BRASS_DARK), (8, BRASS_LIGHT)):  # a cross inlaid in the blade
        p.line([(260, 170), (260, 262)], c, w)
        p.line([(240, 198), (280, 198)], c, w)
    _grip(p, 352, 486, 19)
    p.line([(238, 366), (276, 372)], (222, 216, 204), 12)  # the pilgrim's white ribbon
    p.line([(276, 372), (308, 402), (300, 440)], (222, 216, 204), 9)
    p.line([(276, 372), (318, 382), (334, 410)], (200, 192, 180), 9)
    return p.done(TILT)


def machete_holy_water():
    p = Pad()
    _glow(p, [(256, 60), (256, 340)], (110, 170, 230), 90, 34, 120)
    _machete(p, (190, 204, 220))
    p.line([(250, 60), (254, 320)], (236, 244, 252), 6)
    for w, c in ((15, (60, 74, 96)), (8, (232, 240, 250))):  # a silver cross set in the blade
        p.line([(260, 150), (260, 262)], c, w)
        p.line([(236, 184), (284, 184)], c, w)
    p.box(222, 346, 298, 362, 5, (200, 206, 214), (90, 96, 108), 4)
    _grip(p, 358, 486, 19, (70, 48, 40))
    for x, y, r in ((276, 70, 6), (246, 116, 5), (272, 300, 7), (250, 286, 5), (280, 120, 5), (274, 230, 5)):  # wet
        p.oval(x, y, r, r * 1.3, (120, 160, 200))
        p.oval(x - 1, y - 2, r * 0.5, r * 0.6, (244, 250, 255))
    return p.done(TILT)


def cane_knife():
    p = Pad()
    c = (136, 138, 140)
    p.poly([(238, 340), (196, 300), (188, 60), (204, 34), (320, 34), (326, 300), (276, 340)], c)
    p.poly([(302, 34), (322, 34), (326, 300), (304, 318)], _tone(c, 1.5))
    p.poly([(190, 60), (152, 38), (146, 78), (190, 128)], _tone(c, 0.85))  # the hook on the back
    p.line([(192, 128), (198, 300)], _tone(c, 0.5), 7)
    p.oval(220, 70, 10, 10, INK)
    for x, y in ((240, 130), (270, 210), (226, 250), (286, 100), (250, 290)):
        p.oval(x, y, 10, 6, _tone(RUST, 0.9))
    _grip(p, 334, 488, 20)
    return p.done(TILT)


def bush_knife():
    p = Pad()
    c = (142, 148, 154)
    _blade(p, [(238, 330), (222, 230), (212, 150), (226, 70), (276, 34)], [(280, 330), (288, 230), (304, 150), (312, 90), (276, 34)], c)
    p.oval(256, 326, 26, 10, BRASS, BRASS_DARK, 3)
    p.box(236, 330, 276, 480, 12, _tone(LEATHER, 0.6))
    _wrap(p, 336, 470, 20, _tone(LEATHER, 1.2), 12)
    p.line([(256, 476), (238, 500), (270, 506), (258, 478)], LEATHER, 6)
    return p.done(TILT)


def frost_knife():
    p = Pad()
    ice = (150, 206, 236)
    _glow(p, [(256, 70), (256, 300)], (70, 150, 220), 100, 30, 130)
    _blade(p, [(232, 330), (226, 200), (230, 110), (258, 36)], [(286, 330), (296, 200), (286, 110), (258, 36)], (122, 170, 204))
    for x, y, a, s in ((232, 140, -140, 34), (290, 170, -30, 36), (228, 230, 170, 30), (294, 260, 10, 30), (236, 90, -120, 24), (284, 110, -40, 26)):
        r = math.radians(a)
        q = math.radians(a + 90)
        p.poly([(x + 9 * math.cos(q), y + 9 * math.sin(q)), (x + s * math.cos(r), y + s * math.sin(r)), (x - 9 * math.cos(q), y - 9 * math.sin(q))], (214, 240, 252))
    p.box(214, 326, 304, 346, 6, IRON_LIGHT, IRON_DARK, 4)
    _grip(p, 344, 476, 18, (70, 60, 66), 2)
    for x, l in ((222, 34), (240, 24), (276, 30), (296, 40)):  # icicles on the guard
        p.poly([(x - 7, 344), (x + 7, 344), (x, 344 + l)], ice)
    return p.done(TILT)


def kitchen_knife():
    p = Pad()
    _blade(p, [(240, 330), (238, 200), (240, 110), (250, 40)], [(302, 330), (300, 200), (284, 110), (250, 40)], (166, 172, 178))
    p.box(236, 324, 284, 346, 4, IRON_LIGHT, IRON_DARK, 3)
    _grip(p, 342, 480, 18, (112, 72, 44))
    return p.done(TILT)


def butcher_knife():
    p = Pad()
    _blade(p, [(234, 340), (222, 200), (218, 110), (262, 30)], [(306, 340), (330, 220), (326, 110), (262, 30)], (150, 154, 160))
    blood = (142, 18, 18)
    p.poly([(262, 32), (326, 112), (330, 210), (312, 250), (300, 190), (286, 220), (276, 130)], blood)
    p.line([(312, 240), (308, 290)], blood, 9)
    p.box(232, 334, 286, 354, 4, BRASS, BRASS_DARK, 3)
    _grip(p, 350, 488, 21, (96, 58, 34))
    return p.done(TILT)


def gate_dagger():
    p = Pad()
    c = (54, 52, 60)
    p.poly([(256, 26), (286, 110), (278, 300), (234, 300), (226, 110)], c)
    p.poly([(256, 26), (286, 110), (278, 300), (256, 300)], _tone(c, 1.7))
    p.line([(256, 60), (256, 296)], (18, 16, 20), 7)
    for s in (-1, 1):  # horned guard
        p.poly([(256, 300), (256 + s * 70, 292), (256 + s * 98, 258), (256 + s * 88, 312), (256 + s * 40, 334), (256, 334)], (74, 70, 80))
        p.line([(256, 304), (256 + s * 70, 298)], (150, 146, 158), 5)
    _glow(p, [(256, 318), (256, 319)], (220, 20, 20), 50, 12, 190)
    p.oval(256, 318, 21, 21, (170, 14, 20), (30, 26, 30), 5)
    p.oval(250, 311, 7, 6, (255, 140, 130))
    p.box(238, 340, 274, 452, 8, (40, 34, 38))
    _wrap(p, 344, 446, 17, (92, 78, 84), 11)
    p.oval(256, 466, 21, 21, (74, 70, 80), (24, 22, 26), 4)
    return p.done(TILT)


def hot_blade():
    p = Pad()
    _glow(p, [(256, 60), (256, 300)], (240, 70, 16), 110, 32, 170)
    _blade(p, [(236, 330), (230, 200), (236, 110), (260, 34)], [(284, 330), (296, 200), (290, 110), (260, 34)], (206, 60, 20))
    p.line([(262, 60), (264, 300)], (255, 190, 80), 13)
    p.line([(262, 80), (264, 270)], (255, 240, 180), 5)
    p.box(210, 322, 310, 344, 7, IRON, IRON_DARK, 4)
    _grip(p, 342, 478, 18, (52, 40, 38), 2)
    _smoke(p, 210, 230, 11, 1)
    _smoke(p, 316, 180, 9, -1)
    return p.done(TILT)


def straight_razor():
    p = Pad()
    c = (178, 184, 190)
    p.poly([(238, 262), (226, 210), (222, 66), (240, 50), (288, 50), (292, 70), (292, 226), (276, 262)], c)  # blade, standing open
    p.poly([(276, 56), (292, 70), (292, 226), (276, 250)], _tone(c, 1.35))
    p.line([(226, 70), (230, 214)], _tone(c, 0.5), 11)
    p.line([(248, 72), (250, 218)], _tone(c, 0.75), 5)
    pts = [(256, 274), (286, 350), (292, 420), (278, 486)]  # bone handle, folded a little back
    p.line(pts, BONE_DARK, 48)
    p.line(pts, BONE, 38)
    p.line([(248, 292), (276, 356), (280, 420), (268, 480)], (244, 234, 206), 7)
    p.oval(256, 276, 12, 12, BRASS_LIGHT, BRASS_DARK, 4)
    p.oval(280, 480, 7, 7, BRASS_LIGHT, BRASS_DARK, 3)
    p.oval(290, 390, 6, 6, BRASS_LIGHT, BRASS_DARK, 3)
    return p.done(-30)


def sickle():
    p = Pad()
    c = (150, 156, 162)
    outer, inner = _arc(244, 188, 158, 158, 88, -150), _arc(228, 198, 128, 124, 88, -150)
    p.poly(outer + inner[::-1], c)
    p.line(outer, _tone(c, 0.45), 7)
    p.line(inner, _tone(c, 1.45), 9)
    p.box(236, 326, 268, 356, 5, IRON, IRON_DARK, 3)
    _grip(p, 350, 492, 19, x=252)
    return p.done(-18)


def quill_dagger():
    p = Pad()
    c = (96, 100, 112)
    p.line([(256, 30), (256, 330)], (40, 42, 50), 17)
    for i in range(26):  # iron barbs of the feather
        y = 44 + i * 9.6
        w = 20 + 42 * math.sin(math.pi * min(1, (i + 3) / 28))
        for s in (-1, 1):
            p.line([(256, y + 34), (256 + s * w, y)], _tone(c, 1.35 if i % 3 == 0 else 0.85 if s < 0 else 0.65), 8)
    p.line([(256, 26), (256, 340)], (198, 202, 212), 7)
    p.box(238, 326, 274, 376, 6, BRASS, BRASS_DARK, 4)
    p.poly([(236, 374), (276, 374), (268, 430), (256, 496), (244, 430)], (44, 44, 54))  # the nib, wet with ink
    p.line([(256, 420), (256, 480)], (190, 194, 206), 4)
    p.oval(256, 414, 6, 6, (12, 10, 14))
    p.poly([(250, 470), (262, 470), (256, 498)], (92, 50, 140))  # wet with ink
    return p.done(TILT)


# --- Clubs, poles and tools ---

def burning_log():
    p = Pad()
    p.poly([(224, 200), (294, 196), (290, 480), (270, 498), (240, 498), (222, 480)], WOOD_DARK)
    p.poly([(230, 204), (270, 202), (268, 490), (240, 492), (230, 476)], (112, 72, 44))
    for x, y in ((238, 330), (262, 390), (246, 440), (276, 340)):
        p.line([(x, y), (x + 3, y + 44)], WOOD_DARK, 5)
    p.poly([(216, 130), (256, 112), (302, 130), (298, 262), (276, 292), (252, 270), (226, 296)], (26, 20, 20))  # charred end
    for a, b in (((230, 150), (244, 200)), ((262, 140), (256, 210)), ((288, 160), (276, 230)), ((240, 220), (232, 262)), ((280, 236), (290, 270))):
        p.line([a, b], (246, 106, 24), 7)
        p.line([a, b], (255, 206, 100), 3)
    _flame(p, 258, 176, 0.95)
    return p.done(-24)


def oil_torch():
    p = Pad()
    _pole(p, 210, 494, 13)
    p.poly([(214, 214), (222, 150), (290, 150), (298, 214), (280, 262), (232, 262)], (74, 58, 44))  # oily rag
    for y in (166, 190, 214, 238):
        p.line([(218, y + 8), (294, y - 6)], (128, 104, 74), 9)
        p.line([(218, y + 16), (294, y + 2)], (40, 30, 24), 4)
    p.line([(286, 246), (306, 290), (298, 318)], (110, 88, 64), 11)
    _flame(p, 256, 176, 1.0)
    return p.done(-20)


def power_rod():
    p = Pad()
    _pole(p, 40, 484, 9, (120, 124, 130))
    for y in (120, 158, 196):  # ceramic insulators from the pole
        p.oval(256, y, 38, 15, (92, 46, 30))
        p.oval(256, y - 6, 36, 12, (156, 84, 54))
        p.oval(246, y - 9, 14, 4, (226, 160, 124))
    p.poly([(244, 44), (268, 44), (256, 14)], (176, 180, 186))
    p.line([(258, 236), (300, 270), (286, 320), (318, 356)], (160, 88, 44), 8)  # torn copper wire
    _wrap(p, 380, 470, 13, (40, 40, 44), 11)
    _bolt(p, [(256, 30), (300, 60), (284, 92), (336, 130), (318, 160), (356, 206)])
    _bolt(p, [(250, 80), (206, 110), (222, 150), (176, 190), (192, 226)])
    _bolt(p, [(318, 356), (344, 380), (332, 404), (360, 430)])
    return p.done(TILT)


def oar():
    p = Pad()
    c = (150, 102, 60)
    _pole(p, 150, 480, 11, c)
    side = [(11, 280), (20, 244), (37, 200), (46, 130), (46, 56), (38, 30), (22, 20)]  # a long flat blade
    p.poly([(256 - x, y) for x, y in side] + [(256 + x, y) for x, y in side[::-1]], _tone(c, 0.5))
    p.poly([(260 - x, y) for x, y in side] + [(252 + x, y) for x, y in side[::-1]], c)
    p.poly([(260 - x, y) for x, y in side] + [(256 - x * 0.45, y) for x, y in side[::-1]], _tone(c, 1.25))
    for y, col in ((66, (40, 98, 128)), (96, (222, 214, 190)), (126, (40, 98, 128))):  # painted bands
        p.line([(228, y), (284, y)], col, 17)
    _wrap(p, 330, 390, 14, (190, 160, 112), 10)
    p.box(222, 470, 290, 494, 10, _tone(c, 0.8))
    for x, y, s in ((204, 120, 1.3), (312, 170, 1.1), (218, 210, 1.0)):
        _drop(p, x, y, s)
    return p.done(TILT)


def shovel():
    p = Pad()
    c = (116, 112, 108)
    _pole(p, 60, 330, 10)
    p.d.arc([212 * K, 16 * K, 300 * K, 96 * K], 160, 380, fill=WOOD_DARK, width=17 * K)  # D handle at the top
    p.line([(214, 66), (298, 66)], WOOD, 19)
    p.poly([(238, 296), (274, 296), (280, 344), (232, 344)], _tone(c, 0.8))
    p.poly([(182, 336), (330, 336), (330, 420), (300, 470), (256, 500), (212, 470), (182, 420)], _tone(c, 0.5))
    p.poly([(188, 340), (322, 340), (322, 416), (294, 462), (256, 490), (218, 462), (190, 416)], c)
    p.line([(256, 340), (256, 440)], _tone(c, 1.5), 9)
    p.line([(200, 350), (200, 410)], _tone(c, 1.4), 7)

    def dirt(d):
        for x, y, r in ((216, 440, 23), (256, 456, 34), (298, 436, 25), (236, 410, 15), (286, 404, 13), (256, 484, 21)):
            d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=215)

    _soft(p, (74, 48, 32), 7, dirt)
    p.line([(188, 340), (190, 416), (218, 462), (256, 491), (294, 462), (322, 416), (322, 340)], _tone(c, 0.5), 5)
    return p.done(136)


def slingshot():
    p = Pad()
    c = (134, 88, 52)
    for s in (-1, 1):
        p.line([(256, 300), (256 + s * 40, 236), (256 + s * 92, 150), (256 + s * 98, 100)], _tone(c, 0.45), 44)
    p.line([(256, 290), (256, 480)], _tone(c, 0.45), 48)
    for s in (-1, 1):
        p.line([(256, 300), (256 + s * 40, 236), (256 + s * 92, 150), (256 + s * 98, 100)], c, 34)
        p.line([(256 + s * 30, 238), (256 + s * 80, 154), (256 + s * 88, 104)], _tone(c, 1.45), 7)
        p.line([(256 + s * 84, 128), (256 + s * 112, 128)], (40, 34, 34), 17)
        p.line([(256 + s * 98, 128), (256 + s * 70, 200), (256 + s * 28, 258)], (160, 54, 40), 13)  # rubber bands
    p.line([(256, 300), (256, 476)], c, 38)
    p.line([(246, 310), (246, 470)], _tone(c, 1.45), 7)
    p.poly([(222, 246), (290, 246), (284, 282), (256, 292), (228, 282)], LEATHER)  # leather pouch with a stone
    p.oval(256, 256, 23, 19, (132, 130, 128), (70, 68, 68), 3)
    _wrap(p, 400, 460, 20, (76, 48, 32), 12)
    return p.done(-10)


def knotted_club():
    p = Pad()
    c = (150, 102, 62)
    p.poly([(240, 484), (236, 340), (220, 262), (196, 222), (206, 168), (184, 124), (208, 56), (260, 26), (314, 54), (326, 118), (304, 160), (318, 206), (290, 262), (276, 340), (272, 484)], _tone(c, 0.5))
    p.poly([(244, 480), (242, 340), (228, 260), (206, 220), (214, 168), (194, 124), (216, 62), (260, 36), (304, 62), (314, 118), (292, 160), (306, 202), (280, 260), (268, 340), (266, 480)], c)
    p.poly([(248, 470), (248, 340), (232, 240), (216, 134), (234, 70), (250, 64), (244, 140), (252, 240), (258, 340)], _tone(c, 1.3))

    def lumps(d):  # soft knots in the wood, not studs
        for x, y, r in ((226, 120, 17), (284, 160, 15), (256, 88, 13), (240, 206, 11), (276, 236, 9)):
            d.ellipse([(x - r) * K, (y - r * 1.3) * K, (x + r) * K, (y + r * 1.3) * K], fill=190)

    _soft(p, _tone(c, 0.4), 6, lumps)
    _wrap(p, 400, 470, 17, (84, 54, 34), 12)
    return p.done(TILT)


def dark_bat():
    p = Pad()
    c = (84, 50, 34)
    side = [(14, 470), (12, 380), (20, 280), (34, 180), (38, 90), (30, 46), (0, 32)]
    p.poly([(256 - x, y) for x, y in side] + [(256 + x, y) for x, y in side[::-1]], _tone(c, 0.6))
    p.poly([(256 - x + 4, y) for x, y in side] + [(256 + x * 0.5, y) for x, y in side[::-1]], c)
    p.line([(242, 70), (238, 180), (247, 290), (250, 380)], _tone(c, 2.0), 8)
    p.line([(262, 80), (264, 200)], _tone(c, 0.6), 4)
    p.line([(276, 90), (272, 220)], _tone(c, 1.4), 4)
    p.oval(256, 478, 25, 13, c, _tone(c, 0.5), 3)
    _wrap(p, 370, 462, 14, (150, 116, 78), 12)
    for y in (100, 116):
        p.line([(220, y), (292, y)], (170, 60, 40), 6)
    return p.done(TILT)


def trowel():
    p = Pad()
    c = (152, 156, 160)
    p.poly([(256, 28), (346, 200), (318, 262), (194, 262), (166, 200)], _tone(c, 0.5))
    p.poly([(256, 40), (336, 200), (310, 254), (202, 254), (176, 200)], c)
    p.poly([(256, 40), (176, 200), (202, 254), (250, 254)], _tone(c, 1.25))
    cem = (112, 110, 106)
    p.poly([(256, 44), (290, 116), (272, 140), (284, 176), (250, 190), (226, 156), (232, 100)], cem)
    p.line([(236, 120), (262, 168)], _tone(cem, 1.3), 9)
    p.line([(256, 250), (256, 318), (256, 340)], IRON_DARK, 23)
    p.line([(252, 252), (252, 338)], IRON_LIGHT, 7)
    _grip(p, 336, 482, 23, WOOD, 0)
    p.box(232, 332, 280, 352, 5, BRASS, BRASS_DARK, 3)
    return p.done(TILT)


def ox_goad():
    p = Pad()
    _pole(p, 74, 496, 11, (156, 106, 62))
    for y, c in ((150, (176, 44, 36)), (172, (226, 176, 54)), (194, (40, 116, 78)), (330, (40, 90, 150)), (352, (226, 176, 54)), (374, (176, 44, 36))):  # painted bands
        p.line([(244, y), (268, y)], c, 17)
    p.box(240, 60, 272, 106, 5, IRON, IRON_DARK, 4)
    p.poly([(244, 64), (268, 64), (256, 12)], (190, 194, 200))
    p.line([(251, 60), (256, 22)], (240, 244, 248), 4)
    p.line([(244, 440), (226, 466), (236, 496)], LEATHER, 7)
    return p.done(TILT)


def cattle_lance():
    p = Pad()
    _pole(p, 112, 498, 9, (196, 152, 98))
    p.poly([(256, 12), (278, 74), (264, 116), (248, 116), (234, 74)], (106, 108, 114))
    p.poly([(256, 12), (278, 74), (264, 116), (256, 116)], (196, 200, 206))
    p.box(242, 110, 270, 140, 4, IRON, IRON_DARK, 4)
    for x1, y1, c in ((310, 214, (176, 40, 34)), (296, 244, (206, 60, 46)), (318, 176, (140, 28, 26))):  # red wool tassels
        p.line([(262, 146), ((262 + x1) / 2 + 8, (146 + y1) / 2 - 6), (x1, y1)], c, 13)
    _wrap(p, 330, 420, 12, LEATHER, 12)
    return p.done(TILT)


def palm_spear():
    p = Pad()
    c = (54, 42, 38)
    _pole(p, 110, 498, 12, (92, 70, 54))
    rnd = random.Random(8)
    for i in range(30):  # black palm spines, left on
        y = 134 + i * 9.4
        for s in (-1, 1):
            l = rnd.randint(22, 44)
            p.line([(256 + s * 10, y), (256 + s * l, y - l * 0.7)], (20, 16, 18), 6)
            p.line([(256 + s * 10, y - 1), (256 + s * l, y - l * 0.7 - 1)], (104, 92, 88), 2)
    p.poly([(256, 12), (282, 82), (270, 130), (242, 130), (230, 82)], c)
    p.poly([(256, 12), (256, 130), (242, 130), (230, 82)], _tone(c, 2.0))
    _wrap(p, 116, 152, 16, (190, 160, 110), 11)
    return p.done(TILT)


def ice_pick():
    p = Pad()
    p.poly([(247, 300), (265, 300), (260, 60), (256, 20), (252, 60)], (156, 172, 186))
    p.line([(253, 60), (252, 296)], (236, 246, 252), 4)
    syrup = (190, 24, 44)
    p.line([(256, 26), (258, 120)], syrup, 11)
    _drop(p, 266, 142, 1.5, syrup)
    p.box(232, 290, 280, 322, 7, BRASS, BRASS_DARK, 4)
    p.oval(256, 398, 38, 86, WOOD_DARK)  # a smooth turned handle
    p.oval(256, 398, 33, 81, WOOD)
    p.oval(246, 380, 9, 52, WOOD_LIGHT)
    for y in (366, 430):
        p.line([(224, y), (288, y)], WOOD_DARK, 5)
    p.oval(256, 478, 21, 11, WOOD_DARK)
    return p.done(TILT)


def pilgrim_staff():
    p = Pad()
    _pole(p, 104, 498, 11, (140, 96, 58))
    for w, c in ((25, WOOD_DARK), (17, (170, 120, 74))):
        p.line([(256, 18), (256, 120)], c, w)
        p.line([(214, 54), (298, 54)], c, w)
    p.oval(256, 140, 16, 11, WOOD_DARK)
    p.line([(262, 150), (292, 190), (288, 240)], (206, 200, 188), 11)  # ribbon and medal of the pilgrimage
    p.line([(262, 150), (310, 170), (322, 214)], (56, 96, 166), 11)
    p.line([(250, 150), (222, 200)], BRASS_DARK, 5)
    p.oval(218, 212, 15, 18, BRASS, BRASS_DARK, 4)
    for y in (260, 320, 390, 440):
        p.oval(252, y, 8, 5, WOOD_DARK)
    return p.done(TILT)


def felling_axe():
    p = Pad()
    p.line([(262, 60), (256, 260), (264, 400), (252, 490)], WOOD_DARK, 31)
    p.line([(262, 60), (256, 260), (264, 400), (252, 490)], WOOD, 23)
    p.line([(256, 80), (250, 260), (258, 400), (247, 480)], WOOD_LIGHT, 6)
    c = (124, 126, 130)
    p.poly([(214, 74), (290, 70), (340, 56), (398, 26), (412, 110), (398, 190), (340, 150), (290, 136), (214, 134)], _tone(c, 0.55))
    p.poly([(220, 80), (290, 76), (342, 64), (388, 40), (392, 110), (386, 176), (342, 142), (290, 130), (220, 128)], c)
    p.poly([(384, 38), (400, 30), (412, 110), (398, 186), (382, 172), (390, 110)], (222, 226, 230))
    p.line([(228, 90), (330, 82)], _tone(c, 1.4), 6)
    p.box(238, 48, 284, 78, 4, WOOD_LIGHT)
    return p.done(-22)


def pickaxe():
    p = Pad()
    _pole(p, 80, 494, 14)
    c = (120, 106, 96)
    top = [(44, 178), (110, 112), (190, 78), (256, 70), (322, 78), (402, 112), (468, 178)]
    low = [(44, 178), (120, 138), (196, 116), (256, 112), (316, 116), (392, 138), (468, 178)]
    p.poly(top + low[::-1], _tone(c, 0.5))
    p.poly([(x, y + 5) for x, y in top] + [(x, y - 6) for x, y in low[::-1]], c)
    p.line([(x, y + 8) for x, y in top[1:-1]], _tone(c, 1.5), 7)
    p.box(228, 58, 284, 128, 7, _tone(c, 0.8), _tone(c, 0.4), 5)
    for x, y in ((130, 124), (210, 96), (310, 96), (380, 122), (256, 96)):
        p.oval(x, y, 15, 8, RUST)
    p.poly([(60, 164), (44, 178), (76, 160)], (222, 178, 74))  # a fleck of gold on the tip
    p.oval(440, 152, 5, 4, (232, 190, 84))
    return p.done(-14)


def wooden_mallet():
    p = Pad()
    _pole(p, 130, 496, 15)
    c = (150, 100, 58)
    p.box(120, 48, 392, 178, 16, _tone(c, 0.5))
    p.box(126, 52, 386, 168, 14, c)
    for y in (76, 104, 132, 152):
        p.line([(140, y), (372, y + 3)], _tone(c, 0.7), 4)
    p.line([(140, 62), (372, 62)], _tone(c, 1.5), 7)
    for x in (152, 352):
        p.box(x - 14, 46, x + 14, 180, 4, IRON, IRON_DARK, 4)
        p.oval(x, 80, 5, 5, IRON_LIGHT)
        p.oval(x, 146, 5, 5, IRON_LIGHT)
    p.box(240, 36, 272, 56, 3, WOOD_LIGHT)
    return p.done(-32)


def harpoon():
    p = Pad()
    _pole(p, 150, 496, 10)
    c = (150, 154, 160)
    p.line([(256, 60), (256, 170)], IRON_DARK, 17)
    p.line([(253, 60), (253, 168)], c, 7)
    p.poly([(256, 10), (282, 66), (306, 112), (268, 92), (268, 110), (244, 110), (244, 92), (206, 112), (230, 66)], _tone(c, 0.7))
    p.poly([(256, 10), (282, 66), (306, 112), (268, 92), (256, 92)], _tone(c, 1.25))
    p.box(240, 158, 272, 196, 4, IRON, IRON_DARK, 4)
    rope = (196, 164, 112)
    _wrap(p, 200, 240, 15, rope, 10)
    pts = [(264, 236), (330, 260), (352, 320), (300, 350), (256, 330), (212, 350), (190, 410), (240, 440), (290, 420)]
    p.line(pts, _tone(rope, 0.5), 15)
    p.line(pts, rope, 10)
    return p.done(TILT)


def lightning_rod():
    p = Pad()
    c = (110, 112, 118)
    _pole(p, 60, 494, 10, c)
    p.poly([(256, 8), (268, 80), (244, 80)], (206, 210, 216))
    for s in (-1, 1):
        p.line([(256, 104), (256 + s * 44, 92), (256 + s * 60, 48)], _tone(c, 0.5), 15)
        p.line([(256, 104), (256 + s * 44, 92), (256 + s * 60, 48)], _tone(c, 1.4), 7)
    p.oval(256, 150, 31, 31, (150, 84, 46), (70, 36, 22), 5)  # copper ball
    p.oval(246, 140, 10, 9, (246, 176, 120))
    for s in (-1, 1):
        p.line([(256, 230), (256 + s * 56, 230)], _tone(c, 0.9), 11)
        p.poly([(256 + s * 52, 214), (256 + s * 80, 230), (256 + s * 52, 246)], _tone(c, 1.2))
    _bolt(p, [(256, 14), (300, 40), (288, 66), (344, 104), (326, 136), (372, 176)])
    _bolt(p, [(226, 150), (184, 170), (196, 200), (150, 236)])
    _bolt(p, [(288, 156), (318, 190), (304, 210), (344, 262)])
    return p.done(TILT)


def iron_cross():
    p = Pad()
    for w, c in ((47, IRON_DARK), (35, IRON), (7, IRON_LIGHT)):
        o = 0 if w > 7 else -9
        p.line([(256 + o, 54), (256 + o, 470)], c, w)
        p.line([(130, 170 + o), (382, 170 + o)], c, w)
    for x, y in ((256, 42), (118, 170), (394, 170)):  # forged trefoil ends
        for dx, dy in ((0, -15), (-15, 6), (15, 6)):
            p.oval(x + dx, y + dy, 17, 17, IRON, IRON_DARK, 4)
        p.oval(x - 4, y - 8, 6, 5, IRON_LIGHT)
    for sx in (-1, 1):  # scrolls in the corners
        for sy in (-1, 1):
            p.line(_arc(256 + sx * 48, 170 + sy * 48, 24, 24, 0, 300), IRON_LIGHT, 7)
    p.oval(256, 170, 29, 29, IRON, IRON_LIGHT, 5)
    for x, y in ((262, 300), (250, 380), (330, 176), (180, 166), (258, 100)):
        p.oval(x, y, 13, 8, RUST)
    _wrap(p, 380, 462, 21, LEATHER, 13)
    return p.done(-26)


# --- Whips and chains ---

def _whip(p, color, thorns=False):
    for i, (rx, ry) in enumerate(((158, 142), (128, 114), (98, 88), (70, 62))):  # coils
        pts = _arc(268 + i * 3, 214 + i * 4, rx, ry, 0, 360, 60)
        p.line(pts, _tone(color, 0.4), 25)
        p.line(pts, color, 18)
        for j in range(0, 60, 2):
            (x0, y0), (x1, y1) = pts[j], pts[j + 1]
            nx, ny = (y1 - y0), (x0 - x1)
            l = math.hypot(nx, ny) or 1
            p.line([(x0 + nx / l * 7, y0 + ny / l * 7), (x1 - nx / l * 7, y1 - ny / l * 7)], _tone(color, 1.5), 4)
        if thorns:
            for j in range(0, 60, 6):
                x, y = pts[j]
                a = math.radians(j * 6)
                for da in (-0.7, 0.7):
                    p.line([(x, y), (x + 21 * math.cos(a + da), y + 21 * math.sin(a + da))], (182, 176, 172), 5)
                p.oval(x, y, 7, 7, (136, 90, 66))
    p.line([(120, 236), (92, 300), (70, 380)], _tone(color, 0.4), 30)


def leather_whip():
    p = Pad()
    c = (140, 86, 48)
    _whip(p, c)
    p.line([(118, 270), (92, 350), (78, 470)], WOOD_DARK, 43)
    p.line([(118, 270), (92, 350), (78, 470)], WOOD, 32)
    p.line([(108, 280), (84, 352), (70, 462)], WOOD_LIGHT, 7)
    for t in (0.1, 0.5, 0.9):
        x, y = 118 - 40 * t, 270 + 200 * t
        p.line([(x - 18, y - 5), (x + 18, y + 5)], BRASS, 11)
    p.line([(338, 330), (380, 390), (360, 440), (396, 480)], c, 9)  # the cracker
    return p.done()


def barbed_whip():
    p = Pad()
    _whip(p, (92, 58, 44), True)
    p.line([(118, 270), (92, 350), (78, 470)], INK, 43)
    p.line([(118, 270), (92, 350), (78, 470)], (82, 44, 32), 32)
    p.line([(108, 280), (84, 352), (70, 462)], (150, 92, 64), 6)
    for t in (0.06, 0.94):
        x, y = 118 - 40 * t, 270 + 200 * t
        p.line([(x - 19, y - 5), (x + 19, y + 5)], IRON_LIGHT, 13)
    p.line([(338, 330), (384, 390), (362, 440), (400, 482)], (92, 58, 44), 9)
    for x, y in ((372, 420), (396, 476)):
        _drop(p, x, y + 8, 1.0, (150, 16, 18))
    return p.done()


def gate_chain():
    p = Pad()
    c = (132, 116, 106)
    _links(p, _arc(256, 190, 150, 130, 100, 440, 70), 27, c, 1.3)
    p.box(196, 300, 316, 432, 12, BRASS_DARK)
    p.box(202, 304, 306, 424, 10, BRASS)
    p.line([(214, 316), (214, 410)], BRASS_LIGHT, 8)
    p.d.arc([210 * K, 232 * K, 302 * K, 376 * K], 180, 360, fill=IRON_LIGHT, width=17 * K)
    p.oval(256, 356, 13, 13, INK)
    p.poly([(250, 360), (262, 360), (268, 396), (244, 396)], INK)
    for x, y in ((290, 330), (226, 410), (284, 412)):
        p.oval(x, y, 9, 6, RUST)
    return p.done()


def cadejo_chain():
    p = Pad()
    c = (74, 72, 80)
    path = _arc(256, 210, 160, 120, 60, 400, 60) + _arc(262, 226, 92, 66, 40, 330, 40)
    _glow(p, _arc(256, 210, 160, 120, 150, 300), (240, 70, 16), 50, 22, 150)
    _links(p, path, 41, c, 1.25, hot=(8, 9, 10, 15, 16, 17, 18, 24, 34, 35))
    _links(p, [(330, 314), (352, 370)], 3, c, 1.25)  # holds the broken collar
    pts = _arc(382, 418, 54, 46, 0, 360)
    p.line(pts, (28, 26, 30), 27)
    p.line(pts, _tone(c, 1.2), 17)
    for a in range(0, 360, 45):
        x, y = 382 + 54 * math.cos(math.radians(a)), 418 + 46 * math.sin(math.radians(a))
        p.poly([(x - 7, y), (x + 7, y), (x + 20 * math.cos(math.radians(a)), y + 20 * math.sin(math.radians(a)))], (196, 192, 198))
    return p.done()


# --- The rest ---

def garden_shears():
    p = Pad()
    steel, red = (156, 162, 168), (168, 38, 32)
    for s, c in ((-1, _tone(red, 0.75)), (1, red)):  # handles
        pts = [(256 + s * 6, 250), (256 + s * 44, 310), (256 + s * 58, 390), (256 + s * 40, 476)]
        p.line(pts, _tone(c, 0.45), 42)
        p.line(pts, c, 32)
        p.line([(x - 6, y) for x, y in pts], _tone(c, 1.6), 6)
    p.poly([(244, 256), (196, 190), (190, 110), (214, 52), (236, 110), (262, 190), (276, 246)], _tone(steel, 0.6))  # hooked counter blade
    p.poly([(236, 246), (252, 180), (284, 100), (326, 44), (334, 120), (314, 190), (276, 260)], steel)
    p.poly([(326, 44), (334, 120), (314, 190), (296, 190), (312, 120)], _tone(steel, 1.4))
    p.line([(256, 300), (240, 316), (270, 328), (242, 340), (268, 352)], IRON_LIGHT, 6)  # the spring
    p.oval(256, 250, 23, 23, IRON_LIGHT, IRON_DARK, 6)
    p.oval(256, 250, 8, 8, IRON_DARK)
    return p.done(-26)


def razor_kite():
    p = Pad()
    top, right, low, left, mid = (300, 24), (440, 150), (276, 312), (170, 130), (296, 146)
    for a, b, c in ((top, right, (178, 44, 38)), (right, low, (222, 172, 58)), (low, left, (44, 92, 150)), (left, top, (226, 214, 184))):
        p.poly([a, b, mid], c)
    p.line([top, low], WOOD, 8)
    p.line([left, right], WOOD, 8)
    p.line([top, right, low, left, top], (70, 46, 34), 6)
    tail = [(276, 312), (236, 344), (250, 384), (204, 404), (190, 440), (140, 446), (110, 484)]
    p.line(tail, (200, 190, 168), 6)
    for i, (x, y) in enumerate(((246, 336), (240, 374), (208, 402), (184, 440), (136, 448))):  # razor blades tied in the tail
        a = 0.5 + i * 0.6
        ca, sa = math.cos(a), math.sin(a)
        q = [(x + u * ca - v * sa, y + u * sa + v * ca) for u, v in ((-30, -15), (30, -15), (30, 15), (-30, 15))]
        p.poly(q, (188, 194, 202))
        p.line(q + q[:1], (90, 94, 102), 3)
        p.line([(x - 15 * ca, y - 15 * sa), (x + 15 * ca, y + 15 * sa)], INK, 6)
    return p.done()


def _blunderbuss(p, barrel, wood):
    """Drawn lying down, the muzzle to the left."""
    p.poly([(214, 226), (330, 222), (392, 236), (478, 300), (484, 356), (430, 360), (366, 294), (318, 276), (214, 268)], _tone(wood, 0.5))
    p.poly([(218, 232), (330, 228), (390, 242), (470, 304), (474, 346), (432, 350), (370, 286), (320, 268), (218, 262)], wood)
    p.line([(250, 238), (340, 236), (394, 254), (460, 312)], _tone(wood, 1.6), 6)
    p.poly([(70, 186), (102, 202), (330, 206), (330, 238), (102, 246), (70, 264), (28, 280), (28, 170)], _tone(barrel, 0.5))  # flared barrel
    p.poly([(72, 194), (104, 208), (328, 211), (328, 228), (104, 236), (72, 250), (36, 266), (36, 180)], barrel)
    p.line([(48, 194), (76, 206), (108, 214), (320, 216)], _tone(barrel, 1.6), 7)
    p.oval(32, 225, 15, 55, INK, _tone(barrel, 1.3), 6)
    for x in (150, 236):
        p.line([(x, 206), (x, 266)], BRASS, 11)
    p.poly([(316, 206), (330, 170), (352, 160), (360, 176), (346, 206)], IRON_LIGHT)  # the flintlock
    p.oval(336, 224, 19, 15, IRON, IRON_DARK, 4)
    p.line([(300, 206), (292, 182), (306, 176)], IRON_LIGHT, 9)
    p.line(_arc(340, 284, 27, 25, 0, 180), BRASS, 7)
    p.line([(336, 268), (332, 292)], IRON_LIGHT, 7)


def blunderbuss():
    p = Pad()
    _blunderbuss(p, (112, 112, 118), (126, 78, 44))
    return p.done(-26)


def sulfur_blunderbuss():
    p = Pad()
    _glow(p, [(30, 225), (20, 225)], (226, 196, 40), 100, 26, 170)
    _blunderbuss(p, (178, 132, 58), (78, 44, 32))

    def dust(d):  # yellow powder hanging in front of the mouth
        rnd = random.Random(6)
        for _ in range(70):
            x, y, r = rnd.randint(4, 74), rnd.randint(170, 300), rnd.randint(5, 13)
            d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=rnd.randint(70, 190))

    _soft(p, (222, 192, 60), 7, dust)
    _smoke(p, 60, 170, 9, 1, (186, 178, 110))
    _smoke(p, 330, 150, 7, -1, (170, 164, 120))
    return p.done(-26)


SKETCHES = {f.__name__: f for f in (
    machete, machete_blessed, machete_holy_water, cane_knife, bush_knife, frost_knife, kitchen_knife, butcher_knife, gate_dagger, hot_blade,
    straight_razor, sickle, quill_dagger, burning_log, oil_torch, power_rod, oar, shovel, slingshot, knotted_club, dark_bat, trowel, ox_goad,
    cattle_lance, palm_spear, ice_pick, pilgrim_staff, felling_axe, pickaxe, wooden_mallet, harpoon, lightning_rod, iron_cross, leather_whip,
    barbed_whip, gate_chain, cadejo_chain, garden_shears, razor_kite, blunderbuss, sulfur_blunderbuss)}
