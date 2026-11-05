extends Control
class_name LabCard

signal closed
signal changed

const LIST_FADE := 24.0

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var _card: Panel
var _list: VBoxContainer
var _note: Label
var _list_host: Control
var _scroll: ScrollContainer
var _fade: TextureRect
var _info: InfoPanel


func open(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	if _card == null:
		_build()
	visible = true
	_note.text = ""
	_note.visible = false
	_fill()
	_fit_card()
	PanelMotion.reveal(_card, settings)


func _process(_delta: float) -> void:
	if not visible or catalog == null or state == null:
		return
	for recipe_id in catalog.mutation_order:
		var reason := Lab.block(catalog, state, str(recipe_id))
		var button := find_child("Research_" + str(recipe_id), true, false) as Button
		if button != null:
			button.disabled = reason != ""
		var lock := find_child("Block_" + str(recipe_id), true, false) as Label
		if lock == null:
			continue
		lock.text = reason
		lock.visible = reason != ""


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
	column.add_theme_constant_override("separation", 0)
	_card.add_child(column)
	var title := Label.new()
	title.name = "LabHeader"
	title.text = "Mutation lab"
	ShellTheme.style_panel_header(title)
	column.add_child(title)
	var header_gap := Control.new()
	header_gap.custom_minimum_size.y = 16
	header_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header_gap)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color", Color("b3a18c"))
	column.add_child(_note)
	_list_host = Control.new()
	_list_host.name = "LabList"
	_list_host.size_flags_vertical = SIZE_EXPAND_FILL
	_list_host.size_flags_horizontal = SIZE_EXPAND_FILL
	_list_host.resized.connect(_place_list_fade)
	column.add_child(_list_host)
	_scroll = ScrollContainer.new()
	_scroll.name = "LabScroll"
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_list_host.add_child(_scroll)
	_fade = TextureRect.new()
	_fade.name = "LabFade"
	_fade.mouse_filter = MOUSE_FILTER_IGNORE
	_fade.texture = _list_fade()
	_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade.stretch_mode = TextureRect.STRETCH_SCALE
	_list_host.add_child(_fade)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)
	_place_list_fade()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)
	var back := Button.new()
	back.name = "LabClose"
	ShellTheme.paint(back, "secondary", "Close lab")
	back.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	row.add_child(back)


func _fill() -> void:
	for child in _list.get_children():
		child.queue_free()
	if catalog.mutation_order.is_empty():
		var empty := Label.new()
		empty.theme_type_variation = "LockLine"
		empty.text = "The book has no recipes."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.clip_text = false
		_list.add_child(empty)
		return
	for recipe_id in catalog.mutation_order:
		var recipe: Dictionary = catalog.mutations[recipe_id]
		var crop: Dictionary = catalog.crops[recipe_id]
		var block := HBoxContainer.new()
		block.add_theme_constant_override("separation", 12)
		var badge := InfoPanel.badge(preload("res://assets/ui/icons/icon_flask.png"), "LabIcon_" + str(recipe_id))
		var recipe_key := str(recipe_id)
		if _info == null:
			_info = InfoPanel.new()
			_info.name = "LabInfo"
			add_child(_info)
		InfoPanel.bind(badge, self, _info, func() -> String:
			return UpgradeInfo.lab(catalog, recipe_key)
		)
		block.add_child(badge)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block.add_child(text)
		var heading := Label.new()
		heading.text = str(crop.name)
		heading.add_theme_color_override("font_color", Color("f0e2c8"))
		text.add_child(heading)
		var blurb := Label.new()
		blurb.text = str(recipe.blurb)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.add_theme_color_override("font_color", Color("b3a18c"))
		text.add_child(blurb)
		var cost := Label.new()
		cost.text = "%d brains, %d coins. %s · %s" % [
			int(recipe.brains),
			int(recipe.coins),
			str(recipe.rarity).capitalize(),
			str(recipe.trait).capitalize(),
		]
		cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cost.add_theme_color_override("font_color", Color("f0e2c8"))
		text.add_child(cost)
		var reason := Lab.block(catalog, state, str(recipe_id))
		var lock := Label.new()
		lock.name = "Block_" + str(recipe_id)
		lock.theme_type_variation = "LockLine"
		lock.text = reason
		lock.visible = reason != ""
		lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock.clip_text = false
		text.add_child(lock)
		var action := HBoxContainer.new()
		action.alignment = BoxContainer.ALIGNMENT_END
		text.add_child(action)
		var button := Button.new()
		button.name = "Research_" + str(recipe_id)
		button.disabled = reason != ""
		button.pressed.connect(_research.bind(str(recipe_id)))
		ShellTheme.paint(button, "small_primary" if reason == "" else "small", "Research", reason != "")
		action.add_child(button)
		_list.add_child(block)


func _place_list_fade() -> void:
	if _list_host == null or _scroll == null or _fade == null:
		return
	_scroll.position = Vector2.ZERO
	_scroll.size = _list_host.size
	_fade.position = Vector2(0.0, maxf(0.0, _list_host.size.y - LIST_FADE))
	_fade.size = Vector2(_list_host.size.x, LIST_FADE)


func _list_fade() -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color("1a120b", 0.0), Color("1a120b")])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 4
	tex.height = int(LIST_FADE)
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	return tex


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


func _research(recipe_id: String) -> void:
	var result := Lab.research(catalog, state, recipe_id)
	_note.text = str(result.reason)
	_note.visible = _note.text != ""
	_fill()
	if bool(result.ok):
		changed.emit()
