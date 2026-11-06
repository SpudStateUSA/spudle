# Farm and harvest

The farm shows the potato plots and the wallet. A ripe potato can be scooped. The wallet and the save both gain brains and coins.

## Sub-features

- `farm-nav-gate` Bottom nav keeps **Crew**, **Raid**, **Lab**, and **Rebirth** on screen as **muted** slots with an **Unlocks when…** tooltip until each unlocks. Proof: `docs/proof/m7/nav-gated-<w>x<h>.png`.
- `farm-scoop-crew` When a harvest worker covers every plot, the primary Scoop hides and a chip reads that **Scoop becomes automatic** (or crew is scooping). Proof: `docs/proof/m7/scoop-chip-<w>x<h>.png`.
- `farm-hud-loop` The HUD can show the core loop line (grow → scoop → upgrade → raid) until the tutorial is done or late-game hints apply.
- `farm-open` shows the field, the wallet, and the scoop button on a new game.
- `farm-harvest-one` scoops one ripe plot from the plot itself.
- `farm-scoop-rest` scoops every plot that is ripe when the scoop button is clicked.
- `farm-save` writes the new wallet into the save file.
- `farm-max-plots` With every shop upgrade maxed (including **Extra plot** at max level), the isometric field scales and fits above the bottom bar so plot labels, mounds, and growth bars do not intersect the Scoop button or the nav row at 1280×720, 1920×1080, or 2560×1440. Proof: `docs/proof/m7/max-upgrades-field-<w>x<h>.png`.
- `farm-background-handoff` Committed `assets/farm/farm_background.png` must load as `Texture2D` with `FarmBackground` + **COVERED** stretch (`run_tests.gd` `_assert_iso_hits`). **Raw PNG SHA256** (FileAccess) runs **editor-only** in `_assert_farm_background_bytes` — source PNG is not packed in PCK; do not rely on that check in exported builds. Workers sync from Agent Store `…/media/m7/farm-original.png` per `assets/farm/README.md`. **Export smoke** (`SPUD_EXPORT_CHECK=1`): asserts `FarmBackground` exists with non-null texture; emits `ERROR` + **nonzero exit** on failure. PT7 layout proofs: `docs/proof/pt7-farm-starter-{720,1080,1440}.png`, `pt7-farm-max12-{720,1080,1440}.png` — script sets `SPUD_CAPTURE=1` + `SPUD_PT7_FARM_PROOF=1`, resets **starter** to `Farm.new_game` + tutorial dismissed **each resolution**, asserts plot count **4 vs 12** before capture (`bash scripts/tests/dev/run_with_xvfb.sh res://scripts/tests/dev/capture_pt7_farm_proofs.gd`).

## How to get to it (user POV)

- Launch the game. The field is the first screen.
- Click a potato that is bouncing on a finished plot.
- Click `Scoop the ripe ones`.

## Driving it with drive.sh

Preconditions:

- `drive.sh doctor` has printed `VERIFY doctor OK` for this data dir, or this journey is about to.
- The wallet starts at zero brains and zero coins.
- Double time is on after `T`. The status line says `Time is 2x.`

- **Set the window.** Launch `drive.sh harvest 1280x720`. Click `Settings`, open `Video`, and choose `1280 x 720`. Close the card. The `Wallet` label reads `Brains 0    Coins 0    Eyes 0` before the first scoop.
- **Wait for a ripe plot.** Leave the window running. A `PotatoSprite` under `IsoField` switches to the `ready` animation. The journey fails if none do within 90 seconds.
- **Scoop one plot.** Click that plot button. The status line starts with `Scooped a`. The wallet shows more brains or more coins than zero.
- **Proof.** Save `farm-1280x720.png`, `wallet-before.txt`, `wallet-after.txt`, and `save.json`. The png is 1280 by 720. The save's brains or coins match the wallet and are not both zero.

## Gotchas

- Online growth finishes one cycle and waits. It does not bank extra cycles until the player scoops.
- Sweet Ghoul finishes first. The journey clicks whichever plot is ready, not a fixed index.
- `SPUD_CAPTURE=1` paints a posed field and does not write a save. That run proves nothing about harvest.
- A plot that is still growing accepts the click. The status line says `Still cooking. The dirt is not rushed.` The wallet stays at zero. That is a failure for a harvest proof, not a retry hint.
- A fresh game starts with the status line `Click a ripe potato. The eyes are decorative. Probably.` A scoop replaces it. The hint stays gone once the save has grown spuds, counted brains, eyes, or a rebirth.
- A scoop shows a floating number and flies brains and coins toward the wallet when reduced flashing is off. The wallet and the save still change when that motion is off. Launch starts the music bed, and a scoop plays the harvest sound. This journey does not assert the sound.
