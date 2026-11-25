extends RefCounted

class_name UserDataTests

const UserDataCompat = preload("res://scripts/economy/user_data_compat.gd")
const SaveGame = preload("res://scripts/economy/save_game.gd")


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


static func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


static func _brains_after_load(host, dest_primary: String) -> float:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "startup migrate catalog loads")
	var data: Variant = SaveGame.read_dict(dest_primary)
	if data == null:
		return -1.0
	var state := Farm.from_dict(cat, data)
	if state == null:
		return -1.0
	return LogMoney.parse(state.brains).to_float()


static func _test_migrate_skips_save_family_when_corrupt_tmp(host) -> void:
	var root := "/tmp/spudle-mig-tmp-%d" % int(Time.get_unix_time_from_system())
	var current := root.path_join("current")
	var legacy := root.path_join("legacy")
	DirAccess.make_dir_recursive_absolute(current)
	DirAccess.make_dir_recursive_absolute(legacy)
	var legacy_save := legacy.path_join("spudpocalypse_save.json")
	var dest_primary := current.path_join("spudpocalypse_save.json")
	var dest_tmp := dest_primary + ".tmp"
	_write_text(dest_tmp, "<<<<corrupt tmp>>>>")
	_write_text(legacy_save, "{\"version\":8,\"brains\":99.0,\"coins\":0.0}")
	var mig: Dictionary = UserDataCompat.migrate_between(legacy, current)
	host.expect(not mig.copied.has("spudpocalypse_save.json"), "corrupt tmp blocks legacy primary copy")
	host.expect(not FileAccess.file_exists(dest_primary), "corrupt tmp leaves destination primary absent")
	host.expect(mig.skipped.has("spudpocalypse_save.json"), "startup migration skips primary when family present")
	host.expect(SaveGame.read_dict(dest_primary) == null, "startup load does not invent legacy after blocked migration")


static func _test_migrate_skips_save_family_when_corrupt_bak(host) -> void:
	var root := "/tmp/spudle-mig-bak-%d" % int(Time.get_unix_time_from_system())
	var current := root.path_join("current")
	var legacy := root.path_join("legacy")
	DirAccess.make_dir_recursive_absolute(current)
	DirAccess.make_dir_recursive_absolute(legacy)
	var legacy_save := legacy.path_join("spudpocalypse_save.json")
	var dest_primary := current.path_join("spudpocalypse_save.json")
	var dest_bak := dest_primary + ".bak"
	_write_text(dest_bak, "{not-json")
	_write_text(legacy_save, "{\"version\":8,\"brains\":88.0,\"coins\":0.0}")
	var mig: Dictionary = UserDataCompat.migrate_between(legacy, current)
	host.expect(not mig.copied.has("spudpocalypse_save.json"), "corrupt bak blocks legacy primary copy")
	host.expect(_brains_after_load(host, dest_primary) < 0.0, "startup load stays unreadable without legacy rollback")


static func _test_migrate_loads_valid_backup_only(host) -> void:
	var root := "/tmp/spudle-mig-bakok-%d" % int(Time.get_unix_time_from_system())
	var current := root.path_join("current")
	var legacy := root.path_join("legacy")
	DirAccess.make_dir_recursive_absolute(current)
	DirAccess.make_dir_recursive_absolute(legacy)
	var dest_primary := current.path_join("spudpocalypse_save.json")
	var dest_bak := dest_primary + ".bak"
	var legacy_save := legacy.path_join("spudpocalypse_save.json")
	_write_text(dest_bak, "{\"version\":8,\"brains\":55.0,\"coins\":0.0}")
	_write_text(legacy_save, "{\"version\":8,\"brains\":99.0,\"coins\":0.0}")
	var mig: Dictionary = UserDataCompat.migrate_between(legacy, current)
	host.expect(not mig.copied.has("spudpocalypse_save.json"), "valid bak alone blocks legacy primary migration")
	var brains := _brains_after_load(host, dest_primary)
	host.expect_near(brains, 55.0, "startup load reads valid destination bak not legacy")


static func _test_spudle_userdata_legacy_save_filename_loads(host) -> void:
	var base := "/tmp/spudle-active-%d" % int(Time.get_unix_time_from_system())
	var spudle_dir := base.path_join("Spudle")
	DirAccess.make_dir_recursive_absolute(spudle_dir)
	var save_path := spudle_dir.path_join("spudpocalypse_save.json")
	_write_text(save_path, "{\"version\":8,\"brains\":77.0,\"coins\":1.0}")
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "active Spudle folder save catalog loads")
	var data: Variant = SaveGame.read_dict(save_path)
	host.expect(data != null, "spudpocalypse_save.json under Spudle path reads")
	var state := Farm.from_dict(cat, data)
	host.expect(state != null, "Spudle-folder save deserializes")
	host.expect_near(state.brains, 77.0, "Spudle-folder save keeps brains")


static func run_all(host) -> void:
	_test_legacy_paths(host)
	_test_migrate_copy_only(host)
	_test_migrate_skips_save_family_when_corrupt_tmp(host)
	_test_migrate_skips_save_family_when_corrupt_bak(host)
	_test_migrate_loads_valid_backup_only(host)
	_test_spudle_userdata_legacy_save_filename_loads(host)
