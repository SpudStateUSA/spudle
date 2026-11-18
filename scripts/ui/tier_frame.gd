extends RefCounted
class_name TierFrame

const OUTLINE_FALLBACK := "#1a120b"
const WELL_FALLBACK := "#3a2a1c"
const SHELF_RIM_PX := 3
const HUD_RING_PX := 2
const PIP_SLOTS := 4
const PIP_SIZE := 6


static func outline_color() -> Color:
	return Color(str(CropLadder.frame_outline_hex()))


static func well_color() -> Color:
	return Color(str(CropLadder.frame_well_hex()))


static func rim_for_crop(crop_id: String, colorblind: bool = false) -> Color:
	var style := CropLadder.frame_style(crop_id)
	var hex := str(style.get("rim", "#b8b2a8"))
	if colorblind:
		return CropLadder.band_color(CropLadder.band(crop_id), true)
	return Color(hex)


static func _outer_stylebox() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = well_color()
	box.border_color = outline_color()
	box.set_border_width_all(3)
	box.set_corner_radius_all(4)
	return box


static func dress_shelf_frame(frame: Panel, crop_id: String, colorblind: bool = false) -> void:
	if frame == null:
		return
	var style := CropLadder.frame_style(crop_id)
	frame.add_theme_stylebox_override("panel", _outer_stylebox())
	frame.set_meta("tier_frame_band", CropLadder.band(crop_id))
	if frame.get_node_or_null("TierFrameRim") == null:
		var rim_ring := Panel.new()
		rim_ring.name = "TierFrameRim"
		rim_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rim_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		rim_ring.offset_left = 3
		rim_ring.offset_top = 3
		rim_ring.offset_right = -3
		rim_ring.offset_bottom = -3
		var rim_box := StyleBoxFlat.new()
		rim_box.bg_color = Color(0, 0, 0, 0)
		rim_box.border_color = rim_for_crop(crop_id, colorblind)
		rim_box.set_border_width_all(SHELF_RIM_PX)
		rim_box.set_corner_radius_all(2)
		rim_ring.add_theme_stylebox_override("panel", rim_box)
		frame.add_child(rim_ring)
		frame.move_child(rim_ring, 0)
	if bool(style.get("burst", false)):
		var burst := TierFrameBurst.new()
		burst.name = "TierFrameBurst"
		burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
		burst.set_anchors_preset(Control.PRESET_FULL_RECT)
		burst.offset_left = 4
		burst.offset_top = 4
		burst.offset_right = -4
		burst.offset_bottom = -4
		var alpha := float(style.get("burst_opacity", 0.25))
		burst.fill = rim_for_crop(crop_id, colorblind)
		burst.fill.a = alpha
		frame.add_child(burst)
		frame.move_child(burst, 0)
	var sparkle_n := int(style.get("sparkles", 0))
	if sparkle_n > 0 and not bool(style.get("stitched", false)):
		for i in sparkle_n:
			var spark := ColorRect.new()
			spark.name = "TierFrameSparkle_%d" % i
			spark.color = rim_for_crop(crop_id, colorblind)
			spark.custom_minimum_size = Vector2(4, 4)
			spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			spark.set_meta("tier_sparkle_slot", i)
			frame.add_child(spark)
		frame.resized.connect(func() -> void: _place_sparkles(frame, sparkle_n))
		_place_sparkles(frame, sparkle_n)
	if bool(style.get("stitched", false)):
		var stitch := TierFrameStitched.new()
		stitch.name = "TierFrameStitched"
		stitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stitch.set_anchors_preset(Control.PRESET_FULL_RECT)
		stitch.rim = rim_for_crop(crop_id, colorblind)
		frame.add_child(stitch)


static func add_pip_row(parent: Control, crop_id: String, colorblind: bool = false) -> void:
	var row := HBoxContainer.new()
	row.name = "TierFramePips_" + crop_id
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var active := CropLadder.pip_in_band(crop_id)
	var pip_fill := rim_for_crop(crop_id, colorblind)
	for i in PIP_SLOTS:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(PIP_SIZE, PIP_SIZE)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = pip_fill if i < active else well_color()
		box.border_color = outline_color()
		box.set_border_width_all(1)
		box.set_corner_radius_all(2)
		pip.add_theme_stylebox_override("panel", box)
		row.add_child(pip)
	parent.add_child(row)


static func _place_sparkles(frame: Control, sparkle_n: int) -> void:
	var margin := 5.0
	for child in frame.get_children():
		if not str(child.name).begins_with("TierFrameSparkle_"):
			continue
		var slot := int(child.get_meta("tier_sparkle_slot", 0))
		match slot:
			0:
				child.position = Vector2(margin, margin)
			1:
				child.position = Vector2(frame.size.x - margin - 4.0, margin)
			_:
				child.position = Vector2(frame.size.x - margin - 4.0, frame.size.y - margin - 4.0)
		child.size = Vector2(4, 4)


static func sync_hud_ring(wrapper: Panel, crop_id: String, colorblind: bool = false) -> void:
	if wrapper == null:
		return
	var wrap := wrapper
	var bust := wrap.get_node_or_null("CropHudBust") as TextureRect
	if bust != null:
		var path := RoleRoster.bust_path(crop_id)
		if path != "" and ResourceLoader.exists(path):
			bust.texture = load(path) as Texture2D
	var box := wrap.get_theme_stylebox("panel") as StyleBoxFlat
	if box == null:
		box = StyleBoxFlat.new()
		box.bg_color = Color(0, 0, 0, 0)
	box.border_color = rim_for_crop(crop_id, colorblind)
	box.set_border_width_all(HUD_RING_PX)
	box.set_corner_radius_all(4)
	wrap.add_theme_stylebox_override("panel", box)


static func ensure_hud_ring(parent: HBoxContainer, crop_id: String, colorblind: bool = false) -> Panel:
	var wrap := parent.get_node_or_null("CropHudWrap") as Panel
	if wrap != null:
		sync_hud_ring(wrap, crop_id, colorblind)
		return wrap
	wrap = Panel.new()
	wrap.name = "CropHudWrap"
	wrap.custom_minimum_size = Vector2(36, 36)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(wrap)
	parent.move_child(wrap, 0)
	var bust := TextureRect.new()
	bust.name = "CropHudBust"
	bust.set_anchors_preset(Control.PRESET_FULL_RECT)
	bust.offset_left = HUD_RING_PX + 2
	bust.offset_top = HUD_RING_PX + 2
	bust.offset_right = -(HUD_RING_PX + 2)
	bust.offset_bottom = -(HUD_RING_PX + 2)
	bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bust)
	sync_hud_ring(wrap, crop_id, colorblind)
	return wrap


static func wrap_harvest_values(stack: VBoxContainer, crop_id: String, colorblind: bool = false) -> void:
	if stack == null:
		return
	var panel := PanelContainer.new()
	panel.name = "HarvestValueChip"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.72)
	box.border_color = rim_for_crop(crop_id, colorblind)
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", box)
	var labels: Array[Control] = []
	for child in stack.get_children():
		if child is Label:
			labels.append(child)
	if labels.is_empty():
		return
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label in labels:
		stack.remove_child(label)
		inner.add_child(label)
	panel.add_child(inner)
	var bust := stack.find_child("HarvestBust", true, false)
	if bust != null:
		stack.move_child(bust, 0)
	stack.add_child(panel)


static func upgrade_button_label(state: FarmState, ready: bool, mode: String) -> String:
	var next_name := CropLadder.display_name(CropLadder.crop_id_for(state.farm_tier_index + 1))
	var base := "Upgrade farm to %s  (5×)" % next_name
	if ready:
		return base
	var goal := CropLadder.upgrade_goal(state.farm_tier_index + 1)
	var have := LogMoney.parse(state.farm_value)
	return "%s — %s / %s" % [base, BigNumber.format_shop(have, mode), BigNumber.format_shop(goal, mode)]


static func build_upgrade_row(
	parent: VBoxContainer,
	catalog: Catalog,
	state: FarmState,
	settings: GameSettings,
	list_w: float,
	ready: bool,
	on_press: Callable
) -> Control:
	var next_id := CropLadder.crop_id_for(state.farm_tier_index + 1)
	var mode := settings.number_format if settings != null else "short"
	var row := HBoxContainer.new()
	row.name = "UpgradeFarmRow"
	row.custom_minimum_size = Vector2(list_w, 56)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var holder := Control.new()
	holder.name = "UpgradeFarmPortrait"
	holder.custom_minimum_size = Vector2(48, 48)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mounted := RosterPortrait.mount_frame(holder, RosterPortrait.texture(catalog, next_id), next_id, 48, true, true)
	dress_shelf_frame(mounted, next_id, settings != null and settings.colorblind)
	parent.add_child(row)
	row.add_child(holder)
	var climb := Button.new()
	climb.name = "UpgradeFarmButton"
	climb.text = upgrade_button_label(state, ready, mode)
	climb.disabled = not ready
	climb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	climb.custom_minimum_size = Vector2(list_w - 58.0, 48)
	var tier := "primary" if ready else "row_locked"
	ShellTheme.paint(climb, tier, climb.text, not ready)
	if ready:
		climb.pressed.connect(on_press)
	row.add_child(climb)
	return row


static func play_band_cross_sparkle(host: Control, crop_id: String, motion: bool) -> void:
	if host == null or not motion:
		return
	var target := host.find_child("UpgradeFarmPortrait", true, false) as Control
	if target == null:
		return
	var flash := ColorRect.new()
	flash.name = "BandCrossSparkle"
	flash.color = rim_for_crop(crop_id, false)
	flash.color.a = 0.55
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	target.add_child(flash)
	var tween := host.create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.9)
	tween.tween_callback(flash.queue_free)