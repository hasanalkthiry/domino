# W3 — Players / score (Phase 2)

## Files
- `client/scripts/screens/match.gd` (only file changed)

## What changed
- **Unified score pill:** the score line ("أنت X · الهدف Y · الخصم Z" + "الجولة N") now sits
  in a single pill — a `PanelContainer` with a dark gradient (`surface-deep → surface-raised`)
  and a gold border — centred in the top row next to the exit button. Previously it was a
  bare label; the pill matches the mockup's score pill.
- **2 players:** opponent card on top (unchanged position), me card below the board.
- **4 players:** partner card on top (players_row, centred), the two opponents in vertical
  cards flanking the board — left opponent in `opp_left`, right opponent in `opp_right`
  (new `mid_row` HBox around the `TableFrame`; side columns 220 units wide, hidden in 2p).
- **Team markers (spec §9):** partner card shows "🛡 فريقك" (green), opponent cards show
  "◆ خصم" (muted). Same-team logic unchanged (`seat % 2`).
- **Avatar turn ring:** avatar border is now 8 units gold-300 on the player whose turn it is
  (was 6), 3 otherwise; the current-turn opponent card also shows a "دوره الآن" chip, and
  the me card still shows "· دورك".
- **Turn pill (timer):** the timer label now sits in a pill (`timer_pill`); at ≤ 5 s the pill
  border and the label turn `DANGER #C4533A` (was: label turned `RED #C4553F` at < 6 s).
  Display-only — no change to turn-deadline logic or server timing.

## Verification
- `godot --headless --path client --import`: clean, no script errors.
  (One parse error was found and fixed during this unit: the helper `_opponent_card` was
  first inserted mid-`_render`; it was moved to the end of the file.)
- Visual proof (2p and 4p layouts, turn ring, timer pill) is in the W8 QA screenshots.
