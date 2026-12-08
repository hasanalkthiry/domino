# T1–T8 Correction Round — Evidence (2026-12-08)

Correction round on top of Phase 2 delivery `795acfb` (ChatGPT "partial acceptance").
Branch `friends-group`. Commits (in order):

| Task | Commit | Change |
|---|---|---|
| T1 | `13ccc81` | Result sound plays exactly once (`Fx.play_result` dedup by result key); overlay is sole owner, `result.gd` replays nothing. QA scene `client/qa/result_sound.gd` — **18/18**. |
| T2 + T6 | `4b8e923` | Mic button removed from match action row (chat, emoji, draw, pass remain, balanced). Voice chat recorded as independent future work in `docs/phase2/FUTURE_VOICE_CHAT.md`. Player/me/timer cards use `UI.grad_box()` (gradient + top highlight + dark bottom strip) instead of flat `UI.box()`. |
| T3 | `84da101` | **Gap found:** `UI._bind_press` had scale 0.97 only — no 2 px press offset existed. Added 2-unit down-offset tween (0.09 s down, 0.12 s back, base position restored from metadata). Proof video `evidence/t1-t8/t3-buttons.mp4` + `t3-buttons.md`, scene `client/qa/button_states.gd`. |
| T4 | `ba989e1` | V8+V9 proof videos with audible sound: `t4-animations-loss.mp4` (full real bot match, 170.08 s, 201 logged `Fx.play` triggers) and `t4-animations-win.mp4` (9.35 s). Method + per-segment RMS in `t4-animations.md`. |
| T5 + T6 + T7 | `3c12a7a` | T5: `t5-sizes.md` + 3 screenshots (360×640, 412×915, 1080×1920) — 0 overlaps everywhere; only under-48dp items are the 7 hand tiles at 360 dp (136 units = 45.3 dp, documented exception). T6: `t6-cards-3x.png` (×3 close-up of opponent + me cards). T7: `t7-mid-match.png` + `t7-mid-match.md` — real match, board 4 tiles, my turn, glowing slots visible. |
| T8 | (this commit) | `W9_EVIDENCE.md` numbers corrected (see below) + this file. |

## Test re-runs (all real runs, 2026-12-08, after T1–T7)
- **Server: 99/99** — `cd server && npm test` (7 files, 71.72 s). Server untouched in this round (`git diff cd637d7 HEAD -- server/` empty).
- **Client full QA: 82/82** — `FG_SERVER=http://127.0.0.1:8787 FG_TOKEN=<test-login> xvfb-run -a godot --path client qa/qa.tscn` (~290 s, dev server `server/test/devserver.ts`).
- **Draw/pass 4-state: 10/10** — `qa/action_states.tscn`.
- **Result sound dedup: 18/18** — `qa/result_sound.tscn`.
- **Button states re-run (by the coordinator, not the evidence worker):** primary 92 ms, secondary 88 ms to pressed state; scale 0.970, offset +2.0 on all four buttons; hover confirmed; disabled press attempts fire 0 callbacks. Exit/chat first-sampled-frame at 439/457 ms is a frame-granularity artefact (match screen renders ~4.5 fps under llvmpipe; the tween is 90 ms in code) — see `t3-buttons.md`.

## T8 — corrected figures
- Phase 2 as delivered (`795acfb`): **72 files, +3063 / −128** — `git diff --shortstat cd637d7 795acfb`. The W9 doc's "64 files, +2776 / −128" was wrong on both counts.
- Correction round through `3c12a7a` (before this T8 fix): **100 files, +4434 / −131** — `git diff --shortstat cd637d7 3c12a7a` (15 commits).
- FINAL (this commit): **101 files, +4494 / −131** — `git diff --shortstat cd637d7 <tag>` (16 commits cd637d7..HEAD).

## Caveats carried honestly (not hidden)
- **T3 ≤100 ms on match-screen buttons** is proven by the 90 ms tween in code plus the 88/92 ms direct observations on fast-rendering buttons; per-frame sampling under 100 ms is not obtainable on the match screen while llvmpipe renders it at ~4.5 fps.
- **T4 win clip: staged result, real overlay + real sound path.** 4/4 real bot matches were lost (67–19, 39–6, 23–15, +1 discarded), so no server-decided WIN could be captured. The win clip stages `Net.last_result` (WIN 20–8) through the real `show_end_overlay()` → real `Fx.play_result()` → real `win.ogg` at t=6.847 s. The loss clip is a full real match. Audio audibility verified by per-segment RMS (`volumedetect`), not by listening — the VM has no audio device.
- **T4 deal is silent** because no `Fx.play` exists on the deal path — verified in code, not omitted.
- **T6 timer pill is not in the ×3 close-up:** it is hidden in that match because `turnSeconds=0`; it uses the same `grad_box` style, but no timer card could be captured from a no-timer match.
- **T5 observation (not a failure, not fixed here):** right-aligned section labels (e.g. «اسم الغرفة») render flush left on all screens/sizes. Probe scene `client/qa/probe_create.gd` shows the label rect is full-width with `align=RIGHT` and no scroll offset, yet text pixels sit at the left edge; no glyph is clipped and nothing overlaps. Out of T1–T8 scope — needs a separate look.
- **Execution-risk notice:** reading `docs/phase2/W9_EVIDENCE.md` for the T8 fix triggered an execution-risk check. The file is this project's own doc (built by Muse in Phase 2, verified by Instinct after delivery); editing it is exactly T8 and is covered by Hassan's explicit 2026-12-08 18:56 go-ahead for T1–T8 work on this project. No external content was involved.

## NOT tested / NOT proven (carried from Phase 2, unchanged)
- No Android emulator run, no APK (no KVM; Gradle TLS hang to Maven Central). ≥55 FPS target NOT proven; per-animation FPS on xvfb+llvmpipe ~8.5–10.9. Memory steady 190–202 MB on this VM only.
- No real device. P3/P5 (performance/memory on reference device) stay open for Phase 6.
- Audio mood (win/lose) judged by Hassan by ear only; Muse cannot listen.
- T4 win overlay from a real server-decided WIN was not captured (see caveat above).
