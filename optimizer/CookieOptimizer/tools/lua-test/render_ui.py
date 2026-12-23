#!/usr/bin/env python3
"""Draws the Cookie Slicer window to PNG files with the mod's real Lua (ui_stubs.lua), to look
at a layout change without the game. Needs lupa and Pillow, and a font file with Thai letters:
  python3 -I render_ui.py <font.ttf> <out dir> [TH|EN]
The game's own fonts are not used, so sizes are close, not exact."""
import json, os, sys
from lupa import lua51
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.normpath(os.path.join(HERE, '..', '..', '..', 'CookieSlicer', 'Contents', 'mods', 'CookieSlicer', '42', 'media', 'lua'))
font_file, out = sys.argv[1], sys.argv[2]
lang = sys.argv[3] if len(sys.argv) > 3 else 'TH'
SIZES = {'Small': 15, 'Medium': 18, 'Large': 24, 'Massive': 44}
FONTS = {k: ImageFont.truetype(font_file, v) for k, v in SIZES.items()}

rt = lua51.LuaRuntime(unpack_returned_tuples=True)
g = rt.globals()
g.MOD_LUA, g.TEST_DIR = LUA, HERE
t = rt.eval('{}')
with open(os.path.join(LUA, 'shared', 'Translate', lang, 'UI.json'), encoding='utf-8') as f:
    for k, v in json.load(f).items():
        t[k] = v.replace('%%', '%')
g.TEXTS = t
rt.execute(open(os.path.join(HERE, 'prelude.lua'), encoding='utf-8').read())
rt.execute('dofile(TEST_DIR .. "/ui_stubs.lua")')
for k, v in SIZES.items():
    g.FONT_H[k] = int(v * 1.3)
g.MEASURE = lambda font, s: int(FONTS[font].getlength(s))

def paint(panel, shot, sw=1920, sh=1080):
    base = Image.new('RGB', (sw, sh))
    px = base.load()
    for y in range(sh):  # something like a game behind it
        c = (int(27 + 16 * y / sh), int(42 + 4 * y / sh), int(34 - 8 * y / sh))
        for x in range(0, sw):
            px[x, y] = c
    layer, clip = base.convert('RGBA'), None
    stack = None
    for d in g.DRAWS.values():
        k = d.k
        ox, oy = panel.x, panel.y
        if k == 'clip':
            stack, clip = layer, (int(ox + d.x), int(oy + d.y), int(ox + d.x + d.w), int(oy + d.y + d.h))
            layer = Image.new('RGBA', stack.size, (0, 0, 0, 0))
            continue
        if k == 'unclip':
            part = layer.crop(clip)
            stack.alpha_composite(part, (clip[0], clip[1]))
            layer, clip, stack = stack, None, None
            continue
        col = (int(d.r * 255), int(d.g * 255), int(d.b * 255), int(max(0, min(1, d.a or 1)) * 255))
        if k == 'tex':
            ic = Image.open(os.path.join(LUA, '..', 'ui', 'CookieSlicer', d.name + '.png')).resize((int(d.w), int(d.h)), Image.LANCZOS)
            tint = Image.new('RGBA', ic.size, col[:3] + (255,))
            tint.putalpha(ic.getchannel('A').point(lambda v: int(v * col[3] / 255)))
            layer.alpha_composite(tint, (int(ox + d.x), int(oy + d.y)))
            continue
        if k == 'text':
            ImageDraw.Draw(layer).text((ox + d.x, oy + d.y), d.s, font=FONTS[d.font], fill=col)
            continue
        x0, y0, x1, y1 = int(ox + d.x), int(oy + d.y), int(ox + d.x + d.w) - 1, int(oy + d.y + d.h) - 1
        if x1 < x0 or y1 < y0:
            continue
        tile = Image.new('RGBA', layer.size, (0, 0, 0, 0))
        dr = ImageDraw.Draw(tile)
        if k == 'rect':
            dr.rectangle((x0, y0, x1, y1), fill=col)
        else:
            dr.rectangle((x0, y0, x1, y1), outline=col)
        layer.alpha_composite(tile)
    m = 30
    box = (max(0, int(panel.x) - m), max(0, int(panel.y) - m), min(sw, int(panel.x + panel.width) + m), min(sh, int(panel.y + panel.height) + m))
    layer.convert('RGB').crop(box).save(os.path.join(out, shot + '.png'))

draw = rt.eval('''function(scene, page, mx, my, glass)
    UI_SCENE(scene)
    CookieSlicer.settings.glass = glass and 1 or 0
    CookieSlicerWindow.toggle()
    local w = CookieSlicerWindow.instance
    w.page = page
    MOUSE_X, MOUSE_Y = -1000, -1000
    w:render()
    if mx then MOUSE_X, MOUSE_Y = w.x + mx, w.y + my end
    DRAWS = {}
    w:render()
    return w
end''')
os.makedirs(out, exist_ok=True)
SHOTS = [('ram', 'ov'), ('fine', 'ov'), ('menu', 'ov'), ('ram', 'smooth'), ('menu', 'smooth'), ('ram', 'ram'), ('ram', 'check'),
         ('other', 'check'), ('fine', 'about'), ('admin', 'admin'), ('fine', 'shader')]
for scene, page in SHOTS:
    paint(draw(scene, page, None, None, False), '%s_%s_%s' % (lang, page, scene))
for st in ('off', 'armed', 'early', 'quiet', 'me', 'cmp', 'cmpnone', 'server', 'srvoff', 'srvarmed', 'srvnone'):  # the Heavy mods tab
    paint(rt.eval('''function(st)
        UI_SCENE("admin")
        CookieSlicer.settings.glass = 0
        UI_HEAVY(st)
        CookieSlicerWindow.toggle()
        local w = CookieSlicerWindow.instance
        w.page = "heavy"
        MOUSE_X, MOUSE_Y = -1000, -1000
        w:render()
        DRAWS = {}
        w:render()
        return w
    end''')(st), '%s_heavy_%s' % (lang, st))
paint(draw('ram', 'smooth', 300, 285, False), lang + '_smooth_tip')
paint(draw('ram', 'ov', None, None, True), lang + '_ov_glass')
if lang == 'TH':  # the window switched to English inside a Thai game
    rt.execute('CookieSlicer.gameThai = nil CookieSlicer.setLang("EN")')
    paint(draw('ram', 'smooth', None, None, False), 'TH_smooth_switched_to_EN')
    rt.execute('CookieSlicer.setLang("auto")')
mini = rt.eval('''function()
    UI_SCENE("ram")
    CookieSlicerMini.show()
    DRAWS = {}
    CookieSlicerMini.instance:render()
    CookieSlicerMini.instance:render()
    DRAWS = {}
    CookieSlicerMini.instance:render()
    return CookieSlicerMini.instance
end''')
paint(mini(), lang + '_mini')
print('written to', out)
