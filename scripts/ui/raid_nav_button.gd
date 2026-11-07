extends Button
class_name RaidNavButton

const TooltipWrap = preload("res://scripts/ui/tooltip_wrap.gd")
const WalkHomeTooltipPanel = preload("res://scripts/ui/walk_home_tooltip_panel.gd")

var walk_home_locked := false
var wait_seconds: Callable = Callable()

var _live_tip: WalkHomeTooltipPanel


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _exit_tree() -> void:
	_hide_live_tip()


func _process(_delta: float) -> void:
	if walk_home_locked:
		if _pointer_over_raid():
			_show_live_tip()
		else:
			_hide_live_tip()
	if _live_tip != null:
		_position_live_tip()


func _on_mouse_entered() -> void:
	if walk_home_locked and wait_seconds.is_valid():
		_show_live_tip()


func _on_mouse_exited() -> void:
	_hide_live_tip()


func _gui_input(event: InputEvent) -> void:
	if not walk_home_locked:
		return
	if event is InputEventMouseButton and event.pressed:
		accept_event()


func _show_live_tip() -> void:
	if _live_tip != null and not is_instance_valid(_live_tip):
		_live_tip = null
	if _live_tip != null:
		return
	_live_tip = WalkHomeTooltipPanel.new()
	_live_tip.bind_wait(wait_seconds)
	_live_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_tip.z_index = 4096
	_live_tip.top_level = true
	var host: Node = self
	while host != null and not host is FarmView:
		host = host.get_parent()
	if host == null:
		host = get_tree().root
	host.add_child(_live_tip)
	_position_live_tip()


func _position_live_tip() -> void:
	if _live_tip == null:
		return
	_live_tip.size = _live_tip.get_combined_minimum_size()
	_live_tip.size = _live_tip.get_combined_minimum_size()
	var rect := get_global_rect()
	_live_tip.global_position = Vector2(rect.position.x, rect.position.y - _live_tip.size.y - 10.0)


func _hide_live_tip() -> void:
	if _live_tip == null:
		return
	_live_tip.queue_free()
	_live_tip = null


func has_visible_walk_home_tip() -> bool:
	return _live_tip != null and is_instance_valid(_live_tip) and _live_tip.visible


func get_walk_home_tip_panel() -> WalkHomeTooltipPanel:
	if _live_tip != null and is_instance_valid(_live_tip):
		return _live_tip
	return null


## Keeps the live panel aligned with the real pointer (capture + headless warp).
func sync_hover_tip() -> void:
	if not walk_home_locked:
		_hide_live_tip()
		return
	if _pointer_over_raid():
		_show_live_tip()
	else:
		_hide_live_tip()


## After a real pointer warp (PT8 capture); keeps panel visible if hit-test lags at scaled resolutions.
func show_walk_home_tip_if_locked() -> void:
	if walk_home_locked and wait_seconds.is_valid():
		_show_live_tip()
		_position_live_tip()


func clear_walk_home_tip() -> void:
	_hide_live_tip()


func _pointer_over_raid() -> bool:
	var local := get_local_mouse_position()
	return Rect2(Vector2.ZERO, size).grow(1.0).has_point(local)


func _make_custom_tooltip(for_text: String) -> Control:
	if walk_home_locked and wait_seconds.is_valid():
		var panel := WalkHomeTooltipPanel.new()
		panel.bind_wait(wait_seconds)
		return panel
	var text := for_text if for_text != "" else tooltip_text
	if text == "":
		return Control.new()
	return TooltipWrap.panel(text, get_viewport_rect().size)
