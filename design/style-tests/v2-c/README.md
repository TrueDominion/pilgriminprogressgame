# Direction C samples: modern pixel art (2026-12-03)

After watching the direction A test, the owner chose direction C on 2026-12-03: a modernised take on classic pixel art. He asked for a creative, layered path instead of flat floors, and for samples of the title page, the characters and the levels before any building starts.

All images are nano_banana_pro at 2k, 2 credits each (18 in total). The style reference was C1 (`../v2-direction/C1-pixel-city.jpg`, uploaded as media ca1d321e). Full-size PNGs are in `art-src/style-tests/v2-c/` (Git LFS).

| Frame | What | Job | Verdict |
|---|---|---|---|
| C3 | Title page, dawn: Christian looks toward the Celestial City, with the walled town below | 3bdd1680 | Strong. The logo and menu would be rebuilt in-engine with the game font. |
| C4 | Title page, night: leaving the town by the light of the Book toward the wicket-gate light | 13819bf5 | Strong mood. The serif logo is the better of the two. |
| C5 | Christian: burdened, free, armoured, with small action poses | 57b91d4c | The look is right. The armoured pose faces left and needs redoing facing right. |
| C6 | Cast: Evangelist, Obstinate, Pliable, Help, Goodwill, Faithful, Apollyon | a5554b15 | Good, with readable silhouettes. Apollyon matches Bunyan's description: scales, wings, bear's feet, lion's mouth, fire and smoke. |
| C7 | Level, City street: cobbles over earth, a brick drain, a glowing cellar window, a plank over a gap, crates and a cart as platforms | 76314444 | This is the new floor standard: the path in cross-section, with layers. |
| C8 | Level, Slough of Despond: boardwalk, tussocks, fallen log, sinking plank, the mud cut away to show what's beneath | 69e0260e | Strong. The cut-away view tells the story of the Slough. |
| C9 | Level, Valley of the Shadow: cliff ledge with roots and bones, rope bridge over the quag, lantern light | 14264538 | Strong. It matches the Stage 6 lamp mechanic. |
| C10 | Level, Hill Difficulty: switchback ledges, steps, ladder, the arbour, waterfall, the Palace on the summit | e2b16542 | Good layout, but brighter and more generic than the rest. It needs the moodier palette. |
| C11 | Terrain sheet, four materials | d2e9f800 | Rejected as tiles: the model drew isometric cubes, not side-on pieces. Kept only as a material reference. |

## What building C means (proposal)

- **Pixel scale:** one pixel size for everything. The game stays at a 480x270 view, which matches these frames: Christian is about 1/5 to 1/7 of the screen height.
- **Ground:** a layered path built from side-on tile pieces. Each piece has a walkable lip (cobbles, grass, planks, stone) with a lit edge, then two or three underground strata, with set pieces like drains, cellar windows, roots, bones and buried pots. Each stage gets a dark blurred foreground layer at the bottom edge.
- **Platforms:** made from things that belong in the world (steps, crates, carts, balconies, tussocks, logs, rope bridges), never floating bars.
- **Light:** warm against cool, with lit windows, lantern and Book light, and embers.

## On-device comparison of pixel density (2026-12-03)

`device/` shows the City sample as it would appear on an iPhone screen (2556x1179, verify per model) at each candidate density. It was made with `tools/device_preview.py` from `art-src/style-tests/v2-c/C7-level-city-wide.png`, which is C7 outpainted wider (job b7debda7, 2 credits) so Christian fills the same share of the screen as in the game.

- `1-480x270.png`, `2-960x540.png`, `3-1920x1080.png`: full screens at the phone's own pixels. Open them full screen on the phone.
- `compare-1to1.png`: the same part of the screen side by side, 1:1 with device pixels. `compare-face.png` is a close-up of Christian.
- Only the density differs between the three. The colours are left as generated.

Christian is the same physical size on screen in all three: about 192 device pixels, or roughly 1 cm on a phone. Only the fineness of his pixels changes.

## Build: option 2 density, title and City test screen (2026-12-03)

The owner chose option 2: art at twice the world's pixel density, drawn at half scale.

- Engine: `display.json` `art_density: 2`. ScreenFit renders canvas items at full resolution with whole-number scaling. The camera snaps to whole art pixels. World units, physics and every existing stage are unchanged; all bots and tests pass.
- Title: `game/assets/ui/title_c/` key art and logo, drawn at 3 art pixels per source pixel (a coarser grid than the world, chosen so the scene fills a phone screen with square pixels). It has a slow pan and rising motes.
- City test screen: `game/data/levels/city_c.json` (`style: layered`). Open the web build with `?level=city_c`. The street is drawn in cross-section: cobbles over earth, brick and roots, with crumbling ends at drops, a step-up, a plank bridge, a balcony ledge, crates and a cart to climb, house fronts behind the path and a dark foreground.
- Christian: `game/assets/sprites/christian-c/` (idle, walk, jump, fall, land), 96 art px tall.
- Palette: `design/palette-c.gpl` (64 colours, built from the sources by `tools/build_city_c.py`).
- Captures: `screens/title.jpg`, `screens/city-start.jpg`, `screens/city-upper-street.jpg`, `screens/city_c_play.mp4`.

Known issues: the video-made animations wobble slightly frame to frame (pipeline limit). The far skyline is one short strip that repeats. Only the burdened set exists at this density; free and armoured are still to make.

## Depth pass: the lower half of the City screen (2026-12-03)

Owner feedback: the bottom half was flat and needed the depth of sample C7. Changes:

- The camera shows about 100 px below the street, up from 60, so the street sits about two thirds of the way down the screen, as in C7.
- Under the street strip there is now a cross-section: foundations, roots and stones, then a lower dirt floor (`under.png`). Under raised street a second strip of earth, brick and stone fills down to the same floor (`under_fill.png`), so the floor runs level along the whole level.
- Underground details: a lit cellar room, rocks, a mossy boulder, weeds, a dripping pipe, a half-buried wheel, bones.
- At a drop the earth crumbles away with a dark rim (`scripts/eroded_edge.gdshader`). Where two textures meet, the top one dissolves into the one below with an ordered dither, so no straight seam shows.
- The foreground has a textured fence, weeds, ferns and rocks (`front.png`) in place of the black silhouette.
