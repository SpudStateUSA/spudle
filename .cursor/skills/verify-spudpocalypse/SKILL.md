---
name: verify-spudpocalypse
description: "Drive the Spudpocalypse Godot window the way a player does. Use to prove the farm, the shop, settings, a town raid, the crew, the mutation lab, rebirth, the regions, or the hero rig, including screenshots at 1280x720 and 3840x2160."
disable-model-invocation: true
---

# Verify Spudpocalypse

Spudpocalypse is a Godot 4 desktop window. The player scoops potatoes, buys improvements, opens settings, and raids a town. This skill drives that window. It does not call farm or raid functions directly.

The check is `.cursor/skills/verify-spudpocalypse/drive.sh`. Run it from the repo root.

## Launch

Godot 4.7 runs the project in `project.godot`. The wrapper picks `$GODOT` when that variable is set. Otherwise it uses `/tmp/godot/Godot_v4.7-stable_linux.x86_64`.

The first launch on a clean tree imports the project with `godot --headless --path . --import --quit`. That writes `.godot/`, which is gitignored, and registers the named scripts. A later drive skips import when `global_script_class_cache.cfg` is already there.

Each drive gets a fresh `XDG_DATA_HOME` under `/tmp/spud-verify-home-<pid>`. The game writes `user://` there, so a drive cannot touch a real save. Two drives must not share one data dir or one X server. The wrapper takes `/tmp/spud-verify.lock` and exits 2 when another drive holds it.

The wrapper starts Xvfb on display `:77` at 3840x2160 when `DISPLAY` is unset. That screen is large enough for the 4K resolution entry. It unsets `SPUD_CAPTURE`. That variable poses the field and skips saves, so it is not a player session.

Commands:

```
.cursor/skills/verify-spudpocalypse/drive.sh doctor
.cursor/skills/verify-spudpocalypse/drive.sh harvest 1280x720
.cursor/skills/verify-spudpocalypse/drive.sh rebirth 1280x720
.cursor/skills/verify-spudpocalypse/drive.sh rebirth 3840x2160
.cursor/skills/verify-spudpocalypse/drive.sh crew 1280x720
.cursor/skills/verify-spudpocalypse/drive.sh crew 3840x2160
.cursor/skills/verify-spudpocalypse/drive.sh milestone 1280x720
.cursor/skills/verify-spudpocalypse/drive.sh milestone 1920x1080
.cursor/skills/verify-spudpocalypse/drive.sh milestone 3840x2160
```

Ready means stdout contains `VERIFY ready`, Play is visible on the title, the farm and Wallet are not visible, and the window title is Spudle (`GameTitle.NAME`). Art kit proof prints `VERIFY art kit wired`. A process that only answers while the catalog is still failing is not ready.

There is no long-lived server. The wrapper starts Godot, waits until that process exits, then tears the display and the data dir down.

## Doctor

`drive.sh doctor` answers whether this instance is worth driving.

- Godot's version line is in the log.
- `OS.get_user_data_dir()` sits inside this run's `XDG_DATA_HOME`.
- `Wallet` and `ScoopButton` exist. Play is visible. The farm and Wallet are not visible.
- The window title is Spudle.
- No label is showing a catalog error.
- The shell theme font is Lilita One. `TitleWordmark` uses `spudle-wordmark-2x.png` on `title_bg.png`. `PauseTitle` is the PAUSED label. Plot 0's ready frames come from `plot_ready.png`. The hero idle body is `idle_front/body.png`. Settings uses `panel_frame.png` and Quit uses `btn_danger_normal.png`. `res://assets/art_drop` is not a directory. The pause screenshot is taken only after the kit panel fill is in the viewport.

Doctor does not click the farm and does not write a screenshot. A failed doctor exits 1 with `VERIFY FAIL` and the reason.

## Drive

The harness loads `res://scenes/main.tscn` and uses the buttons a player sees. Gameplay hotkeys go in as key events. The harness never calls `Farm.collect_plot`, `Farm.buy`, `Raid.begin_raid`, or `Raid.settle_raid`.

Stable handles:

- `ScoopButton`, `RaidButton`, `SettingsButton`, `Wallet`, `Status`, `TitleWordmark`, `PauseTitle`, `BrainIcon`, `CoinIcon`, `QuitButton`
- Plot buttons under `IsoField`. A ripe plot plays the `ready` animation on `PotatoSprite`.
- `Buy_<upgrade id>` in the shop
- `SettingsMenu`, `Tab_audio`, `Tab_video`, `Tab_controls`, `Tab_gameplay`, `Tab_accessibility`, `SettingsClose`, `Resolution`
- `Bind_start_or_skip_battle`, `Bind_ability_1`, `Bind_ability_2`, `Bind_open_workers`, `Bind_open_mutation_lab`
- `CrewButton`, `CrewCard`, `JobPlus_<job>_<crop id>`, `JobMinus_<job>_<crop id>`
- `LabCard`, `Research_<recipe id>`
- `RaidPicker`, `Region_heartland`, `Region_salt_fen`, `Region_cinder_terrace`, `Town_grubhollow`, `Lock_brine_dock`, `Lock_kiln_row`, `SquadPlus_<type id>`, `SquadMinus_<type id>`, `MarchButton`
- `RebirthButton`, `RebirthCard`, `DoRebirth`, `RebirthClose`, `RebirthBuy_<id>`
- `HeroRig` on the farm and in the fight. Idle uses `idle_front/body.png`. Walk uses `walk34/body.png`.
- `BattleView`, `RallyButton`, `CheerButton`, `SpeedButton`, `SkipButton`
- `ResultsCard`, `ResultsDismiss`

`harvest` selects the requested resolution, presses `T` for double time, clicks one ripe plot, checks that the hero is idling, and checks the wallet and the save.

`rebirth` selects the requested resolution and opens the rebirth card. A new life shows zero eyes and a disabled rebirth button.

`crew` does the harvest steps, assigns the scooped spud to scoop duty, opens the lab with `M`, waits until Anchor can be researched, buys it, and checks the crew key on Controls.

`milestone` does the harvest steps, then keeps scooping until a `Buy_` button enables, buys it, opens Controls, checks the salt fen and cinder locks, marches a squad of up to six pile spuds at Grubhollow, screenshots the fight while the hero is walking, presses rally, skips to the results card, and checks the wallet and the save.

`1280x720` and `3840x2160` are chosen in the Video tab after Play. The harness calls `apply_window_size` while the title is up so the title shot matches that size. The video tab then selects the same size.

The feature map is `features/README.md`. A proof of one entry point does not cover the others.

## Evidence

The wrapper prints `VERIFY evidence <dir>`. The default dir is `/tmp/spud-verify-evidence-<pid>`. Set `SPUD_VERIFY_OUT` to keep it somewhere else.

Stdout and stderr are copied to `drive.log` in that directory. The harness also writes `doctor.txt`.

Screenshots, when the journey asks for them:

- `title-<width>x<height>.png` on the title screen before Play, at the requested size
- `pause-<width>x<height>.png` on the settings card
- `farm-<width>x<height>.png` after the first scoop
- `settings-controls-<width>x<height>.png` on the Controls tab
- `crew-<width>x<height>.png` on the crew card
- `lab-<width>x<height>.png` after Anchor is researched
- `battle-<width>x<height>.png` while a fighter is walking or striking
- `results-<width>x<height>.png` on the results card

A copy of the save is `save.json`. Wallet lines are `wallet-before.txt` and `wallet-after.txt`.

The screenshot's pixel size must equal the requested window size. A mismatch exits 1.

Pass condition for `milestone`. The wallet changes after the scoop and after the raid. The results card names Grubhollow and says it yields. The save file records that win. A loss, a missing node, or a timeout exits 1 with `VERIFY FAIL`.

## Cleanup

The wrapper's EXIT trap kills the Godot pid and the Xvfb pid it started. It deletes the temporary data dir. It does not delete the evidence dir. It does not kill Godot by process name.

Run cleanup after a failed attempt too. Leaving the lock held blocks the next drive. The lock drops when the wrapper exits, including on failure.

## Helpers

`drive.sh` is the only command. It is executable. It runs `drive.gd` inside Godot with `SPUD_VERIFY_JOURNEY` and `SPUD_VERIFY_SIZE` set.

```
.cursor/skills/verify-spudpocalypse/drive.sh doctor
.cursor/skills/verify-spudpocalypse/drive.sh harvest 1280x720
.cursor/skills/verify-spudpocalypse/drive.sh rebirth 1280x720
.cursor/skills/verify-spudpocalypse/drive.sh rebirth 3840x2160
.cursor/skills/verify-spudpocalypse/drive.sh crew 1280x720
.cursor/skills/verify-spudpocalypse/drive.sh crew 3840x2160
.cursor/skills/verify-spudpocalypse/drive.sh milestone 1280x720
.cursor/skills/verify-spudpocalypse/drive.sh milestone 3840x2160
```

A later pass that keeps this map honest should use `/maintain-verification-skill`.
