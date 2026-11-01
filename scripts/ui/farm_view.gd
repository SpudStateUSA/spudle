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
const BRAIN_TEX := preload("res://assets/placeholders/brain.png")
const COIN_TEX := preload("res://assets/placeholders/coin.png")

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var plot_nodes: Array = []
var money_label: Label
var status_label: Label
var shop_box: VBoxContainer
var field: Control
var shake_inner: Control
var brain_icon: TextureRect
var _numbers: Array[Label] = []
var _flights := 0

const COLS := 4
var _shop_sig := ""
var _plot_sig := -1
var _frames: Dictionary = {}
var _hold_id := ""
var _hold: Timer


func setup(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	_load_frames()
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
		_spawn_number(index, Gain.parsed(row).line(mode), motion)
		if not motion:
			continue
		if float(row.get("brains", 0.0)) > 0.0:
			_fly(index, BRAIN_TEX, brain_icon)
		if float(row.get("coins", 0.0)) > 0.0:
			_fly(index, COIN_TEX, money_label)
	shake(GameSettings.allows_shake(scoop_settings))
	if motion and _flights == 0:
		punch_wallet()


func punch_wallet() -> void:
	if money_label == null or not GameSettings.allows_motion(settings):
		return
	if money_label.has_meta("punch"):
		var old: Variant = money_label.get_meta("punch")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	money_label.pivot_offset = money_label.size * 0.5
	money_label.scale = Vector2.ONE
	var tween := create_tween()
	money_label.set_meta("punch", tween)
	tween.tween_property(money_label, "scale", Vector2(1.08, 1.08), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(money_label, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func refresh() -> void:
	if catalog == null or state == null or settings == null:
		return
	money_label.text = "Brains %s    Coins %s    Eyes %d" % [
		BigNumber.format(state.brains, settings.number_format),
		BigNumber.format(state.coins, settings.number_format),
		state.eyes,
	]
	var count := Farm.plot_count(catalog, state)
	if count != _plot_sig:
		_rebuild_plots()
	var motion := not settings.reduced_flashing
	for i in plot_nodes.size():
		var plot: Dictionary = state.plots[i]
		var crop: Dictionary = catalog.crops[str(plot.crop_id)]
		var grow := Farm.grow_duration(catalog, state, str(plot.crop_id))
		var node := plot_nodes[i] as PlotView
		node.show_plot(
			str(crop.name),
			_frames.get(str(plot.crop_id)) as SpriteFrames,
			float(plot.elapsed),
			grow,
			Farm.is_ready(catalog, state, i),
			RarityColors.color_for(str(crop.get("rarity", "common")), settings.colorblind),
			motion,
		)
		node.apply_font(_font_px(), _longest_name())
	_layout_iso()
	var sig := _shop_signature()
	if sig != _shop_sig:
		_shop_sig = sig
		_rebuild_shop()


func _load_frames() -> void:
	for row in catalog.zombie_types:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if AnimLibrary.validate(row) != "":
			continue
		_frames[str(row.get("id", ""))] = AnimLibrary.build(row)


func _build() -> void:
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = Color("1c1814")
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
	var title := Label.new()
	title.name = "Title"
	title.text = GameTitle.NAME
	title.add_theme_color_override("font_color", Color("f0e2c8"))
	titles.add_child(title)
	var flavor := Label.new()
	flavor.name = "Flavor"
	flavor.text = "The soil kept the potatoes. It did not keep them still."
	flavor.add_theme_color_override("font_color", Color("b3a18c"))
	titles.add_child(flavor)
	brain_icon = TextureRect.new()
	brain_icon.name = "BrainIcon"
	brain_icon.texture = load("res://assets/placeholders/brain.png")
	brain_icon.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	brain_icon.custom_minimum_size = Vector2(48, 48)
	brain_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	brain_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(brain_icon)
	money_label = Label.new()
	money_label.name = "Wallet"
	money_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	money_label.clip_text = false
	money_label.add_theme_color_override("font_color", Color("f0e2c8"))
	top.add_child(money_label)
	var settings_button := Button.new()
	settings_button.name = "SettingsButton"
	settings_button.text = "Settings"
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	top.add_child(settings_button)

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
	shake_inner.add_child(field)

	var shop_panel := Panel.new()
	shop_panel.name = "ShopPanel"
	shop_panel.custom_minimum_size = Vector2(460, 0)
	shop_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("2c261f")
	panel_style.set_border_width_all(1)
	panel_style.border_color = Color("3d342c")
	panel_style.content_margin_left = 8
	panel_style.content_margin_right = 8
	panel_style.content_margin_top = 6
	panel_style.content_margin_bottom = 6
	shop_panel.add_theme_stylebox_override("panel", panel_style)
	shake_inner.add_child(shop_panel)
	var shop_col := VBoxContainer.new()
	shop_col.set_anchors_preset(PRESET_FULL_RECT)
	shop_panel.add_child(shop_col)
	var shop_title := Label.new()
	shop_title.name = "ShopTitle"
	shop_title.text = "Questionable improvements"
	shop_title.add_theme_color_override("font_color", Color("f0e2c8"))
	shop_col.add_child(shop_title)
	var scroll := ScrollContainer.new()
	scroll.name = "ShopScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_col.add_child(scroll)
	shop_box = VBoxContainer.new()
	shop_box.name = "ShopList"
	shop_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_box.add_theme_constant_override("separation", 6)
	scroll.add_child(shop_box)

	var bottom := HBoxContainer.new()
	bottom.name = "BottomBar"
	column.add_child(bottom)
	var scoop := Button.new()
	scoop.name = "ScoopButton"
	scoop.text = "Scoop the ripe ones"
	scoop.pressed.connect(func() -> void: scoop_requested.emit())
	bottom.add_child(scoop)
	var raid := Button.new()
	raid.name = "RaidButton"
	raid.text = "Raid the towns"
	raid.pressed.connect(func() -> void: raid_requested.emit())
	bottom.add_child(raid)
	var crew := Button.new()
	crew.name = "CrewButton"
	crew.text = "The crew"
	crew.pressed.connect(func() -> void: crew_requested.emit())
	bottom.add_child(crew)
	var rebirth := Button.new()
	rebirth.name = "RebirthButton"
	rebirth.text = "Rebirth"
	rebirth.pressed.connect(func() -> void: rebirth_requested.emit())
	bottom.add_child(rebirth)
	status_label = Label.new()
	status_label.name = "Status"
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color("b3a18c"))
	status_label.text = FarmHint.line(state)
	bottom.add_child(status_label)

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
	var extra := maxf(0.0, box.y - 36.0)
	var foot := Vector2(140.0, 160.0 + extra)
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


func _spawn_number(index: int, text: String, motion: bool) -> void:
	if text == "" or index < 0 or index >= plot_nodes.size():
		return
	var plot := plot_nodes[index] as Control
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 70
	label.add_theme_color_override("font_color", Color("f0e2c8"))
	label.position = _to_local(plot.get_global_rect().get_center()) + Vector2(-48, -36)
	add_child(label)
	_numbers.append(label)
	while _numbers.size() > 4:
		_retire_number(_numbers[0])
	if not motion:
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			_retire_number(label)
		)
		return
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position", label.position + Vector2(0, -28), 0.45)
	tween.tween_property(label, "modulate:a", 0.0, 0.45)
	tween.chain().tween_callback(func() -> void:
		_retire_number(label)
	)


func _retire_number(label: Label) -> void:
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


func _rebuild_shop() -> void:
	for child in shop_box.get_children():
		child.queue_free()
	for id in catalog.upgrade_order:
		var offer := RowCopy.shop(catalog, state, id, settings.tooltips, settings.number_format)
		var row := VBoxContainer.new()
		row.name = "Upgrade_%s" % id
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.tooltip_text = offer.tip
		var header := Label.new()
		header.text = offer.title
		header.add_theme_color_override("font_color", Color("f0e2c8"))
		row.add_child(header)
		var blurb := Label.new()
		blurb.text = offer.body
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.clip_text = false
		blurb.add_theme_color_override("font_color", Color("b3a18c"))
		row.add_child(blurb)
		var button := Button.new()
		button.name = "Buy_%s" % id
		button.text = offer.button
		button.disabled = offer.disabled
		button.tooltip_text = offer.tip
		if settings.hold_to_confirm:
			button.button_down.connect(_hold_start.bind(id))
			button.button_up.connect(_hold_cancel)
		else:
			button.pressed.connect(_on_buy.bind(id))
		row.add_child(button)
		shop_box.add_child(row)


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
