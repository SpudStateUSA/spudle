extends Control
class_name FarmView

signal collect_plot(index: int)
signal buy_upgrade(id: String)
signal scoop_requested
signal raid_requested
signal crew_requested
signal rebirth_requested
signal settings_requested

const PLOT_SCENE := preload("res://scenes/plot.tscn")
const BRAIN_TEX := preload("res://assets/ui/icons/glyph_brain.png")
const COIN_TEX := preload("res://assets/ui/icons/glyph_coin.png")
const SEED_TEX := preload("res://assets/ui/icons/glyph_seed.png")
const GEAR_TEX := preload("res://assets/ui/icons/icon_gear.png")
const PILL_TEX := preload("res://assets/ui/controls/resource_pill.png")
const FIST_TEX := preload("res://assets/ui/icons/glyph_fist_battle.png")
const LOGO_TEX := preload("res://assets/ui/logo/logo_title.png")
const SHOP_FADE := 24.0
const SHOP_ROW := 88.0
const SHOP_ROW_GAP := 8.0
const SHOP_PANEL_W := 480.0
const SHOP_PAD := 16.0
const SHOP_SCROLLBAR := 16.0
const SHOP_PRICE_W := 128.0
const SHOP_PRICE_H := 56.0
static var _coin_glyph: Texture2D
const SHOP_BADGE := 48.0
const SHOP_GAP := 8.0
const SCOOP_W := 320.0
const TAB_W := 220.0
const NAV_GAP := 16.0
const NAV_BOTTOM := 48.0


static func shop_inner_width() -> float:
	# 480 panel − ShopPanel padding − shop column padding − vertical scrollbar
	return SHOP_PANEL_W - (SHOP_PAD * 4.0) - SHOP_SCROLLBAR


static func shop_text_width() -> float:
	return shop_inner_width() - SHOP_BADGE - SHOP_GAP - SHOP_PRICE_W - SHOP_PAD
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
var status_label: Label
var shop_box: VBoxContainer
var _shop_host: Control
var _shop_scroll: ScrollContainer
var _shop_fade: TextureRect
var field: Control
var shake_inner: Control
var _bar: HBoxContainer
var _nav_selected := ""
var _lock_tex: Texture2D
var brain_icon: TextureRect
var coin_icon: TextureRect
var _numbers: Array[Control] = []
var _flights := 0

const COLS := 4
var _shop_sig := ""
var _plot_sig := -1
var _hold_id := ""
var _hold: Timer


func setup(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	_build()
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
	var motion := not settings.reduced_flashing
	for i in plot_nodes.size():
		var plot: Dictionary = state.plots[i]
		var crop: Dictionary = catalog.crops[str(plot.crop_id)]
		var grow := Farm.grow_duration(catalog, state, str(plot.crop_id))
		var node := plot_nodes[i] as PlotView
		node.apply_font(_font_px(), _longest_name())
		node.show_plot(
			str(crop.name),
			float(plot.elapsed),
			grow,
			Farm.is_ready(catalog, state, i),
			RarityColors.color_for(str(crop.get("rarity", "common")), settings.colorblind),
			motion,
		)
	_layout_iso()
	_rebuild_shop()
	_style_nav()


func _build() -> void:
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
	logo.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(640, 156)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	titles.add_child(logo)
	var title := Label.new()
	title.name = "Title"
	title.text = GameTitle.NAME
	title.visible = false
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
	counts.add_child(_hud_icon("EyeIcon", SEED_TEX))
	eye_count = _hud_count("EyeCount", Color("f8efda"))
	counts.add_child(eye_count)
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
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.resized.connect(_layout_iso)
	field.resized.connect(_layout_nav)
	shake_inner.add_child(field)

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
	_bar.add_theme_constant_override("separation", int(NAV_GAP))
	add_child(_bar)
	var scoop := Button.new()
	scoop.name = "ScoopButton"
	scoop.text = "Scoop the ripe ones"
	scoop.pressed.connect(func() -> void: scoop_requested.emit())
	_bar.add_child(scoop)
	var raid := Button.new()
	raid.name = "RaidButton"
	raid.text = "Raid"
	raid.icon = FIST_TEX
	raid.expand_icon = true
	raid.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	raid.add_theme_constant_override("icon_max_width", 24)
	raid.add_theme_constant_override("h_separation", 8)
	raid.pressed.connect(func() -> void: raid_requested.emit())
	_bar.add_child(raid)
	var crew := Button.new()
	crew.name = "CrewButton"
	crew.text = "Crew"
	crew.pressed.connect(func() -> void: crew_requested.emit())
	_bar.add_child(crew)
	var rebirth := Button.new()
	rebirth.name = "RebirthButton"
	rebirth.text = "Rebirth"
	rebirth.pressed.connect(func() -> void: rebirth_requested.emit())
	_bar.add_child(rebirth)
	_style_nav()
	var settings_button := Button.new()
	settings_button.name = "SettingsButton"
	settings_button.text = ""
	settings_button.flat = true
	settings_button.icon = GEAR_TEX
	settings_button.expand_icon = true
	settings_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_button.custom_minimum_size = Vector2(64, 64)
	settings_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings_button.offset_left = -88
	settings_button.offset_top = 24
	settings_button.offset_right = -24
	settings_button.offset_bottom = 88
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
	var origin := Vector2(24.0, 260.0)
	if field.size.x > span.x + 80.0:
		origin.x = (field.size.x - span.x) * 0.5
	var bottom := span.y - foot.y + plot_size.y
	if origin.y + bottom > field.size.y - 8.0:
		origin.y = maxf(foot.y, field.size.y - bottom - 8.0)
	for i in plot_nodes.size():
		var node := plot_nodes[i] as Control
		node.custom_minimum_size = plot_size
		node.size = plot_size
		var col := i % COLS
		var row := int(float(i) / float(COLS))
		node.position = spots[i] - min_p + origin - foot
		node.z_index = row * 10 + col
	var hero := field.get_node_or_null("HeroRig") as Node2D
	if hero != null:
		hero.scale = Vector2(0.42, 0.42)
		var canvas := get_viewport().get_visible_rect().size
		hero.position = ShellLayout.hero(canvas, field.size)
		hero.z_index = 40


func _rebuild_plots() -> void:
	var doomed: Array = field.get_children()
	for child in doomed:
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
	var built := hero.build()
	if built == "":
		hero.play_idle()
	_layout_iso()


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
	_shop_sig = layout_key
	for child in shop_box.get_children():
		child.queue_free()
	if shop_box != null:
		shop_box.custom_minimum_size.x = list_w
	var text_w := list_w - SHOP_BADGE - SHOP_GAP - SHOP_PRICE_W - SHOP_PAD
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
		row.tooltip_text = str(upgrade.description) if settings.tooltips else ""
		var slot := Control.new()
		slot.name = "ShopIcon"
		slot.custom_minimum_size = Vector2(SHOP_BADGE, SHOP_BADGE)
		slot.size = slot.custom_minimum_size
		slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(slot)
		var badge := TextureRect.new()
		badge.set_anchors_preset(Control.PRESET_FULL_RECT)
		badge.offset_left = 0
		badge.offset_top = 0
		badge.offset_right = 0
		badge.offset_bottom = 0
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		badge.texture = load(str(UPGRADE_ICONS.get(id, UPGRADE_ICONS["extra_plot"]))) as Texture2D
		slot.add_child(badge)
		row.add_child(_shop_gap(SHOP_GAP))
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
		var name := Label.new()
		name.theme_type_variation = &"ShopTitleLine"
		name.text = str(upgrade.name)
		name.autowrap_mode = TextServer.AUTOWRAP_OFF
		name.clip_text = false
		name.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ShellTheme.style_sized(name, 22, ShellTheme.INK, true)
		title_row.add_child(name)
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
			button.text = BigNumber.format(price, settings.number_format)
			button.icon = BRAIN_TEX if currency == "brains" else coin_glyph()
			button.expand_icon = true
		button.disabled = price < 0.0 or not Farm.can_buy(catalog, state, id)
		button.tooltip_text = row.tooltip_text
		if settings.hold_to_confirm:
			button.button_down.connect(_hold_start.bind(id))
			button.button_up.connect(_hold_cancel)
		else:
			button.pressed.connect(_on_buy.bind(id))
		row.add_child(button)
		row.add_child(_shop_gap(SHOP_PAD))
		shop_box.add_child(row)
		_fit_price_button(button)


static func coin_glyph() -> Texture2D:
	if _coin_glyph != null:
		return _coin_glyph
	var image := COIN_TEX.get_image()
	if image == null:
		_coin_glyph = COIN_TEX
		return _coin_glyph
	var used := image.get_used_rect()
	if used.size.x < 1 or used.size.y < 1 or used.size == image.get_size():
		_coin_glyph = COIN_TEX
		return _coin_glyph
	var atlas := AtlasTexture.new()
	atlas.atlas = COIN_TEX
	atlas.region = Rect2(used)
	_coin_glyph = atlas
	return _coin_glyph


func _fit_price_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(SHOP_PRICE_W, SHOP_PRICE_H)
	button.size = Vector2(SHOP_PRICE_W, SHOP_PRICE_H)
	button.add_theme_constant_override("icon_max_width", 24)
	button.add_theme_constant_override("h_separation", 8)
	button.expand_icon = true
	var icon_ink := Color(1, 1, 1, 1)
	for icon_color in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color", "icon_disabled_color"]:
		button.add_theme_color_override(icon_color, icon_ink)
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = ShellTheme.PRICE_FACE
		box.set_corner_radius_all(12)
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		box.content_margin_left = 10
		box.content_margin_right = 10
		button.add_theme_stylebox_override(state_name, box)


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
	var scoop := find_child("ScoopButton", true, false) as Button
	var raid := find_child("RaidButton", true, false) as Button
	var crew := find_child("CrewButton", true, false) as Button
	var rebirth := find_child("RebirthButton", true, false) as Button
	var ready := _any_ready()
	_paint_scoop(scoop, ready)
	_paint_tab(raid, "raid", false, FIST_TEX, 24)
	_paint_tab(crew, "crew", false, null, 0)
	var locked := catalog != null and state != null and Rebirth.preview(catalog, state) < 1
	var show_lock := locked and _nav_selected != "rebirth"
	_paint_tab(rebirth, "rebirth", locked, _lock_icon() if show_lock else null, 20)
	if locked and rebirth != null:
		var minimum := 15000
		if catalog.rules.has("rebirth"):
			minimum = int(catalog.rules.rebirth.get("min_brains", minimum))
		rebirth.tooltip_text = "Need %d brains this life." % minimum
	elif rebirth != null:
		rebirth.tooltip_text = ""
	_layout_nav()


func _any_ready() -> bool:
	if catalog == null or state == null:
		return false
	for i in state.plots.size():
		if Farm.is_ready(catalog, state, i):
			return true
	return false


func _paint_scoop(button: Button, ready: bool) -> void:
	if button == null:
		return
	button.custom_minimum_size = Vector2(SCOOP_W, float(ShellTheme.KIT_HEIGHT))
	button.size = button.custom_minimum_size
	var fill := Color("426e20")
	var wave := sin(float(Time.get_ticks_msec()) / 1000.0 * TAU) * 0.5 + 0.5
	var glow := Color("ffe14d", 0.55 + 0.45 * wave)
	_paint_face(button, 28, Color("f8efda"), fill, ready, glow, false)


func _paint_tab(button: Button, which: String, locked: bool, icon: Texture2D, icon_px: int) -> void:
	if button == null:
		return
	button.custom_minimum_size = Vector2(TAB_W, float(ShellTheme.KIT_HEIGHT))
	button.size = button.custom_minimum_size
	button.icon = icon
	button.expand_icon = icon != null
	if icon_px > 0:
		button.add_theme_constant_override("icon_max_width", icon_px)
	var selected := _nav_selected == which
	var label := Color("150801") if selected or locked else Color("f8efda")
	var fill := Color("6b4424")
	if selected:
		fill = Color("f8efda")
	elif locked:
		fill = Color("8a7f6c")
	var lip := Color("ffe14d") if selected else Color(0, 0, 0, 0)
	_paint_face(button, 24, label, fill, selected, lip, selected or locked)
	if selected:
		for state_name in ["normal", "hover", "pressed", "focus"]:
			var box := button.get_theme_stylebox(state_name) as StyleBoxFlat
			if box == null:
				continue
			box.set_border_width_all(4)
			box.border_color = Color("ffe14d")


func _paint_face(button: Button, px: int, label: Color, fill: Color, edged: bool, edge: Color, locked: bool) -> void:
	var font := load(ShellTheme.FONT_PATH) as Font
	if font != null:
		button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", px)
	button.add_theme_constant_override("outline_size", 0)
	var hover := ShellTheme.lift_lstar(fill, 1.08)
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		var face := fill
		if not locked and (state_name == "hover" or state_name == "focus"):
			face = hover
		if state_name == "pressed" and not locked:
			face = fill
		box.bg_color = face
		box.set_corner_radius_all(16)
		box.content_margin_left = float(ShellTheme.SIDE)
		box.content_margin_right = float(ShellTheme.SIDE)
		if state_name == "pressed":
			box.content_margin_top = float(ShellTheme.PRESSED_TOP)
			box.content_margin_bottom = float(ShellTheme.PRESSED_BOTTOM)
		else:
			box.content_margin_top = float(ShellTheme.FACE_TOP)
			box.content_margin_bottom = float(ShellTheme.FACE_BOTTOM)
		if edged and state_name != "disabled":
			box.set_border_width_all(2)
			box.border_color = edge
		button.add_theme_stylebox_override(state_name, box)
		button.add_theme_color_override(_font_color_name(state_name), label)


func _font_color_name(state_name: String) -> String:
	if state_name == "normal":
		return "font_color"
	return "font_%s_color" % state_name


func _layout_nav() -> void:
	if _bar == null or field == null:
		return
	var field_rect := field.get_global_rect()
	var local := get_global_transform().affine_inverse() * field_rect.position
	var width := SCOOP_W + NAV_GAP + TAB_W * 3.0 + NAV_GAP * 2.0
	_bar.position = Vector2(local.x, size.y - NAV_BOTTOM - float(ShellTheme.KIT_HEIGHT))
	_bar.size = Vector2(maxf(field_rect.size.x, width), float(ShellTheme.KIT_HEIGHT))


func _lock_icon() -> Texture2D:
	if _lock_tex != null:
		return _lock_tex
	var image := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var ink := Color("150801")
	for y in range(8, 18):
		for x in range(4, 16):
			image.set_pixel(x, y, ink)
	for y in range(3, 10):
		image.set_pixel(6, y, ink)
		image.set_pixel(7, y, ink)
		image.set_pixel(12, y, ink)
		image.set_pixel(13, y, ink)
	for x in range(6, 14):
		image.set_pixel(x, 3, ink)
		image.set_pixel(x, 4, ink)
	_lock_tex = ImageTexture.create_from_image(image)
	return _lock_tex


func _on_buy(id: String) -> void:
	buy_upgrade.emit(id)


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
		buy_upgrade.emit(id)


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
	return "|".join(parts)
