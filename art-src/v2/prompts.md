# Direction A (silhouette) playable test: prompts and settings (2026-12-03)

Owner chose direction A on 2026-12-03 ("A looks best in my opinion. I like it."). These are the assets for the first playable test: the City of Destruction street, `game/data/levels/proto_a.json`.

## Images (nano_banana_pro, 21:9 for layers, 2 credits each)

| File | Job | Prompt, in short |
|---|---|---|
| stage1/sky.png | 58b6f570 | painted dusk sky only, amber and gold at the horizon to teal, drifting smoke, distant fire glow |
| stage1/far-city.png | 43e8544c | flat black silhouette of a distant city skyline on white: towers, ruined keep, spires, a few window openings |
| stage1/houses.png | 16b7c2d5 | flat black silhouette row of leaning timber houses on white, gables, hanging signs, windows cut out |
| stage1/foreground.png | b5b87444 | flat black foreground silhouettes on white: lamp posts, signposts, cart wheel, grass |
| christian/base.png | 936c8582 | Christian as a flat black silhouette on white: huge bundle on his back, reading the Book, ragged cloak, facing right |

Layers are built with `python3 tools/build_v2_layers.py stage1` into `game/assets/env/stage1_v2/`: white shapes with smooth alpha (tinted in the engine for fog), windows as a separate glow mask.

## Videos (seedance_2_5, 480p, 4 s, 1:1, 12 credits each; start frame christian/base.png)

Every prompt keeps him "a solid flat black silhouette with crisp edges ... the same size and position in the frame. Camera locked, no zoom, no pan, plain flat pure white background ... keeps facing right."

| Sheet | Job | Action | tools/silhouette_sheet.py settings |
|---|---|---|---|
| idle | 50b89c2c | stands, slow breathing, reading; base as end frame | 12 frames, 8 fps, loop, ref 533 |
| jump, fall, land | 3cb2ae13 | crouch, one jump in place, land | 0.17 to 0.26 (3 f, 10 fps), 0.30 to 0.42 (3 f, 8 fps), 0.50 to 0.68 (3 f, 14 fps), ref 533 |
| walk | 1a13e47e (redo) | slow heavy treadmill walk, reading; "whole body fully visible ... white space below his feet"; base as start and end frame | 0.104 to 0.365 (one stride cycle, 25 source frames), 12 frames, 12 fps, loop, ref 533 |

Rejected: walk, first take 79dc6e12. It zoomed in and cut off his feet (12 credits). Redone with the base as end frame and the full-body line.
