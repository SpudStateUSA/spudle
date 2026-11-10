extends RefCounted
class_name SaveGame

const UserDataCompat = preload("res://scripts/economy/user_data_compat.gd")

const DEFAULT_PATH := "user://spudpocalypse_save.json"


static func active_path() -> String:
	var custom := OS.get_environment("SPUD_SAVE")
	return custom if custom != "" else DEFAULT_PATH


static func write(state: FarmState, path: String = "") -> bool:
	if path == "":
		path = active_path()
	# The live file is replaced only after the temp file is fully written.
	# A crash mid-write leaves the previous save, or the .bak copy, readable.
	var payload := JSON.stringify(Farm.to_dict(state), "\t")
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("save open failed: " + str(FileAccess.get_open_error()))
		return false
	file.store_string(payload)
	file.close()
	var bak := path + ".bak"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(bak)
		var parked := DirAccess.rename_absolute(path, bak)
		if parked != OK:
			push_error("save park failed")
			return false
	var moved := DirAccess.rename_absolute(tmp, path)
	if moved != OK:
		DirAccess.rename_absolute(bak, path)
		push_error("save rename failed")
		return false
	DirAccess.remove_absolute(bak)
	return true


static func save_family_paths(path: String) -> PackedStringArray:
	return PackedStringArray([path, path + ".tmp", path + ".bak"])


static func save_family_present(path: String) -> bool:
	for candidate in save_family_paths(path):
		if FileAccess.file_exists(candidate):
			return true
	return false


static func read_dict(path: String = "") -> Variant:
	if path == "":
		path = active_path()
	for candidate in save_family_paths(path):
		var parsed = _parse_file(candidate)
		if parsed is Dictionary:
			return parsed
	if save_family_present(path):
		push_warning("SaveGame: destination save exists but none of primary/tmp/bak parsed at %s" % path)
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
	var data = read_dict(path)
	if data == null:
		return Farm.new_game(catalog)
	var state := Farm.from_dict(catalog, data)
	if state == null:
		var broken := path + ".unreadable"
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(broken)
			DirAccess.rename_absolute(path, broken)
		return Farm.new_game(catalog)
	return state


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
