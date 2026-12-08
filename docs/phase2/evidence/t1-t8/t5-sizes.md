# T5 — V10+P2 layout & touch proof at 3 sizes (2026-12-08)

Re-ran the existing checks (`client/qa/touch.gd`, same scene as W8) against the
real dev server, once per window size. The match screen in every run is the
real match screen with the T2 (mic removed) and T6 (gradient cards) changes.

```
FG_SERVER=http://127.0.0.1:8787 FG_TOKEN=<test-login token> FG_WIN=<W>x<H> FG_SHOTS=/tmp/t5-<size>
xvfb-run -a <godot-4.3> --path client qa/touch.tscn
```

## dp conversion used

Design viewport is 1080 units wide (`project.godot`: viewport 1080×1920,
stretch `canvas_items` / `expand`). At a window W wide, 1080 units = W dp,
so **units per dp = 1080 / W**: 3.0 at 360, 2.62 at 412, 1.0 at 1080.
Touch minimum 48 dp = 144 units at 360 dp width (`UI.TOUCH`).

## Per-size results

| Window | dp width | Controls measured | Overlaps (>6×6 units) | Touch elements < 48 dp | Clipped text |
|---|---|---|---|---|---|
| 360×640 | 360 dp | 101 | **0** | 7 — all hand TileViews, 136 units = **45.3 dp** (documented exception, carried) | none found |
| 412×915 | 412 dp | 104 | **0** | 0 (the 136-unit hand tile = 51.8 dp here) | none found |
| 1080×1920 | 1080 dp | 101 | **0** | 0 | none found |

Screenshots (real match state, match start): `t5-match-360.png`,
`t5-match-412.png`, `t5-match-1080.png`. All three were inspected visually:
score pill, player/me cards, board, hint, action row (draw/pass + chat/emoji
icons) and the 7-tile hand all fit with nothing cut off. Pixel check of the
hand tiles: last tile-pixel row 593/640 (360), 873/915 (412), 1813/1920
(1080) — the tiles end cleanly with dark space below at every size.
Home / create / lobby / profile / settings at 360 were also inspected
(contact sheets); no text is cut anywhere.

The 7 under-48dp entries at 360 are the seven hand tiles only, e.g.
`TOUCH|match|TileView||136x272@40,1564|dp360=45.3|dp411=51.8|FAIL` (×7, one
per tile). This is the locked 136-unit hand tile = 45.3 dp at 360 dp, the
documented exception — no other control is under 48 dp at any size.

Match-screen perf sampled by `touch.gd` (llvmpipe, indicative only, not a
phone measurement): 360 — 51 fps / 68.0 MB / 118 draw calls; 412 — 38 fps /
68.0 MB / 117 draw calls; 1080 — 7 fps / 86.7 MB / 123 draw calls
(the 1080 fps is the software renderer at full resolution, not the game).

## Observation (not a failure, for the parent)

Section labels that ask for right alignment (`UI.lbl(..., RIGHT)`, e.g.
«اسم الغرفة» on the create screen) render **flush left** on every screen and
size. Verified with a probe scene (`client/qa/probe_create.gd`, kept for
reference): the label's rect is full-width (40–1032 at 1080) with
`horizontal_alignment = RIGHT` (2) and no scroll offset
(`scroll_horizontal = 0`), yet its text pixels sit at x 49–166 — the left
edge — with correct RTL word order inside the run. A 6× zoom confirms no
glyph is actually clipped; the grey vertical bar at the content's left edge
is the ScrollContainer's scrollbar (left side under RTL). No text is cut,
nothing overlaps, so this does not fail T5 — but the labels sit on the
opposite side from where the code asks for them, which the parent may want
to look at separately.
