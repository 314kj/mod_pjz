"""python cap.py ox oy oz out.jpg  -> locked-camera 16:9 capture (5 yawed shots stitched)"""
import json, math, subprocess, sys, os, re
D = os.path.dirname(os.path.abspath(__file__)); SID = "a0c991e1-4902-4c2e-a0af-06b1fa929f36"
ox, oy, oz = map(float, sys.argv[1:4]); out = sys.argv[4]
P = [ox, oy + 175, oz + 230]; d = [0, -175, -230]
calls = [["execute_luau", {"studio_id": SID, "datamodel_type": "Edit", "code": "workspace.CurrentCamera.FieldOfView = 70 return 'fov'"}]]
for yaw in [-44, -30, -15, 0, 15, 30, 44]:
    a = math.radians(yaw)
    calls.append(["screen_capture", {"studio_id": SID, "datamodel_type": "Edit", "capture_id": "C%d" % yaw, "camera_position": P, "look_at_position": [P[0] + d[2] * math.sin(a), P[1] + d[1], P[2] + d[2] * math.cos(a)]}])
json.dump(calls, open(os.path.join(D, "_cap.json"), "w"))
subprocess.call(["powershell", "-File", os.path.join(D, "front.ps1")], stdout=subprocess.DEVNULL)
o = subprocess.run([sys.executable, os.path.join(D, "rbx.py"), os.path.join(D, "_cap.json")], capture_output=True, text=True, encoding="utf-8", cwd=D).stdout
files = re.findall(r"(shot_\d+\.png)", o)
if len(files) != 7: print(o); sys.exit(1)
subprocess.call([sys.executable, os.path.join(D, "stitch.py"), os.path.join(D, "_cap.json"), ",".join(os.path.join(D, f) for f in files), os.path.join(D, "_pano.png"), "56"])
from PIL import Image
Image.open(os.path.join(D, "_pano.png")).convert("RGB").save(out, quality=88); print("saved", out)
