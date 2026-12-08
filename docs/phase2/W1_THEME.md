# W1 — Theme tokens + gradient components (Phase 2)

## Files
- `client/scripts/ui.gd` (only file changed)

## Actual A1 token list (Amendment 3) — from VISUAL_IDENTITY §2 / A1_tokens.png
| Token | Hex | Token | Hex |
|---|---|---|---|
| bg-950 | #0D0C09 | gold-100 | #F6E3B4 |
| bg-900 | #12110D | gold-300 | #E9BD68 |
| bg-850 | #171410 | gold-400 | #D6A13D |
| panel | #1D1912 | gold-600 | #8F6A24 |
| panel-2 | #262017 | em-400 | #2A7A58 |
| surface-inset | #0F0D0A | em-500 | #3A7A5A |
| surface-deep | #15120D | em-600 | #1D5A41 |
| surface-raised | #221D15 | em-700 | #174B35 |
| ivory | #F1E7D2 | em-800 | #103624 |
| ivory-d | #D9C9A3 | em-900 | #0A2418 |
| text | #F5F0E7 | walnut-300 | #6A4A2B |
| danger | #C4533A | walnut-500 | #4A3520 |
| danger-text | #E58A73 | walnut-800 | #2C1F12 |
| online | #5CC78A | warn | #E0A53A |
| mute | #A99F8E | line | #55432C |
| | | line-soft | #3A2F20 |

Note: the old code's `RED #C4553F` and `GREEN #4FAE7B` are kept as legacy aliases;
new code uses `DANGER #C4533A` and `ONLINE #5CC78A` per A1. `UI.token_list()` returns
this table at runtime for inspection.

## What changed
- All A1 tokens added as constants in `ui.gd`; old 9-colour set is a subset of them.
- New `grad_box(top, bot, radius, border, bw, bottom)`: vertical gradient + top highlight
  + optional dark bottom strip (3dp thickness) + rounded-corner alpha, generated once and
  cached in `_grad_cache` (one 128×128 image per distinct style). `panel_box()` is a dark
  gradient panel (panel-2 → panel).
- `make_theme()`: primary/hover/pressed/disabled Button styleboxes now use `grad_box`
  (gold-300→gold-400 with gold-600 bottom strip); secondary/danger/ivory buttons in `btn()`
  also use gradients with disabled states.
- Press animation: `_bind_press()` — scale 0.97 in 90 ms on button_down, back to 1.0 in
  120 ms on button_up, pivot at button centre (set on `resized`).
- New helpers: `chip()` (small gold-bordered chip), `avatar(name, size, bg, border)`
  (background/border parameters for team/state; display improvement only, no image system).

## Verification
- `godot --headless --path client --import`: clean, no script errors.
- Visual proof of the new buttons/panels is in the W2+ match screenshots (W1 alone has no
  dedicated screen; the theme is exercised by the match screen and the QA regression run).
- Regression: other screens use the same `UI.btn`/`UI.box` API (unchanged signatures);
  full QA regression run is recorded in W8.
