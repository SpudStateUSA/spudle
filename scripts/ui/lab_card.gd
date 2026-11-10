extends Control
class_name LabCard

const RosterPortrait = preload("res://scripts/ui/roster_portrait.gd")

signal closed
signal changed

const LIST_FADE := 24.0
const PORTRAIT_PX := 72
const PURPOSE_HEADER := "Research here unlocks new potatoes for your collection—not stat upgrades from the farm shop or rebirth menu."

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
	header_gap.custom_minimum_size.y = 8
	header_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header_gap)
	var purpose := Label.new()
	purpose.name = "LabPurposeHeader"
	purpose.text = PURPOSE_HEADER
	purpose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ShellTheme.style_body(purpose, ShellTheme.BODY_SM, false, Color("b3a18c"))
	column.add_child(purpose)
	var purpose_gap := Control.new()
	purpose_gap.custom_minimum_size.y = 8
	purpose_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(purpose_gap)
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
	_scroll.size_flags_vertical = SIZE_SHRINK_BEGIN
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
		var row_id := str(recipe_id)
		var block := HBoxContainer.new()
		block.custom_minimum_size.y = float(PORTRAIT_PX)
		block.add_theme_constant_override("separation", 12)
		var portrait_frame := Control.new()
		portrait_frame.name = "PortraitFrame_" + row_id
		portrait_frame.custom_minimum_size = Vector2(PORTRAIT_PX, PORTRAIT_PX)
		portrait_frame.clip_contents = true
		var portrait := TextureRect.new()
		portrait.name = "Portrait_" + row_id
		portrait.texture = RosterPortrait.texture(catalog, row_id)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var zoom := RosterPortrait.fill_scale(portrait.texture)
		var drawn := float(PORTRAIT_PX) * zoom
		portrait.custom_minimum_size = Vector2(drawn, drawn)
		portrait.size = Vector2(drawn, drawn)
		portrait.position = Vector2((float(PORTRAIT_PX) - drawn) * 0.5, (float(PORTRAIT_PX) - drawn) * 0.5)
		portrait_frame.add_child(portrait)
		block.add_child(portrait_frame)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block.add_child(text)
		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 8)
		text.add_child(title_row)
		var heading := Label.new()
		heading.name = "UnlockName_" + row_id
		heading.text = catalog.roster_name(row_id)
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		heading.clip_text = false
		ShellTheme.style_body(heading, ShellTheme.BODY_LG, true, Color("f0e2c8"))
		title_row.add_child(heading)
		var recipe_key := row_id
		if _info == null:
			_info = InfoPanel.new()
			_info.name = "LabInfo"
			add_child(_info)
		var badge := InfoPanel.badge(preload("res://assets/ui/icons/icon_flask.png"), "LabIcon_" + row_id)
		InfoPanel.bind(badge, self, _info, func() -> String:
			return UpgradeInfo.lab(catalog, recipe_key)
		)
		title_row.add_child(badge)
		var blurb := Label.new()
		blurb.text = str(recipe.blurb)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.clip_text = false
		ShellTheme.style_body(blurb, ShellTheme.BODY_SM, false, Color("b3a18c"))
		text.add_child(blurb)
		var cost := Label.new()
		cost.text = "%d brains, %d coins. %s · %s" % [
			int(recipe.brains),
			int(recipe.coins),
			str(recipe.rarity).capitalize(),
			str(recipe.trait).capitalize(),
		]
		cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cost.clip_text = false
		ShellTheme.style_body(cost, ShellTheme.BODY_SM, false, Color("f0e2c8"))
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
	layout_lists()


func layout_lists() -> void:
	if _list == null or _scroll == null:
		return
	var heights := PackedFloat32Array()
	for child in _list.get_children():
		var row := child as Control
		if row == null:
			continue
		var h := maxf(row.custom_minimum_size.y, row.get_combined_minimum_size().y)
		heights.append(h)
	var font_px := get_theme_default_font_size()
	if font_px < 1:
		font_px = 28
	var box := ShellLayout.big_card(font_px)
	if size.y > 200.0:
		box.y = minf(box.y, size.y - 48.0)
	var host_h := _list_host.size.y if _list_host != null else 0.0
	var avail := maxf(float(PORTRAIT_PX), box.y - 220.0 - LIST_FADE)
	if host_h > 80.0:
		avail = maxf(float(PORTRAIT_PX), host_h - LIST_FADE)
	var span := ShellLayout.snapped_row_span(heights, 10.0, avail)
	_scroll.custom_minimum_size.y = span
	_scroll.size.y = span


func _place_list_fade() -> void:
	if _list_host == null or _scroll == null or _fade == null:
		return
	layout_lists()
	_scroll.position = Vector2.ZERO
	_scroll.size.x = _list_host.size.x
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
