# Spudle rename — compatibility and user data

Player-facing title and export product name are **Spudle** (`GameTitle.NAME`, `project.godot`, Windows `application/product_name`, `build/Spudle.exe`).

## Godot `user://` paths (verified)

`config/name=Spudle` moves the **active** data folder to `app_userdata/Spudle` (not `Spudpocalypse`). Example (Linux editor):

- **Current:** `~/.local/share/godot/app_userdata/Spudle/`
- **Legacy:** `~/.local/share/godot/app_userdata/Spudpocalypse/`

Same **filenames** inside each folder: `spudpocalypse_save.json`, `settings.cfg` (`SaveGame.DEFAULT_PATH`, `GameSettings.PATH`).

Print live paths from a running game: `OS.get_user_data_dir()` in the debugger, or read `UserDataCompat.path_report()` via the shell after load.

## One-time migration (P0)

On startup (`UserDataCompat.migrate_legacy_user_data` in `shell.gd`, before load): if a file exists under legacy **and** is **missing** under current `user://`, copy it across. **Never** overwrite an existing destination file (no progress wipe). Skipped when `SPUD_CAPTURE=1` or `SPUD_SAVE` is set.

## Unchanged identifiers (intentional)

These strings stay until a coordinated save-filename change (repository is **`SpudStateUSA/spudle`** on GitHub):

| Identifier | Why it stays |
|------------|----------------|
| `spudpocalypse_save.json` (and `.bak` / `.tmp`) | On-disk save family name; changing it would orphan player saves |
| `SaveGame.DEFAULT_PATH == user://spudpocalypse_save.json` | Runtime default matches filename above |
| `UserDataCompat.LEGACY_PROJECT_DIR == "Spudpocalypse"` | Godot folder name for pre-rename installs |
| `user_data_compat.gd` path report strings mentioning `Spudpocalypse` | Documents legacy layout for migration |
| User-data / save-migration tests pinning those names | Contract tests for compat |
| `verify-spudle` reading `spudpocalypse_save.json` in evidence | Same filename as production saves |
| GitHub repository slug | Canonical remote is **`SpudStateUSA/spudle`** (`https://github.com/SpudStateUSA/spudle`) |
| Historical `docs/decisions.tsv` rows | Audit log; not rewritten |
| Historical `docs/proof/**` filenames and copy (e.g. pt6-playtest6, export-smoke logs) | Point-in-time proof artifacts |
| `run_tests.gd` assertion message "legacy Spudpocalypse raster node" | Describes removed asset, not product name |

## UI title

The title screen shows the Grok **Spudle** wordmark raster (`spudle-wordmark-2x.png`) on the painted title plate. The farm HUD still uses the **Spudle** label (`GameTitle.NAME`).