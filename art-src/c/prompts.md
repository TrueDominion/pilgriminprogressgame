# Direction C sources: prompts (2026-12-03)

Generated for the option 2 (2x art density) title screen and City test screen. Built into the game by `tools/build_city_c.py` (environment, title) and `tools/frames_to_sheet.py` with `PIP_PALETTE=design/palette-c.gpl` (Christian). Job ids are in `design/assets.csv`.

## title/keyart.png

- model: nano_banana_pro, 2k 21:9
- references: 3bdd1680 (image_references)

The same scene, art style and lighting as the reference image, recomposed as a wide 21:9 panorama, with absolutely NO text, no title, no logo, no menu, no letters anywhere. Dawn: golden light rays break through clouds; on the left a golden shining city on a far hill with a winding path; in the middle distance a dark smoky walled town in the valley; on the right third, a young bearded pilgrim in a russet hood with an enormous rope-bound bundle on his back stands on a worn stone path at the edge of a grassy hilltop, seen from behind and slightly to the side, looking toward the golden city. Lots of open sky in the upper half. Modern high-detail pixel art, crisp hard-edged pixels at one consistent pixel size, no anti-aliasing.

## title/logo.png

- model: nano_banana_pro, 2k 3:2
- references: 13819bf5 (image_references)

A game logo only: the words PILGRIM (large, first line) and IN PROGRESS (second line, smaller) in the same hand-crafted pixel-art serif lettering as the logo in the reference image, parchment cream fill with warm gold highlights, a 2-pixel dark brown outline and a small dark drop shadow, crisp hard-edged pixels, no anti-aliasing. Centred on a flat solid pure magenta (#ff00ff) background. Nothing else: no subtitle, no scene, no characters, no other text.

## city/sky.png

- model: nano_banana_pro, 2k 21:9
- references: 76314444 (image_references)

Sky only, for the farthest parallax layer of a 2D side-scrolling game, in the same pixel art style and palette as the reference: a dusk sky, deep teal and blue-grey above, layered clouds catching an ember-orange glow near the bottom from a distant fire, a few early stars, thin drifting smoke. No buildings, no hills, no land, no people, no text. Crisp hard-edged pixels at one consistent pixel size, no anti-aliasing. The left and right edges match so it repeats.

## city/far.png

- model: nano_banana_pro, 2k 21:9
- references: 76314444 (image_references)

One isolated far background layer for a 2D side-scrolling game, strictly flat side view, in the same pixel art style and palette as the reference: a distant hill town skyline along the bottom half of the image: a castle keep, church spires, crooked rooftops and chimneys on a hillside, a few tiny lit windows, rising smoke, all in muted foggy blue-violet tones with low contrast. Everything above the skyline is flat solid pure magenta (#ff00ff). The bottom edge is a flat cut. No sky, no people, no text. Crisp pixels at one consistent pixel size, no anti-aliasing. Left and right edges match so it repeats.

## city/mid.png

- model: nano_banana_pro, 2k 21:9
- references: 76314444 (image_references)

One isolated middle background layer for a 2D side-scrolling game, strictly flat side view with no perspective, in the same pixel art style and palette as the reference: a continuous row of crooked leaning timber-framed 17th-century houses seen from the front, varied heights and gables, overhanging upper floors, warm lit windows, chimneys, slightly misty teal and violet tones a little darker than the far layer. Everything above the roofs is flat solid pure magenta (#ff00ff). The bottom edge is a flat cut. No street, no ground, no people, no text. Crisp pixels at one consistent pixel size, no anti-aliasing. Left and right edges match so it repeats.

## city/near.png (unused)

- model: nano_banana_pro, 2k 21:9
- references: 76314444 (image_references)

One isolated near background layer for a 2D side-scrolling game, strictly flat side view with no perspective, in the same pixel art style, colours and detail as the houses in the reference: the street-front facades of a row of timber-framed 17th-century houses directly behind the street, full detail and warm colour: wooden doors with stone doorsteps, glowing windows, hanging shop signs on iron brackets, a wall lantern, a small balcony, stone ground-floor courses. Everything above the roofs is flat solid pure magenta (#ff00ff). The bottom edge is a straight flat line at the base of the walls. No street surface, no people, no text. Crisp pixels at one consistent pixel size, no anti-aliasing. Left and right edges match so it repeats.

## city/ground.png

- model: nano_banana_pro, 2k 21:9
- references: 76314444 (image_references)

A long horizontal side-on cross-section strip of a town street for a 2D platformer, in the same pixel art style and palette as the ground in the reference, strictly flat side view with no perspective: across the top, a band of worn uneven grey cobblestones with a lighter lit top lip and a little moss in the cracks; below it, packed brown earth with small stones, courses of old red brick foundations, and a few thin tree roots, filling the image down to the bottom edge, getting darker lower down. Flat solid pure magenta (#ff00ff) above the cobbles. No objects, no buildings, no people, no text. Crisp pixels at one consistent pixel size, no anti-aliasing. Seamless: the left and right edges match so it repeats.

## city/details.png

- model: nano_banana_pro, 2k 3:2
- references: 76314444 (image_references)

Sprite sheet of separate ground details for a 2D side-scrolling platformer, strictly flat side view, in the same pixel art style and palette as the reference, each item well separated on a flat solid pure magenta (#ff00ff) background: an iron drain grate set in red brick with dripping water; an arched cellar window in red brick glowing warm orange from inside; the crumbling left end of a cobbled street cross-section (cobbles on top, earth and brick below, roots hanging off the broken edge); the matching crumbling right end; a long wooden plank used as a bridge; a clump of hanging roots; a half-buried clay pot and stones; a small reflective puddle. No text, no people. Crisp pixels at one consistent pixel size, no anti-aliasing.

## city/props.png

- model: nano_banana_pro, 2k 3:2
- references: 76314444 (image_references)

Sprite sheet of separate props for a 2D side-scrolling platformer set in a 17th-century English town, strictly flat side view, in the same pixel art style and palette as the reference, each item well separated on a flat solid pure magenta (#ff00ff) background: a single wooden crate; a stack of two crates; a wooden market cart with a cloth awning and two spoked wheels; stone doorstep stairs of three steps; a timber balcony ledge with railings; a wooden barrel; an iron street lamp post with a glowing lantern; a wooden signpost with an arrow board. No text on the signs, no people. Crisp pixels at one consistent pixel size, no anti-aliasing.

## city/front.png

- model: nano_banana_pro, 2k 21:9
- references: 76314444 (image_references)

One isolated foreground layer for a 2D side-scrolling game, strictly flat side view, in the same pixel art style as the reference: along the bottom third of the image, very dark near-black brown and blue silhouettes of broken wooden fence posts, tall weeds and grass, a fallen cart wheel and a few stones, with only faint warm rim light on their tops. Everything above them is flat solid pure magenta (#ff00ff). No people, no text. Crisp pixels at one consistent pixel size, no anti-aliasing. Left and right edges match so it repeats.

## christian/base.png

- model: nano_banana_pro, 2k 1:1
- references: 57b91d4c (image_references)

One character sprite, exactly the BURDENED Christian from the reference sheet: a young bearded 17th-century English pilgrim in a russet hood and tunic, grey sleeves, patched green-brown trousers and boots, reading a small red book held in front of him, bent under an enormous grey-brown rope-bound bundle on his back. Full body, strict side view facing right, standing in a neutral walking-ready pose, feet flat on the ground. Same modern pixel art style, crisp hard-edged pixels at one consistent pixel size, 1-pixel dark outline, no anti-aliasing. Centred with space around him on a flat solid pure magenta (#ff00ff) background. No shadow, no ground, no text.

## christian/idle.mp4

- model: seedance_2_5, 480p 1:1 4 s
- references: ee76740e (start_image), ee76740e (end_image)

The pilgrim stands still, weighed down by the huge bundle on his back, reading the small red book; he breathes slowly so his shoulders and the bundle rise and fall a little, turns a page once, then returns to exactly the start pose. Keep the exact same crisp pixel art style, the same character, colours and pixel size as the start frame. His whole body stays fully visible from the top of the bundle to his feet, the same size and position in the frame. Camera locked, no zoom, no pan, plain static flat magenta background. He keeps facing right. No other characters, no ground, no shadow, no text.

## christian/walk.mp4

- model: seedance_2_5, 480p 1:1 4 s
- references: ee76740e (start_image), ee76740e (end_image)

The pilgrim walks in place with a slow, heavy, weary walking cycle like on a treadmill, bent under the huge bundle on his back, still reading the small red book, a steady repeating stride, the bundle bobbing with each step. Keep the exact same crisp pixel art style, the same character, colours and pixel size as the start frame. His whole body stays fully visible from the top of the bundle to his feet, the same size and position in the frame, with magenta space below his feet. He does not travel across the frame. Camera locked, no zoom, no pan, plain static flat magenta background. He keeps facing right. No other characters, no ground, no shadow, no text.

## christian/jump.mp4

- model: seedance_2_5, 480p 1:1 4 s
- references: ee76740e (start_image)

The pilgrim crouches under the weight of his huge bundle, makes one short heavy jump straight up inside the frame, and lands back in the same place with bent knees, then straightens. Keep the exact same crisp pixel art style, the same character, colours and pixel size as the start frame. His whole body stays fully visible at all times, the same size in the frame. Camera locked, no zoom, no pan, plain static flat magenta background. He keeps facing right. No other characters, no ground, no shadow, no text.

## city/house1.png

- model: nano_banana_pro, 2k 9:16
- references: 6f1c5a55 (image_references)

One single tall timber-framed 17th-century English town house seen exactly from the front, strictly flat side-on elevation with no perspective, filling the image from the base of its wall at the very bottom edge to the tip of its gable near the top: a wooden front door with a stone doorstep at the bottom centre, a glowing lower window, an overhanging upper floor with two glowing windows, dark oak beams over cream plaster, a steep tiled roof and a chimney. Same pixel art style and colours as the reference, high detail with small crisp pixels, no anti-aliasing. Everything around the house is flat solid pure magenta (#ff00ff). No people, no text.

## city/house2.png

- model: nano_banana_pro, 2k 9:16
- references: 6f1c5a55 (image_references)

One single narrow crooked timber-framed 17th-century English shop house seen exactly from the front, strictly flat side-on elevation with no perspective, filling the image from the base of its wall at the very bottom edge to the top of its roof near the top: a shop front at the bottom with a wooden door and a wide glowing window, a hanging painted shop sign on an iron bracket, two jettied upper floors leaning slightly, small glowing windows, dark beams over pale ochre plaster, a tiled roof. Same pixel art style and colours as the reference, high detail with small crisp pixels, no anti-aliasing. Everything around the house is flat solid pure magenta (#ff00ff). No people, no text.

## city/house3.png

- model: nano_banana_pro, 2k 9:16
- references: 6f1c5a55 (image_references)

One single tall stone-and-timber 17th-century English town house seen exactly from the front, strictly flat side-on elevation with no perspective, filling the image from the base of its wall at the very bottom edge to the top of its roof near the top: a stone ground floor with an arched wooden door and steps, a wall lantern glowing beside it, a timber balcony with railings on the first floor, glowing windows, dark beams over grey-blue plaster, a steep slate roof with a chimney. Same pixel art style and colours as the reference, high detail with small crisp pixels, no anti-aliasing. Everything around the house is flat solid pure magenta (#ff00ff). No people, no text.

# Underground and foreground depth pass (2026-12-03)

Owner feedback: the lower half of the City screen was flat; match the depth of style sample C7 (job 76314444).

## city/under_a.png (in game: under)

- model: nano_banana_pro, 2k 21:9
- references: 76314444, bf00da9e

A long horizontal side-on cross-section strip of the ground UNDER a town street for a 2D platformer, strictly flat side view, in exactly the pixel art style, palette and lighting of the first reference (the lower half of that scene). It continues downward from the bottom of the street strip in the second reference. From top to bottom: packed brown earth with old brick foundations, stones and thick twisting tree roots; then a darker layer of earth with embedded rocks, a buried broken pot and pebbles; then along the bottom third a lower dirt floor seen side-on with scattered rocks, small dark weeds and grass tufts, a few glowing embers in the soil. Rich texture and many layers everywhere, no empty flat areas. The top edge is plain packed earth (no cobbles, no sky). The left and right edges match so the strip repeats seamlessly. No buildings, no people, no fence, no text. High detail with small crisp hard-edged pixels at one consistent pixel size, no anti-aliasing.

## city/under_b.png (in game: under_fill)

- model: nano_banana_pro, 2k 21:9
- references: 76314444, bf00da9e

A long horizontal side-on cross-section strip of the underground beneath a medieval town street for a 2D side-scrolling game, strictly flat side view, in exactly the pixel art style, palette and warm-and-teal lighting of the first reference. Top part: earth and crumbling brick foundation walls threaded with roots and stones; middle: dark soil with rocks, an old buried barrel stave, pebbles and roots; bottom third: an uneven dirt floor with rocks, low dark weeds and grass, the soil faintly lit by warm light. Dense, layered, textured detail across the whole strip; nothing flat. Top edge is packed earth only. Left and right edges continue seamlessly so it tiles. No buildings, no people, no fence, no sky, no text. Small crisp hard-edged pixels at one consistent pixel size, no anti-aliasing.

## city/under_details.png

- model: nano_banana_pro, 2k 3:2
- references: 76314444, 9a2f108f

Sprite sheet of separate underground details for a 2D side-scrolling platformer, strictly flat side view, in exactly the pixel art style and palette of the first reference, each object isolated with generous empty space between them on a flat solid pure magenta (#ff00ff) background: (1) a cutaway of a small cellar room dug into the earth, warmly lit from inside, with a hearth and a steaming pot, shelves with jars, a little table, earth walls around it; (2) a cluster of three grey rocks; (3) a single large mossy boulder; (4) a clump of dark weeds and grass; (5) a broken clay drain pipe dripping water; (6) a tall vertical crumbling earth edge for the side of a pit, with hanging roots and stones, about three times taller than wide; (7) a half-buried old cart wheel; (8) a small pile of pebbles and a bone. Small crisp hard-edged pixels at one consistent pixel size, no anti-aliasing, no text, no labels.

## city/fg_a.png (unused: darker, haze)

- model: nano_banana_pro, 2k 21:9
- references: 76314444, 59c7984b

One isolated foreground layer for a 2D side-scrolling game, strictly flat side view, in exactly the pixel art style and palette of the first reference (its foreground fence): along the bottom of the image a broken wooden fence of weathered posts and sagging rails at different heights, tall dark weeds, grass tufts, ferns and a few rocks in front, all in deep shadow but still showing wood grain, leaf shapes and texture in dark browns and muted greens, lit faintly with warm rim light. Gaps between the fence sections. Everything above the fence and plants is flat solid pure magenta (#ff00ff). Left and right edges match so it repeats. No buildings, no people, no text. Small crisp hard-edged pixels at one consistent pixel size, no anti-aliasing.

## city/fg_b.png (in game: front)

- model: nano_banana_pro, 2k 21:9
- references: 76314444

One isolated foreground layer for a 2D side-scrolling game, strictly flat side view, in exactly the pixel art style and palette of the reference: along the bottom edge, close to the camera and darker than the scene, a run of old split-rail wooden fence with leaning posts, clumps of tall grass and weeds, a fern, a couple of rocks and a broken plank, with visible texture and muted colour (dark browns, olive greens) and a faint warm rim light on top edges. Varied heights with open gaps. Everything above is flat solid pure magenta (#ff00ff). Seamless left and right edges. No buildings, no people, no text. Small crisp hard-edged pixels at one consistent pixel size, no anti-aliasing.

# Painted panel proof (2026-12-03)

Guide: a clean capture of the City at x 14 (`?guide=2`: no HUD, no Christian, magenta sky), uploaded as 8fe5594e. Style: C7 (76314444). nano_banana_pro 2k 21:9.

## panels/proof_a.png (f62d4f04, chosen)

Repaint the first image as ONE cohesive, hand-crafted pixel art painting in exactly the style, palette and lighting of the second image. Keep the layout of the first image exactly: the same four houses in the same places and sizes, the cobbled street surface at exactly the same height across the whole width, the narrow gap in the street with the wooden plank bridge in the same place, the lamps, barrel, crate and cart in the same places, the same image framing. Below the street, paint one continuous, flowing underground cross-section like the second image: earth, old brick foundations and roots that blend organically into each other, the lit cellar window and the drain with water in the same places, rocks and a lower dirt floor, with a broken wooden fence, weeds and ferns in the dark foreground along the bottom edge. No horizontal bands, no repeated strips, no visible seams: every layer melts naturally into the next with soft light falling off into shadow. The gap goes down as a dark, uneven hole. Everything above the rooftops stays flat solid pure magenta (#ff00ff). No people, no characters, no text, no UI. Crisp hard-edged pixels at one consistent pixel size, no anti-aliasing.

## panels/proof_b.png (cbf5b786)

Use the first image as a strict layout guide and turn it into one unified, beautifully lit pixel art scene with the craft and atmosphere of the second image. Preserve positions exactly: houses, street surface height, the plank bridge over the gap, props. Unify everything into a single painting with consistent light: warm window and lamp glow spilling onto the cobbles and into the earth below, cool teal shadow toward the bottom. Under the street, one organic cross-section with no straight layer lines: foundations, roots, stones and a cosy lit cellar flowing into each other, a dark hole beneath the plank bridge, and a dark foreground of fence posts, ferns and grass along the bottom edge. Above the rooftops: flat solid pure magenta (#ff00ff) only. No characters, no text, no UI. High detail, small crisp pixels at one consistent size, no anti-aliasing.

# Art-first proof (2026-12-03)

Owner feedback on the painted-panel proof: still rigid, layers too obvious, items laid out unrealistically (drain water with no landing) because the art followed the box layout. This pass reverses the order: the screen is painted freely, then collision is traced from the art.

- model: nano_banana_pro, 2k 21:9
- references: 76314444 (C7, style), e2b16542 (C10, organic terraced layout)
- v0, v1 (8d2f5561, 7d6efe37): prompt A. v2, v3 (5b324698, d1f20e22): prompt B. v3 used (city_art).

## Prompt A

One continuous hand-painted side-scrolling platformer level section, strictly flat side view, in exactly the pixel art style, palette and dusk lighting of the first reference (a 17th-century English town at dusk, warm windows, teal shadows), with the organic, natural terrain layout of the second reference. The walking path runs left to right and is never a flat box: a worn cobbled lane that gently slopes and bends, rises by two or three low worn stone steps to a raised lane, crosses a narrow muddy ditch on a sagging plank, and dips again. The ground beneath the path is an organic cutaway of earth, old brick foundations, roots and stones whose edges are irregular and rounded, deeper in some places and shallower in others, never a straight horizontal band. Water behaves naturally: a drain grate in a wall spills water that falls into a stone gutter, splashes, and runs downhill into the ditch, which holds a small pool reflecting the lamplight. Timber-framed houses stand ON the lane at different heights, their foundations sinking into the ground; a lamp post, a barrel and a cart sit on the cobbles casting shadow. Along the bottom edge, close to the camera and dark, tall weeds, a leaning fence post and ferns overlap the ground. Every element touches and overlaps its neighbours; light pools and falls off into shadow; no repeated tiles, no visible seams, no grid. Everything above the rooftops is flat solid pure magenta (#ff00ff). No people, no characters, no text, no UI. Crisp hard-edged pixels at one consistent pixel size, no anti-aliasing.

## Prompt B (used)

A single beautifully composed pixel art painting of one stretch of a side-scrolling game level, strictly flat side-on view, in the exact pixel style, palette and warm-lamplight-and-teal-dusk mood of the first reference, with the flowing, terraced, natural ground of the second reference. A crooked 17th-century town lane climbs gently from left to right: uneven cobbles that follow the lie of the land, a short flight of worn steps up to a higher street beside a stone wall, then a small open gutter channel bridged by an old plank. The earth beneath is shown as a natural cutaway that bulges and recedes, with brick footings, roots hanging out of soil, stones and a glowing cellar window set into the slope. A drain pipe pours a thin stream that lands in a puddle and trickles away down the slope. Houses lean and overlap, sitting on their own uneven foundations; moss and grass creep along every edge. Dark foreground grass, ferns and a broken fence frame the bottom of the picture. Everything blends into one artwork: soft light falloff, overlapping shapes, no straight horizontal layers, no repeated tiles, no boxes. Above the rooftops the background is flat solid pure magenta (#ff00ff). No people, no text, no UI. Crisp hard-edged pixels at one consistent pixel size, no anti-aliasing.

# The whole City, art first (2026-12-03)

Owner approved the art-first proof and asked for the entire City this way. Six screens, painted left to right. Screen 1 is fresh (references d1f20e22, 76314444). Each later screen is painted onto a canvas (`tools/city_strip.py canvas`) holding the right third of the screen before, uploaded as a reference, then stitched along the lowest-difference path (`tools/city_strip.py stitch`). All nano_banana_pro 2k 21:9, two takes each.

Continuation template (screens 2 to 6), with the screen's content in the middle:

> The first image is one wide side-scrolling game level painting that is only one third finished: the left third is painted, the flat grey area to its right is empty canvas. Keep the left third exactly as it is, and paint the grey area so the scene continues seamlessly to the right in the same pixel size, palette and dusk lighting, with the ground meeting the edge at the same height. In the continued part: <CONTENT>. No straight horizontal bands, no flat strips, no repeated tiles. Dark foreground weeds and fence posts along the bottom. Above the rooftops flat solid pure magenta (#ff00ff). No people, no text, no UI. Crisp hard-edged pixels at one consistent pixel size, no anti-aliasing.

| Screen | Content | Used |
|---|---|---|
| s1 | Christian's home at the far left with a lit doorway; lane over a hump; stacked crates by a shop with an awning; three worn steps up to a raised side street; a drain spilling into a puddle | bb865d5f |
| s2 | the small market square: stalls with patched awnings, a hand cart of sacks, a stone well, a signpost, a lamp post; cellar window and drain below | 1030ad34 |
| s3 | narrow lane of tall leaning houses; a cart and barrel under a long covered walkway reachable from the cart; laundry lines, hanging sign; steps down | 66506dd1 |
| s4 | (retake, references e2b16542 and d1f20e22 added) the lane climbs a rough curving bank to a terrace with a half-built house in scaffolding, crates under one scaffold plank; slopes down to the foot of the city wall; hollow, cellar window, water landing in a puddle | d3ca6267 |
| s5 | the great gate: arched gateway with open gate and raised portcullis, torches; outside, a dirt road crosses the moat on a short wooden bridge and rises over a grassy bank | 6fcfa7cd |
| s6 | open country outside: rutted road over rolling grass, a crumbling boundary wall on a low hill, a stile, a bent tree, fields to distant hills | 1ce2a87a, then repair edit aeeef263 |

Screen 6 repair prompt (reference 1ce2a87a): "Edit this pixel art game level painting. About one third from the left there is a hard vertical seam where two different paintings were joined ... Remove the seam so the picture reads as one continuous landscape ... Keep everything left of the seam's neighbourhood and everything in the right half exactly as they are."

## Title, HUD and touch kit (2026-12-03)

nano_banana_pro 2k, 6 images, 12 credits. Cut, keyed and palette-locked by `tools/build_ui_c.py`.

- **Title key art** (21:9; refs C5 Christian sheet ee76740e, base 13819bf5, City screen 6fcfa7cd): Christian large in the right third on the road outside the City gate, reading the red Book, looking toward the wicket-gate light far off on the left; upper sky clear for the logo. Take b used (hood up, matches the in-game Christian).
- **HUD kit** (3:2, ref C7, magenta ground): oak menu plate, lit gold plate, parchment panel, wooden plaque, lantern icon, sealed scroll icon, lit candle, spent candle, pause medallion.
- **Touch kit** (3:2, ref C7, magenta ground): large brass-and-oak button and its lit pressed state, small button and pressed, joystick ring with compass marks, brass knob, glyphs for jump (winged arrow), act (hand), attack (sword), block (shield).
