extends Control
class_name CrewCard

const CrewInfo = preload("res://scripts/ui/crew_info.gd")
const TooltipWrap = preload("res://scripts/ui/tooltip_wrap.gd")

signal closed
signal changed

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var _card: Panel
var _list: VBoxContainer
var _collection: VBoxContainer
var _note: Label
var _title: Label
var _info_panel: InfoPanel


func open(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	if _card == null:
		_build()
	if _info_panel == null:
		_info_panel = InfoPanel.new()
		_info_panel.name = "CrewInfoPanel"
		add_child(_info_panel)
	visible = true
	_note.text = ""
	if Workers.count(state, "harvest") > 0:
		_note.text = "Scoop becomes automatic."
		_note.visible = true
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
	_collection = VBoxContainer.new()
	_collection.name = "CrewCollection"
	_collection.size_flags_horizontal = SIZE_EXPAND_FILL
	_collection.add_theme_constant_override("separation", 4)
	_list.add_child(_collection)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)
	var back := Button.new()
	back.name = "CrewClose"
	ShellTheme.paint(back, "secondary", "Back to farm")
	back.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	row.add_child(back)


func _fill() -> void:
	for child in _list.get_children():
		if child == _collection:
			continue
		child.queue_free()
	if _collection != null:
		for child in _collection.get_children():
			child.queue_free()
	_fill_collection()
	var crop_rows := 0
	for job_id in catalog.job_order:
		crop_rows += _crops_for(str(job_id)).size()
	if crop_rows == 0:
		var empty := Label.new()
		empty.theme_type_variation = "LockLine"
		empty.text = "Nothing is in the pile yet. Scoop a ripe spud and it will wait here."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.clip_text = false
		_collection.add_child(empty)
	for job_id in catalog.job_order:
		var job: Dictionary = catalog.jobs[job_id]
		var heading_row := HBoxContainer.new()
		heading_row.name = "CrewDutyRow"
		heading_row.add_theme_constant_override("separation", 12)
		heading_row.custom_minimum_size.y = 40
		heading_row.alignment = BoxContainer.ALIGNMENT_CENTER
		var icon_path := CrewInfo.job_icon(str(job_id))
		var badge := InfoPanel.badge(load(icon_path) as Texture2D, "CrewJobIcon")
		heading_row.add_child(badge)
		var heading := Label.new()
		heading.text = "%s  %d/%d" % [str(job.name), Workers.count(state, job_id), int(job.max)]
		var full := Workers.job_full(catalog, state, str(job_id))
		if full != "":
			heading.text += " " + full
		heading.name = "CrewDuty"
		heading.theme_type_variation = &""
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ShellTheme.style_body(heading, 18, true, ShellTheme.INK)
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if settings != null and settings.tooltips:
			heading.tooltip_text = CrewInfo.job_help(str(job_id))
			TooltipWrap.bind(heading)
		else:
			heading.tooltip_text = ""
		heading_row.add_child(heading)
		_list.add_child(heading_row)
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
	var tally := CrewInfo.tally(state, crop_id)
	var name_label := Label.new()
	name_label.name = "CrewCropLabel"
	name_label.text = "%s  pile %d  assigned %d  out %d" % [
		str(crop.name),
		int(tally.pile),
		int(tally.assigned),
		int(tally.deployed),
	]
	name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ShellTheme.style_body(name_label, 18, true, ShellTheme.INK)
	if settings != null and settings.tooltips:
		name_label.tooltip_text = CrewInfo.crop_rarity_line(catalog, crop_id)
		TooltipWrap.bind(name_label)
	else:
		name_label.tooltip_text = ""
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
	ShellTheme.style_stepper(button)


func _fill_collection() -> void:
	if _collection == null or catalog == null or state == null:
		return
	var head := Label.new()
	head.name = "CrewCollectionHeader"
	head.text = "Collection"
	ShellTheme.style_body(head, 18, true, Color("ffe14d"))
	_collection.add_child(head)
	var rarity_note := Label.new()
	rarity_note.name = "CrewCollectionRarityNote"
	rarity_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rarity_note.text = CrewInfo.collection_rarity_blurb()
	ShellTheme.style_body(rarity_note, 15, false, Color("b3a18c"))
	_collection.add_child(rarity_note)
	var rows: Array = CrewInfo.collection_rows(catalog, state)
	if rows.is_empty():
		var empty := Label.new()
		empty.theme_type_variation = "LockLine"
		empty.text = "Scoop spuds to fill the pile. Unlocked crops appear here."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_collection.add_child(empty)
		return
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = row
		var t: Dictionary = entry.tally
		var line := Label.new()
		line.name = "CrewCollectionRow"
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.text = "%s (%s) — owned %d · pile %d · jobs %d · raid %d" % [
			str(entry.name),
			str(entry.rarity).capitalize(),
			int(t.total),
			int(t.pile),
			int(t.assigned),
			int(t.deployed),
		]
		ShellTheme.style_body(line, 16, false, ShellTheme.INK)
		if settings != null and settings.tooltips:
			line.tooltip_text = str(entry.help)
			TooltipWrap.bind(line)
		else:
			line.tooltip_text = ""
		_collection.add_child(line)


func _assign(job_id: String, crop_id: String, delta: int) -> void:
	var result := Workers.assign(catalog, state, job_id, crop_id, delta)
	_note.text = str(result.reason)
	_note.visible = _note.text != ""
	_fill()
	if bool(result.ok):
		changed.emit()
