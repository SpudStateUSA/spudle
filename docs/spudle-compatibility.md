# Spudle rename — intentional compatibility identifiers

Player-facing title and export product name are **Spudle** (`GameTitle.NAME`, `project.godot`, Windows `application/product_name`, `build/Spudle.exe`).

These stay on the old **Spudpocalypse** naming for compatibility until a coordinated migration:

| Identifier | Why unchanged |
|------------|----------------|
| `user://spudpocalypse_save.json` | Existing player saves on disk (`SaveGame.DEFAULT_PATH`) |
| `SPUD_*` environment variables | Dev, capture, verify, and export tooling |
| GitHub repository / Cursor Project slug | External; not in this PR |
| `res://assets/ui/logo/logo_title.png` | Raster logo still reads “Spudpocalypse” until new art lands |
| `.cursor/skills/verify-spudpocalypse/` | Skill folder name; drive script path unchanged |

Old saves load without migration. Settings path is unchanged.
