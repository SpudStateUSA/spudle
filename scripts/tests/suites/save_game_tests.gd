extends RefCounted

class_name SaveGameTests

const SaveGame = preload("res://scripts/economy/save_game.gd")
const UserDataCompat = preload("res://scripts/economy/user_data_compat.gd")


static func _tmp_root(tag: String) -> String:
	return "/tmp/spud-save-%s-%d" % [tag, int(Time.get_unix_time_from_system())]


static func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


static func _test_corrupt_dest_never_reads_legacy(host) -> void:
	var root := _tmp_root("corrupt")
	var dest := root.path_join("spudpocalypse_save.json")
	var legacy := UserDataCompat.legacy_save_absolute()
	var legacy_snap := ""
	if FileAccess.file_exists(legacy):
		legacy_snap = FileAccess.get_file_as_string(legacy)
	_write_text(dest, "{not valid json")
	_write_text(legacy, "{\"version\":8,\"brains\":777.0}")
	var got: Variant = SaveGame.read_dict(dest)
	host.expect(got == null, "corrupt destination family never loads legacy")
	host.expect(SaveGame.save_family_present(dest), "corrupt destination counts as present family")
	if legacy_snap != "":
		_write_text(legacy, legacy_snap)
	elif FileAccess.file_exists(legacy):
		DirAccess.remove_absolute(legacy)
	DirAccess.remove_absolute(dest)


static func _test_absent_dest_can_read_migrated_legacy(host) -> void:
	var root := _tmp_root("absent")
	var current := root.path_join("current")
	var legacy := root.path_join("legacy")
	DirAccess.make_dir_recursive_absolute(current)
	DirAccess.make_dir_recursive_absolute(legacy)
	var payload := "{\"version\":8,\"brains\":42.0,\"coins\":0.0}"
	_write_text(legacy.path_join("spudpocalypse_save.json"), payload)
	var mig: Dictionary = UserDataCompat.migrate_between(legacy, current)
	host.expect(mig.copied.has("spudpocalypse_save.json"), "absent destination migrates legacy save")
	var dest := current.path_join("spudpocalypse_save.json")
	var got: Variant = SaveGame.read_dict(dest)
	host.expect(got is Dictionary, "migrated destination save loads")
	if got is Dictionary:
		host.expect_near(float(got.brains), 42.0, "migrated save keeps legacy brains")


static func _test_valid_dest_beats_legacy(host) -> void:
	var root := _tmp_root("valid")
	var dest := root.path_join("spudpocalypse_save.json")
	_write_text(dest, "{\"version\":8,\"brains\":12.0}")
	var legacy := UserDataCompat.legacy_save_absolute()
	var legacy_snap := ""
	if FileAccess.file_exists(legacy):
		legacy_snap = FileAccess.get_file_as_string(legacy)
	_write_text(legacy, "{\"version\":8,\"brains\":999.0}")
	var got: Variant = SaveGame.read_dict(dest)
	host.expect(got is Dictionary, "valid destination save loads")
	if got is Dictionary:
		host.expect_near(float(got.brains), 12.0, "valid destination is not replaced by legacy")
	if legacy_snap != "":
		_write_text(legacy, legacy_snap)
	elif FileAccess.file_exists(legacy):
		DirAccess.remove_absolute(legacy)


static func _test_default_corrupt_never_reads_legacy(host) -> void:
	var prior_save := OS.get_environment("SPUD_SAVE")
	OS.set_environment("SPUD_SAVE", "")
	var dest_abs := ProjectSettings.globalize_path(SaveGame.DEFAULT_PATH)
	var bak_abs := dest_abs + ".bak"
	var tmp_abs := dest_abs + ".tmp"
	var dest_snap := FileAccess.get_file_as_string(dest_abs) if FileAccess.file_exists(dest_abs) else ""
	var bak_snap := FileAccess.get_file_as_string(bak_abs) if FileAccess.file_exists(bak_abs) else ""
	var tmp_snap := FileAccess.get_file_as_string(tmp_abs) if FileAccess.file_exists(tmp_abs) else ""
	var legacy := UserDataCompat.legacy_save_absolute()
	var legacy_snap := FileAccess.get_file_as_string(legacy) if FileAccess.file_exists(legacy) else ""
	for path in [tmp_abs, bak_abs, dest_abs]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_write_text(dest_abs, "corrupt{{{")
	_write_text(legacy, "{\"version\":8,\"brains\":888.0}")
	var got: Variant = SaveGame.read_dict()
	host.expect(got == null, "corrupt default save family never silently loads legacy")
	if dest_snap != "":
		_write_text(dest_abs, dest_snap)
	else:
		DirAccess.remove_absolute(dest_abs)
	if bak_snap != "":
		_write_text(bak_abs, bak_snap)
	if tmp_snap != "":
		_write_text(tmp_abs, tmp_snap)
	if legacy_snap != "":
		_write_text(legacy, legacy_snap)
	elif FileAccess.file_exists(legacy):
		DirAccess.remove_absolute(legacy)
	if prior_save != "":
		OS.set_environment("SPUD_SAVE", prior_save)
	else:
		OS.set_environment("SPUD_SAVE", "")


static func run_all(host) -> void:
	_test_corrupt_dest_never_reads_legacy(host)
	_test_absent_dest_can_read_migrated_legacy(host)
	_test_valid_dest_beats_legacy(host)
	_test_default_corrupt_never_reads_legacy(host)
