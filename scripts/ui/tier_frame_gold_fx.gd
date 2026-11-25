extends Control
class_name TierFrameGoldFx

var crop_id := ""
var colorblind := false
var _motion := true
var _time := 0.0
var _rim := Color.WHITE
const GOLD_GLOW_ALPHA := 0.15
const HALO_STEPS := 4
const HALO_CLEARANCE_PX := 6.0
var _sparkle_uv: PackedVector2Array = PackedVector2Array([Vector2(0.12, 0.12), Vector2(0.88, 0.14), Vector2(0.84, 0.86)])


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	z_index = 20
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	var parent := get_parent() as Control
	if parent != null and not parent.resized.is_connected(_sync_to_parent):
		parent.resized.connect(_sync_to_parent)
	call_deferred("_sync_to_parent")


func apply(crop_id_in: String, colorblind_in: bool, settings: GameSettings) -> void:
	crop_id = crop_id_in
	colorblind = colorblind_in
	_motion = settings != null and not settings.reduced_flashing
	if OS.get_environment("SPUD_CAPTURE") == "1" or OS.get_environment("SPUD_PROOF") == "1":
		_motion = true
	var style := CropLadder.frame_style(crop_id)
	var style_rim := str(style.get("rim", "#e8b830"))
	if colorblind:
		_rim = CropLadder.band_color("gold", true)
	else:
		_rim = Color(style_rim)
	set_process(_motion and int(style.get("sparkles", 0)) > 0)
	_sync_to_parent()
	queue_redraw()


func set_debug_time(t: float) -> void:
	_time = t
	set_process(false)
	_sync_to_parent()
	queue_redraw()


func _sync_to_parent() -> void:
	var parent := get_parent() as Control
	if parent == null:
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = parent.custom_minimum_size
	if parent.size.x >= 12.0:
		size = parent.size
	elif parent.custom_minimum_size.x >= 12.0:
		size = parent.custom_minimum_size
	else:
		size = Vector2(132.0, 132.0)
	position = Vector2.ZERO
	z_index = 20


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw_size() -> Vector2:
	if size.x >= 12.0 and size.y >= 12.0:
		return size
	var parent := get_parent() as Control
	if parent != null and parent.size.x >= 12.0:
		return parent.size
	return Vector2(132.0, 132.0)


func _draw_halo(band: Rect2, pulse: float) -> void:
	var peak := GOLD_GLOW_ALPHA * pulse
	for step in HALO_STEPS:
		var t := float(step) / float(HALO_STEPS)
		var inset := HALO_CLEARANCE_PX + t * 3.0
		var ring := Rect2(band.position + Vector2(inset, inset), band.size - Vector2(inset * 2.0, inset * 2.0))
		if ring.size.x < 4.0 or ring.size.y < 4.0:
			continue
		var c := _rim
		c.a = peak * (1.0 - t * 0.75)
		var width := maxf(1.0, 2.5 - t * 0.5)
		draw_rect(ring, c, false, width)


func _draw() -> void:
	var draw_size := _draw_size()
	if draw_size.x < 12.0:
		return
	var time := _time
	var frame_env := OS.get_environment("SPUD_GOLD_FRAME")
	if frame_env.is_valid_float():
		time = float(frame_env) * 0.45
	var capture_frame := frame_env.is_valid_float()
	var pulse := 0.5 + 0.5 * sin(time * 3.2)
	if _motion or capture_frame:
		var band := Rect2(Vector2(3.0, 3.0), draw_size - Vector2(6.0, 6.0))
		_draw_halo(band, pulse)
		var sparkle_area := Rect2(Vector2(6.0, 6.0), draw_size - Vector2(12.0, 12.0))
		_draw_animated_sparkles(sparkle_area, _rim, 3, time)


func _draw_animated_sparkles(area: Rect2, color: Color, count: int, t: float = -1.0) -> void:
	if t < 0.0:
		t = _time
	var half := 5.0
	var n := mini(count, _sparkle_uv.size())
	for i in n:
		var phase := t * 5.5 + float(i) * 2.1
		var twinkle := 0.35 + 0.65 * (0.5 + 0.5 * sin(phase))
		var drift := Vector2(sin(phase * 0.7) * 3.0, cos(phase * 0.9) * 3.0)
		var uv := _sparkle_uv[i]
		var center := area.position + Vector2(uv.x * area.size.x, uv.y * area.size.y) + drift
		var c := color
		c.a = minf(1.0, twinkle * 0.85)
		var pts := PackedVector2Array([
			center + Vector2(0, -half),
			center + Vector2(half, 0),
			center + Vector2(0, half),
			center + Vector2(-half, 0),
		])
		draw_colored_polygon(pts, c)