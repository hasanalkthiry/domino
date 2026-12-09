# W0 verification materials — Phase 3 pre-W1 (for Instinct's independent check)

Date of this verification run: **2026-12-09** (new Muse account, after account
migration). Executor: Muse. Verifier: Instinct (independent — these materials
are the evidence, not the verdict).
Handover bundle: `fg-handover-newacc.tar.gz`, 151,302,780 bytes,
SHA-256 `c58d4648fdb91f63ae8d2cd144ad71bc6c2a77be39242299152b7b7e80f5f46f` —
**recomputed after download on this machine and matching the announced value
exactly.**

## 1. Tag and commit proof (actual `git` output, hooks disabled)

Commands (repo root, `git -c core.hooksPath=/dev/null …`):

```
git log --oneline --decorate -8
git rev-parse phase2-accepted            # -> 69218c215facea115e4efc6345fcab46a13f92dd (annotated tag object)
git rev-parse 'phase2-accepted^{commit}' # -> 0f2d6dff69cdf554789485ed9cf8b3426d955e7f
git rev-parse HEAD                       # -> 80813a4b145bee904697bbd2f00c8544821ac84d (at verification start)
git diff 0f2d6df 80813a4 --shortstat     # -> 1 file changed, 1233 insertions(+)
git diff 0f2d6df 80813a4 --stat          # -> docs/phase3/W0_INVENTORY.md | 1233 ++++
wc -l docs/phase3/W0_INVENTORY.md        # -> 1233
git status --porcelain                   # -> (empty — clean at verification start)
```

Log (top): `80813a4 (HEAD) W0 (handover recreation)…` directly on
`0f2d6df (tag: phase2-accepted, tag: phase2-corrections-t1-t8) T8: …`.
The tag annotation itself records the Phase 2 baseline (server 99/99,
QA 82/82, buttons 10/10, result sound 18/18).

**Conclusion:** the tag, the baseline commit, and the W0 recreation commit are
exactly as described in the handover README. No unintended changes were
present in the tree when verification started.

## 2. Commits added by this pre-W1 step (docs only, no code, no server)

- `9d4f04a` — Phase 3 pre-W1: judge's 7 mandatory plan amendments (M1–M7)
  applied in `docs/phase3/PHASE3_PLAN_W0-W9.md` (new in-repo copy of the plan);
  Q1–Q14 + P3-01…P3-18 recorded in `docs/v2/DECISION_LOG.md` with **P3-12
  corrected: no podium, no tabs — list-only leaderboard (Q3/D-16)**.
  2 files changed, 876 insertions(+).
- The commit containing this file (`W0_VERIFICATION.md` + the logs under
  `docs/phase3/evidence/w0-verification/`) is its direct child; its hash is in
  the delivery message and in `git log` for this file.

Server diff across the whole pre-W1 step: **zero** (docs/phase3 + docs/v2
only). No push to GitHub/Render or anywhere else. W1 was **not** started. The
accepted match screen was not touched.

## 3. Baseline re-runs — actual numbers from this machine (2026-12-09)

Environment: this VM had **no Godot installed** (the old account's
`~/workspace/tools/godot-4.3/` did not migrate). The official build was
downloaded from the Godot GitHub release and verified:
`Godot_v4.3-stable_linux.x86_64.zip` (50,276,070 bytes, HTTP 200),
binary `--version` → **`4.3.stable.official.77dcf97d8`** — identical to the W0
baseline build string. Client runs under `xvfb-run -a` + llvmpipe, GL
Compatibility, exactly as in W0. Full logs: `evidence/w0-verification/`.

| Suite | Command | Actual result |
|---|---|---|
| Godot import (run FIRST, before any QA scene) | `xvfb-run -a godot --headless --path client --import` | **exit 0**, ~10 s, banner only — no errors/warnings of substance (`import.log`). Created only the git-ignored `client/.godot/`; no tracked file modified |
| Server | `cd server && npm test` (vitest run) | **Run 1: 99/99 — Test Files 7 passed (7), Tests 99 passed (99)**, exit 0, vitest duration 65.17 s (`server-run1.log`). Stopped after Run 1 per the stop-early rule |
| Client full QA | `FG_SERVER=http://127.0.0.1:8787 FG_TOKEN=<test-login> xvfb-run -a godot --path client qa/qa.tscn` (dev server `npx tsx test/devserver.ts`, PGlite in-memory, `DEV SERVER ON 8787`) | **`QA SUMMARY checks=82 fails=0`**, exit 0, wall ~343 s (`qa.log`); PASS/FAIL line counts in the log: 82 / 0 |
| Draw/pass 4-state ("buttons 10/10") | same env, `qa/action_states.tscn` | **`ACTION_STATES SUMMARY checks=10 fails=0`**, exit 0, ~3 s (`action_states.log`) |
| Result sound | same env, `qa/result_sound.tscn` | **`RESULT_SOUND SUMMARY checks=18 fails=0`**, exit 0, ~4 s (`result_sound.log`) |

The 10/10 suite is `action_states.tscn`, per `W0_INVENTORY.md` §2 — not
`button_states.tscn` (a different suite; not run, see §5).

### The known flake — `src/game-engine/match.test.ts:56`
- **In this verification: the flake did NOT occur.** Run 1 was green 99/99
  with `match.test.ts` passing inside the suite (34 tests). No test was
  modified, dropped, or re-run selectively.
- Historical record (from `W0_INVENTORY.md` §2, W0 on the old account): the
  same full suite produced 98/99 twice with the single failure at
  `match.test.ts:56` (starter-seat assertion, timing/order-dependent under
  load), the file alone passed 34/34, and later full runs were 99/99. That
  record is carried forward unchanged; this run neither confirms nor erases
  the flake — it simply did not trigger on Run 1 here.
- Because the trigger condition never occurred, the standalone single-file
  rerun (`npx vitest run src/game-engine/match.test.ts`) was **not run** in
  this verification (see §5).

### Warnings observed in the passing baseline logs (recorded, not hidden)
- All Godot suites: V-Sync warning; ALSA "cannot find card '0'" → dummy audio
  driver (this VM has no audio device — the sound suite verifies play/dedup
  **counts and logic**, not audible playback).
- `qa.log` / `result_sound.log`: `ObjectDB instances leaked at exit`;
  result_sound also `4 resources still in use at exit`.
- `action_states.log`: 28× `ERROR: Condition "!p_font.is_valid()" is true.
  at: add_theme_font_override`; `result_sound.log`: 22× the same.
- `result_sound.log`: 5× `SCRIPT ERROR: Invalid assignment … 'text' … Nil …
  at: _process (res://scripts/screens/match.gd:649)`, interleaved with PASS
  lines; the suite still finished 18/0, exit 0.
These exist in the accepted baseline as re-run here; no code was changed in
this step (per the pre-W1 constraints), and they are flagged here for
Instinct's judgement rather than silently normalised.

## 4. Match reference captures
The Phase 2 match evidence shipped in the bundle is present in-repo under
`docs/phase2/evidence/` (w0-baseline, t1-t8, w8, w9 — incl. match start/mid/
result captures). The Phase 3 A1 gate's dedicated reference set
(`docs/phase3/evidence/match-reference/`) is created in W1 per the amended
plan §1; it does not exist yet, by design (W1 not started).

## 5. Explicit NOT-tested list (this verification)
- Server runs 2–4: not run (stop-early after Run 1 = 99/99).
- Standalone `match.test.ts`: not run (flake trigger never occurred; its 34
  tests passed inside the full suite).
- `button_states.tscn`: not run (not the W0 10/10 suite).
- Audible sound quality / win-lose audio mood: not tested (no audio device;
  dummy driver).
- Android emulator, APK, real device, FPS (≥55), memory (P3/P5): not tested —
  out of Phase 3 evidence scope per Q11, and not proven by anything here.
- Real Google OAuth: not run (test-login used, per the dev-server design).
- Two-device match: not run.
- W1 and every later unit: not started.
