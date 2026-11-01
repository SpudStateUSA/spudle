extends RefCounted
class_name SaveGame

const DEFAULT_PATH := "user://spudpocalypse_save.json"


static func write(state: FarmState, path: String = DEFAULT_PATH) -> bool:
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


static func read_dict(path: String = DEFAULT_PATH) -> Variant:
	for candidate in [path, path + ".tmp", path + ".bak"]:
		var parsed = _parse_file(candidate)
		if parsed is Dictionary:
			return parsed
	return null


static func load_or_new(catalog: Catalog, path: String = DEFAULT_PATH) -> FarmState:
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
