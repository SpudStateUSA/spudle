# Spudpocalypse

Spudpocalypse is an idle farm for Windows. You inherit a dead uncle's potato field. The soil brings the potatoes back as shambling spuds. They keep growing while the game is closed. You check in, scoop the ripe ones, and buy questionable improvements with brains and coins.

This repository is milestone 5. The idle farm, the town raids, the crew, and the mutation lab are in. Rebirth banks eyes and permanent upgrades, then resets the field. The Salt Fen opens after Bilge Orchard. Cinder Terrace opens after a rebirth. The hero on the farm and in a fight is the cutout rig in `assets/hero_rig`. A scoop, a buy, a hit, and a rebirth play a sound and a short motion. Reduced flashing turns the motion off. The sounds live in `assets/audio/sounds.tres`, one cue per event, on the Music, SFX, UI, and Ambience buses.

The code is fully AI-coded. The pictures in the game are original placeholders drawn for this project. Final art will be AI-generated, with a Created with Grok credit.

The playable name is `GameTitle.NAME` in `scripts/game_title.gd`. The Godot project name and the Windows export product name use the same word. Change those together if the title changes.

There is no Steamworks dependency. The Windows export preset is a normal desktop build, so a later Steam release can wrap it.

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

The sim closes the game for five minutes at a time, banks the capped offline harvest, buys one affordable upgrade, researches the cheapest recipe it can afford, puts surplus spuds on the crew, and marches the furthest open town. It prints brains, coins, crew counts, and unlocked crops each hour, plus a line for each raid. A second line shows one uninterrupted close for the same number of hours, with nobody home to march. The run is deterministic.

## Export a Windows build

Install the Godot 4.7.2 export templates. Then:

```
godot --headless --path . --export-release "Windows Desktop" build/Spudpocalypse.exe
```

The preset lives in `export_presets.cfg`. The executable is written to `build/` and is not committed.

## Settings

Open **Settings** or press Esc. Audio, video, controls, gameplay, and accessibility each have their own tab and a reset button. The file is `user://settings.cfg`. The farm save is a different file, `user://spudpocalypse_save.json`.

Audio sliders drive the Master, Music, SFX, UI, and Ambience buses. Video includes window mode, resolution up to the monitor, VSync, an FPS cap, integer scaling, UI scale, screen shake, and reduced flashing. Controls can be rebound. Gameplay covers the number format, autosave, large-spend confirmation, the away summary, and tooltips.

## Animation

Each potato type in `data/zombie_types.json` points at a strip for idle, grow, ready, harvest, walk, attack, hit, and death. The farm plays grow, ready, and harvest on an isometric diamond grid. The pictures are simple cartoons with a dark outline and flat autumn colors. `docs/ART_SPEC.md` is the sheet contract. Frames are 256 pixels square in the placeholders, with the pivot at the feet. `scripts/tools/make_placeholders.py` redraws them.

## Battles

Scooping a ripe spud adds it to a pile, up to the cap in `rules.json`. **Raid the towns** sends a squad at a town from `data/towns.json`. The fight plays on its own. You can hit **Spud huddle**, **Compost cheer**, change the speed, or skip. Walk, attack, hit, and death clips come from the same sheets as the farm. A win pays brains and coins and opens the next town. A loss pays a smaller consolation. The squad then walks home for the town's cooldown. Wins, the pile, and a raid in progress live in the farm save.

The battle keys are **Start or skip battle**, **Battle rally**, and **Battle cheer** on the Controls tab. Reduced flashing turns off the extra hit flash. Screen shake stays its own toggle.

## Crew

A spud on the pile can take a job. **The crew** opens the board. Scoop duty picks ripe plots while you are playing. Seed duty points plots at the best unlocked crop and keeps how far along they were. Each wheelbarrow spud raises the pile cap by 4. Each night watch spud makes the farm side tougher in a fight. Four is the limit on a job. Press W. The Controls tab lists that bind as **Open the crew**.

## Mutation lab

Press M. The lab lists each recipe with its blurb, its cost, its rarity, and its trait. Research spends brains and coins once. The parent spuds have to be unlocked already. The new spud can then be planted and marched. Doing it again does not spend.

## Balance

Crop times, yields, and upgrade costs live in `data/`. The economy scripts read those files. Changing a number there changes the game. The scripts do not contain a second copy of the shop list.

## Vendored skills

`.cursor/skills` vendors these pstack skills from the Cursor plugins repo: `poteto-mode`, `principle-*`, `create-verification-skill`, `maintain-verification-skill`, `show-me-your-work`, and `blast-radius`. `verify-spudpocalypse` is this game's checker. It is not from that plugin. `.cursor/agents/poteto-agent.md` is the vendored delegate.
