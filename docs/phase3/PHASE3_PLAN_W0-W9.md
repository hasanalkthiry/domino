# Friends Group — Phase 3 detailed plan W0–W9

Status: **CONDITIONALLY APPROVED by the judge (ChatGPT) — the 7 mandatory
amendments in the judgment §4 are applied in this version (see the amendment
log directly below), and Q1–Q14 are decided (judgment §3) and recorded in
`docs/v2/DECISION_LOG.md` (P3 section, 2026-12-09). No screen has been
changed.** W0 is done (original commit `31fd65d` on the old account; recreated
content-identically as `80813a4` in the account-migration handover, see §W0);
W1 must not start until Instinct's independent W0 verification is complete.
Rollback point: annotated tag `phase2-accepted` on `0f2d6df` (verified in W0).
Branch: `friends-group`, repo `~/workspace/friends-group/`.
Date: 2026-12-08. Amended: 2026-12-09.

## Amendment log — judge's 7 mandatory amendments (judgment §4), applied 2026-12-09

| # | Amendment | Where applied |
|---|---|---|
| M1 | Fix the A1 capture environment: reproducible capture conditions, capture timing per state, and fixed masking rules | §1 (new "Capture environment (fixed)" and "Masking rules (fixed)" subsections) |
| M2 | Clarify the A4 measurement count: "9 measurements per row" vs R1–R10 | §3 (count paragraph replaced; per-case/per-size counts and totals now explicit) |
| M3 | Clarify A5 coverage: separate real Google OAuth from test-login, and real report submission from form-validation-only testing; substitutes never count as PASS for the real path | §0 A5, §4 (intro + login/report rows), §7 W6/W9 |
| M4 | Correct P3-12: no podium is built; leaderboard is list-only per Q3 | §8 P3-12 (rewritten), §7 W5 scope, §9 Q3 |
| M5 | Document the Q11 limits: xvfb/llvmpipe success does not prove Android FPS, memory use, or Android compatibility | §9 Q11, §10, §7 W9 |
| M6 | Touch gate clarified: 48dp measures the actual interactive hit area, not only the visible drawing; expanding a hit area must not create overlap with another element | §0 (fixed constraints), §2, §6 (touch row), §8 P3-07 |
| M7 | Separate the W9 result from final-release acceptance: Phase 3 delivery is not release acceptance; the final release gate (Android, performance, memory, real device, two-device match, Hassan's approval) remains | §7 W9, §12 |

The judge's §2 additions are also folded in where they belong: A1 mask/capture
rules (§1), A3 acceptance-record fields incl. commit, disabled-callback proof,
pressed movement/duration measurement, and hover N/A on touch (§2), A5
per-step evidence fields (§4 intro), and A6 comparison beyond `Fx.*` call
presence — trigger positions, per-path counts, ordering, `play_result`
dedup behaviour, and `toast()` sounds (§5).

## 0. Binding rules (from the brief + the judge's six amendments)

- **Match screen is the binding visual reference** (as accepted at `0f2d6df`).
  Where an old reference conflicts with it, the match screen wins; every
  overridden conflict is logged in `DECISION_LOG` the same day (see §7).
- **A1 — Match-screen protection (fixed constraint).** The accepted match screen
  is protected visually and functionally. No central-theme or shared-component
  change (`ui.gd`, card/button factories) may change its appearance or behaviour.
  New/improved components are isolated or provide compatibility preserving the
  match screen as accepted. A visual + functional regression test for the match
  screen runs after every unit that could affect it (gate in §1). Any necessary
  change to it is raised to Hassan before execution, never done without his approval.
- **A2 — Preserve screen functions (fixed constraint).** Rebuild is visual, not
  functional. Preserve ALL current functions: navigation, auth, room create/join,
  input validation, messages, permissions, blocking, reports, settings, server
  connection. Never turn a working screen into a shape-only UI, mock data, or
  dead buttons. Any function that cannot be preserved is raised before execution,
  never silently deleted.
- **A3 — Shared components approved before generalisation (extends B2).** Each
  shared component gets an independent acceptance test before being generalised:
  normal, pressed, disabled, focus, typing, errors, RTL, and different sizes as
  applicable (§2). Components are tested on ONE representative screen first, then
  generalised after approval.
- **A4 — Tightened RTL test in B1.** Verify the ACTUAL text position inside its
  container at all three sizes, including Arabic mixed with English and numbers,
  long titles, input fields, and labels inside cards (§3). `align=RIGHT` alone is
  not enough; the fault may be in the container direction or element ordering.
- **A5 — Functional regression test per screen (extends B3/B5).** For each
  rebuilt screen, its core functional path is documented BEFORE the change (in
  `docs/phase3/W0_INVENTORY.md` §4) and re-tested after (§4 table). Layout
  success is not accepted if a previously working function breaks.
  **Coverage honesty (M3):** a substitute test never counts as PASS for the
  real path. Success of `test-login` on the dev server does NOT prove real
  Google OAuth (browser flow + real authentication); success of report-form
  validation (reason selection / required-field errors) does NOT prove real
  report submission. If a real path cannot be executed in the test
  environment, it is recorded as **not proven (غير مثبت)** in the unit's
  evidence — never as PASS on the strength of a substitute.
- **A6 — "No sound deletion" defined (extends B4).** Forbidden to change
  sound/vibration trigger positions or play counts during the rebuild, except to
  fix a proven bug after documenting it and getting Hassan's approval. Run the
  18/18 sound tests and related regression tests (§5).
- **Fixed constraints (unchanged):** no server or game-rules change (server diff
  must stay empty in every unit); no GitHub/Render push; no new features outside
  the visual rebuild (voice chat stays documented future work in
  `docs/phase2/FUTURE_VOICE_CHAT.md`, not built here); honest numbers + explicit
  not-tested list (§8).
- **Touch gate (M6):** the 48dp minimum measures the **actual interactive hit
  area** of the control, not only its visible drawing size. A control whose
  drawing is smaller than 48dp passes only if its real hit area is expanded to
  ≥48dp (e.g. via `hit_wrap`), and that expansion is itself verified to create
  **no overlap** with any neighbouring interactive element (the touch run's
  0-overlap check covers the expanded hit areas, not just the drawn rects).
- **Scope:** rebuild the 16 screens — splash, login, home, create_room,
  join_room, lobby, result, history, stats, leaderboard, friends, dm, blocked,
  report, profile, settings. `match.gd` is NOT redesigned and NOT touched except
  for a documented reason raised to Hassan before execution (A1).
- **Per-unit rule (judge's condition):** each unit has its own commit, a rollback
  point, an expected file list, acceptance criteria, and test results.

## 1. A1 — Match-screen regression gate (runs after every affecting unit)

Units that can affect the match screen: **W1** (shared components / `ui.gd`),
**W2** (RTL fix via `UI.lbl()`), **W8** (theme unification). W3–W7 touch only
their own screen files and must still run the gate's cheap half (screenshot
diff) as a sanity check; W0 and W9 run the full gate by definition.

Gate procedure (new scene `client/qa/match_regression.gd` + `match_regression.tscn`,
created in W1, reused thereafter):

**Capture environment (fixed — M1).** Every capture for this gate, reference
and candidate alike, is taken under exactly these conditions, recorded in the
gate report each run:
- Godot `4.3.stable.official.77dcf97d8` (the W0 baseline build), Linux,
  `xvfb-run -a` + llvmpipe (GL Compatibility renderer, as in `project.godot`).
- Viewport 1080×1920 (the project's `window/size/viewport_width/height`),
  stretch mode `canvas_items`, aspect `expand` — no window override.
- Locale `ar` (project fallback), the project's bundled fonts only, UI scale
  as shipped in `project.godot` (no per-run scaling changes).
- Same dev server (`server/test/devserver.ts`, PGlite in-memory) and the same
  scripted harness state as the Phase 2 T7 mid-match setup (bot match, board
  with tiles placed, my turn) plus the end-overlay state.
- **Capture timing (fixed):** a capture is taken only after the scene has
  settled — the scripted flow waits until the target state is reached AND all
  running tweens/animations for that state have finished (no mid-animation
  frames), then captures the same settled frame on every run. Two captures are
  never compared if they were taken at different points of an animation.

**Masking rules (fixed — M1).** Non-deterministic areas are masked by fixed
rectangles whose coordinates and dimensions are defined in the
`match_regression` scene and listed in the gate report. Rules:
- Masks may cover only genuinely non-deterministic content (tile faces dealt
  by the bot, timer digits, avatar initials of bot players).
- A mask must never cover a deterministic UI element, or any part of the
  tiles' frames, buttons, or layout structure.
- Masks are never widened, moved, or added to hide an unexplained visual
  difference; any mask change is itself a gate-relevant change, recorded with
  its reason in the unit's evidence and in `DECISION_LOG`.
- For every compared state the gate saves three files: the reference capture,
  the new capture, and the diff report (differing-pixel count per area).

1. **Screenshot diff (visual).** Capture the match screen at 1080×1920 from the
   deterministic harness state defined above. Compare pixel-for-pixel against
   the reference captures taken at `phase2-accepted` (stored in
   `docs/phase3/evidence/match-reference/`).
   - **Threshold / decision rule:** 0 differing pixels outside the masked
     non-deterministic areas defined above.
   - Any differing pixel in a deterministic area = **gate FAIL** → stop the unit,
     do not commit, raise to Hassan with the diff image. No "close enough".
     A small or hard-to-see deterministic difference is still a FAIL; a
     difference wholly inside a documented mask is not a FAIL.
2. **Functional checks (same run):** deal → playable tile lift → pickup →
   place → draw → pass → turn transition → end overlay → result screen, i.e.
   the existing `qa.gd` `play_combo` draw_2 path (already green 82/82) plus
   `result_sound.tscn` 18/18 and `action_states.tscn` 10/10.
   - Any check that was green at `phase2-accepted` and is now red = **gate FAIL**.
3. **Sound counts:** `Fx.play_counts` for the match flow must equal the
   Phase 2 counts for the same scripted flow (A6 freeze, §5).
4. If the gate fails because a match-screen change is genuinely necessary, work
   STOPS on that unit and the change is raised to Hassan with: what must change,
   why, the exact diff, and the new expected screenshots. Nothing is committed
   until he approves.

## 2. A3 — Shared-component acceptance procedure (W1)

For EACH new or changed shared component, an independent acceptance test runs
BEFORE it is generalised to more than the representative screen:
1. **Component showcase scene** (`client/qa/components.tscn` + `components.gd`,
   created in W1): renders the component in isolation at 360×640, 412×915,
   1080×1920.
2. **States tested per component (as applicable to its nature):**
   normal, hover, pressed (scale 0.97 + 2px offset, ≤100 ms — the T3-proven
   behaviour, re-measured: the test measures the actual movement and its
   duration over time, not only the final values), disabled (the test proves
   the callback is NOT executed — 0 callbacks fired — not merely that the
   component looks dimmed; also no movement, visibly dimmed), focus (visible
   focus ring/border), typing (field accepts input,
   caret, max-length enforced), errors (error state renders, error text visible),
   RTL (text position verified per §3), sizes (renders at all 3 sizes, 0
   overlaps, hit area ≥48dp measured on the actual interactive area per §0/M6).
   **Hover:** on a touch-only target with no pointer, hover is recorded as
   **not applicable** for that component — it is documented as such, never
   replaced by an unrelated test and never silently counted as passed.
3. **Representative screen first:** each component is wired into exactly ONE
   representative screen and that screen is screenshot-tested at 3 sizes and
   functionally re-tested (A5 path) before the component is used anywhere else.
   Representative screens: buttons/cards/fields → `create_room` (densest form
   screen); list rows / stat tiles → `profile`; switch/segmented → `settings` /
   `create_room`; empty/loading/error states → `history` / `leaderboard`.
4. **Generalisation only after approval:** the component's acceptance record
   is written into `docs/phase3/W1_COMPONENTS.md`; only then may W3–W7 use it.
   Each record names: the component, the commit that changed it, every state
   tested, all three sizes, and the representative screen it was tested on
   (states × sizes table + screenshots). No record, no generalisation. A component
   that fails any state is fixed in W1, never worked around per-screen.
5. **A1 interaction:** every component change re-runs the §1 match gate, because
   components are shared with the match screen. A component is NOT accepted if
   it changes match-screen pixels (see §1 threshold) — in that case it is
   isolated (separate factory/variant) or given a compatibility path that
   preserves the match screen.

## 3. A4 — RTL verification matrix (W2, re-run in W8/W9)

The B1 fix is verified by the ACTUAL rendered text position (pixel columns),
not by the `align` property. Probe scene `client/qa/label_probe.gd` (created
in W2, kept for W8/W9): full-width labels with the same Arabic text under the
real RTL root (`main.gd:24`), plus the matrix below.

**Measurement count (clarified — M2; this replaces the earlier ambiguous
"9 measurements per row" wording):** each case R1–R9 is measured once per
size at the three sizes (360×640, 412×915, 1080×1920) = **3 measurements per
case, 27 measurements for R1–R9**. R10 is a per-screen case: one section label
on each of the 16 screens at the three sizes = **48 measurements**. The full
matrix is therefore **75 measurements**, each recorded as a screenshot plus
the pixel columns of the rendered text, the container bounds, and the
padding. Mixed-direction content is measured on the real strings (R2's
`ABC123` token and R3's digits inside an Arabic sentence are measured as
rendered, not assumed).

| # | Case | Pass condition (pixel-verified) |
|---|---|---|
| R1 | Plain Arabic section label, `align=RIGHT` | Text pixels start within 8 units of the container's right edge, end ≥ 40% across |
| R2 | Arabic mixed with English (`"الغرفة ABC123"`) | Arabic portion right-aligned; Latin token reads left-to-right inside the line; no mirrored letters |
| R3 | Arabic mixed with numbers (`"المستوى 12 · 250 خبرة"`) | Digits render in correct order and position (not mirrored, not split) |
| R4 | Long title (wraps to 2 lines) | Both lines right-aligned; no line starts at the left edge; no clipping |
| R5 | Input field (`LineEdit`, placeholder + typed Arabic) | Placeholder and typed text start at the visual right; caret at the right on focus |
| R6 | Label inside a card (`grad_box`/`panel_box`) | Text position identical to the same label outside a card (card padding aside) |
| R7 | Label inside a row (`HBox` with an icon/button) | Label sits at the visual right end of the row; element order is label-right, control-left (or as designed) |
| R8 | The `result.gd` us/them pair (LEFT vs RIGHT columns) | Columns keep their intended sides after the fix — us on its side, them on theirs (verified visually, not blindly flipped) |
| R9 | A label with `align=LEFT` and one with `align=CENTER` (controls) | LEFT renders left, CENTER renders centred — proves the fix is a direction mapping, not a global right-shift |
| R10 | One label per rebuilt screen (16 screens) | Each screen's section label passes R1 at all 3 sizes |

Fix candidate (to be confirmed or replaced by the W2 probe): a central mapping
inside `UI.lbl()` (`ui.gd:180-191`) swapping RIGHT↔LEFT under an RTL root, so
all 51 call sites are fixed in one place. If the probe shows a different root
cause (e.g. per-label `layout_direction`, container direction, font shaping),
the fix follows the probe result and this plan's W2 acceptance is re-stated in
the W2 evidence doc — the matrix above does not change. **B1 scope guard
(Q13):** if the central fix changes match-screen pixels, the match screen is
exempted via a call-site opt-out (legacy behaviour preserved for `match.gd`
call sites only) — unless Hassan pre-approves the corrected rendering. The
§1 gate decides; the decision is recorded in `DECISION_LOG`.

## 4. A5 — Per-screen functional-path table (from W0 inventory)

Each row is the A5 baseline for that screen: documented BEFORE the change in
`docs/phase3/W0_INVENTORY.md` §4, re-tested AFTER the change in its unit.
"Re-test" means running the path on the real client against the dev server and
recording PASS/FAIL per step in the unit's evidence doc. New QA checks are
added in W9 where the table says "uncovered".

**Per-step evidence (judgment §2/A5):** every screen's re-test report records,
for each step: the step executed, the expected result, the actual result,
PASS or FAIL, supporting evidence where needed, and the environment and
server used. A screen merely opening is not a passed functional path.
**Real vs substitute paths (M3):** the login row's Google path is a real
browser + authentication flow — `test-login` success on the dev server does
not prove it; if the real Google flow is not executed, that step is recorded
as **not proven**. The same rule applies to external links, settings
persistence across restart, reconnection, and any function needing real
server state; and for the report row, form validation alone is not a proven
submission (see the login/report rows).

| Screen | Core functional path (open → core → back/nav → error/disabled) | QA today |
|---|---|---|
| splash | boot → wake server → (fail: retry) → token? login : connect WS → refresh_me → home / match / lobby resume | `qa.gd:57` (splash→home only); retry path uncovered |
| login | open (note from splash/auth-fail) → Google button → browser flow → pending → success → connect WS → refresh_me → home; failure → error text + re-enable | opens-only (`qa.gd:76-79`); no functional check. **M3:** the Google step is proven only by the real OAuth flow; `test-login` covers the post-auth client path only, and if the real flow is not run the Google step is recorded as **not proven**, never PASS |
| home | open → header (avatar/name/level) → «العب الحين» quick-play → lobby; tiles → create/join/friends; shortcuts → stats/history/profile/settings; offline label when disconnected; on_resume refresh | nav + opens only; tiles/shortcuts unchecked |
| create_room | open → name (default `غرفة <name>`, empty→`"غرفة"`) → mode 2/4 × draw/block → target chips (11, default 100) → timer (default 30 s) → bots stepper (clamped ≤ players−1) → privacy toggle → create → `room:create` → lobby; failure → error toast, stays | `play_combo` drives create for 4 combos; name/chips/timer/privacy/toast unchecked |
| join_room | open → code field (6 max, uppercase, LTR) → paste (truncate 6) → join (length <4 → toast) → `room:join` → lobby; quick-play (Classic/Block) → lobby; public list (`room:list`) → row join → lobby; refresh | opens-only; code join/paste/list/row-join/quick-play uncovered |
| lobby | open (from create/join/quick/splash/result) → code card + copy → chips → seat grids (0+2 vs 1+3) → invite friend → quick chat (`chat:room`) → host start (disabled <2 players) → `match:started` → match; leave → `room:leave` → home; `room:lobby` re-render; `chat:message` append + `msg` sound | `play_combo`/`reconnect_test` land on lobby; kick/copy/invite/chat/leave/start-disabled uncovered |
| result | open (only from match end-overlay) → score card + round log + reason → Home (`room:leave` → home) / Rematch (`match:rematch`, toast, stays) / back-to-lobby; `room:lobby` event → lobby | content checks `_check_result` (4 combos) |
| history | open → loading → `history` → rows (badge/mode/layout/date) / error (red, no retry) / empty | opens-only; rows/counts/error/empty unchecked |
| stats | open → `refresh_me` → level card + XP bar + 7 tiles; back | opens-only; values unchecked |
| leaderboard | open → loading → `leaderboard` → rows (rank/avatar/name/level/wins, me-highlight, rank>50 footer) / error + retry / empty; on_resume reload | nav-only; ordering/top-50/me-row unchecked |
| friends | open → add-by-tag (6 digits, else error toast) → `friend:add` → groups (requests/online/offline) → per-friend actions (accept/decline/cancel/chat/block/report/remove, each with its confirm/toast/reload) → invite mode (`room:invite`); `friends:changed`/`friend:request`/`friend:presence` reload | open/nav only; all functional paths uncovered |
| dm | open (only from friends) → history (`chat:dm-history`) → bubbles (mine gold / other dark) → send (`chat:dm`, empty = silent no-op) → incoming `chat:dm` bubble + `msg` sound; back | **uncovered — never visited by `qa.gd`** |
| blocked | open → `blocks` → rows (name + unblock) / error / empty; unblock → `unblock` → toast on success only → reload; back | open/back only; unblock uncovered |
| report | open (only from friends) → reason radio (5, none pre-selected) → details (optional, ≤500) → submit: no reason → error toast; else `report` → success toast + back; failure → error toast | **uncovered — never visited by `qa.gd`**. **M3:** reason-selection / no-reason validation proves the form only; a PASS for the submission step requires an actual `report` submission result — validation-only runs are recorded as validation PASS + submission **not proven** |
| profile | open → hero + copy-ID (clipboard + toast) → `refresh_me` → level/XP card → 4 stat tiles → last-3 matches (`history`) → full history / stats → name edit (non-empty) → `profile:update` → toast; blocked → `blocked`; logout (confirm → `logout` → login) | opens/nav only; copy/save/logout/history unchecked |
| settings | open → sound toggle (`Fx.sound_on`, save, `click` feedback) → haptic toggle (`Fx.haptic_on`, save, buzz 60) → volume slider (0.1–1.0, step 0.05, `place` on drag end) → blocked link → privacy link (external browser) → footer (server/version) | opens/nav only; toggles/slider/persistence/links unchecked |

## 5. A6 — Sound-trigger freeze (must not move)

Trigger sites frozen at the `phase2-accepted` state (from W0 inventory §5.3).
Any unit that changes a file containing one of these sites must re-run
`result_sound.tscn` (18/18) and the related regression checks, and must record
that the trigger list below is unchanged in its evidence doc.

**Comparison scope (judgment §2/A6):** the freeze check is not limited to the
presence of `Fx.*` call sites in the files. For every affected path it also
compares: the trigger positions, the number of plays per path, the ordering
of sound vs haptic, the dedup behaviour in `play_result`, and the message /
alert sounds produced via `toast()`. A visual rebuild must never move a
trigger, change its timing, or drop a haptic under a UX-improvement pretext.

| Event | Trigger site (frozen) |
|---|---|
| `tap()` = `click` + buzz 15 | Every `UI.btn` via `ui.gd:229` (`pressed → Fx.tap(); cb.call()`); `screen.gd:94` bottom-nav buttons; `match.gd:431` action buttons; `create_room.gd:59,111,155`; `settings.gd:70` link rows |
| `tap()` (direct) | `match.gd:506` `_tap_tile` |
| `play("click")` | `settings.gd:77` (sound toggle on); via `tap()` everywhere above |
| `play("turn")` (= click) | `match.gd:403` my-turn change (+ `buzz(40)`, `:404`); `main.gd:138` on `room:invite` |
| `play("pickup")` | `match.gd:520` selecting a playable tile |
| `play("place")` | `match.gd:534` successful `match:play` (+ `buzz(25)`, `:535`); `settings.gd:88` volume-slider `drag_ended` |
| `play("draw")` (= pickup) | `match.gd:627` successful `match:draw` |
| `play("msg")` (= click) | `dm.gd:62` incoming `chat:dm`; `match.gd:683` `chat:message`; `lobby.gd:180` `chat:message`; `main.gd:117` any non-error `toast()` |
| `play("error")` (= click) | `main.gd:115` any `toast(…, "error")` |
| `play_result(win, key)` | `match.gd:606` (end overlay, sole owner); `result.gd:66` (dedup-suppressed if overlay already played). Dedup key = room code + `"|"` + `str(Net.last_result)`; dedup in `fx.gd:61-69`; buzz 120 ms (win) / 60 ms (lose) |
| `buzz(60)` | `settings.gd:78` toggling haptics on |
| `buzz(40)` / `buzz(25)` | `match.gd:404` / `match.gd:535` |
| (no direct call) | `friends.gd`, `blocked.gd`, `report.gd` have no direct `Fx.*` call — sounds only via `UI.btn` → `tap()` and toast sounds |

**Exception rule (A6):** changing a trigger position or play count is forbidden
unless it fixes a proven bug, documented in the unit's evidence doc and approved
by Hassan before the change. No such bug is known at plan time.

## 6. Test commands (exact, for every unit)

Dev server (from `server/`): `PORT=8787 npx tsx test/devserver.ts`
(PGlite in-memory, `ALLOW_TEST_LOGIN=1`). Test token:
`curl -s -X POST http://127.0.0.1:8787/auth/test-login -H 'Content-Type:
application/json' -d '{"name":"qa"}'` → `FG_TOKEN`.
Godot: `~/workspace/tools/godot-4.3/Godot_v4.3-stable_linux.x86_64`, import first:
`--headless --path client --import`. All client runs under
`xvfb-run -a` from the repo root with `FG_SERVER=http://127.0.0.1:8787`.

| Suite | Command | Must stay |
|---|---|---|
| Server | `cd server && npm test` | **99/99** (7 files). Known flake: `match.test.ts:56` failed twice in W0 full runs and passed alone (34/34) and in later full runs — re-run the file alone if it fails, record all runs, do not edit the test to make it pass. |
| Client full QA | `FG_SERVER=… FG_TOKEN=… xvfb-run -a godot --path client qa/qa.tscn` (~220–290 s) | **82/82** at W0; grows in W9 as new checks are added — the exact final count is whatever the run reports, never estimated. |
| Draw/pass 4-state | same env, `qa/action_states.tscn` | **10/10** |
| Result sound | same env, `qa/result_sound.tscn` | **18/18** |
| Button states | same env, `qa/button_states.tscn` | scale 0.970, offset +2.0, ≤100 ms (T3) |
| Touch/layout | `qa/touch.tscn` with `FG_WIN` + `FG_SHOTS` env, per screen at 360×640, 412×915, 1080×1920 | 0 overlaps, 0 clipped text, 0 sub-48dp touch targets (no exception applies in Phase 3). **M6:** the measured rect is the actual interactive hit area; hit-area expansions are included in the overlap check, so an expanded target that overlaps a neighbour FAILS |
| Match regression gate | `qa/match_regression.tscn` (§1) | 0 differing pixels in deterministic areas + all functional checks green |
| Component showcase | `qa/components.tscn` (§2) | per-component states × 3 sizes green |

Per-unit minimum: server 99/99 + the suites listed in that unit's table. Any
number that differs from the recorded baseline must be reported as the real
number, with the failing check named — never copied from an earlier run.

## 7. Units W0–W9 (detailed)

Order follows the judge's suggested structure. W1 (components) comes before
W2 (RTL) so the shared label factory is built once and the RTL fix lands in
it; W2 comes before all screen units so screens are built on correct labels;
W8 (theme unification + consistency + regression) comes after all screens so it
judges the finished set, not a moving target. W3–W7 are sequential commits on
one branch (no parallel checkouts — merge risk); W3/W4 and W6/W7 are swappable
in order if the judge prefers.

### W0 — Rollback point + 16-screen inventory — DONE (commit `31fd65d`; recreated content-identically as `80813a4` in the 2026-12-09 account-migration handover — 1 file, +1233, verified by diff)
- **Goal:** prove the rollback point and record the "before" state (functions,
  navigation, files, tests) for every screen.
- **Scope:** tag verification (§W0 inventory §1); inventory of all 16 screens
  + shared components + QA coverage + known defects (inventory §4–§6);
  baseline test re-runs (§W0 inventory §2).
- **Expected files:** `docs/phase3/W0_INVENTORY.md` (only file in the commit).
- **Acceptance:** (1) `phase2-accepted` annotated, on `0f2d6df`, message carries
  the acceptance summary; (2) `git diff cd637d7 0f2d6df --shortstat` still
  101 files +4494/−131, server diff 0, history order intact; (3) baseline
  numbers recorded from real runs (server 99/99 final, QA 82/82, buttons 10/10,
  result sound 18/18); (4) inventory covers all 16 screens with A5 paths,
  server calls, validation, buttons, states, QA coverage.
- **Tests:** §6 table (all four suites, real runs — see inventory §2).
- **Rollback point:** `phase2-accepted` (`0f2d6df`) before the unit; the unit's
  own commit is `31fd65d`.
- **Evidence:** `docs/phase3/W0_INVENTORY.md`; this plan file
  (`~/workspace/friends-group-delivery/phase3-plan.md`, outside the repo).
- **Status:** complete. No screen was changed.

### W1 — Shared-component library + approval on a representative screen
- **Goal:** one component library, zero local variants — each component
  acceptance-tested (A3) before generalisation.
- **Scope (all in `client/scripts/ui.gd` + `client/scripts/screen.gd`, plus
  `client/scripts/action_icon.gd` extension):**
  `UI.section_label()` (right-aligned; B1 fix lands in W2, the factory is
  created here); card variants on `grad_box`/`panel_box` — standard / featured
  / selected / empty — and migration of the 27 flat `UI.box()` card calls in
  the 16 screens to the card variants **only where the card is shared** (screen
  bodies are rebuilt in W3–W7; W1 migrates the factory, not every call site —
  call-site migration is part of each screen unit, using the approved factory);
  `UI.switch()` (replaces the two local copies in `create_room.gd:139-156`,
  `settings.gd:26-51`); `UI.segmented()` (replaces `_seg` + `_target_chips`);
  `UI.stat_tile()` (replaces `profile._tile` + stats grid tiles); `UI.list_row()`
  (converges `row_card`, `friends._panel`, `profile._card`, `lobby._seat_card`);
  `UI.field()` incl. `TextEdit` focus/error states (theme already covers
  `LineEdit`; report's `TextEdit` is hand-styled); `UI.progress_bar()` theme
  (unifies stats/profile); `UI.slider()` theme (settings `HSlider` is currently
  unstyled); `UI.empty_state()` / loading / error states (mockup 18); extend
  `ActionIcon` with new filled kinds — plus, code, users, send, copy, refresh,
  flag, block, trophy, check, x, chevron — replacing the text glyphs; keep
  `NavIcon` stroke-style as-is (DECISION_LOG P3-10). Also in W1: define the
  type scale **from the accepted match screen's actual sizes** (conflict P3-08),
  not from the doc table; create `client/qa/components.tscn` +
  `components.gd` and `client/qa/match_regression.tscn` +
  `match_regression.gd` (§1) with reference captures at `phase2-accepted`.
- **Expected files:** `client/scripts/ui.gd`, `client/scripts/screen.gd`,
  `client/scripts/action_icon.gd`, `client/qa/components.gd`,
  `client/qa/components.tscn`, `client/qa/match_regression.gd`,
  `client/qa/match_regression.tscn`, `docs/phase3/W1_COMPONENTS.md`,
  `docs/phase3/evidence/match-reference/*` (reference captures),
  `docs/phase3/evidence/w1/*` (component screenshots at 3 sizes).
- **Acceptance:** (1) per-component acceptance records in `W1_COMPONENTS.md`
  covering the §2 states × 3 sizes, all green; (2) each component wired into
  exactly one representative screen first (buttons/cards/fields →
  `create_room`; list rows/stat tiles → `profile`; switch/segmented →
  `settings`/`create_room`; empty/loading/error → `history`/`leaderboard`) and
  that screen screenshot-tested at 3 sizes + functionally re-tested (A5);
  (3) grep shows 0 remaining local `_seg`/`_switch`/`_chip`/`_panel`/`_card`
  helpers **in the factories' scope** (call-site removal completes in W3–W7);
  (4) button-states re-run still 0.97/+2.0/≤100 ms; (5) **§1 match gate green**
  (0 differing pixels in deterministic areas + functional checks green) —
  this is the A1 gate for the most dangerous unit of the phase; (6) server 99,
  QA 82, buttons 10, result sound 18 all still green; (7) A6 trigger list (§5)
  unchanged.
- **Tests:** server 99/99; `qa.tscn` 82/82; `action_states.tscn` 10/10;
  `result_sound.tscn` 18/18; `button_states.tscn`; `components.tscn` (new);
  `match_regression.tscn` (new, full gate).
- **Rollback point:** commit `31fd65d` (W0) before the unit; W1 commit after it.
- **Evidence:** `docs/phase3/W1_COMPONENTS.md` + component screenshots +
  match-gate diff report.
- **Blocked by:** Q1 (design authority for the 5 unreferenced screens — affects
  `UI.empty_state()` content only, not the factory), Q13 (B1/match opt-out —
  affects the label factory's match handling; if unanswered, W1 builds the
  factory with the opt-out hook in place and W2 decides).

### W2 — RTL fix (B1, tightened by A4)
- **Goal:** fix the right-labels bug once, centrally, with pixel proof.
- **Scope:** probe scene `client/qa/label_probe.gd` (+ `.tscn`) on the real
  Godot 4.3 build with the RTL root: four full-width labels (RIGHT, LEFT,
  CENTER, RIGHT with `layout_direction=LTR` override), same Arabic text,
  screenshot + pixel-column measurement (T5 method). Confirm or replace the
  root-cause hypothesis (H1: RTL root mirrors LEFT/RIGHT). Apply the fix —
  candidate: central mapping inside `UI.lbl()` (`ui.gd:180-191`) — then run
  the §3 matrix (R1–R10) at 3 sizes, and before/after screenshots of the same
  labels on all affected screens.
- **Expected files:** `client/qa/label_probe.gd`, `client/qa/label_probe.tscn`,
  `client/scripts/ui.gd` (fix only — no other factory change in this unit),
  `docs/phase3/W2_RTL.md`, `docs/phase3/evidence/w2/*` (probe results +
  before/after pairs + matrix table).
- **Acceptance:** (1) root cause stated as **confirmed** (probe results in the
  doc, not a hypothesis); (2) matrix R1–R10 all pass at all 3 sizes
  (pixel-checked, not `align`-checked); (3) before/after pairs in evidence for
  every affected screen; (4) **§1 match gate green** — match screen
  pixel-identical in deterministic areas, OR the differences are listed and
  Hassan pre-approved the corrected rendering / the call-site opt-out (Q13);
  (5) no other behaviour changed (functional paths of affected screens
  re-tested per §4 where a label factory change could affect layout);
  (6) server 99, QA 82, buttons 10, result sound 18 green; A6 unchanged.
- **Tests:** server 99/99; `qa.tscn` 82/82; `action_states.tscn` 10/10;
  `result_sound.tscn` 18/18; `label_probe.tscn` (new); `match_regression.tscn`
  (full gate).
- **Rollback point:** W1 commit before the unit; W2 commit after it.
- **Evidence:** `docs/phase3/W2_RTL.md` + probe + matrix + before/after.
- **Blocked by:** Q13 (match opt-out vs corrected rendering). If the probe
  shows a different root cause than H1, the fix follows the probe and the W2
  acceptance is re-stated in the evidence doc — the matrix does not change.

### W3 — Entry + hub: splash, login, home
- **Goal:** rebuild the two scaffold-less screens and the nav hub on the
  approved shared components.
- **Scope:** `splash.gd` (81 lines; mockup 01) — logo, tagline, real progress
  bar (current `ColorRect` bar + `_process` segment animation: keep the logic,
  restyle to gold gradient), status/version text, retry button (currently
  absolutely positioned — B3 risk at 360×640). `login.gd` (53 lines; mockup 02)
  — logo, ivory Google button (already `UI.btn` ivory kind), browser-wait /
  failed / blocked states, terms text (links stay text — Q6). `home.gd`
  (68 lines; mockup 03) — hero becomes emerald `grad_box`, quick tiles use
  filled icons (not `"+"`/`"#"`/`"♟"`), shortcuts; B1 section label.
  **Must not change:** `Net.wake_server` / `google_login` flow,
  session-restore routing, `room:quick`, `profile:update`, `history` fetch,
  `Net.refresh_me` on resume. **Open scope items:** home online-friends strip
  + last-match card (Q2 — build from existing `friends`/`history` endpoints
  only if approved, else defer); splash real-vs-fake progress (spec §1 says
  real progress only — the current bar is a looping fake; W3 either wires real
  wake progress or records the deviation and raises it, it does not silently
  keep a fake bar as "real").
- **Expected files:** `client/scripts/screens/splash.gd`,
  `client/scripts/screens/login.gd`, `client/scripts/screens/home.gd`,
  `docs/phase3/evidence/w3/*` (per-screen 3-size screenshots + A5 re-test logs).
- **Acceptance:** per screen — (1) 3-size screenshots, 0 clip/overlap, ≥48dp
  hit areas (no exception); (2) A5 functional path re-tested green (§4 rows:
  splash boot + retry, login browser flow + failure, home quick-play + tiles +
  shortcuts + offline label + on_resume refresh); (3) §3 RTL checks for the
  screen's labels (R1, R4, R10); (4) A6 trigger list unchanged (splash/login
  have no direct `Fx` calls; home's `room:quick` failure toast sound unchanged);
  (5) server 99, QA 82, buttons 10, result sound 18 green; (6) match-gate
  screenshot half (cheap) green.
- **Tests:** server 99/99; `qa.tscn` 82/82; `action_states.tscn` 10/10;
  `result_sound.tscn` 18/18; `touch.tscn` ×3 sizes for the 3 screens.
- **Rollback point:** W2 commit before the unit; W3 commit after it.
- **Evidence:** `docs/phase3/evidence/w3/*` + per-screen A5 re-test tables.
- **Blocked by:** Q2 (home strip/last-match), Q6 (terms/privacy), Q1 if the
  home hero design needs direction.

### W4 — Room flow: create_room, join_room, lobby
- **Goal:** rebuild the densest functional flow.
- **Scope:** `create_room.gd` (190 lines; mockup 06) — name field, mode/players
  segmented, 11 fixed target chips (D-10), turn timer, bots stepper, privacy
  switch (migrate to `UI.segmented`/`UI.switch`); `join_room.gd` (102 lines;
  mockup 07) — 6-digit LTR code field (must stay LTR), paste/join, public-rooms
  list, quick-play; `lobby.gd` (183 lines; mockup 08) — code card, chips, 2×2
  seat grid, team sections, quick chat, start/leave. **Must not change:** every
  `Net.req` (`room:create/join/quick/list/start/leave/kick`, `chat:room`),
  D-05/D-06/D-10/D-13 rule texts, seat mapping 0+2 vs 1+3. **Known B3 defects
  fixed here:** lobby copy button 84u = 28dp (`lobby.gd:112`), lobby kick button
  64u = 21dp (`lobby.gd:68`), join room-row button 84u = 28dp
  (`join_room.gd:98`) — all raised to 144 units (48dp) or `hit_wrap`-wrapped.
  **Recorded deviations (A2 — raise, don't silently change):** create has no
  empty-name error (defaults to `"غرفة"`) and no disabled-during-send despite
  spec §6; join validates code length ≥4, not 6; lobby has no `room:kicked`
  handling and no add-bot/mic/free-chat controls despite spec §8; lobby renders
  nothing when `Net.lobby` is empty. W4 preserves the current behaviour on all
  four and lists them in the evidence doc; fixing any of them needs a separate
  Hassan decision (they are functional changes, not visual rebuild).
- **Expected files:** `client/scripts/screens/create_room.gd`,
  `client/scripts/screens/join_room.gd`, `client/scripts/screens/lobby.gd`,
  `docs/phase3/evidence/w4/*`.
- **Acceptance:** per screen — 3-size screenshots, 0 clip/overlap, ≥48dp
  (the three known defects fixed and re-measured); A5 paths re-tested green
  (§4 rows: create 4 combos, join code/paste/list/quick-play, lobby
  start-disabled/kick/copy/invite/chat/leave/`room:lobby` re-render); full
  create→lobby→match flow in QA for all 4 combos (draw/block × 2/4); RTL
  checks (§3) for the screens' labels; A6 unchanged (`chat:room`/`msg` sounds,
  toast sounds); server 99, QA 82, buttons 10, result sound 18 green;
  match-gate screenshot half green.
- **Tests:** server 99/99; `qa.tscn` 82/82 (incl. `play_combo` 4 combos);
  `action_states.tscn` 10/10; `result_sound.tscn` 18/18; `touch.tscn` ×3 sizes
  for the 3 screens, with host view forced (kick button) and public rooms
  present (room-row join button).
- **Rollback point:** W3 commit before the unit; W4 commit after it.
- **Evidence:** `docs/phase3/evidence/w4/*` + A5 re-test tables + the four
  sub-48dp before/after measurements.

### W5 — Results & rankings: result, history, stats, leaderboard
- **Goal:** rebuild the post-match screens.
- **Scope:** `result.gd` (144 lines; mockup 14, win only) — keep the drawn
  `Crown`, score card (**B1-sensitive**: us=LEFT / them=RIGHT pair — verify
  visually after W2 per §3 R8, do not blindly flip), rounds log,
  rematch/home/back-to-lobby; `history.gd` (43 lines; **no mockup/spec**) —
  result rows with badge, mode/layout, LTR date string inside RTL labels;
  `stats.gd` (44 lines; **no mockup/spec**) — level card, XP bar (now themed),
  6 tiles; `leaderboard.gd` (55 lines; mockup 13 + D-16) — list + me-highlight
  + me-rank footer. **Must not change:** `Fx.play_result` call in `result.gd`
  (T1 ownership — dedup key unchanged), `match:rematch`, `room:leave`,
  `leaderboard`/`history` fetches, XP formula (`xp % 250`, Q14 — visual only).
  **Mockup gaps (decided — Q3, judgment §3):** podium top-3 and friends/all +
  period tabs are in mockup 13 but not in code; **neither is built in Phase 3**
  — the leaderboard stays **list-only** (tabs would also need server params,
  which are forbidden). This corrects the earlier P3-12 proposal to build the
  podium from list data (M4). Result loss/withdrawal treatment — muted, no
  crown, same layout (Q4, approved).
- **Expected files:** `client/scripts/screens/result.gd`,
  `client/scripts/screens/history.gd`, `client/scripts/screens/stats.gd`,
  `client/scripts/screens/leaderboard.gd`, `docs/phase3/evidence/w5/*`.
- **Acceptance:** per screen — 3-size screenshots, 0 clip/overlap, ≥48dp;
  A5 paths re-tested green (§4 rows: result rematch/leave/lobby + `_check_result`
  4 combos, history rows/error/empty, stats values, leaderboard
  ordering/me-row/retry/empty); §3 R8 for the result pair + R1/R10 per screen;
  A6 unchanged (`play_result` dedup, toast sounds); server 99, QA 82,
  buttons 10, result sound 18 green; match-gate screenshot half green.
- **Tests:** server 99/99; `qa.tscn` 82/82; `action_states.tscn` 10/10;
  `result_sound.tscn` 18/18; `touch.tscn` ×3 sizes for the 4 screens.
- **Rollback point:** W4 commit before the unit; W5 commit after it.
- **Evidence:** `docs/phase3/evidence/w5/*` + A5 re-test tables.
- **Blocked by:** Q3, Q4, Q14, Q1 — **all decided 2026-12-09** (judgment §3,
  recorded in `DECISION_LOG` P3 section): Q3 list-only (no podium, no tabs),
  Q4 muted loss treatment approved, Q14 visual-only, Q1 design from the
  component library + match identity approved.

### W6 — Social: friends, dm, blocked, report
- **Goal:** rebuild social on the shared components.
- **Scope:** `friends.gd` (141 lines; mockup 12) — add-by-tag, request/online/
  offline groups, per-friend actions (accept/decline/chat/block/report/remove —
  4 buttons/row at 360dp is an overflow risk, to be solved with the approved
  `UI.list_row` + icon buttons); `dm.gd` (62 lines; **no mockup/spec**) —
  bubbles become `grad_box` (mine gold-tinted, other dark), input bar **stays
  outside the scroll container** (`dm.gd:21-23` structural fact — do not "fix"
  it into the scroll), auto-scroll, `msg` sound on receive kept (A6);
  `blocked.gd` (24 lines; **no mockup/spec**) — rows + unblock (currently
  90u = 30dp, must be fixed to 144u); `report.gd` (38 lines; **no mockup/spec**)
  — reason radio list (current `CheckBox` group under a theme that sets all
  CheckBox styleboxes empty — verify the tick actually renders), details
  `TextEdit`, submit. **Must not change:** all `friend:*`, `block/unblock`,
  `chat:dm*`, `report` calls and their payloads.
- **Expected files:** `client/scripts/screens/friends.gd`,
  `client/scripts/screens/dm.gd`, `client/scripts/screens/blocked.gd`,
  `client/scripts/screens/report.gd`, `docs/phase3/evidence/w6/*`.
- **Acceptance:** per screen — 3-size screenshots, 0 clip/overlap, ≥48dp
  (blocked unblock fixed and re-measured; friends 4-button row fits at 360dp);
  A5 paths re-tested green (§4 rows: friends add/accept/block/invite/report,
  dm send/receive, blocked unblock, report reason-required + submit + back);
  dm/report covered by new QA scenes in W9 (their first coverage — W6 records
  an actual manual re-test after W6, documented in its evidence; for report,
  per M3, a validation-only manual test is recorded as validation PASS +
  real submission not proven, never as a passed submission); §3 RTL checks; A6 unchanged
  (`msg` on dm receive, toast sounds; report has no direct `Fx` call);
  server 99, QA 82, buttons 10, result sound 18 green; match-gate screenshot
  half green.
- **Tests:** server 99/99; `qa.tscn` 82/82; `action_states.tscn` 10/10;
  `result_sound.tscn` 18/18; `touch.tscn` ×3 sizes for the 4 screens, with a
  blocked user present (unblock button) and a friend present (dm/report paths).
- **Rollback point:** W5 commit before the unit; W6 commit after it.
- **Evidence:** `docs/phase3/evidence/w6/*` + A5 re-test tables + the unblock
  before/after measurement.
- **Blocked by:** Q1 (dm/blocked/report have no reference).

### W7 — Profile + settings
- **Goal:** rebuild the profile and settings screens.
- **Scope:** `profile.gd` (122 lines; mockup 11) — hero, XP card, 4 stat tiles,
  last-3-matches, name edit, logout; `settings.gd` (96 lines; mockup 16) —
  sound/haptic toggles via `UI.switch` (**A6: `Fx` hooks unchanged**), volume
  slider (now themed), account links, server/version footer; shared states
  (mockup 18) via `UI.empty_state()` used by history/friends/join/lobby empty
  branches. **Explicitly NOT built:** delete-account (spec §16 says it needs a
  decision, Q7), voice UI anywhere (Q9), terms/privacy pages (Q6). **Out of
  scope (not in the 16):** voice screen (mockup 15) and connection-lost
  (mockup 17) — the `conn_banner` in `main.gd` already covers disconnect UI.
- **Expected files:** `client/scripts/screens/profile.gd`,
  `client/scripts/screens/settings.gd`, `docs/phase3/evidence/w7/*`.
- **Acceptance:** per screen — 3-size screenshots, 0 clip/overlap, ≥48dp;
  A5 paths re-tested green (§4 rows: profile copy-ID/save-name/blocked/logout
  + history preview, settings toggles persist via `Fx.save()` /
  `user://settings.cfg` + slider + links); §3 RTL checks; A6 unchanged
  (settings `click`/`place`/`buzz(60)` feedbacks, toast sounds); server 99,
  QA 82, buttons 10, result sound 18 green; match-gate screenshot half green.
- **Tests:** server 99/99; `qa.tscn` 82/82; `action_states.tscn` 10/10;
  `result_sound.tscn` 18/18; `touch.tscn` ×3 sizes for the 2 screens.
- **Rollback point:** W6 commit before the unit; W7 commit after it.
- **Evidence:** `docs/phase3/evidence/w7/*` + A5 re-test tables + settings
  persistence check (toggle → restart → still set).
- **Blocked by:** Q7 (delete account — confirm NOT built), Q9 (voice), Q6
  (terms/privacy).

### W8 — Theme unification + consistency + regression review
- **Goal:** unify the theme across all 16 rebuilt screens and prove nothing
  regressed.
- **Scope:** audit every rebuilt screen against the W1 component library and
  the match-screen reference: no remaining flat `UI.box()` card calls in the
  16 screens, no remaining local helpers, no remaining hardcoded colours
  (grep audit, counts recorded); no remaining text glyphs as icons; type scale
  consistent with the W1 scale (from match-screen sizes); re-run the §3 RTL
  matrix in full (R1–R10) at 3 sizes; re-run the **full §1 match gate**;
  re-run the A5 table (§4) end-to-end for all 16 screens (the "after" column
  of the functional regression); fix any inconsistency found — each fix is a
  small, single-screen change inside the W8 commit, logged in `DECISION_LOG`
  if it overrides an old reference.
- **Expected files:** any of the 16 screen files (small consistency fixes
  only — no redesigns), `client/scripts/ui.gd` (only if the audit finds a
  factory gap; any factory change re-runs the full §1 gate),
  `docs/phase3/W8_CONSISTENCY.md`, `docs/phase3/evidence/w8/*`.
- **Acceptance:** (1) grep audit: 0 flat `UI.box()` card calls in the 16
  screens, 0 local `_seg`/`_switch`/`_chip`/`_panel`/`_card` helpers, 0 text
  glyphs as icons, 0 hardcoded `Color(r,g,b,…)` literals in the 16 screens
  (token constants only); (2) §3 matrix fully green at 3 sizes; (3) **full §1
  match gate green**; (4) A5 table fully green for all 16 screens;
  (5) A6 trigger list unchanged; (6) server 99, QA 82, buttons 10, result
  sound 18 green.
- **Tests:** server 99/99; `qa.tscn` 82/82; `action_states.tscn` 10/10;
  `result_sound.tscn` 18/18; `button_states.tscn`; `label_probe.tscn`;
  `match_regression.tscn` (full gate); `touch.tscn` ×3 sizes (all 16 screens).
- **Rollback point:** W7 commit before the unit; W8 commit after it.
- **Evidence:** `docs/phase3/W8_CONSISTENCY.md` + grep audit counts + matrix +
  gate report.

### W9 — Size/functional tests + evidence + final delivery
- **Goal:** prove B3/B5 for all 16 screens and deliver.
- **Scope:** expand `qa/qa.gd` (new: dm open/send/receive, report navigation +
  empty-reason validation — validation-only, **no real report submission**
  against the dev server unless Hassan approves a test submission; per M3 the
  evidence records this as validation coverage only, with real submission
  **not proven** unless an approved real submission is actually run); extend
  `qa/touch.gd` runs to every rebuilt screen at all 3 sizes with states forced
  (host view for the kick button, a blocked user present, public rooms present
  — the states the T5 run did not reach); 48 after-screenshots (16 screens ×
  3 sizes) + B1 before/after pairs; full re-runs (server 99/99, QA expanded
  count, buttons 10/10, result-sound 18/18, button-states, label probe, match
  gate); `docs/phase3/PHASE3_EVIDENCE.md` in the `T1_T8_EVIDENCE.md` style;
  DECISION_LOG entries finalised; return archive (full `.git`, same exclusions
  as Phase 2: no `node_modules`, `.godot`, `dist`, `android/build`, `*.apk`) +
  gofile + SHA-256; explicit not-tested list (§8).
- **Expected files:** `client/qa/qa.gd` (expanded checks), `client/qa/touch.gd`
  (extended runs), `docs/phase3/PHASE3_EVIDENCE.md`,
  `docs/phase3/evidence/w9/*` (48 after-screenshots), `docs/v2/DECISION_LOG.md`
  (P3 section finalised), delivery archive under
  `~/workspace/friends-group-delivery/fg-phase3-*.tar.gz`.
- **Acceptance:** (1) QA count increased and every new check green, exact final
  count reported (not estimated); (2) 0 overlaps/clips on all 16×3;
  (3) 0 sub-48dp touch targets outside documented exceptions (none apply here);
  (4) match screen screenshots pixel-identical to `phase2-accepted` (§1 gate);
  (5) server diff empty; (6) PHASE3_EVIDENCE complete in the T1_T8 style,
  with per-unit tables, measurements, and the not-tested list.
  **(7) Limits stated (M5):** PHASE3_EVIDENCE states explicitly that
  xvfb/llvmpipe success does not prove FPS on a mid-range Android device,
  memory consumption, or Android compatibility. **(8) Not release acceptance
  (M7):** the W9 report and archive complete Phase 3 only; they are not
  acceptance of the final release (see §12).
- **Tests:** server 99/99; `qa.tscn` (expanded count, all green);
  `action_states.tscn` 10/10; `result_sound.tscn` 18/18; `button_states.tscn`;
  `label_probe.tscn`; `match_regression.tscn` (full gate); `touch.tscn` ×3
  sizes (all 16 screens, states forced).
- **Rollback point:** W8 commit before the unit; W9 commit after it; delivery
  tag (e.g. `phase3-delivered`) on the W9 commit, annotated, after the judge's
  acceptance of the delivery (not before).
- **Evidence:** `docs/phase3/PHASE3_EVIDENCE.md` + archive + SHA-256 + gofile link.

## 8. DECISION_LOG plan (append a "Phase 3 visual decisions (P3-01…)" section)

Location: `docs/v2/DECISION_LOG.md` (Q12 asks to confirm this location vs a
separate `docs/phase3/` file; default is the `docs/v2/` file, since the brief
names it). The file currently holds only rules D-01…D-16. Each entry is added
the day the decision is made, with the old reference, the match-screen
behaviour, and the commit. Rule for new conflicts found during implementation:
match screen wins; log it the same day — never silently follow the old doc,
never silently change the match screen.

| # | Conflict | Proposed resolution (match screen wins) |
|---|---|---|
| P3-01 | `COMPONENT_LIBRARY.md` §1 press scale .96 vs accepted match .97 + 2px / 90 ms (T3) | Match wins; library amended to .97/2px/90 ms |
| P3-02 | `COMPONENT_LIBRARY.md` §9 action row lists a mic button; spec §8/§10 lobby mic | Superseded by T2 (mic removed); no mic UI anywhere in Phase 3 (A2, Q9) |
| P3-03 | Spec §13 leaderboard "undefined" vs `DECISION_LOG` D-16 real server ordering | D-16 wins; mockup tabs/period not built (need server params = forbidden change) |
| P3-04 | Spec §6 create-room "voice key (temporary)" | Not built; voice stays documented future work (`docs/phase2/FUTURE_VOICE_CHAT.md`) |
| P3-05 | Spec §14 result loss/withdrawal variants not drawn (only win, mockup 14) | Design from the win variant, muted tone per spec text; judge's call (Q4) |
| P3-06 | `VISUAL_IDENTITY.md` §1: no transparent/horizontal logo for small headers | Use gold Plex-Bold wordmark text; do not invent a logo variant (Q5) |
| P3-07 | `UI_UX_DESIGN_SYSTEM.md` §9 allows 40–44dp visual + 48dp hit area vs brief B3 "≥48dp" | Measure the **actual interactive hit area** (M6: `touch.gd` measures the control's hit rect; `hit_wrap` counts); visual-only 40dp buttons must be `hit_wrap`-wrapped, and the expansion is overlap-checked against neighbours |
| P3-08 | `UI_UX_DESIGN_SYSTEM.md` §3 type scale (dp) vs match screen's implemented sizes | Match wins. Doc floor is 13dp, but accepted match secondary text is 26 units ≈ 8.7dp. W1 defines the scale from measured match usage; doc table amended, not the match screen |
| P3-09 | `ANIMATION_GUIDELINES.md` §3 page slide 220 ms vs match reality: `main.gd:go()` fade 0.18 s only | Match wins: keep fade-only; do not add slide transitions in Phase 3 (Q10) |
| P3-10 | `VISUAL_IDENTITY.md` §5 "41 functional icons in mockups" vs code: `ActionIcon` 5 kinds + `NavIcon` 5 kinds + text glyphs | Extend the filled `ActionIcon` family; glyphs replaced; `NavIcon` stroke style kept (baseline, renders acceptably — unifying it is scope creep) |
| P3-11 | Mockup 03 home online-friends strip + last-match card missing from `home.gd` | Open question Q2 — build from existing `friends`/`history` endpoints, or defer |
| P3-12 | Mockup 13 podium top-3 missing from `leaderboard.gd` | **CORRECTED by the judge (Q3, M4): the podium is NOT built, and no friends/all or period tabs are built — the leaderboard is list-only**, with the ordering approved in D-16. This supersedes the original proposal in this row (build the podium from list data), which is withdrawn |
| P3-13 | Spec §2 terms/privacy pages don't exist; settings links to `/privacy` URL | Links/text stay as-is; no new pages in Phase 3 (Q6) |
| P3-14 | Spec §16 delete-account "needs a decision" | Not built in Phase 3 (Q7) |
| P3-15 | **A1 (new):** any shared-component or theme change vs the accepted match screen | Match screen wins; components are isolated or compatibility-pathed; §1 gate decides; any necessary match change is raised to Hassan first |
| P3-16 | **A2 (new):** visual rebuild vs a function that cannot be preserved | Function wins: the function is preserved as-is, or the conflict is raised before execution — never silently deleted or replaced with mock data / dead buttons |
| P3-17 | **A3 (new):** component generalisation vs per-component acceptance | No generalisation before the §2 acceptance record exists for that component |
| P3-18 | **A6 (new):** rebuild convenience vs a sound/vibration trigger position or count | Trigger freeze wins (§5); change only to fix a proven bug, documented and Hassan-approved |

## 9. Questions Q1–Q14 — ALL DECIDED by the judge (judgment §3, 2026-12-09)

The judge answered every question; the decisions are recorded in
`docs/v2/DECISION_LOG.md` (P3 section). The "Default if unanswered" column is
kept for the record only — where a decision differs from the default (notably
Q3/P3-12), the decision governs. Summary of the decisions: Q1 design from the
component library + match identity, no new direction, no new mockups; Q2 home
strip/last-match deferred; Q3 list-only leaderboard; Q4 muted loss treatment;
Q5 gold Plex-Bold wordmark; Q6 terms/privacy links unchanged, no new pages;
Q7 delete-account not built; Q8 mode/count stay inside `create_room.gd`;
Q9 no voice UI anywhere; Q10 fade-only transitions; Q11 emulator/APK/device
out of Phase 3 scope (with the M5 limits); Q12 P3 section appended to
`docs/v2/DECISION_LOG.md`, no parallel log; Q13 match.gd opt-out if the RTL
fix changes match pixels (unless Hassan pre-approves); Q14 `xp % 250`
unchanged, visual-only.

| # | Question | Blocks | Default if unanswered |
|---|---|---|---|
| Q1 | Five screens have no mockup and no spec section — history, stats, dm, blocked, report. Is "design from the component library + match identity, no new direction" approved, or does Hassan want direction/mockups for any of them first? | W1 (`UI.empty_state` content), W5 (history/stats), W6 (dm/blocked/report) | Do not start W5/W6 until answered; W1 proceeds with factories only |
| Q2 | Home: build the mockup-03 online-friends strip and last-match card (data exists via `friends`/`history`), or defer as out of scope? | W3 | Defer (out of scope); home rebuilt without them, gap recorded |
| Q3 | Leaderboard: build the podium from the same list data? Confirm tabs/period stay unbuilt (they need server params). | W5 | **DECIDED (judge, 2026-12-09): list-only — no podium, no friends/all tabs, no period tabs.** The default is now the binding decision, and P3-12 is corrected accordingly (M4) |
| Q4 | Result: is the muted loss/withdrawal treatment (same layout, no crown, calm tone) acceptable? | W5 | Build the muted treatment; loss crown removed per spec §14 |
| Q5 | Logo: gold Plex-Bold wordmark for small headers acceptable, given no transparent/horizontal logo asset exists? | W1, W3 | Yes — wordmark text, no invented logo variant |
| Q6 | Terms/privacy: confirm links/text stay as-is and no pages are written in Phase 3. | W3, W7 | Yes — stay as-is |
| Q7 | Delete account: confirm NOT built. | W7 | NOT built |
| Q8 | Mode/count (§4/§5): confirm they stay embedded in `create_room.gd` with no separate screens. | W4 | Yes — stay embedded |
| Q9 | Voice: confirm no voice UI anywhere, including the spec's lobby/create-room references. | W1, W4, W7 | No voice UI anywhere |
| Q10 | Transitions: confirm fade-only (match behaviour) rather than the 220 ms slide in `ANIMATION_GUIDELINES.md` §3. | W1 | Fade-only |
| Q11 | Emulator/APK: confirm still out of scope; Phase 3 evidence stays xvfb + llvmpipe. | W9 (evidence) | **DECIDED (judge, 2026-12-09): out of scope for Phase 3 evidence.** This is a scope exception, not proof of final-release compatibility or performance: xvfb/llvmpipe success does **not** prove FPS on a mid-range Android device, memory use, or Android compatibility (M5) |
| Q12 | DECISION_LOG location: append the P3 section to `docs/v2/DECISION_LOG.md`, or a separate `docs/phase3/` file? | W1 (first P3 entry) | Append to `docs/v2/DECISION_LOG.md` |
| Q13 | B1 scope: if the central `UI.lbl()` fix changes match-screen pixels, is the match screen exempted via call-site opt-out, or is the corrected rendering accepted? (Match is closed except by documented reason — needs Hassan's pre-approval.) | W1 (factory hook), W2 (fix) | Opt-out: match call sites keep legacy behaviour; corrected rendering applies everywhere else |
| Q14 | Stats XP: `xp % 250` is hardcoded in `stats.gd`/`profile.gd` and the XP formula is documented as temporary — confirm visual-only, no formula change. | W5, W7 | Visual-only, no formula change |

## 10. Explicit not-tested list (carried through Phase 3)

- No Android emulator run, no APK (no KVM; Gradle TLS hang to Maven Central —
  unchanged from the W9 addendum). No real device.
- **(M5)** Success under xvfb + llvmpipe proves nothing about Android: it does
  not prove FPS on a mid-range Android device, does not prove memory
  consumption, and does not prove Android compatibility. The Phase 3 report
  must state this explicitly (Q11 is a scope exception, not evidence).
- ≥55 FPS target NOT proven; per-animation FPS on xvfb + llvmpipe ~8.5–10.9.
- P3/P5 (performance/memory on the reference device) stay open for Phase 6.
- Audio mood (win/lose) judged by Hassan by ear only — Muse cannot listen.
- T4 win clip note (Phase 2): the real-match WIN overlay was not captured
  (4/4 real matches lost; win clip staged via the real overlay/sound path) —
  unchanged, not re-proven in Phase 3.
- The `match.test.ts:56` server flake (W0: failed twice in full runs, passed
  alone 34/34 and in later full runs) is recorded, not hidden; it is a test
  timing/order flake, not a code change.
- Splash retry path, login browser flow, dm/report functional paths, and the
  other "uncovered" cells in §4 are uncovered **at W0**; W9 is the unit that
  closes dm/report coverage (W6 records manual re-tests in the meantime).
- Real Google OAuth is **not proven** unless the real flow is actually run;
  `test-login` success is not a substitute (M3). Real report submission is
  **not proven** by validation-only tests (M3).
- Keyboard behaviour on dm (mobile virtual keyboard) is unverified.

## 11. What the judge was asked to approve — ANSWERED (conditional approval, 2026-12-09)

All eight items below were approved by the judge, subject to the 7 mandatory
amendments (M1–M7, amendment log at the top of this file) and Instinct's
independent W0 verification before W1. The original request text is kept
below for the record.

1. The W0–W9 unit order and scope above (or a better order, with the reason).
2. The A1 match gate (§1) — including the 0-differing-pixels rule for
   deterministic areas and the stop-and-raise rule on failure.
3. The A3 component-acceptance procedure (§2) and the representative screens.
4. The A4 RTL matrix (§3) as the definition of "B1 fixed".
5. The A5 table (§4) as the functional baseline each screen is re-tested against.
6. The A6 freeze list (§5) and its exception rule.
7. Answers to Q1–Q14 (§9), or explicit defaults where the table says so.
8. That W1 may start after this approval (W0 is already done; nothing else
   has changed).

## 12. Delivery checklist (W9, for the record)

- **Not final-release acceptance (M7):** the Phase 3 report, its archive, and
  the judge's acceptance of the Phase 3 delivery do NOT constitute acceptance
  of the final release. The final release gate remains separate and still
  requires: Android emulator/APK and real-device tests, performance and
  memory verification, a two-device match, and Hassan's final approval.
- Commits: one per unit W0–W9 on branch `friends-group` above `phase2-accepted`,
  checkpoint before each change; sub-phase tags per unit; annotated delivery
  tag only after the judge accepts the delivery.
- Archive: `tar.gz` with full `.git`, exclusions as Phase 2 (no `node_modules`,
  `.godot`, `dist`, `android/build`, `*.apk`), via gofile with announced SHA-256.
- Evidence: `docs/phase3/PHASE3_EVIDENCE.md` (T1_T8 style) + 48 after-screenshots
  + B1 before/after pairs + per-unit test tables + DECISION_LOG P3 section +
  explicit not-tested list (§10).
- No GitHub/Render push; server diff empty; no new features; no voice UI.
