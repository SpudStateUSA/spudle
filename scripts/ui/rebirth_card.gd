extends Control
class_name RebirthCard

signal closed
signal changed
signal reborn(eyes: int)
signal rebirth_now_requested

var catalog: Catalog
var state: FarmState
var settings: GameSettings
const LIST_FADE := 64.0

var _card: Panel
var _list: VBoxContainer
var _note: Label
var _gain: Label
var _do: Button
var _list_host: Control
var _scroll: ScrollContainer
var _fade: TextureRect
var _info: InfoPanel
var _grown_height := 0.0
var _coach_actions_locked := false


func open(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	if _card == null:
		_build()
	visible = true
	_fill()
	_fit_card()
	_sync_list_layout()
	PanelMotion.reveal(_card, settings)


func _build() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = ShellTheme.SCRIM
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_STOP
	add_child(dim)
	_card = Panel.new()
	_card.set_anchors_preset(PRESET_CENTER)
	_card.offset_left = -460
	_card.offset_top = -320
	_card.offset_right = 460
	_card.offset_bottom = 320
	add_child(_card)
	var column := VBoxContainer.new()
	column.set_anchors_preset(PRESET_FULL_RECT)
	column.offset_left = 28
	column.offset_top = 24
	column.offset_right = -28
	column.offset_bottom = -24
	column.add_theme_constant_override("separation", 12)
	_card.add_child(column)
	var title := Label.new()
	title.name = "RebirthHeader"
	title.text = "Rebirth"
	title.clip_text = false
	title.custom_minimum_size.y = 36.0
	ShellTheme.style_panel_header(title)
	column.add_child(title)
	_gain = Label.new()
	_gain.name = "RebirthGain"
	_gain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gain.clip_text = false
	_gain.custom_minimum_size.y = 32.0
	_gain.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ShellTheme.style_body(_gain, ShellTheme.BODY_LG, true, Color("f0e2c8"))
	column.add_child(_gain)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.clip_text = false
	ShellTheme.style_body(_note, ShellTheme.BODY_SM, false, Color("b3a18c"))
	column.add_child(_note)
	_list_host = Control.new()
	_list_host.name = "RebirthList"
	_list_host.size_flags_vertical = SIZE_EXPAND_FILL
	_list_host.size_flags_horizontal = SIZE_EXPAND_FILL
	_list_host.resized.connect(_place_list_fade)
	column.add_child(_list_host)
	_scroll = ScrollContainer.new()
	_scroll.name = "RebirthScroll"
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_list_host.add_child(_scroll)
	_fade = TextureRect.new()
	_fade.name = "RebirthFade"
	_fade.mouse_filter = MOUSE_FILTER_IGNORE
	_fade.z_index = 2
	_fade.texture = _list_fade()
	_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade.stretch_mode = TextureRect.STRETCH_SCALE
	_list_host.add_child(_fade)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 16)
	_scroll.add_child(_list)
	_place_list_fade()
	var row := HBoxContainer.new()
	row.name = "RebirthActions"
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var back := Button.new()
	back.name = "RebirthClose"
	ShellTheme.paint(back, "secondary", "Keep it")
	back.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	row.add_child(back)
	_do = Button.new()
	_do.name = "DoRebirth"
	ShellTheme.paint(_do, "primary", "Rebirth now")
	_do.pressed.connect(func() -> void: rebirth_now_requested.emit())
	row.add_child(_do)


func _paint_coach_disabled(button: Button, tier: String, label: String) -> void:
	if button == null:
		return
	button.disabled = false
	button.icon = null
	ShellTheme.paint(button, tier, label, false)
	if tier == "primary":
		ShellTheme.paint_rebirth_now(button, false)
	var sized := button.custom_minimum_size
	var normal := button.get_theme_stylebox("normal") as StyleBoxFlat
	button.disabled = true
	button.icon = null
	button.custom_minimum_size = sized
	if normal != null:
		var muted := normal.duplicate() as StyleBoxFlat
		muted.bg_color = Color("8a7f6c")
		button.add_theme_stylebox_override("disabled", muted)


func set_coach_actions_visible(show_row: bool) -> void:
	var row := find_child("RebirthActions", true, false) as CanvasItem
	if row != null:
		row.visible = show_row
		if show_row:
			set_coach_actions_locked(false)


func set_coach_actions_locked(locked: bool) -> void:
	_coach_actions_locked = locked
	var row := find_child("RebirthActions", true, false) as CanvasItem
	var back := find_child("RebirthClose", true, false) as Button
	if row != null:
		row.visible = true
	if locked:
		_paint_coach_disabled(back, "secondary", "Keep it")
		_paint_coach_disabled(_do, "primary", "Rebirth now")
	elif back != null:
		back.disabled = false
		ShellTheme.paint(back, "secondary", "Keep it", false)
	if catalog != null and state != null:
		_fill()


func _sync_list_layout() -> void:
	if not visible:
		return
	_place_list_fade()
	_grow_to_list()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_RESIZED:
		_sync_list_layout()


func _life_line(eyes: int, gain: int, fertilizer) -> String:
	if gain < 1 and LogMoney.parse(fertilizer).lt(1.0):
		return "Eyes %d — nothing banked yet this life." % eyes
	if gain < 1:
		return "Eyes %d — no eye ready to bank yet." % eyes
	var word := "eye" if gain == 1 else "eyes"
	return "+%d %s (total after rebirth: %d)." % [gain, word, eyes + gain]


func _fill() -> void:
	if _list == null or catalog == null or state == null:
		return
	for child in _list.get_children():
		child.queue_free()
	var gain := Rebirth.preview(catalog, state)
	_gain.text = _life_line(state.eyes, gain, state.run_fertilizer)
	_do.disabled = gain < 1
	ShellTheme.paint(_do, "primary", "Rebirth now", gain < 1)
	ShellTheme.paint_rebirth_now(_do, gain < 1)
	if _coach_actions_locked:
		var keep := find_child("RebirthClose", true, false) as Button
		_paint_coach_disabled(keep, "secondary", "Keep it")
		_paint_coach_disabled(_do, "primary", "Rebirth now")
	_note.text = RebirthCopy.card_note()
	for id in catalog.rebirth_order:
		var offer := RowCopy.rebirth(catalog, state, id, false)
		var block := HBoxContainer.new()
		block.name = "RebirthUpgrade_" + id
		block.mouse_filter = Control.MOUSE_FILTER_STOP
		block.add_theme_constant_override("separation", 12)
		var row_id := str(id)
		if _info == null:
			_info = InfoPanel.new()
			_info.name = "RebirthInfo"
			add_child(_info)
		var badge := InfoPanel.badge(preload("res://assets/ui/icons/icon_shield.png"), "RebirthIcon_" + row_id)
		InfoPanel.bind(badge, self, _info, func() -> String:
			return UpgradeInfo.rebirth(catalog, state, catalog.rebirth[row_id])
		)
		block.add_child(badge)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block.add_child(text)
		var header := Label.new()
		header.text = offer.title
		header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		header.clip_text = false
		ShellTheme.style_body(header, ShellTheme.BODY_LG, true, Color("f0e2c8"))
		text.add_child(header)
		var blurb := Label.new()
		blurb.text = offer.body
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.clip_text = false
		ShellTheme.style_body(blurb, ShellTheme.BODY_SM, false, Color("b3a18c"))
		text.add_child(blurb)
		var action := HBoxContainer.new()
		action.alignment = BoxContainer.ALIGNMENT_END
		text.add_child(action)
		var button := Button.new()
		button.name = "RebirthBuy_" + id
		button.disabled = offer.disabled
		button.tooltip_text = ""
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		ShellTheme.paint(button, "small", offer.button, offer.disabled)
		button.pressed.connect(_on_buy.bind(id))
		action.add_child(button)
		_list.add_child(block)


func _on_buy(id: String) -> void:
	var result := Rebirth.buy(catalog, state, id)
	if not bool(result.ok):
		_note.text = "Not enough eyes."
		return
	_note.text = "The upgrade stays when the field is plowed under."
	_fill()
	changed.emit()


func perform_rebirth() -> void:
	var result := Rebirth.perform(catalog, state)
	if not bool(result.ok):
		_note.text = "This life has not earned an eye yet."
		return
	var eyes := int(result.eyes)
	_note.text = "Banked %d eyes. The field is new." % eyes
	_fill()
	_celebrate(eyes)
	changed.emit()
	reborn.emit(eyes)


func _place_list_fade() -> void:
	if _list_host == null or _scroll == null or _fade == null:
		return
	_scroll.position = Vector2.ZERO
	_scroll.size = _list_host.size
	_fade.position = Vector2(0.0, maxf(0.0, _list_host.size.y - LIST_FADE))
	_fade.size = Vector2(_list_host.size.x, LIST_FADE)
	var bar := _scroll.get_v_scroll_bar()
	_fade.visible = bar != null and bar.max_value > bar.page + 1.0


func _list_fade() -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([
		Color("1a120b", 0.0),
		Color("1a120b", 0.35),
		Color("1a120b"),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 8
	tex.height = int(LIST_FADE)
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	return tex


func _grow_to_list() -> void:
	if _scroll == null or _card == null:
		return
	var bar := _scroll.get_v_scroll_bar()
	if bar == null or bar.page < 40.0:
		return
	var overflow := bar.max_value - bar.page
	if overflow <= 2.0:
		return
	var room := size.y - 48.0
	var next := _card.size.y + overflow + 16.0
	if room >= 640.0:
		next = minf(next, room)
	if next <= _card.size.y + 1.0:
		return
	_grown_height = next
	_fit_card()
	_sync_list_layout()


func _fit_card() -> void:
	var font_px := get_theme_default_font_size()
	if font_px < 1:
		font_px = 28
	var box := ShellLayout.big_card(font_px)
	if _grown_height > box.y:
		box.y = _grown_height
	var room := size.y - 48.0
	if room >= 640.0:
		box.y = minf(box.y, room)
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 0.5
	_card.anchor_bottom = 0.5
	_card.offset_left = -box.x * 0.5
	_card.offset_right = box.x * 0.5
	_card.offset_top = -box.y * 0.5
	_card.offset_bottom = box.y * 0.5
	_card.custom_minimum_size = box
	_place_list_fade()
	_sync_list_layout()


func _celebrate(eyes: int) -> void:
	if _card.has_meta("reveal"):
		var old: Variant = _card.get_meta("reveal")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var label := Label.new()
	label.text = "+%d eyes" % eyes
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Color("f0e2c8"))
	label.position = Vector2(24, 48)
	_card.add_child(label)
	if not GameSettings.allows_motion(settings):
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if is_instance_valid(label):
				label.queue_free()
		)
		return
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2.ONE
	var tween := create_tween()
	tween.tween_property(_card, "scale", Vector2(1.04, 1.04), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_card, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var rise := create_tween()
	rise.tween_property(label, "position", label.position + Vector2(0, -28), 0.9)
	rise.tween_callback(label.queue_free)
