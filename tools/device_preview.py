#!/usr/bin/env python3
"""Show how a concept frame would look on a phone at each candidate pixel density.

The scene is cropped so Christian fills the same share of the screen as in the game
(48 of 294 rows at 480x270 on an iPhone), shrunk to the game's view for each option,
locked to a palette (pixel options only), then scaled up by whole numbers as the game does.
Output is at the phone's own pixel size, so viewing it full screen on the phone is exact.

Usage: python3 tools/device_preview.py SRC CX FEET_Y CHR_H OUT_DIR
"""
import sys
from pathlib import Path
from PIL import Image

PHONE = (2556, 1179)          # iPhone 15 Pro / 16 class screen in pixels (verify per model)
OPTIONS = [                    # name, minimum view, palette colours (0 = keep the source colours)
    ("1-480x270", (480, 270), 0),
    ("2-960x540", (960, 540), 0),
    ("3-1920x1080", (1920, 1080), 0),
]
FEET = 0.648                   # player feet sit this far down the screen (camera 40 px above)


def view_of(min_view):
    k = max(1, min(PHONE[0] // min_view[0], PHONE[1] // min_view[1]))
    return k, (PHONE[0] // k, PHONE[1] // k)


def main(src, cx, feet_y, chr_h, out):
    img = Image.open(src).convert("RGB")
    share = 48 / view_of((480, 270))[1][1]          # Christian's share of screen height
    vh = chr_h / share
    vw = vh * PHONE[0] / PHONE[1]
    box = (round(cx - vw / 2), round(feet_y - FEET * vh), round(cx + vw / 2), round(feet_y + (1 - FEET) * vh))
    scene = img.crop(box)
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    for name, mv, colours in OPTIONS:
        k, view = view_of(mv)
        small = scene.resize(view, Image.BOX if view[1] < scene.height else Image.LANCZOS)
        if colours:
            small = small.quantize(colours, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        big = small.resize((view[0] * k, view[1] * k), Image.NEAREST)
        screen = Image.new("RGB", PHONE, (0, 0, 0))
        screen.paste(big, ((PHONE[0] - big.width) // 2, (PHONE[1] - big.height) // 2))
        screen.save(out / f"{name}.png")
        print(f"{name}: view {view[0]}x{view[1]} at {k}x, Christian {chr_h * view[1] / scene.height:.0f} px tall")


if __name__ == "__main__":
    a = sys.argv
    main(a[1], float(a[2]), float(a[3]), float(a[4]), a[5])
