extends RefCounted

class_name UserDataTests

const UserDataCompat = preload("res://scripts/economy/user_data_compat.gd")


static func _test_legacy_paths(host) -> void:
	var report: Dictionary = UserDataCompat.path_report()
	host.expect(str(report.user_data_dir).ends_with("Spudle"), "current userdata folder is Spudle")
	host.expect(str(report.legacy_user_data_dir).ends_with("Spudpocalypse"), "legacy userdata folder is Spudpocalypse")
	host.expect(str(report.legacy_save_path).contains("Spudpocalypse"), "legacy save path sits under Spudpocalypse")
	host.expect(str(report.windows_user_data_example).contains("Spudle"), "windows userdata example names Spudle")
	host.expect(str(report.windows_legacy_save_example).contains("Spudpocalypse"), "windows legacy save example names Spudpocalypse")


static func _test_migrate_copy_only(host) -> void:
	var base := "/tmp/spudle-migrate-%d" % int(Time.get_unix_time_from_system())
	var legacy := base.path_join("legacy")
	var current := base.path_join("current")
	DirAccess.make_dir_recursive_absolute(legacy)
	DirAccess.make_dir_recursive_absolute(current)
	var save_name := "spudpocalypse_save.json"
	var payload := "{\"version\":8,\"brains\":42.0}"
	var legacy_file := legacy.path_join(save_name)
	var f := FileAccess.open(legacy_file, FileAccess.WRITE)
	host.expect(f != null, "legacy save writes")
	if f != null:
		f.store_string(payload)
		f.close()
	var first: Dictionary = UserDataCompat.migrate_between(legacy, current)
	host.expect(first.copied.has(save_name), "migration copies a missing save")
	host.expect(FileAccess.file_exists(current.path_join(save_name)), "current folder has the save")
	host.expect(FileAccess.get_file_as_string(legacy_file) == FileAccess.get_file_as_string(current.path_join(save_name)), "copy matches source bytes")
	var dest_before := FileAccess.get_file_as_string(current.path_join(save_name))
	var second: Dictionary = UserDataCompat.migrate_between(legacy, current)
	host.expect(second.skipped.has(save_name), "second migration skips existing destination")
	host.expect(FileAccess.get_file_as_string(current.path_join(save_name)) == dest_before, "destination save is not overwritten")


static func run_all(host) -> void:
	_test_legacy_paths(host)
	_test_migrate_copy_only(host)
