# Spudle: guided tutorial and clarity pass (playtest 2)

Status: APPROVED by Spud 2026-11-04 11:06 PM PT. Ships in M7 (PR #7), my call, delegated by Spud. Written 2026-11-04 11:05 PM PT.

## Goal
On a first play, a new player learns the whole loop step by step: grow, scoop, buy, crew, raid, lab, rebirth. The game waits until they do each step. Nobody should finish the tutorial wondering what a button does.

## User
Spud and first-time players on Windows at 1080p or 1440p.

## Today
`scripts/tutorial/coach.gd` shows 7 one-line marks. Each one is dismissed with a click and nothing waits for the player. It never covers the pile, the crew jobs, the lab, rebirth timing or what happens while the game is closed.

## Scope
1. **Guided tutorial, explicit state machine** (`scripts/tutorial/tutorial.gd`, pure logic, unit tested).
   - Each step has an id, a title, 1 or 2 short lines of explanation (why it matters, not just what to click), a target control, and a completion event.
   - During a step, everything except the target is dimmed and blocked. A spotlight cutout and an arrow point at the target. The step advances only when its event fires.
   - A progress label, "Step 3 of 12", plus Back, so the player can reread a step.
   - Steps (draft):
     1. Welcome and the farm in one line.
     2. Plots grow. Watch a bar fill (the first crop is sped up for the tutorial).
     3. Click a ripe plot to scoop it.
     4. Scooped spuds join your pile. This is your army.
     5. Scoop all the ripe ones at once.
     6. Coins and fertilizer. Buy your first upgrade (enough is granted to afford it).
     7. Buy a plot.
     8. The crew: put a spud on Scoop duty, and see it scoop for you.
     9. Raids: open Raid, pick a town, add fighters, March.
     10. Watch the fight, then use Spud huddle.
     11. Results: what the win paid and the cooldown.
     12. While you're away: plots keep growing for up to 2 hours.
     13. Coming later, previewed with a locked card each: the lab and rebirth.
   - Lab and rebirth get their own short forced mini-tutorials the first time they unlock.
   - Skip: not offered on the first run. After the tutorial is finished once, "Replay tutorial" in the pause menu replays it with a Skip button. Recommended: the forced flow is the point, and a skip would undo it.
   - Versioned save: `tutorial_version` and `tutorial_step`. Saves from an older version restart the new tutorial.
2. **Systems unlock in order.** The Raid, Crew, Lab and Rebirth buttons stay hidden until their tutorial step (or unlock), then appear with a one-time "New" badge and a one-line tip.
3. **A "How to play" card** in the pause menu: the loop in 6 lines with icons, a tooltip on every bottom-nav button and resource, and one line on each system.
4. **The Scoop button (PT2-1).** Hand-scooping is the early game. When Scoop duty can cover every plot, the button changes to a disabled "Crew is scooping" chip.
5. **Bug: harvests while away (PT2-1).** apply_offline pays fertilizer and coins but adds nothing to the pile. Make it add spuds the same way scooping does, respecting the pile cap. Regression test.
6. **Upgrade info (PT2-4).** Remove the tooltip on the whole upgrade row (farm_view.gd:667, row_copy.gd:17, which today just repeats `description`). **Do not add a new (i) icon.** Use the **existing round upgrade icon** at the left of each row (green circular badge with sprout) as the **only** hover and keyboard-focus target; hovering or focusing that icon shows a panel that explains the gameplay benefit with live numbers: the effect, the current and next level (e.g. "Plots finish 15% faster per level. Level 2: 30%, so a Russet takes 34s instead of 48s. Next level: 45%."), the max level, and whether it lasts through a rebirth. Text is generated from the `effect` and `per_level` values in data/upgrades.json, so it always matches the real math. Unit tests check every effect type. The same pattern applies to lab and rebirth rows using **their existing row icons**. Reference crop: coordinator handoff screenshot (not in repo); see `docs/proof/m7/` shop and tutorial proofs.
7. **Simplify:** look over the systems with Critic, and cut or merge anything that doesn't pull its weight. Propose each cut in the PR, and don't remove a system without Spud's OK.

## Out of scope
Background art (moved to the milestone after this), new crops or towns, balance changes beyond what the tutorial needs.

## Stack
Godot 4.7, GDScript. Tutorial logic is separate from the UI. It reuses the flat button kit from 2c1a42f.

## Milestones
A. Tutorial state machine plus tests. B. Spotlight overlay and step UI. C. Unlocking systems in order, the How to play card and tooltips. D. PT2-1 fixes. E. Critic review of the screenshots, then Spud playtests.

## Done when
- A fresh save can't leave the tutorial until all steps are done, and every step's event is covered by a test.
- Proof screenshots of every step at 1280x720, 1920x1080 and 2560x1440.
- 0 ERROR lines in the export smoke log, tests green, export-windows green.
- Spud plays it through from a wiped save and OKs it.

## Decision (resolved)
Spud left it to me: it ships in M7 on PR #7, so he tests one build, then it merges. The earlier option list follows for the record.

## Open question for Spud (old)
Where this goes: (a) add it to PR #7 before the merge, or (b) merge M7 as it is now and make this M8 "Tutorial", a fresh PR. Recommended: (b), because PR #7 is already 4,700 lines and a separate PR is easier to review and roll back.
