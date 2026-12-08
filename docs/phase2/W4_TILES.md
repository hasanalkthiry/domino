# W4 — Tiles (Phase 2)

## Files
- `client/scripts/tile_view.gd` (only file changed)
- `client/scripts/board_view.gd` — dashed glowing play slots (done in W2, part of W4's slot requirement)

## What changed
- **Pip 6 black engraved (binding decision 1):** `_pips` no longer uses the red pip for 6.
  All pips now use the same engraved "dark" pip — radial dark disc with inner shadow on top
  and a light highlight below, exactly like the other pips. The red branch in `_pip` was
  removed; `_pip("red")` no longer exists.
- **StyleBoxFlat cache:** `_draw` used to allocate a new `StyleBoxFlat` on every draw.
  New static `_box()` caches by (radius, bg, border, width, shadow colour, shadow size);
  hand/board redraws now reuse the same resource.
- **Playable lift 14 + gold glow:** a tile lifts 14 units when it is `selected` OR `glow`
  (playable in my turn) — previously only `selected` lifted. The glow also gets a gold
  shadow (alpha 0.55, size 12) and a 5-unit gold border. Non-playable tiles do not lift.
- **Non-playable dimmed (brightness .72 / saturation .8):** the "dim" face palette was
  recomputed from the ivory palette: each colour desaturated toward its luminance by 0.8
  and multiplied by 0.72. Verified numerically (luminance ratio and saturation ratio):
  - top `#FBF3DF` → `#B4AFA3` — brightness 0.72, saturation 0.805
  - mid `#F1E7D2` → `#ACA69A` — brightness 0.72, saturation 0.806
  - bot `#CDBB99` → `#918773` — brightness 0.72, saturation 0.813
  (Saturation here is (max−min)/max per colour; the ratios are 0.805–0.813 vs the 0.8 target.)

## Preserved
- Hand tile size 136 (locked), horizontal single-row scroll, cached faces/pips/pin.
- Board tiles in `board_view.gd` are created without `glow`/`dimmed`, so they are unaffected
  by the lift.

## Verification
- `godot --headless --path client --import`: clean, no script errors.
- Visual proof (black pip 6, lifted playable tiles, dimmed non-playable tiles, dashed slots)
  is in the W8 QA screenshots.
