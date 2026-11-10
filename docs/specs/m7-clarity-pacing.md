# Spudpocalypse: clarity pass (streamline loop)

Status: APPROVED by Spud 2026-11-05 9:00 PM PT. Starts **after** Dev Desk verifies PT6 (PT6-2 layout hard gate). Spud OK 2026-11-06 3:19 AM PT: do **not** wait for his confirm. PT6-2 passed on `1ff3980`; PT6-4 confirm re-shoot is soft. Written 2026-11-05 9:00 PM PT. Study: `idle-battlers` upload / Project docs.

This file is kept in sync with the coordinator copy at `<store>/docs/specs/m7-clarity-pacing.md`.

## Goal

Make the core loop obvious and rewarding: grow → scoop → upgrades → raid → rebirth. Fewer visible systems early; Raid stays but is one-tap until post-rebirth.

## User

Spud and first-time Windows players at 1080p/1440p.

## Scope

1. **Gate bottom nav** — Crew / Raid / Lab / Rebirth hidden or locked with “Unlocks when …” until their beat. Farm + Scoop + shop first.
2. **Scoop → Crew handoff** — when scoop crew covers plots, Scoop becomes disabled “Crew is scooping” (or hidden). Copy on hire: Scoop becomes automatic.
3. **7-beat tutorial** — grow, scoop, upgrade, crew, one-tap raid, results, rebirth preview. Lab/rebirth minis only when unlocked. Shrink from 18 steps.
4. **One-tap early Raid** — Next town + auto squad from pile + March → results + cooldown. Full town/squad picker after first rebirth.
5. **Guided first rebirth** — prompt when eyes are juicy; preview “you’ll return stronger.”
6. **Offline welcome-back** — summary popup of growth/scoops/rewards while away.
7. **HUD loop sentence** + system tooltips (PT2-2).

## Out of scope

Removing Raid entirely. Background art (M8). New crops/towns. Balance retunes beyond what gating needs. PT5-2/3 (must ship first).

## Stack

Godot 4.7 GDScript. Spec-first; poteto-mode; verify-spudpocalypse + proof in PR; no merge without Dev Desk review (standing merge OK once green).

## Milestones

A. Spec + unlock table in data. B. Nav gating + Scoop→Crew. C. One-tap Raid. D. Tutorial shrink + rebirth guide + offline summary + HUD line. E. Spud playtest.

## Done when

Fresh save sees only farm/scoop/shop until unlocks fire; Scoop demoted when crew scoops; early Raid is one March; 7-beat tutorial events tested; offline popup on return; proof shots + CI green; Spud OK on wiped-save run.

## Decision

Spud: “go for it after these newest fixes land” = option 2 (clarity + one-tap Raid). Lab after first rebirth. No system cut beyond Scoop demotion / deferred picker without further OK.

## Implementation notes (repo)

- Main tutorial: `Tutorial.VERSION` **3**, `STEPS` length **7** (`scripts/tutorial/tutorial.gd`).
- **Lab** card/nav: gated until `state.rebirths >= 1` (after first rebirth).
- **Raid**: one-tap (`_quick_raid` in `shell.gd`) while `rebirths < 1`; full `RaidPicker` after first rebirth.
- Save bump: **`Farm.SAVE_VERSION` 8** adds `nav_force_locked` (proof-only early nav lock while `tutorial_done` is true). Earlier v7 fields remain for tutorial / pacing.
