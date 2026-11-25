# Shop

The shop lists questionable improvements. The player buys one when the wallet can pay. The level on that row goes up, and the wallet goes down.

## Sub-features

- `shop-see` shows a price on every upgrade row.
- `shop-buy` buys the first row the wallet can afford.
- `shop-batch` defaults to **Max**, remembers the last **1× / 5× / 20× / 100× / Max** choice in settings, and labels each buy button with **level count + total cost**.
- `shop-persist` keeps that level in the save.
- `shop-no-confirm` shop rows never open a spend confirm, even above the old large-spend threshold.
- `farm-upgrade-confirm` and `rebirth-confirm` always dim the field first (cannot be turned off in settings). Proof: `docs/proof/shop-max/`.

## How to get to it (user POV)

- Look at the right-hand list titled `Questionable improvements`.
- Click a button whose text starts with `Buy`.

## Driving it with drive.sh

Preconditions:

- A harvest has already changed the wallet in this same window.
- No shop spend confirm is expected. Destructive farm upgrade and rebirth confirms are separate.

- **Wait until a price is payable.** Keep scooping ripe plots with `ScoopButton`. Stop when some `Buy_<id>` button is enabled and its text starts with `Buy`. Fail if none enable within 5 minutes.
- **Buy it.** Click that button. Do not pause first. A pause key on the same beat replaces the status line and hides the purchase.
- **Proof.** `save.json` records that upgrade above level zero, and the `Wallet` label is lower than it was the moment before the click.

## Gotchas

- The cheapest rows cost 30. One scoop is not enough. Waiting on the clock is the player path. Do not add currency from a script.
- A maxed row says `Maxed` and is disabled. Do not click it.
- Hold-to-confirm is off in a fresh settings file. A short click is enough.
- A buy punches the wallet and plays the buy sound. The proof is still the saved level and the lower wallet. A row the wallet cannot pay says `Short` on the description. With tooltips on, the row and the button repeat that description.
