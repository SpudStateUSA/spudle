# Crew

The crew is spare pile spuds on farm jobs. Scoop duty harvests ripe plots while the window is open. The assignment is written to the save.

## Sub-features

- `crew-scoop-copy` The crew card explains that **Scoop becomes automatic** when a spud is on scoop duty (see also farm scoop chip).
- `crew-open` opens the crew card from the bottom bar.
- `crew-assign` moves one scooped spud onto scoop duty.
- `crew-key` shows Open the crew on the Controls tab.
- `crew-tooltip` custom job help uses cream `TooltipWrap` panel (#f8efda) with dark body copy (#150801); proof `docs/proof/pt7-ui/pt7-crew-help-1080.png`.

## How to get to it (user POV)

- Scoop a ripe potato so the pile is not empty.
- Click `The crew`, or press `W`.
- Press `+` on scoop duty for that spud.
- Open Settings, then Controls, and read `Open the crew`.

## Driving it with drive.sh

Preconditions:

- `drive.sh doctor` has printed `VERIFY doctor OK` for this data dir, or this journey is about to.
- Double time is on after `T`.

- **Scoop.** Launch `drive.sh crew 1280x720` or `drive.sh crew 3840x2160`. Choose that size on Video. Press `T`. Click the first ripe plot.
- **Assign.** Click `CrewButton`. On `CrewCard`, click `JobPlus_harvest_<crop id>` for the crop now in the pile.
- **Proof.** `save.json` has that crop under `crew.harvest` with a count of at least 1. `crew-<width>x<height>.png` is the crew card at the requested size.
- **Key.** Press `M` is the lab journey. This journey then opens Controls and requires `Bind_open_workers` and the label `Open the crew`.

`drive.sh crew` continues into the lab research on the same window. The crew proof is the save write above.

## Gotchas

- Hired crew stays on the roster. A harvest does not add a march pile.
- Scoop duty does not pay again during away time. Away time already banks finished cycles inside the cap.
- The plus button exists only for a crop that is in the pile or already on that job.
- An empty pile still lists the four jobs at 0 / 4 and says `Nothing is in the pile yet. Scoop a ripe spud and it will wait here.`
