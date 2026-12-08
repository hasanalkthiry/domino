# W9 — Evidence pack (Phase 2, match screen)

## 1. Commits (branch `friends-group`, tag `handover-b05491e` = NEW delivery tag)
| # | Commit | Unit |
|---|---|---|
| W0 | `cd637d7` | Baseline snapshot of the handover + environment, Godot 4.3, server 99 tests, QA baseline 73/74 |
| W1 | `7659742` | Full A1 tokens, gradient/shadow styleboxes, GoldButton press 0.97/90ms, chip/avatar helpers |
| W2 | `9c00668` | Walnut frame 54 + procedural felt (V1 10.72) + vignette + gold line, stock pile of 4, dashed glowing play slots |
| W3 | `274894b` | Unified score pill, 4p partner-top/opponents-flanking layout, avatar turn ring 8, team markers, timer pill red ≤5s (display-only) |
| W4 | `2d79eb4` | Pip 6 black engraved, cached StyleBoxFlat, playable lift 14 + gold glow, dimmed palette brightness .72/saturation .8 |
| W5 | `bcd182f` | Gold-filled action icons (mic/chat/emoji/draw/pass), action row with icon buttons, draw/pass 4-state test 10/10, fix grad_box StyleBoxTexture API. **Mic icon removed in the T1–T8 correction round (T2)** — see `docs/phase2/FUTURE_VOICE_CHAT.md`. |
| W6 | `4a93b99` | Deal/pickup/place/ghost/reject/score/turn/win-overlay animations per guidelines §3, FPS per animation measured on llvmpipe |
| W7 | `e93e482` | Recorded Kenney CC0 sounds replace generated tones in fx.gd, per-file licences, pickup on tile select |
| W8 | `5b4c5c9` | Fix board_scroll/ov zero-size (board tiles now render), action-row overflow, toast overlap, hand scroll; V2 54/54/55/54; QA 82/82; server 99/99 |
| W9 | (this commit) | Evidence pack + return archive |

Phase-2 change vs the W0 baseline: **72 files, +3063 / −128** (`git diff --shortstat cd637d7 795acfb`).
> **T8 correction (2026-12-08):** this line previously read "64 files, +2776 / −128" — wrong on
> both counts; the correct Phase-2 figure is 72 files, +3063 / −128 (verified with the command
> above). Correction round T1–T8 through commit `3c12a7a` (before this doc fix):
> **100 files, +4434 / −131** (`git diff --shortstat cd637d7 3c12a7a`, 15 commits
> cd637d7..3c12a7a). The final figure including this T8 fix is in
> `docs/phase2/T1_T8_EVIDENCE.md`.
Server untouched: `git diff cd637d7 HEAD -- server/` is empty.

## 2. Before / after (real build, 1080×1920 unless noted)
- `docs/phase2/evidence/w9/before-after-match-start.png` — left: W0 baseline match start
  (flat dark-green board, thin brown border, hand on a plain background); right: W8 match
  start (walnut frame, fibrous felt, stock pile, score pill, action row, lifted playable tiles).
- `docs/phase2/evidence/w8/match_1080x1920.png` — live W8 match shot (board tile played,
  dashed slots, stock pile + counter, system badge, opponent card, me card, hand).
- `docs/phase2/evidence/w8/match_1080x1920_clean.png` — clean V2 shot (empty board, no toast).
- `docs/phase2/evidence/w8/22_match_start_draw_2.png` … `24_result_draw_4.png` — QA match
  start / mid / overlay / result for 2p and 4p.
- `docs/phase2/evidence/w0-baseline/` — 6 key baseline shots (full 42-shot set in the
  delivery folder `evidence/w0-baseline/`).

### ×3 close-ups (`docs/phase2/evidence/w9/`)
- `closeup-1-frame-corner-3x.png` — walnut frame corner (horizontal grain top, vertical grain
  left), fibrous felt, inner gold line with corner detail. V2 = 54/54/55/54.
- `closeup-2-hand-tiles-3x.png` — hand tiles: all pips black engraved (pip 6 included, no red),
  playable tiles with gold border + glow and lift, non-playable tiles dimmed grey (.72/.8),
  gold divider + pin.
- `closeup-3-action-row-3x.png` — gold-filled mic / chat / emoji icons, draw «اسحب (14)» and
  pass buttons fitting inside the screen. **Pre-dates the T2 correction: the mic icon was
  removed from the match screen on 2026-12-08; the close-up is kept as a Phase-2 record.**

### Short video
- `docs/phase2/evidence/w9/animations-demo.mp4` — **9.4s, 540×960, h264, silent screen
  capture** of the real match screen: deal stagger → pickup lift → turn pulse/transition →
  ghost preview → win overlay (crown + «فزت!»). 75 frames captured from the live viewport
  (`client/qa/anim_video.gd`, frames every 0.12s, assembled with ffmpeg at 8fps).
  The video is silent because the VM has no audio device for screen capture; the sounds
  themselves are the Kenney CC0 files in `client/audio/` (verified non-silent by ffprobe,
  see §6). A first attempt with ffmpeg x11grab recorded only black frames and was discarded.
  **Superseded for V8/V9 by the T4 correction videos with audible sound:**
  `docs/phase2/evidence/t1-t8/t4-animations-loss.mp4` (full real bot match) and
  `t4-animations-win.mp4` — real game files mixed at logged `Fx.play` trigger times
  (method + per-segment RMS in `t4-animations.md`).

## 3. Test numbers (all from real runs, 2026-12-08)
- **Server: 99/99** (`npm test` in `server/`, 7 files, 70.75s). One earlier run gave 98/99 —
  a pre-existing flake in `match.test.ts` (unseeded RNG; the starter is sometimes u0 holding
  [0,0]); the file alone passes 34/34 and the server is untouched since W0.
- **Client full QA: 82/82** (`qa/qa.gd`, dev server, xvfb) — 4 combos × (create/lobby/match/
  overlay/result/invariants), all 17 screens open. Baseline was 73/74.
- **Draw/pass 4-state test: 10/10** (`qa/action_states.tscn`).
- **T1–T8 correction round re-runs (2026-12-08, after T1–T7 changes):** server **99/99**
  (`npm test`, 7 files, 71.72s); client full QA **82/82** (`qa/qa.gd`, dev server, ~290s);
  draw/pass **10/10**; result-sound dedup **18/18** (`qa/result_sound.tscn`); button-states
  re-run: primary 92 ms / secondary 88 ms to pressed state, scale 0.970, offset +2.0,
  disabled fires 0 (see `docs/phase2/evidence/t1-t8/t3-buttons.md`).
- **Touch/layout: 360×640 / 412×915 / 1080×1920** (`qa/touch.gd`): 0 overlaps at all sizes;
  7 items under 48dp at 360dp — all hand TileViews (136 units = 45.3dp at 360dp width,
  51.8dp at 411dp; **documented exception: tile size 136 is locked**; height is 272 units).
  Every other touch element is ≥48dp at 360dp.
- **Memory:** Godot RSS ≈ 190–202 MB steady state during QA (one early spike to ~259 MB at
  startup/texture loading); `mem_static` 68–87 MB. **≤250 MB: PASS in steady state** on this
  machine (llvmpipe buffers included).
- **No frozen frames >200ms** in any run (worst frame 143–150ms in the animation runs).

## 4. V1 / V2 measurements
- **V1 felt:** residual std dev (Gaussian blur radius 8) R 10.52, G 10.81, B 10.81 —
  mean **10.72 ≥ 8/255, PASS**, plus a visual fibrous check (horizontal fibre streaks
  visible in the texture and the rendered board). Mean felt colour (25, 79, 56).
  See `W2_TABLE.md`.
- **V2 frame:** measured on the clean 1080×1920 shot with `docs/phase2/tools/measure_v2.py`
  (centre-outward walk, no code values): **left=54, right=54, top=55, bottom=54 — PASS**
  (minimum 48 per side). The pure wood-colour run under-measures (47–51) because it
  excludes the 2px dark borders and the light bevel; the full frame including borders is
  54–55. On the live shot the top reads 124 because the transient toast covers the felt
  there — the clean shot is the authoritative V2 evidence.

## 5. Per-animation FPS (Amendment 7) — measured on xvfb + llvmpipe, 540×960
| Animation | FPS | Frames | Worst frame | Frozen >200ms |
|---|---|---|---|---|
| idle_baseline | 9.7 | 20 | 143ms | 0 |
| deal_stagger | 10.9 | 22 | 133ms | 0 |
| pickup_lift | 9.5 | 10 | 138ms | 0 |
| turn_pulse | 10.8 | 22 | 133ms | 0 |
| turn_transition | 9.8 | 10 | 142ms | 0 |
| ghost_preview | 8.5 | 9 | 148ms | 0 |
| win_overlay_particles | 8.9 | 18 | 145ms | 0 |

Honest reading: ~9–11 FPS is the llvmpipe software renderer redrawing a 1080×1920 scene,
not the animations — the animations add no measurable cost over idle and no frame exceeded
200ms. **The ≥55 FPS target is NOT proven here.** Touch-run FPS: 14 (360×640), 16
(412×915), 3 (1080×1920, full-res software rendering). Real-device/emulator FPS stays open.

## 6. Audio licences (Amendment 9) — all CC0 1.0, Kenney (kenney.nl), attribution NOT required
| File | Kenney source file | Pack | Pack page |
|---|---|---|---|
| `client/audio/click.ogg` (0.100s) | `Audio/click_001.ogg` | Interface Sounds | https://kenney.nl/assets/interface-sounds |
| `client/audio/pickup.ogg` (0.102s) | `Audio/pluck_001.ogg` | Interface Sounds | same |
| `client/audio/place.ogg` (0.266s) | `Audio/impactWood_light_000.ogg` | Impact Sounds | https://kenney.nl/assets/impact-sounds |
| `client/audio/win.ogg` (1.387s) | `Audio/Steel jingles/jingles_STEEL02.ogg` | Music Jingles | https://kenney.nl/assets/music-jingles |
| `client/audio/lose.ogg` (1.002s) | `Audio/Pizzicato jingles/jingles_PIZZI01.ogg` | Music Jingles | same |

Full table with SHA-256 per file, pack zip hashes, RMS/peak and bundled `License.txt` files:
`client/audio/LICENCES.md`. SHA-256 of the committed files matches the staging table exactly.
Win/lose mood was verified by measured pitch contour (win rises ~270→470 Hz, lose falls
~460→260 Hz), not by ear — Muse cannot listen to audio; Hassan judges the mood by ear.

## 7. A1 token list (Amendment 3)
Full list in `docs/phase2/W1_THEME.md` and in `client/scripts/ui.gd` (`UI.token_list()`):
bg-950 #0D0C09, bg-850 #171410, panel #1D1912, panel-2 #262017, surface-inset #0F0D0A,
surface-deep #15120D, surface-raised #221D15, gold-100 #F6E3B4, gold-300 #E9BD68,
gold-400 #D6A13D, gold-600 #8F6A24, em-400 #2A7A58, em-500 #3A7A5A, em-600 #1D5A41,
em-700 #174B35, em-800 #103624, em-900 #0A2418, ivory-d #D9C9A3, text #F5F0E7,
walnut-300 #6A4A2B, walnut-500 #4A3520, walnut-800 #2C1F12, danger #C4533A,
danger-text #E58A73, online #5CC78A, warn #E0A53A, mute #A99F8E, line #55432C,
line-soft #3A2F20.

## 8. Deviations (kept honestly)
- **W8 found a critical layout bug from W2:** `TableFrame` is a plain `Control` and does not
  size its children, so `board_scroll` and the overlay were size 0 — **no board tile ever
  rendered in W2–W7** (the stock pile and badge were misplaced too). Fixed in W8 by anchoring
  both to the felt area and verified by the fresh screenshot.
- **V2 top on the live shot reads 124** (toast covers the felt there); the clean shot
  54/54/55/54 is authoritative.
- **Wood:** round 1 was rejected (too wavy/regular, corrugated); round 2 accepted as walnut.
  The 2-round limit is used up (Amendment 11).
- **Mic button:** no voice feature exists in this codebase; the button showed a toast
  «المحادثة الصوتية ستتوفر قريباً» and did nothing else. It did not fake a voice feature.
  **RESOLVED by T2 (2026-12-08): the mic button was removed from the match action row**
  (commit `4b8e923`); voice chat is recorded as independent future work in
  `docs/phase2/FUTURE_VOICE_CHAT.md` and must not return before the feature exists.
- **`result.gd` double-plays the win/lose sound** when reached from the overlay (the overlay
  plays it once, then `result.gd` plays it again on setup). **RESOLVED by T1 (2026-12-08):
  `Fx.play_result()` dedups by result key** (commit `13ccc81`); the overlay is the sole
  owner, `result.gd` replays nothing, and `qa/result_sound.tscn` passes 18/18
  (win flow = 1 play, loss flow = 1 play, direct open = 1 play).
- **Hand tile 45.3dp at 360dp width** is a documented exception (tile size 136 is locked).
- **Win/lose sound mood** must be judged by Hassan by ear (pitch-contour selection only).

## 9. NOT tested / NOT proven (explicit)
- **No Android emulator run — verdict now delivered (W9 addendum, 2026-12-08 ~13:48 UTC).**
  The emulator child subagent completed with: **emulator NOT usable for FPS/perf evidence
  on this VM, and no APK was produced.** Two independent hard blockers:
  1. **No KVM** — CPU is Intel Xeon Platinum 8321HC, 4 CPUs, **no vmx/svm flags**,
     `/dev/kvm` does not exist; the emulator (37.4.2) refuses x86_64 guests without
     hardware acceleration, and the TCG fallback (`ANDROID_I_WANT_MY_TCG=yes`, `-accel off`)
     stayed `offline` for 50 min (never `sys.boot_completed=1`) and was killed.
  2. **Gradle cannot fetch the Kotlin plugin** — the Gradle daemon's TLS handshake to
     `repo.maven.apache.org` / `plugins.gradle.org` through the egress proxy hangs
     (30s read timeout), while the same hosts work from curl/Python and from Java's
     `HttpURLConnection`. The APK build therefore never completes.
  Environment built by that worker (kept, outside the repo): OpenJDK 17.0.21.1, Android SDK
  8.6 GB at `~/workspace/tools/android-sdk/` (platform-tools 37.0.4, build-tools 34.0.0,
  platforms android-34, emulator 37.4.2, system image x86_64 API 34 rev 14 — all SHA1-verified),
  AVD `fg-test` (Pixel 7, 1080×2400, 1.5 GB RAM, 2 cores — **deviation from the reference
  spec Snapdragon 778G / 8 GB / Android 13: API 34/Android 14, and 1.5 GB RAM instead of
  8 GB, because the VM cannot give an emulator 8 GB**). The Gradle project is fully generated
  and valid at `~/workspace/tools/android-sdk/fg-gradle-build/build/` — only the plugin
  downloads are missing. The repo was untouched by that worker. **What would unblock this:**
  a host with KVM (`/dev/kvm`, vmx/svm) and ≥8 GB free RAM, or a real Android device; and a
  network path where Java can complete TLS to `repo.maven.apache.org` and
  `plugins.gradle.org`. **Emulator specs and emulator FPS remain NOT proven.**
  The reference device (Snapdragon 778G / 8GB / Android 13) was never run.
- **No real device.** All FPS/memory numbers are xvfb + llvmpipe on this VM (4 CPUs,
  7.8GB RAM). The ≥55 FPS target and the ≤250 MB resident limit are proven only in the
  steady state on this machine, not on a device.
- **No real-money / production deploy.** No GitHub push, no deploy; the return archive is
  the delivery.
- **Acceptance is match-screen only** (Amendment 12): V7/V11/V12 were not judged on all
  17 screens — only the match screen's icons (V7) and the regression that all screens open
  (V11) were checked.
- **Win/lose sound mood** was not judged by ear (see §6).
- **The 4-player QA combos are slow under llvmpipe** (~120s+ per match); the 180s loop
  limit in `qa.gd` exists for that reason.

## 10. Return archive
`~/workspace/friends-group-delivery/fg-phase2-delivery.tar.gz` — full project **with `.git`**
(9 commits W0–W9, tag `handover-b05491e`), plus the preserved original handover archive
(`original/fg-handover.tar.gz`, SHA-256
`9565b4909c19e6666e8cf56af6013d51ebeeb8cf6a1e429a58706267a925a822`).
Excluded from the archive: `node_modules`, `.godot`, `dist`, `android/build`, `*.apk`
(same exclusions as the original handover).
