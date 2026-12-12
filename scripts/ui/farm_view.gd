extends Control
class_name FarmView

signal collect_plot(index: int)
signal buy_upgrade(id: String, quantity: int, max_buy: bool)
signal upgrade_farm_requested
signal crew_requested
signal rebirth_requested
signal lab_requested
signal settings_requested
signal save_transfer_requested

const PLOT_SCENE := preload("res://scenes/plot.tscn")
const FERTILIZER_TEX := preload("res://assets/ui/icons/glyph_fertilizer.png")
const COIN_TEX := preload("res://assets/ui/icons/glyph_coin.png")
const SEED_TEX := preload("res://assets/ui/icons/glyph_seed.png")
const GEAR_TEX := preload("res://assets/ui/icons/icon_gear.png")
const PILL_TEX := preload("res://assets/ui/controls/resource_pill.png")
const FLASK_TEX := preload("res://assets/ui/icons/icon_flask.png")
const SHIELD_TEX := preload("res://assets/ui/icons/icon_shield.png")
const FARM_BG_PATH := "res://assets/farm/farm_background.png"
const SuperFertilizerIconStack := preload("res://scripts/ui/super_fertilizer_icon_stack.gd")
const SHOP_FADE := 24.0
const SHOP_ROW := 88.0
const SHOP_ROW_GAP := 8.0
const SHOP_PANEL_W := 480.0
const SHOP_PAD := 16.0
const SHOP_ROW_TAIL := 16.0
const SHOP_SCROLLBAR := 16.0
const SHOP_PRICE_W := 116.0
const SHOP_PRICE_W_EXTRA := 6.0
const SHOP_PRICE_H := 40.0
static var _coin_glyph: Texture2D
const SHOP_BADGE := 48.0
const SUPER_FERTILIZER_GLOW_HALO := 9.0
const SHOP_GAP := 8.0
const SHOP_SUPER_ROW_TAIL := 5.0
const NAV_HINT_BACKING := Color(21.0 / 255.0, 8.0 / 255.0, 1.0 / 255.0, 0.85)
const NAV_HINT_PAD_H := 6.0
const NAV_HINT_PAD_V := 3.0
const NAV_HINT_RADIUS := 4.0
const NAV_HINT_MS := 3600
const TAB_W := 160.0
const NAV_GAP := 16.0
const NAV_BOTTOM := 48.0
const NAV_TIP_GAP := 8.0
const NAV_BAR_H := 48.0
const FARM_FRAME_MARGIN := 28
const FARM_SOIL_PAD_DESIGN := 21.0
var _nav_hint_until_ms := 0


static func shop_inner_width() -> float:
	# 480 panel − ShopPanel padding − shop column padding − vertical scrollbar
	return SHOP_PANEL_W - (SHOP_PAD * 4.0) - SHOP_SCROLLBAR


static func shop_price_width(font_px: int = ShellLayout.BASE_FONT) -> float:
	return SHOP_PRICE_W + SHOP_PRICE_W_EXTRA * float(font_px) / float(ShellLayout.BASE_FONT)


static func shop_text_width(font_px: int = ShellLayout.BASE_FONT) -> float:
	return shop_inner_width() - SHOP_BADGE - SHOP_GAP - shop_price_width(font_px) - SHOP_ROW_TAIL


static func farm_plate_texture() -> Texture2D:
	if not ResourceLoader.exists(FARM_BG_PATH):
		return null
	var tex := load(FARM_BG_PATH) as Texture2D
	return tex
const UPGRADE_ICONS := {
	"extra_plot": "res://assets/ui/icons/icon_seed.png",
	"faster_rot": "res://assets/ui/icons/icon_sprout.png",
	"fatter_yield": "res://assets/ui/icons/icon_sprout.png",
	"longer_nap": "res://assets/ui/icons/icon_shield.png",
	"super_fertilizer": "res://assets/ui/icons/icon_fertilizer.png",
	"pocket_lint": "res://assets/ui/icons/icon_coin.png",
}

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var plot_nodes: Array = []
var money_label: Label
var fertilizer_count: Label
var coin_count: Label
var eye_count: Label
var resource_pill: PanelContainer
var info_panel: InfoPanel
var _pinned_upgrade := ""
var _rebuilding_shop := false
var _nav_hint_plate: Panel
var _nav_tip: Label
var status_label: Label
var shop_box: VBoxContainer
var _shop_host: Control
var _shop_scroll: ScrollContainer
var _shop_fade: TextureRect
var field: Control
var _field_slot: Control
var _ui_host: Control
var _ui_frame: MarginContainer
var _plate_frame: MarginContainer
var _plate_clip: Control
var _farm_bg: TextureRect
var _soil_bed: SoilBed
var _logo_mark: LogoMark
var _top_brand_spacer: Control
var shake_inner: Control
var _bar: HBoxContainer
var _nav_plate: Panel
var _nav_selected := ""
var fertilizer_icon: TextureRect
var coin_icon: TextureRect
var _numbers: Array[Control] = []
var _flights := 0

var _shop_sig := ""
var _nav_sig := ""
var _plot_sig := -1
var _hold_id := ""
var _hold: Timer
var _iso_layout_scale := 1.0
var _ui_built := false
var _shop_batch_option: OptionButton
const SHOP_BATCH_WANTS := [1, 5, 20, 100]


## Background: when present, `res://assets/farm/farm_background.png` is drawn in `FarmBackground`
## under the frame margin with `STRETCH_KEEP_ASPECT_COVERED` across the full window (clipped to the
## frame content rect). The 2560×1440 file is native painted; see `assets/farm/README.md`.
func setup(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	# Capture resets call setup once per resolution. A second _build stacked IsoField,
	# BottomBar, and a full-rect ColorRect over the plate (dark ground + ghost plots).
	_nav_sig = ""
	if not _ui_built:
		_build()
		_ui_built = true
	else:
		_plot_sig = -1
	_apply_shop_batch_from_settings()
	refresh()


func set_status(text: String) -> void:
	if status_label != null:
		status_label.text = text


func clear_status_if_substring(sub: String) -> void:
	if status_label == null or sub == "":
		return
	if status_label.text.findn(sub) >= 0:
		status_label.text = ""


func pose_for_shot() -> void:
	var n := state.plots.size()
	for i in n:
		var plot: Dictionary = state.plots[i]
		var grow := Farm.grow_duration(catalog, state, str(plot.crop_id))
		var marks: Array[float] = [0.2, 0.45, 0.75, 1.0]
		plot.elapsed = grow * marks[i % marks.size()]
	state.fertilizer = 2480.0
	state.coins = 1360.0
	refresh()


func play_harvest(index: int, motion: bool) -> void:
	if index < 0 or index >= plot_nodes.size():
		return
	var node := plot_nodes[index] as PlotView
	if node != null:
		node.play_harvest(motion)


func shake(motion: bool) -> void:
	if shake_inner == null or not motion:
		return
	var tween := create_tween()
	tween.tween_property(shake_inner, "position", Vector2(2, -1), 0.04)
	tween.tween_property(shake_inner, "position", Vector2(-2, 1), 0.04)
	tween.tween_property(shake_inner, "position", Vector2.ZERO, 0.05)


func show_scoop(plots: Array, scoop_settings: GameSettings) -> void:
	var motion := GameSettings.allows_motion(scoop_settings)
	var mode := "short"
	if scoop_settings != null:
		mode = scoop_settings.number_format
	_flights = 0
	for plot in plots:
		if typeof(plot) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = plot
		var index := int(row.get("index", -1))
		play_harvest(index, motion)
		_spawn_number(index, Gain.parsed(row), mode, motion)
		if not motion:
			continue
		if float(row.get("fertilizer", 0.0)) > 0.0:
			_fly(index, FERTILIZER_TEX, fertilizer_icon)
		if float(row.get("coins", 0.0)) > 0.0:
			_fly(index, COIN_TEX, coin_icon)
	shake(GameSettings.allows_shake(scoop_settings))
	if motion and _flights == 0:
		punch_wallet()


func pulse_shop_upgrade(id: String, level_after: int) -> void:
	var row := find_child("Upgrade_%s" % id, true, false) as CanvasItem
	if row == null:
		return
	var level := row.find_child("ShopLevel", true, false) as Label
	if level != null:
		level.text = "Lv %d" % level_after
		level.pivot_offset = level.size * 0.5
		if level.pivot_offset == Vector2.ZERO:
			level.pivot_offset = Vector2(22, 11)
		if settings == null or not settings.reduced_flashing:
			var tween := create_tween()
			tween.tween_property(level, "scale", Vector2(1.2, 1.2), 0.12)
			tween.tween_property(level, "scale", Vector2.ONE, 0.12)
	if settings != null and settings.reduced_flashing:
		return
	if row is CanvasItem:
		var flash := create_tween()
		flash.tween_property(row, "modulate", Color(1.4, 1.35, 1.1), 0.12)
		flash.tween_property(row, "modulate", Color.WHITE, 0.25)


func punch_wallet() -> void:
	var target: Control = resource_pill if resource_pill != null else money_label
	if target == null or not GameSettings.allows_motion(settings):
		return
	if target.has_meta("punch"):
		var old: Variant = target.get_meta("punch")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	target.pivot_offset = target.size * 0.5
	target.scale = Vector2.ONE
	var tween := create_tween()
	target.set_meta("punch", tween)
	tween.tween_property(target, "scale", Vector2(1.08, 1.08), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func refresh() -> void:
	if catalog == null or state == null or settings == null:
		return
	var fertilizer := BigNumber.format(state.fertilizer, settings.number_format)
	var coins := BigNumber.format(state.coins, settings.number_format)
	fertilizer_count.text = fertilizer
	coin_count.text = coins
	eye_count.text = str(state.eyes)
	if resource_pill != null and resource_pill.get_child_count() > 0:
		var counts := resource_pill.get_child(0) as HBoxContainer
		if counts != null:
			TierFrame.ensure_hud_ring(counts, Farm.field_crop_id(catalog, state), settings.colorblind)
	money_label.text = "Fertilizer %s    Coins %s    Eyes %d" % [fertilizer, coins, state.eyes]
	var count := Farm.plot_count(catalog, state)
	if count != _plot_sig:
		_rebuild_plots()
	_sync_frame_margin()
	_rebuild_shop()
	_style_nav()
	_layout_logo()
	_layout_iso()
	if _logo_mark != null:
		_logo_mark.set_motion_allowed(GameSettings.allows_motion(settings))
	if _pinned_upgrade != "":
		_present_upgrade_info(_pinned_upgrade)


func _build() -> void:
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = ShellTheme.SCENE_BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)

	_plate_frame = MarginContainer.new()
	_plate_frame.name = "Frame"
	_plate_frame.set_anchors_preset(PRESET_FULL_RECT)
	_plate_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate_frame)

	_plate_clip = Control.new()
	_plate_clip.name = "PlateClip"
	_plate_clip.clip_contents = true
	_plate_clip.set_anchors_preset(PRESET_FULL_RECT)
	_plate_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate_frame.add_child(_plate_clip)
	_farm_bg = TextureRect.new()
	_farm_bg.name = "FarmBackground"
	var plate := farm_plate_texture()
	_farm_bg.texture = plate
	_farm_bg.visible = plate != null
	_farm_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_farm_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_farm_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_farm_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_farm_bg.z_index = 0
	_plate_clip.add_child(_farm_bg)

	field = Control.new()
	field.name = "IsoField"
	field.clip_contents = true
	field.z_index = 1
	field.resized.connect(_layout_iso)
	field.resized.connect(_layout_nav)
	add_child(field)
	_soil_bed = SoilBed.new()
	_soil_bed.name = "SoilBed"
	_soil_bed.z_index = SoilBed.STACK_Z
	_soil_bed.set_anchors_preset(PRESET_FULL_RECT)
	field.add_child(_soil_bed)

	_ui_host = DisplayScale.ui_scale_host("UiScaleHost")
	add_child(_ui_host)
	resized.connect(func() -> void: set_ui_scale(_ui_host.scale.x))
	info_panel = InfoPanel.new()
	info_panel.name = "UpgradeInfo"
	_ui_host.add_child(info_panel)
	_ui_frame = MarginContainer.new()
	_ui_frame.name = "UiFrame"
	_ui_frame.set_anchors_preset(PRESET_FULL_RECT)
	_ui_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_host.add_child(_ui_frame)

	var column := VBoxContainer.new()
	column.name = "FarmColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	column.z_index = 1
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_frame.add_child(column)

	var top := HBoxContainer.new()
	top.name = "TopBar"
	column.add_child(top)
	_top_brand_spacer = Control.new()
	_top_brand_spacer.name = "TopBarBrandSpacer"
	_top_brand_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_top_brand_spacer)
	var brand_spacer := Control.new()
	brand_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(brand_spacer)
	resource_pill = PanelContainer.new()
	resource_pill.name = "ResourcePill"
	resource_pill.custom_minimum_size = Vector2(300, 56)
	resource_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	resource_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	var pill_box := StyleBoxTexture.new()
	pill_box.texture = PILL_TEX
	pill_box.texture_margin_left = 36
	pill_box.texture_margin_right = 36
	pill_box.texture_margin_top = 24
	pill_box.texture_margin_bottom = 24
	pill_box.content_margin_left = 16
	pill_box.content_margin_right = 16
	pill_box.content_margin_top = 6
	pill_box.content_margin_bottom = 6
	resource_pill.add_theme_stylebox_override("panel", pill_box)
	var counts := HBoxContainer.new()
	counts.alignment = BoxContainer.ALIGNMENT_CENTER
	counts.add_theme_constant_override("separation", 8)
	resource_pill.add_child(counts)
	fertilizer_icon = _hud_icon("FertilizerIcon", FERTILIZER_TEX)
	counts.add_child(fertilizer_icon)
	fertilizer_count = _hud_count("FertilizerCount", Color("f8efda"))
	counts.add_child(fertilizer_count)
	coin_icon = _hud_icon("CoinIcon", COIN_TEX)
	counts.add_child(coin_icon)
	coin_count = _hud_count("CoinCount", Color("ffe14d"))
	counts.add_child(coin_count)
	var eye_icon := _hud_icon("EyeIcon", SEED_TEX)
	counts.add_child(eye_icon)
	eye_count = _hud_count("EyeCount", Color("f8efda"))
	counts.add_child(eye_count)
	_tip(fertilizer_icon, "Fertilizer. Some upgrades and the lab take this.")
	_tip(fertilizer_count, "Fertilizer. Some upgrades and the lab take this.")
	_tip(coin_icon, "Coins. Plots and some upgrades take these.")
	_tip(coin_count, "Coins. Plots and some upgrades take these.")
	_tip(eye_icon, "Eyes. Rebirth banks these, and they stay.")
	_tip(eye_count, "Eyes. Rebirth banks these, and they stay.")
	top.add_child(resource_pill)
	var gear_gap := Control.new()
	gear_gap.custom_minimum_size = Vector2(72, 0)
	top.add_child(gear_gap)
	money_label = Label.new()
	money_label.name = "Wallet"
	money_label.visible = false
	_ui_host.add_child(money_label)
	status_label = Label.new()
	status_label.name = "Status"
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.text = FarmHint.line(state)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ShellTheme.style_body(status_label, ShellTheme.BODY_SM, false, Color("b3a18c"))
	column.add_child(status_label)

	var shake_host := Control.new()
	shake_host.name = "ShakeHost"
	shake_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shake_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(shake_host)
	shake_inner = HBoxContainer.new()
	shake_inner.name = "ShakeInner"
	shake_inner.set_anchors_preset(PRESET_FULL_RECT)
	shake_inner.add_theme_constant_override("separation", 8)
	shake_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shake_inner.item_rect_changed.connect(_sync_field_rect)
	shake_host.add_child(shake_inner)

	# IsoField lives outside the UI host so plots keep 1x; it mirrors this slot's screen rect.
	_field_slot = Control.new()
	_field_slot.name = "FieldSlot"
	_field_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_field_slot.item_rect_changed.connect(_sync_field_rect)
	shake_inner.add_child(_field_slot)

	var shop_panel := Panel.new()
	shop_panel.name = "ShopPanel"
	shop_panel.theme_type_variation = &"ShopPanel"
	shop_panel.custom_minimum_size = Vector2(SHOP_PANEL_W, 0)
	shop_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shake_inner.add_child(shop_panel)
	var shop_col := VBoxContainer.new()
	shop_col.set_anchors_preset(PRESET_FULL_RECT)
	shop_col.offset_left = 16
	shop_col.offset_top = 16
	shop_col.offset_right = -SHOP_PAD
	shop_col.offset_bottom = -16
	shop_col.add_theme_constant_override("separation", 16)
	shop_panel.add_child(shop_col)
	var shop_title := Label.new()
	shop_title.name = "ShopTitle"
	shop_title.text = "Questionable improvements"
	ShellTheme.style_panel_header(shop_title)
	shop_col.add_child(shop_title)
	var batch_row := HBoxContainer.new()
	batch_row.name = "ShopBatchRow"
	batch_row.add_theme_constant_override("separation", 8)
	shop_col.add_child(batch_row)
	var batch_label := Label.new()
	batch_label.text = "Buy amount"
	ShellTheme.style_body(batch_label, ShellTheme.BODY_SM, false, Color("b3a18c"))
	batch_row.add_child(batch_label)
	_shop_batch_option = OptionButton.new()
	_shop_batch_option.name = "ShopBatchOption"
	for text in ["1×", "5×", "20×", "100×", "Max"]:
		_shop_batch_option.add_item(text)
	_shop_batch_option.selected = 0
	_shop_batch_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_batch_option.item_selected.connect(_on_shop_batch_changed)
	batch_row.add_child(_shop_batch_option)
	var shop_rule := ColorRect.new()
	shop_rule.custom_minimum_size = Vector2(0, 2)
	shop_rule.color = Color("53381a")
	shop_col.add_child(shop_rule)
	_shop_host = Control.new()
	_shop_host.name = "ShopListHost"
	_shop_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shop_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_host.resized.connect(_place_shop_fade)
	_shop_host.resized.connect(func() -> void: _rebuild_shop())
	shop_col.add_child(_shop_host)
	_shop_scroll = ScrollContainer.new()
	_shop_scroll.name = "ShopScroll"
	_shop_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shop_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_shop_host.add_child(_shop_scroll)
	_shop_fade = TextureRect.new()
	_shop_fade.name = "ShopFade"
	_shop_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shop_fade.texture = _shop_fade_tex()
	_shop_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shop_fade.stretch_mode = TextureRect.STRETCH_SCALE
	_shop_host.add_child(_shop_fade)
	shop_box = VBoxContainer.new()
	shop_box.name = "ShopList"
	shop_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_box.add_theme_constant_override("separation", SHOP_ROW_GAP)
	shop_box.custom_minimum_size.x = shop_inner_width()
	_shop_scroll.add_child(shop_box)
	_place_shop_fade()

	_nav_plate = Panel.new()
	_nav_plate.name = "NavPlate"
	_nav_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_plate.z_index = 5
	var plate_box := StyleBoxFlat.new()
	plate_box.bg_color = ShellTheme.OUTLINE
	plate_box.set_corner_radius_all(12)
	_nav_plate.add_theme_stylebox_override("panel", plate_box)
	_ui_host.add_child(_nav_plate)
	_bar = HBoxContainer.new()
	_bar.name = "BottomBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.z_index = 6
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bar.add_theme_constant_override("separation", 12)
	_ui_host.add_child(_bar)
	var collection := Button.new()
	collection.name = "CollectionButton"
	collection.text = "Collection"
	collection.pressed.connect(func() -> void: _on_nav_pressed("collection", crew_requested))
	_bar.add_child(collection)
	var lab := Button.new()
	lab.name = "LabButton"
	lab.text = "Lab"
	lab.pressed.connect(func() -> void: _on_nav_pressed("lab", lab_requested))
	_bar.add_child(lab)
	var rebirth := Button.new()
	rebirth.name = "RebirthButton"
	rebirth.text = "Rebirth"
	rebirth.pressed.connect(func() -> void: _on_nav_pressed("rebirth", rebirth_requested))
	_bar.add_child(rebirth)
	var save_data := Button.new()
	save_data.name = "SaveDataButton"
	save_data.text = "Save data"
	save_data.custom_minimum_size = Vector2(TAB_W, 48)
	save_data.pressed.connect(func() -> void: save_transfer_requested.emit())
	_bar.add_child(save_data)
	_nav_hint_plate = Panel.new()
	_nav_hint_plate.name = "NavHintPlate"
	_nav_hint_plate.visible = false
	_nav_hint_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_hint_plate.z_index = 11
	var hint_back := StyleBoxFlat.new()
	hint_back.bg_color = NAV_HINT_BACKING
	hint_back.set_corner_radius_all(int(NAV_HINT_RADIUS))
	hint_back.set_content_margin(SIDE_LEFT, int(NAV_HINT_PAD_H))
	hint_back.set_content_margin(SIDE_RIGHT, int(NAV_HINT_PAD_H))
	hint_back.set_content_margin(SIDE_TOP, int(NAV_HINT_PAD_V))
	hint_back.set_content_margin(SIDE_BOTTOM, int(NAV_HINT_PAD_V))
	_nav_hint_plate.add_theme_stylebox_override("panel", hint_back)
	_ui_host.add_child(_nav_hint_plate)
	_nav_tip = Label.new()
	_nav_tip.name = "NavTip"
	_nav_tip.visible = true
	_nav_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nav_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nav_tip.set_anchors_preset(Control.PRESET_FULL_RECT)
	ShellTheme.style_body(_nav_tip, ShellTheme.BODY_SM, false, Color("ffe14d"))
	_nav_hint_plate.add_child(_nav_tip)
	_style_nav()
	var settings_button := Button.new()
	settings_button.name = "SettingsButton"
	settings_button.text = ""
	settings_button.flat = true
	settings_button.icon = GEAR_TEX
	settings_button.expand_icon = true
	settings_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ShellTheme.paint(settings_button, "gear")
	settings_button.icon = GEAR_TEX
	settings_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings_button.offset_left = -72
	settings_button.offset_top = 24
	settings_button.offset_right = -24
	settings_button.offset_bottom = 72
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		settings_button.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	_ui_host.add_child(settings_button)
	_hold = Timer.new()
	_hold.one_shot = true
	_hold.timeout.connect(_on_hold_done)
	add_child(_hold)
	_logo_mark = LogoMark.new()
	_logo_mark.name = "LogoMark"
	_logo_mark.z_index = 8
	_logo_mark.mouse_filter = Control.MOUSE_FILTER_PASS
	_ui_host.add_child(_logo_mark)
	set_ui_scale(settings.ui_scale)


## Scales HUD, shop, nav, and popups by [param scale]; the farm plate and plots stay 1x.
func set_ui_scale(scale: float) -> void:
	if _ui_host == null:
		return
	DisplayScale.configure_ui_scale_host(_ui_host, scale, size)
	_sync_frame_margin()
	_sync_field_rect()
	_layout_logo()
	_layout_nav()


func _sync_field_rect() -> void:
	if field == null or _field_slot == null:
		return
	var rect := get_global_transform().affine_inverse() * _field_slot.get_global_rect()
	field.position = rect.position
	field.size = rect.size


func _layout_iso() -> void:
	if field == null or plot_nodes.is_empty() or catalog == null:
		return
	if field.size.x < 1.0 or field.size.y < 1.0:
		return
	_place_farm_plate()
	var box := ShellLayout.mound_box()
	var step := ShellLayout.pitch(box)
	var plot_size := ShellLayout.mound_size()
	var foot := ShellLayout.mound_anchor()
	var slots := ShellLayout.iso_layout_slots(plot_nodes.size(), step)
	if slots.is_empty():
		return
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for slot in slots:
		var spot: Vector2 = slot.spot
		min_p.x = minf(min_p.x, spot.x)
		min_p.y = minf(min_p.y, spot.y)
		max_p.x = maxf(max_p.x, spot.x)
		max_p.y = maxf(max_p.y, spot.y)
	var span := max_p - min_p
	var cluster_center := ShellLayout.iso_cluster_center(plot_nodes.size(), step)
	var origin_y := 120.0
	var field_rect := field.get_global_rect()
	var bar_rect := _bar.get_global_rect() if _bar != null else Rect2()
	var field_top_global := field_rect.position.y
	var bar_top_global := bar_rect.position.y if bar_rect.size.y > 0.0 else field_rect.end.y
	var nav_margin := NAV_BOTTOM + 56.0
	var safe_bottom_local := field.size.y - nav_margin
	if bar_rect.size.y > 0.0:
		safe_bottom_local = bar_top_global - field_top_global - NAV_GAP
	var safe_h := maxf(120.0, safe_bottom_local)
	var scale := 1.0
	var fitted_bottom := span.y - foot.y + plot_size.y
	if fitted_bottom > safe_h - origin_y:
		var target_h := maxf(80.0, safe_h - origin_y)
		scale = target_h / fitted_bottom if fitted_bottom > 0.0 else 1.0
		scale = clampf(scale, 0.35, 1.0)
	var settled := false
	for _iter in 36:
		var bottom := span.y * scale - foot.y * scale + plot_size.y * scale
		var oy := origin_y
		if oy + bottom > safe_h:
			oy = maxf(foot.y * scale, safe_h - bottom)
		_apply_iso_positions(scale, oy, slots, min_p, foot, plot_size, span, cluster_center)
		_sync_plot_visuals(scale)
		if _iso_clear_of_nav_and_labels():
			_iso_layout_scale = scale
			settled = true
			break
		scale *= 0.9
		scale = maxf(scale, 0.16)
	if not settled:
		_iso_layout_scale = scale
		_apply_iso_positions(
			_iso_layout_scale,
			origin_y,
			slots,
			min_p,
			foot,
			plot_size,
			span,
			cluster_center
		)
	_sync_plot_visuals(_iso_layout_scale)
	_update_soil_bed(_iso_layout_scale, min_p, foot)


func _apply_iso_positions(
	scale: float,
	origin_y: float,
	slots: Array,
	min_p: Vector2,
	foot: Vector2,
	plot_size: Vector2,
	span: Vector2,
	cluster_center: Vector2
) -> void:
	var origin := Vector2(24.0, origin_y)
	if field.size.x > span.x * scale + 80.0:
		origin.x = (field.size.x - span.x * scale) * 0.5
	var plate_tex := farm_plate_texture()
	var window_size := size
	if window_size.x < 1.0:
		window_size = ShellLayout.DESIGN
	var plate_size := Vector2(2560.0, 1440.0)
	if plate_tex != null:
		plate_size = Vector2(float(plate_tex.get_width()), float(plate_tex.get_height()))
	var anchor_window := ShellLayout.farm_plate_anchor_in_window(window_size, plate_size)
	var anchor_global := get_global_transform() * anchor_window
	var anchor_field := field.get_global_transform().affine_inverse() * anchor_global
	for i in plot_nodes.size():
		_apply_iso_slot(i, slots[i], min_p, scale, origin, foot)
	_sync_plot_visuals(scale)
	var measured := _measure_soil_center_field_local()
	origin += anchor_field - measured
	for i in plot_nodes.size():
		_apply_iso_slot(i, slots[i], min_p, scale, origin, foot)


func _apply_iso_slot(index: int, slot: Dictionary, min_p: Vector2, scale: float, origin: Vector2, foot: Vector2) -> void:
	var node := plot_nodes[index] as Control
	var scaled_foot := foot * scale
	var spot: Vector2 = slot.spot
	var row := int(slot.row)
	var col := float(slot.col)
	node.position = (spot - min_p) * scale + origin - scaled_foot
	node.z_index = row * 10 + int(col)


func _measure_soil_center_field_local() -> Vector2:
	if plot_nodes.is_empty():
		return Vector2.ZERO
	var first := true
	var bounds := Rect2()
	for node in plot_nodes:
		var plot := node as Control
		if plot == null:
			continue
		var soil := plot.find_child("SoilPatch", true, false) as Control
		if soil == null:
			continue
		var center := plot.position + soil.position + soil.size * 0.5
		var half := soil.size * 0.5
		var r := Rect2(center - half, soil.size)
		if first:
			bounds = r
			first = false
		else:
			bounds = bounds.merge(r)
	if first:
		return Vector2.ZERO
	return bounds.get_center()


func _plot_world_bounds(node: PlotView) -> Rect2:
	var r := Rect2()
	var first := true
	for node_name in ["SoilPatch"]:
		var piece := node.find_child(node_name, true, false) as Control
		if piece == null or not piece.visible:
			continue
		var gr := piece.get_global_rect()
		if gr.size.x < 0.5 or gr.size.y < 0.5:
			continue
		if first:
			r = gr
			first = false
		else:
			r = r.merge(gr)
	if first:
		return node.get_global_rect()
	return r


func _nav_button_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _bar == null:
		return out
	for child in _bar.get_children():
		if child is Control:
			var c := child as Control
			if c.visible:
				out.append(c.get_global_rect())
	return out


func _iso_clear_of_nav_and_labels() -> bool:
	var pad := 4.0
	var nav_rects := _nav_button_rects()
	for node in plot_nodes:
		var plot := node as PlotView
		if plot == null:
			continue
		var b := _plot_world_bounds(plot)
		for nr in nav_rects:
			if b.intersects(nr.grow(pad)):
				return false
	return true


## World-space angle between soil centers on the first iso row (plots 0→1).
func soil_row_angle_deg() -> float:
	if plot_nodes.size() < 2:
		return -1.0
	_layout_iso()
	var soil_a := (plot_nodes[0] as PlotView).find_child("SoilPatch", true, false) as Control
	var soil_b := (plot_nodes[1] as PlotView).find_child("SoilPatch", true, false) as Control
	if soil_a == null or soil_b == null:
		return -1.0
	var d := soil_b.get_global_rect().get_center() - soil_a.get_global_rect().get_center()
	if absf(d.x) < 0.5:
		return -1.0
	return rad_to_deg(atan2(absf(d.y), absf(d.x)))


## Returns empty string if mound/labels/bars clear the bottom nav; otherwise a failure line for tests.
func assert_max_plot_field_clearance() -> String:
	if field == null or _bar == null:
		return "missing IsoField or BottomBar"
	if plot_nodes.is_empty():
		return "no plot nodes"
	_layout_iso()
	var pad := 4.0
	var nav_rects := _nav_button_rects()
	for idx in plot_nodes.size():
		var plot := plot_nodes[idx] as PlotView
		var b := _plot_world_bounds(plot)
		for ni in nav_rects.size():
			var nr: Rect2 = nav_rects[ni]
			if b.intersects(nr.grow(pad)):
				return "PT6_2_FAIL plot%d bounds %s intersects nav[%d] %s" % [idx, str(b), ni, str(nr)]
	return ""


func _rebuild_plots() -> void:
	var doomed: Array = field.get_children()
	for child in doomed:
		if str(child.name) == "SoilBed":
			continue
		field.remove_child(child)
		child.free()
	plot_nodes.clear()
	var count := Farm.plot_count(catalog, state)
	_plot_sig = count
	for i in count:
		var node := PLOT_SCENE.instantiate() as PlotView
		node.name = "Plot%d" % i
		node.set_phase(float(i) * 0.9)
		node.pressed_plot.connect(_on_plot.bind(i))
		field.add_child(node)
		plot_nodes.append(node)
	if _soil_bed != null and is_instance_valid(_soil_bed):
		field.move_child(_soil_bed, 0)


func _frame_margin_px() -> int:
	if settings != null and settings.window_mode != "windowed":
		return 0
	return FARM_FRAME_MARGIN


func _sync_frame_margin() -> void:
	if _plate_frame == null or _ui_frame == null:
		return
	var margin := _frame_margin_px()
	var ui_margin := roundi(float(margin) / _ui_host.scale.x)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		_plate_frame.add_theme_constant_override(side, margin)
		_ui_frame.add_theme_constant_override(side, ui_margin)
	_place_farm_plate()


func _place_farm_plate() -> void:
	if _farm_bg == null or _plate_clip == null or not is_instance_valid(_farm_bg):
		return
	var inset := float(_frame_margin_px())
	_farm_bg.set_anchors_preset(PRESET_FULL_RECT)
	_farm_bg.offset_left = -inset
	_farm_bg.offset_top = -inset
	_farm_bg.offset_right = inset
	_farm_bg.offset_bottom = inset
	_farm_bg.visible = _farm_bg.texture != null


func _update_soil_bed(scale: float, min_p: Vector2, foot: Vector2) -> void:
	if _soil_bed == null:
		return
	var pad := FARM_SOIL_PAD_DESIGN * scale
	var diamonds: Array[PackedVector2Array] = []
	for node in plot_nodes:
		var plot := node as Control
		if plot == null:
			continue
		var soil := plot.find_child("SoilPatch", true, false) as Control
		var center := plot.position + (soil.position if soil != null else plot.size * 0.5)
		if soil != null:
			center = plot.position + soil.position + soil.size * 0.5
		diamonds.append(ShellLayout.plot_diamond_polygon(center, scale))
		if pad > 0.5:
			diamonds.append(ShellLayout.plot_diamond_polygon(center, scale + pad / ShellLayout.diamond_size().x))
	_soil_bed.set_plot_diamonds(diamonds)


func soil_cluster_center_global() -> Vector2:
	if field == null or plot_nodes.is_empty():
		return Vector2.ZERO
	var first := true
	var bounds := Rect2()
	for node in plot_nodes:
		var plot := node as Control
		if plot == null:
			continue
		var soil := plot.find_child("SoilPatch", true, false) as Control
		var center := plot.position
		if soil != null:
			center += soil.position + soil.size * 0.5
		else:
			center += plot.size * 0.5
		var r := Rect2(center, Vector2.ZERO)
		if first:
			bounds = r
			first = false
		else:
			bounds = bounds.merge(r)
	if first:
		return Vector2.ZERO
	return field.get_global_transform() * bounds.get_center()


func _sync_plot_visuals(scale: float) -> void:
	if catalog == null or state == null or settings == null:
		return
	var motion := not settings.reduced_flashing
	var field_crop := Farm.field_crop_id(catalog, state)
	var grow := Farm.grow_duration(catalog, state, field_crop)
	for i in plot_nodes.size():
		var plot: Dictionary = state.plots[i]
		var node := plot_nodes[i] as PlotView
		node.apply_layout(scale)
		node.show_mound(
			float(plot.elapsed),
			grow,
			Farm.is_ready(catalog, state, i),
			motion,
		)


func _on_plot(index: int) -> void:
	collect_plot.emit(index)


func _font_px() -> int:
	var px := get_theme_default_font_size()
	if px < 1:
		return 28
	return px


func _to_ui_local(point: Vector2) -> Vector2:
	return _ui_host.get_global_transform().affine_inverse() * point


func _spawn_number(index: int, gain: Gain, mode: String, motion: bool) -> void:
	if gain == null or index < 0 or index >= plot_nodes.size():
		return
	var stack := VBoxContainer.new()
	stack.name = "HarvestPopup"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.z_index = 100
	stack.add_theme_constant_override("separation", 0)
	var bust_id := Farm.field_crop_id(catalog, state)
	var bust_path := RoleRoster.bust_path(bust_id)
	if bust_path != "" and ResourceLoader.exists(bust_path):
		var bust := TextureRect.new()
		bust.name = "HarvestBust"
		bust.texture = load(bust_path) as Texture2D
		bust.custom_minimum_size = Vector2(48, 48)
		bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(bust)
	if gain.fertilizer > 0.0:
		stack.add_child(_gain_label("+%s fertilizer" % BigNumber.format(gain.fertilizer, mode), Color("c08850")))
	if gain.coins > 0.0:
		stack.add_child(_gain_label("+%s coins" % BigNumber.format(gain.coins, mode), Color("ffe14d")))
	if stack.get_child_count() == 0:
		return
	TierFrame.wrap_harvest_values(stack, bust_id, settings != null and settings.colorblind)
	var plot := plot_nodes[index] as Control
	_ui_host.add_child(stack)
	var bounds := stack.get_combined_minimum_size()
	stack.size = bounds
	stack.position = _harvest_popup_position(plot, bounds)
	_numbers.append(stack)
	while _numbers.size() > 4:
		_retire_number(_numbers[0])
	if not motion:
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			_retire_number(stack)
		)
		return
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(stack, "position", stack.position + Vector2(0, -40), 0.8)
	tween.tween_property(stack, "modulate:a", 0.0, 0.8)
	tween.chain().tween_callback(func() -> void:
		_retire_number(stack)
	)


func _harvest_popup_position(plot: Control, bounds: Vector2) -> Vector2:
	var soil := plot.get_node_or_null("SoilPatch") as Control
	var tile := soil.get_global_rect() if soil != null else plot.get_global_rect()
	var tile_top := _to_ui_local(Vector2(tile.get_center().x, tile.position.y))
	return tile_top + Vector2(-bounds.x * 0.5, -48.0)


func _gain_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("150801"))
	label.add_theme_constant_override("outline_size", 4)
	return label


func _attach_super_fertilizer_glow(host: SuperFertilizerIconStack, badge: Control) -> void:
	var halo := SUPER_FERTILIZER_GLOW_HALO
	badge.position = Vector2(halo, halo)
	badge.size = Vector2(SHOP_BADGE, SHOP_BADGE)
	host.add_child(badge)
	var glow := Control.new()
	glow.name = "SuperFertilizerGlow"
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.custom_minimum_size = Vector2(SHOP_BADGE + halo * 2.0, SHOP_BADGE + halo * 2.0)
	glow.size = glow.custom_minimum_size
	glow.set_meta(&"halo_stack", host)
	host.add_child(glow)
	if settings != null and not GameSettings.allows_motion(settings):
		host.halo_alpha = 0.28
		return
	host.halo_alpha = 0.18
	var tween := glow.create_tween()
	glow.set_meta(&"super_fertilizer_pulse_tween", tween)
	tween.set_loops()
	tween.tween_property(host, "halo_alpha", 0.38, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(host, "halo_alpha", 0.18, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _hud_icon(node_name: String, texture: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = node_name
	icon.texture = texture
	icon.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return icon


func _hud_count(node_name: String, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	return label


func _retire_number(label: Control) -> void:
	if not is_instance_valid(label):
		return
	var at := _numbers.find(label)
	if at >= 0:
		_numbers.remove_at(at)
	label.queue_free()


func _fly(index: int, texture: Texture2D, target: Control) -> void:
	if target == null or index < 0 or index >= plot_nodes.size():
		return
	var plot := plot_nodes[index] as Control
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.custom_minimum_size = Vector2(36, 36)
	sprite.size = Vector2(36, 36)
	sprite.z_index = 80
	sprite.position = _to_ui_local(plot.get_global_rect().get_center()) - sprite.size * 0.5
	_ui_host.add_child(sprite)
	var goal: Vector2 = _to_ui_local(target.get_global_rect().get_center()) - sprite.size * 0.5
	_flights += 1
	var tween := create_tween()
	tween.tween_property(sprite, "position", goal, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.finished.connect(func() -> void:
		if is_instance_valid(sprite):
			sprite.queue_free()
		_flights -= 1
		if _flights <= 0:
			_flights = 0
			punch_wallet()
	)


func _shop_list_width() -> float:
	var fallback := shop_inner_width()
	if _shop_scroll == null:
		return fallback
	var view_w := _shop_scroll.size.x
	if view_w < 32.0:
		return fallback
	return minf(fallback, view_w - SHOP_SCROLLBAR)


func _rebuild_shop() -> void:
	var sig := _shop_signature()
	var list_w := _shop_list_width()
	var layout_key := sig + "|%.1f" % list_w
	if layout_key == _shop_sig and shop_box.get_child_count() > 0:
		return
	if _rebuilding_shop:
		return
	_rebuilding_shop = true
	if info_panel != null:
		info_panel.hide_tip()
	_shop_sig = layout_key
	for child in shop_box.get_children():
		shop_box.remove_child(child)
		child.free()
	if shop_box != null:
		shop_box.custom_minimum_size.x = list_w
	if state.farm_tier_index + 1 < CropLadder.count():
		var ready := Farm.can_upgrade_farm(catalog, state)
		TierFrame.build_upgrade_row(shop_box, catalog, state, settings, list_w, ready, func() -> void:
			if Farm.can_upgrade_farm(catalog, state):
				upgrade_farm_requested.emit()
		)
	for id in catalog.upgrade_order:
		var upgrade: Dictionary = catalog.upgrades[id]
		var level_n := Farm.level(state, id)
		var row := HBoxContainer.new()
		row.name = "Upgrade_%s" % id
		var upgrade_id := str(id)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN if upgrade_id == "super_fertilizer" else BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 0)
		row.custom_minimum_size = Vector2(list_w, SHOP_ROW)
		row.clip_contents = true
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.tooltip_text = ""
		var badge := InfoPanel.badge(load(str(UPGRADE_ICONS.get(id, UPGRADE_ICONS["extra_plot"]))) as Texture2D, "ShopIcon")
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		InfoPanel.bind(badge, _ui_host, info_panel, func() -> String:
			return UpgradeInfo.shop(catalog, state, catalog.upgrades[upgrade_id])
		)
		var icon_w := SHOP_BADGE
		var icon_gap := SHOP_GAP
		var row_tail := SHOP_ROW_TAIL
		if upgrade_id == "super_fertilizer":
			var halo := SUPER_FERTILIZER_GLOW_HALO
			var extent := SHOP_BADGE + halo * 2.0
			icon_w = halo + extent
			row_tail = SHOP_SUPER_ROW_TAIL
			var inset := Control.new()
			inset.name = "SuperFertilizerGlowInset"
			inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inset.custom_minimum_size = Vector2(halo, 0.0)
			row.add_child(inset)
			var stack := SuperFertilizerIconStack.new()
			stack.name = "SuperFertilizerIconStack"
			stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stack.custom_minimum_size = Vector2(extent, extent)
			stack.size = Vector2(extent, extent)
			stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(stack)
			_attach_super_fertilizer_glow(stack, badge)
		else:
			row.add_child(badge)
		row.add_child(_shop_gap(icon_gap))
		var price_w := shop_price_width(_font_px())
		var text_w := list_w - icon_w - icon_gap - price_w - row_tail
		var text_col := VBoxContainer.new()
		text_col.name = "ShopTextColumn"
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text_col.custom_minimum_size = Vector2(text_w, 0)
		text_col.add_theme_constant_override("separation", 4)
		row.add_child(text_col)
		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 8)
		text_col.add_child(title_row)
		var level := Label.new()
		level.name = "ShopLevel"
		level.text = "Lv %d" % level_n
		level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ShellTheme.style_body(level, 18, false, Color("b3a18c"))
		title_row.add_child(level)
		var title_label := Label.new()
		title_label.theme_type_variation = &"ShopTitleLine"
		title_label.text = str(upgrade.name)
		title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		title_label.clip_text = false
		title_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ShellTheme.style_sized(title_label, 22, ShellTheme.INK, true)
		title_row.add_child(title_label)
		var effect := Label.new()
		effect.theme_type_variation = &"ShopEffect"
		effect.text = UpgradeCopy.line(upgrade)
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.custom_minimum_size = Vector2(text_w, 24)
		effect.clip_text = false
		effect.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		ShellTheme.style_body(effect, 18, false, Color("b3a18c"))
		text_col.add_child(effect)
		var price := Farm.cost(catalog, state, id)
		var quote := _shop_batch_quote(id)
		var batch_qty := int(quote.get("quantity", 0))
		var batch_total := float(quote.get("total_cost", price))
		var max_batch := _shop_batch_option != null and _shop_batch_option.selected == 4
		var can_buy := Farm.can_buy(catalog, state, id)
		var ratio := 1.0
		if price > 0.0:
			var purse := str(upgrade.currency)
			var have = state.fertilizer if purse == "fertilizer" else state.coins
			ratio = LogMoney.parse(have).ratio_clamped(batch_total if batch_qty > 0 else price)
		var max_empty := max_batch and batch_qty < 1 and price >= 0.0
		var one_empty := not max_batch and not can_buy and price >= 0.0
		text_col.add_child(_shop_afford_bar(ratio, max_empty, one_empty))
		var button := Button.new()
		button.name = "Buy_%s" % id
		button.theme_type_variation = &"ShopPriceButton"
		button.custom_minimum_size = Vector2(price_w, SHOP_PRICE_H)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if price < 0.0:
			button.text = "Maxed"
			button.disabled = true
		else:
			var currency := str(upgrade.currency)
			var batch_idx := 0 if _shop_batch_option == null else _shop_batch_option.selected
			button.text = _shop_buy_button_label(batch_qty, batch_total, price, max_batch, can_buy, batch_idx)
			button.icon = _trimmed_icon(FERTILIZER_TEX) if currency == "fertilizer" else coin_glyph()
			button.expand_icon = true
		button.disabled = price < 0.0 or not Farm.can_buy(catalog, state, id)
		button.tooltip_text = ""
		if settings.hold_to_confirm:
			button.button_down.connect(_hold_start.bind(id))
			button.button_up.connect(_hold_cancel)
		else:
			button.pressed.connect(_on_buy.bind(id))
		row.add_child(button)
		row.add_child(_shop_gap(row_tail))
		shop_box.add_child(row)
		row.name = "Upgrade_%s" % str(id)
		button.set_meta("shop_currency", str(upgrade.currency))
		_fit_price_button(button)
	_rebuilding_shop = false


static func coin_glyph() -> Texture2D:
	if _coin_glyph != null:
		return _coin_glyph
	_coin_glyph = _trimmed_icon(COIN_TEX)
	return _coin_glyph


static func _trimmed_icon(tex: Texture2D) -> Texture2D:
	if tex == null:
		return tex
	var image := tex.get_image()
	if image == null:
		return tex
	var used := image.get_used_rect()
	if used.size.x < 1 or used.size.y < 1 or used.size == image.get_size():
		return tex
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(used)
	return atlas


func _fit_price_button(button: Button) -> void:
	var price_w := shop_price_width(_font_px())
	button.set_meta("shop_fixed_width", price_w)
	button.clip_contents = true
	button.clip_text = false
	button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var currency := ""
	if button.has_meta("shop_currency"):
		currency = str(button.get_meta("shop_currency"))
	ShellTheme.paint_shop_price(button, currency)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var icon_gap := 6
	if get_viewport() != null and get_viewport().get_visible_rect().size.x >= 2550.0:
		icon_gap = 8
	button.add_theme_constant_override("h_separation", icon_gap)
	button.custom_minimum_size = Vector2(price_w, SHOP_PRICE_H)
	var font := button.get_theme_font("font")
	var base_px := button.get_theme_font_size("font_size")
	var budget := shop_price_text_budget(button)
	var need_label := str(button.text).begins_with("Need ")
	if font != null and button.text != "":
		button.add_theme_font_size_override("font_size", base_px)
		if not need_label and font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, base_px).x > budget:
			var px := base_px
			while px > 12 and font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > budget:
				px -= 1
			if px < base_px:
				button.add_theme_font_size_override("font_size", px)
	ShellTheme.keep_icon_colors(button, 0.6)
	button.custom_minimum_size = Vector2(price_w, SHOP_PRICE_H)
	button.size = Vector2(price_w, SHOP_PRICE_H)


static func shop_price_text_budget(button: Button) -> float:
	if button == null:
		return 0.0
	var width := button.custom_minimum_size.x
	var box: StyleBox = button.get_theme_stylebox("normal")
	var pad := 0.0
	if box != null:
		pad = box.content_margin_left + box.content_margin_right
	var icon := 0.0
	if button.icon != null:
		icon = float(button.get_theme_constant("icon_max_width")) + float(button.get_theme_constant("h_separation"))
	return maxf(0.0, width - pad - icon)


static func shop_price_base_px() -> int:
	return 20


static func shop_price_label_fits(button: Button) -> bool:
	if button == null or button.text == "":
		return true
	var font := button.get_theme_font("font")
	var px := button.get_theme_font_size("font_size")
	if font == null:
		return true
	var text_w := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return text_w <= shop_price_text_budget(button) + 0.5


func _shop_gap(width: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(width, 1)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


func _shop_afford_bar(ratio: float, max_empty: bool = false, one_empty: bool = false) -> Control:
	var bar := Control.new()
	bar.name = "ShopAffordBar"
	bar.custom_minimum_size = Vector2(0, 4)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := ColorRect.new()
	bg.name = "Track"
	bg.set_anchors_preset(PRESET_FULL_RECT)
	if max_empty:
		bg.color = Color("6b3428")
	elif one_empty:
		bg.color = Color("3d2818")
	else:
		bg.color = Color("53381a")
	bar.add_child(bg)
	var fg := ColorRect.new()
	fg.name = "Fill"
	fg.color = Color("c46a5a") if max_empty else Color("ffe14d")
	fg.anchor_left = 0.0
	fg.anchor_top = 0.0
	fg.anchor_bottom = 1.0
	fg.anchor_right = clampf(ratio, 0.0, 1.0)
	fg.offset_left = 0.0
	fg.offset_top = 0.0
	fg.offset_right = 0.0
	fg.offset_bottom = 0.0
	bar.add_child(fg)
	return bar


func _place_shop_fade() -> void:
	if _shop_host == null or _shop_scroll == null or _shop_fade == null:
		return
	_shop_scroll.position = Vector2.ZERO
	_shop_scroll.size = _shop_host.size
	_shop_fade.position = Vector2(0.0, maxf(0.0, _shop_host.size.y - SHOP_FADE))
	_shop_fade.size = Vector2(_shop_host.size.x, SHOP_FADE)


func _shop_fade_tex() -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color("1a120b", 0.0), Color("1a120b")])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 4
	tex.height = int(SHOP_FADE)
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	return tex


func set_nav_selected(which: String) -> void:
	_nav_selected = which
	_style_nav()


func _style_nav() -> void:
	_tick_nav_hint()
	var sig := _nav_signature(false)
	if sig != _nav_sig or _nav_sig == "":
		_nav_sig = sig
		var collection := find_child("CollectionButton", true, false) as Button
		var lab := find_child("LabButton", true, false) as Button
		var rebirth := find_child("RebirthButton", true, false) as Button
		var rebirth_locked := catalog == null or state == null or Rebirth.nav_soft_lock(catalog, state)
		_style_nav_button(collection, "collection", "Spuds you have unlocked.")
		_style_nav_button(lab, "lab", "Research new spuds.")
		var rebirth_tip := "Start over and keep a few bonuses."
		if rebirth_locked:
			rebirth_tip = Tutorial.rebirth_soft_lock_reason(catalog)
		_style_nav_button(rebirth, "rebirth", rebirth_tip)
		var save_data := find_child("SaveDataButton", true, false) as Button
		if save_data != null:
			ShellTheme.paint(save_data, "nav", "Save data", false)
			save_data.custom_minimum_size = Vector2(TAB_W, 48)
	_layout_nav()


func _tick_nav_hint() -> void:
	if _nav_tip == null:
		return
	if _nav_hint_until_ms > 0:
		if Time.get_ticks_msec() < _nav_hint_until_ms:
			return
		_nav_hint_until_ms = 0
		_nav_tip.text = ""
		if _nav_hint_plate != null:
			_nav_hint_plate.visible = false
		return
	if state != null:
		var fresh := Tutorial.fresh_tip(state)
		_nav_tip.text = fresh
		if _nav_hint_plate != null:
			_nav_hint_plate.visible = fresh != ""


func _any_ready() -> bool:
	if catalog == null or state == null:
		return false
	for i in state.plots.size():
		if Farm.is_ready(catalog, state, i):
			return true
	return false


func _nav_signature(_ready: bool) -> String:
	var parts := PackedStringArray()
	parts.append("1" if settings != null and settings.tooltips else "0")
	parts.append(str(_font_px()))
	if field != null:
		parts.append("%.0f" % field.size.x)
		parts.append("%.0f" % field.size.y)
	parts.append("%.0f" % size.x)
	parts.append("%.0f" % size.y)
	if catalog == null or state == null:
		return "|".join(parts)
	for system in ["collection", "lab", "rebirth"]:
		parts.append("1" if Tutorial.nav_unlocked(state, system) else "0")
		parts.append("1" if Tutorial.badge_due(state, system) else "0")
	parts.append("1" if not Rebirth.nav_soft_lock(catalog, state) else "0")
	parts.append(Tutorial.fresh_tip(state))
	return "|".join(parts)


func _paint_tab(button: Button, _which: String, muted: bool, icon: Texture2D, icon_px: int, block_press: bool = true) -> void:
	if button == null:
		return
	button.disabled = muted and block_press
	button.icon = null if muted else icon
	button.expand_icon = button.icon != null
	ShellTheme.paint(button, "nav", button.text, muted)
	if icon != null and button.icon != null:
		button.custom_minimum_size.x += 32.0
	if icon_px > 0 and button.icon != null:
		button.add_theme_constant_override("icon_max_width", icon_px)
		ShellTheme.keep_icon_colors(button, 1.0)
	if muted:
		_mute_nav(button)


func _mute_nav(button: Button) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = ShellTheme.NAV_LOCKED
	box.border_color = ShellTheme.OUTLINE
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state_name, box.duplicate())
		button.add_theme_color_override(
			"font_color" if state_name == "normal" else "font_%s_color" % state_name,
			Color("f0e2c8")
		)


static func logo_layout_rect(window_size: Vector2) -> Rect2:
	var design := ShellLayout.DESIGN
	var sx := window_size.x / design.x if design.x > 0.0 else 1.0
	var sy := window_size.y / design.y if design.y > 0.0 else 1.0
	return Rect2(Vector2(33.0 * sx, 30.0 * sy), Vector2(LogoMark.MARK_W * sx, LogoMark.MARK_H * sy))


func _layout_logo() -> void:
	if _logo_mark == null:
		return
	var design := ShellLayout.DESIGN
	var sx := size.x / design.x if design.x > 0.0 else 1.0
	var sy := size.y / design.y if design.y > 0.0 else 1.0
	var layout := logo_layout_rect(size)
	_logo_mark.position = layout.position
	_logo_mark.scale = Vector2(sx, sy)
	if _top_brand_spacer != null:
		_top_brand_spacer.custom_minimum_size = Vector2(layout.size.x, maxf(56.0, layout.size.y))


func _layout_nav() -> void:
	if _bar == null or field == null:
		return
	var field_rect := _ui_host.get_global_transform().affine_inverse() * field.get_global_rect()
	var width := _bar.get_combined_minimum_size().x
	var bar_h := NAV_BAR_H
	var tip_h := 0.0
	if _nav_hint_plate != null and _nav_hint_plate.visible:
		tip_h = _nav_hint_band_height(width)
	_bar.position = Vector2(field_rect.position.x + maxf(0.0, (field_rect.size.x - width) * 0.5), _ui_host.size.y - NAV_BOTTOM - bar_h)
	_bar.size = Vector2(width, bar_h)
	if _nav_plate != null:
		var pad := 8.0
		_nav_plate.position = _bar.position - Vector2(pad, pad)
		_nav_plate.size = Vector2(width + pad * 2.0, bar_h + pad * 2.0)
	if _nav_hint_plate != null and _nav_hint_plate.visible:
		var plate_size := Vector2(_nav_hint_plate_width(width), tip_h)
		var tip_y := _bar.position.y - NAV_TIP_GAP - tip_h
		_nav_hint_plate.position = Vector2(_bar.position.x + maxf(0.0, (width - plate_size.x) * 0.5), tip_y)
		_nav_hint_plate.size = plate_size


func nav_tip_rect() -> Rect2:
	if _nav_hint_plate == null or not _nav_hint_plate.visible:
		return Rect2()
	return Rect2(_nav_hint_plate.position, _nav_hint_plate.size)


func _nav_hint_plate_width(bar_width: float) -> float:
	if _nav_tip == null or _nav_tip.text == "":
		return bar_width
	var font := _nav_tip.get_theme_font("font")
	var font_size := _nav_tip.get_theme_font_size("font_size")
	if font == null:
		return bar_width
	var text_w := font.get_string_size(_nav_tip.text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
	return minf(bar_width, text_w + NAV_HINT_PAD_H * 2.0)


func _nav_hint_band_height(width: float) -> float:
	if _nav_tip == null or _nav_tip.text == "" or width < 1.0:
		return 0.0
	var line_h := float(_font_px()) + 4.0
	var font := _nav_tip.get_theme_font("font")
	var font_size := _nav_tip.get_theme_font_size("font_size")
	if font == null:
		return line_h
	var inner := maxf(1.0, width)
	var text_size := font.get_multiline_string_size(
		_nav_tip.text, HORIZONTAL_ALIGNMENT_CENTER, inner, font_size
	)
	return maxf(text_size.y, line_h) + NAV_HINT_PAD_V * 2.0


func bottom_bar_rect() -> Rect2:
	if _bar == null:
		return Rect2()
	return Rect2(_bar.position, _bar.size)


func get_nav_dock_global_rect() -> Rect2:
	if _bar == null:
		return Rect2()
	return _bar.get_global_rect()


func _shop_target_offset_y(target: Control) -> float:
	if shop_box == null:
		return 0.0
	var row: Control = target
	while row != null and row.get_parent() != shop_box:
		row = row.get_parent() as Control
	if row == null:
		return 0.0
	var sep := float(shop_box.get_theme_constant("separation"))
	var y := 0.0
	for child in shop_box.get_children():
		if child == row:
			return y + target.position.y + target.size.y * 0.5
		if child is Control:
			y += (child as Control).get_combined_minimum_size().y + sep
	return y


func prepare_tutorial_shop_layout() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	_place_farm_plate()
	_layout_nav()
	_place_shop_fade()


func _shop_scroll_view_height() -> float:
	var view_h := _shop_scroll.size.y if _shop_scroll != null else 0.0
	if view_h >= 8.0:
		return view_h
	return maxf(160.0, size.y - 200.0)


func shop_panel_global_rect() -> Rect2:
	var panel := find_child("ShopPanel", true, false) as Control
	if panel == null:
		return Rect2()
	return panel.get_global_rect()


func show_nav_hint(text: String) -> void:
	if _nav_tip == null:
		return
	_nav_tip.text = text
	if _nav_hint_plate != null:
		_nav_hint_plate.visible = text != ""
	_nav_tip.z_index = 1
	_nav_tip.modulate = Color.WHITE
	_nav_tip.self_modulate = Color.WHITE
	var ink := Color("ffe14d")
	var settings := _nav_tip.label_settings
	if settings == null:
		settings = LabelSettings.new()
		_nav_tip.label_settings = settings
	settings.font_color = ink
	_nav_tip.add_theme_color_override("font_color", ink)
	_nav_hint_until_ms = Time.get_ticks_msec() + NAV_HINT_MS
	_layout_nav()


func tutorial_target_global_rect(target: Control) -> Rect2:
	if target == null:
		return Rect2()
	if _shop_scroll == null or not _shop_scroll.is_ancestor_of(target):
		return target.get_global_rect()
	prepare_tutorial_shop_layout()
	reveal_tutorial_target(target)
	var row_top := _shop_target_offset_y(target) - float(_shop_scroll.scroll_vertical) - target.size.y * 0.5
	var panel := find_child("ShopPanel", true, false) as Control
	var anchor := get_global_rect()
	if panel != null:
		anchor = panel.get_global_rect()
	var k := _ui_host.scale.x
	var origin := anchor.position + Vector2(SHOP_PAD * 3.0, 112.0 + row_top) * k
	var wh := target.size
	if wh.y < 1.0:
		wh = Vector2(SHOP_PRICE_W + SHOP_PRICE_W_EXTRA, SHOP_PRICE_H)
	return Rect2(origin, wh * k)


func reveal_tutorial_target(target: Control) -> void:
	if target == null or _shop_scroll == null:
		return
	if not _shop_scroll.is_ancestor_of(target):
		return
	prepare_tutorial_shop_layout()
	var view_h := _shop_scroll_view_height()
	var center_y := _shop_target_offset_y(target)
	var content_h := shop_box.get_combined_minimum_size().y if shop_box != null else 0.0
	if content_h < 1.0 and shop_box != null:
		content_h = shop_box.size.y
	var max_scroll := int(maxi(0.0, content_h - view_h))
	_shop_scroll.scroll_vertical = clampi(int(round(center_y - view_h * 0.5)), 0, max_scroll)


func dismiss_upgrade_info() -> void:
	_pinned_upgrade = ""
	if info_panel == null:
		return
	info_panel.locked = false
	info_panel.hide_tip()


func show_upgrade_info(id: String) -> void:
	_pinned_upgrade = id
	if info_panel != null:
		info_panel.locked = true
	_present_upgrade_info(id)


func _present_upgrade_info(id: String) -> void:
	if info_panel == null or catalog == null or state == null or shop_box == null:
		return
	var row: Control = null
	for child in shop_box.get_children():
		if str(child.name) == "Upgrade_%s" % id and not child.is_queued_for_deletion():
			row = child as Control
			break
	if row == null:
		return
	var badge := row.find_child("ShopIcon", true, false) as Control
	if badge == null:
		return
	info_panel.show_at(badge, UpgradeInfo.shop(catalog, state, catalog.upgrades[id]), _ui_host)
	_ui_host.move_child(info_panel, _ui_host.get_child_count() - 1)


func _crew_covers_plots() -> bool:
	return false


func _on_nav_pressed(system: String, signal_ref: Signal) -> void:
	if catalog == null or state == null:
		signal_ref.emit()
		return
	if not Tutorial.nav_unlocked(state, system):
		show_nav_hint(Tutorial.nav_lock_reason(catalog, state, system))
		return
	if system == "rebirth" and Rebirth.nav_soft_lock(catalog, state):
		show_nav_hint(Tutorial.rebirth_soft_lock_reason(catalog))
		return
	signal_ref.emit()


func _style_nav_button(button: Button, system: String, tip_unlocked: String) -> void:
	if button == null or catalog == null or state == null:
		return
	button.icon = null
	button.expand_icon = false
	button.custom_minimum_size = Vector2(TAB_W, 48)
	var nav_ok := Tutorial.nav_unlocked(state, system)
	var soft_lock := false
	if system == "rebirth":
		soft_lock = Rebirth.nav_soft_lock(catalog, state)
	button.visible = true
	button.focus_mode = Control.FOCUS_ALL
	if not nav_ok:
		button.disabled = false
		ShellTheme.paint(button, "nav", button.text, true)
		_mute_nav(button)
		_tip(button, Tutorial.nav_lock_reason(catalog, state, system))
		_mark_new(button, false)
		return
	if soft_lock:
		button.disabled = false
		ShellTheme.paint(button, "nav", button.text, true)
		_mute_nav(button)
		_tip(button, tip_unlocked)
		_mark_new(button, false)
		return
	else:
		match system:
			"collection":
				_paint_tab(button, "collection", false, null, 0)
			"lab":
				_paint_tab(button, "lab", false, null, 0)
			"rebirth":
				_paint_tab(button, "rebirth", false, null, 0)
	_tip(button, tip_unlocked)
	_mark_new(button, Tutorial.badge_due(state, system))


func _mark_new(button: Button, show: bool) -> void:
	var mark := button.get_node_or_null("NewBadge") as Label
	if not show:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Label.new()
		mark.name = "NewBadge"
		mark.text = "New"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.z_index = 2
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ShellTheme.style_body(mark, ShellTheme.BODY_SM, true, Color("ffe14d"))
		var chip := ColorRect.new()
		chip.name = "NewChip"
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.color = Color("3a2a1c")
		chip.z_index = -1
		chip.position = Vector2(-4, -2)
		chip.size = Vector2(48, 22)
		mark.add_child(chip)
		button.add_child(mark)
	button.clip_contents = false
	mark.visible = true
	mark.custom_minimum_size = Vector2(40, 18)
	mark.position = Vector2(button.custom_minimum_size.x - 34.0, -16.0)


func _tip(control: Control, text: String) -> void:
	if control == null:
		return
	var enabled := settings != null and settings.tooltips
	control.tooltip_text = text if enabled else ""


func _apply_shop_batch_from_settings() -> void:
	if _shop_batch_option == null:
		return
	var idx := _resolved_shop_batch_index()
	if _shop_batch_option.selected != idx:
		_shop_batch_option.selected = idx


func _resolved_shop_batch_index() -> int:
	var idx := 0
	if settings != null:
		idx = clampi(settings.shop_batch_index, 0, 4)
	if state != null and state.shop_batch_index >= 0:
		idx = clampi(state.shop_batch_index, 0, 4)
	return idx


func _on_shop_batch_changed(idx: int) -> void:
	var clamped := clampi(idx, 0, 4)
	if settings != null:
		settings.shop_batch_index = clamped
	if state != null:
		state.shop_batch_index = clamped
		if OS.get_environment("SPUD_CAPTURE") != "1":
			GameSettings.save_to(settings)
	_shop_sig = ""
	refresh()


func _shop_buy_button_label(
	batch_qty: int,
	batch_total: float,
	single_price: float,
	max_batch: bool,
	can_buy: bool,
	batch_idx: int,
) -> String:
	var fmt := settings.number_format
	var single := BigNumber.format_shop(single_price, fmt)
	if max_batch and batch_qty < 1:
		return "Need %s" % single
	if max_batch and batch_qty > 1:
		return "%d× %s" % [batch_qty, BigNumber.format_shop(batch_total, fmt)]
	if batch_idx == 0 and not can_buy:
		return "1× %s" % single
	var cost := BigNumber.format_shop(batch_total if batch_qty > 0 else single_price, fmt)
	if batch_qty > 1:
		return "%d× %s" % [batch_qty, cost]
	return cost


func _tutorial_single_level_buy() -> bool:
	if state == null or state.tutorial_done:
		return false
	var step := Tutorial.current(state)
	if step.is_empty() or str(step.get("id", "")) != "buy_upgrade":
		return false
	return true


func _shop_batch_quote(id: String) -> Dictionary:
	var max_buy := false
	var want := 1
	if _shop_batch_option != null:
		match _shop_batch_option.selected:
			1:
				want = 5
			2:
				want = 20
			3:
				want = 100
			4:
				max_buy = true
				want = 0
	return Farm.quote_batch(catalog, state, id, want, max_buy)


func _on_buy(id: String) -> void:
	if _tutorial_single_level_buy():
		buy_upgrade.emit(id, 1, false)
		return
	var quote := _shop_batch_quote(id)
	var qty := int(quote.get("quantity", 0))
	if qty < 1:
		return
	var max_buy := false
	if _shop_batch_option != null and _shop_batch_option.selected == 4:
		max_buy = true
	buy_upgrade.emit(id, qty, max_buy)


func _hold_start(id: String) -> void:
	_hold_id = id
	_hold.start(0.45)


func _hold_cancel() -> void:
	_hold.stop()
	_hold_id = ""


func _on_hold_done() -> void:
	var id := _hold_id
	_hold_id = ""
	if id == "":
		return
	if _tutorial_single_level_buy():
		buy_upgrade.emit(id, 1, false)
		return
	var quote := _shop_batch_quote(id)
	var qty := int(quote.get("quantity", 0))
	if qty < 1:
		return
	var max_buy := _shop_batch_option != null and _shop_batch_option.selected == 4
	buy_upgrade.emit(id, qty, max_buy)


func _shop_signature() -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append(settings.number_format)
	parts.append(str(settings.tooltips))
	parts.append(str(settings.hold_to_confirm))
	parts.append(BigNumber.format(state.fertilizer, settings.number_format))
	parts.append(BigNumber.format(state.coins, settings.number_format))
	parts.append(str(state.farm_tier_index))
	parts.append(str(Farm.can_upgrade_farm(catalog, state)))
	parts.append(BigNumber.format(state.farm_value, settings.number_format))
	for id in catalog.upgrade_order:
		parts.append(str(Farm.level(state, id)))
		parts.append(str(Farm.can_buy(catalog, state, id)))
	if _shop_batch_option != null:
		parts.append(str(_shop_batch_option.selected))
	return "|".join(parts)
