#!/usr/bin/env python3
"""Build an art-first painted panel (2026-12-03): one generated screen of level art,
keyed (magenta sky), shrunk to the 2x art grid and locked to design/palette-c.gpl.
The level's collision is then traced from this art (def "terrain"), not the other way round.

Usage: python3 tools/build_art_first.py <source.png> <out name> <scale>
  e.g. python3 tools/build_art_first.py art-src/c/art_first/v3.png city_art_a 0.42
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_city_c import ENV, load, shrink, to_palette, REPO  # noqa: E402


def read_palette() -> np.ndarray:
    rows = []
    for line in (REPO / "design" / "palette-c.gpl").read_text().splitlines():
        parts = line.split()
        if len(parts) >= 3 and all(p.isdigit() for p in parts[:3]):
            rows.append([int(p) for p in parts[:3]])
    return np.array(rows, dtype=np.uint8)


def main() -> None:
    src, name, scale = sys.argv[1], sys.argv[2], float(sys.argv[3])
    im = load(str(Path(src).resolve().relative_to(REPO / "art-src" / "c")), None, True)
    out = to_palette(shrink(im, scale), read_palette())
    out.save(ENV / f"{name}.png")
    print(f"{(ENV / f'{name}.png').relative_to(REPO)}: {out.width}x{out.height}")


if __name__ == "__main__":
    main()
