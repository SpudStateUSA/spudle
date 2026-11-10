extends SceneTree

func _init() -> void:
	print("REPRO_PT53 project_run_max_fps=", ProjectSettings.get_setting("application/run/max_fps"))
	print("REPRO_PT53 Engine.max_fps_at_start=", Engine.max_fps)
	var defaults := GameSettings.defaults()
	print("REPRO_PT53 defaults.fps_cap=", defaults.fps_cap)
	SettingsApply.apply_display(defaults, root)
	print("REPRO_PT53 after_apply_defaults Engine.max_fps=", Engine.max_fps)
	defaults.fps_cap = 30
	SettingsApply.apply_display(defaults, root)
	print("REPRO_PT53 after_apply_30 Engine.max_fps=", Engine.max_fps)
	defaults.fps_cap = 0
	SettingsApply.apply_display(defaults, root)
	print("REPRO_PT53 after_apply_legacy_zero_maps_to_60 Engine.max_fps=", Engine.max_fps)
	quit()
