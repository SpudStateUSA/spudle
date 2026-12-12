# Spudle user data

Player-facing title and export product name are **Spudle** (`GameTitle.NAME`, `project.godot`, Windows `application/product_name`, `build/Spudle.exe`).

## Folder and files

Godot stores player data under `app_userdata/Spudle` (Windows: `%APPDATA%\Godot\app_userdata\Spudle`).

| File | Role |
|------|------|
| `user://spudle_save.json` | Farm save (primary) |
| `user://spudle_save.json.tmp` | In-progress write |
| `user://spudle_save.json.bak`, `.bak.1`, `.bak.2` | Rotated backups |
| `user://settings.cfg` | Settings |

`SPUD_SAVE` overrides the save path for tests. `OS.get_user_data_dir()` prints the live folder in the debugger.
