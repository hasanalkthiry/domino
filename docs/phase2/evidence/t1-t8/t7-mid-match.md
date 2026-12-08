# T7 — Real mid-match screenshot (2026-12-08)

File: `t7-mid-match.png` (540×960), captured by `client/qa/match_shot.gd`
(+ `.tscn`) from a **real bot match** against the dev server
(`FG_SERVER=http://127.0.0.1:8787`, fresh test-login token; draw, 2 players,
1 bot, target 20). The scene auto-plays like `qa.gd` and screenshots the
moment the target state is reached — it was reached 9 s after match start.

## Recorded state (printed by the scene as `T7_STATE`)

- System: **draw**, players: **2** (me + bot «بوت سليم»)
- Board tiles: **4** (a visible row of 4 tiles, board filling — not 1 tile)
- Turn: seat 0 = **my turn** (`your_seat = 0`, `currentTurnSeat = 0`)
- Hand: **7** tiles, stock (boneyard): **12**
- Playable tile in hand: **yes** (`playable=true`)
- **Glowing play slots: VISIBLE** (`board_flow.show_slots = true`)

## Why the slots are visible here

`match.gd:364`: `board_flow.show_slots = _my_turn() and not board.is_empty()`.
Both conditions hold in this shot — it is my turn and the board has 4 tiles —
so the two dashed glowing slots appear at the left and right ends of the
board row, exactly as the rule requires. The hand also shows it: the rightmost
tile glows (the playable one) and the hint reads «دورك (اختر حجراً مضيئاً)».
Opponent card shows «بوت سليم» with 5 tiles; score pill 0–0, round 1, target 20.
