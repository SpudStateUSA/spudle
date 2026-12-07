# Farm background plate (Heartland)

**Grok Heartland farm (Spud approved):** `farm_background.png` — **2560×1440** RGB. The **1280×720 painted plate is unchanged** and Critic-approved. This shipped file is **model-upscaled** from that plate (Real-ESRGAN anime x4, edge-weighted blend with the Lanczos source, light grain). It is **not a native 2560 paint**; the art tool used here only emits 1280×720. Runtime draws it **full-window under the frame** with `STRETCH_KEEP_ASPECT_COVERED` inside `PlateClip` (28 design px margin stays `#1c1814`).

SHA256: `b79ba30d271c86b2c06c66e7eb9defe06d14b0527806c4214338c959061711c3`

After replacing the file, run:

`godot --headless --path . --import --quit`

Proofs: `docs/proof/pt7-farm-starter-{720,1080,1440}.png`, `pt7-farm-max12-{720,1080,1440}.png` via `scripts/tests/dev/capture_pt7_farm_proofs.gd` (`bash scripts/tests/dev/run_with_xvfb.sh res://scripts/tests/dev/capture_pt7_farm_proofs.gd`).