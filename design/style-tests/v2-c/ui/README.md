# Title, HUD and touch controls, direction C (2026-12-03)

- **Title** (`title.jpg` 1280 wide, `title169.jpg` 16:9, `title-before-after.jpg`): Christian as he is in game (rust hood, beard, roped burden, red Book) on the road outside the City gate, the wicket-gate light far off. Key art at 2x density, framed so he stays in the right of the view at any width; the logo and oak menu plates sit over the sky on the left. The scene dims behind the slot list (`slots.jpg`).
- **HUD** (`hud.jpg`): an oak plaque with the lantern (light) and sealed scroll (scrolls), the lantern swelling as light is gathered; Hope as candles, spent ones shorter and smoking.
- **Touch** (`hud.jpg`): brass-and-oak stick ring and knob; jump, act, attack and block buttons with glyphs; a pressed button lights gold and sinks one pixel.
- **Pause** (`pause.jpg`): parchment card, oak Resume plate, gold-filled sliders with a brass knob, Pilgrim's Aid as a candle (lit = on); brass pause medallion top right. Dialogue uses the same parchment and plates.

Code: `game/scripts/ui_kit.gd` (UiKit). Every piece falls back to the old drawn look if its texture is missing.
