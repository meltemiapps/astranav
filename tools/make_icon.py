#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Builds the square, edge-to-edge App Store icon and the in-app logo from the supplied artwork."""
import json, pathlib
from PIL import Image, ImageDraw, ImageFilter
ROOT = pathlib.Path(__file__).resolve().parent.parent
INSET = 46                      # trims the rounded rim of the source tile
src = Image.open(ROOT / "design/icon-source.jpg").convert("RGB")
w = src.width
img = src.crop((INSET, INSET, w - INSET, w - INSET)).resize((1024, 1024), Image.LANCZOS)

# The rim still shows in the corners: cover it with a smooth sea gradient taken from just inside it.
def mean(x, y, r=14):
    box = img.crop((x - r, y - r, x + r, y + r)).resize((1, 1), Image.BOX)
    return box.getpixel((0, 0))
k = 150
corners = Image.new("RGB", (2, 2))
for i, (x, y) in enumerate([(k, k), (1024 - k, k), (k, 1024 - k), (1024 - k, 1024 - k)]):
    corners.putpixel((i % 2, i // 2), tuple(int(c * 0.86) for c in mean(x, y)))
fill = corners.resize((1024, 1024), Image.BICUBIC)
mask = Image.new("L", (1024, 1024), 255)
ImageDraw.Draw(mask).rounded_rectangle((34, 34, 990, 990), radius=250, fill=0)
mask = mask.filter(ImageFilter.GaussianBlur(20))
icon = Image.composite(fill, img, mask)
assets = ROOT / "App/Resources/Assets.xcassets"
def write(folder, contents, image=None, name=None):
    d = assets / folder; d.mkdir(parents=True, exist_ok=True)
    if image: image.save(d / name)
    (d / "Contents.json").write_text(json.dumps({**contents, "info": {"author": "xcode", "version": 1}}, indent=2))
icon.save(ROOT / "design/AppIcon-1024.png")
write("", {})
write("AppIcon.appiconset", {"images": [{"filename": "AppIcon-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}]}, icon, "AppIcon-1024.png")
write("Logo.imageset", {"images": [{"filename": "Logo.png", "idiom": "universal"}]}, icon.resize((512, 512), Image.LANCZOS), "Logo.png")
def colour(name, r, g, b):
    write(f"{name}.colorset", {"colors": [{"idiom": "universal", "color": {"color-space": "srgb", "components": {"red": r, "green": g, "blue": b, "alpha": "1.000"}}}]})
colour("AccentColor", "0x48", "0xCA", "0xE4")
colour("LaunchBackground", "0x03", "0x25", "0x4C")
