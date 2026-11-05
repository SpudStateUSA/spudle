extends Control
class_name CoachMark

signal dismissed
signal skipped

var _card: Panel
var _line: Label


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var catcher := Control.new()
	catcher.name = "CoachCatcher"
	catcher.set_anchors_preset(PRESET_FULL_RECT)
	catcher.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			dismissed.emit()
	)
	add_child(catcher)
	_card = Panel.new()
	_card.name = "CoachCard"
	_card.position = Vector2(24, 248)
	_card.custom_minimum_size = Vector2(760, 88)
	_card.size = Vector2(760, 88)
	var face := StyleBoxFlat.new()
	face.bg_color = Color("1a120b")
	face.border_color = Color("734d25")
	face.set_border_width_all(3)
	face.set_corner_radius_all(12)
	face.content_margin_left = 16
	face.content_margin_right = 16
	face.content_margin_top = 12
	face.content_margin_bottom = 12
	_card.add_theme_stylebox_override("panel", face)
	add_child(_card)
	_line = Label.new()
	_line.name = "CoachLine"
	_line.position = Vector2(16, 12)
	_line.size = Vector2(580, 64)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ShellTheme.style_body(_line, 22, true, Color("f8efda"))
	_card.add_child(_line)
	var skip := Button.new()
	skip.name = "CoachSkip"
	skip.text = "Skip"
	skip.position = Vector2(620, 20)
	skip.custom_minimum_size = Vector2(112, 48)
	skip.pressed.connect(func() -> void: skipped.emit())
	_card.add_child(skip)


func show_line(text: String) -> void:
	if _line != null:
		_line.text = text
	visible = true


func hide_mark() -> void:
	visible = false
