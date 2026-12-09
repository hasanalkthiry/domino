# W3 — Entry + hub: splash / login / home rebuilt on shared components

Date: 2026-12-09. Branch: `w0-recreate`. One commit on top of the W2 commit
`c0f0485`. Server diff vs `0f2d6df`: **zero**. `match.gd`, `win_overlay.gd`,
`fx.gd`, `net.gd`, `main.gd`: **not modified**. All numbers below are from
actual runs; logs in `docs/phase3/evidence/w3/logs/`, screenshots in
`docs/phase3/evidence/w3/shots_<size>/` and `docs/phase3/evidence/w3/states/`.

This commit also carries the judge's three mandatory documentation records
(see §7): the A6 count correction in the W1 record (26 → 25/25), the
blocked unblock-button defect registered for W6, and the Home toast-overlap
note registered as a pre-existing observation (characterized in §5).

## 1. Per-screen rebuild notes

### splash.gd (mockup 01)
Changed:
- The fake progress bar (`ColorRect` + `_process` segment loop) is
  **replaced by real boot progress** — see §2. The bar is now
  `UI.progress_bar` with a gold-gradient fill (`UI.grad_box(GOLD_L, GOLD)`).
  `_process`, `seg`, and `_t` are deleted.
- The retry button moves from absolute positioning (B3 clip/overlap risk
  at 360×640) into the layout flow: it is appended to the splash `VBox`
  on wake failure. Behaviour unchanged (`app.reset_to("splash")`).
Preserved exactly: logo + tagline + status/version texts; the whole boot
sequence and routing (`Net.wake_server` with its status callback,
`Net.token` check, `Net.connect_ws`, 15 s online wait, `Net.refresh_me`,
lobby/match restore routing) — only the bar's displayed value and the
retry button's placement changed. No `Fx` calls added (still zero).

### login.gd (mockup 02)
Changed:
- The state line (session note / browser-wait / failure / success) now
  renders inside a shared `UI.card_panel("standard")` with 28/20 padding
  instead of a bare label; the card is hidden while the state text is
  empty. A small `_set_status()` helper keeps text + card visibility in
  sync at the exact points the old code assigned `status.text`.
Preserved exactly: logo, ivory Google button (`UI.btn` ivory, min height
130 → measured 144 u = 48 dp), all Arabic texts including the two footer
lines (terms/privacy text and link behaviour — **Q6: unchanged, no new
pages**), `Net.google_login` flow, button disable/re-enable points, the
post-login WS wait, `refresh_me`, and routing. There is no separate
"blocked" state in the code: server errors (including a blocked account)
arrive through the same failure state via `r.error` — recorded here so
the plan's "blocked states" wording is not over-claimed.

### home.gd (mockup 03)
Changed:
- Hero card: flat `UI.box(FELT_D, …)` → emerald gradient
  `UI.grad_box(FELT, FELT_D, 40, gold border, 3)`.
- Quick tiles: text glyphs `"+"` / `"#"` / `"♟"` replaced by filled
  `ActionIcon` kinds (`plus` / `code` / `users`, W1-extended set) above
  the label inside the same `UI.btn` secondary tiles (same height 190,
  same destinations, same order).
- Section label "اختصارات" now via the shared `UI.section_label`
  factory (size 34 preserved; colour/weight follow the factory — MUTED,
  non-bold — the documented unification; the label is R1-verified, §4).
Preserved exactly: header (avatar, name, `info` line), hero texts and the
"العب الحين" quick-play button, `room:quick` call + payload + failure
toast (`app.toast(r.error, "error")` — same `main.gd` msg/error sites),
tiles/shortcuts destinations and order, the offline label (same text,
same `_fill` condition), `on_resume` (`refresh_me` → `_fill`), `on_evt`.
**Q2 deferral:** the Mockup 03 online-friends strip and last-match card
are **not built** (binding deferral); the rebuilt home therefore still
differs from Mockup 03 by exactly those two elements, and by nothing
else that the mockup shows. **Q5:** the screen title remains the gold
Plex-Bold wordmark text from the shared scaffold; no logo variant was
invented.

## 2. Splash progress — resolution (a): wired to REAL boot milestones

The bar now displays the discrete real milestones of the existing boot
sequence (mapping implemented in `splash._boot` via `_set_progress`;
`Net.wake_server` itself untouched):

| Bar value | Real event |
|---|---|
| 0.05 | boot entered |
| 0.05 → 0.55 | each failed wake attempt `i` of 16 (the existing `wake_server` status callback): `0.05 + 0.5·(i+1)/16` |
| 0.60 | `wake_server` returned true |
| 0.70 | `Net.connect_ws()` called |
| 0.85 | WebSocket online (auth completed) |
| 1.00 | `Net.refresh_me()` completed (or boot decision reached: no token → login) |

On wake failure the bar stays at the last real milestone (measured:
550/1000 after all 16 attempts — `states/splash_retry_*.png`,
probe-retry logs) and is never completed fictitiously. Measured during a
live boot (probe `boot` mode): distinct sampled values `[50, 700, 850]`
(monotonic; the 600 frame fell between two polls, and routing can cut
the final 1000 frame — a second boot run sampled `[50, 700, 850, 1000]`).
No claim beyond this mapping is made: the bar shows boot phase progress,
not bytes or time estimates.

## 3. A5 functional re-tests (per-step evidence)

Environment for all rows: dev server `server/test/devserver.ts` on
`http://127.0.0.1:8787` (in-memory DB), client under `xvfb-run -a`,
Godot `4.3.stable.official.77dcf97d8`, probe `client/qa/w3_probe.tscn`.
Logs: `evidence/w3/logs/probe-*.log`. qa.gd's pre-existing coverage
(splash→home with saved token, screen opens) also passed (82/82, §6) and
is cited, not re-counted, where it overlaps.

### splash
| Step | Expected | Actual | Result | Evidence |
|---|---|---|---|
| Boot vs live dev server (saved token) | reaches home (or session-restore routing) | home directly; one earlier run routed via lobby after a leftover quick-play lobby, left it and reached home | PASS | probe-boot.log `splash_boot_to_home` (routed_via recorded), `states/splash_boot.png` |
| Progress bar during boot | real milestone values, monotonic | samples [50, 700, 850] (run 2: […, 1000]) | PASS | probe-boot.log |
| Wake failure (dead `FG_SERVER=127.0.0.1:9`) | failure status + retry offered | status «تعذر الوصول للخادم» after 16 attempts; bar frozen at 550 | PASS | probe-retry-360.log, `states/splash_retry_360x640.png` |
| Retry button layout at 360×640 | in flow, ≥48 dp, no overlap/clip | parent = VBoxContainer; rect (90,1375) 900×144 u = 48.0 dp; intersection with status = 0; inside viewport | PASS | probe-retry-360.log |
| Press retry after server returns | boot re-runs and completes | `Net.server` pointed at the live server (staging service restoration), real button press → routed to login (no token) | PASS | probe-retry-*.log `retry_press_reboots_to_login`, `states/login_after_retry.png` |

### login
| Step | Expected | Actual | Result | Evidence |
|---|---|---|---|
| Open with no session (boot routing) | login shown | reached from splash | PASS | probe-login.log |
| Note state (from splash/auth-fail args) | note visible | card visible with «تعذر استعادة الجلسة» | PASS | probe-login.log, `states/login_note.png` |
| Empty state | no stray empty card | card hidden when note = "" | PASS | probe-login.log, `states/login_initial.png` |
| Google button hit area | ≥48 dp | 144 u = 48.0 dp | PASS | probe-login.log |
| Press Google → browser-wait state | button disabled + wait status | status «افتح المتصفح وأكمل تسجيل الدخول…», disabled = true (dev-server `/auth/flow` endpoint answered; poll pending) | PASS | probe-login.log, `states/login_waiting.png` |
| **OAuth completion (real Google account)** | — | **not executed** | **NOT PROVEN** (M3) | test-login covers only the post-auth path; recorded, not claimed |
| Failure state (flow cannot start) | error status + button re-enabled | with `/auth/flow` unreachable: status «تعذر بدء تسجيل الدخول», button re-enabled | PASS (flow-start failure) | probe-loginfail.log, `states/login_failure.png` |
| Failure state (post-browser poll `status=error` / expiry) | — | reachable only via a real browser flow return | **NOT PROVEN** | reason recorded; not faked |

### home (real session via test-login, dev server)
| Step | Expected | Actual | Result | Evidence |
|---|---|---|---|
| Quick-play «العب الحين» | `room:quick` → lobby | lobby reached (real request) | PASS | probe-boot.log |
| Tiles ×3 | create / join / friends | each reached; `back()` home | PASS ×3 | probe-boot.log |
| Shortcuts ×4 | stats / history / profile / settings | each reached; `back()` home | PASS ×4 | probe-boot.log |
| Connection drop (server killed) | conn banner appears | banner visible (ever_online ∧ ¬online ∧ want_connection) | PASS | probe-boot.log, `states/home_offline_banner.png` |
| Home offline label | shown when home re-renders offline | after stats→back (resume refill): «غير متصل بالخادم، جارٍ إعادة الاتصال…» present | PASS | probe-boot.log, `states/home_offline_label.png` |
| Reconnect (server restarted) | back online, banner hides | health OK → fresh test-login session (dev DB is in-memory; the old token is unknown to the new instance — a dev-environment constraint, documented) → WS online → banner hidden | PASS | probe-boot.log |
| `on_resume` refresh | `refresh_me` re-fetches profile | local `Net.user` deliberately emptied, then real `back()` resume → `displayName` repopulated from server and home name label rebuilt | PASS | probe-boot.log |

Note on method (probe development, kept honest): the first offline
attempt used `Net.disconnect_ws()`, which by design hides the banner
(it clears `want_connection`); the probe was corrected to a real
transport drop (server kill). The first version's failure log was
superseded by the corrected run; both are consistent with `main.gd`'s
banner condition, which was not modified.

## 4. Layout / touch / RTL verification

Touch (`qa/touch.tscn`, FG_SHOTS per size; logs `touch-<size>.log`):
- **home: 13 interactive controls at every size — 0 FAIL rows, 0 overlaps
  at 360×640, 412×915, and 1080×1920.**
- splash: only interactive element is the retry button — measured in the
  retry probe: 144 u = 48.0 dp, in flow, no overlap, inside viewport
  (360×640 and 1080×1920 runs).
- login: Google button 144 u = 48.0 dp (probe-login); no other
  interactive elements exist on the screen.
- Whole-app totals (honest context): 360×640 → 99 controls, 7 sub-48dp
  rows — **all 7 are the accepted match screen's hand TileViews**
  (pre-existing, judge-noted, out of scope); 412×915 → 102 controls,
  0 under; 1080×1920 → 99 controls, 0 under; **overlaps = 0 at all
  sizes**. (Control totals vary ±3 by staged account data — e.g. W2's
  run had blocked rows this run's account lacks.)

RTL (`qa/w3_probe.tscn` mode `rtl`; `evidence/w3/rtl_measurements.csv`,
24 rows = 8 labels × 3 sizes, **all PASS**):
- home RIGHT labels (R1 criterion, gap_right ≤ 8 u): name (3–5),
  info (2–5), hero title (2–4), section label «اختصارات» (3–5).
- splash tagline + status and login title + status are CENTER-authored,
  measured with the R9 centre criterion (centre Δ ≤ 3 u at every size).
- R10 consequence: splash/login were W2 N/A ("no RIGHT-intent label") —
  they remain centre-only by design and are now covered by R9-centre
  rows; home's R10 row is superseded by the four R1 rows above.
- Technique note: the first 412×915 measurement round produced false
  failures because the scan converted bands with a fixed 1920 height —
  at 412×915 the stretch/expand canvas is 1080×2398. The scan now
  converts via the real visible rect; the corrected re-run passes 9/9
  and the failed round's log is retained (`probe-rtl-412x915.log` is
  the final run; the interim failure is described here, not hidden).

Screenshots: per-size screen shots in `shots_<size>/` (touch + rtl sets),
state shots in `states/` (splash boot/retry ×2 sizes, login
initial/note/waiting/failure/after-retry, home offline banner/label,
toast overlap before/after).

## 5. Judge's Home overlap note — characterization (Step 0.3)

**Identification.** The bar in the W2 R10 home capture is the app-root
toast (`main.gd` `toast_box`, z_index 100 root chrome,
`mouse_filter = IGNORE`, auto-dismiss after 3.2 s + fade). It carried
the server error text «المباراة انتهت» (`server/src/game-engine/
match.ts:116`, returned when playing on a finished match, surfaced via
`app.toast(..., "error")`). It was created while the current screen was
the match (so `main.toast()` set `toast_box.offset_top = 560`, the
match position) and was still visible after navigation to Home, lying
across the hero card's gold «العب الحين» button. It is **not** part of
home's layout, not an interactive-element overlap, and not an RTL/W2
effect (the toast machinery is untouched since Phase 2).

**Measurements** (identical staging in both trees: real bot match →
toast on match → immediate `reset_to("home")` → measure; probe mode
`overlap`, logs `probe-overlap-before.log` / `probe-overlap-after.log`,
shots `states/home_toast_overlap_{before,after}.png`):

| | toast rect | hero button rect | intersection |
|---|---|---|---|
| Before (pre-W3 home, `c0f0485` worktree) | (40, 560) 1000×92 | (68, 510) 944×144 | 944×92 = **86,848 u²** |
| After (rebuilt home) | (40, 560) 1000×92 | (68, 510) 944×144 | 944×92 = **86,848 u²** |

**Verdict.** Byte-for-byte the same transient root-chrome overlay
before and after the rebuild; the hero button's geometry did not move,
and **home's own interactive controls have 0 overlapping pairs** in
both trees (probe check + touch suite). The W3 acceptance of
0 clip/overlap for the three screens' own layouts is met. Any change to
toast positioning would belong to `main.gd` (outside W3's file scope
and adjacent to A6 toast sound sites) — **not done here**; the note
stays on record for a future unit if the judge wishes to schedule it.

## 6. Gates and full battery (actual runs)

| Suite | Result | Log |
|---|---|---|
| Import | exit 0 | logs/import.log |
| A1 gate — match_regression compare | mid_match diff **0 px**, end_overlay diff **0 px**, win_count=1 result_plays=1, exit 0 | logs/matchreg-compare.log |
| Server `npm test` | **run 1: 99/99** (exit 0; flake did not occur; no further runs needed) | logs/server-run1.log |
| qa.tscn | **checks=82 fails=0** | logs/qa.log |
| action_states | **10/10** | logs/action_states.log |
| result_sound | **18/18** | logs/result_sound.log |
| button_states | primary 0.970/+2.0, reached 133 ms raw (isolated showcase class; raw-scene llvmpipe jitter — W1 raw 97 ms, W2 raw 84 ms), secondary 0.970/+2.0 @91 ms, disabled_fires=0 everywhere; exit 457 ms / chat 463 ms = **NOT PROVEN class** (decision log; not chased, no Tween/match edits) | logs/button_states.log |
| components ×3 sizes | **56/56 at 1080×1920 (attempt 1)**; 360×640 and 412×915 attempt 1 failed only the btn press-timing check (108/103 ms interpolated — the documented llvmpipe jitter class from W2), **attempt 2: 56/56 at both**; no check modified; all attempts logged | logs/components-*.log |
| w3_probe boot | **26/26** (splash progress, home paths, resume, offline/reconnect) | logs/probe-boot.log |
| w3_probe retry ×2 sizes | **8/8** at 360×640 and 1080×1920 | logs/probe-retry-*.log |
| w3_probe login / loginfail | **6/6** / **3/3** (+ OAuth NOT PROVEN note) | logs/probe-login.log, probe-loginfail.log |
| w3_probe rtl ×3 sizes | **9/9** at every size (24 CSV rows PASS) | logs/probe-rtl-*.log |
| w3_probe overlap before/after | identical intersection 86,848 u²; home own-controls overlap = 0 | logs/probe-overlap-*.log |
| touch ×3 sizes | home 0/0/0 (see §4); app overlaps 0 at all sizes | logs/touch-*.log |
| A6 freeze | **25 code sites, per-file distribution identical to the corrected W1 table and W2 re-check** (main 3, screen 1, ui 3, create_room 1, dm 1, lobby 1, match 10, result 1, settings 4); splash/login direct Fx sites = 0 | evidence/w3/a6-freeze.txt |

## 7. Judge's documentation records carried in this commit

1. **A6 count correction (W1 record):** `docs/phase3/evidence/w1/
   a6-freeze.txt` headline corrected 26 → **25 before / 25 after** with
   a dated correction note, and `docs/phase3/W1_COMPONENTS.md` §6
   headline corrected likewise. The per-file audit rows and full
   listings are unchanged — a documentation arithmetic error only,
   **not a sound regression**. Also recorded in `DECISION_LOG.md`.
2. **Blocked unblock-button defect → W6:** registered in
   `DECISION_LOG.md` as a pre-existing defect (33.7 dp at 360×640 from
   `blocked.gd`'s own (300,90) override, byte-identical since the tag),
   outside W2's scope, to be fixed or formally decided in **W6**.
3. **Home toast-overlap note:** registered in `DECISION_LOG.md` as a
   pre-existing visual observation for W3 review (not an RTL regression
   from W2); characterized with before/after measurements in §5 above.

## 8. Explicit NOT-tested / deferred list

- **Real Google OAuth completion: NOT PROVEN** (M3) — only the client
  browser-wait state against the dev-server flow endpoint was
  exercised; the post-browser poll failure/expiry states are likewise
  **NOT PROVEN** (reachable only via a real browser flow return).
- Online-friends strip + last-match card on Home: **deferred per Q2**
  (Mockup 03 gap recorded in §1).
- Android / real device / FPS / memory: not tested (Q11 scope;
  xvfb/llvmpipe only) — including on-device RTL and the NOT PROVEN
  match-button timing re-measurement.
- Audible sound quality: not tested (dummy audio driver; counts only).
- Two-device match: not tested.
- Hover on real touch hardware: N/A (xvfb pointer only).
- Toast positioning redesign (`main.gd`): out of W3 scope — see §5.
- Splash progress granularity between milestones (e.g. per-byte wake
  progress): the server wake endpoint exposes attempts only; the bar
  shows the discrete real milestones of §2 and nothing finer is claimed.
