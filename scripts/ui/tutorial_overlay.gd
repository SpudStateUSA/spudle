extends Control
class_name TutorialOverlay

signal went_back
signal skipped
signal acknowledged
signal fallback_next

var _dim_top: ColorRect
var _dim_bottom: ColorRect
var _dim_left: ColorRect
var _dim_right: ColorRect
var _ring: TutorialSpotRing
var _hole: Button
var _arrow: Label
var _card: PanelContainer
var _title: Label
var _line: Label
var _progress: Label
var _back: Button
var _skip: Button
var _next: Button
var _column: VBoxContainer
var _event := ""
var _step_id := ""
var _index := 1
var _total := 1
var _missing := false
var _logged_missing := {}
var _dim_nav_l: ColorRect
var _dim_nav_r: ColorRect
var _nav_dock_local := Rect2()


func _ready() -> void:
	if _next != null:
		return
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_top = _dim()
	_dim_bottom = _dim()
	_dim_left = _dim()
	_dim_right = _dim()
	_dim_nav_l = _dim()
	_dim_nav_r = _dim()
	_ring = TutorialSpotRing.new()
	_ring.name = "TutorialSpotRing"
	_ring.visible = false
	add_child(_ring)
	_hole = Button.new()
	_hole.name = "TutorialHole"
	_hole.text = ""
	_hole.flat = true
	_hole.focus_mode = Control.FOCUS_NONE
	_hole.mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Theme.new()
	var empty := StyleBoxEmpty.new()
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		_hole.add_theme_stylebox_override(state_name, empty)
	_hole.pressed.connect(func() -> void: acknowledged.emit())
	add_child(_hole)
	_arrow = Label.new()
	_arrow.name = "TutorialArrow"
	_arrow.text = "▼"
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShellTheme.style_sized(_arrow, 28, Color("ffe14d"), true)
	add_child(_arrow)
	_card = PanelContainer.new()
	_card.name = "TutorialCard"
	var box := StyleBoxFlat.new()
	box.bg_color = Color("2a1d12")
	box.border_color = Color("150801")
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	_card.add_theme_stylebox_override("panel", box)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.z_index = 10
	add_child(_card)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 8)
	_card.add_child(_column)
	_title = Label.new()
	_title.name = "TutorialTitle"
	ShellTheme.style_sized(_title, ShellTheme.BODY_LG, Color("f8efda"), true)
	_column.add_child(_title)
	_line = Label.new()
	_line.name = "CoachLine"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(420, 0)
	ShellTheme.style_body(_line, 18, false, Color("f8efda"))
	_column.add_child(_line)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	_column.add_child(row)
	_progress = Label.new()
	_progress.name = "TutorialProgress"
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.style_body(_progress, ShellTheme.BODY_SM, false, Color("b3a18c"))
	row.add_child(_progress)
	_back = Button.new()
	_back.name = "TutorialBack"
	ShellTheme.paint(_back, "small", "Back")
	_back.pressed.connect(func() -> void: went_back.emit())
	row.add_child(_back)
	_skip = Button.new()
	_skip.name = "CoachSkip"
	ShellTheme.paint(_skip, "ghost", "Skip tutorial")
	_skip.pressed.connect(func() -> void: skipped.emit())
	row.add_child(_skip)
	_next = Button.new()
	_next.name = "TutorialNext"
	_next.focus_mode = Control.FOCUS_NONE
	ShellTheme.paint(_next, "primary", "Next")
	_next.pressed.connect(_on_next)
	row.add_child(_next)


func hide_mark() -> void:
	visible = false


func set_nav_dock_rect(global_rect: Rect2) -> void:
	var origin := get_global_rect().position
	_nav_dock_local = Rect2(global_rect.position - origin, global_rect.size)


func _uses_nav_dock_clear() -> bool:
	return _step_id in [
		"grow",
		"wallet_gain",
		"buy_upgrade",
		"collection_open",
		"rebirth_preview",
		"lab_open",
		"lab_research",
		"rebirth_open",
		"rebirth_stay",
	]


func follow(step: Dictionary, index: int, total: int, allow_skip: bool, target: Control) -> void:
	visible = true
	_step_id = str(step.get("id", ""))
	_event = str(step.get("event", ""))
	_index = index
	_total = total
	_title.text = str(step.get("title", ""))
	_line.text = str(step.get("body", ""))
	_progress.text = "Step %d of %d" % [index, total]
	var show_back := index > 1
	_back.visible = true
	_back.disabled = not show_back
	_back.modulate.a = 1.0 if show_back else 0.0
	_back.mouse_filter = Control.MOUSE_FILTER_STOP if show_back else Control.MOUSE_FILTER_IGNORE
	_skip.visible = allow_skip
	_place(target)


func _on_next() -> void:
	if _missing or _event != "acknowledge":
		fallback_next.emit()
		return
	acknowledged.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _ack_key(event):
		return
	acknowledged.emit()
	get_viewport().set_input_as_handled()


func _ack_key(event: InputEvent) -> bool:
	if not visible or _event != "acknowledge" or not event is InputEventKey:
		return false
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return false
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_SPACE:
		return true
	return event.is_action_pressed("ui_accept")


func _farm_view_ancestor() -> FarmView:
	var node: Node = self
	while node != null:
		if node is FarmView:
			return node as FarmView
		for child in node.get_children():
			if child is FarmView:
				return child as FarmView
		node = node.get_parent()
	return null


static func focus_rect_global(target: Control) -> Rect2:
	if target == null:
		return Rect2()
	var rect := target.get_global_rect()
	if target is PlotView:
		rect = (target as PlotView).spotlight_global_rect()
	elif str(target.name).contains("Icon"):
		var center := rect.get_center()
		rect = Rect2(center - Vector2(24, 24), Vector2(48, 48))
	elif str(target.name).begins_with("Buy_"):
		var center := rect.get_center()
		rect = Rect2(center - Vector2(96, 22), Vector2(192, 44))
	return rect


func _place(target: Control) -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	if size.x < 2.0 or size.y < 2.0:
		bounds = Rect2(Vector2.ZERO, get_viewport_rect().size)
	var hole := Rect2()
	var has_hole := target != null
	if target is Control and not target is PlotView:
		var shop_buy := str(target.name).begins_with("Buy_")
		has_hole = has_hole and (shop_buy or target.is_visible_in_tree())
	var avoid := Rect2()
	if has_hole:
		var spot := focus_rect_global(target)
		var avoid_global := spot
		if str(target.name).begins_with("Buy_"):
			var farm := _farm_view_ancestor()
			if farm != null:
				avoid_global = farm.tutorial_target_global_rect(target)
			else:
				avoid_global = target.get_global_rect()
		var origin := get_global_rect().position
		hole = Rect2(spot.position - origin, spot.size).grow(8.0)
		avoid = Rect2(avoid_global.position - origin, avoid_global.size).grow(8.0)
		hole = hole.intersection(Rect2(Vector2.ZERO, bounds.size))
		avoid = avoid.intersection(Rect2(Vector2.ZERO, bounds.size))
		if hole.size.x < 4.0 or hole.size.y < 4.0:
			has_hole = false
	if not has_hole:
		_dim_top.position = Vector2.ZERO
		_dim_top.size = bounds.size
		_dim_bottom.size = Vector2.ZERO
		_dim_left.size = Vector2.ZERO
		_dim_right.size = Vector2.ZERO
		_dim_nav_l.size = Vector2.ZERO
		_dim_nav_r.size = Vector2.ZERO
		_ring.visible = false
		_hole.visible = false
		_arrow.visible = false
		_note_missing()
		_show_next()
		_size_card()
		_card.position = Vector2(48, 48)
		_raise_card()
		return
	# Integer tile: shared edges double-composite the 72% scrim into a full-width dark line
	# (Spud PT8: y-bands where top∩sides and sides∩bottom overlap). No overlap, no gap.
	var x0 := int(floor(hole.position.x))
	var y0 := int(floor(hole.position.y))
	var x1 := int(ceil(hole.end.x))
	var y1 := int(ceil(hole.end.y))
	var width := int(ceil(bounds.size.x))
	var height := int(ceil(bounds.size.y))
	x0 = clampi(x0, 0, width)
	x1 = clampi(x1, x0, width)
	y0 = clampi(y0, 0, height)
	y1 = clampi(y1, y0, height)
	var bottom_end := height
	_dim_nav_l.size = Vector2.ZERO
	_dim_nav_r.size = Vector2.ZERO
	if _uses_nav_dock_clear():
		var nav := _nav_dock_local.intersection(Rect2(Vector2.ZERO, bounds.size))
		if nav.size.x > 4.0 and nav.size.y > 4.0:
			var nav_top := int(floor(nav.position.y))
			nav_top = clampi(nav_top, y1, height)
			bottom_end = nav_top
			var nav_y := int(ceil(nav.position.y))
			var nav_end_y := int(floor(nav.end.y))
			nav_end_y = mini(nav_end_y, height)
			var nav_x0 := int(floor(nav.position.x))
			var nav_x1 := int(ceil(nav.end.x))
			if nav_end_y > nav_y and nav_x0 > 0:
				_dim_nav_l.position = Vector2(0, nav_y)
				_dim_nav_l.size = Vector2(nav_x0, nav_end_y - nav_y)
			if nav_end_y > nav_y and nav_x1 < width:
				_dim_nav_r.position = Vector2(nav_x1, nav_y)
				_dim_nav_r.size = Vector2(width - nav_x1, nav_end_y - nav_y)
	_dim_top.position = Vector2.ZERO
	_dim_top.size = Vector2(width, y0)
	_dim_bottom.position = Vector2(0, y1)
	_dim_bottom.size = Vector2(width, maxi(0, height - y1))
	_dim_left.position = Vector2(0, y0)
	_dim_left.size = Vector2(x0, y1 - y0)
	_dim_right.position = Vector2(x1, y0)
	_dim_right.size = Vector2(maxi(0, width - x1), y1 - y0)
	hole = Rect2(x0, y0, x1 - x0, y1 - y0)
	var eat := _event == "acknowledge"
	_ring.visible = true
	_ring.position = hole.position
	_ring.size = hole.size
	_ring.queue_redraw()
	_hole.visible = eat
	_hole.position = hole.position
	_hole.size = hole.size
	_arrow.visible = true
	_missing = false
	_show_next()
	_size_card()
	var card_size := _card.size
	var avoid_rect := avoid if avoid.size.x > 1.0 else hole
	var card_pos := _pick_card_position(bounds.size, card_size, avoid_rect)
	_card.position = card_pos
	_card.size = card_size
	if card_pos.y > hole.end.y and hole.size.y < 140.0:
		var side := hole.position.x - 32.0
		_arrow.text = "▶"
		if side < 8.0:
			side = hole.end.x + 4.0
			_arrow.text = "◀"
		_arrow.position = Vector2(side, hole.get_center().y - 16.0)
	elif card_pos.y > hole.end.y:
		_arrow.text = "▲"
		_arrow.position = Vector2(hole.get_center().x - 10.0, hole.end.y + 4.0)
	else:
		_arrow.text = "▼"
		_arrow.position = Vector2(hole.get_center().x - 10.0, hole.position.y - 32.0)
	_raise_card()


func _show_next() -> void:
	if _next == null:
		return
	_next.visible = true
	var label := "Done" if _index >= _total and _total > 0 else "Next"
	ShellTheme.paint(_next, "primary", label)


func _size_card() -> void:
	var card_h := 168.0
	if _next != null and _next.visible:
		card_h = 200.0
	if _column != null:
		card_h = maxf(card_h, _column.get_combined_minimum_size().y + 24.0)
	_card.size = Vector2(480, card_h)


func _card_position_fits(pos: Vector2, card_size: Vector2, hole: Rect2, width: float, nav_top: float) -> bool:
	const GAP := 12.0
	var rect := Rect2(pos, card_size)
	if rect.position.x < GAP - 0.5 or rect.position.y < GAP - 0.5:
		return false
	if rect.end.x > width - GAP + 0.5 or rect.end.y > nav_top - GAP + 0.5:
		return false
	if rect.intersects(hole, false):
		return false
	return true


func _shop_panel_local() -> Rect2:
	var farm := _farm_view_ancestor()
	if farm != null and farm.has_method("shop_panel_local_rect"):
		return farm.shop_panel_local_rect()
	return Rect2()


func _card_clear_of_shop(pos: Vector2, card_size: Vector2) -> bool:
	var shop := _shop_panel_local()
	if shop.size.x < 4.0 or shop.size.y < 4.0:
		return true
	return not Rect2(pos, card_size).intersects(shop, false)


func _pick_card_position(bounds_size: Vector2, card_size: Vector2, hole: Rect2) -> Vector2:
	const CARD_PAD := 48.0
	const GAP := 12.0
	var width := bounds_size.x
	var height := bounds_size.y
	var nav_top := height
	if _uses_nav_dock_clear() and _nav_dock_local.size.y > 4.0:
		nav_top = _nav_dock_local.position.y

	var candidates: Array[Vector2] = []
	var shop := _shop_panel_local()
	if shop.size.x > 4.0:
		var left_x := clampf(shop.position.x - card_size.x - GAP, GAP, width - card_size.x - GAP)
		candidates.append(Vector2(left_x, GAP))
		candidates.append(Vector2(left_x, nav_top - card_size.y - GAP))
		candidates.append(Vector2(left_x, hole.get_center().y - card_size.y * 0.5))
	candidates.append(Vector2(CARD_PAD, GAP))
	candidates.append(Vector2(width - card_size.x - CARD_PAD, GAP))
	candidates.append(
		Vector2(width - card_size.x - CARD_PAD, nav_top - card_size.y - GAP)
	)
	candidates.append(Vector2(CARD_PAD, nav_top - card_size.y - GAP))
	if hole.size.y > 1.0:
		var above := hole.position.y - card_size.y - GAP
		candidates.append(
			Vector2(clampf(hole.get_center().x - card_size.x * 0.5, GAP, width - card_size.x - GAP), above)
		)
		var below := hole.end.y + GAP
		candidates.append(
			Vector2(clampf(hole.get_center().x - card_size.x * 0.5, GAP, width - card_size.x - GAP), below)
		)
	for pos in candidates:
		if _card_position_fits(pos, card_size, hole, width, nav_top) and _card_clear_of_shop(pos, card_size):
			return pos
	if hole.size.y > 1.0:
		var above_y := hole.position.y - card_size.y - GAP
		for x in [CARD_PAD, width - card_size.x - CARD_PAD, hole.get_center().x - card_size.x * 0.5]:
			var pos := Vector2(clampf(x, GAP, width - card_size.x - GAP), above_y)
			if _card_position_fits(pos, card_size, hole, width, nav_top):
				return pos
	return Vector2(GAP, GAP)


func _note_missing() -> void:
	_missing = true
	if _logged_missing.has(_step_id):
		return
	_logged_missing[_step_id] = true
	push_warning("Tutorial step %s has no target. Next will move on." % _step_id)


func _raise_card() -> void:
	if _card == null:
		return
	_card.z_index = 10
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	for dim in [_dim_top, _dim_bottom, _dim_left, _dim_right]:
		if dim != null:
			dim.z_index = 0
	if _ring != null:
		_ring.z_index = 1
	if _hole != null:
		_hole.z_index = 2
	move_child(_card, get_child_count() - 1)


func _dim() -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color(0.05, 0.03, 0.02, 0.72)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(rect)
	return rect
