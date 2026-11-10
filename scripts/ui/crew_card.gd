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
	title.text = "Collection"
	title.clip_text = false
	title.custom_minimum_size.y = 40
	ShellTheme.style_panel_header(title)
	column.add_child(title)
	var header_gap := Control.new()
	header_gap.name = "CrewHeaderGap"
	header_gap.custom_minimum_size.y = 16
	header_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header_gap)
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
	for child in _collection.get_children():
		child.queue_free()
	_fill_collection()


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


func _fill_collection() -> void:
	if _collection == null or catalog == null or state == null:
		return
	var rarity_note := Label.new()
	rarity_note.name = "CrewCollectionRarityNote"
	rarity_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rarity_note.text = CrewInfo.collection_rarity_blurb()
	ShellTheme.style_body(rarity_note, ShellTheme.BODY_SM, false, Color("b3a18c"))
	_collection.add_child(rarity_note)
	var rows: Array = CrewInfo.collection_rows(catalog, state)
	if rows.is_empty():
		var empty := Label.new()
		empty.theme_type_variation = "LockLine"
		empty.text = "Unlocked spuds appear here as you breed or find them."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_collection.add_child(empty)
		return
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = row
		var line := Label.new()
		line.name = "CrewCollectionRow"
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var status := "unlocked" if bool(entry.get("unlocked", false)) else "locked"
		line.text = "%s (%s) — %s" % [
			str(entry.name),
			str(entry.rarity).capitalize(),
			status,
		]
		ShellTheme.style_body(line, ShellTheme.BODY_SM, false, ShellTheme.INK)
		if settings != null and settings.tooltips:
			line.tooltip_text = str(entry.help)
			TooltipWrap.bind(line)
		else:
			line.tooltip_text = ""
		_collection.add_child(line)
