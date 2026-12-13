#!/usr/bin/env python3
"""Generate the app icon (deep green, white monitor + cloud) and store it
as base64 text lines in IconSrc/icons.txt, because the GitHub connector
push only accepts UTF-8 text. The workflow decodes them back to PNGs."""
import base64
import io
import os

from PIL import Image, ImageDraw

S = 1024
img = Image.new("RGB", (S, S))
px = img.load()
top, bottom = (23, 77, 43), (46, 125, 70)
for y in range(S):
    t = y / (S - 1)
    c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
    for x in range(S):
        px[x, y] = c

d = ImageDraw.Draw(img)
white = (255, 255, 255)

# Monitor outline
d.rounded_rectangle([182, 232, 842, 692], radius=56, outline=white, width=40)
# Cloud inside the screen
d.ellipse([352, 400, 560, 560], fill=white)
d.ellipse([470, 340, 700, 560], fill=white)
d.rounded_rectangle([352, 470, 700, 560], radius=45, fill=white)
# Stand + base
d.rectangle([482, 692, 542, 780], fill=white)
d.rounded_rectangle([332, 780, 692, 824], radius=22, fill=white)

sizes = {
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-1024x1024@1x.png": 1024,
}

out_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                       "CloudComputer", "IconSrc")
os.makedirs(out_dir, exist_ok=True)
lines = []
for name, size in sizes.items():
    buf = io.BytesIO()
    img.resize((size, size), Image.LANCZOS).save(buf, "PNG")
    lines.append(name + " " + base64.b64encode(buf.getvalue()).decode())
with open(os.path.join(out_dir, "icons.txt"), "w") as f:
    f.write("\n".join(lines) + "\n")
print("icons.txt written:", sum(len(l) for l in lines), "chars")
