#!/usr/bin/env python3
"""Generate the app icon: dark navy background, white monitor + cloud.
Icons are stored as base64 text lines in IconSrc/icons.txt because the
GitHub connector push only accepts UTF-8 text; the workflow decodes them
back to PNGs into AppIcon.appiconset before building."""
import base64
import io
import os

from PIL import Image, ImageDraw

SS = 4  # supersampling factor for smooth edges
S = 1024 * SS
img = Image.new("RGB", (S, S))
px = img.load()
top, bottom = (10, 26, 47), (13, 59, 66)  # deep navy -> dark teal
for y in range(S):
    t = y / (S - 1)
    c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
    for x in range(S):
        px[x, y] = c

d = ImageDraw.Draw(img)
white = (255, 255, 255)
accent = (74, 222, 128)  # green status dot


def sc(v):
    return v * SS


# Monitor outline
d.rounded_rectangle([sc(182), sc(222), sc(842), sc(682)], radius=sc(56),
                    outline=white, width=sc(42))
# Cloud inside the screen
d.ellipse([sc(352), sc(400), sc(560), sc(560)], fill=white)
d.ellipse([sc(470), sc(340), sc(700), sc(560)], fill=white)
d.rounded_rectangle([sc(352), sc(470), sc(700), sc(560)], radius=sc(45),
                    fill=white)
# Stand
d.rectangle([sc(482), sc(682), sc(542), sc(762)], fill=white)
d.rounded_rectangle([sc(362), sc(762), sc(662), sc(802)], radius=sc(20),
                    fill=white)
# Green status dot, bottom-right of the screen
d.ellipse([sc(716), sc(576), sc(788), sc(648)], fill=accent)

img = img.resize((1024, 1024), Image.LANCZOS)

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

here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, "CloudComputer", "IconSrc", "icons.txt")
os.makedirs(os.path.dirname(out), exist_ok=True)
lines = []
for name, size in sizes.items():
    buf = io.BytesIO()
    img.resize((size, size), Image.LANCZOS).save(buf, "PNG")
    lines.append(name + " " + base64.b64encode(buf.getvalue()).decode())
with open(out, "w") as f:
    f.write("\n".join(lines) + "\n")

preview = os.path.join(here, "app-icon-1024.png")
img.save(preview)
print("wrote", out, "and", preview)
