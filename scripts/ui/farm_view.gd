extends Control
class_name FarmView

signal collect_plot(index: int)
signal buy_upgrade(id: String, quantity: int, max_buy: bool)
signal scoop_requested
signal raid_requested
signal crew_requested
signal rebirth_requested
signal lab_requested
signal settings_requested

const PLOT_SCENE := preload("res://scenes/plot.tscn")
const BRAIN_TEX := preload("res://assets/ui/icons/glyph_brain.png")
const COIN_TEX := preload("res://assets/ui/icons/glyph_coin.png")
const SEED_TEX := preload("res://assets/ui/icons/glyph_seed.png")
const GEAR_TEX := preload("res://assets/ui/icons/icon_gear.png")
const PILL_TEX := preload("res://assets/ui/controls/resource_pill.png")
const FIST_TEX := preload("res://assets/ui/icons/glyph_fist_battle.png")
const FLASK_TEX := preload("res://assets/ui/icons/icon_flask.png")
const SHIELD_TEX := preload("res://assets/ui/icons/icon_shield.png")
const LOGO_TEX := preload("res://assets/ui/logo/logo_title.png")
const FARM_BG_PATH := "res://assets/farm/farm_background.png"
const SHOP_FADE := 24.0
const SHOP_ROW := 88.0
const SHOP_ROW_GAP := 8.0
const SHOP_PANEL_W := 480.0
const SHOP_PAD := 16.0
const SHOP_SCROLLBAR := 16.0
const SHOP_PRICE_W := 120.0
const SHOP_PRICE_H := 40.0
static var _coin_glyph: Texture2D
const SHOP_BADGE := 48.0
const SHOP_GAP := 8.0
const SCOOP_W := 320.0
const TAB_W := 220.0
const NAV_GAP := 16.0
const NAV_BOTTOM := 48.0
const FARM_PLATE_BLEED := 6.0


static func shop_inner_width() -> float:
	# 480 panel − ShopPanel padding − shop column padding − vertical scrollbar
	return SHOP_PANEL_W - (SHOP_PAD * 4.0) - SHOP_SCROLLBAR


static func shop_text_width() -> float:
	return shop_inner_width() - SHOP_BADGE - SHOP_GAP - SHOP_PRICE_W - SHOP_PAD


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
	"extra_gray_matter": "res://assets/ui/icons/icon_brain.png",
	"pocket_lint": "res://assets/ui/icons/icon_coin.png",
}

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var plot_nodes: Array = []
var money_label: Label
var brain_count: Label
var coin_count: Label
var eye_count: Label
var resource_pill: PanelContainer
var info_panel: InfoPanel
var _pinned_upgrade := ""
var _rebuilding_shop := false
var _scoop_chip: Button
var _nav_tip: Label
var status_label: Label
var shop_box: VBoxContainer
var _shop_host: Control
var _shop_scroll: ScrollContainer
var _shop_fade: TextureRect
var field: Control
var _farm_bg: TextureRect
var shake_inner: Control
var _bar: HBoxContainer
var _nav_selected := ""
var brain_icon: TextureRect
var coin_icon: TextureRect
var _numbers: Array[Control] = []
var _flights := 0

const COLS := 4
var _shop_sig := ""
var _nav_sig := ""
var _scoop_button: Button
var _plot_sig := -1
var _hold_id := ""
var _hold: Timer
var _iso_layout_scale := 1.0
var _ui_built := false
var _shop_batch_option: OptionButton
const SHOP_BATCH_WANTS := [1, 5, 20, 100]


## Background: when present, `res://assets/farm/farm_background.png` is drawn in
## `FarmBackground` (TextureRect) filling `IsoField` with `TextureRect.STRETCH_KEEP_ASPECT_COVERED` +
## `TextureRect.EXPAND_IGNORE_SIZE`: uniform scale so the **whole field is covered**; excess is **cropped**
## at the `IsoField` edges (`clip_contents` is on) — not letterboxed. (Godot: `STRETCH_KEEP_ASPECT_CENTERED`
## is **fit inside** / letterbox, not cover — do not confuse the two.)
## This is **not** native 2560×1440 art — detail is whatever the source provides.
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
	refresh()


func set_status(text: String) -> void:
	if status_label != null:
		status_label.text = text


func pose_for_shot() -> void:
	var n := state.plots.size()
	for i in n:
		var plot: Dictionary = state.plots[i]
		var grow := Farm.grow_duration(catalog, state, str(plot.crop_id))
		var marks: Array[float] = [0.2, 0.45, 0.75, 1.0]
		plot.elapsed = grow * marks[i % marks.size()]
	state.brains = 2480.0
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
		if float(row.get("brains", 0.0)) > 0.0:
			_fly(index, BRAIN_TEX, brain_icon)
		if float(row.get("coins", 0.0)) > 0.0:
			_fly(index, COIN_TEX, coin_icon)
	shake(GameSettings.allows_shake(scoop_settings))
	if motion and _flights == 0:
		punch_wallet()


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
	var brains := BigNumber.format(state.brains, settings.number_format)
	var coins := BigNumber.format(state.coins, settings.number_format)
	brain_count.text = brains
	coin_count.text = coins
	eye_count.text = str(state.eyes)
	money_label.text = "Brains %s    Coins %s    Eyes %d" % [brains, coins, state.eyes]
	var count := Farm.plot_count(catalog, state)
	if count != _plot_sig:
		_rebuild_plots()
	_rebuild_shop()
	_style_nav()
	_layout_iso()
	if _pinned_upgrade != "":
		_present_upgrade_info(_pinned_upgrade)


func _build() -> void:
	info_panel = InfoPanel.new()
	info_panel.name = "UpgradeInfo"
	add_child(info_panel)
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = ShellTheme.SCENE_BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.name = "Frame"
	margin.set_anchors_preset(PRESET_FULL_RECT)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 28)
	add_child(margin)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)

	var top := HBoxContainer.new()
	top.name = "TopBar"
	column.add_child(top)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(titles)
	var logo := TextureRect.new()
	logo.name = "TitleLogo"
	logo.texture = LOGO_TEX
	logo.visible = false
	logo.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(640, 156)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	titles.add_child(logo)
	var title := Label.new()
	title.name = "Title"
	title.text = GameTitle.NAME
	title.clip_text = false
	ShellTheme.style_panel_header(title)
	title.custom_minimum_size = Vector2(320, 72)
	title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	titles.add_child(title)
	var flavor := Label.new()
	flavor.name = "Flavor"
	flavor.text = "The soil kept the potatoes. It did not keep them still."
	ShellTheme.style_body(flavor, 16, false, Color("b3a18c"))
	titles.add_child(flavor)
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
	brain_icon = _hud_icon("BrainIcon", BRAIN_TEX)
	counts.add_child(brain_icon)
	brain_count = _hud_count("BrainCount", Color("f8efda"))
	counts.add_child(brain_count)
	coin_icon = _hud_icon("CoinIcon", COIN_TEX)
	counts.add_child(coin_icon)
	coin_count = _hud_count("CoinCount", Color("ffe14d"))
	counts.add_child(coin_count)
	var eye_icon := _hud_icon("EyeIcon", SEED_TEX)
	counts.add_child(eye_icon)
	eye_count = _hud_count("EyeCount", Color("f8efda"))
	counts.add_child(eye_count)
	_tip(brain_icon, "Brains. Some upgrades and the lab take these.")
	_tip(brain_count, "Brains. Some upgrades and the lab take these.")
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
	add_child(money_label)
	status_label = Label.new()
	status_label.name = "Status"
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.text = FarmHint.line(state)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ShellTheme.style_body(status_label, 16, false, Color("b3a18c"))
	column.add_child(status_label)

	var shake_host := Control.new()
	shake_host.name = "ShakeHost"
	shake_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(shake_host)
	shake_inner = HBoxContainer.new()
	shake_inner.name = "ShakeInner"
	shake_inner.set_anchors_preset(PRESET_FULL_RECT)
	shake_inner.add_theme_constant_override("separation", 8)
	shake_host.add_child(shake_inner)

	field = Control.new()
	field.name = "IsoField"
	field.clip_contents = true
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.resized.connect(_layout_iso)
	field.resized.connect(_layout_nav)
	shake_inner.add_child(field)
	_farm_bg = TextureRect.new()
	_farm_bg.name = "FarmBackground"
	var plate := farm_plate_texture()
	_farm_bg.texture = plate
	_farm_bg.visible = plate != null
	_farm_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_farm_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_farm_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_farm_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_farm_bg.offset_left = 0.0
	_farm_bg.offset_top = 0.0
	_farm_bg.offset_right = 0.0
	_farm_bg.offset_bottom = 0.0
	_farm_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# z_index < 0 draws behind the parent and the farm ColorRect, so the plate never shows.
	_farm_bg.z_index = 0
	_farm_bg.show_behind_parent = false
	field.add_child(_farm_bg)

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
	ShellTheme.style_body(batch_label, 16, false, Color("b3a18c"))
	batch_row.add_child(batch_label)
	_shop_batch_option = OptionButton.new()
	_shop_batch_option.name = "ShopBatchOption"
	for text in ["1×", "5×", "20×", "100×", "Max"]:
		_shop_batch_option.add_item(text)
	_shop_batch_option.selected = 0
	_shop_batch_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_batch_option.item_selected.connect(func(_idx: int) -> void:
		_shop_sig = ""
		refresh()
	)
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

	_bar = HBoxContainer.new()
	_bar.name = "BottomBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.z_index = 6
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bar.add_theme_constant_override("separation", 12)
	add_child(_bar)
	var scoop := Button.new()
	scoop.name = "ScoopButton"
	scoop.text = "Scoop the ripe ones"
	scoop.pressed.connect(func() -> void: scoop_requested.emit())
	_bar.add_child(scoop)
	var raid := RaidNavButton.new()
	raid.name = "RaidButton"
	raid.text = "Raid"
	raid.icon = _trimmed_icon(FIST_TEX)
	raid.expand_icon = true
	raid.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	raid.add_theme_constant_override("icon_max_width", 20)
	raid.add_theme_constant_override("h_separation", 8)
	raid.pressed.connect(func() -> void: raid_requested.emit())
	_bar.add_child(raid)
	var crew := Button.new()
	crew.name = "CrewButton"
	crew.text = "Crew"
	crew.pressed.connect(func() -> void: crew_requested.emit())
	_bar.add_child(crew)
	var lab := Button.new()
	lab.name = "LabButton"
	lab.text = "Lab"
	lab.pressed.connect(func() -> void: lab_requested.emit())
	_bar.add_child(lab)
	var rebirth := Button.new()
	rebirth.name = "RebirthButton"
	rebirth.text = "Rebirth"
	rebirth.pressed.connect(func() -> void: rebirth_requested.emit())
	_bar.add_child(rebirth)
	_scoop_chip = Button.new()
	_scoop_chip.name = "ScoopChip"
	_scoop_chip.visible = false
	_scoop_chip.disabled = true
	_scoop_chip.mouse_filter = Control.MOUSE_FILTER_STOP
	ShellTheme.paint(_scoop_chip, "small", "Crew is scooping", true)
	_bar.add_child(_scoop_chip)
	_nav_tip = Label.new()
	_nav_tip.name = "NavTip"
	_nav_tip.visible = false
	_nav_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ShellTheme.style_body(_nav_tip, 16, false, Color("ffe14d"))
	add_child(_nav_tip)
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
	add_child(settings_button)
	_hold = Timer.new()
	_hold.one_shot = true
	_hold.timeout.connect(_on_hold_done)
	add_child(_hold)


func _layout_iso() -> void:
	if field == null or plot_nodes.is_empty() or catalog == null:
		return
	if field.size.x < 1.0 or field.size.y < 1.0:
		return
	_place_farm_plate()
	var box := ShellLayout.name_box(_font_px(), _longest_name())
	var step := ShellLayout.pitch(box)
	var plot_size := ShellLayout.plot_size(box)
	var foot := ShellLayout.plot_anchor(box)
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	var spots: Array[Vector2] = []
	for i in plot_nodes.size():
		var col := i % COLS
		var row := int(float(i) / float(COLS))
		var spot := Vector2((col - row) * step.x * 0.5, (col + row) * step.y * 0.5)
		spots.append(spot)
		min_p.x = minf(min_p.x, spot.x)
		min_p.y = minf(min_p.y, spot.y)
		max_p.x = maxf(max_p.x, spot.x)
		max_p.y = maxf(max_p.y, spot.y)
	var span := max_p - min_p
	# PT7-5: keep the iso cluster over the open ground (tuned with approved 1672×941 background).
	var origin_y := 248.0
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
		_apply_iso_positions(scale, oy, spots, min_p, foot, plot_size, span)
		_sync_plot_visuals(scale)
		if _iso_clear_of_nav_and_labels():
			_iso_layout_scale = scale
			settled = true
			break
		scale *= 0.9
		scale = maxf(scale, 0.16)
	if not settled:
		_iso_layout_scale = scale
	_sync_plot_visuals(_iso_layout_scale)
	var hero := field.get_node_or_null("HeroRig") as Node2D
	if hero != null:
		hero.scale = Vector2(0.42, 0.42)
		var canvas := get_viewport().get_visible_rect().size
		hero.position = ShellLayout.hero(canvas, field.size)
		hero.z_index = 40


func _apply_iso_positions(scale: float, origin_y: float, spots: Array, min_p: Vector2, foot: Vector2, plot_size: Vector2, span: Vector2) -> void:
	var origin := Vector2(24.0, origin_y)
	if field.size.x > span.x + 80.0:
		origin.x = (field.size.x - span.x) * 0.5
	for i in plot_nodes.size():
		var node := plot_nodes[i] as Control
		var scaled_foot := foot * scale
		var col := i % COLS
		var row := int(float(i) / float(COLS))
		node.position = (spots[i] - min_p) * scale + origin - scaled_foot
		node.z_index = row * 10 + col


func _plot_world_bounds(node: PlotView) -> Rect2:
	var r := Rect2()
	var first := true
	for node_name in ["CropName", "SoilPatch", "GrowthBar", "GrowthTrack"]:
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
	var n := plot_nodes.size()
	for i in n:
		var li := plot_nodes[i].find_child("CropName", true, false) as Control
		if li == null or not li.visible:
			continue
		var ri := li.get_global_rect()
		for j in range(i + 1, n):
			var lj := plot_nodes[j].find_child("CropName", true, false) as Control
			if lj == null or not lj.visible:
				continue
			var rj := lj.get_global_rect()
			var overlap := ri.grow(1.0).intersection(rj.grow(1.0))
			if overlap.size.x > 0.5 and overlap.size.y > 0.5 and overlap.get_area() > 12.0:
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
	var scoop := _bar.find_child("ScoopButton", true, false) as Control
	var scoop_r := scoop.get_global_rect() if scoop != null else Rect2()
	for idx in plot_nodes.size():
		var plot := plot_nodes[idx] as PlotView
		var b := _plot_world_bounds(plot)
		for ni in nav_rects.size():
			var nr: Rect2 = nav_rects[ni]
			if b.intersects(nr.grow(pad)):
				var which := "nav[%d]" % ni
				if scoop != null and nr.intersects(scoop_r.grow(1.0)):
					which = "ScoopButton"
				return "PT6_2_FAIL plot%d bounds %s intersects %s %s" % [idx, str(b), which, str(nr)]
	var n := plot_nodes.size()
	for i in n:
		var li := plot_nodes[i].find_child("CropName", true, false) as Control
		if li == null or not li.visible:
			continue
		var ri := li.get_global_rect()
		for j in range(i + 1, n):
			var lj := plot_nodes[j].find_child("CropName", true, false) as Control
			if lj == null or not lj.visible:
				continue
			var rj := lj.get_global_rect()
			var overlap := ri.grow(1.0).intersection(rj.grow(1.0))
			if overlap.size.x > 0.5 and overlap.size.y > 0.5 and overlap.get_area() > 12.0:
				return "PT6_2_FAIL label overlap plot%d vs plot%d area=%.1f" % [i, j, overlap.get_area()]
	return ""


func _rebuild_plots() -> void:
	var doomed: Array = field.get_children()
	for child in doomed:
		if str(child.name) == "FarmBackground":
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
	var hero := CutoutRig.new()
	hero.name = "HeroRig"
	field.add_child(hero)
	if _farm_bg != null and is_instance_valid(_farm_bg):
		field.move_child(_farm_bg, 0)
	var built := hero.build()
	if built == "":
		hero.play_idle()


func _place_farm_plate() -> void:
	if _farm_bg == null or field == null or not is_instance_valid(_farm_bg):
		return
	_farm_bg.z_index = 1
	_farm_bg.show_behind_parent = false
	var bleed := FARM_PLATE_BLEED
	_farm_bg.position = Vector2(-bleed, -bleed)
	_farm_bg.size = field.size + Vector2(bleed * 2.0, bleed * 2.0)
	_farm_bg.visible = _farm_bg.texture != null


func _sync_plot_visuals(scale: float) -> void:
	if catalog == null or state == null or settings == null:
		return
	var motion := not settings.reduced_flashing
	for i in plot_nodes.size():
		var plot: Dictionary = state.plots[i]
		var crop: Dictionary = catalog.crops[str(plot.crop_id)]
		var grow := Farm.grow_duration(catalog, state, str(plot.crop_id))
		var node := plot_nodes[i] as PlotView
		node.apply_font(_font_px(), _longest_name(), scale)
		node.show_plot(
			str(crop.name),
			float(plot.elapsed),
			grow,
			Farm.is_ready(catalog, state, i),
			RarityColors.color_for(str(crop.get("rarity", "common")), settings.colorblind),
			motion,
		)


func _on_plot(index: int) -> void:
	collect_plot.emit(index)


func _font_px() -> int:
	var px := get_theme_default_font_size()
	if px < 1:
		return 28
	return px


func _longest_name() -> String:
	var best := ""
	if catalog == null:
		return best
	for crop_id in catalog.crop_order:
		var crop_name := str(catalog.crops[crop_id].name)
		if crop_name.length() > best.length():
			best = crop_name
	return best


func _to_local(point: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * point


func _spawn_number(index: int, gain: Gain, mode: String, motion: bool) -> void:
	if gain == null or index < 0 or index >= plot_nodes.size():
		return
	var stack := VBoxContainer.new()
	stack.name = "HarvestPopup"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.z_index = 100
	stack.add_theme_constant_override("separation", 0)
	if gain.brains > 0.0:
		stack.add_child(_gain_label("+%s brains" % BigNumber.format(gain.brains, mode), Color("e17d86")))
	if gain.coins > 0.0:
		stack.add_child(_gain_label("+%s coins" % BigNumber.format(gain.coins, mode), Color("ffe14d")))
	if stack.get_child_count() == 0:
		return
	var plot := plot_nodes[index] as Control
	add_child(stack)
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
	var top_left := tile.position + Vector2(tile.size.x * 0.5 - bounds.x * 0.5, -48.0)
	var bottom := top_left.y + bounds.y
	for node in find_children("CropName", "Label", true, false):
		var label := node as Control
		if label == null or not label.is_visible_in_tree():
			continue
		var name_rect := label.get_global_rect()
		if top_left.x + bounds.x <= name_rect.position.x or top_left.x >= name_rect.end.x:
			continue
		var cap := name_rect.position.y - 4.0
		if bottom > cap:
			bottom = cap
	top_left.y = bottom - bounds.y
	return _to_local(top_left)


func _gain_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("150801"))
	label.add_theme_constant_override("outline_size", 4)
	return label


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
	sprite.position = _to_local(plot.get_global_rect().get_center()) - sprite.size * 0.5
	add_child(sprite)
	var goal: Vector2 = _to_local(target.get_global_rect().get_center()) - sprite.size * 0.5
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
	return minf(fallback, view_w - 20.0)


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
	for id in catalog.upgrade_order:
		var upgrade: Dictionary = catalog.upgrades[id]
		var level_n := Farm.level(state, id)
		var row := HBoxContainer.new()
		row.name = "Upgrade_%s" % id
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 0)
		row.custom_minimum_size = Vector2(list_w, SHOP_ROW)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.tooltip_text = ""
		var badge := InfoPanel.badge(load(str(UPGRADE_ICONS.get(id, UPGRADE_ICONS["extra_plot"]))) as Texture2D, "ShopIcon")
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var upgrade_id := str(id)
		InfoPanel.bind(badge, self, info_panel, func() -> String:
			return UpgradeInfo.shop(catalog, state, catalog.upgrades[upgrade_id])
		)
		row.add_child(badge)
		row.add_child(_shop_gap(SHOP_GAP))
		var text_w := list_w - SHOP_BADGE - SHOP_GAP - SHOP_PRICE_W - SHOP_PAD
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
		var ratio := 1.0
		if price > 0.0:
			var purse := str(upgrade.currency)
			var have := state.brains if purse == "brains" else state.coins
			ratio = clampf(have / price, 0.0, 1.0)
		text_col.add_child(_shop_afford_bar(ratio))
		var button := Button.new()
		button.name = "Buy_%s" % id
		button.theme_type_variation = &"ShopPriceButton"
		button.custom_minimum_size = Vector2(SHOP_PRICE_W, SHOP_PRICE_H)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if price < 0.0:
			button.text = "Maxed"
			button.disabled = true
		else:
			var currency := str(upgrade.currency)
			button.text = BigNumber.format_shop(price, settings.number_format)
			button.icon = _trimmed_icon(BRAIN_TEX) if currency == "brains" else coin_glyph()
			button.expand_icon = true
		button.disabled = price < 0.0 or not Farm.can_buy(catalog, state, id)
		button.tooltip_text = ""
		if settings.hold_to_confirm:
			button.button_down.connect(_hold_start.bind(id))
			button.button_up.connect(_hold_cancel)
		else:
			button.pressed.connect(_on_buy.bind(id))
		row.add_child(button)
		row.add_child(_shop_gap(SHOP_PAD))
		shop_box.add_child(row)
		row.name = "Upgrade_%s" % str(id)
		_fit_price_button(button)
		button.custom_minimum_size = Vector2(SHOP_PRICE_W, SHOP_PRICE_H)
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
	ShellTheme.paint(button, "price")
	ShellTheme.keep_icon_colors(button, 0.6)


func _shop_gap(width: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(width, 1)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


func _shop_afford_bar(ratio: float) -> Control:
	var bar := Control.new()
	bar.name = "ShopAffordBar"
	bar.custom_minimum_size = Vector2(0, 4)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := ColorRect.new()
	bg.name = "Track"
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.color = Color("53381a")
	bar.add_child(bg)
	var fg := ColorRect.new()
	fg.name = "Fill"
	fg.color = Color("ffe14d")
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
	var ready := _any_ready()
	var sig := _nav_signature(ready)
	if sig == _nav_sig and _nav_sig != "":
		if ready:
			var cached := _scoop_button_cached()
			if cached != null:
				_pulse_scoop(cached)
				return
		else:
			return
	_nav_sig = sig
	var scoop := find_child("ScoopButton", true, false) as Button
	_scoop_button = scoop
	var raid := find_child("RaidButton", true, false) as Button
	var crew := find_child("CrewButton", true, false) as Button
	var lab := find_child("LabButton", true, false) as Button
	var rebirth := find_child("RebirthButton", true, false) as Button
	var covered := _crew_covers_plots()
	var teaching_scoop := false
	if state != null and not state.tutorial_done:
		var step: Dictionary = Tutorial.current(state)
		teaching_scoop = str(step.get("id", "")) == "scoop_all"
	if scoop != null:
		scoop.visible = not covered or teaching_scoop
	if _scoop_chip != null:
		_scoop_chip.visible = covered and not teaching_scoop
	_paint_scoop(scoop, ready)
	var rebirth_locked := catalog == null or state == null or not Rebirth.preview(catalog, state) >= 1
	_style_nav_button(raid, "raid", "Spend the pile on a town.")
	_style_nav_button(crew, "crew", "Put spuds to work.")
	_style_nav_button(lab, "lab", "Breed a new crop.")
	var rebirth_tip := "Start over and keep a few bonuses."
	if rebirth_locked:
		var minimum := 15000
		if catalog != null and catalog.rules.has("rebirth"):
			minimum = int(catalog.rules.rebirth.get("min_brains", minimum))
		rebirth_tip = "Need %d brains this life." % minimum
	_style_nav_button(rebirth, "rebirth", rebirth_tip)
	_tip(scoop, "Scoop every ripe plot.")
	if _nav_tip != null:
		var fresh := "" if state == null else Tutorial.fresh_tip(state)
		_nav_tip.text = fresh
		_nav_tip.visible = fresh != ""
	_layout_nav()


func _any_ready() -> bool:
	if catalog == null or state == null:
		return false
	for i in state.plots.size():
		if Farm.is_ready(catalog, state, i):
			return true
	return false


func _nav_signature(ready: bool) -> String:
	var parts := PackedStringArray()
	parts.append("1" if ready else "0")
	parts.append("1" if _crew_covers_plots() else "0")
	var teaching := false
	if state != null and not state.tutorial_done:
		var step: Dictionary = Tutorial.current(state)
		teaching = str(step.get("id", "")) == "scoop_all"
	parts.append("1" if teaching else "0")
	parts.append("1" if settings != null and settings.tooltips else "0")
	parts.append(str(_font_px()))
	if field != null:
		parts.append("%.0f" % field.size.x)
		parts.append("%.0f" % field.size.y)
	parts.append("%.0f" % size.x)
	parts.append("%.0f" % size.y)
	if catalog == null or state == null:
		return "|".join(parts)
	for system in ["raid", "crew", "lab", "rebirth"]:
		parts.append("1" if Tutorial.nav_unlocked(state, system) else "0")
		parts.append("1" if Tutorial.badge_due(state, system) else "0")
	var rebirth_open := Rebirth.preview(catalog, state) >= 1
	parts.append("1" if rebirth_open else "0")
	parts.append("1" if state.raid_wait > 0.0 else "0")
	parts.append(Tutorial.fresh_tip(state))
	return "|".join(parts)


func _scoop_button_cached() -> Button:
	if _scoop_button != null and is_instance_valid(_scoop_button):
		return _scoop_button
	_scoop_button = find_child("ScoopButton", true, false) as Button
	return _scoop_button


func _paint_scoop(button: Button, ready: bool) -> void:
	if button == null:
		return
	ShellTheme.paint(button, "primary", "Scoop the ripe ones")
	if ready:
		_pulse_scoop(button)


func _pulse_scoop(button: Button) -> void:
	if button == null:
		return
	var wave := sin(float(Time.get_ticks_msec()) / 1000.0 * TAU) * 0.5 + 0.5
	var glow := Color("ffe14d", 0.55 + 0.45 * wave)
	for state_name in ["normal", "hover", "pressed"]:
		var box := button.get_theme_stylebox(state_name) as StyleBoxFlat
		if box == null:
			continue
		box.border_color = glow
		box.set_border_width_all(2)


func _raid_wait_seconds() -> float:
	return 0.0 if state == null else maxf(0.0, state.raid_wait)


func _paint_tab(button: Button, _which: String, muted: bool, icon: Texture2D, icon_px: int, block_press: bool = true) -> void:
	if button == null:
		return
	button.disabled = muted and block_press
	button.icon = null if muted else icon
	button.expand_icon = button.icon != null
	ShellTheme.paint(button, "nav", button.text, false)
	if button.icon != null:
		button.custom_minimum_size.x += 32.0
	if icon_px > 0 and button.icon != null:
		button.add_theme_constant_override("icon_max_width", icon_px)
		ShellTheme.keep_icon_colors(button, 1.0)
	if muted:
		_mute_nav(button)


func _mute_nav(button: Button) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("3a2a1c")
	box.set_border_width_all(0)
	box.set_corner_radius_all(8)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state_name, box.duplicate())
		button.add_theme_color_override(
			"font_color" if state_name == "normal" else "font_%s_color" % state_name,
			Color("b3a18c")
		)


func _layout_nav() -> void:
	if _bar == null or field == null:
		return
	var field_rect := field.get_global_rect()
	var local := get_global_transform().affine_inverse() * field_rect.position
	var width := _bar.get_combined_minimum_size().x
	var bar_h := 48.0
	_bar.position = Vector2(local.x + maxf(0.0, (field_rect.size.x - width) * 0.5), size.y - NAV_BOTTOM - bar_h)
	_bar.size = Vector2(width, bar_h)
	if _nav_tip != null and _nav_tip.visible:
		_nav_tip.position = Vector2(_bar.position.x, _bar.position.y - 24.0)
		_nav_tip.size = Vector2(width, 20.0)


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
	info_panel.show_at(badge, UpgradeInfo.shop(catalog, state, catalog.upgrades[id]), self)
	move_child(info_panel, get_child_count() - 1)


func _crew_covers_plots() -> bool:
	if catalog == null or state == null:
		return false
	var plots := Farm.plot_count(catalog, state)
	return plots > 0 and Workers.count(state, "harvest") >= plots


func _style_nav_button(button: Button, system: String, tip_unlocked: String) -> void:
	if button == null or catalog == null or state == null:
		return
	button.icon = null
	button.expand_icon = false
	button.custom_minimum_size = Vector2(96, 40)
	if system == "raid":
		button.custom_minimum_size.x += 32.0
	var nav_ok := Tutorial.nav_unlocked(state, system)
	var soft_lock := false
	if system == "rebirth":
		soft_lock = Rebirth.preview(catalog, state) < 1
	# M7: keep nav slots on-screen; lock with muted fill + tooltip until the tutorial unlocks.
	button.visible = true
	if not nav_ok:
		button.disabled = true
		ShellTheme.paint(button, "nav", button.text, false)
		if system == "raid":
			button.icon = _trimmed_icon(FIST_TEX)
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 20)
			ShellTheme.keep_icon_colors(button, 1.0)
		_mute_nav(button)
		_tip(button, Tutorial.nav_lock_reason(catalog, state, system))
		_mark_new(button, false)
		return
	if system == "raid" and state.raid_wait > 0.0:
		var raid_btn := button as RaidNavButton
		if raid_btn != null:
			raid_btn.walk_home_locked = true
			raid_btn.wait_seconds = Callable(self, "_raid_wait_seconds")
			raid_btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
		_paint_tab(button, "raid", true, _trimmed_icon(FIST_TEX), 20, false)
		_tip(button, "")
		_mark_new(button, false)
		return
	# Visible: paint normal nav; optional affordance lock (rebirth needs brains)
	if system == "raid":
		var unlocked_raid := button as RaidNavButton
		if unlocked_raid != null:
			unlocked_raid.walk_home_locked = false
			unlocked_raid.mouse_default_cursor_shape = Control.CURSOR_ARROW
	if soft_lock:
		_paint_tab(button, system, true, null, 0)
	else:
		match system:
			"raid":
				_paint_tab(button, "raid", false, _trimmed_icon(FIST_TEX), 20)
			"crew":
				_paint_tab(button, "crew", false, null, 0)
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
		ShellTheme.style_body(mark, 14, true, Color("ffe14d"))
		button.add_child(mark)
	mark.visible = true
	mark.position = Vector2(maxf(0.0, button.custom_minimum_size.x - 36.0), -8.0)


func _tip(control: Control, text: String) -> void:
	if control == null:
		return
	var enabled := settings != null and settings.tooltips
	control.tooltip_text = text if enabled else ""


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
	if id != "":
		buy_upgrade.emit(id, 1, false)


func _shop_signature() -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append(settings.number_format)
	parts.append(str(settings.tooltips))
	parts.append(str(settings.hold_to_confirm))
	parts.append(BigNumber.format(state.brains, settings.number_format))
	parts.append(BigNumber.format(state.coins, settings.number_format))
	for id in catalog.upgrade_order:
		parts.append(str(Farm.level(state, id)))
		parts.append(str(Farm.can_buy(catalog, state, id)))
	if _shop_batch_option != null:
		parts.append(str(_shop_batch_option.selected))
	return "|".join(parts)
