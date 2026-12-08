# W7 — Sounds (Phase 2)

## Files
- `client/audio/click.ogg`, `pickup.ogg`, `place.ogg`, `win.ogg`, `lose.ogg` (new, recorded)
- `client/audio/LICENCES.md` + `kenney-*-License.txt` (new, licence evidence)
- `client/scripts/fx.gd` — loads the recorded files; the generated-tone `_make` is deleted.
- `client/scripts/screens/match.gd` — tile select now plays `pickup`.

## Per-file licences (Amendment 9) — all CC0 1.0, Kenney (kenney.nl), attribution NOT required
| File (slot) | Original file in pack | Source pack & page | Licence | Author | Duration |
|---|---|---|---|---|---|
| `click.ogg` (click) | `Audio/click_001.ogg` | Interface Sounds — https://kenney.nl/assets/interface-sounds | CC0 1.0 | Kenney (kenney.nl) | 0.100s |
| `pickup.ogg` (pickup) | `Audio/pluck_001.ogg` | Interface Sounds — https://kenney.nl/assets/interface-sounds | CC0 1.0 | Kenney (kenney.nl) | 0.102s |
| `place.ogg` (place) | `Audio/impactWood_light_000.ogg` | Impact Sounds — https://kenney.nl/assets/impact-sounds | CC0 1.0 | Kenney (kenney.nl) | 0.266s |
| `win.ogg` (win) | `Audio/Steel jingles/jingles_STEEL02.ogg` | Music Jingles — https://kenney.nl/assets/music-jingles | CC0 1.0 | Kenney (kenney.nl) | 1.387s |
| `lose.ogg` (lose) | `Audio/Pizzicato jingles/jingles_PIZZI01.ogg` | Music Jingles — https://kenney.nl/assets/music-jingles | CC0 1.0 | Kenney (kenney.nl) | 1.002s |

Full table with SHA-256 per file, pack zip hashes, RMS/peak measurements and the bundled
`License.txt` files is in `client/audio/LICENCES.md` (copied from the staging folder).
SHA-256 of the committed files matches the staging table exactly (verified 2026-12-08).

## Mapping of the old generated names
- `click` → click.ogg, `pickup` → pickup.ogg, `place` → place.ogg, `win` → win.ogg,
  `lose` → lose.ogg.
- `draw` → pickup.ogg (a soft pluck fits a tile drawn from the stock; no separate file staged).
- `turn` / `error` / `msg` → click.ogg (short alert taps; no separate files staged).
- Haptics unchanged (`buzz`, `tap` still vibrates); sound on/off + volume settings unchanged.

## Caveats (from the sourcing worker, kept honestly)
- Win/lose mood was verified by measured pitch contour (win rises ~270→470 Hz, lose falls
  ~460→260 Hz), not by ear — Muse cannot listen to audio. If Hassan finds the mood wrong
  by ear, swap within the same CC0 Music Jingles pack.
- All files are Ogg Vorbis 44.1kHz, non-silent (verified by ffprobe/ffmpeg in staging).

## Verification
- `godot --headless --path client --import`: clean; the five `.ogg.import` files were generated.
- Smoke test after the change: `qa/action_states.tscn` still passes 10/10
  (`ACTION_STATES SUMMARY checks=10 fails=0`), which builds the match screen and loads Fx.
- (The `!p_font.is_valid()` errors in headless output are pre-existing headless noise, not
  from this change.)
