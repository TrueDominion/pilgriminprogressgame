#!/usr/bin/env python3
"""Write game/data/levels/city_c.json: the whole City of Destruction, art first (2026-12-03).

The art is one painted strip (art-src/c/city_full, stitched by tools/city_strip.py) cut into
panels env/city_c/city_<i>.png. Every walkable surface below was traced from that strip by eye
on a gridded overlay, in ART px of the strip (564 tall); this script converts them to world px
and places the story beats on the traced ground. Re-run after re-tracing.

Usage: python3 tools/city_c_level.py
"""
import json
import re
from pathlib import Path

import numpy as np

REPO = Path(__file__).resolve().parent.parent
OUT = REPO / "game" / "data" / "levels" / "city_c.json"
STAGE1 = REPO / "game" / "data" / "levels" / "stage1.json"
ART_W, PANEL_W = 5766, 1024
LANE = 370            # art row of the street at the start: world y 0
OY = -LANE * 0.5      # panel top in world px

# the road, end to end (feet line: a little below the top edge of the cobbles)
MAIN = [(-40, 375), (200, 375), (235, 358), (290, 358), (330, 378), (370, 402), (405, 418),
        (525, 418), (560, 400), (600, 382), (650, 368), (700, 364), (923, 366), (1023, 308),
        (1350, 308), (1450, 378), (2100, 378), (3110, 378), (3150, 360), (3200, 336),
        (3250, 318), (3300, 300), (3350, 290), (3700, 290), (3767, 322), (3833, 351),
        (3900, 368), (3967, 374), (4380, 372), (4610, 376), (4650, 372), (4850, 348),
        (4980, 326), (5100, 306), (5200, 294), (5400, 288), (5600, 297), (5766, 310),
        (5810, 310)]
# things to climb: one-way, so Christian walks in front of them and jumps up onto them
LEDGES = {
    "crates_low": [(720, 322), (827, 322)],     # crates by the shop (screen 1)
    "crates_high": [(743, 280), (800, 280)],
    "barrel": [(2568, 338), (2598, 338)],       # barrel, cart and the covered walkway (screen 3)
    "cart": [(2470, 285), (2552, 285)],
    "walkway": [(2290, 226), (2650, 226)],
    "sc_barrel": [(3588, 246), (3626, 246)],    # barrel, crates and the scaffold plank (screen 4)
    "sc_crates": [(3503, 232), (3582, 232)],
    "scaffold": [(3478, 188), (3675, 188)],
}


def world(p):
    return [round(p[0] * 0.5, 1), round(p[1] * 0.5 + OY, 1)]


def ground_h(x_tiles: float) -> float:
    """Height in tiles of the traced road at x (tiles)."""
    xs, ys = zip(*MAIN)
    y = float(np.interp(x_tiles * 32, xs, ys))
    return round((LANE - y) / 32, 2)


def tile_x(art_x: float) -> float:
    return round(art_x / 32, 2)


def main() -> None:
    s1 = json.loads(STAGE1.read_text())
    npcs = {n["id"]: n for n in s1["npcs"]}

    def npc(id_, art_x, **kw):
        n = dict(npcs[id_])
        n["x"] = tile_x(art_x)
        n["h"] = ground_h(n["x"])
        n.update(kw)
        return n

    def on(ledge, frac=0.5):
        (x0, y), (x1, _) = LEDGES[ledge]
        x = x0 + (x1 - x0) * frac
        return {"x": tile_x(x), "h": round((LANE - y) / 32, 2)}

    terrain = [{"points": [world(p) for p in MAIN], "_note": "the road"}]
    terrain += [{"points": [world(p) for p in pts], "one_way": True, "_note": k} for k, pts in LEDGES.items()]
    bounds_x = ART_W / 32
    arcs = []
    for x0 in range(10, int(bounds_x) - 8, 14):
        arcs.append([x0, x0 + 5, ground_h(x0 + 2.5), 3])
    d = {
        "_doc": "The City of Destruction, art first (design/style-tests/v2-c/art-first/README.md). One painted strip, cut into panels env/city_c/city_<i>.png; collision (terrain) traced from the art. Written by tools/city_c_level.py; edit that, not this file.",
        "id": "city_c", "title_key": s1["title_key"], "next": "stage1",
        # the journey goes on in Stage 1's fields (still the old art) at its checkpoint B, past the
        # City Stage 1 also holds: Obstinate gone, Pliable walking with him, the intro done
        "next_entry": {"checkpoint": "B", "flags": ["stage1_intro", "stage1_obstinate", "stage1_pliable"]}, "style": "layered", "env": "city_c",
        "music": "stage1", "art_scale": 0.5, "player_set": "christian-c",
        "bounds": [0, round(bounds_x, 2)], "spawn": [3, ground_h(3) + 0.2],
        "reveal_seconds": s1.get("reveal_seconds", 8),
        "intro": s1["intro"], "intro_choice": s1["intro_choice"],
        "fall_limit": 6, "camera_bottom": round(564 * 0.5 + OY - 1), "field_from": 999, "fill": "2a1a2e",
        "layers": [
            {"name": "sky", "scroll": [0.03, 0.3], "bottom": 60, "scale": 0.5, "filter": "linear"},
            {"name": "far", "scroll": [0.15, 0.6], "bottom": -5, "scale": 0.5, "base": 2, "base_colour": "49526c"},
            {"name": "mid", "scroll": [0.4, 0.85], "bottom": 30, "scale": 0.5},
        ],
        "embers": {"amount": 30},
        "ground": {},
        "solids": [[-4, 0, 14, "invisible"], [round(bounds_x, 2), round(bounds_x, 2) + 4, 14, "invisible"]],
        "platforms": [],
        "terrain": terrain,
        "panels": [{"tex": f"city_{i}", "x": i * PANEL_W * 0.5, "y": OY, "z": 0}
                   for i in range((ART_W + PANEL_W - 1) // PANEL_W)],
        "sprites": [],
        "npcs": [
            npc("wife", 200),
            npc("townsfolk_a", 1180, trigger_x=tile_x(1100)),
            npc("townsfolk_b", 1600, trigger_x=tile_x(1500)),
            npc("obstinate", 4900, trigger_x=tile_x(4640)),
            npc("pliable", 5050, trigger_x=tile_x(5500)),
        ],
        "signs": [dict(id="flee", lines=["S1_SIGN_01"], **{"x": tile_x(1735), "h": ground_h(tile_x(1735))})],
        "checkpoints": [
            {"id": "A", "x": tile_x(1910), "h": ground_h(tile_x(1910))},
            {"id": "B", "x": tile_x(3420), "h": ground_h(tile_x(3420))},
            {"id": "C", "x": tile_x(4300), "h": ground_h(tile_x(4300))},
        ],
        "scrolls": [dict(id="s1_shelf", **on("crates_high")), dict(id="s1_awning", **on("walkway", 0.6)),
                    dict(id="s1_scaffold", **on("scaffold", 0.5))],
        "light_arcs": arcs,
        "exit": {"x": round(bounds_x - 2, 2), "h": ground_h(bounds_x - 2), "lines": []},   # S1_END_01 is said at the end of Stage 1
        "props": [],
    }
    s = json.dumps(d, indent=1)
    s = re.sub(r"\[\s+([-\d.]+),\s+([-\d.]+)\s+\]", r"[\1, \2]", s)
    s = re.sub(r"\[\s+([-\d.]+),\s+([-\d.]+),\s+([-\d.]+),\s+([-\d.]+)\s+\]", r"[\1, \2, \3, \4]", s)
    OUT.write_text(s + "\n")
    print(f"{OUT.relative_to(REPO)}: {bounds_x:.1f} tiles, {len(terrain)} terrain lines")


if __name__ == "__main__":
    main()
