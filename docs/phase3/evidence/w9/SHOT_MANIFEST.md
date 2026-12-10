# W9 — Shot Manifest (Phase 3 "after" set, 2026-12-10)

**Source runs:** the extended `qa/touch.tscn` runs at the three approved window
sizes (forced states, OP-1 fresh account per size, clean settings env). Logs:
`evidence/w9/logs/touch-360x640.log`, `touch-412x915.log`,
`touch-1080x1920.log`. Every shot below was saved by `touch.gd measure()`
(`FG_SHOTS`) at the moment the screen was measured, in the staged state
listed — the same run that produced the touch numbers for that size.

**Accounting (explicit):** the app has 17 `SCREENS` entries. The Phase-3
mandate's "48 shots = 16 screens × 3 sizes" covers the **16 rebuilt
screens**; the 17th entry, `match`, is the protected screen (not rebuilt).
This set captures **all 17 × 3 = 51 shots** — the mandated 48 plus the 3
match shots (independently gated by A1) — plus 4 lam-pair shots = **55
files**.

**Sizes:** window 360×640 → image 360×640 px; window 412×915 → image
412×915 px (canvas units 1080×2398 under stretch-expand, as documented
since W3); window 1080×1920 → image 1080×1920 px.

**Staging key (same for all three sizes):** account A = fresh test-login
(OP-1); guest B = second real Godot process (`qa/w9_guest.tscn`, own
test-login, token via staging file). Sequence per run: boot → plain
screens → friendship A↔B staged → public room by B → DM exchange (A sends
via UI, B replies live) → block B → bot match (draw, 2P, target 20) played
to the end overlay → result → history → host lobby with B joined by code
(kick row) → cleanup (unblock, leave, guest quit).

## The 51 shots — `shots/<size>/<screen>.png`

| # | File (per size) | Screen | Staged state / context at capture | What it evidences |
|---|---|---|---|---|
| 1 | `splash.png` | splash | At boot, before the home transition; fresh token, dev server up | Entry screen renders; real milestone progress UI |
| 2 | `login.png` | login | Navigated to while authenticated | Login screen renders in its W3 state |
| 3 | `home.png` | home | Fresh account, just authenticated | Home in W3 state, no staged data |
| 4 | `leaderboard.png` | leaderboard | Fresh account; server list loaded | Q3 list-only layout with real server ordering |
| 5 | `profile.png` | profile | Fresh account, **0 matches** (measured before the bot match) | Empty-history branch (`UI.empty_state`), hero/XP/tiles at zero |
| 6 | `stats.png` | stats | Fresh account, all counters zero | Stat tiles at zero state |
| 7 | `settings.png` | settings | Clean env defaults (sound/haptic on, volume 0.8) | Toggles/slider/links/footer as accepted in W7 |
| 8 | `create.png` | create_room | Default form state | Create form in W4 state |
| 9 | `join.png` | join_room | **Public room present**: guest B's public room "w9pub" listed | Room rows render with a real public room (state earlier runs did not reach) |
| 10 | `friends.png` | friends | **Friend present**: B in the online friends group with action row | Friend row + icon action buttons render (W6 state) |
| 11 | `dm.png` | dm | **Conversation present**: 2 bubbles — A's sent message (mine side) + B's live reply (other side) | Bubble styling/sides with real history; input bar outside scroll |
| 12 | `report.png` | report | Target = B; no reason selected | 5 reason rows with W6 generated radio icons, details field, submit |
| 13 | `blocked.png` | blocked | **Blocked user present**: B's row with the unblock button (300×144) | Blocked row renders; unblock target at accepted W6 size |
| 14 | `match.png` | match | Mid-match vs bot (draw, target 20), during live play | Protected screen in play (also A1-gated separately) |
| 15 | `result.png` | result | Real result of that bot match, reached via the end overlay's result button | Result screen with a real server result |
| 16 | `history.png` | history | **History present**: the finished bot match listed | History rows with a real entry (W5 state) |
| 17 | `lobby.png` | lobby | **Host view**: A hosts, B joined by code — guest row with «طرد» (kick) button | Host lobby with a human guest; kick reachable (state T5/W8 runs did not reach) |

Files: `shots/360x640/` (17), `shots/412x915/` (17), `shots/1080x1920/`
(17) — one of each row per size, same context.

## B1 lam pair — `shots/lam/` (1080×1920 only)

Staged by `qa/w9_shots.tscn` on one account whose match count is proven by
a real `history` request in the same run (logs:
`evidence/w9/logs/w9shots_0match.log`, `w7_profile3_lam.log`,
`w9shots_3match.log`).

| File | State | What it evidences |
|---|---|---|
| `lam_0match_scroll0.png` | Account with **0 matches** (history_count=0), profile at scroll 0 | «السجل الكامل» line fully in view; no clip (the W8 finding's negative control) |
| `lam_0match_scrolled.png` | Same account/state, scrolled 200u | Same line in view after scroll |
| `lam_3match_scroll0.png` | Same account after exactly **3 staged bot matches** (history_count=3; w7 profile3 8/8), profile at scroll 0 | The button straddles the ScrollContainer clip line (y=1676 @1080×1920): the final-lam descender band below the line is cut — the documented scroll-boundary clipping at capture position |
| `lam_3match_scrolled.png` | Same 3-match state, scrolled 200u (≥61u) | The same button fully in view, glyphs pixel-intact — clipping is positional, not a glyph defect (probable diagnosis as ruled; see DECISION_LOG) |
