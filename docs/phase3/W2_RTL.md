# W2 — RTL fix (B1) with pixel proof (A4 matrix R1–R10 × 3 sizes)

Date: 2026-12-09. Base: W1 commit `28c78a2`. Server diff vs `0f2d6df`: **zero**.
This commit also carries the judge's W1-acceptance records in
`docs/v2/DECISION_LOG.md` (W1-A3-button-timing PASS; W1-A3-button-timing-match
NOT PROVEN), added before W2 started.

Environment (all runs): Godot `4.3.stable.official.77dcf97d8`, Linux,
`xvfb-run -a` + llvmpipe, GL Compatibility, dev server on `127.0.0.1:8787`
(test-login), probe `client/qa/label_probe.tscn` under the **real RTL root**
(`main.tscn`; `main.gd` sets `layout_direction = LAYOUT_DIRECTION_RTL`).

## 1. Root cause — CONFIRMED by probe (not a hypothesis)

**Godot 4.3's `Label` interprets `horizontal_alignment` relative to the
label's resolved `layout_direction`. Under the app's RTL root, RIGHT renders
at the visual LEFT and LEFT at the visual RIGHT; CENTER is unaffected.**
`UI.lbl()` was not doing anything wrong per se — every raw `Label` behaves
identically. The defect is the engine's direction-relative alignment
combined with the app's RTL root.

Pre-fix discriminator measurements (baseline run, 1080×1920, same Arabic
string, full-width labels, rect 68..1012; full log
`evidence/w2/logs/probe-baseline-1080.log`, shots `evidence/w2/baseline/`):

| Variant | Setting | Text cols | gap_left | gap_right | Anchored |
|---|---|---|---|---|---|
| A production `UI.lbl` | align=RIGHT, inherited | 69..503 | 1 | **509** | LEFT ✗ |
| B production `UI.lbl` | align=LEFT, inherited | 577..1011 | 509 | 1 | RIGHT (mirrored) |
| C production `UI.lbl` | align=CENTER, inherited | 323..757 | 255 | 255 | CENTER ✓ |
| D raw Label | RIGHT + `layout_direction=LTR` | 577..1011 | 509 | 1 | RIGHT ✓ |
| E raw Label | RIGHT + LTR + `text_direction=RTL` | 577..1011 | 509 | 1 | RIGHT ✓ |
| F raw Label | RIGHT + `layout_direction=LOCALE` | 577..1011 | 509 | 1 | RIGHT ✓ |
| G raw Label | RIGHT + `text_direction=LTR` only | 69..503 | 1 | 509 | LEFT ✗ |
| H raw Label | RIGHT, inherited (no factory) | 69..503 | 1 | 509 | LEFT ✗ |
| I production `UI.lbl` | RIGHT inside an **LTR container** | 577..1011 | 509 | 1 | RIGHT ✓ |
| J production `UI.lbl` | RIGHT, shrink-wrapped (rect 460, text 436) | 553..987 | 1 | 25 | LEFT ✗ |

Discriminator conclusions:
- H == A ⇒ the mirroring is **engine behaviour**, not a factory artefact.
- D/E fix it, G does not ⇒ the mirroring keys off **`layout_direction`**,
  not off `text_direction`/shaping.
- I ⇒ labels under explicitly-LTR subtrees (match `stock_box`, overlay,
  hand flow; stats grid) were **never mirrored** — so a global RIGHT↔LEFT
  value swap (the plan's initial candidate) would have *broken* those
  while fixing the root ones. The swap was therefore **rejected on
  evidence**, not on preference.
- J + A's full-width rect (944) ⇒ mechanism (ii) (shrink-wrap making
  alignment moot) is **not** the cause: labels do expand, alignment does
  apply — mirrored.
- Bidi integrity of the proven-correct variant (E): shaping the R2 string
  `"الغرفة ABC123"` with an RTL paragraph yields visual start-index sequence
  `[7,8,9,10,11,12, 6, 5,4,3,2,1,0]` — the Latin run stays LTR and sits
  after the Arabic run; R3's digit runs `[8,9]` and `[13,14,15]` stay
  ascending. E preserves this because its paragraph direction remains RTL.

**LineEdit is NOT affected** (baseline R5 PASS before any fix:
placeholder gap 3, typed gap 1, caret at the text-area right edge):
`LineEdit` anchors RTL text by the text's own direction, not by the
alignment-mirroring that hits `Label`. `UI.edit()` was therefore left
untouched.

## 2. The fix (central, in `UI.lbl()` only)

`client/scripts/ui.gd`, `UI.lbl()` — the only production-code change in W2
(plus a comment refresh above `section_label`, which delegates to `lbl()`
and inherits the fix):

- New trailing parameter `legacy_dir := false` (the Q13 opt-out hook;
  **not used at any call site**).
- Unless `legacy_dir`, the created label gets:
  `layout_direction = Control.LAYOUT_DIRECTION_LTR` and
  `text_direction = Control.TEXT_DIRECTION_RTL`.
- Nothing else changes: the `horizontal_alignment` property keeps the
  authored value (RIGHT stays RIGHT — W1's components property check is
  unaffected), sizes/colours/autowrap are byte-identical.

Why this matches the proven cause: it removes the mirroring exactly where
the probe proved it lives (the label's own resolved `layout_direction`),
for every ancestor context uniformly (variant I contexts are already LTR,
so they are unchanged), while `text_direction=RTL` keeps the paragraph
base direction Arabic-first, preserving R2/R3 ordering. Post-fix proof:
production R2 renders **pixel-identical** to the proven variant E at
1080×1920 (`blk_vs_E=0`; at 412/360 the block diff is 998/862 px of pure
antialiasing phase between two rows at different y positions, while the
anchoring + shaping verdicts — the actual R2 criteria — pass at all sizes).

## 3. A4 matrix — acceptance (75 rows: 63 measured PASS + 12 N/A)

Full measurements: `evidence/w2/rtl_measurements_all.csv` (75 rows =
25 per size), per-case screenshots in `evidence/w2/shots_<size>/`,
pre-fix baseline (1080×1920) in `evidence/w2/baseline/`, raw logs in
`evidence/w2/logs/probe-fix2-*.log` (final set) and
`probe-baseline-1080.log` (pre-fix).

Pass-condition note (interpretation, stated openly): R1's condition has
two clauses — right-edge anchoring (≤ 8 units) and "end ≥ 40% across".
The R1 probe string was chosen long (80% of container width) so **both
clauses are verified literally for R1**. For R10, screen strings are fixed
and mostly short, so the transferable criterion is the anchoring clause
(gap_right ≤ 8); the span metric is recorded in the CSV for every row.
A left-anchored (buggy) label fails the anchoring clause by hundreds of
units, so the discrimination is unaffected.

### R1–R9 (probe pages on the live app; gaps in viewport units)

| Case | Metric | 360×640 | 412×915 | 1080×1920 | Pre-fix (1080) | Verdict |
|---|---|---|---|---|---|---|
| R1 | gap_right (width 80%) | ≈0 | ≈0 | ≈0 | 191 FAIL | PASS ×3 |
| R2 | gap_right; Latin LTR (shaping) | 4 ✓ | 3 ✓ | 3 ✓ | 664 FAIL (shaping ✓) | PASS ×3 |
| R3 | gap_right; digits in order | 4 ✓ | 3 ✓ | 2 ✓ | 522 FAIL (digits ✓) | PASS ×3 |
| R4 | 2 lines; line gap_right L1/L2 | 0 / 3 | 3 / 3 | 1 / 2 | 25 / 311 FAIL | PASS ×3 |
| R5 | placeholder / typed / caret gaps | 3 / 3 / −1 | 4 / 4 / −2 | 3 / 1 / −1 | PASS already | PASS ×3 |
| R6 | gap outside / inside card (pads 28,28) | 1 / 0 | 3 / 1 | 0 / 0 | 589 / 533 FAIL | PASS ×3 |
| R7 | gap_right; icon at row's left end | 1 ✓ | 3 ✓ | 2 ✓ | 546 FAIL | PASS ×3 |
| R8 | us column centre-x vs them | 814 > 267 | 814 > 267 | 813 > 267 | 813 > 267 PASS | PASS ×3 |
| R9 | LEFT gap_left; CENTER gap Δ | 1; 3 | 0; 0 | 1; 0 | LEFT 509 FAIL | PASS ×3 |

R5 caret at 360×640: the caret is 2 units wide = 0.67 px in that
framebuffer (physically unmeasurable there); it was measured with the
window temporarily at 1080×1920 (position in viewport units is
window-size independent) and is flagged `caret_at_1080_framebuffer` in
the data. At 412×915 and 1080×1920 it was measured natively.

### R8 verdict (visual, not a blind flip)

The score card's **columns keep their designed sides at all sizes**:
us column centre-x ≈ 813 (right), them ≈ 267 (left), identical before
and after the fix — the HBox order is untouched by a label-alignment fix.
What the fix changes is only the *intra-column* text alignment: pre-fix,
the us name/score (authored LEFT) rendered mirrored, hugging the column's
right (outer) edge (cols 962..1012) and them (authored RIGHT) hugged its
left (outer) edge (69..162). Post-fix both hug the **centre** (us
615..665; them 371..464) — the two scores now face each other across the
"الهدف" mid label, symmetric, which is the authored LEFT/RIGHT intent
read literally. Screenshots: `baseline/rtl_r8_1080x1920.png` vs
`shots_1080x1920/rtl_r8_1080x1920.png`.

### R10 — one label per screen (12 measured + 4 N/A per size)

Chosen label (the finder's topmost RIGHT-intent Arabic label under a
non-LTR parent chain; text recorded in the CSV) and gap_right per size
(360 / 412 / 1080), all ≤ 8 ⇒ PASS:

| Screen | Label measured | gap_right 360/412/1080 |
|---|---|---|
| home | user display name ("qa", 48pt) | 1 / 0 / 2 |
| create_room | "اسم الغرفة" (section_label) | 2 / 2 / 2 |
| join_room | "أدخل كود الغرفة (6 خانات)" | 2 / 1 / 0 |
| lobby | "كود الغرفة" | −3 / 0 / −1 |
| result | "الخصم" (them column name) | 3 / 2 / 2 |
| history | "Classic Draw · لاعبان" (row mode label) | 1 / 0 / 1 |
| leaderboard | "qa (أنت)" (row name) | −1 / 2 / 0 |
| friends | "غير متصل (1)" (group header) | 2 / 2 / 0 |
| blocked | "qa2rtl #…" (row name) | 1 / 2 / 2 |
| report | "الإبلاغ عن: qa2rtl" | 2 / 2 / 2 |
| profile | "المستوى 1" (level label) | 1 / 3 / 2 |
| settings | "الصوت والاهتزاز" (row title) | 2 / 2 / 2 |

(Small negative gaps are the scan's +1px right-edge convention.)

**N/A screens (documented, never fabricated):**
- **splash** — every label is authored CENTER (tagline, status, version);
  no RIGHT-intent label exists. The probe catches splash live before
  auto-login and confirms the finder result.
- **login** — all labels authored CENTER (welcome layout); no
  RIGHT-intent label exists.
- **stats** — labels are CENTER/default; its stat grid is explicitly
  LTR-directed (`stats.gd:29`) and tile captions are CENTER. No
  RIGHT-intent label exists.
- **dm** — no section label; its only RIGHT-intent labels are chat-bubble
  texts inside shrink-wrapped panels (rect ≈ text width, so alignment
  has no layout effect — cf. diagnostic J), and the staged conversation
  is empty. The dm input is a LineEdit (R5 class, proven unaffected).

Staging used by R10 (real app against the dev server): a second test
user via test-login (friends group + blocked row), a quick bot match
conceded by leaving (history row + leaderboard entry — the board only
lists players with a played match), a created room (lobby), staged
`Net.last_result` (result). Before/after screenshot pairs for every
screen are in `baseline/` (pre-fix, 1080) vs `shots_1080x1920/`.

Measurement-technique refinement (documented, applied uniformly to the
final matrix set): the R10 pixel scan uses luminance threshold **0.25**
instead of 0.40. At the downscaled 360/412 framebuffers, the outermost
antialiased stroke pixels of small MUTED text fall between 0.25 and 0.40
luminance although visibly present; external PIL verification on the
captured shots showed the true right edge recovering (settings @360:
1032 → 1038) with no other band's edge moving. The defect being measured
is a displacement of *hundreds* of units, so the threshold choice cannot
manufacture a pass.

## 4. A1 match gate — GREEN (no Q13 escalation needed)

`qa/match_regression.tscn` compare mode against the W1 references
(captured from the `phase2-accepted` tag at 1080×1920):

- `mid_match diff_pixels=0 PASS`, `end_overlay diff_pixels=0 PASS`,
  `win_count=1 result_plays=1`, exit 0 (log
  `evidence/w2/logs/matchreg-compare.log`).

The match screen's labels live under explicitly-LTR subtrees or are
CENTER/shrink-wrapped, exactly as diagnostic variant I predicted — the
fix changes **zero** match pixels, so no opt-out was wired anywhere and
`match.gd` was not touched. `legacy_dir` exists in `UI.lbl()` only as
the unused Q13 hook.

## 5. Full test battery (actual runs; logs in `evidence/w2/logs/`)

| Suite | Result |
|---|---|
| Godot import | exit 0 |
| Server `npm test` | run 1: **98/99** — the single failure is the documented flake at `match.test.ts:56` (starter-field assertion); run 2: **99/99**; `match.test.ts` alone: **34/34**. No test edited. |
| `label_probe` matrix | **21 measured + 4 N/A, fails=0** at each of 360×640, 412×915, 1080×1920 (exit 0 ×3) |
| A1 gate `match_regression` | mid 0 px, overlay 0 px, exit 0 |
| `qa.tscn` | **82/82**, exit 0 |
| `action_states.tscn` | **10/10** |
| `result_sound.tscn` | **18/18** |
| `button_states.tscn` | primary 0.970 / +2.0 / **84 ms**; secondary 0.970 / +2.0 / **89 ms**; exit 0.970 / +2.0 / 475 ms; chat 0.970 / +2.0 / 471 ms; disabled_fires=0 on all four. Exit/chat timing remains in the decision log's **NOT PROVEN** class under llvmpipe (W1: 472/443; tag control: 529/452) — not chased, per the judge's record. |
| `components.tscn` (W1 suite) | 360×640: **56/56** (one run). 412×915: run 1 **55/56** (isolated-primary press timing 104 ms — llvmpipe frame jitter; that attempt's log was overwritten by the rerun), rerun **56/56**. 1080×1920: run 1 **55/56** (secondary 106 ms, log `components-1080x1920.log`), run 2 **56/56** (95/91 ms, log `components-1080x1920-attempt2.log`). No component check was modified — the section_label property and pixel checks pass as written, because the fix preserves the authored alignment property and the showcase label now anchors right for the corrected reason. |
| `touch.tscn` ×3 | overlaps **0** at all sizes. Sub-48dp rows: 360×640 → 8 = 7× match hand TileViews (45.3dp, pre-existing, accepted per the judge's note; match untouched) + 1× blocked screen's unblock button (33.7dp); 412×915 → 1 (same blocked button, 38.1dp); 1080×1920 → 0. The blocked button's height comes from `blocked.gd`'s own `custom_minimum_size = (300, 90)` override — **pre-existing code, byte-identical since the tag**, first *measured* now only because W2 staging created blocked data (W1's account had none). Representative screens (create/profile/settings/history/leaderboard/stats): 0 overlaps, 0 sub-48dp at every size. |

## 6. A6 freeze — holds

Per-file `Fx.(tap|play|buzz|play_result)` code call-site counts are
identical to the W1 record's per-file table, row for row (raw grep 31
hits − 6 comment mentions = 25 code sites by strict classification;
W1's headline total of 26 vs its own rows summing to 25 is a one-off
inside the W1 record itself — the W1→W2 comparison is unaffected).
The W2 `ui.gd` change adds/removes no Fx reference. Full listing:
`evidence/w2/a6-freeze.txt`.

## 7. Explicit NOT-tested list

- Real-device / Android rendering of the fix (all evidence is
  xvfb/llvmpipe; Q11 scope) — on-device RTL re-verification belongs to
  the later performance/device pass, together with the decision log's
  NOT PROVEN match-button timing.
- Hover on real touch hardware (N/A there; probe used the xvfb pointer
  only for focus, not for any pass criterion).
- Real Google OAuth (test-login used throughout).
- Audible sound quality (dummy audio driver; counts/logic only).
- Two-device match.
- `report.gd`'s raw `TextEdit` details field placeholder alignment —
  not a `LineEdit`; outside the A4 matrix (R5 covers `LineEdit`).
- Buttons' internal text (theme-centred; not `UI.lbl` labels, out of
  B1 scope). No raw `Label.new()` exists in screen code outside
  `ui.gd` (grep-verified), so the factory fix covers every screen label.
- Individual labels inside match's LTR subtrees were not re-measured
  one by one; they are covered by the pixel-exact A1 gate instead.
