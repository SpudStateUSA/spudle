extends Control
class_name RebirthCard

signal closed
signal changed

var catalog: Catalog
var state: FarmState
var _card: Panel
var _list: VBoxContainer
var _note: Label
var _gain: Label
var _do: Button


func open(next_catalog: Catalog, next_state: FarmState) -> void:
	catalog = next_catalog
	state = next_state
	if _card == null:
		_build()
	visible = true
	_fill()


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
	for id in catalog.rebirth_order:
		var row: Dictionary = catalog.rebirth[id]
		var block := VBoxContainer.new()
		block.name = "RebirthUpgrade_" + id
		var header := Label.new()
		header.text = "%s  lv %d" % [str(row.name), Rebirth.level(state, id)]
		header.add_theme_color_override("font_color", Color("f0e2c8"))
		block.add_child(header)
		var blurb := Label.new()
		blurb.text = str(row.description)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.add_theme_color_override("font_color", Color("b3a18c"))
		block.add_child(blurb)
		var button := Button.new()
		button.name = "RebirthBuy_" + id
		var price := Rebirth.cost(catalog, state, id)
		if price < 0:
			button.text = "Maxed"
			button.disabled = true
		else:
			button.text = "Spend %d eyes" % price
			button.disabled = not Rebirth.can_buy(catalog, state, id)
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
	_note.text = "Banked %d eyes. The field is new." % int(result.eyes)
	_fill()
	changed.emit()
