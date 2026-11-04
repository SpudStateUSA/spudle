extends Control
class_name CrewCard

signal closed
signal changed

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var _card: Panel
var _list: VBoxContainer
var _note: Label
var _title: Label


func open(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	if _card == null:
		_build()
	visible = true
	_note.text = ""
	if _title != null:
		ShellTheme.style_panel_header(_title)
	_fill()
	_fit_card()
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
	column.add_theme_constant_override("separation", 0)
	_card.add_child(column)
	var title := Label.new()
	_title = title
	title.name = "CrewHeader"
	title.text = "The crew"
	title.clip_text = false
	title.custom_minimum_size.y = 40
	ShellTheme.style_panel_header(title)
	column.add_child(title)
	var header_gap := Control.new()
	header_gap.name = "CrewHeaderGap"
	header_gap.custom_minimum_size.y = 16
	header_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header_gap)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color", Color("b3a18c"))
	_note.visible = false
	column.add_child(_note)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 0)
	scroll.add_child(_list)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)
	var back := Button.new()
	back.name = "CrewClose"
	back.text = "Back to the dirt"
	back.theme_type_variation = &"SecondaryButton"
	back.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	ShellTheme.pin_kit_height(back)
	row.add_child(back)


func _fill() -> void:
	for child in _list.get_children():
		child.queue_free()
	var crop_rows := 0
	for job_id in catalog.job_order:
		crop_rows += _crops_for(str(job_id)).size()
	if crop_rows == 0:
		var empty := Label.new()
		empty.theme_type_variation = "LockLine"
		empty.text = "Nothing is in the pile yet. Scoop a ripe spud and it will wait here."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.clip_text = false
		_list.add_child(empty)
	for job_id in catalog.job_order:
		var job: Dictionary = catalog.jobs[job_id]
		var heading := Label.new()
		heading.text = "%s  %d/%d" % [str(job.name), Workers.count(state, job_id), int(job.max)]
		var full := Workers.job_full(catalog, state, str(job_id))
		if full != "":
			heading.text += " " + full
		heading.name = "CrewDuty"
		heading.theme_type_variation = &""
		ShellTheme.style_body(heading, 18, true, ShellTheme.INK)
		heading.custom_minimum_size.y = 40
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_list.add_child(heading)
		for crop_id in _crops_for(str(job_id)):
			var crop_row := _crop_row(str(job_id), crop_id)
			_list.add_child(crop_row)
			for button in crop_row.find_children("*", "Button", true, false):
				_fit_step(button as Button)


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


func _crops_for(job_id: String) -> PackedStringArray:
	var ids := PackedStringArray()
	var on_job: Dictionary = {}
	var raw = state.crew.get(job_id, null)
	if typeof(raw) == TYPE_DICTIONARY:
		on_job = raw
	for crop_id in catalog.crop_order:
		var id := str(crop_id)
		if int(state.army.get(id, 0)) > 0 or int(on_job.get(id, 0)) > 0:
			ids.append(id)
	return ids


func _crop_row(job_id: String, crop_id: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "CrewCropRow"
	row.custom_minimum_size.y = 48
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_theme_constant_override("separation", 16)
	var indent := Control.new()
	indent.custom_minimum_size.x = 24.0
	row.add_child(indent)
	var crop: Dictionary = catalog.crops[crop_id]
	var on_job := 0
	var raw = state.crew.get(job_id, null)
	if typeof(raw) == TYPE_DICTIONARY:
		on_job = int(raw.get(crop_id, 0))
	var name_label := Label.new()
	name_label.name = "CrewCropLabel"
	name_label.text = "%s  Pile %d" % [str(crop.name), int(state.army.get(crop_id, 0))]
	name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ShellTheme.style_body(name_label, 18, true, ShellTheme.INK)
	row.add_child(name_label)
	var step := HBoxContainer.new()
	step.add_theme_constant_override("separation", 8)
	step.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(step)
	var minus := Button.new()
	minus.name = "JobMinus_%s_%s" % [job_id, crop_id]
	minus.text = "−"
	minus.theme_type_variation = &""
	minus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	minus.pressed.connect(_assign.bind(job_id, crop_id, -1))
	step.add_child(minus)
	var count := Label.new()
	count.name = "CrewCount"
	count.text = str(on_job)
	count.custom_minimum_size = Vector2(28, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ShellTheme.style_sized(count, 22, ShellTheme.INK, true)
	step.add_child(count)
	var plus := Button.new()
	plus.name = "JobPlus_%s_%s" % [job_id, crop_id]
	plus.text = "+"
	plus.theme_type_variation = &""
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.pressed.connect(_assign.bind(job_id, crop_id, 1))
	step.add_child(plus)
	return row


func _fit_step(button: Button) -> void:
	button.custom_minimum_size = Vector2(44, 44)
	button.size = Vector2(44, 44)
	button.clip_text = false
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var font := load(ShellTheme.FONT_PATH) as FontFile
	if font != null:
		button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 20)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(color_name, ShellTheme.INK)
	button.add_theme_constant_override("outline_size", 0)
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("6b4424") if state_name == "hover" or state_name == "focus" else Color("5a3617")
		if state_name == "pressed":
			box.bg_color = Color("3f2610")
		box.set_corner_radius_all(22)
		box.content_margin_left = 4
		box.content_margin_top = 4
		box.content_margin_right = 4
		box.content_margin_bottom = 4
		button.add_theme_stylebox_override(state_name, box)


func _assign(job_id: String, crop_id: String, delta: int) -> void:
	var result := Workers.assign(catalog, state, job_id, crop_id, delta)
	_note.text = str(result.reason)
	_note.visible = _note.text != ""
	_fill()
	if bool(result.ok):
		changed.emit()
