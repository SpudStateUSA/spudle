# Farm background plate (PT7-5)

**Grok main farm (Spud handoff Nov 7 2026):** `farm_background.png` — **1280×720** RGB. **Current plate (Nov 7 ~6:55 PM PT):** subtle ground texture + static perimeter rocks; animated foliage deferred. **Not** native 2560×1440 art; runtime **COVERED** scale only.

Reference SHA256 (sanity, not a mandate to restore rejected ChatGPT bytes):  
`1b34182a3933f3bf09302c2b302ee3968b4be0893a858c4ca99b31723c7bc78c`

Supersedes smooth base `fecb162…`. Handoff reference image is archived outside this repo (see proof shots under `docs/proof/pt7-farm-starter-*`).

After replacing the file, run:

`godot --headless --path . --import --quit`

Proofs: `docs/proof/pt7-farm-starter-{720,1080,1440}.png`, `pt7-farm-max12-{720,1080,1440}.png` via `scripts/tests/dev/capture_pt7_farm_proofs.gd` (`bash scripts/tests/dev/run_with_xvfb.sh res://scripts/tests/dev/capture_pt7_farm_proofs.gd`).

## Visibility fix (fail → pass)

**Fail (before):** `FarmView.setup` called `_build` on every proof reset, stacking `IsoField` / `BottomBar` / full-rect `ColorRect`. `FarmBackground.z_index = -20` drew behind that fill. Proofs showed dark ground, ghost plot clusters, and a stale nav bar. Headless `shoot_png` without X11 returns err 20 (no viewport image).

**Pass (after):** `setup` builds chrome once and only rebinds state. Plate `z_index` is 0 and is sized to `IsoField` each layout. Capture aborts if more than one field, bar, or plate is present, or if `shoot_png` fails. Re-shot proofs show the textured plate under 4 starter plots and under 12 max plots at 720 / 1080 / 1440.
