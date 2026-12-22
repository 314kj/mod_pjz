#!/usr/bin/env python3
"""Draws Cookie Slicer's own icons (white line icons, 64 x 64, see-through) into
42/media/ui/CookieSlicer/. The window tints them. Needs Pillow.

    python3 -I make_icons.py [out dir]
"""
import math, os, sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'CookieSlicer', 'Contents', 'mods', 'CookieSlicer', '42', 'media', 'ui', 'CookieSlicer')
S = 256          # drawn big, saved at 64
W = 20           # line width
ON = 255


class Pen:
    def __init__(self):
        self.im = Image.new('L', (S, S), 0)
        self.d = ImageDraw.Draw(self.im)

    def line(self, pts, w=W, closed=False):
        pts = [(x, y) for x, y in pts]
        if closed:
            pts = pts + [pts[0]]
        self.d.line(pts, fill=ON, width=w, joint='curve')
        for x, y in pts:  # round ends and corners
            self.d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=ON)

    def ring(self, cx, cy, r, w=W):
        self.d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=ON, width=w)

    def dot(self, cx, cy, r):
        self.d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=ON)

    def arc(self, cx, cy, r, a0, a1, w=W):
        pts = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in range(a0, a1 + 1, 4)]
        self.line(pts, w)

    def box(self, x0, y0, x1, y1, w=W, r=18):
        self.d.rounded_rectangle((x0, y0, x1, y1), radius=r, outline=ON, width=w)

    def fill(self, pts):
        self.d.polygon(pts, fill=ON)

    def cut(self, pts, w=W):
        self.d.line(pts, fill=0, width=w)


def gauge(p):      # overview: a dial
    p.arc(128, 150, 92, 180, 360)
    p.line([(128, 150), (176, 92)])
    p.dot(128, 150, 16)
    p.line([(40, 196), (216, 196)])

def bolt(p):       # speed
    p.fill([(146, 24), (60, 144), (118, 144), (102, 232), (196, 104), (136, 104)])

def chip(p):       # RAM
    p.box(62, 62, 194, 194)
    p.box(104, 104, 152, 152, w=14, r=6)
    for v in (96, 160):
        p.line([(v, 26), (v, 62)]); p.line([(v, 194), (v, 230)])
        p.line([(26, v), (62, v)]); p.line([(194, v), (230, v)])

def eye(p):        # look
    top = [(24 + i * 8, 128 - 70 * math.sin(math.pi * i / 26)) for i in range(27)]
    bot = [(24 + i * 8, 128 + 70 * math.sin(math.pi * i / 26)) for i in range(27)]
    p.line(top); p.line(bot)
    p.dot(128, 128, 30)

def shield(p):     # check
    p.line([(128, 26), (212, 58), (212, 128), (128, 230), (44, 128), (44, 58)], closed=True)
    p.line([(92, 124), (120, 152), (168, 98)])

def info(p):
    p.ring(128, 128, 100)
    p.dot(128, 82, 13)
    p.line([(128, 120), (128, 180)])

def wrench(p):     # admin
    p.line([(70, 196), (160, 106)], w=30)
    p.ring(178, 84, 44)
    p.cut([(178, 84), (236, 26)], w=44)

def wheel(p):      # driving
    p.ring(128, 128, 100)
    p.dot(128, 128, 22)
    p.line([(128, 128), (44, 104)]); p.line([(128, 128), (212, 104)]); p.line([(128, 128), (128, 222)])

def person(p):     # zombies / characters
    p.ring(128, 66, 38)
    p.arc(128, 226, 84, 200, 340)
    p.line([(50, 226), (206, 226)])

def people(p):     # hordes
    p.ring(92, 82, 32); p.arc(92, 224, 70, 205, 335)
    p.ring(182, 100, 24, w=16); p.arc(182, 222, 52, 215, 335, w=16)

def skip(p):       # skip the logos
    p.fill([(40, 60), (122, 128), (40, 196)])
    p.fill([(122, 60), (204, 128), (122, 196)])
    p.line([(220, 64), (220, 192)])

def shirt(p):
    p.line([(96, 40), (40, 72), (62, 116), (84, 104), (84, 216), (172, 216), (172, 104), (194, 116), (216, 72), (160, 40)], closed=False)
    p.arc(128, 40, 32, 0, 180)

def blade(p):      # weapons
    p.line([(204, 40), (88, 156)], w=26)
    p.line([(60, 128), (116, 184)])
    p.line([(84, 160), (48, 208)])

def window(p):     # the game's windows
    p.box(36, 48, 220, 208)
    p.line([(36, 96), (220, 96)])
    p.dot(70, 72, 9); p.dot(100, 72, 9)

def bulb(p):       # lighting
    p.ring(128, 104, 66)
    p.line([(104, 196), (152, 196)]); p.line([(112, 228), (144, 228)])
    p.cut([(100, 172), (156, 172)], w=8)

def fall(p):       # falling bodies
    p.ring(70, 110, 30)
    p.line([(100, 136), (190, 176)], w=28)
    p.line([(30, 220), (226, 220)])
    p.line([(170, 60), (170, 120)], w=14); p.line([(150, 100), (170, 122), (190, 100)], w=14)

def grid(p):       # textures
    p.box(40, 40, 216, 216)
    p.line([(128, 40), (128, 216)], w=14); p.line([(40, 128), (216, 128)], w=14)
    p.fill([(52, 52), (118, 52), (118, 118), (52, 118)])
    p.fill([(138, 138), (204, 138), (204, 204), (138, 204)])

def car(p):
    p.line([(36, 168), (36, 132), (68, 120), (92, 76), (170, 76), (196, 120), (220, 132), (220, 168)], closed=True)
    p.ring(84, 176, 26); p.ring(176, 176, 26)

def leaf(p):       # give RAM back
    p.line([(128, 36), (128, 150)])
    p.line([(84, 110), (128, 154), (172, 110)])
    p.line([(40, 164), (40, 216), (216, 216), (216, 164)])

def sweep(p):      # clean-up
    p.arc(128, 128, 88, 200, 430)
    p.fill([(18, 96), (86, 92), (58, 156)])

def search(p):
    p.ring(110, 110, 72)
    p.line([(164, 164), (222, 222)], w=28)

def warn(p):
    p.line([(128, 34), (230, 212), (26, 212)], closed=True)
    p.line([(128, 100), (128, 150)]); p.dot(128, 182, 12)

def ok(p):
    p.ring(128, 128, 100)
    p.line([(84, 130), (116, 162), (174, 98)])

def cpu(p):        # the whole PC
    p.box(30, 46, 226, 178)
    p.line([(92, 220), (164, 220)]); p.line([(128, 178), (128, 220)])

def gear(p):       # the game's own work
    p.ring(128, 128, 54)
    for i in range(8):
        a = math.radians(i * 45)
        p.line([(128 + 70 * math.cos(a), 128 + 70 * math.sin(a)), (128 + 100 * math.cos(a), 128 + 100 * math.sin(a))], w=26)

def slice_(p):     # the brand mark: a cookie with a slice out
    p.dot(128, 128, 104)
    p.d.pieslice((24, 24, 232, 232), -70, -10, fill=0)
    for x, y in ((96, 96), (150, 150), (92, 160), (160, 112)):
        p.d.ellipse((x - 13, y - 13, x + 13, y + 13), fill=0)

def shadow(p):     # a body's shadow
    p.ring(128, 84, 40)
    p.d.ellipse((40, 168, 216, 220), outline=ON, width=W)

def copy(p):
    p.box(84, 84, 216, 216)
    p.line([(40, 164), (40, 40), (164, 40)])

ICONS = dict(gauge=gauge, bolt=bolt, chip=chip, eye=eye, shield=shield, info=info, wrench=wrench, wheel=wheel,
             person=person, people=people, skip=skip, shirt=shirt, blade=blade, window=window, bulb=bulb, fall=fall,
             grid=grid, car=car, leaf=leaf, sweep=sweep, search=search, warn=warn, ok=ok, cpu=cpu, gear=gear,
             slice=slice_, copy=copy, shadow=shadow)

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else OUT
    os.makedirs(out, exist_ok=True)
    for name, fn in sorted(ICONS.items()):
        p = Pen()
        fn(p)
        a = p.im.resize((64, 64), Image.LANCZOS)
        im = Image.new('RGBA', (64, 64), (255, 255, 255, 0))
        im.putalpha(a)
        im.save(os.path.join(out, name + '.png'))
    print('wrote %d icons to %s' % (len(ICONS), os.path.normpath(out)))
