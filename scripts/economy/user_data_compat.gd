extends RefCounted
class_name UserDataCompat

## Godot maps `user://` to a per-project folder. With `config/name=Spudle` the default is
## `.../godot/app_userdata/Spudle` (Linux), `~/Library/Application Support/Godot/app_userdata/Spudle` (macOS),
## `%APPDATA%/Godot/app_userdata/Spudle` (Windows). Legacy installs used `.../Spudpocalypse`.

const LEGACY_PROJECT_DIR := "Spudpocalypse"

const SAVE_FAMILY_FILENAMES := [
	"spudpocalypse_save.json",
	"spudpocalypse_save.json.bak",
	"spudpocalypse_save.json.tmp",
]

const SETTINGS_FILENAME := "settings.cfg"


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


static func save_family_present_in(root: String) -> bool:
	for name in SAVE_FAMILY_FILENAMES:
		if FileAccess.file_exists(root.path_join(name)):
			return true
	return false


static func _copy_file(src: String, dst: String, name: String, copied: PackedStringArray, skipped: PackedStringArray, failed: PackedStringArray) -> void:
	if not FileAccess.file_exists(src):
		return
	if FileAccess.file_exists(dst):
		skipped.append(name)
		return
	var err := DirAccess.copy_absolute(src, dst)
	if err == OK:
		copied.append(name)
	else:
		failed.append(name)
		push_warning("UserDataCompat: failed to copy %s err=%d from %s" % [name, err, src])


## Copy legacy into [param current_root]. Save-json family migrates only when **no** primary/tmp/bak
## exists under [param current_root]. [param SETTINGS_FILENAME] copies only when that file is missing.
static func migrate_between(legacy_root: String, current_root: String) -> Dictionary:
	var copied: PackedStringArray = PackedStringArray()
	var skipped: PackedStringArray = PackedStringArray()
	var failed: PackedStringArray = PackedStringArray()
	if legacy_root == "" or current_root == "" or legacy_root == current_root:
		return {"copied": copied, "skipped": skipped, "failed": failed, "legacy_root": legacy_root, "current_root": current_root}
	if not DirAccess.dir_exists_absolute(legacy_root):
		return {"copied": copied, "skipped": skipped, "failed": failed, "legacy_root": legacy_root, "current_root": current_root}
	DirAccess.make_dir_recursive_absolute(current_root)
	var save_family_present := save_family_present_in(current_root)
	for name in SAVE_FAMILY_FILENAMES:
		var src := legacy_root.path_join(name)
		var dst := current_root.path_join(name)
		if save_family_present:
			if FileAccess.file_exists(src):
				skipped.append(name)
			continue
		_copy_file(src, dst, name, copied, skipped, failed)
	var settings_src := legacy_root.path_join(SETTINGS_FILENAME)
	var settings_dst := current_root.path_join(SETTINGS_FILENAME)
	_copy_file(settings_src, settings_dst, SETTINGS_FILENAME, copied, skipped, failed)
	return {"copied": copied, "skipped": skipped, "failed": failed, "legacy_root": legacy_root, "current_root": current_root}
