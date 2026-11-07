# Blast radius — M7 clarity / pacing (full diff)

Subsystems touched (dependency order):

1. **Tutorial** — `scripts/tutorial/tutorial.gd`: v3 seven-beat flow; `nav_unlocked` vs `system_visible` / `nav_interactive`; `reset_shot` for screenshot poses; lab after first rebirth; migration.
2. **Shell** — `scripts/ui/shell.gd`: quick raid for `rebirths < 1`; lab gate; `_handle_settings_back`; battle dismiss sync; `pose_tutorial` (raid_quick no auto-march for screenshots); `pose_gated_nav`, `pose_offline_welcome`, `pose_spend_confirm` (pt6 modal capture).
3. **User data (SC-26)** — `UserDataCompat.migrate_between`: save-json **family** (primary/tmp/bak) copies only when **none** of those files exist on the destination; corrupt tmp/bak blocks legacy primary migration. `settings.cfg` is **missing-only** (separate from save family). `SaveGame.read_dict` legacy fallback only when default save family is absent. Tests: `suites/save_game_tests.gd`, startup migrate+load in `suites/user_data_tests.gd`; `print_user_data_paths.gd`.
4. **Crew tooltips (PT7-2 / SC-28)** — `scripts/ui/tooltip_wrap.gd` + `crew_card.gd`: `_make_custom_tooltip` panels match kit `TooltipPanel` (cream field, dark body copy, single frame); viewport-clamped wrap; contrast assert in `run_tests.gd`.
5. **Farm view** — `scripts/ui/farm_view.gd`: bottom nav always visible; locked slots muted + lock tooltip; raid keeps fist icon when locked; scoop chip / crew copy; **PT7-6** `RaidReturnChip` beside Raid (`Raid.walk_home_chip_text`, `state.raid_wait`); **PT7-5** **Grok** plate `assets/farm/farm_background.png` (**1280×720**); `FarmBackground` **COVERED**, `z_index` 0 (not behind the scene fill), sized to `IsoField`; `setup` builds chrome once; `shell.gd` **SPUD_EXPORT_CHECK** texture when file present; proofs `docs/proof/pt7-farm-starter-*` / `pt7-farm-max12-*` via `capture_pt7_farm_proofs.gd` under xvfb.
6. **Raid** — `scripts/battle/raid.gd`: `first_unlocked_town_id`, `auto_squad`.
7. **Battle view** — `scripts/ui/battle_view.gd`: `showing_results`, `dismiss_results_overlay`.
8. **Save** — `scripts/economy/farm.gd`: `SAVE_VERSION` **8** (`nav_force_locked` for proof-only gated nav).
9. **Tests** — `scripts/tests/run_tests.gd` (farm PNG FileAccess SHA256 **editor-only** in `_assert_farm_background_bytes`; `_assert_iso_hits` for exported `Texture2D` path + stretch; `_assert_crew_tooltip_wrap`; Keep-it cancel uses isolated `SPUD_SAVE` only), `tutorial_play.gd`, `suites/meta_tests.gd`, `suites/save_game_tests.gd`, `suites/user_data_tests.gd` (startup migration), `tutorial_play_slow.gd`.
10. **Proof tooling** — `scripts/tools/capture_util.gd` (`hover_for_tooltip`, `focus_for_tooltip`), `scripts/tests/dev/capture_pt7_ui_proofs.gd`, `capture_m7_proofs.gd`, `run_with_xvfb.sh`, `pt6_confirm_screenshots.gd` (+ `docs/proof/m7/*`, `docs/proof/pt7-ui/*`).
11. **Docs** — `docs/specs/m7-clarity-pacing.md`, `docs/specs/spudle-pt7-crew-collection.md` (PT7-7 Unlimited FPS removal), `docs/proof/m7/pt6-playtest6.md`, `.cursor/skills/verify-spudpocalypse/features/*.md`.
12. **Settings / FPS (PT7-7)** — `scripts/settings/game_settings.gd` (`FPS_CAPS` without `0`, `normalize_fps_cap`), `scripts/settings/settings_apply.gd` (finite `Engine.max_fps` only), `scripts/ui/settings_menu.gd` (no Unlimited label), `scripts/tests/suites/settings_tests.gd`, dev scripts `measure_fps_matrix.gd` / `measure_fps_window.gd` / `repro_fps_cap.gd`.

Risks: nav visibility changes affect every farm screenshot and chrome assertions; tutorial `system_visible` semantics changed (meta tests updated).
