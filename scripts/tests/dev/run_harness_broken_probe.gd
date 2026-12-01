extends SceneTree

func _initialize() -> void:
	ResourceLoader.load(
		"res://scripts/tests/fixtures/harness_broken_parse.gd",
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	quit(1)