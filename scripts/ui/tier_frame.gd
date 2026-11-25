extends RefCounted
class_name TierFrame

const OUTLINE_FALLBACK := "#1a120b"
const WELL_FALLBACK := "#3a2a1c"
const SHELF_RIM_PX := 3
const HUD_RING_PX := 2
const PIP_SLOTS := 4
const PIP_SIZE := 7
const SHELF_DRAW := preload("res://scripts/ui/tier_frame_shelf_draw.gd")
const BAND_CROSS := preload("res://scripts/ui/tier_frame_band_cross_draw.gd")
const GOLD_FX := preload("res://scripts/ui/tier_frame_gold_fx.gd")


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


static func dress_shelf_frame(
	frame: Panel,
	crop_id: String,
	colorblind: bool = false,
	unlocked: bool = true,
	settings: GameSettings = null
) -> void:
	if frame == null:
		return
	frame.set_meta("tier_frame_band", CropLadder.band(crop_id) if unlocked else "grey")
	frame.set_meta("tier_frame_locked", not unlocked)
	for child in frame.get_children():
		var tag := str(child.name)
		if tag.begins_with("TierFrame"):
			child.queue_free()
	var clear := StyleBoxFlat.new()
	clear.bg_color = Color(0, 0, 0, 0)
	clear.set_border_width_all(0)
	frame.add_theme_stylebox_override("panel", clear)
	var layer := SHELF_DRAW.new() as TierFrameShelfDraw
	layer.name = "TierFrameShelfDraw"
	frame.add_child(layer)
	frame.move_child(layer, 0)
	layer.apply(crop_id, colorblind, unlocked, settings)
	var style := CropLadder.frame_style(crop_id) if unlocked else {}
	var use_gold_fx := (
		unlocked
		and CropLadder.band(crop_id) == "gold"
		and int(style.get("sparkles", 0)) > 0
		and not bool(style.get("stitched", false))
	)
	frame.clip_contents = not use_gold_fx
	if use_gold_fx:
		var fx: Control = GOLD_FX.new()
		fx.name = "TierFrameGoldFx"
		frame.add_child(fx)
		frame.move_child(fx, frame.get_child_count() - 1)
		fx.apply(crop_id, colorblind, settings)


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
		var on := i < active
		box.bg_color = pip_fill if on else well_color()
		box.border_color = pip_fill if on else pip_fill.darkened(0.35)
		box.set_border_width_all(2 if on else 1)
		box.set_corner_radius_all(1)
		pip.add_theme_stylebox_override("panel", box)
		row.add_child(pip)
	parent.add_child(row)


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
	dress_shelf_frame(mounted, next_id, settings != null and settings.colorblind, true, settings)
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
	if host == null:
		return
	var target := host.find_child("UpgradeFarmPortrait", true, false) as Control
	if target == null:
		return
	var ring := rim_for_crop(crop_id, false)
	if not motion:
		return
	var draw := BAND_CROSS.new()
	draw.name = "BandCrossSparkle"
	draw.ring = ring
	draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draw.set_deferred("size", target.size)
	target.add_child(draw)
	var tween := host.create_tween()
	tween.tween_property(draw, "strength", 0.15, 0.22)
	tween.tween_property(draw, "strength", 1.0, 0.18)
	tween.tween_property(draw, "strength", 0.0, 0.62)
	tween.tween_callback(draw.queue_free)