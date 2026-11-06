# M7 Playtest 6 evidence

## verify-spudpocalypse

- Ran `bash .cursor/skills/verify-spudpocalypse/drive.sh doctor` → **VERIFY doctor OK** (see terminal output; Mesa/llvmpipe warns that VSync mode cannot be changed).

## PT6-1 — FPS cap and VSync

- Automated regression: `scripts/tests/suites/settings_tests.gd` `_test_fps_cap_apply` covers caps **30 / 60 / 0** × **vsync on/off** for `Engine.max_fps` (headless cannot assert `DisplayServer.window_get_vsync_mode` reliably).
- Drive log (X11 + Mesa llvmpipe): `pt6-fps-matrix.log`. Unlimited (`cap=0`) runs **above** the 60/30 caps in average FPS (~78–80 vs 60/30) while `Engine.max_fps=0`. The log also shows **“Could not set V-Sync mode”** from the Linux GL stack; on a 144 Hz Windows desktop with a real driver, use the same script (`scripts/tests/dev/measure_fps_matrix.gd`) to compare average FPS vs refresh when **Unlimited** and **VSync off** are selected—if the measured average stays near **144 Hz**, treat that as the compositor or presentation path capping the window (document with that log).

## PT6-2 — Max extra plots vs nav

- Screenshots (maxed upgrades, farm): `max-upgrades-field-1280x720.png`, `max-upgrades-field-1920x1080.png`, `max-upgrades-field-2560x1440.png`.

## PT6-3 — Esc and settings

- Regression: deferred `Viewport.push_input` for the bound **settings_back** key after `_enter_farm`, in `scripts/tests/run_tests.gd` (state machine `_setup_esc_regression` / `_tick_esc_regression`).

## PT6-4 — Spend confirm body

- Catalog-wide non-empty effect line + icon path: `scripts/tests/suites/meta_tests.gd` (with `UpgradeConfirm`).
- Screenshots: `pt6-spend-confirm-1280x720.png`, `pt6-spend-confirm-1920x1080.png`.

## Export smoke

- Updated `export-smoke.log` from local `SPUD_EXPORT_CHECK=1` run (matches CI **export-windows** smoke: no `ERROR:` lines except the known Godot resource-at-exit message).

## Save format

- Farm save remains **v6** (`Farm.SAVE_VERSION`).
