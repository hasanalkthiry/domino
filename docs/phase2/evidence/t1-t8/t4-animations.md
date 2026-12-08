# T4 — V8+V9 animation proof video WITH audible sound (2026-12-08)

Two clips (win and loss could not be captured in one real match):

- `t4-animations-loss.mp4` — **full real bot match**, 170.08 s, 540×960,
  3.922 fps, h264 + AAC 128k, 3.78 MB.
- `t4-animations-win.mp4` — **win overlay clip, 9.35 s**, 540×960,
  5.028 fps, h264 + AAC 128k, 0.19 MB (see the staging note below).

Scene: `client/qa/anim_video_sound.gd` (+ `.tscn`) for the real matches;
`client/qa/anim_win_overlay.gd` (+ `.tscn`) for the win-overlay clip.
Dev server: `server/test/devserver.ts` (PGlite in-memory,
`FG_SERVER=http://127.0.0.1:8787`, fresh test-login token per run).

## Method — how the sound is honest

1. **Frames:** viewport capture every 0.12 s (`get_viewport().get_texture().get_image()`),
   same method as W9 `anim_video.gd`. Under llvmpipe the match screen renders
   at ~4–5 fps, so effectively one frame per rendered frame; the video fps is
   set to `frames / real duration` so playback runs at real-time speed
   (loss: 667 frames / 170.08 s = 3.922 fps).
2. **Trigger log:** the scene polls `Fx.play_counts` every frame; any increment
   is logged with its video timestamp (ms since capture start) to
   `/tmp/t4-triggers*.txt`. `Fx.play_counts` increments only on a real
   `Fx.play()` call (see `client/scripts/fx.gd`), so every logged time is a
   real in-game sound trigger. No `fx.gd` modification was made.
3. **Audio track:** the VM has **no audio device** (Godot log:
   `ALSA ... cannot find card '0'`, `All audio drivers failed, falling back
   to the dummy driver`). There is therefore no screen-recorded audio to use.
   Instead the track is built from the **exact files the game plays**
   (`client/audio/*.ogg`, Kenney CC0 — the files `fx.gd` loads): each file's
   samples are summed at its logged trigger times, at the game's 0.8 volume
   (`AudioStreamPlayer.volume_db = linear_to_db(0.8)`), with the `fx.gd`
   name→file mapping (`turn`/`error`/`msg`/`click` → `click.ogg`,
   `draw`/`pickup` → `pickup.ogg`, `place` → `place.ogg`,
   `win` → `win.ogg`, `lose` → `lose.ogg`). Built with `/tmp/t4-mix2.py`
   (numpy; decodes each game file once, mixes delayed copies, encodes AAC)
   and muxed with the frames by ffmpeg. This is NOT a screen recording and
   NOT any other sound: it is the game's own files at the game's own trigger
   times. Mix peak 0.960 (loss) / 0.729 (win) — no clipping.

## Loss clip — real match (run 2)

Draw, 2 players, 1 bot, target 20. Bot «بوت سليم» won 67–19 in 6 rounds
(`winReason`: «وصل لنقاط الهدف بإقفال»); 54 of my moves; 201 sound triggers:

| Sound (file) | Triggers | When it fires in the game |
|---|---|---|
| `turn` → click.ogg | 51 | turn change to my turn (`match.gd` `_render`) |
| `click` → click.ogg | 54 | tile tap / `Fx.tap()` |
| `pickup` → pickup.ogg | 12 | selecting a 2-sided tile / drawing (`_tap_tile`, `_draw`) |
| `place` → place.ogg | 54 | server accepts my play (`_play`) |
| `draw` → pickup.ogg | 23 | drawing from the boneyard (`_draw`) |
| `msg` → click.ogg | 5 | info toast (`main.gd` `toast`) |
| `error` → click.ogg | 1 | error toast at match start |
| `lose` → lose.ogg | 1 | end overlay, `Fx.play_result` (T1 dedup path) |

Sequence visible in the video: deal animation → tile select (pickup) →
place → turn transitions (click) → draws → loss overlay with the lose jingle.
One late trigger: `place` at 167.577 s, 192 ms after the `lose` at 167.385 s —
an in-flight `_play` request resolving after the overlay appeared; it is a
real trigger and is included at its real time.

**Deal has no sound — verified, not omitted:** no `Fx.play` call exists on
the deal path in `match.gd` (deal only runs `animate_in` tweens), so the
deal segment is silent in the mix, exactly as the game behaves.

## Win clip — staged result, real overlay + real sound path

Four consecutive real matches all ended in losses to the bot (run 2: 67–19;
run 4: 39–6; run 6 with the bot's own highest-pip strategy: 23–15; plus a
first discarded run that also lost). A fifth real attempt was not run: the
bot wins these short matches consistently and each attempt costs ~3 min.
So the win overlay was captured with the **same technique W9 used** for its
animation video: the real match screen (synthetic mid-match state, board
with 4 tiles, round 2) + a staged `Net.last_result` (WIN 20–8, domino) +
the real `show_end_overlay()` → real `Fx.play_result()` → real `win.ogg`
trigger, logged at t = 6.847 s. The overlay rendering, the sound path and
the trigger time are real; **only the result payload is staged**, because
no real win could be produced. Triggers in this clip: `turn` @ 0.677 s
(first render, my turn), `win` @ 6.847 s.

## Verification (ffmpeg `volumedetect` per segment, mixed output)

Source files: click −26.4 dB, pickup −20.4 dB, place −22.3 dB,
win −15.8 dB, lose −15.1 dB (mean volume).

| Segment in mixed audio | Measured mean / max volume |
|---|---|
| loss clip: error(click) @ 0.560 s | −31.5 dB / −6.6 dB |
| loss clip: turn(click) @ 1.260 s | −31.5 dB / −6.6 dB |
| loss clip: click+pickup @ 3.107 s | −23.9 dB / −1.7 dB |
| loss clip: place @ 4.159 s | −24.3 dB / −3.1 dB |
| loss clip: draw(pickup) @ 12.574 s | −22.6 dB / −2.3 dB |
| loss clip: msg(click) @ 44.059 s | −31.5 dB / −6.5 dB |
| loss clip: silence gap @ 60.000 s (no trigger ±6 s) | **−91.0 dB / −91.0 dB (digital silence)** |
| loss clip: lose @ 167.385 s | −16.9 dB / −1.4 dB |
| loss clip: late place @ 167.577 s | −15.3 dB / −1.4 dB |
| win clip: turn(click) @ 0.677 s | −31.5 dB / −6.5 dB |
| win clip: win @ 6.847 s | −17.8 dB / −2.7 dB |
| win clip: silence gap @ 4.000 s | **−91.0 dB / −91.0 dB** |

Every trigger segment is clearly audible (max volume −1.4…−6.6 dB) and the
gaps between triggers are silent, confirming each sound lands exactly at
its logged trigger time and nowhere else. `ffprobe` on both files shows an
AAC audio stream and a duration equal to the video duration.

## What could NOT be proven

- A **real-match win overlay** (server-decided WIN) was not captured: 4/4
  real matches were lost to the bot. The win clip's overlay and sound are
  real; its result payload is staged (stated above).
- Audibility was verified by measurement (per-segment RMS), not by listening:
  the VM has no audio device and Muse cannot listen to audio.
