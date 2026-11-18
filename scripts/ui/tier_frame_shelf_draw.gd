extends Control
class_name TierFrameShelfDraw

var crop_id := ""
var colorblind := false

const OUTLINE_PX := 3
const RIM_PX := 3


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -1
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	if size.x < 12.0 or size.y < 12.0:
		return
	var style := CropLadder.frame_style(crop_id)
	var outline := Color(str(CropLadder.frame_outline_hex()))
	var well := Color(str(CropLadder.frame_well_hex()))
	var style_rim := str(CropLadder.frame_style(crop_id).get("rim", "#b8b2a8"))
	var rim := CropLadder.band_color(CropLadder.band(crop_id), colorblind) if colorblind else Color(style_rim)
	var outer := Rect2(Vector2.ZERO, size)
	draw_rect(outer, outline, false, float(OUTLINE_PX))
	var band_rect := Rect2(
		Vector2(float(OUTLINE_PX), float(OUTLINE_PX)),
		size - Vector2(float(OUTLINE_PX * 2), float(OUTLINE_PX * 2))
	)
	draw_rect(band_rect, rim, false, float(RIM_PX))
	var well_rect := Rect2(
		band_rect.position + Vector2(float(RIM_PX), float(RIM_PX)),
		band_rect.size - Vector2(float(RIM_PX * 2), float(RIM_PX * 2))
	)
	draw_rect(well_rect, well, true)
	if bool(style.get("burst", false)):
		var alpha := float(style.get("burst_opacity", 0.25))
		var fill := rim
		fill.a = alpha
		_draw_burst(well_rect, fill, int(style.get("burst_points", 8)))
	var sparkle_n := int(style.get("sparkles", 0))
	if sparkle_n > 0 and not bool(style.get("stitched", false)):
		_draw_sparkles(well_rect, rim, sparkle_n)
	if bool(style.get("stitched", false)):
		_draw_stitched_frame(band_rect, rim)


func _draw_burst(area: Rect2, fill: Color, points: int) -> void:
	var center := area.position + area.size * 0.5
	var outer := minf(area.size.x, area.size.y) * 0.42
	var inner := outer * 0.4
	var pts := PackedVector2Array()
	var n := maxi(points, 8)
	for i in n:
		var ang := TAU * float(i) / float(n) - PI * 0.5
		var radius := outer if i % 2 == 0 else inner
		pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
	draw_colored_polygon(pts, fill)


func _draw_sparkles(area: Rect2, color: Color, count: int) -> void:
	var m := 7.0
	var half := 4.0
	var spots: Array[Vector2] = []
	if count >= 1:
		spots.append(area.position + Vector2(m, m))
	if count >= 2:
		spots.append(area.position + Vector2(area.size.x - m, m))
	if count >= 3:
		spots.append(area.position + Vector2(area.size.x - m, area.size.y - m))
	for center in spots:
		var pts := PackedVector2Array([
			center + Vector2(0, -half),
			center + Vector2(half, 0),
			center + Vector2(0, half),
			center + Vector2(-half, 0),
		])
		draw_colored_polygon(pts, color)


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