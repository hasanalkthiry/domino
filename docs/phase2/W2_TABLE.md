# W2 — Table: felt + walnut frame + stock pile + play slots

## Files
- `client/brand/felt_board.png` (1024×768) + `client/brand/wood_h.png` (1024×128) + `client/brand/wood_v.png` (128×1024) — procedural textures, generated with fixed-seed Python scripts (see below), NOT random web assets.
- `client/scripts/table_textures.gd` (new) — cached texture access + radial vignette.
- `client/scripts/table_frame.gd` (new) — `TableFrame` control: wood frame + felt + vignette + inner gold line.
- `client/scripts/board_view.gd` — dashed glowing play slots at both chain ends, pulsing.
- `client/scripts/screens/match.gd` — board container is now `TableFrame`; stock pile is 4 stacked face-down tiles; slots shown only on my turn with a non-empty board.
- `docs/phase2/tools/generate_felt_and_wood_round1.py` — felt generator + wood round 1 (rejected).
- `docs/phase2/tools/generate_wood_round2.py` — wood round 2 generator (accepted).

## Textures — generation rounds (Amendment 11: max 2 rounds for wood)
- Felt: radial em-400 centre → em-800 edges + fibrous horizontal streaks + speckle, seed 20261208.
- Wood round 1: wavy/regular grain — REJECTED visually (corrugated look).
- Wood round 2: irregular smooth-noise grain profile, gentle warp, sparse dark/light grain lines, seed 20261209 — ACCEPTED visually as walnut. The 2-round limit is now used up; any further wood change must re-evaluate the technique or use a suitable existing texture.

## V1 measurement (Amendment 4) — on the committed `felt_board.png`
Method: isolate the felt area (the whole texture), subtract Gaussian blur radius 8 px,
std dev of the residual per channel.
- Residual std dev: R 10.52, G 10.81, B 10.81 — mean 10.72 ≥ 8/255. **PASS.**
- Mean felt colour: (25, 79, 56) — em-400→em-800 range. **PASS.**
- Visual fibrous check: horizontal fibre streaks clearly visible in the texture and in
  the match screenshots (W8 evidence) — not flat noise. **PASS.**
  (Number alone was not accepted as proof; the visual check was done on the texture and on
  the rendered board.)

## V2 frame thickness (Amendment 5)
- Frame thickness in code: 54 units on all four sides (`TableFrame.FRAME = 54.0`).
- Per-side measurement at 1080×1920 is recorded in W8 (measured from the rendered
  screenshot, each side separately, minimum 48 per side, not an average).

## What changed on the match screen
- Board: flat `UI.box(FELT_D, 40, Color 6b4423, 16)` replaced by `TableFrame`:
  walnut frame (4 strips, bevel light top-left / dark bottom-right), felt texture,
  radial vignette, inner gold line at 0.28 opacity.
- Round label (top-left) and system badge (bottom-right, "Classic Draw"/"Block") kept.
- Stock pile: one back tile → 4 stacked face-down tiles with offset + counter label
  "المخزون N" (mockup: pile of 4 + counter).
- Play slots: dashed gold rectangles with a pulsing glow at both ends of the domino chain
  (`BoardView.show_slots`, only on my turn), drawn in `board_view.gd`.

## Verification
- `godot --headless --path client --import`: clean, no script errors.
- V1 measured above (real run, 2026-12-08). V2 per-side + visual match check in W8.
