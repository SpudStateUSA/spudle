extends SceneTree

func _init() -> void:
	var theme := ShellTheme.build(28)
	var box := theme.get_stylebox("panel", "TooltipPanel")
	print("REPRO_PT52 TooltipPanel_is_StyleBoxTexture=", box is StyleBoxTexture)
	print("REPRO_PT52 TooltipPanel_is_StyleBoxFlat=", box is StyleBoxFlat)
	quit(0 if box is StyleBoxFlat else 1)
