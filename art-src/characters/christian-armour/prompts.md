# Christian (armoured, after the Palace Beautiful): prompts and settings (2026-12-03)

Base: base.png, nano_banana_pro image job 43687d80-6b13-4347-8900-badc52d4a7d1 (free Christian with helmet, breastplate, sword and round shield; 2 credits).
Start frame for every video: that base. Loops (idle, run) and the redone block use it as the end frame too.
Videos: seedance_2_5, omni_reference, 480p, 4 s, 1:1, 12 credits each.
Every prompt = one action + "Keep the exact same blocky low-resolution pixel art style, the same character, armour and pixel size as the start frame. Camera locked, no zoom, no pan, plain static flat magenta background. The character performs ONLY this action ... He keeps facing right for the entire video. No other characters, no text."

Sheets: tools/frames_to_sheet.py, --char-height 48, --ref-height 587 (the idle's standing height; jump, fall and land use 455 because that video framed him smaller), so every armour sheet shares one pixel size with the free set.

| Sheet | Video job | Action in the prompt | Settings |
|---|---|---|---|
| idle | a23d6a82 | calm ready idle, sword low, shield on arm | 9 frames (8 after loop de-dup), 6 fps, loop |
| walk (the run) | 16c07124 | strong steady run in place with sword and shield | ref 580, 11 frames (10), 12 fps, loop |
| jump | 8b73eb95 | crouch, one jump inside the frame, land | 0.10 to 0.31, 4 frames, 12 fps, ref 455, --pose-only |
| fall | 8b73eb95 | (same video) | 0.37 to 0.56, 3 frames, 10 fps, ref 455, --pose-only |
| land | 8b73eb95 | (same video) | 0.62 to 0.80, 3 frames, 14 fps, ref 455, --pose-only |
| double_jump | ae441aba | tucked somersault at the top of a jump | 0.22 to 0.72, 8 frames, 16 fps, --pose-only |
| hurt | 802830b8 | knocked back a step behind the shield, recovers | 0.28 to 0.80, 6 frames, 12 fps |
| attack | 1202ceca | one quick horizontal slash forward | 0.20 to 0.74, ref 583, 6 frames, 16 fps, cell 53x56 |
| interact | 96c183a9 | reaches forward with his sword hand at waist height | 6 frames, 10 fps |
| block | 8cc56476 (redo) | lifts the shield before his chest and holds the guard; "whole body fully visible from helmet to feet, the same size and position as the start frame" | 0.02 to 0.32, 4 frames, 16 fps, once (the last frame is held while blocking) |

Rejected or failed:
- block, first take 551250ce: zoomed in about 25% with his feet out of frame, so it could not share the pixel size. Redone with the full-body line above and the base as end frame (12 credits).
- block_walk, first take 6caa262e ("walks slowly forward ... behind his raised round shield"): content filter false positive, refunded.
- block_walk, second take a0608ef2 ("marches slowly on the spot with his round shield lifted in front of his chest"): a clean march, but the shield stays at his side, so it does not read as guarding. Not used (12 credits spent). While moving with the shield up, player.gd holds the last block frame instead; no further spend planned.
