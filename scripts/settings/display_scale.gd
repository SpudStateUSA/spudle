extends RefCounted
class_name DisplayScale

const BASE := Vector2i(1920, 1080)
const FONT := 28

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


static func font_size(ui_scale: float, text_size: String, screen_scale: float) -> int:
	var text := 1.0
	if text_size == "small":
		text = 0.85
	elif text_size == "large":
		text = 1.3
	var dpi := screen_scale
	if dpi < 0.5:
		dpi = 1.0
	var px := int(round(float(FONT) * maxf(0.5, ui_scale) * text * dpi))
	return maxi(16, px)
