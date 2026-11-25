extends Control
class_name TierFrameShelfDraw


var crop_id := ""
var colorblind := false
var locked := false
var _settings: GameSettings = null

const OUTLINE_PX := 3
const RIM_PX := 3
const LOCKED_RIM := "#8a8378"
var _gold_fx := false
var _debug_time := -1.0
const _GOLD_GLOW_ALPHA := 0.15
var _sparkle_uv: PackedVector2Array = PackedVector2Array([Vector2(0.12, 0.12), Vector2(0.88, 0.14), Vector2(0.84, 0.86)])


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func apply(crop_id_in: String, colorblind_in: bool, unlocked: bool, settings: GameSettings) -> void:
	crop_id = crop_id_in
	colorblind = colorblind_in
	locked = not unlocked
	_settings = settings
	var style := _style_for_draw()
	var sparkles := int(style.get("sparkles", 0))
	_gold_fx = (
		unlocked
		and not locked
		and CropLadder.band(crop_id) == "gold"
		and sparkles > 0
		and not bool(style.get("stitched", false))
	)
	set_process(false)
	queue_redraw()


func set_debug_time(t: float) -> void:
	if not _gold_fx:
		return
	_debug_time = t
	set_process(false)
	queue_redraw()


func _draw_rect_size() -> Vector2:
	if size.x >= 12.0 and size.y >= 12.0:
		return size
	var parent := get_parent() as Control
	if parent != null:
		if parent.size.x >= 12.0 and parent.size.y >= 12.0:
			return parent.size
		if parent.custom_minimum_size.x >= 12.0:
			return parent.custom_minimum_size
	return Vector2(maxi(custom_minimum_size.x, 48.0), maxi(custom_minimum_size.y, 48.0))


func _style_for_draw() -> Dictionary:
	if locked:
		return CropLadder.band_style_for_band("grey")
	return CropLadder.frame_style(crop_id)


func _rim_color(style: Dictionary) -> Color:
	if locked:
		return Color(LOCKED_RIM)
	var style_rim := str(style.get("rim", "#b8b2a8"))
	if colorblind:
		return CropLadder.band_color(CropLadder.band(crop_id), true)
	return Color(style_rim)


func _draw() -> void:
	var draw_size := _draw_rect_size()
	if draw_size.x < 12.0 or draw_size.y < 12.0:
		return
	var style := _style_for_draw()
	var outline := Color(str(CropLadder.frame_outline_hex()))
	var well := Color(str(CropLadder.frame_well_hex()))
	var rim := _rim_color(style)
	var outer := Rect2(Vector2.ZERO, draw_size)
	draw_rect(outer, outline, false, float(OUTLINE_PX))
	var band_rect := Rect2(
		Vector2(float(OUTLINE_PX), float(OUTLINE_PX)),
		draw_size - Vector2(float(OUTLINE_PX * 2), float(OUTLINE_PX * 2))
	)
	draw_rect(band_rect, rim, false, float(RIM_PX))
	var well_rect := Rect2(
		band_rect.position + Vector2(float(RIM_PX), float(RIM_PX)),
		band_rect.size - Vector2(float(RIM_PX * 2), float(RIM_PX * 2))
	)
	draw_rect(well_rect, well, true)
	if not locked and bool(style.get("burst", false)):
		var alpha := float(style.get("burst_opacity", 0.25))
		var fill := rim
		fill.a = alpha
		_draw_burst(well_rect, fill, int(style.get("burst_points", 8)))
	var sparkle_n := int(style.get("sparkles", 0))
	if not locked and sparkle_n > 0 and not bool(style.get("stitched", false)) and not _gold_fx:
		_draw_sparkles(well_rect, rim, sparkle_n)
	if not locked and bool(style.get("stitched", false)):
		_draw_stitched_frame(band_rect, rim)
	var motion_t := _debug_time
	var frame_env := OS.get_environment("SPUD_GOLD_FRAME")
	if frame_env.is_valid_float():
		motion_t = float(frame_env) * 0.45
	if _gold_fx and motion_t >= 0.0:
		_draw_gold_motion_overlay(well_rect, rim, band_rect, motion_t)


func _draw_gold_motion_overlay(well_rect: Rect2, rim: Color, band_rect: Rect2, t: float) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 3.2)
	var peak := _GOLD_GLOW_ALPHA * pulse
	for step in 4:
		var frac := float(step) / 4.0
		var inset := 6.0 + frac * 3.0
		var ring := Rect2(band_rect.position + Vector2(inset, inset), band_rect.size - Vector2(inset * 2.0, inset * 2.0))
		if ring.size.x < 4.0:
			continue
		var c := rim
		c.a = peak * (1.0 - frac * 0.75)
		draw_rect(ring, c, false, maxf(1.0, 2.5 - frac * 0.5))
	_draw_animated_sparkles(well_rect, rim, 3, t)


func _draw_burst(area: Rect2, fill: Color, points: int) -> void:
	var center := area.position + area.size * 0.5
	var outer_r := minf(area.size.x, area.size.y) * 0.42
	var inner := outer_r * 0.4
	var pts := PackedVector2Array()
	var n := maxi(points, 8)
	for i in n:
		var ang := TAU * float(i) / float(n) - PI * 0.5
		var radius := outer_r if i % 2 == 0 else inner
		pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
	draw_colored_polygon(pts, fill)


func _draw_sparkles(area: Rect2, color: Color, count: int) -> void:
	var half := 4.0
	var n := mini(count, _sparkle_uv.size())
	for i in n:
		var uv := _sparkle_uv[i]
		_draw_sparkle_at(area.position + Vector2(uv.x * area.size.x, uv.y * area.size.y), color, half, 1.0)


func _draw_animated_sparkles(area: Rect2, color: Color, count: int, t: float) -> void:
	var half := 5.0
	var n := mini(count, _sparkle_uv.size())
	for i in n:
		var phase := t * 5.5 + float(i) * 2.1
		var twinkle := 0.35 + 0.65 * (0.5 + 0.5 * sin(phase))
		var drift := Vector2(sin(phase * 0.7) * 3.0, cos(phase * 0.9) * 3.0)
		var uv := _sparkle_uv[i]
		var center := area.position + Vector2(uv.x * area.size.x, uv.y * area.size.y) + drift
		_draw_sparkle_at(center, color, half, twinkle)


func _draw_sparkle_at(center: Vector2, color: Color, half: float, alpha: float) -> void:
	var c := color
	c.a *= alpha
	var pts := PackedVector2Array([
		center + Vector2(0, -half),
		center + Vector2(half, 0),
		center + Vector2(0, half),
		center + Vector2(-half, 0),
	])
	draw_colored_polygon(pts, c)


func _draw_stitched_frame(area: Rect2, rim: Color) -> void:
	var pts := _torn_loop(area, 6.0, 18.0)
	if pts.size() >= 3:
		draw_polyline(pts, rim, 3.0, true)
	var inset := area.grow(-5.0)
	var inner := _torn_loop(inset, 4.0, 12.0)
	if inner.size() >= 3:
		draw_polyline(inner, rim.darkened(0.15), 2.0, true)
	var dash := 5.0
	var gap := 6.0
	var x := area.position.x + 4.0
	while x < area.end.x - 4.0:
		draw_line(Vector2(x, area.position.y + 3), Vector2(minf(x + dash, area.end.x - 4.0), area.position.y + 3), rim, 2.0)
		x += dash + gap


func _torn_loop(rect: Rect2, wave: float, teeth: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var w := rect.size.x
	var h := rect.size.y
	var ox := rect.position.x
	var oy := rect.position.y
	var steps := maxi(8, int(w / teeth))
	for i in steps + 1:
		var t := float(i) / float(steps)
		var x := ox + t * w
		var jag := sin(t * TAU * 3.0) * wave
		out.append(Vector2(x, oy + jag))
	for i in steps + 1:
		var t := float(i) / float(steps)
		var y := oy + t * h
		var jag := sin(t * TAU * 3.0 + 1.2) * wave
		out.append(Vector2(ox + w + jag, y))
	for i in steps + 1:
		var t := 1.0 - float(i) / float(steps)
		var x := ox + t * w
		var jag := sin(t * TAU * 3.0 + 2.1) * wave
		out.append(Vector2(x, oy + h + jag))
	for i in steps + 1:
		var t := 1.0 - float(i) / float(steps)
		var y := oy + t * h
		var jag := sin(t * TAU * 3.0 + 0.5) * wave
		out.append(Vector2(ox + jag, y))
	return out