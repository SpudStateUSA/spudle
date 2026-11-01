# Town raid

A raid spends grown spuds on a town. The fight plays itself. The player can huddle the spuds, cheer, change speed, or skip. A results card then pays brains and coins back to the farm.

## Sub-features

- `raid-open` opens the town list once enough spuds have been scooped.
- `raid-squad` sends the whole pile to Grubhollow.
- `raid-fight` shows walk and attack clips and accepts rally.
- `raid-finish` skips to a win card and updates the wallet and the save.

## How to get to it (user POV)

- Click `Raid the towns`, or press `N` when the picker is closed.
- Choose Grubhollow.
- Add spuds with the plus buttons, then click `March`.
- Click `Spud huddle` during the fight.
- Click `Skip` or press `N` to finish.
- Click `Back to the dirt` on the results card.

## Driving it with drive.sh

Preconditions:

- The same window has scooped at least four spuds, so Grubhollow is open.
- The pile is not empty.
- No raid is already on cooldown. A fresh data dir satisfies this.
- Settings is closed.

- **Open the list.** Click `RaidButton`. `RaidPicker` is visible. If the status line still says the pile is short, scoop again and retry until the picker opens. Fail after 4 minutes.
- **Fill the squad.** Click `Town_grubhollow`. Click each visible `SquadPlus_<type id>` until `MarchButton` is enabled and every plus button is disabled or the squad is full.
- **March.** Click `MarchButton`. `BattleView` is visible and `RaidPicker` is not.
- **Watch the fight.** Wait until a sprite on `BattleView` is playing `walk` or `attack`. Save `battle-<width>x<height>.png` before skipping.
- **Rally.** Click `RallyButton` while it is enabled.
- **Finish.** Click `SkipButton`. `ResultsCard` is visible. A label contains `Grubhollow` and `yields`.
- **Proof.** Save `results-<width>x<height>.png`. The wallet's brains and coins are higher than they were at the march. `save.json` has a Grubhollow win. Then click `ResultsDismiss`.

`drive.sh milestone 1280x720` and `drive.sh milestone 3840x2160` each run this once, after the farm, shop, and settings steps.

## Gotchas

- A loss card says the town kept its snacks. For this journey that is a failure. Do not change the assertion into "either outcome".
- The skip key and the raid button share `N`. Pressing `N` on the results card closes it. The journey clicks `Skip` so the card stays up for the screenshot.
- Cooldown after a raid is five minutes. Prove a second raid in a new data dir, not by waiting in the same one.
- Reduced flashing is off in a fresh settings file. The hit flash may show. Do not cover it with a scripted mute of the effect.
- `pose_battle_shot` is a capture hook. It is not a player path, and this journey must not call it.
