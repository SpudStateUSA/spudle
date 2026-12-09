# Farm background plate (Heartland)

**Grok Heartland farm (Spud approved):** runtime plate `farm_background.png` — **2560×1440** RGB, **native painted** (six 1280×720 tiles stitched at 2×). Companion **`heartland-1920x1080.png`** is a **Lanczos downscale** of the native 2560 plate for the 1080p tier. The **1280×720 painted plate is unchanged** (Critic-approved source; not replaced in this pass).

SHA256:

- `farm_background.png` (2560×1440 native): `07e0359648d74d7f87199706892ae1b3eab0aa43e5030a83d27ed5575543a729`
- `heartland-1920x1080.png` (Lanczos from 2560): `a4c7cf53cdda1ef06bebd2772ec1009652b122acfce091705504407cd4c6568f`

After replacing either file, run:

`godot --headless --path . --import --quit`

Runtime draws `farm_background.png` **full-window under the frame** with `STRETCH_KEEP_ASPECT_COVERED` inside `PlateClip` (28 design px margin stays `#1c1814`).

Proofs: `docs/proof/pt7-farm-starter-{720,1080,1440}.png`, `pt7-farm-max12-{720,1080,1440}.png` via `scripts/tests/dev/capture_pt7_farm_proofs.gd` (`bash scripts/tests/dev/run_with_xvfb.sh res://scripts/tests/dev/capture_pt7_farm_proofs.gd`).