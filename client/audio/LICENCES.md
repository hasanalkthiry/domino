# Friends Group — Phase 2 (W7) sound effects: licences & verification

Staged: 2026-12-08. All five sounds are **recorded sounds from Kenney (kenney.nl)**,
downloaded as whole packs from Kenney's own site and copied unmodified (only renamed).
Nothing was synthesised or generated. No `~/workspace/friends-group/` files were touched.

## Licence summary (applies to all five files)

- **Licence: Creative Commons Zero 1.0 Universal (CC0 1.0)** —
  https://creativecommons.org/publicdomain/zero/1.0/
- **Author: Kenney (Kenney Vleugels), https://kenney.nl**
- **Attribution: NOT required.** Each pack's bundled `License.txt` says crediting
  Kenney / www.kenney.nl "would be nice but is not mandatory". Suggested optional
  credit line (not legally required): `Sound effects by Kenney (www.kenney.nl), CC0 1.0`.
- Free for personal, educational and commercial use, including modification and
  redistribution, with no attribution requirement.
- The three source packs' bundled `License.txt` files are copied alongside the
  sounds in this directory (`kenney-*-License.txt`).

## Source packs (downloaded 2026-12-08 from kenney.nl)

Kenney's site serves downloads via a signed link (`/download-link/<id>`); the signed
URLs expire, so the durable source reference is the pack page. Zip SHA-256 values
below let the download be re-verified.

| Pack | Pack page (source URL) | Zip file | Zip SHA-256 |
|---|---|---|---|
| Interface Sounds (1.0) | https://kenney.nl/assets/interface-sounds | `kenney_interface-sounds.zip` (834,536 B, 103 files) | `f2193d072726d6758a5f7871b2dcc54dcce0d5c35c6f0a62f92549b327c81232` |
| Impact Sounds (1.0) | https://kenney.nl/assets/impact-sounds | `kenney_impact-sounds.zip` (800,850 B, 133 files) | `029d734af1582474edf3a694d1b0cebc97c1c152f2f39fa34d4c2bafc5de77f8` |
| Music Jingles | https://kenney.nl/assets/music-jingles | `kenney_music-jingles.zip` (1,239,525 B, 89 files) | `b729ba57959bd58793d2c5cafa348aaf2655d354f3da35ec4729e03ec77197b8` |

Note: the Interface Sounds zip SHA-256 independently matches a published
third-party check of the same Kenney zip (NeonRoof, checked 2026-11-04).

## Per-file table

All files are Ogg Vorbis (`.ogg`), natively importable by Godot 4.3. Durations and
levels were measured with `ffprobe` + `ffmpeg` (`volumedetect` / `astats`); every
file is non-silent (overall RMS well above −60 dBFS, peak near 0 dBFS).

| Slot / staged file | Original file in pack | Source pack & page | Duration | Format / sample rate / channels | Overall RMS | Peak | Size | SHA-256 (staged file) |
|---|---|---|---|---|---|---|---|---|
| click — `click.ogg` | `Audio/click_001.ogg` | Interface Sounds — https://kenney.nl/assets/interface-sounds | 0.100 s | Ogg Vorbis / 44,100 Hz / mono | −26.4 dBFS | −1.4 dBFS | 4,876 B | `ccfb7fa0cccdd9faec0eb16033c732b1e308d139d80f799161495d58f7adcdb9` |
| pickup — `pickup.ogg` | `Audio/pluck_001.ogg` | Interface Sounds — https://kenney.nl/assets/interface-sounds | 0.102 s | Ogg Vorbis / 44,100 Hz / stereo | −20.4 dBFS | 0.0 dBFS | 6,317 B | `be97ec4893a02d6eccfb678daa76c83e34cb2583b834ec2593d2641def739fa4` |
| place — `place.ogg` | `Audio/impactWood_light_000.ogg` | Impact Sounds — https://kenney.nl/assets/impact-sounds | 0.266 s | Ogg Vorbis / 44,100 Hz / stereo | −22.3 dBFS | −1.1 dBFS | 6,343 B | `eb45e35b4bed784d3f120de4afec4b0d6ac09d9e143cce8cfcb7d739e1b1f3c3` |
| win — `win.ogg` | `Audio/Steel jingles/jingles_STEEL02.ogg` | Music Jingles — https://kenney.nl/assets/music-jingles | 1.387 s | Ogg Vorbis / 44,100 Hz / stereo | −15.8 dBFS | −0.8 dBFS | 21,919 B | `891c2b48d3586744b38be18b8c5a35f46ac30fe06efb48f70f3f5528a0cec0c3` |
| lose — `lose.ogg` | `Audio/Pizzicato jingles/jingles_PIZZI01.ogg` | Music Jingles — https://kenney.nl/assets/music-jingles | 1.002 s | Ogg Vorbis / 44,100 Hz / stereo | −15.1 dBFS | −5.1 dBFS | 16,579 B | `3f8f2534a297d19386c233a7ee4fa8737cc40870dd206010263760e1983dde46` |

Attribution for every row: **CC0 1.0, Kenney (kenney.nl), attribution not required**
(see "Licence summary" above).

## Duration limits — all pass

- click 0.100 s, pickup 0.102 s, place 0.266 s — all < 2 s. ✓
- win 1.387 s, lose 1.002 s — both < 3 s. ✓

## Selection notes

- **click:** `click_001.ogg` is the pack's clean UI tap (0.100 s). Variants
  `click_002`–`click_005` measured only 0.010 s and were rejected as too short.
- **pickup:** `pluck_001.ogg` — a short pluck, distinct from the click, reads as a
  tile lift. (Alternates in the same pack: `select_002.ogg`, `drop_001.ogg`.)
- **place:** `impactWood_light_000.ogg` — a soft recorded wood knock, the preferred
  sound for a tile placed on the table. (Alternates: `impactWood_light_001`–`004`,
  `impactWood_medium_000`.)
- **win / lose:** Kenney's jingles carry no win/lose labels, and Muse cannot listen
  to audio. The picks were chosen by measured pitch contour (dominant frequency
  per 100 ms window): `jingles_STEEL02.ogg` rises steadily
  (~270 → 300 → 340 → 370 → 420 → 470 Hz, an ascending arpeggio — a win-fanfare
  shape), while `jingles_PIZZI01.ogg` falls steadily
  (~460 → 420 → 370 → 330 → 300 → 260 Hz — a descending line, a lose shape).
  **The integrator should audition both before the W7 commit and swap within the
  same CC0 Music Jingles pack if the mood reads differently by ear.** No other
  pack was needed — no freesound.org fallback was used, and no CC-BY file is staged.

## Files in this directory

- `click.ogg`, `pickup.ogg`, `place.ogg`, `win.ogg`, `lose.ogg` — the five sounds.
- `LICENCES.md` — this file.
- `kenney-interface-sounds-License.txt`, `kenney-impact-sounds-License.txt`,
  `kenney-music-jingles-License.txt` — the CC0 licence texts bundled in each
  downloaded Kenney pack (verbatim copies).
