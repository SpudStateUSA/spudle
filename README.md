# Spudle

Spudle is an idle farm for Windows. You inherit a dead uncle's potato field. The soil brings the potatoes back as shambling spuds. They keep growing while the game is closed. Ripe plots pay brains and coins into the wallet. You spend those on questionable improvements.

This repository is the idle farm. Grow a crop, harvest into the wallet, buy improvements, open the collection, use the mutation lab, and rebirth. Rebirth banks eyes and permanent upgrades, then resets the field. The hero on the farm is the cutout rig in `assets/hero_rig`. A harvest, a buy, and a rebirth play a sound and a short motion. Reduced flashing turns the motion off. The sounds live in `assets/audio/sounds.tres`, one cue per event, on the Music, SFX, UI, and Ambience buses.

The code is fully AI-coded. Many in-game pictures are art created with Grok; others are project placeholders. See `docs/ASSET_LICENSES.md` and `docs/CREDITS.md` for third-party and attribution details.

**Built with Grok.**

Source code is under the MIT License (Copyright 2026 Jeremy Peterson). Art, logos, title art, audio, and other creative assets are **not** under MIT; see `LICENSE`.

The playable name is `GameTitle.NAME` in `scripts/game_title.gd`. The Godot project name and the Windows export product name use the same word. Change those together if the title changes.

There is no Steamworks dependency. The Windows export preset is a normal desktop build, so a later Steam release can wrap it.

## Gameplay

Screenshots and the loop below are captured from the Godot build with the README media harness (`scripts/tests/dev/capture_readme_gameplay.gd`), not mockups.

| | |
| --- | --- |
| ![Idle farm with ripe plots](docs/media/readme-farm.png) | ![Shop upgrades with mixed affordability](docs/media/readme-upgrades.png) |
| ![Mutation lab recipes](docs/media/readme-research.png) | ![Collection roster](docs/media/readme-collection.png) |

![Rebirth screen](docs/media/readme-prestige.png)

![Gameplay loop: grow and harvest](docs/media/readme-gameplay.gif)

## Run the game

Install Godot 4.7. Then, from this folder:

```
godot --path .
```

The window opens at 1280x720. The layout is a 1920x1080 canvas with canvas-item stretch, so the same screen scales from 1280x720 through 3840x2160, including 1366x768, 1600x900, 1920x1200, and 3440x1440. Art is drawn at 2x that layout. It stays sharp at 4K and downsamples cleanly at 720p. Textures use linear filtering with mipmaps. An ultrawide window adds field on the sides. Text size follows the UI scale, the text-size setting, and the screen scale.

## Run the tests

```
godot --headless --path . --script res://scripts/tests/run_tests.gd
```

The process prints `OK` and exits 0 when the economy checks pass.

## Run the balance sim

```
godot --headless --path . --script res://scripts/sim/balance_sim.gd -- --hours 8
```

The sim closes the game for five minutes at a time, banks the capped offline harvest, buys one affordable upgrade, and researches the cheapest recipe it can afford. It prints brains, coins, crew counts, and unlocked crops each hour. A second line shows one uninterrupted close for the same number of hours. The run is deterministic.

## Export a Windows build

Install the Godot 4.7.2 export templates. Then:

```
godot --headless --path . --export-release "Windows Desktop" build/Spudle.exe
```

The preset lives in `export_presets.cfg`. The executable is written to `build/` and is not committed.

## Settings

Open **Settings** or press Esc. Audio, video, controls, gameplay, and accessibility each have their own tab and a reset button. The file is `user://settings.cfg`. The farm save is a different file, still named `user://spudpocalypse_save.json` from an earlier title.

Audio sliders drive the Master, Music, SFX, UI, and Ambience buses. Video includes window mode, resolution up to the monitor, VSync, an FPS cap, integer scaling, UI scale, screen shake, and reduced flashing. Controls can be rebound. Gameplay covers the number format, autosave, hold-to-confirm shop buys, shop batch size (1×–Max), the away summary, and tooltips. Routine shop buys do not use a spend confirm; farm upgrade and rebirth always confirm first.

## Animation

Each potato type in `data/zombie_types.json` points at animation strips. The farm plays grow, ready, and harvest on an isometric diamond grid. The pictures are simple cartoons with a dark outline and flat autumn colors. `docs/ART_SPEC.md` is the sheet contract. Frames are 256 pixels square in the placeholders, with the pivot at the feet. `scripts/tools/make_placeholders.py` redraws them.

## Harvest

A ripe plot pays brains and coins into the wallet and adds one to the harvest count. That count unlocks collection finds. After the early tutorial, ripe plots collect on their own. You can still click a plot.

The Controls tab lists harvest, shop, collection, lab, pause, and screenshot binds. Reduced flashing turns off the extra hit flash. Screen shake stays its own toggle.

## Collection

**Collection** opens a roster of every potato type you have unlocked, with locked types shown as silhouettes. The Collection button is on the farm's bottom nav. Press W. The Controls tab still labels that bind as **Open the crew**.

## Mutation lab

The lab opens after your first rebirth. Press M. The lab lists each recipe with its blurb, its cost, its rarity, and its trait. Research spends brains and coins once. The parent spuds have to be unlocked already. The new spud can then be planted. Doing it again does not spend.

## Balance

Crop times, yields, and upgrade costs live in `data/`. The economy scripts read those files. Changing a number there changes the game. The scripts do not contain a second copy of the shop list.

## Vendored skills

`.cursor/skills` keeps `poteto-mode` (trimmed playbooks), all `principle-*` leaf skills, `verify-spudle`, and `.cursor/agents/poteto-agent.md`. Other vendored pstack skills (how, architect, blast-radius, etc.) were removed in the delete-half pass.
