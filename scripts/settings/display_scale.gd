extends RefCounted
class_name DisplayScale

const BASE := Vector2i(1920, 1080)
const FONT := 28
const UI_SCALE_MIN := 0.75
const UI_SCALE_MAX := 1.5
const UI_SCALE_STEP := 0.05

const PRESETS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(1920, 1200),
	Vector2i(2560, 1440),
	Vector2i(3440, 1440),
	Vector2i(3840, 2160),
]


static func uniform_scale(window: Vector2i) -> float:
	if window.x < 1 or window.y < 1:
		return 1.0
	return minf(float(window.x) / float(BASE.x), float(window.y) / float(BASE.y))


static func resolutions_for(native: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if native.x < 1 or native.y < 1:
		return PRESETS.duplicate()
	for preset in PRESETS:
		if preset.x <= native.x and preset.y <= native.y:
			found.append(preset)
	var listed := false
	for preset in found:
		if preset == native:
			listed = true
	if not listed:
		found.append(native)
	return found


static func font_size(text_size: String, screen_scale: float) -> int:
	var text := 1.0
	if text_size == "small":
		text = 0.85
	elif text_size == "large":
		text = 1.3
	var dpi := screen_scale
	if dpi < 0.5:
		dpi = 1.0
	var px := int(round(float(FONT) * text * dpi))
	return maxi(16, px)


static func snap_ui_scale(value: float) -> float:
	return snappedf(clampf(value, UI_SCALE_MIN, UI_SCALE_MAX), UI_SCALE_STEP)


# A host spans the whole screen, so it must ignore the mouse or it eats clicks meant for the farm.
static func ui_scale_host(node_name: String) -> Control:
	var host := Control.new()
	host.name = node_name
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.set_anchors_preset(Control.PRESET_TOP_LEFT)
	return host


static func configure_ui_scale_host(host: Control, ui_scale: float, area: Vector2) -> void:
	if host == null:
		return
	var s := snap_ui_scale(ui_scale)
	host.position = Vector2.ZERO
	host.scale = Vector2(s, s)
	if area.x >= 1.0 and area.y >= 1.0:
		host.size = area / s
