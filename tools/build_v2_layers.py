#!/usr/bin/env python3
"""Build direction-A (silhouette) backdrop layers from black-on-white sources.

Each silhouette source becomes:
  layer_<name>.png       the silhouette as a white shape with smooth (anti-aliased) alpha,
                         tinted in the engine for depth (fog colour per layer)
  layer_<name>_glow.png  its enclosed openings (windows) as a warm mask, lit in the engine
The sky is copied as an opaque painting. Every layer is mirrored once so it repeats
without a seam, and cropped to its content so no empty white is kept.

Usage: python3 tools/build_v2_layers.py stage1
Reads art-src/v2/<stage>/ and writes game/assets/env/<stage>_v2/.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

REPO = Path(__file__).resolve().parent.parent
# name: (source, height of the saved texture in px, keep windows)
LAYERS = {
    "far": ("far-city.png", 360, True),
    "houses": ("houses.png", 600, True),
    "front": ("foreground.png", 420, False),
}
SKY_HEIGHT = 720


def mirror(img: Image.Image) -> Image.Image:
    out = Image.new(img.mode, (img.width * 2, img.height))
    out.paste(img, (0, 0))
    out.paste(img.transpose(Image.FLIP_LEFT_RIGHT), (img.width, 0))
    return out


def _windows(holes: Image.Image) -> Image.Image:
    """Keep the openings shaped like windows (small, mostly rectangular) and light about
    two in three of them; gaps between timbers or between houses stay dark. holes: L
    image, 255 where an enclosed opening is. Works with PIL's C operations only."""
    rng = np.random.default_rng(7)
    w, h = holes.size
    lab = holes.copy()
    keep = Image.new("L", holes.size, 0)
    arr = np.asarray(holes)
    ys, xs = np.nonzero(arr == 255)
    value = 1
    for y, x in zip(ys[::5], xs[::5]):
        if lab.getpixel((int(x), int(y))) != 255:
            continue
        value = value % 250 + 1
        ImageDraw.floodfill(lab, (int(x), int(y)), value)
        mask = lab.point(lambda p, v=value: 255 if p == v else 0)
        lab.paste(0, mask=mask)              # done with it: never matched again
        box = mask.getbbox()
        area = mask.histogram()[255]
        bw, bh = box[2] - box[0], box[3] - box[1]
        if area >= 20 and bh < h * 0.12 and bw < w * 0.03 and area / float(bw * bh) > 0.7 and rng.random() < 0.68:
            keep.paste(255, mask=mask)
    glow = Image.new("RGBA", holes.size, (255, 196, 110, 0))
    glow.putalpha(keep)
    return glow


def silhouette(src: Path, height: int, windows: bool) -> tuple[Image.Image, Image.Image | None]:
    grey = np.asarray(Image.open(src).convert("L"), dtype=np.float32) / 255.0
    alpha = np.clip((0.85 - grey) / 0.7, 0.0, 1.0)          # black -> 1, white -> 0, soft edge
    rows = np.where(alpha.max(axis=1) > 0.5)[0]
    top, bottom = int(rows[0]), int(rows[-1]) + 1
    alpha = alpha[top:bottom]
    a_img = Image.fromarray((alpha * 255).astype(np.uint8))
    w = round(a_img.width * height / a_img.height)
    a_img = a_img.resize((w, height), Image.LANCZOS)      # work at the saved size: fast
    glow = None
    if windows:
        # openings not connected to the open sky are windows: fill the outside from the top edge
        outside = a_img.point(lambda p: 255 if p > 127 else 0)
        for x in range(0, outside.width, 4):
            if outside.getpixel((x, 0)) == 0:
                ImageDraw.floodfill(outside, (x, 0), 128)
        holes = outside.point(lambda p: 255 if p == 0 else 0)
        glow = _windows(holes)
    sil = Image.new("RGBA", a_img.size, (255, 255, 255, 0))   # white: the engine tints it
    sil.putalpha(a_img)
    return sil, glow


def main(stage: str) -> None:
    src = REPO / "art-src" / "v2" / stage
    out = REPO / "game" / "assets" / "env" / f"{stage}_v2"
    out.mkdir(parents=True, exist_ok=True)
    sky = Image.open(src / "sky.png").convert("RGB")
    sky = sky.resize((round(sky.width * SKY_HEIGHT / sky.height), SKY_HEIGHT), Image.LANCZOS)
    mirror(sky).save(out / "layer_sky.png")
    print(f"layer_sky: {sky.width * 2}x{SKY_HEIGHT}")
    for name, (file, height, windows) in LAYERS.items():
        sil, glow = silhouette(src / file, height, windows)
        mirror(sil).save(out / f"layer_{name}.png")
        if glow is not None:
            mirror(glow).save(out / f"layer_{name}_glow.png")
        print(f"layer_{name}: {sil.width * 2}x{sil.height}{' + glow' if glow is not None else ''}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "stage1")
