extends SceneTree

func _init() -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		print(cat.error)
		quit(1)
		return
	var result := BalancePacing.check_all(cat)
	print(result.report)
	print("ok=", result.ok)
	quit(0 if bool(result.ok) else 1)
