"""python thumbcap.py px py pz tx ty tz out.png [fov_v=56]  -> 1920x1080 still from a 3x3 grid of narrow-FOV Edit captures"""
import json, math, subprocess, sys, os, re
import numpy as np
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__)); SID = "11c19c72-81e3-48c4-a545-9904fdc2fffd"
P = np.array(list(map(float, sys.argv[1:4]))); T = np.array(list(map(float, sys.argv[4:7]))); out = sys.argv[7]
VF = float(sys.argv[8]) if len(sys.argv) > 8 else 56
SRC_FOV = 34
def basis(f):
    f = f / np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f); return f, r, u
f0, r0, u0 = basis(T - P)
SRC_FOV = 26
def run(calls):
    json.dump(calls, open(os.path.join(D, "_tc.json"), "w"))
    return subprocess.run([sys.executable, os.path.join(D, "rbx.py"), os.path.join(D, "_tc.json")], capture_output=True, text=True, encoding="utf-8", cwd=D).stdout
subprocess.call(["powershell", "-File", os.path.join(D, "front.ps1")], stdout=subprocess.DEVNULL)
fov = lambda n: ["execute_luau", {"studio_id": SID, "datamodel_type": "Edit", "code": "workspace.CurrentCamera.FieldOfView = %d return 'fov'" % n}]
o = run([fov(SRC_FOV), ["screen_capture", {"studio_id": SID, "datamodel_type": "Edit", "capture_id": "probe", "camera_position": P.tolist(), "look_at_position": (P + f0 * 100).tolist()}]])
pw, ph = Image.open(os.path.join(D, re.findall(r"(shot_\d+\.png)", o)[0])).size
svf = SRC_FOV; shf = math.degrees(2 * math.atan(math.tan(math.radians(svf / 2)) * pw / ph))
W, H = 1920, 1080
ovf = VF; ohf = math.degrees(2 * math.atan(math.tan(math.radians(VF / 2)) * W / H))
def steps(span, src, k):
    st = src * k; n = int(math.ceil((span / 2) / st)) + 1
    return [i * st for i in range(-n, n + 1)]
yaws = steps(ohf, shf, 0.3); pits = steps(ovf, svf, 0.35)
dirs = []
for py in pits:
    for yx in yaws:
        d = f0 + math.tan(math.radians(yx)) * r0 + math.tan(math.radians(py)) * u0
        dirs.append(d / np.linalg.norm(d))
print("viewport", pw, ph, "grid", len(yaws), "x", len(pits), flush=True)
calls = [fov(SRC_FOV)]
for i, d in enumerate(dirs):
    calls.append(["screen_capture", {"studio_id": SID, "datamodel_type": "Edit", "capture_id": "T%d" % i, "camera_position": P.tolist(), "look_at_position": (P + d * 100).tolist()}])
calls.append(fov(70))
o = run(calls)
files = re.findall(r"(shot_\d+\.png)", o)
assert len(files) == len(dirs), o[-2000:]
GX, GY = (150, 110) if pw > 1000 else (80, 64)
srcs = []
for d, fn in zip(dirs, files):
    im = np.asarray(Image.open(os.path.join(D, fn)).convert("RGB")).astype(np.float32); h, w = im.shape[:2]
    tv = math.tan(math.radians(SRC_FOV / 2)); th = tv * w / h
    srcs.append((basis(d), im, th, tv))
tv = math.tan(math.radians(VF / 2)); th = tv * W / H
ys, xs = np.mgrid[0:H, 0:W]
U = (xs + 0.5) / W * 2 - 1; V = 1 - (ys + 0.5) / H * 2
Dd = f0[None, None] + U[..., None] * th * r0[None, None] + V[..., None] * tv * u0[None, None]
res = np.zeros((H, W, 3), np.float32); best = np.full((H, W), 9.0)
for (sf, sr, su), im, sth, stv in srcs:
    z = Dd @ sf; x = (Dd @ sr) / z / sth; y = (Dd @ su) / z / stv
    score = np.maximum(np.abs(x), np.abs(y))
    h, w = im.shape[:2]
    px = np.clip(((x + 1) / 2 * w).astype(int), 0, w - 1); py_ = np.clip(((1 - y) / 2 * h).astype(int), 0, h - 1)
    # Studio draws a pivot gizmo + crosshair at the middle of every capture: never sample from there
    gizmo = (np.abs(px - w / 2) < GX) & (np.abs(py_ - h / 2) < GY)
    ok = (z > 0) & (np.abs(x) < 0.97) & (np.abs(y) < 0.97) & (score < best) & ~gizmo
    res[ok] = im[py_[ok], px[ok]]; best[ok] = score[ok]
Image.fromarray(res.clip(0, 255).astype(np.uint8)).save(out); print("saved", out, "unfilled", int((best > 8).sum()))
