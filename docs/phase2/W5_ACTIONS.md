# W5 — Action row (Phase 2)

## Files
- `client/scripts/action_icon.gd` (new) — gold-filled vector icons: mic / chat / emoji / draw / pass.
- `client/scripts/screens/match.gd` — action row rebuilt with icon buttons + draw/pass.
- `client/qa/action_states.gd` + `client/qa/action_states.tscn` (new) — 4-state test for draw/pass.
- `client/scripts/ui.gd` — fix in `grad_box` found by this unit's test run (see below).

## What changed
- **Icons:** new `ActionIcon` control draws filled gold icons in code (no external assets,
  same approach as `nav_icon.gd`): microphone (filled body + cradle + base), chat bubble
  (filled + tail + two dark lines), emoji face (filled circle + eyes + smile), draw (arrow
  into tray), pass (right arrow). Gold `#E9BD68` on a dark gradient round button.
- **Action row (spec §9):** mic, chat, emoji icon buttons (touch area 48dp = `UI.TOUCH`),
  then draw ("اسحب من المخزون (N)") and pass ("مرّر الدور") text buttons.
  - Chat toggles the quick-chat panel (current function, unchanged).
  - Emoji toggles the same panel, which contains the emoji quick buttons (current function).
  - Mic: **no voice feature exists in this codebase** (no voice screen, no mic handling;
    spec §10 mentions voice chat as a future feature with a green ring on the speaker).
    The mic button currently shows a toast "المحادثة الصوتية ستتوفر قريباً" and does nothing
    else. **Decision needed:** whether voice chat is in scope for a later phase or the mic
    button should be removed. It does not fake a voice feature.
- **Top row:** the duplicate text "دردشة" button in the top row was removed — chat now lives
  only in the action row (spec §9 puts chat in the action row; the top row keeps exit +
  score pill).
- **Draw/pass from server state (unchanged logic, verified):** `can_draw = my turn AND stock > 0
  AND no playable move`; `can_pass = my turn AND no playable move AND stock == 0`. A disabled
  button blocks interaction (Godot disabled buttons do not emit `pressed`).

## 4-state test — real run 2026-12-08 (`qa/action_states.tscn`, synthetic states, no server)
`ACTION_STATES SUMMARY checks=10 fails=0`:
| State | Draw | Pass |
|---|---|---|
| s1: my turn, no playable, stock 14 | enabled | disabled (stock > 0) |
| s2: opponent's turn | disabled | disabled |
| s3: my turn, has playable (3\|2 fits end 3) | disabled | disabled |
| s4: my turn, no playable, stock 0 | disabled | enabled |

## Bug found and fixed by this unit's test run
`UI.grad_box` called `StyleBoxTexture.set_corner_radius_all` and set `shadow_color` /
`shadow_size` — none of these exist on `StyleBoxTexture` in Godot 4.3 (they are
`StyleBoxFlat`-only), so every gradient button threw a runtime error. Fixed in `ui.gd`:
corner radius and shadow removed; rounded corners come from the generated gradient image
itself (alpha in `_corner_aa`), depth comes from the dark bottom strip. The earlier
`--import` runs did not surface this because `--import` only parses scripts; the error is
runtime-only. This also affects W1/W2 buttons — they now render correctly (verified by
this test run + the W8 QA screenshots).
