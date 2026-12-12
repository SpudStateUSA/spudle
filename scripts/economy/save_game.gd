extends RefCounted
class_name SaveGame

const UserDataCompat = preload("res://scripts/economy/user_data_compat.gd")

const DEFAULT_PATH := "user://spudpocalypse_save.json"
const BACKUP_SUFFIXES := [".bak", ".bak.1", ".bak.2"]

static var last_recovery_path := ""
static var pending_recovery_notice := false
static var write_count := 0


static func active_path() -> String:
	var custom := OS.get_environment("SPUD_SAVE")
	return custom if custom != "" else DEFAULT_PATH


static func write(state: FarmState, path: String = "") -> bool:
	if path == "":
		path = active_path()
	write_count += 1
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var payload := JSON.stringify(Farm.to_dict(state), "\t")
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("save open failed: " + str(FileAccess.get_open_error()))
		return false
	file.store_string(payload)
	file.close()
	var rotated := false
	if FileAccess.file_exists(path):
		_rotate_backups(path)
		rotated = true
	if OS.get_environment("SPUD_SAVE_FORCE_RENAME_FAIL") == "1":
		push_error("save rename forced fail")
		if rotated:
			var bak := path + BACKUP_SUFFIXES[0]
			if FileAccess.file_exists(bak) and not FileAccess.file_exists(path):
				DirAccess.rename_absolute(bak, path)
		if FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(tmp)
		return false
	var moved := DirAccess.rename_absolute(tmp, path)
	if moved != OK:
		push_error("save rename failed")
		if rotated:
			var bak := path + BACKUP_SUFFIXES[0]
			if FileAccess.file_exists(bak) and not FileAccess.file_exists(path):
				DirAccess.rename_absolute(bak, path)
		if FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(tmp)
		return false
	return true


static func _rotate_backups(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var oldest := path + BACKUP_SUFFIXES[2]
	if FileAccess.file_exists(oldest):
		DirAccess.remove_absolute(oldest)
	var mid := path + BACKUP_SUFFIXES[1]
	if FileAccess.file_exists(mid):
		DirAccess.rename_absolute(mid, oldest)
	var newest_bak := path + BACKUP_SUFFIXES[0]
	if FileAccess.file_exists(newest_bak):
		DirAccess.rename_absolute(newest_bak, mid)
	DirAccess.rename_absolute(path, newest_bak)


static func save_family_paths(path: String) -> PackedStringArray:
	var out := PackedStringArray([path, path + ".tmp"])
	for suffix in BACKUP_SUFFIXES:
		out.append(path + suffix)
	return out


static func read_candidates(path: String) -> PackedStringArray:
	return PackedStringArray([
		path,
		path + ".tmp",
		path + BACKUP_SUFFIXES[0],
		path + BACKUP_SUFFIXES[1],
		path + BACKUP_SUFFIXES[2],
	])


static func save_family_present(path: String) -> bool:
	for candidate in save_family_paths(path):
		if FileAccess.file_exists(candidate):
			return true
	return false


static func read_dict(path: String = "") -> Variant:
	if path == "":
		path = active_path()
	last_recovery_path = ""
	for candidate in read_candidates(path):
		var parsed = _parse_file(candidate)
		if parsed is Dictionary:
			if candidate != path and candidate != path + ".tmp":
				last_recovery_path = candidate
				pending_recovery_notice = true
				push_warning("SaveGame: recovered readable JSON from backup %s" % candidate)
			elif candidate == path + ".tmp":
				push_warning("SaveGame: primary unreadable; loaded in-progress tmp")
			return parsed
	if save_family_present(path):
		push_warning("SaveGame: destination save exists but none of primary/tmp/backups parsed at %s" % path)
		return null
	if path == DEFAULT_PATH and not save_family_present(DEFAULT_PATH):
		for legacy in [
			UserDataCompat.legacy_save_absolute(),
			UserDataCompat.legacy_save_absolute() + ".bak",
		]:
			var legacy_data = _parse_file(legacy)
			if legacy_data is Dictionary:
				push_warning("SaveGame: loaded save from legacy path %s" % legacy)
				return legacy_data
	return null


static func load_or_new(catalog: Catalog, path: String = "") -> FarmState:
	if path == "":
		path = active_path()
	last_recovery_path = ""
	for candidate in read_candidates(path):
		var data = _parse_file(candidate)
		if typeof(data) != TYPE_DICTIONARY:
			continue
		var state := Farm.from_dict(catalog, data)
		if state != null:
			if candidate != path:
				last_recovery_path = candidate
				pending_recovery_notice = true
				push_warning("SaveGame: loaded validated save from backup %s" % candidate)
			return state
	if FileAccess.file_exists(path):
		var broken := path + ".unreadable"
		if FileAccess.file_exists(broken):
			DirAccess.remove_absolute(broken)
		DirAccess.rename_absolute(path, broken)
	return Farm.new_game(catalog)


static func _parse_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.strip_edges() == "":
		return null
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return parsed