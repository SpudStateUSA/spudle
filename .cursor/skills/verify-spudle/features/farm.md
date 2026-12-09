# Farm and harvest

The farm shows the potato plots and the wallet. A ripe potato can be scooped. The wallet and the save both gain brains and coins.

## Sub-features

- `farm-nav-gate` Bottom nav keeps **Collection**, **Lab**, and **Rebirth** on screen as **muted** slots with an **Unlocks when…** tooltip until each unlocks. Proof: `docs/proof/m7/nav-gated-<w>x<h>.png`.
- `farm-hud-loop` The HUD can show the core loop line (grow → wallet harvest → upgrade → collection) until the tutorial is done.
- `farm-nav-tip-band` One-line **nav tips** (Collection / Lab / Rebirth badges) sit in a reserved band **above** the bottom nav bar with word wrap so the yellow line never clips under the bar (1024×576 through 2560×1440). `PlaythroughFixesTests._test_nav_tip_clear_of_bottom_bar`.
- `farm-open` shows the field, the wallet, and the collection nav on a new game.
- `farm-auto-harvest` ripe plots pay brains and coins to the wallet on the farm tick after the main tutorial finishes (not during guided beats).
- `farm-save` writes the new wallet into the save file.
- `farm-max-plots` With every shop upgrade maxed (including **Extra plot** at max level), the isometric field scales and fits above the bottom bar so plot labels, mounds, and growth bars do not intersect the Scoop button or the nav row at 1280×720, 1920×1080, or 2560×1440. Proof: `docs/proof/m7/max-upgrades-field-<w>x<h>.png`.
- `spudle-user-data` — `UserDataCompat` copies `spudpocalypse_save.json` / `settings.cfg` from `app_userdata/Spudpocalypse` when missing under `Spudle` (never overwrites). `print_user_data_paths.gd`.
- `farm-background-handoff` Grok Heartland plate `assets/farm/farm_background.png` (**2560×1440** native painted; ref SHA256 **`07e0359648d74d7f87199706892ae1b3eab0aa43e5030a83d27ed5575543a729`** in `assets/farm/README.md`). Companion **`heartland-1920x1080.png`** is Lanczos from 2560. Runtime: full-window **`PlateClip`** + `FarmBackground` with **COVERED** scaling and margin bleed anchors so the plate global rect covers the farm view; **centered iso** rows via `ShellLayout.iso_row_pattern` / `iso_spots`; soil cluster anchored to plate (665, 429) @ 1280×720 reference. `SoilBed` stays under plot mounds on every tutorial step (`PlaythroughFixesTests._test_plot_draw_order_matches_with_coach`). `_assert_farm_plate_resource` + `_assert_iso_hits` + `_assert_pt8_farm_cover`. **Export smoke** (`SPUD_EXPORT_CHECK=1`): `FarmBackground` texture **2560×1440**. Proofs: `docs/proof/pt7-farm-starter-*`, `pt7-farm-max12-*`, **`docs/proof/pt8-reprove/pt8-crew-step4-*`**.
- `farm-logo-mark` Animated **LogoMark** on the farm HUD at **(33, 30) design px** (window-rooted, not in `TopBar`): `potato_wordmark.png`, `potato_open.png`, `potato_blink.png` with bob/blink/squash; honors `GameSettings.allows_motion`. `FarmArtR4Tests` checks global placement at 1280 / 1920 / 2560.
- `farm-nav-hover` **PT8-1** flat nav/tab tiers; tutorial spotlight scrims **tile on integer pixels** (no shared edge — a 1px overlap double-drew full-width dark lines). Proofs **`docs/proof/pt8-reprove/pt8-crew-step4-*`** (closed Crew, step 4) and **`seam-overlap-before/`** (the overlap bug). `_assert_pt8_hover_seams`, `_assert_tutorial_scrim_seam` (disjoint rects + no double-hit row).
- `idle-nav` The player nav is collection, lab, and rebirth. Harvests add to `grown` and do not fill a march pile. There is no raid button.

## How to get to it (user POV)

- Launch the game. The field is the first screen.
- Wait for plots to ripen. Payment lands in the wallet automatically.

## Driving it with drive.sh

Preconditions:

- `drive.sh doctor` has printed `VERIFY doctor OK` for this data dir, or this journey is about to.
- The wallet starts at zero brains and zero coins.
- Double time is on after `T`. The status line says `Time is 2x.`

- **Set the window.** Launch `drive.sh harvest 1280x720`. Click `Settings`, open `Video`, and choose `1280 x 720`. Close the card. The `Wallet` label reads `Brains 0    Coins 0    Eyes 0` before the first scoop.
- **Skip the guided tutorial.** After video settings close, the journey calls `skip_tutorial` so sim hold does not block growth.
- **Wait for auto-harvest.** At 2x speed the wallet shows more brains or more coins than before. The journey fails if that does not happen within 90 seconds.
- **Proof.** Save `farm-1280x720.png`, `wallet-before.txt`, `wallet-after.txt`, and `save.json`. The png is 1280 by 720. The save's brains or coins match the wallet and are not both zero.

## Gotchas

- Online growth finishes one cycle and waits. It does not bank extra cycles until the player scoops.
- The starter potato finishes first. The journey clicks whichever plot is ready, not a fixed index.
- `SPUD_CAPTURE=1` paints a posed field and does not write a save. That run proves nothing about harvest.
- A plot that is still growing accepts the click. The status line says `Still cooking. The dirt is not rushed.` The wallet stays at zero. That is a failure for a harvest proof, not a retry hint.
- A fresh game starts with the status line `Click a ripe potato. The eyes are decorative. Probably.` A scoop replaces it. The hint stays gone once the save has grown spuds, counted brains, eyes, or a rebirth.
- A scoop shows a floating number and flies brains and coins toward the wallet when reduced flashing is off. The wallet and the save still change when that motion is off. Launch starts the music bed, and a scoop plays the harvest sound. This journey does not assert the sound.