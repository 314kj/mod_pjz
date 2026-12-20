"""python overlay.py in.png out.png title_cx title_cy [pop x y text size ...]  -> title + damage pops"""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
F = "C:/Windows/Fonts/seguibl.ttf"
im = Image.open(sys.argv[1]).convert("RGBA")
W, H = im.size
cx, cy = int(sys.argv[3]), int(sys.argv[4])


def text_layer(txt, size, top, bot, stroke, cx, cy, angle=0, outline=(58, 30, 14)):
    font = ImageFont.truetype(F, size)
    pad = stroke * 3 + 20
    l, t, r, b = font.getbbox(txt, stroke_width=stroke)
    w, h = r - l + pad * 2, b - t + pad * 2
    # outline + drop shadow
    base = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    sh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(sh).text((pad - l + 8, pad - t + 12), txt, font=font, fill=(0, 0, 0, 150), stroke_width=stroke, stroke_fill=(0, 0, 0, 150))
    sh = sh.filter(ImageFilter.GaussianBlur(6))
    d.text((pad - l, pad - t), txt, font=font, fill=outline, stroke_width=stroke, stroke_fill=outline)
    # gradient fill
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).text((pad - l, pad - t), txt, font=font, fill=255)
    grad = Image.new("RGBA", (w, h))
    gd = ImageDraw.Draw(grad)
    for y in range(h):
        k = min(max((y - pad) / max(1, h - 2 * pad), 0), 1)
        gd.line([(0, y), (w, y)], fill=tuple(int(top[i] * (1 - k) + bot[i] * k) for i in range(3)) + (255,))
    # glossy highlight on the upper half
    hl = Image.new("L", (w, h), 0)
    ImageDraw.Draw(hl).rectangle([0, 0, w, pad + (h - 2 * pad) * 0.42], fill=70)
    white = Image.new("RGBA", (w, h), (255, 255, 255, 255))
    grad = Image.composite(Image.blend(grad, white, 0.0), grad, Image.new("L", (w, h), 0))
    grad.paste(white, (0, 0), Image.composite(hl, Image.new("L", (w, h), 0), mask))
    out = Image.alpha_composite(sh, base)
    out.paste(grad, (0, 0), mask)
    if angle:
        out = out.rotate(angle, resample=Image.BICUBIC, expand=True)
    return out, (cx - out.width // 2, cy - out.height // 2)


layers = []
l1 = text_layer("HAMSTER", 190, (255, 236, 120), (255, 150, 40), 16, cx, cy - 92, 3)
l2 = text_layer("SURVIVAL", 150, (255, 255, 255), (150, 230, 120), 14, cx + 20, cy + 66, 3, outline=(30, 60, 20))
layers += [l1, l2]
a = sys.argv[5:]
for i in range(0, len(a), 4):
    x, y, t, s = int(a[i]), int(a[i + 1]), a[i + 2], int(a[i + 3])
    col = ((255, 240, 120), (255, 150, 30)) if t.endswith("!") else ((255, 255, 255), (255, 200, 200))
    layers.append(text_layer(t, s, col[0], col[1], max(6, s // 9), x, y, -8, outline=(150, 20, 40)))
for lay, pos in layers:
    im.alpha_composite(lay, (max(0, pos[0]), max(0, pos[1])))
im.convert("RGB").save(sys.argv[2], quality=95)
print("ok", sys.argv[2])
