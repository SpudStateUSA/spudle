# Hero rig

The player's spud on the farm and in a fight is a cutout rig. `assets/hero_rig/rig.json` names each part file, pivot, parent, z-order, and rest pose. The idle set is the front view. The walk set is the three-quarter view. Blink lids are overlays. Each set has one body image, and the animation never swaps it.

## Sub-features

- `rig-idle` plays the idle clip on `HeroRig` after a scoop.
- `rig-walk` plays the walk clip on `HeroRig` during a fight.
- `rig-body` keeps `idle_front/body.png` on the idle body and `walk34/body.png` on the walk body.

## How to get to it (user POV)

- Look at the field. The hero stands on the dirt and bobs.
- March any town. The same hero walks at the near end of the lane while the squad fights.

## Driving it with drive.sh

Preconditions:

- The rig files are under `res://assets/hero_rig/`.
- `AnimLibrary.validate` accepts a row whose `rig` path is that file. The headless tests seek the idle clip and expect the blink lid on, then off, without a body change.

- **Farm.** `drive.sh harvest` and `drive.sh milestone` both fail if `HeroRig` is not playing `idle` with `idle_front/body.png` when the farm screenshot is taken.
- **Fight.** `drive.sh milestone` fails if `HeroRig` is not playing `walk` with `walk34/body.png` when the battle screenshot is taken.

## Gotchas

- Swapping `body.png` on disk is enough. The loader reads the path from `rig.json`. No frame strip is baked from the body.
- 1280x720 and 3840x2160 share the 1920 by 1080 layout, so the farm hero stays at x 48. A wider logical canvas, such as 3440x1440, moves the hero with the plots. Extra logical height does not drop it further.
- The crop plots still use the strip animations. The rig is only the hero.
