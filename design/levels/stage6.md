# Stage 6: The Valley of Humiliation and the Shadow of Death

**Source:** Part I, the fight with Apollyon, the Valley of the Shadow of Death (the ditch, the quag, the narrow path, the voices, Psalm 23), meeting Faithful.
**Target playtime:** 5 to 6 minutes (boss about 2.5). **Movement set:** free + Sword, Shield, Helmet. **Reward:** Faithful joins (story).

## Beat map

| # | Section | Tension | What happens |
|---|---|---|---|
| 1 | Descent into the Valley | Low | A quiet, green, humble valley. Light motes plentiful. Checkpoint A. |
| 2 | Apollyon arrives | Story | Wings blot out the sky; he lands across the path. Dialogue: he claims Christian as his subject. Christian refuses. Checkpoint B (boss start). |
| 3 | Phase 1: darts | High | Apollyon hovers. Fiery darts in readable volleys. Block to deflect them back; 4 deflected hits. |
| 4 | Phase 2: melee | High | He lands, swipes with telegraphed wind-ups. Dodge, strike when he recovers; 4 hits. |
| 5 | Phase 3: both | Climax | Darts and swipes together; short-lived floor fire. A deflect followed by a strike does double. 4 hits. At the last hit Christian quotes Micah 7:8; Apollyon flies away. A healing leaf (from the book) restores Hope. |
| 6 | Valley of the Shadow | Dread | Darkness. Christian's lamp lights a 64 px radius (Light2D, the only light in the scene). A narrow path with a ditch on one side and a quag on the other. Whispers in stereo. No enemies; the danger is the edges. Signposts read by the Book light the path briefly. Checkpoints C and D. |
| 7 | Dawn and Faithful | Release | Light rises; Psalm 23:4 on screen. Faithful is seen ahead and Christian catches up. Stage card. |

## Apollyon tuning

| | Phase 1 | Phase 2 | Phase 3 |
|---|---|---|---|
| Hits to clear | 4 | 4 | 4 |
| Attack telegraph | 0.8 s glow | 0.6 s wind-up | 0.5 s |
| Damage to Christian | 1 Hope | 1 Hope | 1 Hope |
| Mid-fight checkpoint | No. Failure restarts the current phase, not the fight. **[added]** Reason: a 2.5-minute fight lost at phase 3 is too punishing for 8-year-olds. |

## Hazards and answers

| Hazard | Answer |
|---|---|
| Fiery darts | Shield (block and deflect) |
| Melee swipes | Dodge, then Sword |
| Darkness and edges | Lamp radius, Book-lit signposts, slow careful movement |

## Checkpoints

A: valley entrance. B: boss start. Phase restarts inside the fight. C and D: in the dark section, every 45 seconds.

## Scrolls

1. In the green valley, on a hidden ledge. Codex: Bunyan, "He that is down needs fear no fall."
2. Dropped by Apollyon when he flees (always collected; the only guaranteed Scroll). Codex: Ephesians 6:16.
3. In the dark, off the path, only visible by lamp light. Codex: Psalm 23:4.

## Notes

- Apollyon's design: scales, wings, smoke and fire. Dramatic, not grotesque. No open wounds, no gore, no realistic teeth close-ups.
- The dark section must not be unplayable on a bright screen in sunlight: keep a faint ambient at 8%.
- Reduce-flashing setting softens the fire and dart glow.

## Built: greybox, 2026-12-03

`game/data/levels/stage6.json`. A horizontal stage of 240 tiles: the green valley (0 to 60), Apollyon's arena (62 to 97), the Valley of the Shadow in the dark (104 to 204), then dawn and Faithful. Stage 5 now leads here. Borrows Stage 4's art and Stage 3's music until Stage 6's own exist. Apollyon is a stand-in shape (dark body, wings, ember eyes) until his art exists.

| Item | As built |
|---|---|
| New systems | The boss (`game/scripts/boss_apollyon.gd`, tuned from the level's `boss` entry); fiery darts the shield sends back into him; a sword strike counts only while he recovers after a swipe, once per opening; the darkness (`dark`: the world falls to 8% outside Christian's lamp, a 64 px light) with the backdrop darkened to match; signposts that light the path ahead for 8 s once read (`lights`); a fight left mid-way starts again on return |
| Arena | He arrives before his lines and hovers on screen while they play. The far wall holds until he flees. Losing all Hope returns Christian to waystation B with the current phase restarted at 4 hits |
| Phases | 1: volleys of 3 darts every 2.6 s after a 0.8 s glow. 2: he follows for 1.2 s, winds up 0.6 s, swipes, then can be struck for 1.3 s. 3: darts and swipes alternate every 3.2 s, every 2.2 s volleys, floor fire every 2.6 s; a strike within 1.5 s of a deflect counts twice |
| After the fight | Micah 7:8, he flies off, the leaves of the tree of life restore Hope, and his Scroll is collected |
| The dark | A narrow path with three ditch gaps (a fall fails) and three quag pits (deep mud); two Book-lit signposts; waystations C and D; Scroll 3 on a ledge only the lamp shows |
| Dawn | Psalm 23:4 heard ahead (KJV, per gdd.md), Amos 5:8 at daybreak, Faithful at the exit |
| Dialogue | 19 lines (`content/dialogue/stage6.csv`); speaker names added for Stage 5 and 6 characters |
| Tests | The bot fights the boss (blocks darts, keeps clear of wind-ups, strikes in the opening): the fight takes about 47 s of perfect play, the stage 79 s. `stage6_test`: the wall holds; losing all Hope keeps phase 2 and resets it to 4 hits; leaving mid-fight re-arms it; the defeat opens the wall, restores Hope and collects the Scroll; the dark is 0.08 with the lamp at 1.4, full light outside |

Changes from the beat map:
- Apollyon's "x" home is 16 tiles from the trigger so he is on screen when he speaks.
- The whispering voices are one narrated line until a whisper sound exists.
- A real fight will be longer than the bot's 47 s (missed blocks, missed openings, phase restarts). Whether it lands near 2.5 minutes for an 8-year-old needs a human playtest (verify).

Still needed: art (Apollyon, the green valley, the dark valley, Faithful, ditch and quag), music for the fight and the dark, whispers, a dart whoosh and a swipe; reduce-flashing for the dart glow and floor fire.
