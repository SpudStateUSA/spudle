# Blast radius — collection loop milestone B

1. **Data** — `data/crops.json` adds `plain_potato` (starter "Potato"); `data/rules.json` starter pattern is only `plain_potato`; `data/mutations.json` sleepy parent is `plain_potato`; `data/zombie_types.json` adds plain combat row and updates sleepy parents; `data/balance_pacing.json` widens rebirth target and skips raid probes.
2. **Farm sim** — `scripts/economy/farm.gd` save v9, auto-harvest/replant after tutorial wallet step, migration strips pile/crew/raid state, wallet-only harvest.
3. **Raid pile** — `scripts/battle/raid.gd` `note_harvest` no longer fills `army` (grown counter kept for sim).
4. **Workers** — `scripts/economy/workers.gd` `retarget_all_plots` / `best_unlocked` for auto replant (crew jobs remain for balance sim only).
5. **Tutorial v4** — `scripts/tutorial/tutorial.gd` drops scoop/crew/raid steps; collection nav badge; wallet lesson runs sim + pays ripe plots; auto-harvest after lesson via `crew_acts`; coach targets `ResourcePill`.
6. **UI shell** — `scripts/ui/farm_view.gd` Collection/Lab/Rebirth nav only; no farm hero rig; `scripts/ui/crew_card.gd` + `crew_info.gd` roster-only collection; `scripts/ui/shell.gd` wallet tutorial events.
7. **Balance** — `scripts/sim/balance_pacing.gd` economy ticks without crew/raid bots.
8. **Tests** — `run_tests.gd`, suites (`meta`, `economy`, `combat`), `tutorial_play*.gd`; nav and save expectations updated for milestone B.
9. **Verify** — `.cursor/skills/verify-spudpocalypse/drive.gd` doctor/harvest skip the tutorial and wait on wallet auto-harvest; the tutorial journey poses `collection_open` and `rebirth_preview` instead of scoop chip.
10. **Cleanup (PR #8 pass)** — removed `pose_scoop_chip`, bulk `_on_scoop`, `ScoopButton` paint paths, M7 capture scoop-chip jobs; CI export artifact `Spudle.exe` / `Spudle-unsigned-windows`; regression `_test_pre_milestone_b_save` for version 8 crew/pile/raid payloads.
11. **PT9-5/6 (PR #8)** — `UpgradeInfo._example` reads `plot_crop_pattern`; player-facing lint for retired starter display names; `Rebirth.nav_soft_lock` keeps the rebirth nav tab clickable when `rebirths>=1` or `eyes>0`; proof `docs/proof/pt9/pt9-rebirth-tab-open-1280x720.png`.
12. **PT9-7 (PR #8)** — `RosterPortrait` + lab row portraits/unlock names; collection-only purpose header; optional `portrait` in `crops.json`; silhouette `potato_roster_silhouette.png`.
13. **PT9-8 (PR #8)** — mound-only `PlotView` (no name/rarity chrome); unified `field_crop_id`; save load normalizes mixed plot crops; collection/lab still show rarity.

Player-facing raid, scoop, and crew assignment UI are removed. Raid/crew types remain for headless balance and battle sim until later milestones.
