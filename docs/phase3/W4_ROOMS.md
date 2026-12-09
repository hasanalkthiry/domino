# W4 — Create Room / Join Room / Lobby rebuilt on shared components

Date: 2026-12-09. Branch: `w0-recreate`. Base: W3 commit `8fea11e` (accepted
without conditions). Server diff vs `0f2d6df`: **zero**. Production code
changed: `client/scripts/screens/create_room.gd`,
`client/scripts/screens/join_room.gd`, `client/scripts/screens/lobby.gd`
only. No factory (`ui.gd`/`screen.gd`/`action_icon.gd`), `match.gd`,
`win_overlay.gd`, `fx.gd`, `net.gd`, `main.gd` or W3 screen was touched.

## 0. Step-0 record (judge's order)

`docs/v2/DECISION_LOG.md` gained a dated (2026-12-09) section
«سجل قبول W3»: **W3 — ACCEPTED (commit `8fea11e`)**, with the recorded
non-blocking reservations kept within their proof bounds and explicitly
barred from conversion into success claims in the phase report: real
Google OAuth + post-browser poll failure/expiry states;
Android/performance/FPS/memory + match-button timing; audible sound
quality + two-device match + hover on real hardware; root toast
position + splash progress granularity between milestones; friends
strip + last-match card (Q2). The record rides inside the W4 commit.

## 1. What changed per screen — and what was preserved

### create_room.gd
- Name field now via `UI.field()` (the W1 factory; identical to
  `UI.edit()` by construction).
- `_row_card()` (bots + privacy rows) now builds on
  `UI.card_panel("standard")` instead of a local `PanelContainer` +
  `UI.box` override — same colours/border; corner radius unified
  28 → 30 as with every other `standard` card (documented unification).
- Everything else was already on the W1 factories from the W1
  representative wiring (`UI.segmented` for mode/players/turn timer,
  `UI.chip_flow` for the 11 D-10 targets, `UI.switch` in `hit_wrap` for
  privacy, `UI.section_label` headings) and is unchanged.
- **Preserved exactly:** the `room:create` payload and call in
  `_create()` (name/system/maxPlayers/isPrivate/turnSeconds/
  targetScore/bots), `_refresh()` clamping and all note texts
  (D-05/D-06/D-13 wording verbatim, incl. the 4-player no-draw note and
  the Block note), TARGETS values (D-10), Q8 (mode/count embedded in
  this screen; no separate screens).

### join_room.gd
- Code card now `UI.card_panel("standard")` (style values identical to
  the previous local override, radius 30 = 30).
- Code field now via `UI.field("ABC123", 6)`; **all** field settings
  preserved verbatim: centre alignment, font size 72, min height 130,
  the `text_changed` uppercase transform with caret preservation. The
  field's direction behaviour is untouched (see §4 LTR proof).
- Public-room rows rebuilt on `UI.list_row([...])`; the previous 16u
  content margins are preserved by setting them on the row's own
  stylebox, and the factory's row separation is 18 (was 14 — documented
  factory unification). Row contents, order and texts identical.
- **Preserved exactly:** `_join()` (≥4 validation + error toast +
  `app.join_by_code`), `_quick()` (`room:quick` payload
  `{system, maxPlayers: 2}`), `_load()` (`room:list`, error label, empty
  label, row join via `app.join_by_code(code)`), paste button behaviour.

### lobby.gd
- Code card: `UI.card()` → `UI.card_panel("standard")`.
- Seat cards: local `PanelContainer` + `UI.box` → `UI.card_panel(
  "standard")` (background unified 0.14 → 0.12 with all `standard`
  cards; border/margins/min-height 250 unchanged).
- `_chip()` stays local by documented factory gap: `UI.chip()` has a
  single style and no green (connected) variant; extending factories is
  out of W4 scope. `_section()` stays (composed of `UI.lbl` factories;
  its 36pt gold title + LEFT sub-label pairing is not `section_label`'s
  30pt muted pattern).
- **Preserved exactly:** every `Net.req` (`room:kick`, `room:start`,
  `room:leave`, `chat:room` quick-chat) with identical payloads and
  order; seat mapping (4p: sections «فريقنا» seats [0,2], «الفريق
  المقابل» seats [1,3]; 2p: [0,1]); copy/invite/copy-link callbacks and
  texts; start-button disabled rule (`players.size() >= 2`) and its two
  texts; `on_evt` handling (`room:lobby` re-render, `chat:message`
  append + `Fx.play("msg")` + 5-message cap); empty-lobby early return.

## 2. B3 hit-area defects — fixed and re-measured (M6)

Measured with the staged touch probe (`qa/w4_probe.tscn` mode=touch:
host view with a real second client in the room so the kick button is
visible; a real public room so the row-join button is visible), at
360×640 before the fix and at all three sizes after. dp = dp360
(units × 360 / 1080). Full rows: `evidence/w4/rtl_measurements.csv`
(phase-marked before/after); before screenshots in `evidence/w4/
baseline/`.

| Button | Before (min size in code) | Before (rendered, 360×640) | Fix | After (rendered) |
|---|---|---|---|---|
| lobby copy «نسخ» (`lobby.gd`) | 190×84u | 190×162u = 54.0dp — already ≥48 in situ because the code row's height stretches it; the 84u minimum was the latent defect | `custom_minimum_size = (190, 144)` | 190×162u (360), 190×158u (412), 190×155u (1080) — ≥48dp at all sizes, guaranteed by the raised minimum |
| lobby kick «طرد» (`lobby.gd`) | (0, 64u) | 98u = 32.7dp (probe lobby run, pre-fix) | `custom_minimum_size = (0, 144)` | 144u = 48.0dp at all three sizes |
| join room-row «انضم» (`join_room.gd`) | 190×84u | 190×108u = 36.0dp | `custom_minimum_size = (190, 144)` | 190×144u = 48.0dp at all three sizes |

Callbacks, texts, icons/labels and widths are unchanged for all three;
only minimum heights moved. Neighbour-overlap check (M6): the staged
touch measurement reports **0 overlaps** on all three screens at all
three sizes after the fix (the taller rows/cards only extend their own
vertical list/grid flow).

## 3. Preserved deviations (A2 — preserved by decision, NOT fixed)

Verbatim from the plan §7-W4; fixing any of them is a functional change
requiring a separate Hassan decision:

1. **create** has no empty-name error (defaults to `"غرفة"`) and no
   disabled-during-send despite spec §6. — Verified live in W4:
   empty name created a room named «غرفة» (probe step
   `empty-name-default` PASS).
2. **join** validates code length **≥4, not 6**. — Verified live:
   a 3-char code produced the error toast and stayed on the join
   screen (probe step `short-code-stays` PASS); the ≥4 rule itself is
   the code's current behaviour and was not changed.
3. **lobby** has no `room:kicked` handling and no add-bot/mic/free-chat
   controls despite spec §8. — Verified live: after being kicked, the
   guest client remained on its (stale) lobby view showing 2 players;
   no client-side kicked handling exists or was added (probe note
   `kick-guest-view`).
4. **lobby** renders nothing when `Net.lobby` is empty. — `_render()`'s
   early return preserved untouched.

## 4. A5 functional re-tests (`client/qa/w4_probe.tscn` + `qa/w4_guest.tscn`)

Environment for all steps: Godot 4.3.stable.official.77dcf97d8,
xvfb/llvmpipe, dev server `server/test/devserver.ts` on :8787
(in-memory DB), host user via `/auth/test-login`, and a **real second
client** (separate Godot process, own test-login, own WS session)
driven through files in `/tmp/w4` — not a mock. Note: this dev server's
test-login mints a fresh user per login, so identities were read live
from the guest process (`guest_meta.json`), never hard-coded.
Per-step tables (step / expected / actual / result) are the probe logs
themselves in `evidence/w4/logs/probe-*.log`; summary:

### create (mode=create, log `probe-create-final4.log`) — 24 checks, 0 fails
- All 11 D-10 chips present; chip selection verified for 50/250/500/20
  (`target` follows the pressed chip).
- Bots stepper clamps: 2p → max 1 after 3× «+»; 4p → max 3 after 5×
  «+»; «−» decrements.
- All 4 combos driven through the **real UI** (segmented/chip/timer
  buttons clicked with real input events; create button clicked after
  scrolling it into view): draw/2, block/2, draw/4, block/4 each reached
  the lobby with the server echoing exactly the selected opts
  (system/maxPlayers/targetScore 20/turnSeconds 0/isPrivate true).
- Empty name → lobby name «غرفة» (preserved deviation #1).
- Privacy switch toggled off/on through the real `hit_wrap` path;
  `private_room` follows.
- qa.gd `play_combo` additionally covers the same 4 combos into full
  matches (see §6).

### join (mode=join, log `probe-join.log`) — all checks PASS, exit 0
- Guest created a real public room; host's join screen listed it
  (`room:list`) and the row «انضم» button joined it → lobby with
  matching code.
- Paste: clipboard set to lowercase code + extra characters → «لصق»
  filled exactly the 6-char uppercase code (truncate + uppercase).
- Typing transform: `text_changed` uppercases (`ab` → `AB`).
- 3-char code → error toast, stays on join (preserved deviation #2).
- Code typed manually → join → lobby (same code).
- Quick-play Classic → lobby (draw); quick-play Block → lobby (block).

### lobby (mode=lobby, log `probe-lobby-final2.log`) — all checks PASS, exit 0
- Start disabled with 1 player: button found, `disabled == true`, text
  «يلزم لاعبان على الأقل»; a **real input click** on it changed
  nothing (still lobby, no match state).
- Copy button → clipboard read-back equals the room code.
- Guest joined by code → host lobby re-rendered via `room:lobby`
  (players 1 → 2), guest's seat card rendered with its name, start
  button became «بدء المباراة» and enabled.
- Quick chat «أحسنت!»: delivered to the peer (guest chat log 0 → 1,
  guest `msg` count 0 → 1) **and** echoed to the sender (host chat log
  1 entry, host `Fx.play_counts["msg"]` 1 → 2).
- Kick: host pressed «طرد» (now 144u/48.0dp) → server truth verified on
  the host (guest gone from `Net.lobby.players`); guest-side behaviour
  recorded as-is (stays on stale lobby — preserved deviation #3).
- Leave → `room:leave` → home, `Net.lobby` empty.
- Invite: friend:add by player tag → guest accepted (real second
  session) → new room → «دعوة صديق» opened friends in invite mode with
  the room code → «دعوة» sent `room:invite` → the guest's client showed
  the real invite confirm dialog («qa يدعوك إلى غرفة «w4-invite».
  تنضم؟»). Depth: delivery proven at the dialog; the guest did not
  accept it (acceptance would leave the staged room flow; the dialog
  itself is main.gd's unchanged code path).
- 4-player seats: server assigned seats [0,1,2,3]; sections «فريقنا» /
  «الفريق المقابل» present; two 2-card grids; host's card sits in the
  first grid (seats 0+2 side) — mapping 0+2 vs 1+3 as coded and
  rendered (screenshot `lobby_4p_teams.png`).

## 5. Layout / touch / RTL

- Staged touch probe (mode=touch) at 360×640, 412×915, 1080×1920:
  **11/11 checks PASS at every size** — create/join/lobby each report
  0 sub-48dp controls and 0 overlaps, with the guest-staged host lobby
  (kick visible) and populated public list (row button visible).
  Screenshots: `evidence/w4/shots_<size>/touch_*.png`.
- Standard `qa/touch.tscn` ×3 (whole app): overlaps 0 at all sizes;
  sub-48dp rows are only the pre-existing accepted ones — 7 match hand
  TileViews (45.3dp, judge-noted, match untouched) and the blocked
  unblock button (33.7dp @360 / 38.1dp @412, registered for W6).
  **Zero sub-48dp rows on create/join/lobby at any size.**
- RTL (mode=rtl; `evidence/w4/rtl_measurements.csv`, 36 label rows +
  defect rows): **15/15 checks PASS at every size.** Create: section
  labels «اسم الغرفة»/«النمط»/«هدف النقاط» and the privacy title pass
  R1 (gap_right ≤ 8u); the bots label inside its row card passes the
  R7-style right-anchor check. Join: «أدخل كود الغرفة» and «الغرف
  العامة» pass R1. Lobby: «كود الغرفة», «فريقنا», «دردشة سريعة» pass
  R1; the seat-name label passes the R9 centre criterion (gaps
  181/181 at 1080×1920).
- **Join code field LTR proof:** behavioural + properties + screenshot
  (`rtl_join_code_<size>.png`): typing lowercase emits the uppercase
  transform preserving order (`ab` → `AB`; the full guest code re-typed
  in lowercase is stored exactly as the uppercase code), caret column
  advances to 6 at the end of the 6-char code, and the field's resolved
  direction properties were recorded in the probe log
  (`rtl-codefield-LTR` PASS at all sizes). The field is a `LineEdit`;
  per the W2 R5 precedent the `UI.lbl()` fix does not apply to it and
  none was applied — its code text renders LTR as before.
- Spot re-run of the full W2 matrix (`qa/label_probe.tscn`, 1080×1920):
  **21 cases, 0 fails** — R1–R9 unchanged after W4 (logs +
  `rtl_*_1080x1920.png` + its CSV in `evidence/w4/`).

## 6. Gates and full battery (actual runs; logs in `evidence/w4/logs/`)

| Suite | Result |
|---|---|
| Godot import | exit 0, no parse errors |
| Server `npm test` | **run 1: 99/99** (flake did not occur; no further runs needed; no test edited) |
| `qa/qa.tscn` (incl. play_combo ×4 → full matches) | **checks=82 fails=0**, exit 0 |
| `qa/action_states.tscn` | **10/10** |
| `qa/result_sound.tscn` | **18/18** |
| `qa/button_states.tscn` | scale 0.970 / offset +2.0 exact on primary/secondary/exit/chat; disabled_fires=0 everywhere. Raw reached_ms this run: primary 195 / secondary 208 (raw frame sampling on a machine concurrently running the guest client + dev server); exit 1110 / chat 1192 = the decision log's **NOT PROVEN** class — not chased, no Tween or match code touched |
| `qa/components.tscn` | **56/56 at all 3 sizes.** Attempts 1–2 at 412/1080 failed only the interpolated press-timing check at 102–117ms while the guest client process was running concurrently; with the guest stopped, attempt 3 passed clean at both sizes (360 passed on attempt 1). All attempts logged; no check modified |
| `qa/label_probe.tscn` @1080 | **21 cases, 0 fails** |
| A1 gate `qa/match_regression.tscn` | **mid_match diff 0 px, end_overlay diff 0 px**, win_count=1 result_plays=1, exit 0 |
| A6 freeze | **25 code sites, distribution identical to W3's table row for row** (`evidence/w4/a6-freeze.txt`); create_room 1, lobby 1, join_room 0 — unchanged |
| w4_probe create/join/lobby/touch/rtl | create 24 PASS/0 fail · join all PASS (exit 0) · lobby all PASS (exit 0) · touch 11/11 ×3 sizes · rtl 15/15 ×3 sizes |

## 7. Explicit NOT-tested list

- A real two-device match (the second client here is a second process
  on the same VM against the dev server; no physical devices).
- `room:kicked` client handling — absent by preserved deviation #3;
  the kicked client's stale-lobby behaviour was observed and recorded,
  not "fixed" or re-tested as a feature.
- The guest accepting the room invite dialog (delivery to the dialog
  proven; acceptance click not exercised — it exits the staged flow and
  exercises main.gd's unchanged `join_by_code` path, already covered by
  the join-by-code steps).
- Host start → match from the **2-player human** lobby (start-enabled
  state and the disabled state were proven in the lobby probe; the
  start→match transition itself is covered by qa.gd play_combo with
  bot-filled rooms for all 4 combos).
- Android / real device / FPS / memory (Q11 scope), on-device RTL.
- Real Google OAuth (test-login only).
- Audible sound quality (dummy audio driver; counts/logic only).
- Hover on real touch hardware (N/A).
- Match-button press timing remains **NOT PROVEN** per the decision
  log (raw llvmpipe numbers recorded in §6, not converted into a PASS).

## 8. Files in this unit

Production: `client/scripts/screens/create_room.gd`,
`client/scripts/screens/join_room.gd`, `client/scripts/screens/lobby.gd`.
QA: `client/qa/w4_probe.gd/.tscn`, `client/qa/w4_guest.gd/.tscn`.
Docs: this file, `docs/v2/DECISION_LOG.md` (Step-0 W3 record).
Evidence: `docs/phase3/evidence/w4/` (screenshots per size, baseline
before-fix measurements/shots, `rtl_measurements.csv`, `a6-freeze.txt`,
label-probe spot-run artifacts, all run logs under `logs/`).
