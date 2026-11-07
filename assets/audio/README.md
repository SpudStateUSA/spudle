# Audio credits

## Music bed (`music.ogg`)

- **Track:** Menu Music Loop (GarageBand export on OpenGameArt)
- **Author:** wipics
- **License:** [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- **Source page:** https://opengameart.org/content/menu-music-1
- **Lossless on source:** `menu_0.wav` (1411 kbps PCM, same ~66.93s take)
- **OGG mirror on source:** `menu_3.ogg` — **byte-identical** to our previous ship; ~107 kbps Vorbis, **not** high fidelity.
- **Shipped loop (PT8-3/37 revise):** re-encoded from **`menu_0.wav`** with tail trimmed at **66.244s** (last sample above −50 dBFS; trailing **0.68s** was digital silence on the source). **−16 dB** gain so in-game RMS is ~**−31 dBFS** (similar to the old LMMS drone at ~**−30.6 dB** mean). **`loop_offset` 0** after trim — no intentional gap at loop wrap (measured with `silencedetect` on trimmed asset).

**Honest limits:** The composition is fine for upbeat farming, but the OpenGameArt **OGG upload is lossy**; there is no higher-bitrate official lossless *mix* beyond the WAV. Re-encoding cannot invent detail that was never in the WAV; it only avoids the silent tail and MP3 preview muddiness.

**Spud previews:** `<store>/media/m7/pt8-loop-preview.wav` (trimmed PCM, faithful) — avoid the older MP3 derivative for A/B.

## SFX

Harvest, buy, hit, rebirth, press, panel, and ambience WAVs are project-original or prior milestone assets (see git history).
