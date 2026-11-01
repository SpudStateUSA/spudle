extends RefCounted
class_name ShellTheme

const LOCK := Color("e2b15a")


static func build(font_px: int) -> Theme:
	var theme := Theme.new()
	theme.default_font_size = font_px
	var ink := Color("f0e2c8")
	var muted := Color("6a5d50")
	theme.set_stylebox("normal", "Button", _box(Color("3d342c"), Color("3d342c"), 0))
	theme.set_stylebox("hover", "Button", _box(Color("4e453b"), Color("c6d36a"), 0))
	theme.set_stylebox("pressed", "Button", _box(Color("241c16"), Color("c6d36a"), 2))
	theme.set_stylebox("disabled", "Button", _box(Color("2c261f"), Color("2c261f"), 0))
	theme.set_stylebox("focus", "Button", _box(Color("3d342c"), Color("c6d36a"), 0))
	theme.set_color("font_color", "Button", ink)
	theme.set_color("font_hover_color", "Button", ink)
	theme.set_color("font_pressed_color", "Button", ink)
	theme.set_color("font_focus_color", "Button", ink)
	theme.set_color("font_disabled_color", "Button", muted)
	theme.set_type_variation("LockLine", "Label")
	theme.set_color("font_color", "LockLine", LOCK)
	return theme


static func _box(bg: Color, border: Color, extra_top: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_border_width_all(1)
	box.border_color = border
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 6 + extra_top
	box.content_margin_bottom = 6
	return box
