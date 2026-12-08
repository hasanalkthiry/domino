# W0 — Baseline (Phase 2, 2026-12-08)

## Handover archive — preservation and SHA-256 (Amendment 1, Decision 4)
- Original archive preserved unmodified at `~/workspace/friends-group-delivery/original/fg-handover.tar.gz`
  (copied from `/tmp/fg-handover.tar.gz`, itself rejoined from the two uploaded parts).
- SHA-256 (archive): `9565b4909c19e6666e8cf56af6013d51ebeeb8cf6a1e429a58706267a925a822`
- Part 00 SHA-256: `e56c9353c3c5f3f20146cd7cc2c9ffd33cbd9088c1192a59d2e509f6c3d80863`
- Part 01 SHA-256: `ab2d5cf9158d3f20f0f17893eaa76af678d718a07e281d76689ee938422a2e16`
- All three hashes were re-verified on 2026-12-08 and match the values recorded in Phase 1.

## New git root — limits (Decision 4)
- The handover archive contained **no `.git` directory** (166 files, 36 MB). There is therefore no
  original commit history, no original `b05491e` object, and no diff against it to preserve.
- This repository is a **new git root**: branch `friends-group`, first commit = snapshot of the
  handover as received, tag `handover-b05491e` is a **new delivery tag**, explicitly NOT a
  restoration of the original commit `b05491e`. Any commit hash in this repo is new and must
  not be quoted as the original project's hash.
- Return rule: code is returned as an archive containing this full `.git` (one commit per
  work unit W0–W9). No GitHub push.

## Environment (W0)
- Godot: `4.3.stable.official.77dcf97d8` (official Linux x86_64, `~/workspace/tools/godot-4.3/`),
  SHA-256 of the zip `7de56444b130b10af84d19c7e0cf63cf9e9937ee4ba94364c3b7dd114253ca21`.
- Export templates: `Godot_v4.3-stable_export_templates.tpz`, SHA-256
  `f5f10dbaf56a7908349e64b94ea8c2c93c2cc11fb1014c9565b68a2bb437b922`,
  installed at `~/.local/share/godot/export_templates/4.3.stable/templates/`
  (android_debug.apk / android_release.apk present).
- Host VM: 4 CPUs, 7.8 GB RAM, Xvfb available. No `java` / `sdkmanager` / `emulator` / `adb`
  found at W0 start; Android SDK + emulator feasibility is being tested separately and its
  exact result is recorded in the W8 evidence (see `docs/phase2/W8_EVIDENCE.md`).
  Reference device for performance: Snapdragon 778G / 8 GB / Android 13 (or equivalent emulator).
- Node v24.22.1, npm 10.9.4. Server deps installed with `npm install` (server/package.json,
  Node >= 20). Server is **not modified** in Phase 2.

## Server baseline tests (Amendment 2)
- Run command (from `server/`): `npm install` then `npm test` (= `vitest run`).
- Full verbose list: `/tmp/server-test-verbose.txt` (run 2026-12-08) and the per-test names
  in `docs/phase2/server-test-list.txt`.
- Counts by file (99 tests total, 7 files):
  - `src/game-engine/match.test.ts`: 34
  - `src/game-engine/rules.test.ts`: 29
  - `test/e2e.test.ts`: 14
  - `src/rooms/rooms.test.ts`: 11
  - `src/bots/bot.test.ts`: 7
  - `test/restore.test.ts`: 3
  - `test/render-sim.test.ts`: 1
- Result of the full run on 2026-12-08: **98 passed, 1 failed** — the single failure was
  `test/render-sim.test.ts` ("server start timeout", `test/render-sim.test.ts:43`).
  Re-running that file alone (`npx vitest run test/render-sim.test.ts`) passed: **1 passed**.
  The failure is a flake under load (the 1 GB export-template download was running in
  parallel during the full run), not a code failure. No test was dropped: the 99 tests are
  all present and named in the list above.
- Why 88 (brief) vs 99: the brief's "88" predates the Phase 1 rewrite. `docs/TEST_REPORT.md`
  (old baseline) records 46 server tests; `docs/v2/PHASE1_STATUS.md` records 86 (75 + 11 e2e)
  after the rewrite. The current suite is 99 because the rewrite added property tests
  (2000 distributions, 150 simulated matches per combination), the restore suite (3) and the
  render-sim suite (1), on top of the engine/rules/rooms/bots/e2e suites. Nothing was removed
  to reach 99; the count grew by adding suites.

## Client baseline (before any Phase 2 code change)
- Baseline Godot QA run: `qa/qa.gd` against the local dev server (`test/devserver.ts`,
  PGlite in-memory, `FG_SERVER=http://127.0.0.1:8787`, test-login token), run under
  `xvfb-run` on llvmpipe (Mesa 25.2.8, OpenGL 4.5 Core). Command:
  `xvfb-run -a <godot-4.3> --path client qa/qa.tscn`. Godot import
  (`--headless --path client --import`) must run first — without it `qa.gd` fails to load
  with `Could not find type "Screen"` and the run idles forever (observed in the first
  attempt, killed after ~7 min with 0 shots).
- Result: **QA SUMMARY checks=74 fails=1** (73 PASS, 1 FAIL, 42 screenshots, ~349 s).
  The single failure is `FAIL match ended -> result screen (draw_4, moves=16)`: the QA
  loop's 100 s limit expired before the 4-player draw match ended under llvmpipe, but the
  following checks passed (`result has 4 players`, `2 WIN + 2 LOSS`), so the match did end
  and the result screen did appear — a harness timing flake under slow software rendering,
  not a game bug. All other combos (draw_2, block_2, draw_4) passed end-to-end.
- Baseline match screenshots: `docs/phase2/evidence/w0-baseline/` (6 key shots in-repo;
  full 42-shot set in the delivery folder `evidence/w0-baseline/`). The match-start shot
  visibly confirms the baseline gaps: the toast overlaps the top bar/exit button, the
  board is flat dark green with a thin brown border and mostly empty, and the hand tiles
  sit on a plain background.
- Known baseline gaps (verified in Phase 1, re-confirmed here): board flat
  `UI.box(FELT_D,40,Color("6b4423"),16)` in `match.gd:56-60`; felt asset only as full-screen
  background under a 0.55 shade in `screen.gd`; no wood asset; `ui.gd` 9 colour tokens;
  3 tweens in the whole app; `fx.gd` generated tones; pip 6 red in `tile_view.gd`.
