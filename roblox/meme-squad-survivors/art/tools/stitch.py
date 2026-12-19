import json, math, sys, numpy as np
from PIL import Image
calls = [c for c in json.load(open(sys.argv[1])) if c[0] == "screen_capture"]
files = sys.argv[2].split(",")
out, W, H, VF = sys.argv[3], 1920, 1080, float(sys.argv[4]) if len(sys.argv) > 4 else 52
def basis(f):
    f = f / np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f); return f, r, u
srcs = []
for c, fn in zip(calls, files):
    p = np.array(c[1]["camera_position"], float); l = np.array(c[1]["look_at_position"], float)
    im = np.asarray(Image.open(fn).convert("RGB")).astype(np.float32); h, w = im.shape[:2]
    tv = math.tan(math.radians(35)); th = tv * w / h
    srcs.append((basis(l - p), im, th, tv))
# target looks along the middle capture's direction
f, r, u = srcs[len(srcs) // 2][0]
tv = math.tan(math.radians(VF / 2)); th = tv * W / H
ys, xs = np.mgrid[0:H, 0:W]
U = (xs + 0.5) / W * 2 - 1; V = 1 - (ys + 0.5) / H * 2
D = f[None, None] + U[..., None] * th * r[None, None] + V[..., None] * tv * u[None, None]
res = np.zeros((H, W, 3), np.float32); best = np.full((H, W), 9.0)
for (sf, sr, su), im, sth, stv in srcs:
    z = D @ sf; x = (D @ sr) / z / sth; y = (D @ su) / z / stv
    ok = (z > 0) & (np.abs(x) < 0.97) & (np.abs(y) < 1) & (np.abs(x) < best)
    h, w = im.shape[:2]
    px = np.clip(((x + 1) / 2 * w).astype(int), 0, w - 1); py = np.clip(((1 - y) / 2 * h).astype(int), 0, h - 1)
    res[ok] = im[py[ok], px[ok]]; best[ok] = np.abs(x[ok])
Image.fromarray(res.clip(0, 255).astype(np.uint8)).save(out); print("ok", (best > 8).sum(), "unfilled px")
