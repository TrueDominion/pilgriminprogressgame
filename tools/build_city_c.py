#!/usr/bin/env python3
"""Build the direction C City test assets and the new title art (2026-12-03).

Every image is cut from its generated source, keyed (magenta), shrunk to the game's
art grid (2 art pixels per world pixel, display.json art_density) and locked to one
shared palette, design/palette-c.gpl, which is built here from the same sources.
The sky is the exception: it stays a soft painting behind the pixel layers.

Sizes follow one rule: Christian is 96 art pixels tall, so the ground, props and house
fronts are scaled to stand next to him (see SCALE notes below). Sources are in
art-src/c/ (Git LFS); outputs go to game/assets/env/city_c/ and game/assets/ui/title_c/.

Usage: python3 tools/build_city_c.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parent.parent
SRC = REPO / "art-src" / "c"
ENV = REPO / "game" / "assets" / "env" / "city_c"
UI = REPO / "game" / "assets" / "ui" / "title_c"
PALETTE = REPO / "design" / "palette-c.gpl"
COLOURS = 64

# Ground: the generated cobble band is 230 source px; 0.1016 makes it 23 art px, which
# is also the source's own pixel pitch (about 9.8 source px per art pixel).
GROUND = 0.1016
# Details sheet: its cobble band is 139 source px, so 0.165 matches the ground's band.
DETAIL = 0.165
# Props: a crate is 329 source px; 0.097 makes it 32 art px (one 16 px world tile).
PROP = 0.097
# Under-street details sheet (its item 6, a pit side, is not used: the shader crumbles the
# strip instead): 0.11 puts its rocks and weeds at the size of the strip's own.
UNDER = 0.11

# name: (source, crop box or None, scale or (w, h) target, key magenta, palette)
JOBS = {
    # env/city_c
    "ground": ("city/ground.png", (0, 470, 3168, 1344), GROUND, True, True),
    "end_right": ("city/details.png", (101, 607, 1062, 1213), DETAIL, True, True),
    "step": ("city/details.png", (1640, 114, 2427, 872), DETAIL, True, True),
    "drain": ("city/details.png", (76, 101, 758, 531), DETAIL, True, True),
    "cellar": ("city/details.png", (897, 114, 1572, 435), DETAIL, True, True),
    "roots": ("city/details.png", (1845, 973, 2397, 1385), DETAIL, True, True),
    "plank": ("city/details.png", (101, 1385, 1269, 1522), DETAIL, True, True),
    "pot": ("city/details.png", (1365, 1335, 1800, 1580), DETAIL, True, True),
    "puddle": ("city/details.png", (1883, 1479, 2402, 1593), DETAIL, True, True),
    "crate": ("city/props.png", (341, 164, 670, 493), PROP, True, True),
    "crates": ("city/props.png", (981, 56, 1555, 551), PROP, True, True),
    "barrel": ("city/props.png", (1871, 121, 2169, 501), PROP, True, True),
    "stairs": ("city/props.png", (253, 607, 890, 880), PROP, True, True),
    "balcony": ("city/props.png", (1474, 569, 2318, 903), PROP, True, True),
    "cart": ("city/props.png", (131, 981, 814, 1638), PROP, True, True),
    "lamp": ("city/props.png", (1234, 905, 1669, 1626), PROP, True, True),
    "sign": ("city/props.png", (1883, 1042, 2275, 1623), PROP, True, True),
    # under-street details (city/under_details.png): the cellar room is about one and a half
    # Christians wide
    "cellar_room": ("city/under_details.png", (90, 70, 1040, 770), UNDER, True, True),
    "rocks": ("city/under_details.png", (1140, 160, 1740, 530), UNDER, True, True),
    "boulder": ("city/under_details.png", (1860, 100, 2430, 550), UNDER, True, True),
    "weeds": ("city/under_details.png", (170, 820, 890, 1190), UNDER, True, True),
    "pipe": ("city/under_details.png", (1010, 690, 1640, 1180), UNDER, True, True),
    "wheel": ("city/under_details.png", (120, 1250, 780, 1600), UNDER, True, True),
    "bones": ("city/under_details.png", (920, 1320, 1490, 1590), UNDER, True, True),
    "far": ("city/far.png", (0, 620, 3168, 1150), 0.125, True, True),
    "mid": ("city/mid.png", None, 0.15, True, True),
    "under": ("city/under_a.png", (0, 50, 3168, 1344), GROUND, False, True),   # below the street; tiles
    # earth, brick and stone for the band between a raised street and the shared dirt floor
    "under_fill": ("city/under_b.png", (0, 100, 3168, 1100), GROUND, False, True),
    "front": ("city/fg_b.png", (0, 420, 3168, 1344), 0.15, True, True),
    "sky": ("city/sky.png", None, (1440, 611), False, False),
}
# Strips whose two ends do not meet: the last SEAM source px are blended over the first
# ones and then dropped, so the strip repeats without a visible joint.
SEAM = {"front": 240, "under_fill": 200}
HOUSES = ["city/house1.png", "city/house2.png", "city/house3.png"]
HOUSE_H = 420          # art px: doors come out a little taller than Christian (96)
TITLE = {
    "keyart": ("title/keyart.png", None, 0.0, False, True),      # scale set in main()
    "logo": ("title/logo.png", (0, 0, 2528, 1200), 1 / 14.13, True, True),   # its own pixel pitch
}


def magenta_alpha(rgb: np.ndarray) -> np.ndarray:
    """0 where a pixel is the magenta key or carries a strong magenta cast (haze, fringe)."""
    r, g, b = (rgb[..., i].astype(int) for i in range(3))
    cast = np.minimum(r, b) - g
    return np.where((cast > 70) | ((r > 200) & (b > 200) & (g < 90)), 0, 255).astype(np.uint8)


def load(src: str, box, key: bool) -> Image.Image:
    im = Image.open(SRC / src).convert("RGB")
    if box:
        im = im.crop(box)
    rgba = im.convert("RGBA")
    if key:
        a = np.asarray(im)
        rgba.putalpha(Image.fromarray(magenta_alpha(a)))
    return rgba


def seamless(im: Image.Image, k: int) -> Image.Image:
    a = np.asarray(im).astype(np.float32)
    w = np.linspace(0.0, 1.0, k).reshape(1, k, 1)     # 0: keep the end's pixels, 1: the start's
    a[:, :k] = a[:, -k:] * (1 - w) + a[:, :k] * w
    return Image.fromarray(a[:, :-k].round().astype(np.uint8), "RGBA")


def shrink(im: Image.Image, size) -> Image.Image:
    if not isinstance(size, tuple):
        size = (max(1, round(im.width * size)), max(1, round(im.height * size)))
    # premultiply so transparent key pixels do not bleed colour into the edges
    a = np.asarray(im).astype(np.float32)
    a[..., :3] *= a[..., 3:4] / 255.0
    pm = Image.fromarray(a.astype(np.uint8), "RGBA").resize(size, Image.BOX)
    p = np.asarray(pm).astype(np.float32)
    alpha = p[..., 3:4]
    p[..., :3] = np.where(alpha > 0, p[..., :3] * 255.0 / np.maximum(alpha, 1), 0)
    p[..., 3] = np.where(p[..., 3] >= 128, 255, 0)
    return Image.fromarray(np.clip(p, 0, 255).astype(np.uint8), "RGBA")


def build_palette(images: list[Image.Image]) -> np.ndarray:
    pix = np.concatenate([np.asarray(im)[np.asarray(im)[..., 3] == 255][:, :3] for im in images])
    sample = Image.fromarray(pix.reshape(1, -1, 3), "RGB")
    q = sample.quantize(COLOURS, method=Image.Quantize.MEDIANCUT)
    pal = np.array(q.getpalette()[: COLOURS * 3], dtype=np.uint8).reshape(-1, 3)
    lines = ["GIMP Palette", "Name: Pilgrim in Progress, direction C", f"Columns: 8",
             "# Built by tools/build_city_c.py from the direction C City and title sources", "#"]
    lines += [f"{c[0]:3d} {c[1]:3d} {c[2]:3d}\tc{i:02d}" for i, c in enumerate(pal)]
    PALETTE.write_text("\n".join(lines) + "\n")
    return pal


def to_palette(im: Image.Image, pal: np.ndarray) -> Image.Image:
    a = np.asarray(im).copy()
    rgb = a[..., :3].reshape(-1, 1, 3).astype(np.int32)
    d = ((rgb - pal.reshape(1, -1, 3).astype(np.int32)) ** 2).sum(-1)
    a[..., :3] = pal[d.argmin(1)].reshape(a.shape[:2] + (3,))
    a[a[..., 3] == 0, :3] = 0
    return Image.fromarray(a, "RGBA")


def trim(im: Image.Image) -> Image.Image:
    box = im.getchannel("A").getbbox()
    return im.crop(box) if box else im


def edge_mask(rows: int) -> Image.Image:
    """Per art-pixel row, how far the earth under the street is eaten away at a drop
    (R: left edge, G: right edge; 255 = 32 art px). Read by scripts/eroded_edge.gdshader."""
    rng = np.random.default_rng(7)

    def profile(phase: float) -> np.ndarray:
        y = np.arange(rows)
        base = 8 + 10 * (y / rows) ** 1.3                       # the pit opens wider lower down
        wave = 4 * np.sin(y / rows * np.pi * 3 + phase) + 2 * np.sin(y / 6.0 + phase * 2)
        chunks = np.repeat(rng.integers(0, 5, rows // 3 + 1), 3)[:rows]   # chunky steps
        return np.clip(base + wave + chunks, 2, 31).round()

    m = np.zeros((rows, 1, 4), np.uint8)
    m[..., 3] = 255
    m[:, 0, 0] = (profile(0.3) / 32 * 255).round()
    m[:, 0, 1] = (profile(1.9) / 32 * 255).round()
    return Image.fromarray(m, "RGBA")


def main() -> None:
    ENV.mkdir(parents=True, exist_ok=True)
    UI.mkdir(parents=True, exist_ok=True)
    out: dict[str, tuple[Path, Image.Image, bool]] = {}
    for name, (src, box, scale, key, pal) in JOBS.items():
        src_im = load(src, box, key)
        if name in SEAM:
            src_im = seamless(src_im, SEAM[name])
        im = shrink(src_im, scale)
        out[name] = (ENV / f"{name}.png", trim(im) if key and name not in ("ground", "far", "mid", "front", "under", "under_fill") else im, pal)
    for i, src in enumerate(HOUSES, 1):
        if (SRC / src).exists():
            im = trim(load(src, None, True))
            out[f"house{i}"] = (ENV / f"house{i}.png", shrink(im, HOUSE_H / im.height), True)
    key_im = load(TITLE["keyart"][0], None, False)
    # The title art keeps its own (coarser) pixel grid: 208 px tall, drawn at 4 art pixels
    # per pixel so it fills a 416 px tall view with square, even pixels.
    out["keyart"] = (UI / "keyart.png", shrink(key_im, 208 / key_im.height), True)
    lsrc, lbox, lscale, lkey, _ = TITLE["logo"]
    out["logo"] = (UI / "logo.png", trim(shrink(load(lsrc, lbox, lkey), lscale)), True)

    pal = build_palette([im for _, im, p in out.values() if p])
    for name, (path, im, p) in out.items():
        (to_palette(im, pal) if p else im).save(path)
        print(f"{path.relative_to(REPO)}: {im.width}x{im.height}{'' if p else ' (no palette)'}")
    print(f"{PALETTE.relative_to(REPO)}: {len(pal)} colours")
    rows = max(out["under"][1].height, out["under_fill"][1].height)
    edge_mask(rows).save(ENV / "under_edge_mask.png")
    print(f"game/assets/env/city_c/under_edge_mask.png: 1x{rows}")


if __name__ == "__main__":
    main()
