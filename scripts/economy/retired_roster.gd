extends RefCounted
class_name RetiredRoster

const DATA_PATH := "res://data/retired_roster.json"


static func table() -> Dictionary:
	var text := FileAccess.get_file_as_string(DATA_PATH)
	if text == "":
		return {}
	var parsed = JSON.parse_string(text)
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func plot_era_display_names() -> PackedStringArray:
	var names := PackedStringArray()
	for raw in table().get("plot_era_display_names", []):
		names.append(str(raw))
	return names


static func plot_era_crop_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for raw in table().get("plot_era_crop_ids", []):
		ids.append(str(raw))
	return ids


static func starter_crop_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for raw in table().get("starter_crop_ids", []):
		ids.append(str(raw))
	return ids


static func starter_misuse_label(crop_id: String) -> String:
	var block: Dictionary = table().get("starter_misuse", {})
	return str(block.get(crop_id, ""))
