#!/usr/bin/env python3
"""Trims the black system-navigation strip the emulator leaves at the bottom of screenshots."""
import glob
from PIL import Image

for f in sorted(glob.glob("docs/screenshots/*.png")):
    im = Image.open(f).convert("RGB")
    w, h = im.size
    y = h
    while y > 0 and all(sum(im.getpixel((x, y - 1))) < 24 for x in range(0, w, 37)):
        y -= 1
    if y < h:
        im.crop((0, 0, w, y)).save(f)
        print(f"{f}: trimmed {h - y}px")
