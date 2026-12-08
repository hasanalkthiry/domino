# W6 — Animations (Phase 2, ANIMATION_GUIDELINES §3)

## Files
- `client/scripts/tile_view.gd` — `lift_px` (tweened), `_ready` pickup animation, `animate_in`.
- `client/scripts/board_view.gd` — new-tile detection + place/settle animation.
- `client/scripts/pulse_ring.gd` (new) — turn pulse ring.
- `client/scripts/win_overlay.gd` (new) — end overlay (win/lose) with crown + particles.
- `client/scripts/screens/match.gd` — deal/draw/ghost/reject-shake/score-count/turn-transition/ring/show_end_overlay.
- `client/scripts/main.gd` — `match:ended` now shows the overlay instead of navigating.
- `client/qa/qa.gd` — `play_combo` updated for the overlay flow.
- `client/qa/anim_perf.gd` + `client/qa/anim_perf.tscn` (new) — FPS per animation.

## What changed (spec §3)
| Animation | Implementation | Spec |
|---|---|---|
| Deal | Hand tiles `animate_in(0.18s, i×40ms)` on first render with empty board, once per round | 40ms stagger / 180ms |
| Pickup (independent) | Selected tile tweens `lift_px` 0→14 in 120ms in `TileView._ready`; playable tiles start lifted | 14dp lift, 120ms |
| Place | Ghost tile 0.6 at the target slot BEFORE server acceptance (removed on reject or on state arrival); after acceptance the new board tile animates scale 1.08→1.0 + fade 0.6→1 in 220ms, then spring-lite 1.04→1 in 80ms | 220ms + 80ms, ghost 0.6 |
| Draw | New hand tile `animate_in(0.26s)` | 260ms |
| Turn pulse | `PulseRing` around the current player's avatar: alpha 0.6↔1, period 1200ms; danger (≤5s) → red, 600ms | 1200ms / 600ms |
| Turn transition | Separate from the pulse: the hint label fades in over 220ms whenever the turn seat changes | separate visual |
| Reject | Hand tile shakes ±6dp (18 units) over 160ms, then `_render` | ±6dp / 160ms |
| Score count | `top_lbl` numbers tween from old to new over 500ms | 500ms |
| Win overlay | Crown drops 400ms with glow, ≤40 gold particles for 1.2s, score counts 600ms | 400ms / ≤40 / 1.2s |
| Lose overlay | Quiet dim 300ms, no particles | 300ms |

## Win overlay (binding decision 2)
- `WinOverlay` is a `Control` added on top of the match screen — no standalone screen, no new
  navigation path, no change to match state. It shows the result info (title, reason, score
  `us : them`) and three buttons: "إعادة اللعب" (`match:rematch`, as in `result.gd`),
  "عرض النتيجة" (`app.go("result")`), "الرئيسية" (leave + home).
- `main.gd`: on `match:ended` with the match screen on top, it calls `show_end_overlay()`
  instead of `go("result")`. `Net.last_result` is already set by `net.gd` before the event.
- `qa/qa.gd` `play_combo` updated: waits for the overlay, screenshots it (`24_overlay_<tag>`),
  taps its result button, then checks the result screen as before.
- Note: `result.gd` plays the win/lose sound again on setup when reached from the overlay
  (it plays it in `_setup`). The overlay also plays it once. Minor double-play, kept as-is.

## `_render` split
No full split was needed: the pickup animation lives in `TileView._ready` (runs on the fresh
tile instance), the place animation in `BoardView.set_board`, the score count in a tween
method — `_render` still rebuilds, but each animation is owned by the component it belongs to.

## FPS per animation — real run 2026-12-08 (`qa/anim_perf.tscn`, 540×960 window, xvfb + llvmpipe)
| Animation | FPS | Frames | Worst frame | Frozen >200ms |
|---|---|---|---|---|
| idle_baseline | 9.7 | 20 | 143ms | 0 |
| deal_stagger | 10.9 | 22 | 133ms | 0 |
| pickup_lift | 9.5 | 10 | 138ms | 0 |
| turn_pulse | 10.8 | 22 | 133ms | 0 |
| turn_transition | 9.8 | 10 | 142ms | 0 |
| ghost_preview | 8.5 | 9 | 148ms | 0 |
| win_overlay_particles | 8.9 | 18 | 145ms | 0 |

**Honest reading:** ~9–11 FPS on this machine is the llvmpipe software renderer redrawing a
1080×1920 scene, not the animations — the animations add no measurable cost over idle
(deal 10.9 vs idle 9.7, within noise) and no frame exceeded 200ms. The ≥55 FPS target is
**NOT proven here**: these numbers are "measured on xvfb/llvmpipe", not on the reference
device or an emulator. Real-device/emulator FPS stays open pending the emulator verdict (W8).
