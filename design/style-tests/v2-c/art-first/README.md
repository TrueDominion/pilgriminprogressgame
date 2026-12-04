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

# The whole City (2026-12-03)

Owner approved the proof: "It's the fix I wanted and needed. Let's build the entire city like this."

- `city_full_strip.jpg`: the whole City as one painting (shown in three rows), from Christian's home through the market, the walkway lane, the scaffold terrace, the gate and the moat, to the road and fields outside.
- `city_full_play.mp4`: a walk through it, with the townsfolk, Obstinate and Pliable.

## How it was made

1. Six screens painted left to right. Each new screen is painted onto a canvas whose left third is the previous screen's right third, so the join is painted, not stitched (`tools/city_strip.py canvas`). Prompts: `art-src/c/prompts.md`.
2. `tools/city_strip.py stitch` joins them along the lowest-difference vertical path through each overlap, feathered 12 px. `tools/city_strip.py panels` keys, shrinks (0.42) and palette-locks the strip and cuts it into `env/city_c/city_0..5.png`.
3. `tools/city_c_level.py` writes `game/data/levels/city_c.json`. The road and the climbable things (crates, barrel, cart, the covered walkway, the scaffold) are traced in that script, in art px of the strip. It places the stage 1 story beats on the traced ground: the wife, two townsfolk, the "flee" sign, Obstinate, Pliable (who follows), three checkpoints, three scrolls and light motes.
4. Painted panels draw first at z 0, so NPCs, signs, motes and scrolls draw over them; Christian is at z 5.

## Quality checks

- Two takes per screen. Screen 4's first pair went back to a flat street band and was retaken with the terrain references (C10 and the proof screen). Screen 6 had a hard seam inside the painting and was repaired with one edit.
- Climbs are within the burdened limits (2 tiles a step): crates 1.3 + 1.3, barrel 1.3 then cart 1.7 then walkway 1.8, terrace barrel 1.4 then crates then scaffold 1.4.
- The bot reaches the exit in 41 s with no respawns and all 36 light motes; every other stage bot still passes.

## Known gaps

- This level is the City only (180 tiles). Stage 1's fields (Evangelist, the hidden ledge) are not painted yet; a new game plays this City, then carries on in `stage1.json`'s fields in the old art (see "In the journey" below).
- The shop awning (screen 1) and the stall awnings are higher than a burdened jump, so they are scenery. The scrolls sit on the crate stack, the walkway and the scaffold.
- The gate tower is drawn at a slight three-quarter angle, the only place the strict side view slips.

## In the journey (2026-12-04)

A new game now starts in the painted City (`city_c`), not the old Stage 1. At the City's end
the journey hands on to Stage 1 at checkpoint B, in the fields (level key `next_entry`): the
intro is marked done, Obstinate has gone back, Pliable is already walking with Christian, and
no second title card shows. Stage 1's fields still use the old art and the old Christian
sprites until they are painted art-first. Saves made before this change carry on where they
were. Tested by `game/tests/handoff_test.tscn` (also in CI). The City's third scroll is now
`s1_scaffold`, so the fields keep their own `s1_ledge`.
