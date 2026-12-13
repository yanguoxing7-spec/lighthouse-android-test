#!/usr/bin/env python3
"""Generate icons.txt (base64 lines) from candidate B aurora glass icon."""
import base64, io, os
from PIL import Image
src = os.path.expanduser("~/workspace/cloud-desktop/icon-candidate-b.png")
img = Image.open(src).convert("RGB")
assert img.size == (1024, 1024), img.size
sizes = {
    "Icon-App-20x20@2x.png": 40, "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@2x.png": 58, "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@2x.png": 80, "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120, "Icon-App-60x60@3x.png": 180,
    "Icon-App-1024x1024@1x.png": 1024,
}
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, "CloudComputer", "IconSrc", "icons.txt")
lines = []
for name, size in sizes.items():
    buf = io.BytesIO()
    img.resize((size, size), Image.LANCZOS).save(buf, "PNG")
    lines.append(name + " " + base64.b64encode(buf.getvalue()).decode())
with open(out, "w") as f:
    f.write("\n".join(lines) + "\n")
img.save(os.path.join(here, "app-icon-1024.png"))
print("wrote", out, len(lines), "icons; preview updated")
