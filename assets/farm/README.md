# Farm background plate (PT7-5)

**Grok main farm (Spud handoff Nov 7 2026):** `farm_background.png` — **1280×720** RGB. **Current plate (Nov 7 ~6:55 PM PT):** subtle ground texture + static perimeter rocks; animated foliage deferred. **Not** native 2560×1440 art; runtime **COVERED** scale only.

Reference SHA256 (sanity, not a mandate to restore rejected ChatGPT bytes):  
`1b34182a3933f3bf09302c2b302ee3968b4be0893a858c4ca99b31723c7bc78c`

Supersedes smooth base `fecb162…`. Agent Store:  
`<store>/media/m7/farm-grok-textured.png`

After replacing the file, run:

`godot --headless --path . --import --quit`

Proofs: `docs/proof/pt7-farm-starter-{720,1080,1440}.png`, `pt7-farm-max12-{720,1080,1440}.png` via `scripts/tests/dev/capture_pt7_farm_proofs.gd`.
