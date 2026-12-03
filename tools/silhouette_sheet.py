#!/usr/bin/env python3
"""Turn a black-on-white silhouette animation video into a sprite sheet (direction A).

Frames become a black shape with smooth alpha (no palette, no pixel grid). Cells are 4x
the game's world size (the player sprite is drawn at 0.25 scale), so the art stays crisp
on a high-resolution screen. All frames share one bounding box and are placed
bottom-centre, and --ref-height fixes the size so every sheet of a character matches.

Usage:
  python3 tools/silhouette_sheet.py art-src/v2/christian/walk.mp4 --asset christian-sil \\
      --action walk --frames 12 --fps 12 --loop --ref-height 560 --out game/assets/sprites/christian-sil/
Sheet name follows the pipeline convention read by SpriteSheets.load_folder.
"""
import argparse
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

SCALE = 4            # cell px per world px
CELL = (40, 56)      # world size of a cell, as the pixel sets
CHAR_H = 48          # world height of the standing character


def frames_from(src: Path, start: float, end: float, n: int) -> list[Image.Image]:
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(src), f"{tmp}/f%04d.png"], check=True)
        files = sorted(Path(tmp).glob("f*.png"))
        a, b = int(start * (len(files) - 1)), int(end * (len(files) - 1))
        idx = np.linspace(a, b, n).round().astype(int)
        return [Image.open(files[i]).convert("L").copy() for i in idx]


def alpha_of(img: Image.Image) -> np.ndarray:
    g = np.asarray(img, dtype=np.float32) / 255.0
    return np.clip((0.8 - g) / 0.6, 0.0, 1.0)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("--asset", required=True)
    ap.add_argument("--action", required=True)
    ap.add_argument("--frames", type=int, default=8)
    ap.add_argument("--fps", type=int, default=10)
    ap.add_argument("--loop", action="store_true")
    ap.add_argument("--start", type=float, default=0.0)
    ap.add_argument("--end", type=float, default=1.0)
    ap.add_argument("--ref-height", type=float, required=True,
                    help="standing height in source px that maps to the character height")
    ap.add_argument("--cell-w", type=int, default=CELL[0], help="cell width in world px")
    ap.add_argument("--pose-only", action="store_true",
                    help="bottom-align each frame on its own (in-air poses: the game moves the body)")
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    n = args.frames + (1 if args.loop else 0)
    frames = frames_from(Path(args.src), args.start, args.end, n)
    if args.loop:
        frames = frames[:-1]          # the last equals the first in a loop
    alphas = [alpha_of(f) for f in frames]
    union = np.max(np.stack(alphas), axis=0) > 0.5
    ys, xs = np.nonzero(union)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    k = CHAR_H * SCALE / args.ref_height
    cw, ch = args.cell_w * SCALE, CELL[1] * SCALE
    cols = min(len(frames), 4)
    rows = (len(frames) + cols - 1) // cols
    sheet = Image.new("RGBA", (cw * cols, ch * rows), (0, 0, 0, 0))
    for i, a in enumerate(alphas):
        fy0, fy1 = y0, y1
        if args.pose_only:
            rows_on = np.nonzero((a > 0.5).any(axis=1))[0]
            fy0, fy1 = rows_on.min(), rows_on.max() + 1
        crop = Image.fromarray((a[fy0:fy1, x0:x1] * 255).astype(np.uint8))
        w, h = max(1, round(crop.width * k)), max(1, round(crop.height * k))
        crop = crop.resize((w, h), Image.LANCZOS)
        cell = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        shape = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        shape.putalpha(crop)
        cell.alpha_composite(shape, ((cw - w) // 2, max(0, ch - h)))
        sheet.alpha_composite(cell, ((i % cols) * cw, (i // cols) * ch))
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    name = f"{args.asset}_{args.action}_f{len(frames)}_{cw}x{ch}_g{cols}x{rows}_fps{args.fps}_{'loop' if args.loop else 'once'}.png"
    sheet.save(out / name)
    print(f"{out / name}: {len(frames)} frames, subject {x1 - x0}x{y1 - y0} source px, scale {k:.3f}")


if __name__ == "__main__":
    main()
