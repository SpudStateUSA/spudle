# Art kit (M6)

Every driven screen uses the shared Theme from `ShellTheme.build`. The title shows `TitleWordmark` on `title_bg.png`. Farm plots play `PlotSheets`. The hero idle body is `idle_front/body.png` from rig data. `assets/art_drop` must not exist.

## Sub-features

- Shared Theme with Lilita One and kit StyleBoxTexture buttons/panels.
- Tooltip popups use a flat cream TooltipPanel (no `tooltip.png` 9-slice seam).
- Title logo and pause title textures from the UI kit.
- Farm plot strips empty/planted/grow/ready/harvest from `assets/plots/`.
- Hero cutout bodies from `assets/hero_rig/` via `rig.json`.

## How to get to it (user POV)

Launch the game. The title screen shows the logo, Play, Settings, and Quit. Play opens the farm. Open Settings for the pause title. Scoop a ripe plot to see plot sheet motion. Raid to see the walking hero.

## Driving it with drive.sh

`doctor` calls `_prove_art` once the window is ready, then exits. `harvest`, `crew`, `rebirth`, and `milestone` call the same check, shoot `title-*` on the title screen at the requested size, press Play, then open settings and shoot `pause-*`. The check fails if Play is missing, if the farm or Wallet is visible on that boot, if the theme font is not Lilita One, if `TitleWordmark` or `PauseTitle` has the wrong asset, if plot ready frames are not `plot_ready.png`, if the hero body is not `idle_front/body.png`, if the settings card or Quit button is not the kit texture, or if `res://assets/art_drop` exists. The pause shot waits until the viewport center is the panel fill, so a cleared frame at the new resolution does not count. Option rows use the soil button so Resume stays the one green control. Lab and battle shots already come from crew and milestone.

## Gotchas

Enemy, crew portrait, and background art stay on placeholders on purpose. Cheer/startled exist only as static poses under `assets/poses/`.
