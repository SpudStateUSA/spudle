# Spudle — Crew clarity and collection (PT7)

Goal: Make Crew roles and owned potatoes understandable without trial and error.
User: Spud playing the Windows idle game.
Scope: PT7-1 icons throughout Crew consistent with upgrade-shop style; PT7-2 hover/focus help with real role effects, costs and assignment behavior; PT7-3 an easily found collection view listing owned potato types, quantities, rarity, and available/assigned/deployed counts where supported. Explain every rarity's actual gameplay effects using catalog/simulation rules; explicitly state cosmetic/no-effect distinctions if applicable. Combine with approved Spudle rename spec.
Out of scope: inventing rarity bonuses, economy rebalance, changing ownership semantics, new potato art packs, publishing, or save wipe.
Stack: current Godot project, existing UI components and catalog; deterministic collection presentation separate from UI.
Milestones: reproduce missing discoverability with verify-spudpocalypse; implement icons/help/collection and tests; capture UI at 720p/1080p/1440p; review CI, regression proof, and blast radius; install reviewed build preserving save.
Done when: every Crew role has meaningful icon/help; collection accurately reflects owned and allocated potatoes and actual rarity effects; old saves work; tooltips stay readable and within viewport; no layout regressions; verification feature map and PR evidence updated; tests/CI green.
Spec gate: Spud approves scope before build. Same existing Project workstream; no new cloud agent until approved.

## PT7-4 — Upgrade multi-buy (added Nov 6, 3:14 PM PT)
- Upgrade-shop selector: 1x, 5x, 20x, 100x, Max; default 1x.
- Quote actual batch quantity and cumulative price from existing cost curves; do not multiply current unit price blindly. Buy up to selected quantity bounded by affordability and level cap; make actual quantity visible before spending.
- Max buys all currently affordable levels, bounded by cap, with safe/efficient handling of large wallets.
- Spend confirmation covers actual batch quantity and total cost; cancel makes no changes.
- Tests: exact-cost boundary, insufficient funds, partial batches, level caps, mixed currencies if supported, Max, save compatibility, and confirmation accept/cancel. No balance changes.

## PT7-5 — Farm background and plot placement
Spud approved moving the farm background into this pass and leaving all other unfinished art for the following pass. Address the farm as a composition, not just a decorative image behind the existing coordinates: coherent background ground plane, readable plot positions, spacing and perspective, and legible HUD overlays. Preserve gameplay and hit targets. Verify initial and maximum plot counts at 1280x720, 1920x1080 and 2560x1440; labels/bars/mounds must not intersect Scoop/nav/shop/tutorial. Obtain Critic review of background/layout proofs when implementation is ready. No wider art overhaul in this pass.

**Source:** Approved farm plate at **1672×941** (`assets/farm/farm_background.png`) — original resolution, no upscale, no UI baked into the texture. **Workers:** copy from Agent Store `<store>/media/m7/farm-original.png` (see `assets/farm/README.md`). Optionally install from coordinator zip via `scripts/install_farm_background_from_handoff.sh` (verifies `farm.png` SHA256 before copy). **`run_tests.gd`:** **editor-only** FileAccess SHA256 + raw `Image.load` on the PNG (source is not inside exported PCK — do not treat that as an export guarantee); in all builds `_assert_iso_hits` asserts `ResourceLoader` + `FarmBackground` texture + **COVERED** stretch. **`SPUD_EXPORT_CHECK`:** fails with `ERROR` + nonzero exit if `FarmBackground` is missing or texture-null after `_enter_farm`. **Runtime:** `FarmBackground` is a `TextureRect` behind plots and `HeroRig` on `IsoField`, full rect, `TextureRect.EXPAND_IGNORE_SIZE` + **`TextureRect.STRETCH_KEEP_ASPECT_COVERED`** (uniform **cover**: fill the field, **crop** overflow at `IsoField` edges because `clip_contents` is on). Godot’s **`STRETCH_KEEP_ASPECT_CENTERED` is *contain*** (letterbox) — **not** used here. **Filtering:** linear with mipmaps on imported texture. This is **not** native 2560×1440 art; proofs at 1440p are the **1672×941** plate scaled at runtime. **Readable HUD proofs (starter + max plots):** `docs/proof/pt7-farm-starter-{720,1080,1440}.png`, `pt7-farm-max12-{720,1080,1440}.png` (regenerate: `bash scripts/tests/dev/run_with_xvfb.sh res://scripts/tests/dev/capture_pt7_farm_proofs.gd` — sets `SPUD_CAPTURE=1` + `SPUD_PT7_FARM_PROOF=1`, finishes the tutorial for composition, **resets starter state per resolution** to `starting_plots`, asserts **4 vs `max_plots`** before each shot). **Max-plot clearance** vs bottom nav at the same three sizes is asserted in `run_tests.gd` via `FarmView.assert_max_plot_field_clearance`; regenerate `docs/proof/m7/max-upgrades-field-<w>x<h>.png` with `scripts/tests/dev/max_upgrades_bot.gd` when updating those shots.

## PT7-6 — Raid return status
Make deployed-team return time visible from farm without requiring the Raid screen. Preferred placement is a compact "Raid returns in…" indicator beside Raid nav, with fuller status in Raid; verify layout and choose a better location if nav space conflicts. Derive remaining time from actual raid state/timestamps, not a separate display timer. Update while visible, support save/reload/offline progression, clamp zero and transition to results-ready/returned state consistent with existing mechanics. Hide idle status. Test idle/deployed/near-return/returned, reload and offline elapsed; capture starter/max-plot layouts at three target sizes. Do not alter raid duration or outcomes.

## PT7-7 — Remove Unlimited FPS (Nov 6 2026 ~3:19 PM PT)
**Spud:** Unlimited FPS still hard-locks at ~144 Hz on Windows; permits **removing** Unlimited rather than more driver/compositor work (not a high-FPS game).

**Dev Desk:** **REMOVE** the Unlimited option — no renewed driver/compositor investigation. Preserve **explicit FPS caps** and **VSync** behavior that already work.

**Implementation:**
- **No "Unlimited"** in settings dropdown / help / current docs — no promise of uncapped FPS remains.
- **Normalize legacy saves:** `fps_cap = 0` (old Unlimited) migrates to **default 60** (or another existing supported cap if product defines none at 60 — use existing supported default consistently).
- **Displayed selection** must match **applied** `Engine.max_fps` / VSync after load and after apply.
- **Reproduce before edit:** verify-spudpocalypse or failing test — **paste failure**, then **same command passing** after fix.
- **Tests:** option list has no Unlimited; migration from old 0; `apply_display` caps + VSync; displayed vs applied.
- **Do not** invent a 144 Hz root cause in PR copy.

**Done when:** No Unlimited in UI/docs; old config loads safely; regression evidence in PR (plus blast-radius as for rest of pass).

## Start approved — Nov 6 2026 3:18 PM PT
Spud explicitly said "you can start on the changes as well." This supersedes earlier awaiting-start notes. Approved scope: rename + PT7-1..7 (PT7-7 added Nov 6 ~3:19 PM PT per Spud/Dev Desk). Farm layout/background is current-pass scope; other art remains deferred. The farm plate is approved handoff art (`assets/farm/farm_background.png`, install via `scripts/install_farm_background_from_handoff.sh` with SHA256 verification); Salt Fen and Cinder Terrace stay the next art pass.
