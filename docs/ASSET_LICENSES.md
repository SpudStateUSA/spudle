# Asset licenses

Creative assets in `assets/` (and `icon.svg`) are **not** under the MIT License in the root `LICENSE`. All rights reserved by Jeremy Peterson unless noted below.

## Music

`assets/audio/music.ogg` is [Happy Clappy Loop](https://opengameart.org/content/happy-clappy-loop) by [OwlishMedia](https://opengameart.org/users/owlishmedia), lossless source **17.44 s** (see `assets/audio/README.md`).

- Page: https://opengameart.org/content/happy-clappy-loop
- Author: OwlishMedia
- License: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)

The game plays it on the Music bus at about −12 dB by default (`GameSettings.defaults().music`). Loop wrap checked on source WAV (head/tail diff + `silencedetect`); Godot import uses `loop=true`, `loop_offset=0`.

## Role characters

The 15 role collectibles (Anchor, Brick, Cannonball, Caped Russet, Deputy, Diggs, Doc, Ember, Patch, Riff, Soufflé, Specs, Spudnik, Tempo, and Wizzle) and their bust portraits are original art generated with Grok for this project.

## Farm plate

`assets/farm/farm_background.png` is original Grok art; the 2560×1440 file was enlarged from the 1280×720 painted plate with Real-ESRGAN (anime 6B, BSD-3-Clause) and light grain.

## Starter Potato (plain_potato)

The farm idle pose (`assets/poses/F1c_pose_512_1.png`), collection icon (`assets/placeholders/potato_plain_potato.png`), bust (`assets/placeholders/potato_plain_potato_bust.png`), shop coin (`assets/ui/coin/coin_potato.png`), and archived master (`assets/placeholders/potato_plain_potato_master_r3.png`) are original art generated with Grok for this project (Potato sprite R3, approved December 2026).

## Title screen

`assets/ui/title/title_bg.png` and `assets/ui/logo/spudle-wordmark.png` / `spudle-wordmark-2x.png` are original art generated with Grok for this project.
