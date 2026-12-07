extends Control
class_name SaveTransferPanel

signal closed

var catalog: Catalog
var state: FarmState
var on_apply: Callable
var on_export: Callable

var _export_field: LineEdit
var _status: Label


func setup(next_catalog: Catalog, next_state: FarmState, export_fn: Callable, apply_fn: Callable) -> void:
	catalog = next_catalog
	state = next_state
	on_export = export_fn
	on_apply = apply_fn
	if _export_field == null:
		_build()
	else:
		_refresh_export()


func show_panel() -> void:
	visible = true
	_refresh_export()
	if _status != null:
		_status.text = ""
	grab_focus()


func _build() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = ShellTheme.SCRIM
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var card := Panel.new()
	card.name = "SaveTransferCard"
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -360
	card.offset_right = 360
	card.offset_top = -220
	card.offset_bottom = 220
	add_child(card)
	var box := VBoxContainer.new()
	box.set_anchors_preset(PRESET_FULL_RECT)
	box.offset_left = 24
	box.offset_top = 24
	box.offset_right = -24
	box.offset_bottom = -24
	card.add_child(box)
	var title := Label.new()
	title.text = "Copy or restore save"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var hint := Label.new()
	hint.text = "Export copies a checksummed string. Import replaces this save after backing up the current file."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	_export_field = LineEdit.new()
	_export_field.name = "SaveExportField"
	_export_field.placeholder_text = "Paste save string to import"
	box.add_child(_export_field)
	var row := HBoxContainer.new()
	box.add_child(row)
	var copy_btn := Button.new()
	copy_btn.name = "SaveCopyButton"
	ShellTheme.paint(copy_btn, "primary", "Copy export")
	copy_btn.pressed.connect(_on_copy)
	row.add_child(copy_btn)
	var import_btn := Button.new()
	import_btn.name = "SaveImportButton"
	ShellTheme.paint(import_btn, "secondary", "Import paste")
	import_btn.pressed.connect(_on_import)
	row.add_child(import_btn)
	var dismiss := Button.new()
	dismiss.name = "SaveTransferClose"
	ShellTheme.paint(dismiss, "secondary", "Close")
	dismiss.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	box.add_child(dismiss)
	_status = Label.new()
	_status.name = "SaveTransferStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)


func _refresh_export() -> void:
	if _export_field == null or state == null:
		return
	_export_field.text = SaveCodec.export_string(state)


func _on_copy() -> void:
	_refresh_export()
	DisplayServer.clipboard_set(_export_field.text)
	if _status != null:
		_status.text = "Export copied to clipboard."


func _on_import() -> void:
	if catalog == null:
		return
	var result := SaveCodec.import_string(catalog, _export_field.text)
	if not bool(result.ok):
		if _status != null:
			_status.text = str(result.error)
		return
	if on_apply.is_valid():
		on_apply.call(result.state)
	if _status != null:
		_status.text = "Import applied."