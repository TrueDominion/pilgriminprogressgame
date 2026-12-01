# Stage 5: Hill Difficulty and the Palace Beautiful

**Source:** Part I, Formalist and Hypocrisy, the paths Danger and Destruction, the arbour and the lost Roll, Timorous and Mistrust, the chained lions, Watchful the porter, the Palace Beautiful and its armoury.
**Target playtime:** 5 to 6 minutes. **Movement set:** free. **Reward:** Sword, Shield, Helmet.

## Beat map

| # | Section | Tension | What happens |
|---|---|---|---|
| 1 | Foot of the hill | Low | Formalist and Hypocrisy tumble over the wall (they skipped the gate). Three paths: Difficulty (straight up), Danger (left), Destruction (right). Checkpoint A. |
| 2 | Side paths (traps) | Lesson | Danger: an easy wide road into a dark wood that loops the player back to the junction. Destruction: an easy road ending in a slide down to the base. Each costs time, not Hope, and Formalist / Hypocrisy are seen lost on them. |
| 3 | The climb | Rising | Vertical section, 6 screens tall. Double jumps, wall ledges, wind gusts near the top. Checkpoint B mid-climb. |
| 4 | The arbour | Choice | A rest point halfway. Sitting restores full Hope. Staying more than 4 seconds makes Christian doze; on waking, the Roll is missing and the player must later backtrack to fetch it. Clear warning: the screen warms and slows as the doze approaches. Checkpoint C. |
| 5 | The lost Roll (if dozed) | Backtrack | Near the top, Christian realises the Roll is gone. A short descent back to the arbour, then the climb again by a quicker side route. About 40 seconds of cost. |
| 6 | Timorous and Mistrust | Story | Two men running down: "There are lions!" Dialogue. |
| 7 | The lions | High | A narrow path with a chained lion on each side. Their reach is shown by the chain. The middle 2 tiles are always safe. Roaring is loud but harmless; touching a paw costs 1 Hope. Watchful the porter calls: "Keep in the midst of the path." Checkpoint D before. |
| 8 | The armoury | Reward | Palace Beautiful. Short scene with Discretion, Prudence, Piety and Charity (one combined dialogue). The armoury: Sword (attack tutorial on training dummies), Shield (block tutorial against thrown fruit), Helmet (Hope +1). Stage card. |

## Hazards and answers

| Hazard | Answer |
|---|---|
| Steep vertical climb | Double jump |
| Easy side paths | Read the signposts; choose Difficulty |
| The arbour | Rest briefly, leave |
| Chained lions | Keep to the middle |

## Checkpoints

A: junction. B: mid-climb. C: arbour. D: before the lions.

## Scrolls

1. At the end of the Danger path (the only reward there, and a lesson): Codex: Proverbs 14:12.
2. On a wind-assisted ledge near the top of the climb. Codex: Bunyan, "The hill, though high, I covet to ascend."
3. In the Palace library after the armoury. Codex: Ephesians 6:13.

## Notes

- The arbour must be fair: the doze warning starts at 2 s, and players who stand up before 4 s keep the Roll.
- The armoury is also the combat tutorial for stage 6. Keep it short and clear.

## Built: greybox, 2026-12-01

`game/data/levels/stage5.json`. A vertical stage: the junction at ground level, a 66-tile climb, then the lions and the Palace Beautiful along the summit. Borrows Stage 4's art and Stage 1's music until Stage 5's own exist.

| Item | As built |
|---|---|
| New systems | Sword (Attack: F, I, gamepad B, a touch button once owned) and shield (hold Block: L, Shift, shoulders, a touch button) that sends any projectile back; the helmet raises Hope to 4; sword targets; fruit throwers; lion paw zones; wind gusts; the arbour rest; barriers that open and close with flags; events that wait for or skip on flags; flags a stage assumes on first entry; backdrops that stay on screen on a vertical stage |
| Junction | Formalist and Christian talk; three signposts. Danger (left, into a dark wood) ends with Scroll 1 and a return to waystation A. Destruction (right, downhill) ends with a return to A. Difficulty is the climb |
| The climb | 18 one-way ledges, 3 to 4 tiles apart, so the double jump is needed from the start; wind gusts push left near the top (and carry a jump to Scroll 2); checkpoints B and C |
| The arbour | Action to sit: Hope is restored; the screen warms from 2 s; at 4 s Christian dozes and the Roll stays behind. The gate at the summit stays shut until he goes back for it |
| Lions | Two paw zones of 5 tiles with a safe middle of 2 tiles. Each paw warns (a growing tint and a growl) for 0.8 s, then hurts for 0.5 s, every 2.4 s, the two half a cycle apart |
| Palace Beautiful | The welcome; take the sword, break two targets; take the shield, block three pieces of fruit thrown through a hatch (the hatch lets fruit through, not Christian, and opens after both tasks); take the helmet; Scroll 3 in the library |
| Dialogue | 24 lines (`content/dialogue/stage5.csv`) |
| Tests | The bot now climbs by waypoints (`bot_path`), strikes targets and blocks fruit: 57 s, all armour. `stage5_test`: a 3 s rest keeps the Roll, a 5 s rest loses it and shuts the gate, taking the Roll opens it; the lions' middle is never hit, their reach is |

Changes from the beat map:
- The fruit thrower stands behind a hatch. In the first layout he stood in the open and a player could walk past him before he threw.
- The Roll lost in the arbour is fetched by dropping back down the climb; there is no separate quicker route yet.
- Training dummies, the thrower and the lions are plain shapes until their art exists.

Still needed: art (the hill, the arbour, the palace and armoury, lions, Formalist, Hypocrisy, Timorous, Mistrust, Watchful, the four sisters), music, a roar, a sword swing and a shield clang; and the armoured Christian animation set (attack, block), which Stage 6 needs too.
