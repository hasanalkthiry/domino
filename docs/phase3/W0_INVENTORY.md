# W0 — Phase 3 rollback verification + 16-screen inventory (no screen changes)

Status: W0 only. No screen file, `ui.gd`, `fx.gd`, or functional code was changed in this unit.
Branch: `friends-group`. Rollback point: annotated tag `phase2-accepted` on `0f2d6df`.
Date: 2026-12-08. All facts below were gathered by reading code/docs and grepping; every
fact cites `file:line`. Line counts verified with `wc -l`.

## 1. Tag verification (judge's conditions for `phase2-accepted`)

Commands run (from `~/workspace/friends-group`, branch `friends-group`, HEAD `0f2d6df`):

```
git log --oneline --decorate -20
git cat-file -t phase2-accepted            # -> tag (annotated)
git cat-file -t phase2-corrections-t1-t8   # -> tag (annotated)
git for-each-ref refs/tags/phase2-accepted --format='%(objectname) %(objecttype) %(*objectname)'
git show phase2-accepted --no-patch --format='%(contents)'
git diff cd637d7 0f2d6df --shortstat
git diff cd637d7 0f2d6df -- server/ | wc -l
git status --short
```

Results:
- (a) `phase2-accepted` is annotated: `git cat-file -t phase2-accepted` → `tag`.
  Tag object `a438af4e3916e53ab689d5253a8924db226d2377`, points at `0f2d6df`.
- (b) Its message contains the acceptance summary (full text below).
- (c) `0f2d6df` is the actually accepted version: it is HEAD, it carries both tags
  `phase2-corrections-t1-t8` and `phase2-accepted`, and it is the T8 commit of the
  T1–T8 delivery ("T8: fix W9_EVIDENCE numbers … add T1_T8_EVIDENCE.md").
- (d) No earlier history was modified: `git log` shows the Phase 2 commits in order
  (`cd637d7` W0 → `7659742` W1 → `9c00668` W2 → `274894b` W3 → `2d79eb4` W4 →
  `bcd182f` W5 → `4a93b99` W6 → `e93e482` W7 → `5b4c5c9` W8 → `174224c` W9 →
  `795acfb` W9 addendum → `13ccc81` T1 → `4b8e923` T2+T6 → `84da101` T3 →
  `ba989e1` T4 → `3c12a7a` T5+T6+T7 → `0f2d6df` T8).
  `git diff cd637d7 0f2d6df --shortstat` → `101 files changed, 4494 insertions(+),
  131 deletions(-)` (unchanged from the T1–T8 delivery record).
  `git diff cd637d7 0f2d6df -- server/` → 0 lines (server untouched).
  `git status --short` → clean (empty) before this W0 commit.
- Tag message (verbatim):

```
Phase 2 accepted (ChatGPT): all T1-T8 items accepted, Phase 2 closed.
Rollback point for Phase 3. All Phase 3 work sits above this tag.
Accepted and not to be reopened without a real regression: V1 felt, V2 frame,
V3 ivory tiles, V4 pips, V6 depth, V7 match icons, T1 result-sound dedup 18/18,
T2 mic removal, T3 V5 buttons, T4 V8+V9 audible proof, T5 V10+P2 sizes, T6 V12
cards, T7 real mid-match shot, T8 evidence numbers.
Baseline at this tag: server 99/99, client QA 82/82, draw/pass 10/10, result
sound 18/18; diff vs W0 baseline 101 files +4494/-131; server diff zero.
Match screen as accepted at this tag is the binding visual reference for Phase 3.
Not proven at this tag: emulator FPS/APK, >=55 FPS, P3/P5 (open for Phase 6).
```

## 2. Baseline test re-runs at the tag (real numbers, W0)

All re-run in this unit; nothing copied from earlier records.

| Suite | Command (from the stated cwd) | Result |
|---|---|---|
| Server | `cd server && npm test` (= `vitest run`) | Run 1: **98/99** (1 failed, `src/game-engine/match.test.ts:56`); run 2: **98/99** (same test); `match.test.ts` alone: **34/34**; run 3 (`npx vitest run`): **99/99**; run 4: **99/99**. The single failure is the known pre-existing flake in `match.test.ts` (starter-seat assertion, timing/order-dependent under load) — it passes alone and in the later full runs. No test was dropped: 99 tests in 7 files. Final state: **green 99/99**. |
| Client full QA | `FG_SERVER=http://127.0.0.1:8787 FG_TOKEN=<test-login> xvfb-run -a godot --path client qa/qa.tscn` (~221 s, dev server `server/test/devserver.ts`, PGlite in-memory) | **QA SUMMARY checks=82 fails=0** |
| Draw/pass 4-state | same env, `qa/action_states.tscn` | **ACTION_STATES SUMMARY checks=10 fails=0** |
| Result sound dedup | same env, `qa/result_sound.tscn` | **RESULT_SOUND SUMMARY checks=18 fails=0** |

Godot import (`--headless --path client --import`) was run first, as required by
`docs/phase2/W0_BASELINE.md` (without it `qa.gd` fails to load `Screen`).
Godot: `4.3.stable.official.77dcf97d8`, `~/workspace/tools/godot-4.3/`, xvfb + llvmpipe.

## 3. Route table (17 routes, 16 in scope + match)

`client/scripts/main.gd:3-12` `SCREENS` (17 routes — the 17th is `match`, out of scope):

| Route | File |
|---|---|
| `splash` | `client/scripts/screens/splash.gd` |
| `login` | `client/scripts/screens/login.gd` |
| `home` | `client/scripts/screens/home.gd` |
| `leaderboard` | `client/scripts/screens/leaderboard.gd` |
| `profile` | `client/scripts/screens/profile.gd` |
| `stats` | `client/scripts/screens/stats.gd` |
| `history` | `client/scripts/screens/history.gd` |
| `friends` | `client/scripts/screens/friends.gd` |
| `dm` | `client/scripts/screens/dm.gd` |
| `create` | `client/scripts/screens/create_room.gd` |
| `join` | `client/scripts/screens/join_room.gd` |
| `lobby` | `client/scripts/screens/lobby.gd` |
| `match` | `client/scripts/screens/match.gd` — **protected (A1), not rebuilt** |
| `result` | `client/scripts/screens/result.gd` |
| `settings` | `client/scripts/screens/settings.gd` |
| `blocked` | `client/scripts/screens/blocked.gd` |
| `report` | `client/scripts/screens/report.gd` |

Root: `main.gd:24` sets `layout_direction = LAYOUT_DIRECTION_RTL`. Navigation:
`go(name, args, replace)` (`main.gd:83-95`) fades in (`modulate.a` 0 → 1 over 0.18 s);
`reset_to(name, args)` (`main.gd:98-102`) frees the stack then `go()`; `back()`
(`main.gd:104-109`) pops the stack and calls `on_resume()` on the previous screen.
`Net.evt` is forwarded to the top screen's `on_evt()` (`main.gd:58,152-153`).
`auth:failed` forces `reset_to("login", {"note": "انتهت جلستك…"})` (`main.gd:133`).
Android back: `back()` if stack > 1, else quit-confirm (`main.gd:70-77`).
Toast: `main.gd:114-125` — error → `Fx.play("error")`, otherwise `Fx.play("msg")`.
`conn_banner` (`main.gd:52-63`) covers disconnect UI; `join_by_code` (`main.gd:155-161`)
does `room:join` then `go("lobby")`.

Shared scaffold (`client/scripts/screen.gd`, 120 lines): `Screen.build()` always adds
the felt background `res://brand/table_felt_1080x1920.png` + dark shade
`Color(0.05,0.05,0.04,0.55)` before any scaffold check. Defaults: `scaffold=true`,
`show_back=true`, `nav_key=""`. Scaffold header: «رجوع» button (`screen.gd:40-43`,
`app.back()`) if `show_back`, centred `title_label`, scrollable `body`
(`ScrollContainer`, horizontal scroll disabled), 5-tab bottom nav (`screen.gd:67,96-99`:
home/friends/leaderboard/profile/settings, `NavIcon` + text, no emoji) when
`nav_key != ""`. Margins: left/right 40, top 70, bottom 40. `row_card(children)`
(`screen.gd:112-120`) builds a card row; any `Label` child gets `SIZE_EXPAND_FILL`.

## 4. Per-screen inventory (A5 functional paths)

### 4.1 splash — `client/scripts/screens/splash.gd`, 81 lines
- Mockup/spec: `docs/v2/mockups/01_splash.png`; spec §1 Splash
  (`docs/v2/SCREEN_SPECIFICATIONS.md:11-19`): central official logo 300 dp, tagline,
  gold progress bar 180×6, «جاري التحميل», version at bottom; emerald glow + gold
  diamond grid 0.07; states: loading, server-waking «جاري تجهيز الخادم»;
  «تقدم حقيقي فقط، لا شريط وهمي».
- Core path: `_setup()` (`splash.gd:9`) builds UI then `_boot()` (`splash.gd:42`):
  (1) `await Net.wake_server(cb)` — status becomes «الخادم يستيقظ… (قد يأخذ دقيقة) %d»;
  (2) wake fails → «تعذر الوصول للخادم» + retry button (`splash.gd:44-53`);
  (3) `Net.token == ""` → `reset_to("login")` (`:54-55`); (4) else `Net.connect_ws()`,
  wait ≤15 s for `Net.online` (`:57-59`); (5) still offline →
  `reset_to("login", {"note": "تعذر استعادة الجلسة"})` (`:61-62`);
  (6) `await Net.refresh_me()` (`:64`); (7) both `Net.lobby` and `Net.match_state`
  empty → `reset_to("home")` (`:65-66`); else after 0.4 s `reset_to("home")` then
  `go("match")` if match_state non-empty, else `go("lobby")` (`:68-73`).
- Navigation in: only boot (`main.gd:59` `go("splash", {}, true)`) and its own retry.
  Out: `reset_to("splash")` (retry), `reset_to("login")` ×2, `reset_to("home")` ×2,
  `go("match")`, `go("lobby")`. Back: none — `scaffold=false` (`splash.gd:6-7`).
- Server calls: `Net.wake_server()` (GET `/health`, up to 16×, 4 s apart,
  `net.gd:65`); `Net.connect_ws()`; `Net.refresh_me()` → `req("me")`, no payload.
  No direct `Net.req`; no signal listened to.
- Validation: none. Buttons: «إعادة المحاولة» only, on wake failure
  (`splash.gd:46`, `UI.btn` primary) → `reset_to("splash")`.
- States: loading — «جارٍ الاتصال بالخادم…» + animated indeterminate bar
  (`_process`, `splash.gd:75-81`: 35%-wide segment sliding, `fposmod(_t*0.6,1.0)`).
  **Deviation vs spec §1 (recorded, not fixed here): the bar is a looping
  fake/indeterminate animation, not real progress, despite «تقدم حقيقي فقط».**
  Error — «تعذر الوصول للخادم» + retry. No empty/disabled state.
- QA: `qa.gd:57` — `ok(await wait_until(current_name()=="home",30),
  "splash -> home with saved token (real WS auth)")`; `qa.gd:56` screenshot
  `00_splash`. No check of the retry/failure path or of match/lobby resume.
- Visual: `scaffold=false`; logo `res://brand/logo_official.png`, min `Vector2(800,700)`;
  progress track raw `ColorRect` `Color(UI.GOLD,0.2)`, 8 px; segment raw `ColorRect`
  `UI.GOLD_L`, `Vector2(240,8)`; version label «v» + version, 26 pt, `UI.MUTED`;
  tagline «اجمع أصحابك والطاولة جاهزة», 40 pt. No RIGHT labels, no glyph icons.

### 4.2 login — `client/scripts/screens/login.gd`, 53 lines
- Mockup/spec: `docs/v2/mockups/02_auth.png`; spec §2 Authentication
  (`SCREEN_SPECIFICATIONS.md:20-28`): logo 230, title 28/700 gold, mute description,
  full-width Google button h=52 (ivory, Google logo in colours), «يفتح الدخول في
  المتصفح…», terms line 12; states: normal, pressed, browser-wait (disabled button +
  spinner), failure (danger toast), banned account (dialog); «الدخول فعلياً عبر
  المتصفح وفحص الخادم (مبني). روابط الشروط والخصوصية تحتاج صفحات فعلية لم تُكتب.»
- Core path: `_setup(a)` (`login.gd:7`): `MarginContainer` full-rect, margins L/R 48,
  top 150, bottom 90; logo + title + description + `status` label seeded from
  `a.get("note","")` (`:25`) — note comes from splash (`splash.gd:62`) or
  `main.gd:133`. `_login()` (`:35`): disable button, status «افتح المتصفح وأكمل
  تسجيل الدخول…»; `await Net.google_login(cb)` — callback sets «بانتظار تأكيدك في
  المتصفح…» only when status == `"pending"`; on `!r.ok` → status = `r.error`,
  re-enable (`:39-41`); on success → «تم. جارٍ الدخول…», `Net.connect_ws()`, wait
  ≤15 s for `Net.online`; if online → `await Net.refresh_me()`, `reset_to("home")`
  (`:48-50`); else «تعذر الاتصال بعد تسجيل الدخول», re-enable (`:51-53`).
- Navigation in: splash (`splash.gd:55,62`), `main.gd:133` (`auth:failed`),
  profile logout (`profile.gd:122`). Out: only `reset_to("home")` (`login.gd:50`).
  Back: none — `scaffold=false`.
- Server calls: `Net.google_login()` (POST `/auth/flow {}`, opens URL in browser,
  polls `GET /auth/flow/poll?state=` every 2 s ×150, `net.gd:76-100`);
  `Net.connect_ws()`; `Net.refresh_me()` → `req("me")`. No direct `Net.req`.
- Validation: none (no fields). No banned-account dialog in code despite spec §2.
- Buttons: one — «المتابعة بحساب Google» (`login.gd:30`, `UI.btn(…, _login,
  "ivory", 130)`). No Google logo glyph in code. Terms/privacy text is a plain
  centred label, not a link (`login.gd:33`).
- States: disabled — `btn.disabled=true` during login, restored on failure/offline;
  no spinner (spec wants one). Error — error text in the gold status label, not a
  toast. Loading — status text only. No empty state.
- QA: `qa.gd:76-79` — `go("login")`, 0.5 s, screenshot `02_login`, `reset_to("home")`.
  No functional login check. `touch.gd:112` also opens `login` in its sweep.
- Visual: `scaffold=false`; logo same file, min height 520; title «أهلاً بك في قروب
  الأصدقاء», 60 pt, `UI.GOLD_L`, centred, bold; description 36 pt `UI.MUTED`;
  status 34 pt `UI.GOLD_L`; footnotes 28/26 pt `UI.MUTED`. No `UI.box/card`,
  no hardcoded `Color(`, no RIGHT labels, no glyph icons.

### 4.3 home — `client/scripts/screens/home.gd`, 68 lines
- Mockup/spec: `docs/v2/mockups/03_home.png`; spec §3 Home
  (`SCREEN_SPECIFICATIONS.md:29-37`): header avatar 52 + name + XP bar 110×7 +
  «المستوى 12», notification bell; hero card emerald gradient + «العب الحين»;
  3 quick cards (create room, join by code, vs bots); online-friends strip
  (avatar 46); last match; 5-tab bottom nav. States: empty (no online friends,
  no previous matches), loading skeletons. «المستوى والخبرة مبنيان في الخادم؛
  المعادلة مؤقتة.»
- Core path: `_init` sets `nav_key="home"`, `show_back=false` (`home.gd:3-5`).
  `_setup()` sets `title_label.text="قروب الأصدقاء"`, calls `_fill()` (`:7-9`).
  `_fill()` (`:11`): clears `body`; header row: `UI.avatar(displayName,130)` +
  name 48 pt `UI.GOLD_L` RIGHT bold + info «المعرف: %s · المستوى %d» (playerTag,
  `Net.stats.level` default 1) 30 pt `UI.MUTED` RIGHT (`:13-20`); hero card +
  «العب الحين» (`:22-30`); 3 tiles (`:31-36`); «اختصارات» label + 2 rows of 2
  secondary buttons (`:37-45`); if `!Net.online`, red label «غير متصل بالخادم،
  جارٍ إعادة الاتصال…» (`:46-47`). `on_resume()` re-runs `refresh_me()` then
  `_fill()` (`:62-64`). `on_evt()` (`:66-68`) is a no-op for
  `"friend:request"`/`"friends:changed"` (`pass`).
- Navigation in: splash (`splash.gd:66,69`), login (`login.gd:50`), bottom nav
  (`screen.gd:96-97` `reset_to("home")`), `match.gd:618,645`, `lobby.gd:171`,
  `result.gd:118` (`reset_to("home")`), QA. Out: `go("create")`, `go("join")`,
  `go("friends")` (tiles, `:33-35`); `go("stats")`, `go("history")` (`:39-40`);
  `go("profile")`, `go("settings")` (`:43-44`); `go("lobby")` from quick play
  (`:60`); bottom nav to friends/leaderboard/profile/settings. Back: none
  (`show_back=false`); Android back on home = quit-confirm.
- Server calls: `_quick()` (`:54-60`): `Net.req("room:quick",
  {"system":"draw","maxPlayers":2})` — on `!r.ok` → `app.toast(r.error,"error")`;
  on ok → `Net.lobby=r.data.lobby`, `go("lobby")`. `on_resume()` →
  `Net.refresh_me()` (`req("me")`). Reads cached `Net.user`, `Net.stats`.
  No `Net` signal listened to directly.
- Validation: none.
- Buttons (7 + 5 nav): «العب الحين» (`:29`, primary, h120) → `_quick()`; tiles via
  `_tile()` (`:49-52`, `UI.btn(icon+"\n"+text, cb, "secondary", 190)`, font 34):
  «إنشاء غرفة» glyph `+` → `go("create")`; «انضمام بكود» glyph `#` →
  `go("join")`; «الأصدقاء» glyph `♟` → `go("friends")`; «إحصائياتي» →
  `go("stats")`, «سجلّ المباريات» → `go("history")`, «ملفي» → `go("profile")`,
  «الإعدادات» → `go("settings")` (all secondary, h96, `:39-44`).
- States: offline — red label (`:46-47`); error — toast on quick-play failure
  (`:57`). No loading skeleton, no empty states in code (online-friends strip,
  last-match section, notification bell, XP bar are all absent — spec's
  «ضد البوتات» tile is «الأصدقاء» instead).
- QA: `qa.gd:57` «splash -> home…»; `qa.gd:58` `ok(Net.online and displayName!="",
  "online as …")`; `qa.gd:61-65` opens each of `profile,stats,…` from home and
  backs out; `qa.gd:82-92` `nav_test` checks bottom-nav buttons navigate to
  friends/leaderboard/profile/settings/home. No check of «العب الحين»/tiles/shortcuts.
- Visual: scaffolded; hero is a raw `PanelContainer` with
  `UI.box(UI.FELT_D, 40, Color(UI.GOLD,0.55), 3)` (`home.gd:23-24`); hero title
  «جاهز للطاولة؟» 56 pt `UI.GOLD_L` RIGHT bold, body 30 pt `UI.IVORY` RIGHT;
  «اختصارات» 34 pt `UI.GOLD_L` RIGHT (`:37`). **RIGHT labels:** name (`:18`),
  info (`:19`), hero title/body (`:27-28`), «اختصارات» (`:37`). **Text glyphs as
  icons:** `+`, `#`, `♟` (`:33-35,50`). No `UI.card`/`row_card` use.

### 4.4 create_room — `client/scripts/screens/create_room.gd`, 190 lines
- Mockup/spec: `docs/v2/mockups/06_create.png`; spec §6 "Create Room"
  (`SCREEN_SPECIFICATIONS.md:56-64`): name field, mode segment, 2/4 segment,
  11 fixed targets, turn time, bots, private switch, sound switch, "إنشاء الغرفة"
  button; states: field focus, error (empty name), disabled during send.
  **Spec §4 "Game Mode Selection" (`:38-46`) and §5 "Player Count Selection"
  (`:47-55`) live inside this screen** — no separate `mode`/`count` routes in
  `main.gd:8-9`. DECISION_LOG D-05 (`DECISION_LOG.md:10` — user picks 2/4 and
  Classic Draw/Block manually, all 4 combos available) and D-06 (`:11` — 4p +
  Classic Draw: no real draw, pass when no move) are shown in-code in `_refresh()`
  (`create_room.gd:175-182`): 4p adds "فريقان متقابلان (المقعدان ١ و٣ ضد ٢ و٤)"
  and, if draw, "لا سحب فعلي في الأربعة: تمرّر عند عدم وجود حركة"; Block adds
  "بلا سحب، والأحجار غير الموزعة خارج اللعب". D-10 (`DECISION_LOG.md:15` — fixed
  targets 20…500, default 100, no free input) at `create_room.gd:84-86`
  (`const TARGETS := [20, 50, 100, 150, 200, 250, 300, 350, 400, 450, 500]`,
  "قيم الهدف الثابتة فقط (D-10). لا إدخال حر. الافتراضي 100"); D-13 (4p = two
  opposing teams, `DECISION_LOG.md:18`) in the same `_refresh()` note.
- Core path: opens via `app.go("create")` from home tile (`home.gd:33`).
  `_setup()` (`create_room.gd:10-44`): title "إنشاء غرفة" (`:11`); name field
  default `"غرفة %s" % Net.user.displayName` (`:14-15`); mode segment + players
  segment in one row (`:17-24`); target label + chips (`:26-27`); timer segment
  (`:28`); bots card (`:31`); privacy card (`:32`); note label (`:34-36`);
  "إنشاء الغرفة +" button (`:37`); `_refresh()` (`:168-182`) clamps bots and
  rewrites bots/privacy/note labels. `_create()` (`:184-190`): builds `opts`,
  awaits `room:create`, on failure `app.toast(r.error, "error")` and stays; on
  success sets `Net.lobby = r.data.lobby` and `app.go("lobby", {}, true)`.
- Navigation in: home tile only. Out: lobby on success (replace). Back: inherited
  «رجوع» (`screen.gd:40-42`, `show_back` default true) → `app.back()`.
- Server calls: exactly one: `Net.req("room:create", {"opts": opts})` (`:185`),
  payload `opts = {name, system, maxPlayers, isPrivate, turnSeconds, targetScore,
  bots}` (`:184-186`). No `Net` signal listened to (no `on_evt` override).
- Validation: room name — `UI.edit("اسم الغرفة", 30)` (`:13`, max length 30);
  **empty name does NOT error — it silently defaults to `"غرفة"`** (`:185`),
  diverging from spec §6's "خطأ (اسم فارغ)". Mode: `system_opt` default
  `"draw"`, Classic→`draw` / Block→`block` (`:4,18-20`). Players: default 2,
  options 2/4 (`:5,21-23`); changing players triggers `_refresh()` which clamps
  `bots = mini(bots, players-1)` (`:169`). Target: fixed 11 chips only, default
  100 (`:8,86-113`). Timer: options 0/20/30/60, default index 2 → 30 s (`:7,28`).
  Bots stepper: `−` → `maxi(0, bots-1)`, `+` → `mini(players-1, bots+1)`
  (`:135-136`); label "بوتات الخادم: %d (تملأ المقاعد الفارغة)" (`:170`).
  Privacy: toggle default `private_room=true` (`:6`); sub-label "الدخول بالكود أو
  الدعوة فقط" vs "تظهر في قائمة الغرف العامة" (`:172`).
- Buttons: "Classic"/"Block" segment toggles (`:18-20`); "2"/"4" segment toggles
  (`:21-23`); 11 target chips (`:95-113`, `172×144`); timer segment
  "بلا/20 ث/30 ث/60 ث" (`:28`); bots "−"/"+" (`:135-136`, `UI.btn(…,84)` but
  overridden to `Vector2(UI.TOUCH, UI.TOUCH)` = 144×144 at `:137-138`, compliant);
  privacy switch — toggle `Button` with text `"●"` (`:145-160`), visual `130×70`
  (`:147`) but wrapped in `UI.hit_wrap(sw)` (`:165`, 144×144 hit area);
  "إنشاء الغرفة +" primary, `min_h 124` → floored to 144 by `UI.btn`.
- States: no loading state and no disabled-during-send state in code (spec §6
  claims both; absent). No error state except the `room:create` failure toast
  (`:187-189`). Bots/privacy/note labels are live-refreshed text.
- QA: partial. `qa.gd:61-65` opens `create` ("screen create opens" + screenshot);
  `qa.gd:140-154` (`play_combo`) drives the real screen for all 4 combos
  (draw/block × 2/4): sets `cs.system_opt/players/bots/turn/target` directly,
  calls `cs._create()`, checks "create %s room -> lobby" and "lobby has me + bots".
  No QA check of name validation, target chips, timer, privacy toggle, or the
  create-failure toast.
- Visual: all `UI.*` factories; local helpers `_seg()` (`:47-71`, dark track
  `Color(0,0,0,0.55)` + gold border, selected = gold `UI.GOLD_L` fill with shadow),
  `_seg_style()` (`:73-82`), `_target_chips()` (`:87-113`, `HFlowContainer`,
  centred, chip `172×144`, radius 42), `_row_card()` (`:116-120`),
  `_bots_card()` (`:123-142`), `_privacy_card()` (`:144-166`). Hardcoded colours:
  track/border gold `Color(0.84,0.63,0.24,…)`, dark card
  `Color(0.12,0.10,0.07,0.95)`, selected font `Color("1a1408")`, privacy-on track
  green `Color(0.12,0.42,0.30,1)`. Text glyphs: `"+"` in create button, `"−"/"+"`
  bots, `"●"` privacy switch. Labels RIGHT-aligned throughout (e.g. `:12,26,34`).
  **Gap vs spec §6:** the sound/voice switch listed in the spec is absent from
  the code (no sound toggle anywhere in the file).

### 4.5 join_room — `client/scripts/screens/join_room.gd`, 102 lines
- Mockup/spec: `docs/v2/mockups/07_join.png`; spec §7 "Join Room"
  (`SCREEN_SPECIFICATIONS.md:65-73`): 6-slot LTR code (26/700 gold, 46×58),
  paste + join buttons, public-rooms list (name, system, target, seats, join
  button), "لعب سريع" button; states: full room, wrong code, no rooms (empty).
  No DECISION_LOG rule text shown in this screen.
- Core path: opens via `app.go("join")` from home tile (`home.gd:34`).
  `_setup()` (`join_room.gd:4-50`): title "الانضمام لغرفة" (`:5`); code card with
  label "أدخل كود الغرفة (6 خانات)" (`:14`), `code_edit` (`:15-19`); paste + join
  row (`:21-27`); "الغرف العامة" header + "تحديث" (`:28-37`); public list
  (`:38-39`); quick-play row (`:40-46`); `_load()` on entry (`:47`).
  `_join()` (`:49-53`): validates length, else `await app.join_by_code(c)`.
  `_quick(system)` (`:55-61`): `room:quick` → lobby. `_load()` (`:63-101`):
  `room:list`, clears list, renders rows or error/empty label.
- Navigation in: home tile. Out: join-by-code → `main.join_by_code` → lobby;
  quick-play → lobby; room-row join → lobby. Back: inherited «رجوع».
- Server calls: `Net.req("room:quick", {"system": system, "maxPlayers": 2})`
  (`:56`); `Net.req("room:list")` with **no payload** (`:64`). Join-by-code is
  not a direct call here — it delegates to `main.join_by_code(code)` (`:52,96`),
  which does `Net.req("room:join", {"code": code})` (`main.gd:155-161`), sets
  `Net.lobby`, and `go("lobby", {}, current_name() == "lobby")`. No `Net` signal
  listened to.
- Validation: code field `UI.edit("ABC123", 6)` (`:15`) — max length 6;
  `text_changed` forces uppercase and restores caret (`:18`); font 72, height 130,
  centred. `_join()` checks only `c.length() < 4` → toast "اكتب كود الغرفة"
  (`:50-52`) — **not 6**, despite the "6 خانات" label and the spec's 6-symbol
  code. Paste button truncates clipboard to 6 chars (`:23-24`). No per-room
  full/available check in the list rows — any listed room's join button just calls
  `join_by_code(code)` (`:96`); a full/wrong-code failure surfaces only as the
  `room:join` error toast from `main.gd:157-159`.
- Buttons: "لصق" secondary 96 (`:23-24`, →144 via `UI.btn` floor); "انضم" primary
  96 (`:25`, calls `_join`); "تحديث" secondary 70, overridden
  `Vector2(170, UI.TOUCH)` = 170×144 (`:29-31`); per-room "انضم" primary 84,
  overridden `Vector2(190, 84)` (`:96-98`) — **sub-48dp defect, confirmed:
  190 wide × 84 high (≈28dp)**; "لعب سريع Classic" secondary 100 (`:42`);
  "لعب سريع Block" primary 100 (`:43`).
- States: error — `_load()` failure renders `UI.lbl(r.error, 34, UI.RED)` in the
  list (`:69-71`); empty — "لا توجد غرف عامة الآن. أنشئ غرفة!" (`:74-75`);
  join-code error — toast only (`:51`); no loading/spinner state anywhere (list
  is simply cleared then refilled, `:68`); no disabled state.
- QA: minimal — only the generic open check: `qa.gd:61-65` includes `"join"`
  ("screen join opens" + screenshot `s_join`). **No QA coverage** of code join,
  paste, `room:list`, room-row join, or either quick-play button (uncovered).
- Visual: `UI.*` factories throughout; hardcoded card style
  `UI.box(Color(0.12,0.10,0.07,0.95), 30/28, Color(0.84,0.63,0.24,0.3), 2)`
  (`:8,81`); code digits gold 72 pt; room-row info: name 38 ivory RIGHT,
  system/target line 26 gold (`:88-89`), count `"n/m"` 40 gold centred +
  "اللاعبون" 22 muted (`:92-95`). No text glyphs as icons. Labels RIGHT-aligned
  except the centred code/count. Note vs spec §7: the spec's 6 separate LTR slots
  are implemented as **one** `LineEdit`, not six boxes.

### 4.6 lobby — `client/scripts/screens/lobby.gd`, 183 lines
- Mockup/spec: `docs/v2/mockups/08_lobby.png`; spec §8 "Room Lobby"
  (`SCREEN_SPECIFICATIONS.md:74-82`): room-name header, code card 28/700 with
  6 letter-spacing + copy button, settings chips, two teams "فريقنا" (seats 1+3)
  and "الفريق المقابل" (2+4) with 112dp seat cards, add-bot + invite-friend
  buttons, bottom bar: chat, microphone, start match; states: empty seat, ready,
  waiting, host, start disabled until seats filled or bots fill them.
  **DECISION_LOG D-13** (4p = two opposing teams, `DECISION_LOG.md:18`) in
  `_render()` (`lobby.gd:133-138`): 4p renders `_section("فريقنا", "المقعد 1 و3")`
  + `_seat_grid(players, [0, 2], …)` then `_section("الفريق المقابل",
  "المقعد 2 و4")` + `_seat_grid(players, [1, 3], …)`; 2p renders
  `_section("اللاعبون", "المقعد 1 و2")` + `_seat_grid(players, [0, 1], …)`
  (`:139-141`). **Seat mapping is 0-based internally, 1-based in labels: 0+2
  vs 1+3** (`:135-138`). D-05/D-06/D-10 texts are not shown here (they live in
  create_room); the lobby only shows the resulting settings as chips (`:124-130`).
- Core path: opens from `create_room._create` (`create_room.gd:190`),
  `join_room._quick` (`join_room.gd:60`), `main.join_by_code` (`main.gd:161`),
  `home._quick` (`home.gd:60`), splash resume (`splash.gd:73`),
  `result.gd:128,142` ("الرجوع للغرفة"), and `main._on_evt` `match:started`
  replaces lobby with match (`main.gd:143`). `_setup()` (`lobby.gd:6-11`):
  title "الغرفة", `box` + `chat_log` containers, `_render()`. `_render()`
  (`:96-157`): reads `Net.lobby`; **if empty, returns silently with no UI at all**
  (`:97-99`); sets title to room name (`:100`); code card + copy (`:106-121`);
  settings chips (`:122-130`); seat grids (`:133-141`); invite row (`:142-145`);
  "دردشة سريعة" quick-chat chips (`:146-155`); host start button or non-host
  waiting label (`:156-160`); "مغادرة الغرفة" (`:161`). `_start()` (`:163-166`):
  `room:start`, toast on failure, no navigation on success (server
  `match:started` event drives `main.gd:142-144` → match). `_leave()` (`:167-171`):
  `room:leave`, clears `Net.lobby` and `Net.match_state`, `app.reset_to("home")`.
- Navigation in: see above. Out: `go("friends", {"invite_code": …})` (invite),
  match via server event, home via leave. Back: `show_back = false`
  (`lobby.gd:4-5`) — **no header back button**; the only exit is "مغادرة الغرفة"
  → home. (Android back still works via `main.gd:68-76` stack pop.)
- Server calls: `Net.req("room:kick", {"code": str(lb.code), "userId": pid})`
  (`:66`); `Net.req("chat:room", {"code": str(lb.code), "kind": "quick",
  "body": t})` per quick-chat button (`:147`); `Net.req("room:start",
  {"code": str(Net.lobby.code)})` (`:162`); `Net.req("room:leave",
  {"code": code})` (`:168`). **Signals listened to** via `on_evt(e, d)`
  (`:173-182`): `"room:lobby"` → `_render()` (`:175-176`); `"chat:message"` →
  appends `"%s: %s"` label to `chat_log`, plays `Fx.play("msg")`, caps log at 5
  children (`:177-182`). Events reach it via `main._on_evt` → `top().on_evt(e, d)`
  (`main.gd:153`). **Not handled:** `"room:kicked"` — zero occurrences in
  `client/scripts/`; the server sends it (`server/src/rooms/manager.ts:101`,
  `app.ts:230` for `room:kick`), but no client screen reacts to being kicked.
  `_team_text()` (`lobby.gd:14-16`) is a dead stub returning `""` (never called).
- Validation: no text inputs. Start gating is the only rule: `can :=
  players.size() >= 2` (`:157`); the start button label switches to "يلزم لاعبان
  على الأقل" and `sb.disabled = not can` when fewer (`:158-159`). Kick is
  host-only, not-self, non-bot (`:63`).
- Buttons: "نسخ" (copy code) secondary 84, overridden `Vector2(190, 84)`
  (`:112-114`) — **sub-48dp defect, confirmed: 190×84 (≈28dp)**; "طرد" (kick)
  danger 64, overridden `Vector2(0, 64)` (`:65-68`) — **sub-48dp defect,
  confirmed: height 64 (≈21dp)**, shown only on other human players' seat cards
  when viewer is host; "دعوة صديق" secondary 96 →
  `app.go("friends", {"invite_code": str(lb.code)})` (`:139`, consumed by
  `friends.gd:10-11,114-116` → `room:invite`); "نسخ رابط الدعوة" secondary 96 →
  copies invite text with `lb.inviteUrl` (`:140`); 5 quick-chat buttons
  ("أحسنت!", "لعبة حلوة", "استعجل شوي", "مرة ثانية؟", "شكراً") secondary 80 →
  floored to 144 by `UI.btn` (`:147-151`); "بدء المباراة" / "يلزم لاعبان على
  الأقل" primary 124 →144, disabled when <2 players (`:158-159`); "مغادرة
  الغرفة" danger, default height →144 (`:161`).
- States: empty lobby → blank screen (silent return, `:97-99`); empty seat card:
  `"+"` 80 pt + "مقعد فاضي" (`:48-52`); seat card 250 high (`:38`); player chips:
  "المضيف" (`:58`), "بوت" (`:60`), "متصل"/"غير متصل" green/plain (`:61`);
  non-host waiting label "بانتظار المضيف ليبدأ المباراة…" (`:160`); start disabled
  state (`:159`); chat log capped at 5 (`:179-182`); no loading state; kick
  failure → toast only (`:67`).
- QA: partial, indirect. `qa.gd:140-154` (`play_combo`) lands on lobby after each
  create and checks "lobby has me + bots" + screenshot `21_lobby_<tag>`;
  `qa.gd:105-112` (`reconnect_test`) creates a room and `go("lobby")` then starts.
  **No QA coverage** of kick, copy buttons, invite, quick chat, leave,
  `room:lobby` re-render, or the start-disabled state (uncovered for those paths).
- Visual: `UI.*` factories; local helpers `_chip()` (`:18-33`, gold border, green
  variant `Color(0.12,0.34,0.25,0.9)` for connected/players-count), `_seat_card()`
  (`:35-70`, 250 high, avatar 110 via `UI.avatar`, name 38), `_seat_grid()`
  (`:72-82`, `GridContainer` 2 columns), `_section()` (`:84-94`). Hardcoded
  colours: seat card `Color(0.14,0.11,0.07,0.95)`, gold border
  `Color(0.84,0.63,0.24,0.3/0.45)`, code 76 pt gold with letter-spacing via
  `" ".join(str(lb.code).split(""))` (`:119`). Text glyphs: `"+"` for empty seat
  (`:49`); `"🤖"` appended to bot names — but guarded by `if false` (`:56`), so it
  never renders; the "بوت" chip is the real bot marker. **RIGHT-aligned labels**
  throughout (`:100-101`, `:117-119`, section titles at `:89`), except
  `_section()`'s sub-label which is explicitly `HORIZONTAL_ALIGNMENT_LEFT`
  (`:86`) — the known right/left label quirk in this file. **Gaps vs spec §8:**
  no add-bot button, no microphone button, no free-text chat input (quick-chat
  chips only), seat cards are 250 units high vs the spec's 112dp.

### 4.7 result — `client/scripts/screens/result.gd`, 144 lines
- Mockup/spec: `docs/v2/mockups/14_results.png`; spec §14 "Match Results"
  (`SCREEN_SPECIFICATIONS.md:128-135`): gold glowing crown, «فزتم!» 36/700, team
  points 40/700, round log (5 rounds, winner 100 / loser 84), XP gained
  (temporary), buttons Home + Rematch; visual order result → points → log →
  actions; states: win (shown), loss (quiet tone, **no crown**), withdrawal.
  **Divergences in code (recorded, not changed):** crown is drawn unconditionally
  (`result.gd:43`) even on loss — spec says loss has no crown; there is **no
  XP/level row at all** in the code. Loss/withdrawal variants live as the
  end-overlay mockups `09b_table_win.png` / `09c_table_loss.png` /
  `09d_table_withdraw.png`, not as separate result-screen variants.
- Core path: `_setup()` (`result.gd:23`): hides the scaffold title (`:24`,
  `title_label.visible = false`); reads already-delivered state — `r :=
  Net.last_result` (`:25`), `me := str(Net.user.id)` (`:26`); finds my seat,
  `my_side := my_seat` for 2P else `my_seat % 2` (`:27-32`); `win` iff my
  `result == "WIN"` (`:33-36`). Builds partner name from
  `Net.match_state.players` (`:40-42`) — 4P win only (`:45-49`). Crown + headline
  (`:43-44`): `"فزتم!"` (4P) / `"فزت!"` (2P) if win else `"انتهت المباراة"`, 96 pt,
  `UI.GOLD_L` if win else `UI.IVORY`, centred; subtitle (`:50-51`):
  `"أنت و%s فزتم بالمباراة"` / `"مبروك لك!"` / `"حظ أوفر، العبها مرة ثانية"`;
  reason line via `_reason()` (`:52,130-137`): `domino`→"انتهت بدومينو…",
  `blocked`→"اللعب مقفل", `score`→"وصل الهدف", `quit`→"انسحب لاعب",
  `disconnect`→"انقطاع لاعب", else raw string. Score card (`:62-79`):
  `UI.card()` + `UI.hbox(12)`; us/them accumulated from `p.finalScore` by side
  (`:53-61`); centre label `"الهدف %d"` from `Net.lobby.targetScore` default 100
  (`:75`). Round log card, only if `rounds.size() > 0` (`:82-83`): header
  `"سجل الجولات"` (`:87`); per round, winner side gets `rd.points`, loser 0,
  `"  (تعادل)"` suffix if `winnerSide == null` (`:88-108`). Per-player QUIT line
  (`:110-111`): `"%s انسحب"`, 30 pt `UI.RED`. Buttons (`:112-128`).
- Navigation in: **only one caller** — `match.gd:613` end-overlay
  `result_pressed` → `app.go("result", {}, true)` (replace). `main.gd` does **not**
  navigate here on `match:ended` (`main.gd:144-150`): it calls
  `top().show_end_overlay()` on the match screen instead. Out: `"الرئيسية"` →
  `room:leave` then `app.reset_to("home")` (`:114-118`); `"إعادة اللعب"` →
  `match:rematch`, stays on screen with toast (`:119-126`); `"الرجوع للغرفة"` →
  `app.go("lobby", {}, true)` (`:128`); `on_evt()` (`:139-144`): `room:lobby` +
  `status == "lobby"` → clears `Net.match_state`, `app.go("lobby", {}, true)`;
  `match:started` → `pass` (no-op). Back: none — `show_back = false` (`:2-3`),
  no `nav_key`.
- Server calls: `Net.req("room:leave", {"code": code})` (`:115`), `code :=
  str(Net.lobby.get("code", ""))` (`:112`); `Net.req("match:rematch",
  {"code": code})` (`:120`); success → toast "بانتظار بقية اللاعبين…", failure →
  toast `rr.error` (`:121-126`). No other `Net.req`. Reads only:
  `Net.last_result`, `Net.lobby`, `Net.match_state`, `Net.user.id`.
  **Fx.play_result (T1 ownership — recorded only):** `Fx.play_result(win,
  str(Net.lobby.get("code", "")) + "|" + str(Net.last_result))` (`result.gd:66`);
  comment at `:35-40,65` states sound is owned by the match end-overlay
  (`match.gd`) and this call with the same key is ignored if already played.
  Dedup key = room code + `"|"` + `str(Net.last_result)`; identical key built in
  `match.gd:570-571` and played at `match.gd:606`. Dedup in `fx.gd:61-70`.
- Validation: none. No inputs.
- Buttons: `"الرئيسية"` (secondary, h 124) → leave + home; `"إعادة اللعب"`
  (primary, h 124) → `match:rematch`, toast ok/error, stays on screen;
  `"الرجوع للغرفة"` (secondary) → `go("lobby")`.
- States: **loading / empty / error: none.** Rendering is synchronous from
  `Net.last_result`; no loading label, no empty guard (an empty `last_result`
  would render 0 players / 0–0), no error state. Conditional-only UI: round-log
  card only if rounds exist (`:82-83`); QUIT line only for `result == "QUIT"`
  players (`:110-111`). No disabled buttons.
- QA: covered (content checks). `qa.gd:206-215`: overlay `result_pressed.emit()`
  → `ok(current_name() == "result")`, screenshot `24_result_<tag>`; guard: if not
  on result screen, `ok(false, "result checks skipped…")`. `qa.gd:218-230`
  `_check_result(pc, tag)`: `last_result` has `pc` players (`:219`); exactly
  `pc/2` WIN + `pc/2` LOSS (`:225`); `winReason != ""` (`:226`); my outcome in
  `["WIN","LOSS"]` (`:228-230`). Run for all 4 combos in `play_combo()`
  (`qa.gd:69-74`).
- Visual: `UI.lbl/UI.card/UI.hbox/UI.vbox/UI.btn`; `UI.card()` is a bare
  `PanelContainer` with only `SIZE_EXPAND_FILL` — **no stylebox override**
  (`ui.gd:266-269`), so both score and round-log cards are unstyled panels.
  Local helper: `class Crown extends Control` (`result.gd:4-21`) — custom-drawn
  crown, `col := Color("e9bd68")` (`:5`), `custom_minimum_size = Vector2(220, 170)`
  (`:7`), halo `Color(0.84, 0.63, 0.24, 0.10)` (`:17`); added unconditionally
  (`:43`). Colours: `UI.GOLD_L`/`UI.IVORY`/`UI.MUTED`/`UI.RED`.
  **RIGHT-aligned labels (the B1-sensitive pair):** us column
  `HORIZONTAL_ALIGNMENT_LEFT` for both label and score (`result.gd:69-70`:
  `"نحن"/"أنت"`, 34 pt; score 110 pt, gold if `us >= them` else ivory); them
  column `HORIZONTAL_ALIGNMENT_RIGHT` (`:73-74`: `"هم"/"الخصم"`; score gold if
  `them > us` else ivory). Round-log header RIGHT (`:87`); per-round row adds
  children in RTL order `l3` (round label, RIGHT, `:102`), `l2` (us pts, CENTER,
  `:100`), `l1` (them pts, LEFT, `:98`). No `ProgressBar`, no `HSlider`, no
  glyph icons (crown is vector-drawn).

### 4.8 history — `client/scripts/screens/history.gd`, 43 lines
- Mockup/spec: **none.** No mockup file for history in `docs/v2/mockups/`
  (list: 01–18, A1, A2, B only), and **no dedicated section in
  `SCREEN_SPECIFICATIONS.md`** (only the home visual-sequence mention of "السجل").
- Core path: `_setup()` (`history.gd:2`): title `"سجلّ المباريات"` (`:3`); loading
  label `"جارٍ التحميل…"` 36 pt `UI.MUTED` (`:4`). `var r := await
  Net.req("history")` (`:6`); `UI.clear(body)` (`:7`). Error → red `r.error`
  label 36 pt, `return` (`:8-10`). Empty (`ms.is_empty()`) → `"لا توجد مباريات
  منتهية بعد. العب أول مباراة!"` 38 pt `UI.MUTED`, `return` (`:12-14`). Per match
  (`:15-43`): `win := result == "WIN"`; colour `UI.GREEN` if win else `UI.RED`
  (`:17-18`); `mode := "Block"` if `m.mode == "block"` else `"Classic Draw"`
  (`:19`); layout suffix `" · فريقان"` if `layout == "2v2"` else `" · لاعبان"`
  (`:20`); `when := str(m.ended_at).substr(0, 16).replace("T", " ")` (`:21`); card
  `PanelContainer` with `UI.box(UI.PANEL, 28, Color(col, 0.55), 2)` (`:22-24`);
  badge `PanelContainer` with `UI.box(Color(col, 0.18), 22, col, 2)`, min width
  200 (`:26-28,35`); badge text `"فوز"` / `"انسحاب"` (if `QUIT`) / `"خسارة"`
  36 pt bold centred + `"%d نقطة"` (`final_score`) 26 pt muted centred (`:29-33`);
  right column mode+layout 38 pt ivory bold + date 28 pt muted (`:37-40`).
- Navigation in: `home.gd:40` ("سجلّ المباريات" → `go("history")`);
  `profile.gd:96` ("السجل الكامل" → `go("history")`). (Profile also calls
  `Net.req("history")` at `profile.gd:76` for its own preview — separate call.)
  Out: no in-screen buttons and no `nav_key`; exit is the **default scaffold
  back button** (`show_back` default true) → `app.back()`, or OS back gesture.
- Server calls: exactly one: `Net.req("history")` with **no payload**
  (`history.gd:6`). Server (`server/src/app.ts:161-165`): `SELECT … FROM
  match_players mp JOIN matches m … WHERE mp.user_id=$1 AND m.ended_at IS NOT
  NULL ORDER BY m.ended_at DESC LIMIT 50`, returns `{matches: rows}`; client
  reads `r.data.matches`, fields `result`, `mode`, `layout`, `ended_at`,
  `final_score`. No signal listened to (no `on_evt` override).
- Validation: none. Buttons: **none in this file.** Rows are non-interactive
  `PanelContainer`s.
- States: loading (`:4`), error — red `r.error`, **no retry button** (`:8-10`),
  empty (`:12-14`), list (`:15-43`). No disabled state.
- QA: opens-only (no content assertions). `qa.gd:61-66`: loop opens `history`
  (`ok(current_name() == s)`, screenshot `s_history`, `back()`). `qa.gd:70-73`:
  explicit `go("history")` + screenshot `14_history` at end of `run()`. No
  assertion on rows, counts, or error/empty states.
- Visual: `UI.lbl/UI.hbox/UI.vbox`; per-row `PanelContainer` + `UI.box()` flat
  boxes (`history.gd:23,27`). Colours: win/loss driven — `UI.GREEN`/`UI.RED`,
  badge fill `Color(col, 0.18)`, card border `Color(col, 0.55)`; text
  `UI.IVORY`/`UI.MUTED`. **RIGHT-aligned labels:** mode+layout and date both
  `HORIZONTAL_ALIGNMENT_RIGHT` (`:38-39`); badge texts centred. No `ProgressBar`,
  no `HSlider`, no glyph icons.

### 4.9 stats — `client/scripts/screens/stats.gd`, 44 lines
- Mockup/spec: **none** — no `*stats*.png` mockup exists; **no dedicated section
  in `SCREEN_SPECIFICATIONS.md`** — stats are covered only inside §11 Profile
  (lines 101-109). Do not invent a stats mockup.
- Core path: no `_init` → defaults `scaffold=true`, `show_back=true`,
  `nav_key=""`. `_setup()` (`stats.gd:2`): title `"إحصائياتي"`; `await
  Net.refresh_me()` (`:4`); reads `Net.stats` (`:5`): level (default 1), xp
  (default 0); level card: «المستوى %d» 70 pt `UI.GOLD_L` centred bold,
  `ProgressBar` 0–250 value `xp%250` 40 px `show_percentage=false`, «خبرة %d
  (%d / 250 للمستوى التالي)» 32 pt `UI.MUTED` (`:8-19`); then a 2-column
  `GridContainer`, `LAYOUT_DIRECTION_LTR`, h/v separation 20 (`:27-33`), with 7
  rows (`:22-26`): المباريات=`matchesPlayed`, الانتصارات=`wins`,
  الخسائر=`losses`, نسبة الفوز=`"%d%%"` or `"—"` if played==0, السلسلة
  الحالية=`winStreak`, أفضل سلسلة=`bestWinStreak`, مجموع النقاط=`totalPoints` —
  each tile value 60 pt `UI.GOLD_L` centred bold + caption 30 pt `UI.MUTED`
  centred, `AUTOWRAP_OFF` on value (`:34-43`).
- Navigation in: home «إحصائياتي» (`home.gd:39`), profile «الإحصائيات»
  (`profile.gd:97`), QA loop. Out: none in code (no buttons, no `go()`).
  Back: scaffold back button → `app.back()`; no bottom nav (`nav_key=""`).
- Server calls: only `Net.refresh_me()` → `req("me")` (`stats.gd:4`). No direct
  `Net.req`, no signal listened to.
- Validation: none. Buttons: none.
- States: loading — none (blank scaffold until `refresh_me` returns; no
  skeleton/spinner); empty — none (all values default to 0/`"—"` for win % only);
  error — none (failed `refresh_me` silently leaves stale/empty `Net.stats`,
  defaults applied). No disabled state.
- QA: `qa.gd:61-65` loop includes `"stats"`: opens, `ok(current_name()=="stats")`,
  screenshot `s_stats`, `back()`. No value assertions. `touch.gd:112` also opens
  `stats` in its touch sweep.
- Visual: `UI.card()` (`stats.gd:8`) — note `UI.card()` in `ui.gd:266-269` returns
  a bare `PanelContainer` with only `SIZE_EXPAND_FILL`, **no stylebox**, so the
  level card is visually unboxed (unlike profile's `_card`); `UI.vbox(12)`; raw
  `ProgressBar` with **no** theme overrides (unlike profile's styled bar,
  `profile.gd:63-64`); stat tiles are raw `PanelContainer`s with
  `UI.box(UI.PANEL, 28, Color(UI.GOLD,0.3), 2)` (`stats.gd:35`); `UI.lbl`
  centred throughout; `GridContainer` forced LTR (`stats.gd:29`) in an otherwise
  RTL app. No RIGHT-aligned labels, no hardcoded `Color(r,g,b,…)` literals, no
  glyph icons, no buttons.

### 4.10 leaderboard — `client/scripts/screens/leaderboard.gd`, 55 lines
- Mockup/spec: `docs/v2/mockups/13_leaderboard.png`; spec §13 "Leaderboard"
  (`SCREEN_SPECIFICATIONS.md:119-126`): tabs friends/all, period (week/month/all),
  podium for top 3, list 4+, temporary-identity banner; visual order podium then
  list; states empty, loading; **"غير معرَّف بعد: المقياس والفترة والنطاق ومنع
  التلاعب… يفترض مقياس «الفوز» بتبويبين، مؤقت"**; pending decision: leaderboard
  definition. **DECISION_LOG D-16** (`DECISION_LOG.md:21`): real server ordering
  — most wins, then highest win-rate, then most points; top 50 plus the player's
  own rank; excludes banned players and players with no matches; does not expose
  email. Implemented server-side (`server/src/app.ts:167-179`): `WHERE u.banned=
  FALSE AND s.matches_played>=1 ORDER BY s.wins DESC,
  (s.wins::float/s.matches_played) DESC, s.total_points DESC, u.created_at ASC
  LIMIT 100`; returns top 50 as `players` + `me` (full-list entry). **Client
  does no sorting** — it renders `r.data.players` in server order using the
  server-supplied `rank`. **Mockup elements NOT in code:** no friends/all tabs,
  no week/month/all period selector, no podium for top 3 (top 3 are only
  distinguished by gold rank/border colour, `leaderboard.gd:28,32`), no
  temporary-identity banner.
- Core path: `_init()` (`:3-5`): `nav_key = "leaderboard"`, `show_back = false`.
  `_setup()` (`:7-9`): title `"المتصدرون"`, calls `_load()`. `_load()` (`:11-52`):
  `UI.clear(body)`, loading label `"جارٍ التحميل…"` 34 pt muted (`:13`); `await
  Net.req("leaderboard")` (`:14`); `UI.clear(body)` (`:15`). Error → red
  `r.error` 34 pt + `"إعادة المحاولة"` button → `_load` (`:17-18`). Empty →
  `"لا يوجد متصدرون بعد. العب مباراة لتظهر في الترتيب."` 36 pt muted (`:21-22`).
  Per player (`:24-50`): `me := p.isMe`, `rank := int(p.rank)`; border
  `UI.GOLD_L` if me, else `UI.GOLD` if `rank <= 3`, else `Color(UI.GOLD, 0.25)`
  (`:28`); card `UI.box(Color(UI.GOLD, 0.15) if me else UI.PANEL, 28, border,
  4 if me else 2)` (`:29`); rank number 44 pt bold centred, min width 80
  (`:32-34`); `UI.avatar(displayName, 84)` (`:35`); name + `"  (أنت)"` if me,
  36 pt ivory bold (`:37`); `"المستوى %d · %d مباراة"` (level, matchesPlayed)
  26 pt muted (`:38`); wins count 44 pt gold centred + `"فوز"` 24 pt muted
  (`:41-46`). Footer: if `me != null and int(me.rank) > 50` → `"ترتيبك: %d"`
  36 pt `UI.GOLD_L` (`:51-52`). `on_resume()` (`:54-55`) re-calls `_load()`.
- Navigation in: bottom nav only (`screen.gd:67,95-99`, `"المتصدرون"` item); no
  `app.go("leaderboard")` call exists in any other screen file. Out: bottom nav
  to home/friends/profile/settings; no scaffold back button (`show_back = false`).
- Server calls: exactly one: `Net.req("leaderboard")` with **no payload**
  (`:14`). Returns `{players: top50, me}`; client reads
  `p.rank/isMe/displayName/level/matchesPlayed/wins` and `r.data.me.rank`.
  No signal listened to (no `on_evt` override); refresh is via `on_resume()`.
- Validation: none. Buttons: `"إعادة المحاولة"` (secondary, `:18`, error state
  only, re-runs `_load()`); bottom-nav items.
- States: loading (`:13`), error + retry (`:17-18`), empty (`:21-22`), list
  (`:24-50`), own-rank footer only when rank > 50 (`:51-52`). No disabled state.
- QA: nav-only (no content/order assertions). `qa.gd:82-94` `nav_test()`: for
  `["friends","leaderboard","profile","settings","home"]`, finds the nav button
  by `text`/`tooltip_text == "المتصدرون"`, `ok(nav != null)`, presses it,
  `ok(current_name() == "leaderboard")`, screenshot `41_nav_leaderboard`.
  **No check of ordering, top-50, `me` row, or D-16 rules.** Not in the opens
  loop (`qa.gd:61`).
- Visual: `UI.lbl/UI.hbox/UI.vbox/UI.btn/UI.avatar/UI.box`; `UI.avatar()`
  (`ui.gd:305-320`) is a circular `StyleBoxFlat` panel with initials text, not a
  photo. Colours: gold hierarchy — `UI.GOLD_L` for me/top-3 rank and wins count,
  `UI.GOLD` for rank ≤ 3 border, `Color(UI.GOLD, 0.25)` border otherwise,
  `UI.PANEL` card background, me card fill `Color(UI.GOLD, 0.15)`; name
  `UI.IVORY`, sub-line `UI.MUTED`. **RIGHT-aligned labels:** display name and
  level/matches lines both `HORIZONTAL_ALIGNMENT_RIGHT` (`:37-38`); rank and
  wins centred. No podium, no tabs, no `ProgressBar`, no `HSlider`, no glyph
  icons (nav icons are vector-drawn in `nav_icon.gd:21-23`).

### 4.11 friends — `client/scripts/screens/friends.gd`, 141 lines
- Mockup/spec: `docs/v2/mockups/12_friends.png`; spec §12 "Friends System"
  (`SCREEN_SPECIFICATIONS.md:110-117`): 6-digit add field, request card
  (accept/reject), online section, offline section, **"رابط المحظورين"**; states:
  in-match, online, offline, new request, empty; "كلها مبنية في الخادم"; no
  pending decisions. **Gap:** the spec's blocked-link is **not in the code** —
  `friends.gd` contains no `blocked`/`المحظور` reference (grep: zero hits).
  Blocked is reachable only via `profile.gd:104` and `settings.gd:93`.
- Core path: `_init` (`:5-7`): `nav_key = "friends"`, `show_back = false` — bottom
  nav, **no** back button. Title is `"الأصدقاء"`, or `"دعوة صديق"` when opened
  with `invite_code` (`:10-11`). `_setup` (`:9-23`): add-row panel on top
  (`UI.hbox(12)` + `tag_edit` + "إضافة" button, wrapped in local
  `_panel(add, 12)`), then `list = UI.vbox(14)`, then `_load()`. `_load()`
  (`:38-66`): `Net.req("friends")` (no payload). On failure: red error label
  (`UI.lbl(r.error, 36, UI.RED)`, `:44`). Empty: `"لا أصدقاء بعد. أضف صديقاً
  بمعرّفه."` (38, `UI.MUTED`, `:48`). Otherwise groups in fixed order —
  `["طلبات الصداقة", []], ["متصل الآن", []], ["غير متصل", []]` (`:50`):
  `incoming` → group 0; `friend` + `f.online` → group 1; everything else
  (including `sent`) → group 2. Empty groups are skipped (`:61-62`). Group
  header: `UI.lbl("%s (%d)", 34, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true)`
  (`:63`). No loading/spinner state anywhere; reload is a full `UI.clear(list)`
  + re-fetch.
- Per-friend card (`_card`, `:83-128`): `_panel(v, 16)`; top row `UI.hbox(16)`
  with `UI.avatar(nm, 88)` (`:89`) + info `UI.vbox(2)`: name `UI.lbl(nm, 40,
  UI.IVORY, RIGHT, bold)` (`:92`), sub-line `"#<playerTag>"` + status: `friend`
  → "متصل"/"غير متصل" (green `UI.GREEN` if online else `UI.MUTED`, `:101`),
  `incoming` → "أرسل لك طلب صداقة", else "بانتظار قبوله" (`:95-100`). Action row
  `UI.hbox(10)` (`:104`), all via local `_small()` (`:78-81`:
  `UI.btn(text, cb, kind, 80)`, font size overridden to 32):
  `incoming`: **"قبول"** (primary) → `Net.req("friend:accept", {"userId": uid})`,
  toast error only on failure, then `_load()` (`:106-109`); **"رفض"** →
  `_remove(uid)` (`:110`). `sent`: **"إلغاء الطلب"** → `_remove(uid)` (`:112`).
  `friend` + `invite_code != ""`: **"دعوة"** (primary) →
  `Net.req("room:invite", {"code": invite_code, "userId": uid})`, toast
  "أُرسلت الدعوة"/error (`:115-117`). No invite code: **"دردشة"** (primary) →
  `app.go("dm", {"userId": uid, "name": nm})` (`:119`). `friend` (both modes):
  **"حظر"** → `app.confirm("حظر %s؟ سيُحذف من أصدقائك ولن تصلك رسائله.", …)`
  then `Net.req("block", {"userId": uid})`, toast "تم الحظر"/error, `_load()`
  (`:120-124`); **"إبلاغ"** → `app.go("report", {"userId": uid, "name": nm})`
  (`:125`); **"إزالة"** → `app.confirm("إزالة %s من الأصدقاء؟", …)` then
  `_remove(uid)` (`:126`). `_remove(uid)` (`:130-134`):
  `Net.req("friend:remove", {"userId": uid})`; toast on error; `_load()`
  unconditionally.
- Add-by-tag (`_add`, `:25-36`): `tag_edit.text.strip_edges()`; validation `:27`:
  `t.length() != 6 or not t.is_valid_int()` → `app.toast("المعرّف ٦ أرقام",
  "error")`, return. `UI.edit("معرّف اللاعب (٦ أرقام)", 6)` (`:13`,
  `max_length=6`) with `virtual_keyboard_type = KEYBOARD_TYPE_NUMBER` (`:14`).
  On success: clears field, toast `"تم صار صديقاً"` if `r.data.status ==
  "friend"` else `"أُرسل الطلب"`, `_load()`; on failure toast `r.error`.
  **"إضافة"** button: `UI.btn("إضافة", _add, "primary", 100)`,
  `SIZE_SHRINK_END`, overridden to `Vector2(220, 100)` (`:16-18`).
- Navigation in: `home.gd:35` tile "الأصدقاء" (`app.go("friends")`, glyph `♟`);
  `lobby.gd:139` "دعوة صديق" (`app.go("friends", {"invite_code": str(lb.code)})`,
  secondary, 96); bottom nav (`screen.gd:67`); QA `qa.gd:61,82`. Out: to `dm`
  (`:119`), to `report` (`:125`); exit via bottom nav only (no back button).
- Server calls (all `Net.req`, no `fetch`): `friend:add` `{"playerTag": t}`
  (`:30`); `friends` — none (`:39`); `friend:accept` `{"userId": uid}` (`:107`);
  `room:invite` `{"code": invite_code, "userId": uid}` (`:116`); `block`
  `{"userId": uid}` (`:122`); `friend:remove` `{"userId": uid}` (`:131`).
  Response fields used: `r.data.friends[]` with `id`, `displayName`, `playerTag`,
  `status`, `online` (`:46,84-85,94-96`); `r.data.status` for add (`:33`).
  **Signals listened to** — `on_evt` (`:136-138`): `friends:changed`,
  `friend:request`, `friend:presence` → all just `_load()`. `Net` forwards every
  server event via `net.gd:190` (`evt.emit(e, d)`); `main.gd` also handles
  `friend:request` globally (toast, `main.gd:135-136`) and forwards all events to
  the top screen (`main.gd:152-153`).
- States: error (red label, `:44`), empty (`:48`), grouped list; **no loading
  state, no disabled state** on any button. **Dead code:** `_rank()` (`:140-141`)
  is never called anywhere.
- QA: covered only as open/back — `qa.gd:61` visits `friends` in the 8-screen
  open loop (checks `main.current_name() == s`, `:64`) and `qa.gd:82-91` nav-test
  (button exists + nav → `friends`). No functional checks (no add/accept/block/
  invite exercised).
- Visual: local `_panel()` (`:68-76`): `PanelContainer` +
  `UI.box(Color(0.12,0.10,0.07,0.95), 28, Color(0.84,0.63,0.24,0.3), 2)` —
  hardcoded brown-gold, **not** a `UI` token — + `MarginContainer` pad (default
  16). Uses `UI.avatar`, `UI.lbl` (group headers + name + sub-line all
  `HORIZONTAL_ALIGNMENT_RIGHT`), `UI.btn`/`_small`. No text-glyph icons
  (avatar is first-letter only, `ui.gd:301-305`).

### 4.12 dm — `client/scripts/screens/dm.gd`, 62 lines
- Mockup/spec: **none** — no `dm` mockup in `docs/v2/mockups/` (list: 01–18 +
  A1/A2/B only) and no DM section in `SCREEN_SPECIFICATIONS.md` (grep for
  dm/blocked/report in that file returns nothing; §12 is friends-only).
- Core path: scaffold defaults — `show_back = true`, `nav_key = ""` (never set):
  back button present, **no bottom nav**. `_setup` (`dm.gd:6-22`):
  `uid = str(a.userId)` (`:7` — direct access, no `.get` default, unlike
  `report.gd:8`); `title_label.text = str(a.name)` (`:8`). `scroller =
  body.get_parent()` (`:9`, the `ScrollContainer` from `screen.gd`);
  `msgs = UI.vbox(12)` added to `body` (`:10-11`).
  **Input-bar placement — confirmed (`dm.gd:12-21`):** `bar = UI.hbox(12)` with
  `input = UI.edit("اكتب رسالة…", 300)` (`:13`) + `UI.btn("إرسال", _send,
  "primary", 100)` overridden to `Vector2(230, 100)` (`:16-18`); then `root =
  scroller.get_parent()` (`:20`, the scaffold `VBoxContainer`) and
  `root.add_child(bar)` (`:21`) — **the bar is a sibling of the scroller,
  outside the `ScrollContainer`, below it**. `input.text_submitted` → `_send()`
  (`:14`). `_load()` (`:36-44`): `Net.req("chat:dm-history", {"userId": uid})`;
  on failure appends red error label to `msgs` (`:38-40`); else bubbles each
  `m.body`, mine iff `str(m.sender) == str(Net.user.id)` (`:42`); then one frame
  wait + `scroller.scroll_vertical = 100000` (`:43-44`). `_bubble(text, mine)`
  (`:24-33`): `PanelContainer` + `UI.box(Color(UI.GOLD, 0.25) if mine else
  PANEL_OTHER, 28, UI.GOLD if mine else Color(1,1,1,0.15), 2)` — the screen's
  only `UI.box()` call (`:26`); `SIZE_SHRINK_BEGIN` if mine else
  `SIZE_SHRINK_END` (`:27`); label `UI.lbl(text, 36, UI.IVORY,
  HORIZONTAL_ALIGNMENT_RIGHT)` (`:28-29`); wrapped in `UI.hbox(0)` (`:31-33`).
  `PANEL_OTHER := Color(0,0,0,0.45)` (`:34`). `_send()` (`:46-57`):
  `t = input.text.strip_edges()`; **if `t == ""`: silent `return`, no toast, no
  disabled state** (`:47-49`). `Net.req("chat:dm", {"userId": uid, "body": t})`;
  on success clears input, `_bubble(t, true)`, scrolls to bottom (`:51-55`); on
  failure `app.toast(r.error, "error")` (`:57`). No max-length enforcement
  beyond `UI.edit`'s `max_len=300` (`:13`). `on_evt` (`:59-62`): `chat:dm`
  **and** `str(d.fromId) == uid` → `_bubble(str(d.body), false)` +
  `Fx.play("msg")`. Messages from anyone else are not shown here (global toast
  instead, `main.gd:144-146`).
- Navigation in: only `friends.gd:119` (`app.go("dm", {"userId": uid,
  "name": nm})`). Out: scaffold back button → `app.back()`; no in-screen
  navigation buttons.
- Server calls: `chat:dm-history` `{"userId": uid}` (`:37`); `chat:dm`
  `{"userId": uid, "body": t}` (`:50`). **Signal:** `chat:dm` (`:60`).
- Validation: message non-empty after `strip_edges()` only (`:47-49`); no other
  rule.
- Buttons: exactly one — **"إرسال"** → `_send()` (`:16`, `:14` for Enter key).
- States: error label on history-load failure (`:38-40`); **no loading state,
  no empty state** (empty history renders as blank `msgs`), **no disabled
  state** (send is always enabled; empty send silently no-ops).
- QA: **uncovered — verified.** `qa.gd` never opens `dm`: not in the open loop
  (`qa.gd:61`), not in `nav_test` (`qa.gd:82`), not in `play_combo`/
  `reconnect_test`. (Only `main.gd:144-146` references `chat:dm` for the toast path.)
- Visual: bubbles via the single hardcoded `UI.box()` above; `UI.edit`/`UI.btn`
  factories; all bubble text right-aligned; no avatar, no icons, no `row_card`.

### 4.13 blocked — `client/scripts/screens/blocked.gd`, 24 lines
- Mockup/spec: **none** — no `blocked` mockup in `docs/v2/mockups/`; no blocked
  section in `SCREEN_SPECIFICATIONS.md` (only the "رابط المحظورين" line inside
  §12 Friends, which the friends screen does not implement — see §4.11).
- Core path: scaffold defaults — back button present, no bottom nav.
  `_setup`/`_load` (`blocked.gd:2-24`): title `"المحظورون"` (`:3`); `_load()`
  clears body (`UI.clear(body)`, `:6`), `Net.req("blocks")` (no payload, `:7`).
  On failure: red error label (36, `UI.RED`, `:8-10`). Empty: `"لا أحد محظور."`
  (38, `UI.MUTED`, `:12-13`). Per blocked user (`:14-24`): name label
  `UI.lbl("%s  #%s" % [str(b.display_name), str(b.player_tag)], 38, UI.IVORY,
  HORIZONTAL_ALIGNMENT_RIGHT)`, `SIZE_EXPAND_FILL` (`:16-17`) — **note
  snake_case `display_name`/`player_tag` here vs camelCase
  `displayName`/`playerTag` in `friends.gd`** — plus unblock button, assembled
  with inherited `row_card([ub, nm])` (`screen.gd:112-120`, `:24`).
  **Unblock button — confirmed (`blocked.gd:18-23`):** `UI.btn("إلغاء الحظر",
  <lambda>, "secondary", 90)` (`:18-21`). The `90` is the `min_h` argument to
  `UI.btn`, but `UI.btn` floors height at `UI.TOUCH` (144) (`ui.gd:227`), and the
  caller then overrides with `ub.custom_minimum_size = Vector2(300, 90)` (`:23`)
  — so the **final rendered size is 300×90 units = 100dp × 30dp** (1080/360 = 3
  units per dp; `UI.TOUCH = 144` = 48dp, `ui.gd:194`). `SIZE_SHRINK_END`
  (`:22`). Action: `Net.req("unblock", {"userId": uid})`; on success toast
  `"تم إلغاء الحظر"` ("ok"); **on failure no toast at all** (`:20` only toasts
  on `rr.ok`); `_load()` runs unconditionally (`:21`). No `app.confirm()` before
  unblocking.
- Navigation in: `profile.gd:104` button "المحظورون" (`app.go("blocked")`,
  secondary); `settings.gd:93` link row "المحظورون" (`_link_row`,
  `app.go("blocked")`). Out: scaffold back only.
- Server calls: `blocks` (no payload, `:7`); `unblock` `{"userId": uid}` (`:19`).
  **Signals listened to:** none — no `on_evt`; list refreshes only via `_load()`
  after an unblock or on open. Response field: `r.data.blocked[]` with `id`,
  `display_name`, `player_tag` (`:11,15-16`).
- Validation: none (no input). Buttons: one per row — **"إلغاء الحظر"**.
- States: error label, empty label; **no loading state, no disabled state, no
  confirm dialog**.
- QA: open/back only — `qa.gd:61` visits `blocked` in the 8-screen loop (`:64`
  check). No functional check (no unblock exercised).
- Visual: no `UI.box()` call in this file (0 of 29); rows are `Screen.row_card()`;
  name right-aligned; button is `UI.btn` kind `"secondary"` (gold-on-dark
  gradient, `ui.gd:234-241`).

### 4.14 report — `client/scripts/screens/report.gd`, 38 lines
- Mockup/spec: **none** — no `report` mockup in `docs/v2/mockups/`; no report
  section in `SCREEN_SPECIFICATIONS.md`.
- Core path: scaffold defaults — back button present, no bottom nav.
  `_setup` (`report.gd:6-27`): title `"إبلاغ عن لاعب"` (`:7`); `uid =
  str(a.get("userId", ""))` (`:8`); header `UI.lbl("الإبلاغ عن: %s" %
  str(a.get("name", "")), 40, UI.GOLD_L, HORIZONTAL_ALIGNMENT_RIGHT, true)`
  (`:9`). Reason group: one shared `ButtonGroup.new()` (`:10`); 5 `CheckBox.new()`
  — `REASONS` (`:5`): `["إساءة في الدردشة", "غش أو تلاعب", "اسم أو صورة
  مسيئة", "إزعاج متكرر", "سبب آخر"]` — each `cb.text = rs`, `cb.button_group =
  grp`, `custom_minimum_size = Vector2(0, UI.TOUCH)` (144), font size 38,
  `toggled` → `reason = rs` when on (`:11-18`). **No default selection; `reason`
  starts `""` (`:2`).** Details: hand-built `TextEdit.new()` (`:19`), placeholder
  `"تفاصيل إضافية (اختياري)"` (`:20`), `custom_minimum_size = Vector2(0, 260)`
  (`:21`), styled with `UI.box(Color(0,0,0,0.45), 24, UI.GOLD, 2)` for `normal`
  (`:22`) and `UI.box(Color(0,0,0,0.55), 24, UI.GOLD_L, 3)` for `focus` (`:23`),
  `font_color = UI.IVORY` (`:24`) — **not** `UI.edit()` (which is `LineEdit`-only,
  `ui.gd:293-299`). Submit: `UI.btn("إرسال البلاغ", _send)` — default kind
  `primary`, default `min_h` 110 (`:26`). Footer note `UI.lbl("تصل البلاغات إلى
  مشرف اللعبة ويراجعها.", 28, UI.MUTED)` (`:27`). `_send()` (`:29-38`): **reason
  required** — `if reason == "": app.toast("اختر سبباً", "error"); return`
  (`:30-32`). `Net.req("report", {"userId": uid, "reason": reason, "details":
  details.text.substr(0, 500)})` (`:33`; details optional, hard-truncated to 500
  chars). On success toast `"تم إرسال البلاغ، شكراً"` ("ok") + `app.back()`
  (`:34-36`); on failure toast `r.error` (`:37-38`).
- Navigation in: only `friends.gd:125` (`app.go("report", {"userId": uid,
  "name": nm})`). Out: success → `app.back()` (`:36`); otherwise scaffold back.
- Server calls: `report` `{"userId": uid, "reason": reason, "details": <≤500
  chars>}` (`:33`). **Signals:** none — no `on_evt`.
- Validation: reason must be selected (`:30-32`); details optional, truncated at
  500 (`:33`); no validation of `uid` (defaults to `""` if missing, `:8`).
- Buttons: one — **"إرسال البلاغ"** → `_send()` (`:26`); plus 5 `CheckBox`
  reason options (not `UI.btn`, so no `Fx.tap()` on toggle — raw `CheckBox`
  with theme colours from `UI.make_theme`, `ui.gd:175-180`).
- States: **no loading, empty, error, or disabled states** in the code — only the
  reason-required toast. No success screen (toast + back).
- QA: **uncovered — verified.** `qa.gd` never opens `report` (not in loop `:61`,
  not in `nav_test` `:82`, nowhere else in `qa.gd`).
- Visual: `CheckBox` group (raw Godot controls, `ButtonGroup` for exclusivity)
  + hand-styled `TextEdit` (both `UI.box()` calls, `:22-23`); header label
  right-aligned bold gold-light; submit is default `UI.btn` primary.

### 4.15 profile — `client/scripts/screens/profile.gd`, 122 lines
- Mockup/spec: `docs/v2/mockups/11_profile.png`; spec §11 "Player Profile"
  (`SCREEN_SPECIFICATIONS.md:101-109`): avatar 92, name, 6-digit ID + copy
  button, level/XP card, 4 stats (matches, wins, losses, win %), last 2 matches.
  States: empty (no matches), name edit. «الإحصاءات من player_stats والمباريات
  من matches… معادلة المستوى مؤقتة. صورة الملف (رفع) غير معتمدة فلا تظهر أداة
  تعديل صورة.»
- Core path: `_init`: `nav_key="profile"`, `show_back=false` (`profile.gd:3-5`).
  `_setup()` (`:29`): title `"الملف الشخصي"`; hero `UI.vbox(8)`:
  `UI.avatar(displayName,200)`, name 58 pt `UI.IVORY` centred bold, tag button
  «المعرّف %s نسخ» (`:32-40`); `await Net.refresh_me()` with
  `is_instance_valid(body)` guards (`:43-45`); level/XP card: «%d / 250 خبرة»
  LEFT + «المستوى %d» RIGHT, `ProgressBar` 0–250, value `xp%250`, 26 px
  (`:46-65`); 4 stat tiles via `_tile()` (`:69-74`): matchesPlayed, wins, losses,
  win % (`"%d%%"` or `"—"` if played==0); «آخر المباريات» label (`:75`);
  `await Net.req("history")` (`:76`); if `hr.ok` use `hr.data.matches` else `[]`;
  empty → «لا توجد مباريات منتهية بعد.» (`:80-81`); else first 3 via
  `ms.slice(0,3)` (`:82`): result label «فوز»/«خسارة»/«انسحاب» (`WIN`/`QUIT`/
  other, `UI.GREEN`/`UI.RED`), mode «Block»/«Classic Draw», layout «فريقان»/
  «لاعبان», points «%d نقطة» LEFT (`:83-94`); «السجل الكامل»/«الإحصائيات» row
  (`:95-98`); «الاسم الظاهر» label + `name_edit` prefilled with `displayName`
  (`:99-102`); «حفظ الاسم», «المحظورون», «تسجيل الخروج» (`:103-105`). `_save()`
  (`:107-117`): strip, empty → toast «اكتب اسماً» error; else
  `req("profile:update")`, ok → `Net.user=r.data.user` + toast «تم حفظ الاسم»;
  else toast `r.error`. `_logout()` (`:119-122`):
  `app.confirm("تسجيل الخروج من هذا الجهاز؟")` → `await Net.logout()`,
  `reset_to("login")`.
- Navigation in: home «ملفي» (`home.gd:43`), bottom nav (`screen.gd:67,99`), QA
  loop. Out: `go("history")`, `go("stats")` (`:96-97`), `go("blocked")`
  (`:104`), `reset_to("login")` after logout (`:122`); bottom nav to
  home/friends/leaderboard/settings. Back: none (`show_back=false`); Android back
  = `back()` to previous screen (home if pushed from home).
- Server calls: `Net.refresh_me()` → `req("me")` (`:43`); `Net.req("history")`,
  no payload (`:76`); `Net.req("profile:update", {"displayName": n})` (`:112`);
  `Net.logout()` → POST `/auth/logout` (`:121`). No signal listened to.
- Validation: name must be non-empty after `strip_edges()` (`:108-111`);
  `UI.edit("الاسم", 30)` caps input at 30 chars (`:100`; `UI.edit(placeholder,
  max_len)` in `ui.gd:293`). No other rule (no min/max beyond that, no
  uniqueness check client-side).
- Buttons (5 + 5 nav): «المعرّف %s نسخ» (`:36-40`, secondary, h76, min
  `Vector2(520,UI.TOUCH)`, centred) → `DisplayServer.clipboard_set(playerTag)` +
  toast «تم نسخ المعرّف»; «السجل الكامل» → `go("history")`, «الإحصائيات» →
  `go("stats")` (secondary, h84); «حفظ الاسم» (`:103`, default primary) →
  `_save()`; «المحظورون» (secondary) → `go("blocked")`; «تسجيل الخروج»
  (`danger`) → `_logout()` with confirm dialog.
- States: loading — none (UI builds incrementally after two awaits; hero shows
  first, rest appears after `refresh_me`/`history`); empty — «لا توجد مباريات
  منتهية بعد.» (`:81`); error — toasts for empty name / failed save (`:110,117`);
  history failure silently yields empty list (`hr.ok` false → `[]`, `:80`). No
  disabled state.
- QA: `qa.gd:61-65` loop includes `"profile"`: `go("profile")`, 0.6 s,
  `ok(current_name()=="profile","screen profile opens")`, screenshot `s_profile`,
  `back()`. `nav_test` (`qa.gd:82-92`) checks the bottom-nav «حسابي» button exists
  and navigates to `profile`. No checks of copy/save/logout/history rendering.
- Visual: scaffolded; custom `_card()` (`profile.gd:7-15`) — raw `PanelContainer`
  + `MarginContainer`, hardcoded `UI.box(Color(0.12,0.10,0.07,0.95), 30,
  Color(0.84,0.63,0.24,0.3), 2)` (not a theme constant); `_tile()` (`:17-27`):
  value 50 pt `UI.GOLD_L` centred bold + caption 24 pt `UI.MUTED`,
  `AUTOWRAP_OFF`; XP `ProgressBar` with hardcoded background
  `UI.box(Color(0,0,0,0.6),13,Color(0.84,0.63,0.24,0.35),2)` and fill
  `UI.box(UI.GOLD_L,13)` (`:57-64`); `UI.avatar(…,200)`, `UI.edit`, `UI.btn`
  kinds `secondary`/`danger`/default `primary`; match rows via `_card(row,14)`
  (`:94`); **RIGHT-aligned labels:** «المستوى %d» (`:52`), result label (`:87`),
  mode/layout label (`:88`), «آخر المباريات» (`:75`), «الاسم الظاهر» (`:99`);
  **LEFT-aligned:** XP label (`:50`), points (`:89`). No `UI.card()`/`row_card()`
  use; no glyph icons (copy is text «نسخ»).

### 4.16 settings — `client/scripts/screens/settings.gd`, 96 lines
- Mockup/spec: `docs/v2/mockups/16_settings.png`; spec §16 "Settings"
  (`SCREEN_SPECIFICATIONS.md:146-152`): groups — sound & vibration (sound
  effects, **music**, vibration), gameplay (reduce motion, confirm exit), account
  (privacy, **delete account — temporary**, logout), version; states: on/off
  toggles; **"حذف الحساب غير مبني ويحتاج قراراً"**; pending decision: account
  deletion. **Mockup elements NOT in code:** no music toggle, no gameplay group
  (no reduce-motion, no confirm-exit), no delete-account, no logout. Account group
  has only Blocked + Privacy (see buttons).
- Core path: `_init()` (`:2-4`): `nav_key = "settings"`, `show_back = false`.
  `_setup()` (`:73-74`): title `"الإعدادات"`. Section `"الصوت والاهتزاز"` (`:75`,
  via `_section()` `:6-7` — 28 pt `UI.MUTED`, RIGHT) → group (`:76`, via
  `_group()` `:9-15`). Toggle rows via `_toggle_row()` (`:50-58`):
  `"المؤثرات الصوتية"` / `"نقر الأحجار والتنبيهات"`, initial `Fx.sound_on`, on
  change `Fx.sound_on = v; Fx.save(); Fx.play("click")` (`:77`);
  `"الاهتزاز"` / `"عند وضع الحجر ودورك"`, initial `Fx.haptic_on`, on change
  `Fx.haptic_on = v; Fx.save(); Fx.buzz(60)` (`:78`). Persistence is local
  `Fx.save()` (`fx.gd:38-40`, keys `s/sound`, `s/haptic`, `s/volume`). Volume
  slider (`:79-88`): label `"مستوى الصوت"` 32 pt muted RIGHT (`:80`);
  `HSlider.new()` (`:81`); `value_changed` → `Fx.volume = x; Fx.save()` (`:87`);
  `drag_ended` → `Fx.play("place")` (`:88`). Section `"الحساب"` (`:90`) → group
  (`:91`): link rows (see buttons). Footer labels (`:95-96`): `"الخادم: %s ·
  الإصدار %s"` (`Net.server`, `application/config/version`); free-server warning:
  `"الخادم المجاني قد ينام بعد دقائق من عدم الاستخدام وتُفقد الغرف المفتوحة عند
  إعادة تشغيله."`
- Navigation in: `home.gd:44` — `"الإعدادات"` → `app.go("settings")`; bottom nav
  (`screen.gd:67,95-99`). Out: bottom nav to home/friends/leaderboard/profile;
  `"المحظورون"` → `app.go("blocked")` (`:93`); `"الخصوصية والشروط"` → external
  browser `OS.shell_open(Net.server.trim_suffix("/") + "/privacy")` (`:94`). No
  scaffold back button (`show_back = false`, `:4`).
- Server calls: **no `Net.req` / `fetch` call in this file at all.** Only server
  touch is the privacy URL built from `Net.server` (`:94`) and the server/version
  footer (`:95`). All toggles/slider write local `Fx` state only (`Fx.save()`).
  No signal listened to (no `on_evt` override).
- Validation: no text validation (no text inputs). Only numeric bounds on the
  slider: `min_value = 0.1`, `max_value = 1.0`, `step = 0.05`, initial `Fx.volume`
  (`:82-85`).
- Buttons/controls: toggle `"المؤثرات الصوتية"` (custom switch) → sets
  `Fx.sound_on`, saves, plays `"click"` as feedback (`:77`); toggle `"الاهتزاز"`
  → sets `Fx.haptic_on`, saves, `Fx.buzz(60)` as feedback (`:78`); volume
  `HSlider` (`:81-88`) → sets `Fx.volume` live + saves; plays `"place"` on drag
  end; link `"المحظورون"` (flat button, RIGHT) → `go("blocked")` (`:93`); link
  `"الخصوصية والشروط"` (flat button, RIGHT) → opens `<server>/privacy` in
  external browser (`:94`); bottom-nav items.
- States: **loading / empty / error / disabled: none.** The screen is fully
  static and always renders the same controls; toggle states reflect persisted
  `Fx.sound_on`/`Fx.haptic_on`/`Fx.volume` (`fx.gd:6-8`, defaults `true/true/0.8`).
- QA: opens-only. `qa.gd:61-66`: opens loop only (`ok(current_name() ==
  "settings")`, screenshot `s_settings`). `nav_test` (`qa.gd:82-94`) also presses
  the settings nav button and checks `current_name() == "settings"`. **No
  assertion on toggle behaviour, slider, persistence, or links.**
- Visual: local helpers (not `UI` factories): `_section()` (`:6-7`); `_group()`
  (`:9-15`) — `PanelContainer` + hardcoded `UI.box(Color(0.12,0.10,0.07,0.95),
  30, Color(0.84,0.63,0.24,0.3), 2)` (`:11`); `_pad()` (`:17-24`, margins
  22/16); `_switch()` (`:26-48`) — raw `Button` with `toggle_mode = true`, min
  size `Vector2(120, 64)` (`:29`), off style `UI.box(Color(0.08,0.07,0.05,1), 32,
  Color(0.84,0.63,0.24,0.35), 2)` (`:31`), on style `UI.box(Color(0.12,0.42,0.30,
  1), 32, Color(0.30,0.68,0.48,0.8), 2)` (`:32`); `_toggle_row()` (`:50-58`);
  `_link_row()` (`:60-71`) — flat `Button`, 38 pt, `font_color UI.IVORY`,
  hover/pressed `UI.GOLD_L`, `alignment = HORIZONTAL_ALIGNMENT_RIGHT` (`:69`),
  `pressed` plays `Fx.tap()` then the callback (`:70`). **Text glyph as icon:**
  the switch knob is the literal glyph `"●"` (40 pt, muted when off,
  `UI.GOLD_L` when on, `:37,40-43`); its `alignment` flips RIGHT when on / LEFT
  when off (`:44-46`). No image icons. **Unstyled `HSlider`:** `HSlider.new()`
  (`:81`) has only `min/max/step/value/custom_minimum_size = Vector2(0, 56)`
  (`:82-86`) — **no theme/stylebox overrides at all**, unlike the fully styled
  switch and link rows; it renders with default Godot slider styling.
  **RIGHT-aligned labels:** section headers (`:7`), toggle title + subtitle
  (`:54-55`), volume label (`:80`), link buttons (`:69`). No `ProgressBar` in
  this file.

## 5. Shared components as they stand

### 5.1 `client/scripts/ui.gd`, 320 lines — `class_name UI extends RefCounted`
Identity comment (lines 4-6): "ذهبي ملكي على أخضر ملكي، خط IBM Plex Sans Arabic",
tokens per A1 (`VISUAL_IDENTITY §2 / mockups/A1_tokens.png`), "لا لون خارجها".
Token constants (lines 8-51): charcoal `BG950 #0D0C09`, `BG/BG900 #12110D`,
`BG850 #171410`, `PANEL_C #1D1912`, `PANEL2 #262017`, `SURFACE_INSET #0F0D0A`,
`SURFACE_DEEP #15120D`, `SURFACE_RAISED #221D15`; gold `GOLD100 #F6E3B4`,
`GOLD/GOLD400 #D6A13D`, `GOLD_L/GOLD300 #E9BD68`, `GOLD600 #8F6A24`; emerald
`EM400 #2A7A58`, `EM500 #3A7A5A`, `FELT/EM600 #1D5A41`, `EM700 #174B35`,
`FELT_D/EM800 #103624`, `EM900 #0A2418`; ivory `IVORY #F1E7D2`, `IVORY_D #D9C9A3`,
`TEXT_C #F5F0E7`; walnut `#6A4A2B/#4A3520/#2C1F12`; states `DANGER #C4533A`,
`DANGER_TEXT #E58A73`, `ONLINE #5CC78A`, `WARN #E0A53A`, `MUTED #A99D84`,
`LINE #55432C`, `LINE_SOFT #3A2F20`; legacy aliases `RED #C4553F`, `GREEN #4FAE7B`,
`PANEL Color(0.07,0.067,0.05,0.82)` (lines 39-51). `token_list()` (lines 53-69)
returns the same as a hex dictionary (note: `"mute": "#A99F8E"` there vs `MUTED
#A99D84` as a constant — a two-hex-digit discrepancy in the code itself).
Fonts: `IBMPlexSansArabic-Regular/Bold.ttf`, loaded in `make_theme()` (lines
147-148); theme default font size 38, Button font bold size 40, Button font
colour `Color("1a1408")` (lines 146-181).

| Function | Signature (`ui.gd`) | Renders |
|---|---|---|
| `token_list` | `() -> Dictionary` (53) | hex token map |
| `box` | `(bg: Color, radius := 28, border := Color(0,0,0,0), bw := 0) -> StyleBoxFlat` (71) | flat rounded box, content margins 28/28/18/18 |
| `grad_box` | `(top, bot: Color, radius := 28, border, bw := 0, bottom := Color(0,0,0,0)) -> StyleBoxTexture` (85) | 128×128 generated vertical gradient + top highlight (first 12%) + dark bottom strip (last 7%, 3dp) + border + rounded-corner alpha; cached in `_grad_cache` by key |
| `panel_box` | `(radius := 32, border := LINE_SOFT, bw := 2) -> StyleBoxTexture` (143) | `grad_box(PANEL2, PANEL_C, …)` dark panel |
| `make_theme` | `() -> Theme` (146) | full app `Theme`: gold-gradient Buttons (normal/hover/pressed/disabled), `LineEdit` dark+gold, `PanelContainer`/`PopupPanel`/`AcceptDialog` panels, `CheckBox`/`CheckButton` colours |
| `lbl` | `(text, size := 38, color := IVORY, align := CENTER, bold := false) -> Label` (182) | label, word-smart autowrap, optional bold font |
| `hit_wrap` | `(inner: Button) -> Control` (197) | wraps a small control in a full `TOUCH`-sized `CenterContainer`, click toggles `button_pressed` |
| `_bind_press` | `(b: Button)` (211) | press animation (see below) |
| `btn` | `(text, cb: Callable, kind := "primary", min_h := 110) -> Button` (224) | button; kinds `primary` (theme default gold gradient), `secondary` (dark gradient, gold border 3, `GOLD_L` text), `ivory`, `danger` |
| `chip` | `(text, size := 28) -> PanelContainer` (258) | small badge, `box(Color(GOLD,0.12), 18, Color(GOLD,0.45), 2)`, gold bold text, no wrap |
| `card` | `() -> PanelContainer` (266) | bare expanding `PanelContainer` (theme panel style applies) |
| `vbox` / `hbox` | `(sep := 20) / (sep := 16)` (271/277) | expanding `VBox/HBoxContainer` with separation override |
| `spacer` | `(h := 20) -> Control` (283) | empty control of height `h` |
| `clear` | `(n: Node)` (288) | removes + `queue_free()`s all children |
| `edit` | `(placeholder, max_len := 40) -> LineEdit` (293) | `LineEdit`, min height `TOUCH`, expanding |
| `initials` | `(name) -> String` (301) | first character or `"؟"` |
| `avatar` | `(name, size := 96, bg := FELT, border := GOLD) -> Control` (305) | circular (`box(bg, size/2, border, 3)`, zero content margins) panel with first-letter label at `size*0.5`, gold-light, bold, centred |

Constants: `TOUCH := 144.0` (line 194) — comment: "الحد الأدنى لمنطقة اللمس:
48dp عند عرض 360dp (الوحدات الافتراضية: العرض 1080) = 144 وحدة", i.e.
3 units = 1dp.
**Press behaviour (`_bind_press`, `ui.gd:211-222` + `btn` line 229):** every
`UI.btn` gets `pressed → Fx.tap(); cb.call()`; on `button_down`: tween in
parallel `scale → Vector2(0.97, 0.97)` over **0.09 s (90 ms)** and `position:y +
2.0` over 0.09 s (base position saved in meta `press_base_pos`); on `button_up`:
scale back to `Vector2.ONE` and position back to base over **0.12 s**.
`pivot_offset` is set to `size/2` on `resized`. Comment lines 209-210 notes the
2-unit offset was added in T3/V5 (previously scale-only). `btn` also forces
`custom_minimum_size = Vector2(TOUCH, maxf(min_h, TOUCH))` (line 227) — so
`min_h` values 80/90/100 in the screens are all floored to 144 unless the
caller overrides afterwards (friends add-button 220×100, dm send 230×100,
blocked unblock 300×90 all do).

### 5.2 `client/scripts/action_icon.gd`, 54 lines — `class_name ActionIcon extends Control`
Programmatically drawn filled-gold action icons, no external assets (comment
lines 3-4). Default `kind = "chat"`, `col = Color("e9bd68")`,
`custom_minimum_size = Vector2(64, 64)`, mouse ignored (`_init`, lines 8-11);
`_draw()` (lines 13-54) centres on `size/2`, scales by `minf(size.x,size.y)/44`.
**All 5 kinds supported:** `mic` (filled mic body + arc + stand/base, lines
17-23), `chat` (filled bubble + tail + two dark lines, lines 24-35), `emoji`
(filled face + two eyes + smile arc, lines 36-42), `draw` (down-arrow into a
tray, lines 43-50), `pass` (right-arrow over a line, lines 51-54). Used by match
action buttons (`match.gd:431` area); **not** used by any of the 16 screens, and
**not** used by the bottom nav (that uses `NavIcon`).

### 5.3 `client/scripts/fx.gd`, 81 lines — sound/vibration (A6 freeze list)
Setup (`_ready`, lines 16-35): settings from `user://settings.cfg` (`sound`,
`haptic`, `volume`, defaults true/true/0.8); 4-player `AudioStreamPlayer` pool;
streams loaded from `res://audio/` (CC0 Kenney, licences in
`res://audio/LICENCES.md`): `click`, `pickup`, `place`, `win`, `lose` are
distinct files; **aliases: `draw` = `pickup`, `turn`/`error`/`msg` = `click`**
(lines 27-34). `play(name)` (lines 43-55): no-op if `sound_on` false or unknown
name; increments `play_counts[name]`; plays on first idle player at
`linear_to_db(maxf(volume, 0.01))`. `buzz(ms := 30)` (lines 75-77):
`Input.vibrate_handheld(ms)` if `haptic_on`. `tap()` (lines 79-81):
`play("click")` + `buzz(15)`. `save()` (lines 36-41) persists settings.
**`play_result(win, key)` dedup (lines 61-69) — freeze this:** returns `false`
(no sound, no buzz) if `key == ""` or `key == _result_key`; otherwise sets
`_result_key = key`, `result_plays += 1`, plays `"win"` if win else `"lose"`,
buzzes **120 ms (win) / 60 ms (lose)**, returns `true`.
`reset_result_sound()` (lines 71-73) clears `_result_key`/`result_plays` —
comment: test-only, "لا يُستدعى من كود اللعب". Callers: `match.gd:606`
`Fx.play_result(win, _result_sound_key())` (sole owner per comment
`match.gd:604-605`); `result.gd:66` `Fx.play_result(win,
str(Net.lobby.get("code","")) + "|" + str(Net.last_result))` — same key by
construction, so the second call is suppressed (comment `result.gd:38-41,65`).

**Every `Fx` trigger site in the code (exhaustive grep of `client/scripts/` +
`client/qa/`):**

| Event | Trigger site |
|---|---|
| `tap()` = `click` + buzz 15 | **Every `UI.btn`** via `ui.gd:229` (`pressed → Fx.tap(); cb.call()`) — covers all buttons in the 16 screens; `screen.gd:94` bottom-nav buttons; `match.gd:431` action buttons; `create_room.gd:59,111,155` option/toggle buttons; `settings.gd:70` link rows |
| `tap()` (direct) | `match.gd:506` `_tap_tile` |
| `play("click")` | `settings.gd:77` toggling sound on (after save); via `tap()` everywhere above |
| `play("turn")` (= click sound) | `match.gd:403` my-turn change (with `Fx.buzz(40)`, line 404); `main.gd:138` on `room:invite` event |
| `play("pickup")` | `match.gd:520` selecting a playable tile |
| `play("place")` | `match.gd:534` successful `match:play` (with `Fx.buzz(25)`, line 535); `settings.gd:88` volume-slider `drag_ended` |
| `play("draw")` (= pickup sound) | `match.gd:627` successful `match:draw` |
| `play("msg")` (= click sound) | `dm.gd:62` incoming `chat:dm` from current peer; `match.gd:683` `chat:message` in match; `lobby.gd:180` `chat:message` in lobby; `main.gd:117` any non-error `toast()` (so also every `toast(…, "ok"/"info")` in the 16 screens) |
| `play("error")` (= click sound) | `main.gd:115` any `toast(…, "error")` |
| `play_result(win, key)` | `match.gd:606` (end overlay); `result.gd:66` (result screen, dedup-suppressed if overlay already played) |
| `buzz(60)` | `settings.gd:78` toggling haptics on |
| `buzz(40)` / `buzz(25)` | `match.gd:404` / `match.gd:535` (see above) |
| (no direct call) | `friends.gd`, `blocked.gd`, `report.gd` contain **no** direct `Fx.*` call — their only sounds are via `UI.btn` → `tap()` and `main.gd` toast sounds |

### 5.4 QA coverage as it stands (`client/qa/qa.gd`, 230 lines)
Real-client-vs-real-server runner (`FG_SERVER`/`FG_TOKEN`, `godot --path client
qa/qa.tscn`). `ok()` (lines 7-13) increments `checks`, prints PASS/FAIL.
**29 `ok()` call sites** in the file; runtime total is **82 checks**, derived as:
splash→home 1 + online 1 (`qa.gd:57,60`) + 8 screen-opens (`qa.gd:61-64`) +
nav-test 5×2=10 (`qa.gd:82-91`) + reconnect-test 10 (`qa.gd:106-133`) +
`play_combo` 13×4 combos=52 (`qa.gd:151-230`, incl. `_check_result` 4 per combo)
= **2+8+10+10+52 = 82**.
**Screens visited:** `run()` loop (`qa.gd:61`): `profile, stats, history,
settings, blocked, friends, join, create` (open + back only, line 64); `nav_test`
(`qa.gd:82`): `friends, leaderboard, profile, settings, home` (button-exists +
navigate); plus `splash`/`home` (lines 57-60), `login` (line 76-79),
`lobby`/`match`/`result` via `play_combo` and `reconnect_test`. **Never visited
by `qa.gd`: `dm` and `report` only** (of the 17 routes) — verified: no
`dm`/`report` string occurs in `qa.gd`; `leaderboard` is visited only via
nav-test. Note: `client/qa/touch.gd:112` visits a wider list (incl. leaderboard,
login), but that is a different file, not `qa.gd`.

## 6. Cross-cutting counts and known defects (W0 baseline)

- `UI.box()` flat calls in screens: **29 total across 13 of 17 files**; 0 in
  `blocked.gd`, `login.gd`, `result.gd`, `splash.gd`. Per-file: `create_room.gd`
  8, `profile.gd` 3, `settings.gd` 3, `history.gd` 2, `join_room.gd` 2,
  `lobby.gd` 2, `match.gd` 2, `report.gd` 2, `dm.gd` 1, `friends.gd` 1,
  `home.gd` 1, `leaderboard.gd` 1, `stats.gd` 1. (27 of the 29 are in the 16
  in-scope screens; the other 2 are in `match.gd`.)
- `HORIZONTAL_ALIGNMENT_RIGHT` labels: **51 across the codebase** (per earlier
  proposal count; spot-verified per screen in §4 above).
- Local variants to be unified in W1 (B2): two local toggle switches
  (`create_room.gd:139-156`, `settings.gd:26-51`); two local segmented controls
  (`create_room.gd:41-83` `_seg` + `_target_chips`); local `_chip` in lobby
  (`lobby.gd:20-35`) vs `UI.chip()`; three local card helpers
  (`friends.gd:_panel`, `profile.gd:_card`, `lobby.gd:_seat_card`); text glyphs
  as icons (`home.gd:33-35` `"+"`, `"#"`, `"♟"`; `create_room.gd:124,147`;
  `lobby.gd:46`; `settings.gd:37` `"●"`); unstyled `ProgressBar` in stats
  (`stats.gd:37-42`) vs styled in profile (`profile.gd:57-61`); unstyled
  `HSlider` in settings (`settings.gd:83-91`).
- **Known sub-48dp defects (must be fixed in W4/W6, verified from code):**
  lobby copy button 190×84 units = 28dp (`lobby.gd:112-114`); lobby kick button
  height 64 units = 21dp (`lobby.gd:65-68`); join room-row join button 190×84 =
  28dp (`join_room.gd:96-98`); blocked unblock button 300×90 units = 30dp
  (`blocked.gd:18-23`). All four were overridden below the `UI.btn` 144-unit
  floor by an explicit `custom_minimum_size` after the call.
- Screens with **no mockup and no spec section** (5): history, stats, dm,
  blocked, report (Q1 in the plan).
- Screens **uncovered by `qa.gd`**: dm, report (never visited); join_room,
  history, stats, settings, blocked, friends, leaderboard covered only as
  open/nav (no functional checks).

## 7. Gaps / discrepancies found (read-only observations, no fixes applied)

1. Splash fake progress bar vs spec §1 «تقدم حقيقي فقط» (§4.1).
2. Login missing Google logo + spinner + banned-account dialog vs spec §2 (§4.2).
3. Home missing XP bar, bell, friends strip, last match, skeletons vs spec §3;
   spec's «ضد البوتات» tile is «الأصدقاء» instead (§4.3).
4. Create_room: no empty-name error (defaults to "غرفة") and no
   disabled-during-send or sound toggle despite spec §6 (§4.4).
5. Join_room validates code length ≥4, not 6, despite the "6 خانات" label;
   spec's 6 separate LTR slots are one `LineEdit` (§4.5).
6. Lobby has no `room:kicked` handling and no add-bot/mic/free-chat controls
   despite spec §8; renders nothing when `Net.lobby` is empty (§4.6).
7. Result renders crown unconditionally even on loss (spec: loss has no crown);
   no XP/level row at all (§4.7).
8. History error state has no retry button (leaderboard does, `leaderboard.gd:18`).
9. Leaderboard trusts server order entirely; no client-side sort or D-16
   verification in `qa.gd` (§4.10).
10. Settings' volume `HSlider` is the only unstyled slider; settings also lacks
    the spec's music/gameplay/logout/delete-account controls (§4.16).
11. Spec §12's "رابط المحظورين" is not implemented in `friends.gd`; blocked is
    reached only from profile/settings (§4.11).
12. `friends.gd:140-141` `_rank()` is dead code (never called); `lobby.gd:14-16`
    `_team_text()` is a dead stub; lobby bot emoji is guarded by `if false`.
13. Blocked-user field naming differs: `display_name`/`player_tag`
    (`blocked.gd:16`) vs `displayName`/`playerTag` (`friends.gd:85,94`).
14. `dm.gd:7` uses direct `a.userId` (no `.get` fallback); `report.gd:8` uses
    `.get("userId", "")`.
15. `blocked.gd:20` toasts only on unblock success — a failed unblock is silent
    (but still reloads).
16. `ui.gd` token map vs constants: `"mute": "#A99F8E"` in `token_list()` (line 68)
    vs `MUTED #A99D84` constant (line 46).
17. Profile shows last **3** matches vs §11's «آخر مباراتين» (§4.15).
18. Stats XP: `xp % 250` is hardcoded in `stats.gd`/`profile.gd` and the XP
    formula is documented as temporary — visual only, no formula change (Q14).

## 8. What W0 did NOT do

- No screen file, `ui.gd`, `fx.gd`, `screen.gd`, `main.gd`, or any functional code
  was edited. The only file added is this document.
- No screenshots were captured in W0. The judge's W0 scope is "rollback point +
  inventory of the 16 screens (functions/navigation/files/tests)" — the 48
  baseline (before) screenshots belong to the plan's W0 evidence step as defined
  in `PHASE3_PLAN.md` (captured per screen unit as before/after pairs, and in
  full in W9), not to this inventory unit.
- No emulator/APK/real-device work (unchanged from the W9 addendum).

## 9. W0 commit

- One commit on branch `friends-group` above `phase2-accepted`, message:
  "W0: Phase 3 rollback verification + 16-screen inventory (no screen changes)".
- Files in the commit: `docs/phase3/W0_INVENTORY.md` only.
- `phase2-accepted` still points at `0f2d6df` after the commit (verified below).
