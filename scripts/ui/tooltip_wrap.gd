extends RefCounted
class_name TooltipWrap


static func max_width(viewport: Vector2) -> float:
	return clampf(viewport.x * 0.42, 260.0, 520.0)


static func panel(text: String, viewport: Vector2) -> Control:
	var width := max_width(viewport)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	box.add_child(margin)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ShellTheme.style_body(label, 16, false, ShellTheme.OUTLINE)
	margin.add_child(label)
	return box


static func bind(control: Control) -> void:
	if control == null:
		return
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.focus_mode = Control.FOCUS_ALL
	if control.get_script() == null:
		control.set_script(preload("res://scripts/ui/wrapped_tooltip_control.gd"))
