# Art direction v2: style frames (2026-12-03)

Three candidate directions for the quality step-up, each shown in two scenes (the City of Destruction, the Valley of the Shadow). nano_banana_pro, 2 credits each, 12 in total. Full-resolution sources are in `art-src/style-tests/v2-direction/` (Git LFS).

| Frame | Direction | Job |
|---|---|---|
| A1, A2 | Silhouette foreground and characters over painted, fog-layered backgrounds | 9ffb8b8b, a3b7bceb |
| B1, B2 | Painterly with ink outlines, readable characters | b060ef3b, 2e9504a3 |
| C1, C2 | Refined pixel art at one pixel scale | 09f8a72e, 608e4b05 |

Recommendation: A (silhouette), with colour and light returning as the story moves toward the Cross. Owner chose A on 2026-12-03.

## Playable test of A (2026-12-03)

`game/data/levels/proto_a.json`: the Stage 1 street (tiles 0 to 140) in silhouette. Open a web build as `index.html?level=proto_a`, then Begin the Journey and pick any slot. A 30-second capture is in `proto_a_play.mp4`.

What the engine does for a level with `"style": "silhouette"`:
- Draws at the screen's own resolution with smooth filtering, instead of whole-number pixel scaling (`ScreenFit.smooth`). The world keeps the same units, so collisions and tuning do not change.
- Paints the backdrop from `layers` (sky, far city, houses, foreground) with fog tints, flickering window light and drifting embers.
- Draws the ground, crates, carts and ledges as ink black with a thin warm rim along the top edge.
- Turns NPCs and props black, and gives Christian the hi-res silhouette set with a warm glow at the open Book.

Known gaps, for the next pass:
- NPCs, barrels, stalls and scroll pickups are the old pixel sprites tinted black, so their edges are blocky.
- Crates and carts are plain rectangles.
- Christian has only idle, walk, jump, fall and land. Read, interact and hurt play no action pose; he holds his current frame.
- No rim light on moving characters, and no fog band between layers yet.
