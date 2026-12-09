# W1 — Shared component library + A3 acceptance + A1 match gate

Status: **W1 implementation complete; awaiting the judge's verdict. W2 not started.**
Changing commit: the single W1 commit on top of `aeb08ec` (hash stated in the
delivery message — this file is inside that commit).
Date: 2026-12-09. Branch: `w0-recreate`. Server diff vs `0f2d6df`: **zero**.
Protected files NOT modified: `match.gd`, `win_overlay.gd`, `fx.gd`, `net.gd`.
`ui.gd` / `screen.gd` / `action_icon.gd` changes are **append-only for existing
code** (git diff vs `0f2d6df` for `ui.gd` contains 0 deleted lines; the only
edits inside `action_icon.gd` are new `match` branches after `"pass"`).

## 1. Step 1 was executed FIRST (mandatory order)

Before any change to `ui.gd` or any factory:

1. `client/qa/match_regression.gd/.tscn` and `client/qa/components.gd/.tscn`
   were created (components started as the harness shell; its full checks were
   completed in the acceptance step, after the factories existed).
2. The **reference captures were taken from the `phase2-accepted` tag itself**
   (`git worktree add … 0f2d6df`, the two regression files copied in, import
   run there, `FG_CAPTURE_REF=1`): `docs/phase3/evidence/match-reference/
   mid_match.png` + `end_overlay.png` + `MANIFEST.txt`. The captures were
   first taken at 540×960 and then **re-taken at 1080×1920** (the M1
   environment's viewport; the scene's default `FG_WIN`) from the tag again —
   the 1080×1920 pair is the binding reference set.
3. Sanity: compare mode in the still-unmodified main repo reported
   **diff 0 for both states** — the harness is deterministic.
4. Only then were the factories written.

### A1 gate report (amended-plan M1 environment)
- Environment: Godot `4.3.stable.official.77dcf97d8`, Linux, `xvfb-run -a` +
  llvmpipe, GL Compatibility, window **1080×1920** (= project viewport, per
  M1), locale `ar`, project fonts, staged harness (no server).
- Fixed state: draw, 2 players, board [{6,6},{6,3},{3,4},{4,4}], leftEnd 6,
  rightEnd 4, yourHand [[0,0],[1,1],[2,2],[5,5]], yourSeat/currentTurnSeat 0,
  boneyardCount 6, **no `turnDeadlineAt`** (timer pill hidden). Overlay state:
  fixed `Net.last_result` (domino, me WIN 20, bot LOSS 8, rounds []) via the
  real `show_end_overlay()` path after `Fx.reset_result_sound()`.
- Settle + freeze: mid waits 2.5 s; overlay waits 1.6 s (particles end at
  1.2 s); then every `BoardView` (process off, `_pulse=0`), every `PulseRing`
  (process off, `_t=0.3`), and the `WinOverlay` (process off, particles
  cleared) are frozen; 2 frames + `frame_post_draw` before capture.
- **Mask list: NONE.** No mask was needed and none was added.
- Results (actual runs):
  - Capture (tag): both states saved; Fx during capture: `win_count=1`,
    `result_plays=1`.
  - Sanity compare (unmodified main repo): `mid_match diff_pixels=0 PASS`,
    `end_overlay diff_pixels=0 PASS`.
  - **Post-W1 compare (final tree, 1080×1920 references): `mid_match
    diff_pixels=0 PASS`, `end_overlay diff_pixels=0 PASS`,
    `win_count=1 result_plays=1`, `MATCHREG SUMMARY states=2 failed=0`,
    exit 0** (logs: matchreg-capture-1080 / matchreg-compare-1080; the
    earlier 540×960 round also passed 0/0 — see MANIFEST.txt).
- **Verdict: A1 gate GREEN — 0 differing pixels in deterministic areas (the
  whole frame is deterministic here), functional checks green (§5), result
  sound count exactly 1.**

## 2. Per-component A3 acceptance record

Automated acceptance: `client/qa/components.tscn` — **56 checks, 0 fails at
each of 360×640, 412×915, 1080×1920** (exit 0 ×3). Screenshots:
`evidence/w1/components_<size>.png` (+ `_bottom.png` for the scrolled half).
Representative-screen wiring (§4) was screenshot-tested at 3 sizes via
`qa/touch.tscn` (§5) and functionally re-tested (qa.gd + w1_probe, §5).
"Commit" for every row = the W1 commit (see header).

| Component | States tested (automated, per size) | Sizes | Representative screen | Result |
|---|---|---|---|---|
| `UI.btn` (existing, re-verified) primary/secondary | normal, hover (xvfb pointer — see note), pressed (real injected press; scale ≤0.975 & offset ≥+1.8 reached in ≤100 ms, interpolated between frame samples; primary 87 ms, secondary 92 ms @1080 showcase run), disabled (0 callbacks, scale 1.0, offset 0), focus (grab_focus → has_focus) | 3 | create_room (all its buttons) + match (gate) | PASS all |
| `UI.btn` ivory/danger | press fires exactly once, visible/sized | 3 | — (showcase only in W1) | PASS all |
| `UI.switch` (new) | initial off, real click via hit_wrap gui path → callback exactly once with flipped value; hit area: wrapper rect min dimension = 144 (≥144) | 3 | create_room (privacy), settings (sound/haptic) | PASS all |
| `UI.segmented` (new) | 2 options built; real click on 2nd → callback value "b"; exactly one button pressed in the group | 3 | create_room (mode/players/timer) | PASS all |
| `UI.chip_flow` (new) | chips built; real click on "250" → callback 250 | 3 | create_room (target chips) | PASS all |
| `UI.field` (= `edit`) | real key typing: max_length 10 enforced (15 typed → 10), caret at end; error on → normal border = DANGER; error off → restored GOLD | 3 | create_room (room name) | PASS all |
| `UI.field_area` (new) | set/get text; error toggle on/off (DANGER → GOLD) | 3 | report (W6 adoption; factory accepted here) | PASS all |
| `UI.section_label` (new) | alignment property = RIGHT; **pixel check**: rightmost bright text pixel within 12 px of the label's right edge in the rendered screenshot | 3 | create_room + settings (via `_section`) | PASS all |
| `UI.card_panel` ×4 variants | instantiated/visible/sized; styleboxes distinct per variant; selected = GOLD border width 3; empty = LINE_SOFT border | 3 | profile/settings cards (standard) | PASS all |
| `UI.stat_tile` (new) | instantiated/visible/sized; renders staged Net.stats values on profile (probe, §5) | 3 | profile, stats | PASS all |
| `UI.list_row` (new) | instantiated/visible/sized | 3 | profile (last-3 rows) | PASS all |
| `UI.progress_bar` (new) | set 130 → 130; set 999 → clamped to max 250 | 3 | profile (XP bar) | PASS all |
| `UI.slider` (new) | set 0.5 → value_changed callback with 0.5; `drag_ended` connectable (err 0) | 3 | settings (volume) | PASS all |
| `UI.empty_state` ×3 kinds | titles match inputs; icons distinct (empty=chat, loading=refresh, error=flag) | 3 | history, leaderboard | PASS all |
| `ActionIcon` 17 kinds (5 existing + 12 new: plus, code, users, send, copy, refresh, flag, block, trophy, check, x, chevron) | per-kind gold-pixel count in rendered screenshot > 40 (all 17, per size) | 3 | empty_state icons + match action icons (existing kinds, gate-verified) | PASS all |
| Showcase layout | consecutive showcase rows: 0 overlapping rects | 3 | — | PASS all |

Hover note: hover was measured because xvfb provides a pointer (mouse inside
rect after `warp_mouse`). On real touch hardware hover is **not applicable**
for these components — recorded as N/A there, not as a pass (judgment §2/A3).
Disabled-state proof for `UI.btn` is behavioural (callback count unchanged +
no movement), not visual dimming alone, per the judgment. Pressed-state proof
measures actual movement over time (per-frame samples + interpolation), not
only final values. Technique notes: press timing is measured in a light
isolated stage at 540×960 framebuffer (the button_states/T3 precedent) with a
warm-up drive, because the full showcase at 1080×1920 renders too slowly
under llvmpipe for 100 ms frame sampling; the tween itself (0.09 s in
`_bind_press`, untouched) is resolution-independent. The technique was
changed during development; no check was deleted.

## 3. Type scale (from the accepted match screen, P3-08)

Measured from `UI.lbl` call sites in `match.gd` (grep evidence):
72 = big card title (`match.gd:220`), 44 = avatar initial (`:327`),
40 = timer (`:79`), 36 = hint (`:177`), 34 = top/stock/badge/chat
(`:62,:148,:160,:679`), 28 = badge/name (`:160,:703`), 26 = round/sub-score
(`:124,:344`), 22 = team/mini-score (`:708,:715`).
Encoded as `UI.FS_*` consts + `UI.type_scale()`:
hero 72, avatar 44, timer 40, body 36, label 34, small 28, meta 26, tiny 22.

## 4. Representative-screen wiring (function-level notes)

- **create_room.gd**: `_seg` calls → `UI.segmented` (same labels/opts/
  defaults/callbacks); `_target_chips()` → `UI.chip_flow(TARGETS,
  TARGETS.find(target), func(v): target = v)`; privacy switch construction →
  `UI.switch(private_room, func(on): Fx.tap(); private_room = on; _refresh())`
  in the same `_row_card` layout (title/sub column and `lbls["priv"]` refresh
  untouched); section labels ("اسم الغرفة", "هدف النقاط…") → `UI.section_label`.
  Deleted locals: `_seg`, `_seg_style`, `_target_chips`. Bots +/− buttons and
  `_bots_card`/`_row_card` unchanged. Every `Net.req` and payload unchanged.
- **settings.gd**: `_switch` deleted → `UI.switch` (callbacks of `_toggle_row`
  unchanged, incl. `Fx.play("click")` / `Fx.buzz(60)` sites); slider block →
  `UI.slider(Fx.volume, func(x): Fx.volume = x; Fx.save())` with the
  `drag_ended → Fx.play("place")` connection kept on the returned slider;
  `_section` now uses `UI.section_label(t, 28)`. **Unification documented:**
  the switch track is now 130×70 with font 44 (create_room's size) where
  settings previously used 120×64 with font 40 — same colours/styles.
- **profile.gd**: `_tile` body → `UI.stat_tile` (one-line delegate; `_card`
  kept for the level card/hero); XP bar block → `UI.progress_bar(xp % 250,
  250)`; last-3 match rows → `UI.list_row([info, pts])`.
- **stats.gd**: grid tile construction → `UI.stat_tile(str(value),
  str(label))` (values/labels identical; the tile style is now the unified
  standard card instead of the local PANEL box, and value/caption sizes are
  the factory's 50/24 instead of the local 60/30 — the documented W1
  unification for this component's representative adoption).
- **history.gd**: loading/error/empty branches → `UI.empty_state("loading"/
  "error"/"empty", <same Arabic text>)`. No buttons added (empty_state is
  behaviour-neutral; a retry button would be a functional addition).
- **leaderboard.gd**: same three branches → `UI.empty_state` with the same
  texts; the existing error-branch retry button is unchanged.
- **screen.gd**: one appended helper `add_section()` (no existing code edited).

## 5. Full test battery — actual numbers (logs in `~/workspace/fg-handover/logs/w1/` on the executor machine; key logs also under `evidence/w1/` where noted)

| Suite | Result (actual) | Log |
|---|---|---|
| Import (first) | exit 0 | import.log |
| Server `npm test` | **Run 1: 99/99** (7 files, exit 0) — green on the first run; no further runs needed; flake did not occur; no test edited | server-run1.log |
| A1 gate (match_regression, compare) | mid 0 px, overlay 0 px, failed=0, exit 0; win_count=1, result_plays=1 — at 1080×1920 (binding) and at 540×960 (earlier round) | matchreg-compare-1080.log, matchreg-compare.log |
| Client full QA `qa.tscn` | **QA SUMMARY checks=82 fails=0**, exit 0 (covers create 4 combos → lobby → match → result, screens open, nav — the A5 paths for create/profile/stats/history/settings/leaderboard) | qa.log |
| action_states | **checks=10 fails=0** | action_states.log |
| result_sound | **checks=18 fails=0** | result_sound.log |
| button_states | primary: scale_press 0.970, off +2.0, reached 97 ms, disabled_fires 0 · secondary: 0.970, +2.0, 77 ms, 0 · exit (match): 0.970, +2.0, reached 472 ms, 0 · chat (match): 0.970, +2.0, 443 ms, 0. **reached_ms for exit/chat exceeds 100 ms in raw sampling — control run on the untouched tag code gave 529/452 ms for the same buttons (button_states-TAGCONTROL.log), i.e. pre-existing llvmpipe frame-rate on the heavy match scene, NOT a W1 regression; the press tween code is untouched and scale/offset/disabled pass for all four** | button_states.log |
| components ×3 sizes | **56 checks, 0 fails** at 360×640, 412×915, 1080×1920 (exit 0 ×3) | components-<size>.log |
| touch ×3 sizes (representative screens) | create/profile/settings/history/leaderboard/stats: **0 OVERLAP, 0 sub-48dp rows at every size**. Totals: 360×640 controls=99, under_48dp=7 (all 7 are the accepted match screen's hand TileViews at dp360=45.3 — pre-existing, match untouched), overlaps=0 · 412×915: 102 controls, 0 under, 0 overlaps · 1080×1920: 99 controls, 0 under, 0 overlaps. Screenshots: `evidence/w1/shots_<size>/` | touch-<size>.log |
| w1_probe (A5 staged + profile) | **11 checks, 0 fails**: settings sound switch flip via real hit_wrap path → `Fx.sound_on` changed AND persisted in `user://settings.cfg` (re-read); create_room real Block button → `system_opt="block"`, real "4" button → `players=4`; profile (real dev server) stat tiles render Net.stats values exactly (matches 5, wins 0, losses 5 at probe time) | w1_probe.log |

## 6. A6 freeze

Full proof in `evidence/w1/a6-freeze.txt`. Summary: code call sites of
`Fx.(tap|play|buzz|play_result)` in `client/scripts` — **25 before (tag) =
25 after (W1)**. (Correction 2026-12-09, per the judge's W2 ruling: this
headline originally read 26 = 26; the audited per-file rows always summed
to 25 before and 25 after — a documentation arithmetic error only, not a
sound regression. The audit rows themselves are unchanged.) Per file identical except `create_room.gd` 3→1 and `ui.gd`
1→3: the two `Fx.tap()` sites that lived in the deleted `_seg`/`_target_chips`
moved into `UI.segmented`/`UI.chip_flow`. Per-press counts unchanged
(segmented 1, chip 1, privacy toggle 1 at its original site in create_room's
callback; `UI.switch` itself contains no tap). Settings' click/buzz/place
sites unchanged. `match.gd`/`fx.gd` trigger sites unchanged (files untouched).

## 7. Explicit NOT-tested list

- Hover on real touch hardware: not applicable / not tested (measured only
  under the xvfb pointer).
- Android emulator / APK / real device / FPS / memory: not tested (Q11 scope;
  nothing here proves Android performance or compatibility).
- Audible sound quality: not tested (VM dummy audio driver; counts/logic only).
- Real Google OAuth: not tested (test-login used).
- `button_states.tscn` exit/chat reached_ms ≤100 ms: **not met in raw
  sampling on this VM — and equally not met by the untouched tag code**
  (control: 529/452 ms); scale/offset/disabled criteria met for all buttons.
- Generalisation of the components to the W3–W7 screens: not done (W1 wires
  only the representative screens, per A3).
- DM/report functional paths: unchanged from W0 status (report adopts
  `field_area` only in its own unit, W6).
- Two-device match: not tested.
