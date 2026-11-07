extends RefCounted
class_name UserDataCompat

## Godot maps `user://` to a per-project folder. With `config/name=Spudle` the default is
## `.../godot/app_userdata/Spudle` (Linux), `~/Library/Application Support/Godot/app_userdata/Spudle` (macOS),
## `%APPDATA%/Godot/app_userdata/Spudle` (Windows). Legacy installs used `.../Spudpocalypse`.

const LEGACY_PROJECT_DIR := "Spudpocalypse"

const MIGRATE_FILENAMES := [
	"spudpocalypse_save.json",
	"spudpocalypse_save.json.bak",
	"spudpocalypse_save.json.tmp",
	"settings.cfg",
]


static func current_user_data_dir() -> String:
	return OS.get_user_data_dir().trim_suffix("/")


static func legacy_user_data_dir() -> String:
	return legacy_dir_next_to_current(current_user_data_dir())


static func legacy_dir_next_to_current(current_dir: String) -> String:
	var base := current_dir.get_base_dir().trim_suffix("/")
	return base.path_join(LEGACY_PROJECT_DIR)


static func globalized_user_path(user_path: String) -> String:
	return ProjectSettings.globalize_path(user_path)


static func path_report() -> Dictionary:
	var current := current_user_data_dir()
	var legacy := legacy_user_data_dir()
	return {
		"config_name": ProjectSettings.get_setting("application/config/name", ""),
		"custom_user_dir_name": str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")),
		"user_data_dir": current,
		"user_res_save": globalized_user_path(SaveGame.DEFAULT_PATH),
		"user_res_settings": globalized_user_path(GameSettings.PATH),
		"legacy_user_data_dir": legacy,
		"legacy_save_path": legacy.path_join("spudpocalypse_save.json"),
		"windows_user_data_example": "%APPDATA%\\Godot\\app_userdata\\Spudle",
		"windows_legacy_save_example": "%APPDATA%\\Godot\\app_userdata\\Spudpocalypse\\spudpocalypse_save.json",
	}


static func legacy_save_absolute() -> String:
	return legacy_user_data_dir().path_join("spudpocalypse_save.json")


static func legacy_settings_absolute() -> String:
	return legacy_user_data_dir().path_join("settings.cfg")


static func migrate_legacy_user_data() -> Dictionary:
	if OS.get_environment("SPUD_CAPTURE") == "1":
		return {"skipped": "capture"}
	if OS.get_environment("SPUD_SAVE") != "":
		return {"skipped": "custom_save"}
	return migrate_between(legacy_user_data_dir(), current_user_data_dir())


## Copy legacy files into [param current_root] only when the destination file is missing.
static func migrate_between(legacy_root: String, current_root: String) -> Dictionary:
	var copied: PackedStringArray = PackedStringArray()
	var skipped: PackedStringArray = PackedStringArray()
	var failed: PackedStringArray = PackedStringArray()
	if legacy_root == "" or current_root == "" or legacy_root == current_root:
		return {"copied": copied, "skipped": skipped, "failed": failed, "legacy_root": legacy_root, "current_root": current_root}
	if not DirAccess.dir_exists_absolute(legacy_root):
		return {"copied": copied, "skipped": skipped, "failed": failed, "legacy_root": legacy_root, "current_root": current_root}
	DirAccess.make_dir_recursive_absolute(current_root)
	for name in MIGRATE_FILENAMES:
		var src := legacy_root.path_join(name)
		var dst := current_root.path_join(name)
		if not FileAccess.file_exists(src):
			continue
		if FileAccess.file_exists(dst):
			skipped.append(name)
			continue
		var err := DirAccess.copy_absolute(src, dst)
		if err == OK:
			copied.append(name)
		else:
			failed.append(name)
			push_warning("UserDataCompat: failed to copy %s err=%d from %s" % [name, err, src])
	return {"copied": copied, "skipped": skipped, "failed": failed, "legacy_root": legacy_root, "current_root": current_root}
