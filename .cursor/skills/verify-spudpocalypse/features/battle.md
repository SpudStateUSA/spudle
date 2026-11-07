# Town raid

A raid sends pile spuds at a town. Scooping raises a lifetime count and fills the pile. That count stays up when they march. The fight plays itself. The player can huddle the spuds, cheer, change speed, or skip. A results card then pays brains and coins. Survivors return to the pile. The dead stay gone.

## Sub-features

- `raid-quick` Before the **first rebirth**, tapping **Raid** starts a **quick march** to the next unlocked town with an auto squad from the pile (full **RaidPicker** only after that). Tutorial step proof: `docs/proof/m7/tutorial-raid_quick-<w>x<h>.png`.
- `raid-open` opens the town list once enough spuds have been scooped.
- `raid-squad` sends up to six pile spuds to Grubhollow. Spuds past that cap stay home.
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
- No raid is already on cooldown (`state.raid_wait` is zero). While the squad is walking home the farm **Raid** nav is greyed out; hover shows remaining time (`Raid.walk_home_tooltip`). A fresh data dir satisfies this.
- Settings is closed.

- **Open the list.** Click `RaidButton`. `RaidPicker` is visible. If the status line says `Grow a few more spuds before they march.` or `The pile is empty. Scoop a few more.`, scoop again and retry until the picker opens. Fail after 2 minutes.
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
- Reduced flashing is off in a fresh settings file. The hit flash may show. Do not cover it with a scripted mute of the effect. A landed hit also plays the hit sound on the SFX bus, and that sound still plays when reduced flashing removes the pink tint.
- The town list and the results card ease open unless reduced flashing is on. A huddle shakes the field when screen shake is on and reduced flashing is off. The drive steps do not click those effects.
- `pose_battle_shot` is a capture hook. It is not a player path, and this journey must not call it.
