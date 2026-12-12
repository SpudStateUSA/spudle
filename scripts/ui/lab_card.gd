extends Control
class_name LabCard

const RosterPortrait = preload("res://scripts/ui/roster_portrait.gd")

signal closed
signal changed

const LIST_FADE := 24.0
const INFO_BADGE_TOOLTIP := "Details"
const PORTRAIT_PX := 96
const FOUND_MUTED := Color("8a7f6c")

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
	layout_lists()
	if _scroll != null:
		_scroll.scroll_vertical = 0
	PanelMotion.reveal(_card, settings)


func _process(_delta: float) -> void:
	if not visible or catalog == null or state == null:
		return
	for recipe_id in catalog.mutation_order:
		var id := str(recipe_id)
		if Lab.already_found(state, id):
			continue
		var reason := Lab.display_block(catalog, state, id)
		var button := find_child("Research_" + id, true, false) as Button
		if button != null:
			button.disabled = reason != ""
			ShellTheme.paint(
				button,
				"secondary" if reason != "" else "primary",
				_research_button_label(id),
				reason != ""
			)
		var lock := find_child("Block_" + id, true, false) as Label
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
	title.text = "Lab"
	ShellTheme.style_panel_header(title)
	column.add_child(title)
	var purpose := Label.new()
	purpose.name = "LabPurpose"
	purpose.text = "Research only unlocks spuds you have not found yet."
	purpose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ShellTheme.style_body(purpose, ShellTheme.BODY_SM, false, Color("b3a18c"))
	column.add_child(purpose)
	var header_gap := Control.new()
	header_gap.custom_minimum_size.y = 8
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
	_scroll.size_flags_vertical = SIZE_SHRINK_BEGIN
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_list_host.add_child(_scroll)
	_fade = TextureRect.new()
	_fade.name = "LabFade"
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var stale: Array[Node] = []
	for child in _list.get_children():
		stale.append(child)
	for child in stale:
		_list.remove_child(child)
		child.queue_free()
	if catalog.mutation_order.is_empty():
		var empty := Label.new()
		empty.theme_type_variation = "LockLine"
		empty.text = "No research lines yet."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.clip_text = false
		_list.add_child(empty)
		return
	var sorted := Lab.sorted_recipe_ids(catalog, state)
	var open_left := false
	for recipe_id in sorted:
		if not Lab.already_found(state, recipe_id):
			open_left = true
			break
	if not open_left:
		var calm := Label.new()
		calm.name = "LabAllFound"
		calm.text = "All spuds found."
		calm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ShellTheme.style_body(calm, ShellTheme.BODY_SM, false, Color("b3a18c"))
		_list.add_child(calm)
	for recipe_id in sorted:
		var recipe: Dictionary = catalog.mutations[recipe_id]
		var row_id := str(recipe_id)
		var found := Lab.already_found(state, row_id)
		var block := HBoxContainer.new()
		block.name = "LabRow_" + row_id
		block.custom_minimum_size.y = float(PORTRAIT_PX)
		block.add_theme_constant_override("separation", 12)
		RosterPortrait.mount_frame(
			block,
			RosterPortrait.texture(catalog, row_id),
			row_id,
			PORTRAIT_PX,
			RoleRoster.uses_bust(row_id)
		)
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
		badge.tooltip_text = INFO_BADGE_TOOLTIP
		title_row.add_child(badge)
		if found:
			var tag := Label.new()
			tag.name = "FoundTag_" + row_id
			tag.text = "Found"
			tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			ShellTheme.style_body(tag, ShellTheme.BODY_SM, false, FOUND_MUTED)
			title_row.add_child(tag)
		else:
			var reason := Lab.display_block(catalog, state, row_id)
			var button := Button.new()
			button.name = "Research_" + row_id
			button.size_flags_horizontal = Control.SIZE_SHRINK_END
			button.disabled = reason != ""
			button.pressed.connect(_research.bind(row_id))
			ShellTheme.paint(
				button,
				"secondary" if reason != "" else "primary",
				_research_button_label(row_id),
				reason != ""
			)
			title_row.add_child(button)
		var blurb := Label.new()
		blurb.text = str(recipe.blurb)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.clip_text = false
		ShellTheme.style_body(blurb, ShellTheme.BODY_SM, false, Color("b3a18c"))
		text.add_child(blurb)
		var cost := Label.new()
		if found:
			cost.text = "Found in your collection."
		else:
			cost.text = "%s · %s" % [str(recipe.rarity).capitalize(), str(recipe.trait).capitalize()]
		cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cost.clip_text = false
		ShellTheme.style_body(cost, ShellTheme.BODY_SM, false, Color("f0e2c8"))
		text.add_child(cost)
		if not found:
			var reason := Lab.display_block(catalog, state, row_id)
			var lock := Label.new()
			lock.name = "Block_" + row_id
			lock.text = reason
			lock.visible = reason != ""
			lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lock.clip_text = false
			ShellTheme.style_body(lock, ShellTheme.BODY_SM, false, ShellTheme.LOCK)
			text.add_child(lock)
		_list.add_child(block)
	layout_lists()


func layout_lists() -> void:
	if _list == null or _scroll == null:
		return
	var heights := PackedFloat32Array()
	for child in _list.get_children():
		var row := child as Control
		if row == null or row.is_queued_for_deletion():
			continue
		var h := maxf(row.custom_minimum_size.y, row.get_combined_minimum_size().y)
		if h < 1.0:
			continue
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
	var view_h := span
	if host_h > 80.0:
		view_h = maxf(float(PORTRAIT_PX), host_h - LIST_FADE)
	_scroll.custom_minimum_size.y = view_h
	_scroll.size.y = view_h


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


func _research_button_label(row_id: String) -> String:
	var recipe: Dictionary = catalog.mutations.get(row_id, {})
	if recipe.is_empty():
		return "Research"
	var fert := int(recipe.get("fertilizer", 0))
	var coins := int(recipe.get("coins", 0))
	return "Research · %d fertilizer · %d coins" % [fert, coins]


func _research(recipe_id: String) -> void:
	var result := Lab.research(catalog, state, recipe_id)
	_note.text = str(result.reason)
	_note.visible = _note.text != ""
	_fill()
	if bool(result.ok):
		changed.emit()


static func first_row_recipe_id(list: VBoxContainer) -> String:
	if list == null:
		return ""
	for child in list.get_children():
		if child.name.begins_with("LabRow_"):
			return child.name.substr("LabRow_".length())
	return ""
