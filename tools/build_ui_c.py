#!/usr/bin/env python3
"""Build the direction C title art, HUD kit and touch controls (2026-12-03).

Sources are generated sheets in art-src/c/ui/ (prompts in art-src/c/prompts.md, "Title,
HUD and touch kit"). Each item is cut from its sheet, keyed (magenta), shrunk and locked
to design/palette-c.gpl. Two densities:
  * chrome that Godot stretches as a 9-slice (button plates, parchment, plaque) is shrunk
    to 1 art px per view px, so it matches the pixel font;
  * icons, candles and touch controls are drawn at 0.5 scale (2 art px per view px), the
    same density as Christian and the painted levels.

Usage: python3 tools/build_ui_c.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_city_c import REPO, load, shrink, to_palette, trim  # noqa: E402
from build_art_first import read_palette  # noqa: E402

OUT = REPO / "game" / "assets" / "ui" / "kit_c"
TITLE = REPO / "game" / "assets" / "ui" / "title_c"

# name: (sheet, crop box in source px, scale)
JOBS = {
    # 9-slice chrome, 1 art px per view px
    "plate": ("ui/kit_b.png", (144, 153, 1238, 492), 0.0767),
    "plate_on": ("ui/kit_b.png", (1342, 154, 2383, 491), 0.0767),
    "parchment": ("ui/kit_a.png", (130, 492, 1201, 949), 0.09),
    "plaque": ("ui/kit_a.png", (349, 1010, 966, 1254), 0.1),
    # the pause menu's on/off toggle: a candle, lit or spent (1 art px per view px)
    "toggle_on": ("ui/kit_b.png", (1384, 1213, 1493, 1526), 0.055),
    "toggle_off": ("ui/kit_b.png", (1681, 1307, 1790, 1526), 0.055),
    "grabber": ("ui/touch_a.png", (955, 990, 1462, 1512), 0.026),   # slider knob
    # icons, 2 art px per view px
    "lantern": ("ui/kit_b.png", (237, 1205, 423, 1543), 0.089),
    "scroll": ("ui/kit_a.png", (1758, 984, 2018, 1263), 0.093),
    "candle_lit": ("ui/kit_b.png", (1384, 1213, 1493, 1526), 0.109),
    "candle_out": ("ui/kit_b.png", (1681, 1307, 1790, 1526), 0.109),
    "pause": ("ui/kit_b.png", (1961, 1154, 2366, 1560), 0.108),
    # touch controls, 2 art px per view px
    "btn_big": ("ui/touch_a.png", (77, 85, 783, 791), 0.113),
    "btn_big_on": ("ui/touch_a.png", (841, 85, 1562, 791), 0.113),
    "btn_mid": ("ui/touch_a.png", (77, 85, 783, 791), 0.0907),
    "btn_mid_on": ("ui/touch_a.png", (841, 85, 1562, 791), 0.0907),
    "btn_small": ("ui/touch_a.png", (1610, 85, 2004, 494), 0.142),
    "btn_small_on": ("ui/touch_a.png", (2062, 85, 2455, 494), 0.142),
    "ring": ("ui/touch_a.png", (63, 877, 797, 1625), 0.16),
    "knob": ("ui/touch_a.png", (955, 990, 1462, 1512), 0.0843),
    "glyph_jump": ("ui/touch_a.png", (1632, 849, 1984, 1188), 0.1),
    "glyph_action": ("ui/touch_a.png", (2099, 849, 2393, 1187), 0.1),
    "glyph_attack": ("ui/touch_a.png", (1703, 1245, 1913, 1625), 0.1),
    "glyph_block": ("ui/touch_a.png", (2085, 1259, 2436, 1625), 0.1),
}
# The title key art: 840 art px tall, drawn at 0.5, covers the tallest view (416) with room to pan.
KEYART = ("ui/key_b.png", 840)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    pal = read_palette()
    for name, (src, box, scale) in JOBS.items():
        im = to_palette(trim(shrink(load(src, box, True), scale)), pal)
        im.save(OUT / f"{name}.png")
        print(f"{(OUT / f'{name}.png').relative_to(REPO)}: {im.width}x{im.height}")
    src, h = KEYART
    im = load(src, None, False)
    out = to_palette(shrink(im, h / im.height), pal)
    out.save(TITLE / "keyart_2x.png")
    print(f"{(TITLE / 'keyart_2x.png').relative_to(REPO)}: {out.width}x{out.height}")


if __name__ == "__main__":
    main()
