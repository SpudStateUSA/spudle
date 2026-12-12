extends RefCounted
class_name ShellLayout

const TILE := 192.0
const FRAME := 256.0
const GAP := 8.0
const BAR := 8.0
const NAME_WIDTH := 192.0
const BASE_BAND := 36.0
const BASE_FONT := 28.0
const DESIGN := Vector2(1920, 1080)
const ISO_ROW_DEG := 28.0
# Opaque soil in plot_empty.png frame 0. The mound is the lower half of the 256 sheet.
const DIAMOND_LEFT := 7.0
const DIAMOND_RIGHT := 249.0
const DIAMOND_TOP := 122.0
const DIAMOND_BOTTOM := 249.0


static func name_box(font_px: int, _sample: String) -> Vector2:
	var line_h := int(ceil(float(font_px) * BASE_BAND / BASE_FONT))
	return Vector2(NAME_WIDTH, float(line_h))


static func potato_scale() -> float:
	return TILE / FRAME


static func diamond_size() -> Vector2:
	var scale := potato_scale()
	return Vector2((DIAMOND_RIGHT - DIAMOND_LEFT) * scale, (DIAMOND_BOTTOM - DIAMOND_TOP) * scale)


static func diamond_offset() -> Vector2:
	var tex_y := (DIAMOND_TOP + DIAMOND_BOTTOM) * 0.5
	return Vector2(0.0, FRAME * 0.5 - tex_y)


static func mound_box() -> Vector2:
	return Vector2(TILE, 0.0)


static func plot_size(box: Vector2) -> Vector2:
	return Vector2(TILE, box.y + GAP + diamond_size().y)


static func mound_size() -> Vector2:
	return plot_size(mound_box())


static func plot_anchor(box: Vector2) -> Vector2:
	var top := box.y + GAP
	return Vector2(TILE * 0.5, top + diamond_size().y * 0.5)


static func mound_anchor() -> Vector2:
	return plot_anchor(mound_box())


static func diamond_contains(point: Vector2, center: Vector2, half: Vector2) -> bool:
	if half.x <= 0.0 or half.y <= 0.0:
		return false
	return absf(point.x - center.x) / half.x + absf(point.y - center.y) / half.y <= 1.0


static func iso_row_angle_deg(step: Vector2) -> float:
	if step.x <= 0.0:
		return 0.0
	return rad_to_deg(atan2(step.y, step.x))


static func pitch(box: Vector2) -> Vector2:
	var diamond := diamond_size()
	# Row spacing follows the soil diamond (~28°); crop names sit in the band above and
	# toggle on hover/focus so they must not inflate the iso step.
	var span := maxf(diamond.x, box.x + 16.0)
	var step_y := span * tan(deg_to_rad(ISO_ROW_DEG))
	return Vector2(span, step_y)


static func hero(canvas: Vector2, field_size: Vector2) -> Vector2:
	# The shop width stays fixed, so half the extra canvas width is the plot shift.
	# Extra height is removed so a taller canvas does not drop the hero any further.
	var extra_x := maxf(0.0, canvas.x - DESIGN.x)
	var extra_y := maxf(0.0, canvas.y - DESIGN.y)
	var y := field_size.y - 36.0 - extra_y
	if y < 48.0:
		y = 48.0
	return Vector2(48.0 + extra_x * 0.5, y)


static func reading_width(font_px: int) -> float:
	return clampf(float(font_px) * 18.0, 480.0, 760.0)


static func dialog_margin(font_px: int) -> int:
	return maxi(11, int(round(16.0 * float(font_px) / BASE_FONT)))


const PANEL_WOOD_INSET := 40.0


static func panel_wood_inner_rect(panel: Panel) -> Rect2:
	if panel == null:
		return Rect2()
	var g := panel.get_global_rect()
	return Rect2(
		g.position + Vector2(PANEL_WOOD_INSET, PANEL_WOOD_INSET),
		g.size - Vector2(PANEL_WOOD_INSET * 2.0, PANEL_WOOD_INSET * 2.0)
	)


static func panel_frame_inner_rect(panel: Panel) -> Rect2:
	return panel_wood_inner_rect(panel)


static func dialog_content_width(outer_width: float, font_px: int, panel_style: StyleBox) -> float:
	var pad := dialog_margin(font_px)
	var inset := 0.0
	if panel_style != null:
		inset = panel_style.content_margin_left + panel_style.content_margin_right
	return maxf(0.0, outer_width - inset - float(pad) * 2.0)


static func center_in_area(card: Control, width: float, area: Rect2) -> void:
	if card == null:
		return
	card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.custom_minimum_size.x = width
	var h := card.get_combined_minimum_size().y
	if h < 1.0 and card.custom_minimum_size.y >= 1.0:
		h = card.custom_minimum_size.y
	if h < 1.0:
		if not card.has_meta("center_wait"):
			var tree := card.get_tree()
			if tree == null:
				return
			card.set_meta("center_wait", true)
			var card_id := card.get_instance_id()
			tree.process_frame.connect(func() -> void:
				var waiting := instance_from_id(card_id) as Control
				if waiting == null:
					return
				if waiting.has_meta("center_wait"):
					waiting.remove_meta("center_wait")
				center_in_area(waiting, width, area)
			, CONNECT_ONE_SHOT)
		return
	card.size = Vector2(width, h)
	var local_area := area
	var parent := card.get_parent() as CanvasItem
	if parent != null:
		local_area = parent.get_global_transform().affine_inverse() * area
	card.position = local_area.position + (local_area.size - Vector2(width, h)) * 0.5


static func center_on(card: Control, width: float) -> void:
	if card == null:
		return
	card.custom_minimum_size.x = width
	var h := card.get_combined_minimum_size().y
	if h < 1.0:
		if not card.has_meta("center_wait"):
			var tree := card.get_tree()
			if tree == null:
				return
			card.set_meta("center_wait", true)
			var card_id := card.get_instance_id()
			tree.process_frame.connect(func() -> void:
				var waiting := instance_from_id(card_id) as Control
				if waiting == null:
					return
				if waiting.has_meta("center_wait"):
					waiting.remove_meta("center_wait")
				center_on(waiting, width)
			, CONNECT_ONE_SHOT)
		return
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -width * 0.5
	card.offset_right = width * 0.5
	card.offset_top = -h * 0.5
	card.offset_bottom = h * 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH


static func snapped_row_span(heights: PackedFloat32Array, gap: float, avail: float) -> float:
	var cursor := 0.0
	var used := 0.0
	var n := 0
	for h in heights:
		if h < 1.0:
			continue
		var gap_n := gap if n > 0 else 0.0
		if n > 0 and cursor + gap_n + h > avail + 0.5:
			break
		cursor += gap_n + h
		used = cursor
		n += 1
	if n == 0:
		return minf(avail, 0.0)
	return used


static func row_is_whole(top: float, height: float, view_h: float) -> bool:
	if height < 1.0:
		return false
	if top >= view_h - 0.5:
		return true
	return top + height <= view_h + 0.5


static func big_card(font_px: int) -> Vector2:
	var x := clampf(float(font_px) * 26.0, 920.0, 1280.0)
	var y := clampf(float(font_px) * 18.0, 640.0, 900.0)
	return Vector2(x, y)


static func town_column(font_px: int) -> float:
	return clampf(float(font_px) * 12.0, 320.0, 560.0)


const FARM_PLATE_REF_SIZE := Vector2(1280.0, 720.0)
const FARM_PLATE_ANCHOR := Vector2(665.0, 429.0)
const FARM_PLATE_ANCHOR_UV := Vector2(665.0 / 1280.0, 429.0 / 720.0)


static func iso_row_pattern(count: int) -> PackedInt32Array:
	match clampi(count, 1, 12):
		1:
			return PackedInt32Array([1])
		2:
			return PackedInt32Array([2])
		3:
			return PackedInt32Array([3])
		4:
			return PackedInt32Array([2, 2])
		5:
			return PackedInt32Array([1, 3, 1])
		6:
			return PackedInt32Array([2, 2, 2])
		7:
			return PackedInt32Array([2, 3, 2])
		8:
			return PackedInt32Array([2, 4, 2])
		9:
			return PackedInt32Array([3, 3, 3])
		10:
			return PackedInt32Array([3, 4, 3])
		11:
			return PackedInt32Array([4, 3, 4])
		_:
			return PackedInt32Array([4, 4, 4])


static func iso_spots(count: int, step: Vector2) -> Array[Vector2]:
	var pattern := iso_row_pattern(count)
	var slots := iso_layout_slots(count, step)
	var spots: Array[Vector2] = []
	for slot in slots:
		spots.append(slot.spot)
	return spots


static func iso_layout_slots(count: int, step: Vector2) -> Array:
	var pattern := iso_row_pattern(count)
	var max_w := 0
	for w in pattern:
		max_w = maxi(max_w, w)
	var slots: Array = []
	var row_i := 0
	for w in pattern:
		var start := (float(max_w) - float(w)) * 0.5
		for j in w:
			var col := start + float(j)
			var spot := Vector2((col - float(row_i)) * step.x * 0.5, (col + float(row_i)) * step.y * 0.5)
			slots.append({"spot": spot, "row": row_i, "col": col})
		row_i += 1
	return slots


static func iso_cluster_bbox(count: int, step: Vector2) -> Rect2:
	var foot := mound_anchor()
	var plot_size := mound_size()
	var slots := iso_layout_slots(count, step)
	if slots.is_empty():
		return Rect2()
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for slot in slots:
		var spot: Vector2 = slot.spot
		var top_left := spot - foot
		var bottom_right := spot - foot + plot_size
		min_p.x = minf(min_p.x, top_left.x)
		min_p.y = minf(min_p.y, top_left.y)
		max_p.x = maxf(max_p.x, bottom_right.x)
		max_p.y = maxf(max_p.y, bottom_right.y)
	return Rect2(min_p, max_p - min_p)


static func iso_cluster_center(count: int, step: Vector2) -> Vector2:
	var box := iso_cluster_bbox(count, step)
	return box.position + box.size * 0.5


static func farm_plate_anchor_in_window(window_size: Vector2, plate_tex_size: Vector2) -> Vector2:
	if plate_tex_size.x < 1.0 or plate_tex_size.y < 1.0 or window_size.x < 1.0:
		return window_size * FARM_PLATE_ANCHOR_UV
	var anchor_tex := Vector2(
		FARM_PLATE_ANCHOR_UV.x * plate_tex_size.x,
		FARM_PLATE_ANCHOR_UV.y * plate_tex_size.y
	)
	var cover := maxf(window_size.x / plate_tex_size.x, window_size.y / plate_tex_size.y)
	var drawn := plate_tex_size * cover
	var crop := (window_size - drawn) * 0.5
	return crop + anchor_tex * cover


static func plot_diamond_polygon(center: Vector2, scale: float) -> PackedVector2Array:
	var half := diamond_size() * 0.5 * scale
	var points := PackedVector2Array()
	points.append(center + Vector2(0.0, -half.y))
	points.append(center + Vector2(half.x, 0.0))
	points.append(center + Vector2(0.0, half.y))
	points.append(center + Vector2(-half.x, 0.0))
	return points
