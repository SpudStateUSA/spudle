# Regions

The raid list is three regions. The Heartland is the three original towns. The Salt Fen pays one and a half brains and opens after Bilge Orchard falls. Cinder Terrace makes its defenders tougher and opens after a rebirth.

## Sub-features

- `region-heartland` lists Grubhollow, Marrow Crossing, and Bilge Orchard.
- `region-salt-fen` shows Brine Dock and Wick Post, locked on Bilge until that win.
- `region-cinder` shows Kiln Row and Ash Gate, locked until a rebirth.

## How to get to it (user POV)

- Scoop until the raid button opens the town list.
- Read the region headings and the lock lines under the towns that are still shut. A shut town button reads `Locked.` plus the town name and stays disabled. Salt Fen's heading includes the brains multiplier. Cinder Terrace's heading includes the toughness multiplier.

## Driving it with drive.sh

Preconditions:

- The milestone journey has scooped enough spuds for Grubhollow to open.
- No rebirth has been taken. Cinder must still be shut.

- **Open the list.** `drive.sh milestone` reaches `RaidPicker` the same way as a town raid.
- **Proof.** `Region_heartland`, `Region_salt_fen`, and `Region_cinder_terrace` exist. `Lock_brine_dock` names Bilge. `Lock_kiln_row` names a rebirth. The journey prints `VERIFY regions locked` before it clicks Grubhollow.

## Gotchas

- A second town chain with an empty requirement would open with Grubhollow. Cinder's first town has an empty requirement on purpose, and the rebirth gate is what keeps it shut.
- The picker pays line for a salt fen town is the boosted purse. The milestone march stays on Grubhollow, whose purse is unchanged.
