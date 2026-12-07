# Audio credits

## Music bed (`music.ogg`)

- **Track:** Happy Clappy Loop
- **Author:** OwlishMedia
- **License:** [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- **Source page:** https://opengameart.org/content/happy-clappy-loop
- **Lossless source used:** OwlishMedia’s Happy Clappy Loop WAV from OpenGameArt (44.1 kHz float32 stereo, **17.44 s**; encode recipe below; not the 48 kHz preview derivative).

**Ship encode:** `ffmpeg -i HappyClappyLoop.wav -af volume=-8.12dB -c:a libvorbis -q:a 6 -ar 44100 music.ogg` (~**221 kb/s** Vorbis; **no** EQ beyond gain matching).

**Loudness:** **−8.12 dB** on the PCM source so decoded RMS ≈ **−31.29 dBFS**, matching the prior `music.ogg` bed with default Music bus ≈ **−12 dB** (`GameSettings.defaults().music`).

**Loop check (2026-11-07, measured on source WAV):**

| Check | Result |
| --- | --- |
| `silencedetect` −50 dBFS, min 50 ms on shipped OGG | No tail silence runs |
| RMS (stereo, full file) | **−23.17 dBFS** source; **−31.29 dBFS** after −8.12 dB gain (pre-encode) |
| 10 ms head vs tail sample diff RMS (pre-encode gain) | **−27.10 dBFS** on source; **−35.22 dBFS** after gain |
| Duration | **17.441 s** (769 132 stereo frames @ 44.1 kHz) |

Godot import: `loop=true`, `loop_offset=0` (`music.ogg.import`).

## SFX

Harvest, buy, hit, rebirth, press, panel, and ambience WAVs are project-original or prior milestone assets (see git history).
