# Spudle rename — compatibility and user data

Player-facing title and export product name are **Spudle** (`GameTitle.NAME`, `project.godot`, Windows `application/product_name`, `build/Spudle.exe`).

## Godot `user://` paths (verified)

`config/name=Spudle` moves the **active** data folder to `app_userdata/Spudle` (not `Spudpocalypse`). Example (Linux editor):

- **Current:** `~/.local/share/godot/app_userdata/Spudle/`
- **Legacy:** `~/.local/share/godot/app_userdata/Spudpocalypse/`

Same **filenames** inside each folder: `spudpocalypse_save.json`, `settings.cfg` (`SaveGame.DEFAULT_PATH`, `GameSettings.PATH`).

Print live paths:  
`godot --headless --path . --script res://scripts/tests/dev/print_user_data_paths.gd`

## One-time migration (P0)

On startup (`UserDataCompat.migrate_legacy_user_data` in `shell.gd`, before load): if a file exists under legacy **and** is **missing** under current `user://`, copy it across. **Never** overwrite an existing destination file (no progress wipe). Skipped when `SPUD_CAPTURE=1` or `SPUD_SAVE` is set.

## Unchanged identifiers

| Identifier | Notes |
|------------|--------|
| Save/settings **filenames** | Still `spudpocalypse_save.json` / `settings.cfg` inside the active userdata folder |
| `SPUD_*` env vars | Dev/capture/verify tooling |
| GitHub repo slug | External |
| `.cursor/skills/verify-spudpocalypse/` | Skill folder name |

## UI title

The title screen shows the Grok **Spudle** wordmark raster (`spudle-wordmark-2x.png`) on the painted title plate. The farm HUD still uses the **Spudle** label (`GameTitle.NAME`).
