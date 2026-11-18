# Spudpocalypse verification map

This directory is the maintained source for verifying what a player can do in Spudpocalypse. Read the index, then follow the feature file.

## Baseline preconditions

- Launch with `.cursor/skills/verify-spudpocalypse/drive.sh`.
- Each run has its own `XDG_DATA_HOME` and holds `/tmp/spud-verify.lock`.
- The virtual screen is 3840x2160 so Video can offer 1280x720 and 3840x2160.
- `SPUD_CAPTURE` is unset.
- Do not drive a window this run did not start.

## Driving conventions

- Start each recipe from a fresh data dir.
- Click buttons by the node names in the skill. Do not click by screen position.
- Send gameplay hotkeys as key events at their default bindings.
- Treat a disabled button as a wait, until the recipe's timeout. Then fail.
- Keep the evidence directory after cleanup.

## Proof and skip reporting

- Capture the action and the state it caused.
- A wallet change is proved from the `Wallet` label and from `user://spudpocalypse_save.json`.
- A screenshot must be the requested window size in pixels.
- Record the feature id and the size in the artifact name.
- An unreachable path reports the control that was missing and the precondition that failed.
- Do not mark a path verified because a different path reached the same screen.

## Feature entry contract

Each feature file starts with an H1 and one paragraph. Then four H2 sections, in order.

1. `Sub-features`
2. `How to get to it (user POV)`
3. `Driving it with drive.sh`
4. `Gotchas`

## Features

- [Farm and harvest](./farm.md) covers a ripe plot, the scoop button, and the save.
- [Shop](./shop.md) covers buying one affordable improvement.
- [Settings](./settings.md) covers the tabs, the spare key labels, and resolution.
- [Battles](./battle.md) records that the player has no raid screen and no headless combat.
- [Crew](./workers.md) covers the collection and the crew key.
- [Mutation lab](./lab.md) covers researching Anchor from the lab card.
- [Rebirth](./rebirth.md) covers the eyes card and a new life that has not earned one.
- [Regions](./regions.md) records that the player has no region list.
- [Hero rig](./rig.md) covers the cutout hero idling on the farm.
- [Art kit](./art.md) covers the shared Theme, title logo, plot sheets, and hero body paths.

The player nav is Collection, Lab, and Rebirth. The tutorial is the idle loop. Esc opens settings when no farm card is open. See [Farm](./farm.md), [Battles](./battle.md), [Crew](./workers.md), and [Settings](./settings.md).

Regenerate batch proofs (X11 / `CaptureUtil`): `bash scripts/tests/dev/run_with_xvfb.sh res://scripts/tests/dev/capture_m7_proofs.gd`. Spend confirm modal: `bash scripts/tests/dev/run_with_xvfb.sh res://scripts/tests/dev/pt6_confirm_screenshots.gd`.
