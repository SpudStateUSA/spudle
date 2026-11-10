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
- `spudle-user-data` — `UserDataCompat` copies `spudpocalypse_save.json` / `settings.cfg` from `app_userdata/Spudpocalypse` when missing under `Spudle` (never overwrites). `print_user_data_paths.gd`.
- `farm-background-handoff` Grok plate `assets/farm/farm_background.png` (**1280×720** textured; ref `1b34182…` in README). `_assert_farm_plate_resource` + `_assert_iso_hits`: load, **COVERED**, `z_index >= 0`, single `IsoField`/`BottomBar` after a second `setup`. **PT8-2 re-prove** `_assert_pt8_farm_cover` + `capture_pt8_reprove_crew_step4.gd` (tutorial **crew_assign**, resize). **Export smoke** (`SPUD_EXPORT_CHECK=1`): non-null `FarmBackground` texture. Proofs: `docs/proof/pt7-farm-starter-*`, `pt7-farm-max12-*`, **`docs/proof/pt8-reprove/pt8-crew-step4-*`** (supersedes tutorial-dismissed `pt8-farm/*` for SC-36 accept).
- `farm-nav-hover` **PT8-1** flat nav/tab tiers; tutorial spotlight scrims **tile on integer pixels** (no shared edge — a 1px overlap double-drew full-width dark lines). Proofs **`docs/proof/pt8-reprove/pt8-crew-step4-*`** (closed Crew, step 4) and **`seam-overlap-before/`** (the overlap bug). `_assert_pt8_hover_seams`, `_assert_tutorial_scrim_seam` (disjoint rects + no double-hit row).
- `raid-walk-home` **PT8-4** no `RaidReturnChip`; grey Raid while `raid_wait` (`walk_home_locked`, stays hoverable); live `WalkHomeTooltipPanel` on pointer hover (`raid_nav_button.gd`); **PT8-10** empty `tooltip_text` on walk-home path (live panel only, no second native tooltip); proofs `docs/proof/pt8-raid/pt8-raid-walk-hover-t{0,4}-*` and `pt8-10-raid-walk-reload-*` (xvfb: `CaptureUtil.warp_pointer_hover` + `capture_pt8_raid_walk_home.gd` / `capture_pt8_10_raid_reload_hover.gd`; **verify PNGs in-image**); `assert_raid_walk_home_hover.gd` (xvfb integration); `_assert_raid_walk_home_nav` (mouse enter + panel), `_assert_raid_walk_home_reload`, `_assert_raid_walk_home_tutorial_raid_step`, `_assert_raid_walk_home_results_ready`.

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
