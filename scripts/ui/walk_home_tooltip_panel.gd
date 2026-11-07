extends PanelContainer
class_name WalkHomeTooltipPanel

const TooltipWrap = preload("res://scripts/ui/tooltip_wrap.gd")

var _label: Label
var _wait: Callable = Callable()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", TooltipWrap.tooltip_panel_style())
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size.x = TooltipWrap.max_width(get_viewport_rect().size)
	ShellTheme.style_body(_label, 16, false, ShellTheme.OUTLINE)
	add_child(_label)
	_sync()


func bind_wait(wait_callable: Callable) -> void:
	_wait = wait_callable
	_sync()


func _process(_delta: float) -> void:
	_sync()


func _sync() -> void:
	if _label == null or not _wait.is_valid():
		return
	var wait := maxf(0.0, float(_wait.call()))
	var text := Raid.walk_home_tooltip(wait)
	_label.text = text
	_label.visible = text != ""
	size = get_combined_minimum_size()
