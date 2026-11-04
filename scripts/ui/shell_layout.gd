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


static func name_box(font_px: int, sample: String) -> Vector2:
	var line_h := int(ceil(float(font_px) * BASE_BAND / BASE_FONT))
	var est := int(ceil(float(sample.length()) * float(font_px) * 0.56))
	var lines := 1
	if est > int(NAME_WIDTH):
		lines = int(ceil(float(est) / NAME_WIDTH))
	return Vector2(NAME_WIDTH, float(line_h * lines))


static func potato_scale() -> float:
	# 1.5x the 128px frame. The diamond inside the 256 sheet is about 180px.
	return TILE / FRAME


static func plot_size(box: Vector2) -> Vector2:
	return Vector2(TILE, box.y + GAP + TILE + GAP + BAR)


static func plot_anchor(box: Vector2) -> Vector2:
	return Vector2(TILE * 0.5, box.y + GAP + TILE * 0.5)


static func pitch(box: Vector2) -> Vector2:
	var extra := maxf(0.0, box.y - BASE_BAND)
	return Vector2(180.0, 120.0 + extra)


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


static func center_on(card: Control, width: float) -> void:
	if card == null:
		return
	card.custom_minimum_size.x = width
	var h := card.get_combined_minimum_size().y
	if h < 1.0:
		if not card.has_meta("center_wait"):
			card.set_meta("center_wait", true)
			card.get_tree().process_frame.connect(func() -> void:
				card.remove_meta("center_wait")
				center_on(card, width)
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


static func big_card(font_px: int) -> Vector2:
	var x := clampf(float(font_px) * 26.0, 920.0, 1280.0)
	var y := clampf(float(font_px) * 18.0, 640.0, 900.0)
	return Vector2(x, y)


static func town_column(font_px: int) -> float:
	return clampf(float(font_px) * 12.0, 320.0, 560.0)
