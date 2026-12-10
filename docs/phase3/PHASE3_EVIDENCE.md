# Phase 3 — Final Evidence Report (W9, 2026-12-10)

Final unit of Phase 3 (rebuild of the 16 screens on the unified identity),
on top of the accepted W8 commit `9870bb4`. Style follows
`docs/phase2/T1_T8_EVIDENCE.md`: per-unit tables, measurements, and an
explicit not-tested list — extended, per the judge's W9 mandate, with a
three-way provenance classification for every headline result (§5).

**W9 changed no production code.** `git diff 9870bb4..HEAD --
client/scripts` is **zero lines**; the server diff vs `0f2d6df` is **zero**
(as in every unit). W9's changes are: `client/qa/qa.gd` (DM/Report
expansion), `client/qa/touch.gd` (all-screens forced states),
`client/qa/w9_guest.gd/.tscn` + `client/qa/w9_shots.gd/.tscn` (new QA
staging scenes), this report, `docs/phase3/evidence/w9/*`, and the
DECISION_LOG records (W8 acceptance-with-limitations, the lam
reclassification as ruled, W9 authorisation + completion, P3 closure).
No profile layout change (awaits Hassan's decision), no MSDF/font/engine
change, no `main.gd`/root-toast change, no Q2 features, no tag created
(`phase3-delivered` comes only after the judge accepts this delivery).

Commit chain (one commit per unit):
`0f2d6df` (tag `phase2-accepted`) → `80813a4` (W0) → `9d4f04a` (plan
amendments + P3 records) → `aeb08ec` (pre-W1 verification) → `28c78a2`
(W1) → `c0f0485` (W2) → `8fea11e` (W3) → `2aeed5d` (W4) → `fc42585` (W5)
→ `5c5a4ed` (W6) → `3da7199` (W7) → `9870bb4` (W8) → W9 commit (this).

---

## 1. W9 — QA expansion (DM / Report inside `qa.gd`)

`qa.gd` gained a `dm_report_test()` section (15 new checks; **82 → 97
total**). The existing 82 checks are untouched and all still run.

**Staging (documented exactly, per the mandate):** the section mints a
second test-login account from inside `qa.gd` via HTTP
(`POST /auth/test-login`), writes its token to a staging file
(`/tmp/w9qa/guest_token.txt` — the token is never printed in any log),
and launches a **second real Godot process** (`qa/w9_guest.tscn`) which
adopts that token from the file before booting `main.tscn`. Friendship is
staged through the real path (A `friend:add` by tag → guest accepts from
its own process). The DM **receive** check is a **live receive through
the real `chat:dm` server event**: the guest sends from its own process
through the real server; A's open DM screen receives the event, renders
the bubble on the other side, and fires the `msg` sound exactly once.
No local event is injected anywhere in this section.

| # | New check | Result |
|---|---|---|
| 1 | guest test-login minted (token via staging file, never logged) | PASS |
| 2 | guest process launched | PASS |
| 3 | guest online in second real process | PASS |
| 4 | friendship staged (add + guest accept) | PASS |
| 5 | dm opens for staged friend | PASS |
| 6 | dm title is the friend name | PASS |
| 7 | dm send → my bubble appears | PASS |
| 8 | dm my bubble on the mine side (SHRINK_BEGIN) | PASS |
| 9 | dm live receive through the real `chat:dm` server event | PASS |
| 10 | dm received bubble on the other side (SHRINK_END) | PASS |
| 11 | dm `msg` sound fired exactly once on receive | PASS |
| 12 | dm history reloads both messages in order (`chat:dm-history`) | PASS |
| 13 | report opens for staged user | PASS |
| 14 | report: 5 reason options present | PASS |
| 15 | report: empty-reason submit → validation error toast + stays (**validation only — no submission inside QA**, per M3/plan) | PASS |

The real report submission (through the real UI against the dev server)
stands as **W6's A5 record** (`W6_SOCIAL.md`, "submission PASS
(dev-server environment)"); production submission remains NOT PROVEN
(§5ج).

Runs: standalone pre-battery run **97/97** (`logs/w9/qa_test2.log` — the
first attempt, `qa_test1.log`, died on a GDScript parse error in the new
code before any check ran; fixed and re-run, both logs kept); battery
attempt **94 checks / 4 fails** (`logs/w9/qa.log` — all 4 in the
pre-existing `block_4` combo: the 4-player block match did not reach its
end overlay inside the suite's 180 s play cap under full battery load,
moves=32, and the 3 cascade guards followed; **all 15 W9 checks PASSed
in that attempt too**); clean rerun **97/97** (`logs/w9/qa_rerun.log`).
Zero production diff in W9 makes a product regression impossible by
construction; the rerun confirms the timeout's environmental nature.

## 2. W9 — Touch × all screens, forced states

`touch.gd` now stages, per size: a real guest process (friendship), a
public room in join, a DM conversation (my message + live reply), a
blocked user, a full bot match (match mid-play → result via the overlay →
history with the match), and a host lobby with the guest joined by code
(kick row). Splash is measured at boot. All 17 `SCREENS` entries are
measured at all 3 sizes (the 16 rebuilt + protected match).

| Size | Controls | Overlaps | Sub-48dp | Log |
|---|---|---|---|---|
| 360×640 | 120 | **0** | **7 — the match hand tiles only (45.3dp, documented exception)** | `logs/w9/touch-360x640.log` |
| 412×915 | 124 | **0** | 0 | `logs/w9/touch-412x915.log` |
| 1080×1920 | 120 | **0** | 0 | `logs/w9/touch-1080x1920.log` |

Forced-state proof inside the logs: lobby «طرد» (kick) button measured
48.0dp in host view; blocked row's «إلغاء الحظر» 300×144 = 48.0dp; DM
input + «إرسال» 48.0dp with the conversation present; report's 5
CheckBoxes 48.0dp. The `UI.slider` band (56u) is not a button and is not
measured by touch — it stays a documented factory property with a
proposal on record (§5ج), **not** converted to PASS. Splash renders no
interactive controls at boot (progress UI only), so it contributes 0
control rows; its capture is in the shot set.

## 3. W9 — 48+ documented screenshots + lam pair

51 screen shots (17 × 3 sizes) + 4 lam shots = **55 files** under
`evidence/w9/shots/`, each with file name, screen, size, staged
state/context, and purpose in **`evidence/w9/SHOT_MANIFEST.md`**. The
mandate's 48 = the 16 rebuilt screens × 3; the 3 match shots are
additional (the protected screen, also A1-gated).

Lam B1 pair (`shots/lam/`, 1080×1920, `qa/w9_shots.tscn`): one account,
match count proven by a real `history` request in-run — `0match`
(history_count=0) at scroll 0 and scrolled; then exactly 3 bot matches
staged on the same account (w7 profile3 **8/8**,
`logs/w9/w7_profile3_lam.log`) → `3match` (history_count=3) at scroll 0
(the «السجل الكامل» button straddling the clip line y=1676, descender
band cut) and scrolled 200u (same button fully in view, glyphs intact).
This documents the ruled classification — **scroll-boundary clipping,
probable diagnosis supported by measurement** — and changes nothing.

## 4. W9 — Final battery (all real runs, clean env OP-3, fresh accounts OP-1)

Logs in `evidence/w9/logs/` (copies of `~/workspace/fg-handover/logs/w9/`;
runner preserved as `logs/run_battery.sh`). Environment incident,
recorded not hidden: the first battery pass was **killed mid-label_probe
by a /tmp wipe + background-process reap** (~08:50; the same failure mode
as the W2 incident) which also killed the dev server; completed suites
kept their logs, the aborted label_probe attempt is noted in
`logs/battery_progress.log`, and the remaining suites were re-run
individually to completion below.

| Suite | Result | Evidence |
|---|---|---|
| Server `npm test` | **99/99 at run 1** — neither documented flake appeared (protocol allows 4 runs) | `logs/server-run1.log` |
| Import | exit 0 | `logs/import.log` |
| match_regression (pre) | mid_match 0, end_overlay 0 | `logs/match_regression_pre.log` |
| qa.tscn (expanded) | battery attempt 94/4 (block_4 load timeout, §1) → **rerun 97/97, 0 fails** | `logs/qa.log`, `logs/qa_rerun.log` |
| action_states | **10/10** | `logs/action_states.log` |
| result_sound | **18/18** (clean env, first try) | `logs/result_sound.log` |
| button_states | Behaviour correct on all four (scale 0.970, offset +2.0, fires once, disabled fires 0); raw reached_ms primary 102 / secondary 107 under llvmpipe; exit/chat in the documented **NOT PROVEN** timing class | `logs/button_states.log` |
| components 360×640 / 412×915 | **56/56 / 56/56** | `logs/components-360x640.log`, `components-412x915.log` |
| components 1080×1920 | battery attempt 55/56 (`btn_primary pressed_within_100ms` at **101 ms** — 1 ms over, under load) → **rerun 56/56** | `logs/components-1080x1920.log`, `components-1080x1920_rerun.log` |
| label_probe @1080×1920 | battery attempt aborted by the environment kill (10 RTL lines, all PASS) → **standalone rerun 21/21, 0 fails** | `logs/label_probe-1080x1920.log` (rerun; abort noted in `logs/battery_progress.log`) |
| touch ×3 (forced states) | §2 table — 0 overlaps; sub-48 only the 7 match tiles @360 | `logs/touch-*.log` |
| Lam staging (w7 profile3) | **8/8** (3 real bot matches on the lam account) | `logs/w7_profile3_lam.log` |
| match_regression (final, on the final tree) | **mid_match diff=0, end_overlay diff=0, fx win_count=1 result_plays=1** | `logs/match_regression.log` |
| A6 freeze | **25 code sites; raw grep machine-diffed IDENTICAL to W8's freeze (31 lines incl. 6 comment mentions)** | `evidence/w9/a6-freeze.txt` |

**A1 (final statement):** the full §1 gate is green on the final W9
tree — both protected states pixel-identical (0 differing pixels) at
1080×1920, before and after the battery. **A6 (final statement):** the
trigger freeze holds at 25 sites with an identical per-file distribution
to W8 (main 3, screen 1, ui 3, create_room 1, dm 1, lobby 1, match 10,
result 1, settings 4; all other screens 0).

---

## 5. Per-unit record (W0–W9)

Every unit: one commit, server diff vs `0f2d6df` = 0, A1 green, A6 = 25,
full battery green (server 99/99 with the flake protocol, QA, action
10/10, result-sound 18/18, components 56/56×3 where applicable). Details
live in each unit's own document; this table is the index, not a
replacement.

| Unit | Commit | Content | Headline measured results | Judge ruling | Unit doc |
|---|---|---|---|---|---|
| W0 | `80813a4` (+`9d4f04a`, `aeb08ec`) | Inventory of the 16 screens + match protected; baseline re-verification on the recreated commit; plan amendments M1–M7 + Q1–Q14/P3 records | Baseline suites re-run green (server 99/99, QA 82/82, action 10/10, sound 18/18) | Conditional plan approval; pre-W1 verification accepted, W1 authorised | `W0_INVENTORY.md`, `W0_VERIFICATION.md` |
| W1 | `28c78a2` | Shared component library in `ui.gd` + ActionIcon expansion; A3 acceptance; A1 reference captures from the tag | A1 GREEN (0 px); A3 isolated button timing **PASS** 87–97ms; A3 match-button timing **NOT PROVEN** (llvmpipe class, carried) | ACCEPTED | `W1_COMPONENTS.md` |
| W2 | `c0f0485` | RTL root-cause fix in `UI.lbl()` only (per-label LTR direction + RTL text); LineEdit proven unaffected | A4 matrix **75 rows: 63 PASS + 12 documented N/A, 0 FAIL** ×3 sizes; A1 GREEN; blocked unblock defect found + registered (33.7dp) | ACCEPTED unconditionally | `W2_RTL.md` |
| W3 | `8fea11e` | splash/login/home rebuilt; splash progress = real milestones | A5: splash boot 26/26, retry 8/8, login 6/6, login-fail 3/3, home paths PASS; root-toast overlap characterised (pre-existing root chrome) | ACCEPTED unconditionally, 5 reservation groups recorded (not success claims) | `W3_ENTRY.md` |
| W4 | `2aeed5d` | create_room/join_room/lobby rebuilt | A5 with a real second-process guest: create 24/24, join PASS set, lobby PASS set; B3: kick 32.7→48.0dp, join row 36→48.0dp; **4 functional deviations preserved by decision** (§6) | ACCEPTED WITH RECORDED LIMITATIONS | `W4_ROOMS.md` |
| W5 | `fc42585` | result/history/stats/leaderboard rebuilt | Q4 crown gate via the authoritative `result='QUIT'` marker (winReason is free text); history Bidi date fix (pixel diff 1849→0 ×3); A5: rstaged 45/45×3, rreal 19/19 (real WIN + LOSS), history 13/13, stats 9/9, lb 9/9 + states 6/6 + empty; rank>50 footer NOT PROVEN | ACCEPTED unconditionally | `W5_RESULTS.md` |
| W6 | `5c5a4ed` | friends/dm/blocked/report rebuilt | Unblock fix 33.7→**48.0dp** @360 (54.9 @412, 144 @1080), same-class DM send fix; report CheckBox tick proven non-rendering (~12 bright px) → fixed in-screen (diff 632→1269 px); V-W4-1/V-W4-2 verdicts (§6); A5 two real clients: friends 9/9, dm 15/15 (msg +1 exactly per receive), blocked 15/15 (error state via real WS disconnect), report 9/9 incl. **real submission via the real UI against the dev server**; server 98/99 (restore flake) → 99/99 | ACCEPTED unconditionally (judge praised the unblock proof + measured V-W4 verdicts) | `W6_SOCIAL.md` |
| W7 | `3da7199` | profile/settings completed on the library | A5: profile 19/19 + profile3 8/8 (last-3 order == server sequence) + rows 2/2, logout 7/7 + relogin 2/2 (session token empty on disk), settings 21/21, **persistence restart proof 6/6** (settings.cfg on disk = staged values); Q7 delete-account verified absent; slider band flagged (§6); result_sound contamination incident (staged cfg) reproduced + clean 18/18 | ACCEPTED unconditionally, not conditioned on the old lam defect | `W7_PROFILE.md` |
| W8 | `9870bb4` | Theme unification + consistency audit + full regression + lam investigation | Production change: 3 value-identical tokenisations (lobby 1 + result 2 lines), pixel-proven identical; RTL matrix 75 rows verdict-identical to W2; A5 ×16 screens (lobby 24/25 + 1 stale probe finder, function proven by independent diag); lam root cause (§6) | **ACCEPTED WITH RECORDED LIMITATIONS** (§5أ classification) | `W8_CONSISTENCY.md` |
| W9 | (this commit) | QA expansion (DM/Report in qa.gd), touch ×17 screens forced states, 51+4 documented shots, this report, DECISION_LOG closure | §1–§4 of this report: QA **97/97** (rerun), touch 0 overlaps ×3, A1 0/0 final, A6 identical, server 99/99 run 1 | **Pending — this delivery** | this file + `evidence/w9/` |

Delivery archives (gofile, public, guest-verified at the time; full
SHA-256 hashes in the DECISION_LOG acceptance records): W1
`ef19ad0a…f4c965`, W2 `1497ae61…098c9`, W3 `598b24bb…75640`, W4
`9e05adc2…01cda`, W5 `ec767414…1cc07`, W6 `69ddc628…a63915`, W7
`52b65619…5a24b`, W8 `de4caa5e…22b30`.

## 6. Provenance classification (judge's W9 mandate)

Every headline result of Phase 3 belongs to exactly one class. Nothing
was upgraded into class أ without a record.

### (أ) Independently re-run / verified by Instinct (record-supported only)

| Item | Record |
|---|---|
| W8 delivery: commit `9870bb4` + archive fingerprint; server diff = 0; the 3 production lines; token-value identity of the 3 tokenisations; **A1 = 0 with fx 1/1** | Judge's W8 ruling as delivered to Muse (recorded in DECISION_LOG, W8 acceptance) |
| Lam clip line: Instinct's own ink measurement of the «السجل الكامل» button ends at **y=1675**, agreeing with Muse's measured clip line **1676** | Same ruling |
| Server-suite reruns on identical server code reproducing the second flake: **98/99 (`test/restore.test.ts:50`) then 99/99** | DECISION_LOG OP-2 (Instinct's own reruns) |
| V-W4-1 / V-W4-2 **observations** (copied-code toast position; join refresh-button proximity) — raised by Instinct's own visual inspection during his W4 verification | DECISION_LOG, W4 visual-notes record (the W6 verdict measurements themselves are class ب) |
| Each unit's delivery identity (archive SHA-256 + size + commit) as announced before upload and ruled on | DECISION_LOG acceptance records W1–W8 (the rulings are facts of record; the underlying test numbers remain class ب unless listed above) |

For W1–W7, Instinct's verification followed the standing protocol
(fingerprint/size/commit/server-diff/scope before each judgment bundle),
but itemised rerun records per unit were not kept — therefore, per the
judge's instruction, **no W1–W7 test number is claimed in class أ**
beyond the items above.

### (ب) Muse results, not independently re-run

Everything else measured in Phase 3, including explicitly:

- **All of W9's results (§1–§4)** — they stand on Muse's runs in
  `evidence/w9/logs/` and await Instinct's independent rerun.
- **W8's RTL matrix, A5 ×16, touch, and battery numbers** — classified
  here by the judge's own W8 ruling ("Muse results not independently
  re-run in that round").
- W1–W7 suite numbers, A5 tables, touch/RTL measurements, and the W6
  V-W4 verdict measurements, as recorded in each unit's document and
  evidence directory.

### (ج) NOT PROVEN / deferred (carried, unchanged — none converted to PASS)

| Item | Status |
|---|---|
| Real Google OAuth + post-browser poll/failure states | NOT PROVEN (test-login + pre-browser paths only) — W3 record |
| Report submission in a **production** environment | NOT PROVEN (dev-server submission proven in W6 only) |
| Android / real device: FPS, memory, compatibility | NOT PROVEN — see M5 limits (§8) |
| RTL on a real device; audible sound quality; hover on real touch hardware; physical haptic vibration | NOT PROVEN (state/logic-level proof only) |
| Match-button timing (exit/chat press latency) | **NOT PROVEN class** under llvmpipe since W1 (raw 435–472ms vs tag control 529/452); re-measure on device; Tween/match.gd must not be modified for it |
| Two-device / human-vs-human play (second client = second process on the same VM in all two-client proofs) | NOT PROVEN on real devices |
| Leaderboard rank>50 footer (branch code-preserved, never exercised; accounts staged at rank #1) | NOT PROVEN — never fabricated |
| Human-vote rematch waiting toast | NOT PROVEN |
| Privacy page as opened in a real browser (invocation path proven via logging `xdg-open` stub) | NOT PROVEN |
| Splash progress granularity between milestones | Not claimed (milestones only) |
| The 4 preserved W4 deviations (empty name → «غرفة» silently; join code length ≥4 not 6; no `room:kicked` handling / no add-bot/mic/free-chat controls; empty lobby renders nothing) | **Preserved, not adopted, not fixed** — any fix awaits Hassan's independent decision |
| Profile scroll-boundary clipping layout change | Awaits **Hassan's decision**; not executed in W8/W9 (§6 of the lam record) |
| `UI.slider` hit band (56u = 18.7dp @360) factory change | Proposal on record (W7/W8); factory untouched; 48dp **not** claimed for it |
| Root toast (`main.gd`) position change (V-W4-1 context) | Global decision needing its own authorisation; untouched |
| `w4_probe` stale text finder (`invite-button-present`) | Tooling update recommended as a separate unit; the function itself is proven (W8 diag) |
| Delete account (Q7); Q2 features (home friends strip + last-match card) | Not implemented / deferred by decision — not claimed |

## 7. Carried records (preserved verbatim in substance, never PASS-converted)

- **Server flake #1:** `server/src/game-engine/match.test.ts:56`
  (starter-seat assertion, timing/order-dependent). **Flake #2:**
  `test/restore.test.ts:50` (DECISION_LOG OP-2; reproduced by Instinct,
  98/99 → 99/99). Protocol held all phase: every attempt logged, **no
  test ever edited**, server code untouched (diff = 0 at every commit).
  In W9's battery neither flake appeared (99/99 at run 1).
- **V-W4-1 verdict (W6, measured):** NOT a lobby defect — the standard
  root toast (`main.gd`, offset_top=230) behaving as designed; any change
  is a global `main.gd` decision needing separate authorisation.
- **V-W4-2 verdict (W6, measured):** NOT a defect — the refresh button's
  gaps equal the app's own norms (40u scaffold margin, 22u body
  separation) at all 3 sizes.
- **Final-lam "defect" (W8 investigation, judge-ruled
  reclassification):** scroll-boundary clipping at the capture position —
  **the probable diagnosis supported by measurement, not conclusive
  proof of Godot's internal mechanism**. The "corrupt" render's ink is a
  pixel-perfect subset of the healthy render; missing rows are confined
  exactly below the ScrollContainer clip line (y=1676 @1080×1920) where
  the final-lam descender band sits; glyphs are pixel-perfect whenever
  the line is fully in view (any scroll ≥61u). MSDF was evaluated and
  **rejected by the A1 hard gate** (mid_match 9,484px / end_overlay
  54,289px diffs; reverted, baseline re-verified 0/0);
  subpixel_positioning=0 passed A1 but was a **proven no-op** and was
  not shipped. No fix within W8/W9; a profile layout change awaits
  Hassan's decision.
- **W8 recorded limitations:** W8's RTL/A5/touch/battery results stand
  as Muse results not independently re-run in that round (judge's
  ruling; §5أ/ب above).
- **W7 settings-contamination incident:** a staged `settings.cfg`
  (sound=false) gated `Fx.play` counting and made one result_sound run
  read 10/18; reproduced deliberately, clean rerun 18/18, both logs
  kept — the origin of standing rule OP-3 (clean settings env).
- **OP-1 (standing):** probe modes are not state-idempotent — a fresh
  account (pair) per mode, applied throughout W7–W9.

## 8. Limits (M5) and scope of this report (M7)

**M5 — limits of this evidence:** all client evidence was produced
under `xvfb-run` + llvmpipe (software rendering) on this VM. Success
under xvfb/llvmpipe does **not** prove FPS on a mid-range Android
device, does not prove memory consumption on device, and does not
prove Android compatibility. No Android emulator, APK, or real-device
run is part of Phase 3 evidence (Q11 scope exception — a scope limit,
not a compatibility claim).

**M7 — what W9 is and is not:** this report and the W9 delivery
complete **Phase 3 only**. They are **not** acceptance of the final
release; release acceptance remains a separate gate (device
verification, the NOT PROVEN items in §5ج, and Hassan's pending
decisions in §6/§5ج).

## 9. Traceability

Every headline number above names its evidence: unit documents
(`docs/phase3/W*.md`), per-unit evidence directories
(`docs/phase3/evidence/w<n>/`), W9 logs (`evidence/w9/logs/`), the shot
manifest (`evidence/w9/SHOT_MANIFEST.md`), the A6 freeze
(`evidence/w9/a6-freeze.txt`), and the decision record
(`docs/v2/DECISION_LOG.md`, P3 section closed by the W9 record).
