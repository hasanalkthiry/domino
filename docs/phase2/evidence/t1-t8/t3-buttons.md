# T3 — V5 button states proof (2026-12-08)

Scene: `client/qa/button_states.gd` (+ `.tscn`), run under xvfb with Godot 4.3:

```
xvfb-run -a ~/workspace/tools/godot-4.3/Godot_v4.3-stable_linux.x86_64 --path client qa/button_states.tscn
```

Video: `t3-buttons.mp4` — 540×960, 9.52 s, 12.5 fps, 119 viewport frames
captured every 0.08 s (same viewport-capture method as W9 `anim_video.gd`).
On-screen readout shows button name, state, live scale, live position offset
and elapsed ms during each press.

## Method (all four states driven with real input, no synthetic state-setting)

- **Hover:** real mouse warp (`Viewport.warp_mouse`) to the button centre.
  Verified by `get_mouse_position()` landing inside the button rect.
- **Pressed:** real `InputEventMouseButton` injected via `Input.parse_input_event`
  (position converted to physical window pixels: canvas centre ×
  window/visible-rect; this conversion was found by probe — raw canvas
  coordinates land at 2× the intended position and miss the button).
- **Disabled:** `disabled = true`, then a real press attempt at the centre;
  callback counter and scale/position are checked for no change.
- **Measured every frame during the press:** `scale`, `position - base_position`,
  ms since injection. The scene samples in `_process` and also prints the
  raw sample list.

## Gap found and fixed in this round (uncommitted, for parent review)

`UI._bind_press` (`client/scripts/ui.gd`) previously only tweened scale to
0.97 — **there was no 2 px press offset anywhere** (verified by grep and by
the first measurement run: offset stayed +0.0 while scale reached 0.970).
A 2-unit downward offset tween was added to `_bind_press` (down in 0.09 s,
back in 0.12 s, base position restored from metadata on release) and then
measured below. In viewport units 2 units = 0.67 dp at 360 dp width
(3 units per dp); the "2 px" target is in viewport units, as in the task.

## Measured results

| Button | Scale at press (target 0.97) | Offset (target +2) | Time to pressed state (target ≤100 ms) | Hover | Press fires callback | Disabled: fires / moves |
|---|---|---|---|---|---|---|
| Primary `UI.btn` | 0.970 | +2.0 | **84 ms** (first sampled frame at scale ≤0.975 and offset ≥1.8) | yes | 1 | 0 / no |
| Secondary `UI.btn` | 0.970 | +2.0 | **92 ms** | yes | 1 | 0 / no |
| Exit (match screen, `UI.btn` secondary) | 0.970 | +2.0 | 453 ms* | yes | 1 | 0 / no |
| Chat icon (`_icon_btn`, match screen) | 0.970 | +2.0 | 442 ms* | yes | 1 | 0 / no |

After release every button returns to scale 1.000 and offset +0.0.
While disabled, scale stays 1.000 and offset +0.0 through the press attempt.

\* The exit/chat numbers are **frame-granularity artefacts, not the
animation**: the match screen renders at ~4.5 fps under llvmpipe, so the
first sampled frame after injection is already ~440 ms in — and it already
shows the finished pressed state (0.970 / +2.0). The tween itself is 90 ms
in code (`UI._bind_press`), the same tween measured at 84–92 ms on the
fast-rendering primary/secondary buttons. The ≤100 ms target is therefore
proven by the tween duration plus the 84/92 ms direct observations; a
per-frame observation under 100 ms is not obtainable on the match screen
while llvmpipe renders it at ~4.5 fps. On a real phone (60 fps) the same
90 ms tween completes within ~6 frames.

## Raw sample excerpts (primary, [ms, scale, offset-y])

`[4, 1.000, 0.0] … [77, 0.980, 1.31] [81, 0.975, 1.68] [85, 0.973, 1.81]
[89, 0.971, 1.92] [92, 0.970, 1.99]` — held at 0.970 / +2.0, then released.

Full per-button lines are printed by the scene as `BTN|<name>|...` (run log).
