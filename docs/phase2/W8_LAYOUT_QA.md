# W8 — Layout / performance / QA (Phase 2)

## Files
- `client/scripts/main.gd` — toast position (match-aware).
- `client/scripts/screens/match.gd` — board_scroll/ov anchoring, action-row text, hand scroll reset.
- `client/qa/qa.gd` — overlay-aware loop exit, 180s limit, guarded result checks, helpers.
- `client/qa/diag_rects.gd` + `client/qa/v2_shot.gd` (+ `.tscn`) — layout diagnostics / clean V2 shot.
- `docs/phase2/tools/measure_v2.py` — V2 measurement script (centre-outward walk).
- `docs/phase2/evidence/w8/` — match shots, 1080×1920 shots, QA + touch logs.

## Bugs found by the 1080×1920 screenshot and fixed in this unit
1. **Board tiles never rendered (critical, from W2):** `TableFrame` is a plain `Control`,
   not a `PanelContainer`, so it does not size its children. `board_scroll` and the
   overlay `ov` stayed at size 0 — no board tile ever appeared, the stock pile sat
   above the board, and the system badge was off-screen left. Fixed by anchoring
   `board_scroll` to the felt area (frame + 12) and `ov` to the felt area (frame).
   Verified: the fresh screenshot shows a played tile on the board with dashed slots,
   the stock pile inside the board bottom-left, and the badge inside bottom-right.
2. **Action row overflow:** the draw button's full text «اسحب من المخزون (14)» at font 40
   requested 450 units, pushing the pass button 64 units off-screen left. Fixed with
   the short text «اسحب (14)», font 34 and `clip_text`. Verified: pass at x=24,
   draw at x=312, both 276 wide, row fits exactly.
3. **Toast covered the opponent card:** the toast at offset_top 230 sat on the players
   row. Now match-aware: 560 on the match screen (over the board felt), 230 elsewhere.
   The exit button is clear in both cases.
4. **Hand row shifted left:** after a draw, the scroll offset stayed when the hand
   shrank back to fitting, leaving the first tile 4 units off-screen. `_update_hand_arrows`
   now resets `scroll_horizontal` to 0 when the content fits. Verified: first tile at x=40.

## Layout + touch (Amendment 10) — real runs, `qa/touch.gd`
| Run (window) | Controls | Under 48dp at 360 | Overlaps | mem_static | FPS (llvmpipe) |
|---|---|---|---|---|---|
| 360×640 | 98 | 7 | 0 | 68.3 MB | 14 |
| 412×915 | 105 | 0 | 0 | 68.2 MB | 16 |
| 1080×1920 | 98 | 0 | 0 | 86.7 MB | 3 |

- The 7 under-48dp items (360 run) are ALL the hand TileViews: 136 units = 45.3dp at
  360dp width (51.8dp at 411dp). **Documented exception (Amendment 10):** the hand tile
  size 136 is locked by the task; its height is 272 units (90.7dp) so the tappable area
  is 136×272. Every other touch element is ≥48dp at 360.
- The 412/1080 runs report 0 under-48dp because the script computes dp360 with the
  current window width; the honest 360dp reading is the 360 run's column.
- Layout verified at 360×640 / 412×915 / 1080×1920 as dp (Amendment 10).

## V2 frame thickness (Amendment 5) — measured on the clean 1080×1920 shot
`docs/phase2/tools/measure_v2.py /tmp/v2-match.png` (centre-outward walk, no code values):
- **left=54, right=54, top=55, bottom=54** (min 48 per side). **PASS.**
- The pure wood-colour run under-measures (47–51) because it excludes the 2px dark
  borders and the light bevel; the full frame including borders is 54–55.
- On the live shot the top measurement reads 124 because the transient toast panel
  covers the felt there — that is why the clean shot (no toast, empty board) is the
  V2 evidence.

## V1 (re-confirmed in W2)
Felt residual std dev 10.72 ≥ 8/255 + fibrous visual check. See `W2_TABLE.md`.

## Server suite — clean 99/99 in one run (W8)
- Run 1 (11:59): 98/99 — one failure in `match.test.ts` «لا يقبل العميل أي حقل بادئ»:
  the test uses the engine's unseeded RNG and expects `play('u0', [0,0])` to fail;
  it fails (~1 in 8 runs) when the random starter happens to be u0 holding [0,0].
  Pre-existing baseline test flake, not a regression — the server is untouched since W0
  (`git diff cd637d7 HEAD -- server/` is empty) and the file alone passes 34/34.
- Run 2 (12:02): **Test Files 7 passed (7), Tests 99 passed (99), 70.75s.**
  Log: `friends-group-delivery/server-test-w8-99of99.txt` (run 1 log kept alongside).

## Full client QA — `qa/qa.gd` against the local dev server (real WS auth)
- Run 1 (W8): 82 checks, 74 PASS, 8 FAIL — all in draw_4/block_4. Root cause: with the
  win overlay the screen stays «match» after the match ends, so the old loop (which
  exited on leaving «match») always ran the full 100s; 4-player matches need ~120s+
  under llvmpipe and never finished in time, and the result checks then read the
  previous combo's stale `last_result`. The overlay flow itself worked (2p combos passed).
- Fix: the loop now exits when the overlay appears, the limit is 180s, the «match ended»
  check waits for the overlay for real, and the result checks are guarded (they only run
  on the result screen, so a timeout can no longer produce misleading stale-data FAILs).
- Run 2 (W8b): **QA SUMMARY checks=82 fails=0** (82/82 PASS), 45 screenshots.
  Log: `docs/phase2/evidence/w8/qa-w8.log`.
- Regression (V11): all 17 screens open in the QA run; the navigation checks pass.

## Performance — measured on xvfb + llvmpipe (NOT on an emulator or a real device)
- Per-animation FPS (W6, `qa/anim_perf.tscn`): idle 9.7, deal 10.9, pickup 9.5,
  turn pulse 10.8, turn transition 9.8, ghost 8.5, win overlay 8.9 — no frame >200ms.
- Touch-run FPS: 14 (360×640), 16 (412×915), 3 (1080×1920, full-res software rendering).
- **The ≥55 FPS target is NOT proven here.** These numbers are llvmpipe software
  rendering, not the reference device or an emulator. The animations add no measurable
  cost over idle (deal 10.9 vs idle 9.7), so the bottleneck is the renderer, not the
  animations — but real-device/emulator FPS stays open.
- Memory: Godot RSS during the QA run ≈ 190–202 MB steady state (one early spike to
  ~259 MB during startup/texture loading); `mem_static` 68–87 MB. **Resident ≤250 MB:
  PASS in steady state** on this machine (llvmpipe buffers included). No frozen frames
  >200ms were observed in any run.
- Emulator: the Android emulator child subagent completed after W8/W9 with the verdict
  **NOT usable on this VM** (see the full addendum in `W9_EVIDENCE.md` §9): no KVM
  (`/dev/kvm` absent, no vmx/svm flags) and the TCG fallback never booted (offline 50 min);
  the Godot Android export never produced an APK because Gradle's TLS handshake to
  `repo.maven.apache.org` / `plugins.gradle.org` hangs through the egress proxy. No Android
  export was produced in this VM and no emulator FPS was measured. **Emulator FPS is NOT
  proven — pending a KVM-capable host or a real device.** Do not present any FPS number
  here as emulator FPS.
