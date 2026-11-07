extends SceneTree

const UserDataCompat = preload("res://scripts/economy/user_data_compat.gd")

# Prints Godot user-data layout for Spudle rename verification (see docs/spudle-compatibility.md).
func _init() -> void:
	var report: Dictionary = UserDataCompat.path_report()
	for key in report.keys():
		print("USER_PATH ", key, "=", report[key])
	quit(0)
