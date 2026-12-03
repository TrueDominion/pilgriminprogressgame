# Art-first City test (2026-12-03)

Owner feedback on the tiled street and the painted-panel proof: too rigid, like Minecraft; the layers are obvious; items are laid out unrealistically (water from a drain lands on nothing) because the art followed a box layout.

## What changed

The order is reversed. Before, the level was a list of boxes and the art was fitted to them. Now:

1. One screen is painted freely as a single picture (nano_banana_pro, C7 for style, C10 for organic layout). Prompts are in `art-src/c/prompts.md`.
2. `tools/build_art_first.py` keys the magenta sky, shrinks it to the 2x art grid and locks it to `design/palette-c.gpl` (`game/assets/env/city_c/panel_a.png`).
3. The walkable surfaces are traced from the painting as polylines (`terrain` in `game/data/levels/city_art.json`, world px): slopes, the cobbled hump, the plank, the stairs and the terrace. The engine (`Level._terrain`) turns each into a collision polygon; one-way for the plank and stairs. On terrain levels Christian snaps to the floor (8 px) so he walks down slopes instead of hopping.
4. The sky, far town and mid layers still scroll behind the painting.

## Result

- `before-after.jpg`: the tiled street (top) against the art-first screen (bottom).
- `city_art_play.mp4`: Christian walks the lane, crosses the plank, climbs the stairs, crosses the terrace and drops to the lane where the pipe pours into its pool.
- The bot reaches the exit in 9 s with no respawns; all other stage bots still pass.

## Limits and next steps

- One screen only (about 41 tiles). A full stage needs several paintings that continue each other; the plan is to outpaint each one from the previous screen's right edge so the seams are painted, not stitched.
- Levels are art-locked: changing a ledge means repainting or re-tracing that screen.
- Gameplay limits (burdened step 2 tiles, gap 2 tiles) are now checked after painting, by the bot, instead of being guaranteed by the grid. Any screen that breaks them gets regenerated or re-traced.
- Traces are done by eye on a gridded overlay. A small tracing helper would speed this up for later stages.
