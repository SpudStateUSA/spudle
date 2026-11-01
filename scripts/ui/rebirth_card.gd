extends Control
class_name RebirthCard

signal closed
signal changed
signal reborn(eyes: int)

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var _card: Panel
var _list: VBoxContainer
var _note: Label
var _gain: Label
var _do: Button


func open(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	if _card == null:
		_build()
	visible = true
	_fill()
	_fit_card()
	PanelMotion.reveal(_card, settings)


func _build() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_STOP
	add_child(dim)
	_card = Panel.new()
	_card.set_anchors_preset(PRESET_CENTER)
	_card.offset_left = -460
	_card.offset_top = -320
	_card.offset_right = 460
	_card.offset_bottom = 320
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241c16")
	style.set_border_width_all(1)
	style.border_color = Color("c6d36a")
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_card.add_theme_stylebox_override("panel", style)
	add_child(_card)
	var column := VBoxContainer.new()
	column.set_anchors_preset(PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 8)
	_card.add_child(column)
	var title := Label.new()
	title.text = "Rebirth"
	title.add_theme_color_override("font_color", Color("f0e2c8"))
	column.add_child(title)
	_gain = Label.new()
	_gain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gain.add_theme_color_override("font_color", Color("f0e2c8"))
	column.add_child(_gain)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color", Color("b3a18c"))
	column.add_child(_note)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.add_child(row)
	_do = Button.new()
	_do.name = "DoRebirth"
	_do.pressed.connect(_on_rebirth)
	row.add_child(_do)
	var back := Button.new()
	back.name = "RebirthClose"
	back.text = "Not yet"
	back.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	row.add_child(back)


func _fill() -> void:
	if _list == null or catalog == null or state == null:
		return
	for child in _list.get_children():
		child.queue_free()
	var gain := Rebirth.preview(catalog, state)
	_gain.text = "Eyes %d. This life would bank %d more. Brains counted %s." % [
		state.eyes,
		gain,
		BigNumber.format(state.run_brains),
	]
	_do.text = "Rebirth for %d eyes" % gain
	_do.disabled = gain < 1
	_note.text = "The field, the crew, the lab, and the town wins reset. Eyes and these upgrades stay."
	var tips := settings != null and settings.tooltips
	for id in catalog.rebirth_order:
		var offer := RowCopy.rebirth(catalog, state, id, tips)
		var block := VBoxContainer.new()
		block.name = "RebirthUpgrade_" + id
		block.mouse_filter = Control.MOUSE_FILTER_STOP
		block.tooltip_text = offer.tip
		var header := Label.new()
		header.text = offer.title
		header.add_theme_color_override("font_color", Color("f0e2c8"))
		block.add_child(header)
		var blurb := Label.new()
		blurb.text = offer.body
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.clip_text = false
		blurb.add_theme_color_override("font_color", Color("b3a18c"))
		block.add_child(blurb)
		var button := Button.new()
		button.name = "RebirthBuy_" + id
		button.text = offer.button
		button.disabled = offer.disabled
		button.tooltip_text = offer.tip
		button.pressed.connect(_on_buy.bind(id))
		block.add_child(button)
		_list.add_child(block)


func _on_buy(id: String) -> void:
	var result := Rebirth.buy(catalog, state, id)
	if not bool(result.ok):
		_note.text = "Not enough eyes."
		return
	_note.text = "The upgrade stays when the field is plowed under."
	_fill()
	changed.emit()


func _on_rebirth() -> void:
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


func _fit_card() -> void:
	var font_px := get_theme_default_font_size()
	if font_px < 1:
		font_px = 28
	var box := ShellLayout.big_card(font_px)
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 0.5
	_card.anchor_bottom = 0.5
	_card.offset_left = -box.x * 0.5
	_card.offset_right = box.x * 0.5
	_card.offset_top = -box.y * 0.5
	_card.offset_bottom = box.y * 0.5
	_card.custom_minimum_size = box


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
