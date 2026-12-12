# Rebirth

Rebirth banks eyes from the fertilizer this life has counted, then resets the field. Eyes and the permanent upgrades stay. A brand new life has nothing to bank, so the button stays shut.

## Sub-features

- `rebirth-open` opens the card from the farm bar.
- `rebirth-empty` keeps `DoRebirth` disabled until this life would bank at least one eye. That takes 32000 counted fertilizer. A fresh game is still at zero, so the button is shut.
- `rebirth-copy` tells the player the field and shop levels reset to Potato; Eyes, rebirth upgrades, and your collection stay.
- `rebirth-confirm` **Rebirth now** always opens a confirm dimmer first (cannot be disabled). Proof: `docs/proof/shop-max/`.

## How to get to it (user POV)

- Click `Rebirth` on the bottom bar.
- Read the eyes line.
- Click `Not yet` to close the card.

## Driving it with drive.sh

Preconditions:

- A fresh data dir. The wallet is `Fertilizer 0    Coins 0    Eyes 0`.
- Settings is closed.

- **Set the window.** Launch `drive.sh rebirth 1280x720` or `drive.sh rebirth 3840x2160`. Choose that size on the Video tab and close settings.
- **Open the card.** Click `RebirthButton`. `RebirthCard` is visible.
- **Proof.** `DoRebirth` is disabled. A label contains `Eyes 0` and `bank 0`. `HeroRig` is still playing `idle`. Save `rebirth-<width>x<height>.png` at the requested size. Click `RebirthClose`.

## Gotchas

- The live window does not grind out 32000 counted fertilizer. The sim in `scripts/sim/balance_sim.gd` is the proof that later lives reach 2000 fertilizer sooner.
- With tooltips on, each upgrade row and its button repeat the catalog description. A shortfall is also written on the row. A successful rebirth shows `Banked N eyes. The field is new.` and a `+N eyes` label. Reduced flashing keeps that label still. The fresh-game drive does not confirm a rebirth.
- Buying an upgrade and confirming a rebirth are headless tests in `scripts/tests/run_tests.gd`. The window proves the card a new player sees.
