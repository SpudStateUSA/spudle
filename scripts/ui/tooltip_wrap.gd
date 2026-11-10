extends RefCounted
class_name TooltipWrap


static func max_width(viewport: Vector2) -> float:
	return clampf(viewport.x * 0.42, 260.0, 520.0)


static func tooltip_panel_style() -> StyleBoxFlat:
	var tip := StyleBoxFlat.new()
	tip.bg_color = ShellTheme.INK
	tip.border_color = ShellTheme.OUTLINE
	tip.set_border_width_all(2)
	tip.set_corner_radius_all(16)
	tip.content_margin_left = 16
	tip.content_margin_right = 16
	tip.content_margin_top = 12
	tip.content_margin_bottom = 12
	return tip


static func panel(text: String, viewport: Vector2) -> Control:
	var width := max_width(viewport)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", tooltip_panel_style())
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ShellTheme.style_body(label, 16, false, ShellTheme.OUTLINE)
	box.add_child(label)
	return box


static func readable_contrast(fg: Color, bg: Color) -> bool:
	var l_fg := fg.r * 0.2126 + fg.g * 0.7152 + fg.b * 0.0722
	var l_bg := bg.r * 0.2126 + bg.g * 0.7152 + bg.b * 0.0722
	return l_bg > l_fg and (l_bg - l_fg) >= 0.35


static func bind(control: Control) -> void:
	if control == null:
		return
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.focus_mode = Control.FOCUS_ALL
	if control.get_script() == null:
		control.set_script(preload("res://scripts/ui/wrapped_tooltip_control.gd"))
