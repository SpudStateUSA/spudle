# Mutation lab

The lab spends brains and coins once to unlock a catalog spud. Sleepy Russet is the first recipe. After that it can be planted and marched. A second purchase does not spend.

## Sub-features

- `lab-open` opens the lab with `M`.
- `lab-research` buys Sleepy Russet when the wallet can pay.
- `lab-save` writes that unlock into the save.

## How to get to it (user POV)

- Press `M`, or use the Controls row `Open the mutation lab`.
- Read the Sleepy Russet price, rarity, and trait.
- Click `Research` when it is enabled.
- The row then says it is already in the dirt.

## Driving it with drive.sh

Preconditions:

- The crew journey has already put one spud on scoop duty, so ripe plots keep getting harvested at double time.
- The lab card is open.

- **Wait for the price.** `Research_sleepy_russet` starts disabled. Leave it. Fail if it is still disabled after 4 minutes.
- **Research.** Click that button. Do not close the card first.
- **Proof.** `save.json` has `sleepy_russet` unlocked. The wallet total is lower than it was at the click. `lab-<width>x<height>.png` shows the card at the requested size.

## Gotchas

- The button's enabled state follows the wallet while the card is open.
- Parents of later recipes stay locked until those parents are unlocked. The row shows `The parent spuds are still locked.` while that is true. Sleepy Russet's parent is a starter, so it is the one this journey can buy.
- A locked spud is refused if you try to march it. This journey does not march it.
