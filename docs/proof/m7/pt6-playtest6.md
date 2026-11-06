# M7 Playtest 6 evidence

## verify-spudpocalypse

- Ran `bash .cursor/skills/verify-spudpocalypse/drive.sh doctor` → **VERIFY doctor OK** (see terminal output; Mesa/llvmpipe warns that VSync mode cannot be changed).

## PT6-1 — FPS cap and VSync

- Automated regression: `scripts/tests/suites/settings_tests.gd` `_test_fps_cap_apply` covers caps **30 / 60 / 0** × **vsync on/off** for `Engine.max_fps` (headless cannot assert `DisplayServer.window_get_vsync_mode` reliably).
- Drive log (X11 + Mesa llvmpipe): `pt6-fps-matrix.log`. Unlimited (`cap=0`) runs **above** the 60/30 caps in average FPS (~78–80 vs 60/30) while `Engine.max_fps=0`. The log also shows **“Could not set V-Sync mode”** from the Linux GL stack; on a 144 Hz Windows desktop with a real driver, use the same script (`scripts/tests/dev/measure_fps_matrix.gd`) to compare average FPS vs refresh when **Unlimited** and **VSync off** are selected—if the measured average stays near **144 Hz**, treat that as the compositor or presentation path capping the window (document with that log).

## PT6-2 — Max extra plots vs nav

- **Automation:** After the Esc regression, `scripts/tests/run_tests.gd` runs `MaxUpgradesBot.max_all_catalog`, resizes to **1280×720**, **1920×1080**, and **2560×1440**, and asserts `FarmView.assert_max_plot_field_clearance()` is empty (no plot mound / label / growth bar rect intersects Scoop or bottom-nav buttons).
- **Stale-bar repro script:** `scripts/tests/dev/pt6_repro_layout_stale_nav.gd` (under `xvfb-run`) forces BottomBar to the wrong Y to surface `PT6_2_FAIL...` on broken ordering; with the fix it exits **2** with an empty `PT6_REPRO_RESULT`.
- **Screenshots** (max upgrades, farm, Xvfb): `max-upgrades-field-1280x720.png`, `max-upgrades-field-1920x1080.png`, `max-upgrades-field-2560x1440.png`. Capture: `Godot -s res://scripts/tests/dev/max_upgrades_bot.gd` (needs a display; use `xvfb-run -a` in CI-like environments).

## PT6-3 — Esc and settings

- Regression: deferred `Viewport.push_input` for the bound **settings_back** key after `_enter_farm`, in `scripts/tests/run_tests.gd` (state machine `_setup_esc_regression` / `_tick_esc_regression`).

## PT6-4 — Spend confirm body

- Catalog-wide non-empty effect line + **icon resource exists** (UpgradeConfirm path): `scripts/tests/suites/meta_tests.gd`.
- Shell: one-line body `"%s. %s" % [effect, cost]` with `confirm_cost` hidden; icon loaded only if `ResourceLoader.exists(path)` (`scripts/ui/shell.gd`).
- Screenshots: `pt6-spend-confirm-1280x720.png`, `pt6-spend-confirm-1920x1080.png`, `pt6-spend-confirm-2560x1440.png` (`res://scripts/tests/dev/pt6_confirm_screenshots.gd` → `Shell.pose_spend_confirm()` under `scripts/tests/dev/run_with_xvfb.sh`).

## Export smoke

- Updated `export-smoke.log` from a local **export-release Linux** binary with `SPUD_EXPORT_CHECK=1 timeout 12 ./build/Spudpocalypse.x86_64 --headless --audio-driver Dummy` (same shape as CI **export-windows** grep). Log includes the `export_smoke: SPUD_EXPORT_CHECK finished...` line; expect **no** `ERROR:` lines except the known **resources still in use at exit** message if that line appears in the captured stderr.

## Save format

- Farm save is **v8** (`Farm.SAVE_VERSION`) for M7 tutorial / pacing fields (adds `nav_force_locked` for proof-only gated nav).
