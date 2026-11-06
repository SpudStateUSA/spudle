# Blast radius — M7 clarity / pacing (full diff)

Subsystems touched (dependency order):

1. **Tutorial** — `scripts/tutorial/tutorial.gd`: v3 seven-beat flow; `nav_unlocked` vs `system_visible` / `nav_interactive`; `reset_shot` for screenshot poses; lab after first rebirth; migration.
2. **Shell** — `scripts/ui/shell.gd`: quick raid for `rebirths < 1`; lab gate; `_handle_settings_back`; battle dismiss sync; `pose_tutorial` (raid_quick no auto-march for screenshots); `pose_gated_nav`, `pose_offline_welcome`, `pose_spend_confirm` (pt6 modal capture).
3. **Farm view** — `scripts/ui/farm_view.gd`: bottom nav always visible; locked slots muted + lock tooltip; raid keeps fist icon when locked; scoop chip / crew copy; **PT7-5** approved farm plate `assets/farm/farm_background.png` (**1672×941**; raw PNG SHA256 **editor-only** in `run_tests.gd`), `FarmBackground` `TextureRect` **STRETCH_KEEP_ASPECT_COVERED** + `IsoField.clip_contents`; `scripts/ui/shell.gd` **SPUD_EXPORT_CHECK** asserts `FarmBackground` texture, `pt7_farm_proof_prepare_starter` + tutorial dismiss for proofs; proofs `docs/proof/pt7-farm-starter-*` / `pt7-farm-max12-*` via `scripts/tests/dev/capture_pt7_farm_proofs.gd` (`SPUD_CAPTURE=1`); `assets/farm/README.md` + `scripts/install_farm_background_from_handoff.sh` document Agent Store path.
4. **Raid** — `scripts/battle/raid.gd`: `first_unlocked_town_id`, `auto_squad`.
5. **Battle view** — `scripts/ui/battle_view.gd`: `showing_results`, `dismiss_results_overlay`.
6. **Save** — `scripts/economy/farm.gd`: `SAVE_VERSION` **8** (`nav_force_locked` for proof-only gated nav).
7. **Tests** — `scripts/tests/run_tests.gd` (farm PNG FileAccess SHA256 **editor-only** in `_assert_farm_background_bytes`; `_assert_iso_hits` for exported `Texture2D` path + stretch), `tutorial_play.gd`, `suites/meta_tests.gd`, `tutorial_play_slow.gd`.
8. **Proof tooling** — `scripts/tests/dev/capture_m7_proofs.gd`, `scripts/tests/dev/run_with_xvfb.sh`, `scripts/tests/dev/pt6_confirm_screenshots.gd` (+ `docs/proof/m7/*`).
9. **Docs** — `docs/specs/m7-clarity-pacing.md`, `docs/specs/spudle-pt7-crew-collection.md` (PT7-7 Unlimited FPS removal), `docs/proof/m7/pt6-playtest6.md`, `.cursor/skills/verify-spudpocalypse/features/*.md`.
10. **Settings / FPS (PT7-7)** — `scripts/settings/game_settings.gd` (`FPS_CAPS` without `0`, `normalize_fps_cap`), `scripts/settings/settings_apply.gd` (finite `Engine.max_fps` only), `scripts/ui/settings_menu.gd` (no Unlimited label), `scripts/tests/suites/settings_tests.gd`, dev scripts `measure_fps_matrix.gd` / `measure_fps_window.gd` / `repro_fps_cap.gd`.

Risks: nav visibility changes affect every farm screenshot and chrome assertions; tutorial `system_visible` semantics changed (meta tests updated).
