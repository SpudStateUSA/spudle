extends Control
class_name LabCard

signal closed
signal changed

var catalog: Catalog
var state: FarmState
var _card: Panel
var _list: VBoxContainer
var _note: Label


func open(next_catalog: Catalog, next_state: FarmState) -> void:
	catalog = next_catalog
	state = next_state
	if _card == null:
		_build()
	visible = true
	_note.text = ""
	_fill()


func _process(_delta: float) -> void:
	if not visible or catalog == null or state == null:
		return
	for recipe_id in catalog.mutation_order:
		var button := find_child("Research_" + str(recipe_id), true, false) as Button
		if button == null:
			continue
		button.disabled = not Lab.can_research(catalog, state, str(recipe_id))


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
	title.text = "Mutation lab"
	title.add_theme_color_override("font_color", Color("f0e2c8"))
	column.add_child(title)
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
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)
	var back := Button.new()
	back.name = "LabClose"
	back.text = "Back to the dirt"
	back.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	row.add_child(back)


func _fill() -> void:
	for child in _list.get_children():
		child.queue_free()
	for recipe_id in catalog.mutation_order:
		var recipe: Dictionary = catalog.mutations[recipe_id]
		var crop: Dictionary = catalog.crops[recipe_id]
		var block := VBoxContainer.new()
		var heading := Label.new()
		heading.text = str(crop.name)
		heading.add_theme_color_override("font_color", Color("f0e2c8"))
		block.add_child(heading)
		var blurb := Label.new()
		blurb.text = str(recipe.blurb)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.add_theme_color_override("font_color", Color("b3a18c"))
		block.add_child(blurb)
		var cost := Label.new()
		var unlocked := bool(state.unlocked.get(recipe_id, false))
		var tail := " Already in the dirt." if unlocked else ""
		cost.text = "%d brains, %d coins. %s. %s.%s" % [
			int(recipe.brains),
			int(recipe.coins),
			str(recipe.rarity),
			str(recipe.trait),
			tail,
		]
		cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cost.add_theme_color_override("font_color", Color("f0e2c8"))
		block.add_child(cost)
		var button := Button.new()
		button.name = "Research_" + str(recipe_id)
		button.text = "Research"
		button.disabled = not Lab.can_research(catalog, state, str(recipe_id))
		button.pressed.connect(_research.bind(str(recipe_id)))
		block.add_child(button)
		_list.add_child(block)


func _research(recipe_id: String) -> void:
	var result := Lab.research(catalog, state, recipe_id)
	_note.text = str(result.reason)
	_fill()
	if bool(result.ok):
		changed.emit()
