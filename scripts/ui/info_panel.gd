extends PanelContainer
class_name InfoPanel

var _label: Label
var locked := false
var _waiting_layout := false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30
	var box := StyleBoxFlat.new()
	box.bg_color = Color("2a1d12")
	box.border_color = Color("150801")
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	add_theme_stylebox_override("panel", box)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(280, 0)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.style_body(_label, 16, false, Color("f8efda"))
	add_child(_label)


func show_at(anchor: Control, text: String, host: Control) -> void:
	if anchor == null or host == null or text == "":
		hide_tip()
		return
	if get_parent() != host:
		if get_parent() != null:
			get_parent().remove_child(self)
		host.add_child(self)
	_label.text = text
	visible = true
	z_index = 30
	var width := 320.0
	var inner := width - 24.0
	_label.custom_minimum_size = Vector2(inner, 0)
	var text_size := Vector2(inner, 160.0)
	var font := _label.get_theme_font("font")
	if font != null:
		text_size = font.get_multiline_string_size(
			text, HORIZONTAL_ALIGNMENT_LEFT, inner, _label.get_theme_font_size("font_size")
		)
	size = Vector2(width, maxf(text_size.y, 48.0) + 28.0)
	custom_minimum_size = size
	var origin := host.get_global_rect().position
	var row := anchor.get_parent() as Control
	var row_rect := (row if row != null else anchor).get_global_rect()
	if row_rect.size.y < 4.0 and not _waiting_layout:
		_waiting_layout = true
		call_deferred("show_at", anchor, text, host)
		return
	_waiting_layout = false
	var shop := host.find_child("ShopPanel", true, false) as Control
	var beside_shop := shop != null and shop.is_ancestor_of(anchor) and shop.get_global_rect().size.x > 8.0
	var x := row_rect.position.x - origin.x - width - 12.0
	if beside_shop:
		x = shop.get_global_rect().position.x - origin.x - width - 12.0
	var y := row_rect.position.y - origin.y
	var max_x := maxf(16.0, host.size.x - width - 16.0)
	var max_y := maxf(16.0, host.size.y - size.y - 16.0)
	position = Vector2(clampf(x, 16.0, max_x), clampf(y, 16.0, max_y))


func hide_tip() -> void:
	if locked:
		return
	visible = false


static func bind(button: Button, host: Control, panel: InfoPanel, text_of: Callable) -> void:
	button.mouse_entered.connect(func() -> void: panel.show_at(button, str(text_of.call()), host))
	button.mouse_exited.connect(func() -> void: panel.hide_tip())
	button.focus_entered.connect(func() -> void: panel.show_at(button, str(text_of.call()), host))
	button.focus_exited.connect(func() -> void: panel.hide_tip())


static func badge(texture: Texture2D, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = ""
	button.icon = texture
	button.expand_icon = true
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(48, 48)
	button.add_theme_constant_override("icon_max_width", 48)
	var empty := StyleBoxEmpty.new()
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state_name, empty)
	ShellTheme.keep_icon_colors(button, 1.0)
	return button
