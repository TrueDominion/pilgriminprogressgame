#!/usr/bin/env python3
"""Art-first City strip (2026-12-03): build continuation canvases and stitch the painted
screens into one long picture, then cut it into level panels.

  canvas <prev.png> <out.png>      right third of the previous screen on the left of a grey
                                   canvas, for the next screen to be painted onto
  stitch <out.png> s1.png s2.png   join screens: each next screen overlaps the previous one by
                                   OVERLAP source px; the join follows the lowest-difference
                                   vertical path through the overlap, feathered a few px
  panels <strip.png> <name> <scale> <width>
                                   key, shrink to the art grid, palette-lock, cut into panels
                                   game/assets/env/city_c/<name>_<i>.png of <width> art px
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_city_c import ENV, magenta_alpha, shrink, to_palette  # noqa: E402
from build_art_first import read_palette  # noqa: E402

W, H = 3168, 1344
OVERLAP = W // 3
GREY = (128, 128, 128)


def canvas(prev: str, out: str) -> None:
    p = Image.open(prev).convert("RGB")
    c = Image.new("RGB", (W, H), GREY)
    c.paste(p.crop((W - OVERLAP, 0, W, H)), (0, 0))
    c.save(out)


def seam(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    """Per row, the column where a hands over to b: a min-cost top-to-bottom path."""
    cost = np.abs(a.astype(int) - b.astype(int)).sum(-1).astype(float)
    h, w = cost.shape
    # keep the cut away from the very edges of the overlap
    edge = np.minimum(np.arange(w), w - 1 - np.arange(w))
    cost += np.where(edge < w // 8, 1e4, 0)
    acc = cost.copy()
    for y in range(1, h):
        prev = acc[y - 1]
        best = np.minimum(prev, np.minimum(np.r_[np.inf, prev[:-1]], np.r_[prev[1:], np.inf]))
        acc[y] += best
    path = np.zeros(h, int)
    path[-1] = int(acc[-1].argmin())
    for y in range(h - 2, -1, -1):
        x = path[y + 1]
        lo, hi = max(0, x - 1), min(w, x + 2)
        path[y] = lo + int(acc[y, lo:hi].argmin())
    return path


def stitch(out: str, screens: list[str]) -> None:
    strip = np.asarray(Image.open(screens[0]).convert("RGB")).astype(float)
    for s in screens[1:]:
        nxt = np.asarray(Image.open(s).convert("RGB").resize((W, H))).astype(float)
        x0 = strip.shape[1] - OVERLAP
        a, b = strip[:, x0:], nxt[:, :OVERLAP]
        path = seam(a, b)
        cols = np.arange(OVERLAP)[None, :]
        t = np.clip((cols - path[:, None] + 6) / 12.0, 0.0, 1.0)[..., None]   # 12 px feather
        joined = a * (1 - t) + b * t
        strip = np.concatenate([strip[:, :x0], joined, nxt[:, OVERLAP:]], axis=1)
        print(f"{s}: seam mean x {path.mean():.0f} of {OVERLAP}, mean diff "
              f"{np.abs(a - b).mean():.1f}")
    Image.fromarray(strip.round().astype(np.uint8)).save(out)
    print(f"{out}: {strip.shape[1]}x{strip.shape[0]}")


def panels(strip: str, name: str, scale: float, width: int) -> None:
    im = Image.open(strip).convert("RGB")
    rgba = im.convert("RGBA")
    rgba.putalpha(Image.fromarray(magenta_alpha(np.asarray(im))))
    art = to_palette(shrink(rgba, scale), read_palette())
    print(f"strip at art scale: {art.width}x{art.height}")
    for i, x in enumerate(range(0, art.width, width)):
        part = art.crop((x, 0, min(art.width, x + width), art.height))
        path = ENV / f"{name}_{i}.png"
        part.save(path)
        print(f"{path.name}: x {x}, {part.width}x{part.height}")
    art.save(ENV.parent.parent.parent.parent / "art-src" / "c" / "city_full" / f"{name}_art.png")


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "canvas":
        canvas(sys.argv[2], sys.argv[3])
    elif cmd == "stitch":
        stitch(sys.argv[2], sys.argv[3:])
    elif cmd == "panels":
        panels(sys.argv[2], sys.argv[3], float(sys.argv[4]), int(sys.argv[5]))
