extends Control
class_name CrewCard

const CrewInfo = preload("res://scripts/ui/crew_info.gd")
const TooltipWrap = preload("res://scripts/ui/tooltip_wrap.gd")
const RosterPortrait = preload("res://scripts/ui/roster_portrait.gd")

## Collection tiles (Critic C2): 132 px portraits on a 60 px gutter, so four columns fill the card.
const TILE_PX := 132
const TILE_GUTTER := 60
const ROW_GAP := 12
## Shelf note sits one step up from the 18 px band chip.
const NOTE_PX := 20
## Critic F1: the Collection card is this much taller than big_card, grown downward only,
## so row 2's names show without scrolling (stays above the bottom nav).
const EXTRA_H := 60

signal closed
signal changed

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var _card: Panel
var _column: VBoxContainer
var _list: VBoxContainer
var _collection: VBoxContainer
var _grid: GridContainer
var _title: Label
var _info_panel: InfoPanel
var _scroll_host: Control
var _scroll: ScrollContainer
var _top_fade: TextureRect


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
	layout_collection()
	call_deferred("_scroll_to_collection_focus")
	PanelMotion.reveal(_card, settings)


func _scroll_to_collection_focus() -> void:
	if _scroll == null or state == null:
		return
	var focus_id := ""
	if not state.pending_finds.is_empty():
		focus_id = str(state.pending_finds[0])
	elif state.collection_focus != "":
		focus_id = state.collection_focus
	if focus_id == "":
		return
	call_deferred("_apply_collection_scroll", focus_id)


func _apply_collection_scroll(focus_id: String) -> void:
	if _scroll == null or state == null:
		return
	var card := find_child("CrewCollectible_" + focus_id, true, false) as Control
	if card == null:
		return
	var y := card.position.y
	_scroll.scroll_vertical = int(maxi(0.0, y - 8.0))
	if state.collection_focus == focus_id:
		state.collection_focus = ""


func _build() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = ShellTheme.SCRIM
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_STOP
	add_child(dim)
	_card = Panel.new()
	_card.name = "CrewCardPanel"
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
	_column = column
	var title := Label.new()
	_title = title
	title.name = "CrewHeader"
	title.text = "Collection"
	title.clip_text = false
	title.custom_minimum_size.y = 40
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ShellTheme.style_panel_header(title)
	## Critic F1: "Back to farm" shares the title row, so the list gets the card's full height.
	var head_row := HBoxContainer.new()
	head_row.name = "CrewHeaderRow"
	head_row.add_theme_constant_override("separation", 12)
	column.add_child(head_row)
	head_row.add_child(title)
	var header_gap := Control.new()
	header_gap.name = "CrewHeaderGap"
	header_gap.custom_minimum_size.y = 16
	header_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header_gap)
	_scroll_host = Control.new()
	_scroll_host.name = "CrewList"
	_scroll_host.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll_host.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll_host.resized.connect(_place_top_fade)
	column.add_child(_scroll_host)
	_scroll = ScrollContainer.new()
	_scroll.name = "CrewScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_host.add_child(_scroll)
	_top_fade = TextureRect.new()
	_top_fade.name = "CrewTopFade"
	_top_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_fade.texture = _top_fade_tex()
	_top_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_top_fade.stretch_mode = TextureRect.STRETCH_SCALE
	_top_fade.z_index = 2
	_scroll_host.add_child(_top_fade)
	_place_top_fade()
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 0)
	_scroll.add_child(_list)
	_collection = VBoxContainer.new()
	_collection.name = "CrewCollection"
	_collection.size_flags_horizontal = SIZE_EXPAND_FILL
	_collection.add_theme_constant_override("separation", 4)
	_list.add_child(_collection)
	var back := Button.new()
	back.name = "CrewClose"
	ShellTheme.paint(back, "secondary", "Back to farm")
	back.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head_row.add_child(back)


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
	_card.offset_bottom = box.y * 0.5 + float(EXTRA_H)
	_card.custom_minimum_size = box + Vector2(0.0, float(EXTRA_H))
	_place_top_fade()
	layout_collection()


func _top_fade_tex() -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color("1a120b"), Color("1a120b", 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 4
	tex.height = 16
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	return tex


func _place_top_fade() -> void:
	if _scroll_host == null or _scroll == null or _top_fade == null:
		return
	var width := _scroll_host.size.x
	var height := _scroll_host.size.y
	_scroll.position = Vector2(0.0, 14.0)
	_scroll.size = Vector2(width, maxf(0.0, height - 14.0))
	_top_fade.position = Vector2(0.0, 14.0)
	_top_fade.size = Vector2(width, 16.0)


func layout_collection() -> void:
	if _grid == null:
		return
	var font_px := get_theme_default_font_size()
	if font_px < 1:
		font_px = 28
	var inner := ShellLayout.big_card(font_px).x - 56.0
	var card_w := float(TILE_PX)
	var gap := float(TILE_GUTTER)
	var cols := maxi(1, int((inner + gap) / (card_w + gap)))
	_grid.columns = cols
	## Critic F2: header and grid share one left edge, centred as a block in the card.
	var grid_w := float(cols) * card_w + float(cols - 1) * gap
	var pad := floorf(maxf(0.0, inner - grid_w) * 0.5)
	if _column != null:
		_column.offset_left = 28.0 + pad
	_grid.add_theme_constant_override("h_separation", int(gap))
	_grid.add_theme_constant_override("v_separation", ROW_GAP)
	for child in _grid.get_children():
		var card := child as Control
		if card == null:
			continue
		card.custom_minimum_size.x = card_w


func _fill_collection() -> void:
	if _collection == null or catalog == null or state == null:
		return
	var rarity_note := Label.new()
	rarity_note.name = "CrewCollectionShelfNote"
	rarity_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rarity_note.clip_text = false
	rarity_note.text = CrewInfo.collection_rarity_blurb()
	ShellTheme.style_body(rarity_note, NOTE_PX, false, Color("b3a18c"))
	_collection.add_child(rarity_note)
	var rarity_gap := Control.new()
	rarity_gap.name = "CrewCollectionShelfGap"
	rarity_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rarity_gap.custom_minimum_size.y = 12.0
	_collection.add_child(rarity_gap)
	var rows: Array = CrewInfo.collection_rows(catalog, state)
	if rows.is_empty():
		var empty := Label.new()
		empty.theme_type_variation = "LockLine"
		empty.text = "Spuds appear here as you breed or find them."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_collection.add_child(empty)
		return
	_grid = GridContainer.new()
	_grid.name = "CrewCollectionGrid"
	_grid.size_flags_horizontal = SIZE_EXPAND_FILL
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_collection.add_child(_grid)
	var colorblind := settings != null and settings.colorblind
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = row
		var crop_id := str(entry.get("id", ""))
		var unlocked := bool(entry.get("unlocked", false))
		var card := VBoxContainer.new()
		card.name = "CrewCollectible_" + crop_id
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.clip_contents = false
		card.add_theme_constant_override("separation", 8)
		var tex: Texture2D = null
		if unlocked:
			tex = RosterPortrait.texture(catalog, crop_id)
		elif ResourceLoader.exists(RosterPortrait.SILHOUETTE_PATH):
			tex = load(RosterPortrait.SILHOUETTE_PATH) as Texture2D
		var portrait_frame := RosterPortrait.mount_frame(card, tex, crop_id, TILE_PX, unlocked and RoleRoster.uses_bust(crop_id), unlocked)
		TierFrame.dress_shelf_frame(portrait_frame, crop_id, colorblind)
		var rarity_row := HBoxContainer.new()
		rarity_row.add_theme_constant_override("separation", 8)
		rarity_row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(rarity_row)
		var chip := ColorRect.new()
		chip.name = "TierBandChip_" + crop_id
		chip.custom_minimum_size = Vector2(18, 18)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.visible = false
		chip.color = CropLadder.band_color(str(entry.get("tier_band", "grey")), colorblind)
		rarity_row.add_child(chip)
		TierFrame.add_pip_row(card, crop_id)
		var word := Label.new()
		word.name = "TierBandWord_" + crop_id
		word.text = str(entry.get("band_word", ""))
		word.clip_text = false
		ShellTheme.style_body(word, ShellTheme.BODY_SM, false, Color("f0e2c8"))
		rarity_row.add_child(word)
		var title := Label.new()
		title.name = "CollectibleName_" + crop_id
		title.text = str(entry.get("shown", "???"))
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.clip_text = false
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ShellTheme.style_body(title, ShellTheme.BODY_LG, true, Color("f0e2c8"))
		var name_font := title.get_theme_font("font")
		var line_h := float(ShellTheme.BODY_LG)
		if name_font != null:
			line_h = name_font.get_height(ShellTheme.BODY_LG)
		title.custom_minimum_size.y = line_h * 2.0
		if settings != null and settings.tooltips and unlocked:
			title.tooltip_text = str(entry.get("help", ""))
			TooltipWrap.bind(title)
		else:
			title.tooltip_text = ""
		card.add_child(title)
		var value_label := Label.new()
		value_label.name = "ShelfValue_" + crop_id
		value_label.text = str(entry.get("value_line", ""))
		value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ShellTheme.style_body(value_label, ShellTheme.BODY_SM, false, Color("b3a18c"))
		card.add_child(value_label)
		var goal_label := Label.new()
		goal_label.name = "ShelfGoal_" + crop_id
		goal_label.text = str(entry.get("goal_line", ""))
		goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		goal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ShellTheme.style_body(goal_label, ShellTheme.BODY_SM, false, Color("f0e2c8"))
		card.add_child(goal_label)
		var perk := str(entry.get("perk", ""))
		if perk != "":
			var perk_label := Label.new()
			perk_label.name = "ShelfPerk_" + crop_id
			perk_label.text = perk
			perk_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			perk_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			perk_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ShellTheme.style_body(perk_label, ShellTheme.BODY_SM, false, Color("b3a18c"))
			card.add_child(perk_label)
		_grid.add_child(card)
	layout_collection()
