extends RefCounted
class_name NavHintContrast

const BACKING := Color(21.0 / 255.0, 8.0 / 255.0, 1.0 / 255.0, 0.85)
const PAD_H := 6.0
const PAD_V := 3.0
const RADIUS := 4.0
const INK := Color("ffe14d")


static func mount_probe(host: Node, tip: Label) -> SubViewport:
	var sub := SubViewport.new()
	sub.name = "NavHintContrastProbe"
	sub.disable_3d = true
	sub.transparent_bg = false
	var font := tip.get_theme_font("font") if tip != null else ThemeDB.fallback_font
	var px := tip.get_theme_font_size("font_size") if tip != null else ShellTheme.BODY_SM
	var text := tip.text if tip != null else ""
	var str_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var str_h := maxf(font.get_height(px), font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).y)
	var w := int(ceil(str_w + PAD_H * 2.0))
	var h := int(ceil(maxf(str_h, float(px)) + PAD_V * 2.0))
	sub.size = Vector2i(maxi(w, 64), maxi(h, 28))
	host.add_child(sub)
	var plate := Panel.new()
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate.size = Vector2(sub.size)
	var box := StyleBoxFlat.new()
	box.bg_color = BACKING
	box.set_corner_radius_all(int(RADIUS))
	box.set_content_margin(SIDE_LEFT, int(PAD_H))
	box.set_content_margin(SIDE_RIGHT, int(PAD_H))
	box.set_content_margin(SIDE_TOP, int(PAD_V))
	box.set_content_margin(SIDE_BOTTOM, int(PAD_V))
	plate.add_theme_stylebox_override("panel", box)
	sub.add_child(plate)
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ShellTheme.style_body(lbl, px, false, INK)
	plate.add_child(lbl)
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return sub


static func probe_image(sub: SubViewport) -> Image:
	if sub == null:
		return null
	sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	sub.size = sub.size
	var tex := sub.get_texture()
	if tex == null:
		return null
	return tex.get_image()


static func backing_pixel(image: Image, plate: Control) -> Color:
	if image == null:
		return BACKING
	if plate != null:
		plate.force_update_transform()
		var rect := plate.get_global_rect()
		var x := clampi(int(rect.position.x) + 4, 0, image.get_width() - 1)
		var y := clampi(int(rect.position.y) + maxi(2, int(rect.size.y * 0.5)), 0, image.get_height() - 1)
		return image.get_pixel(x, y)
	var x0 := int(PAD_H) + 2
	var y0 := int(image.get_height() * 0.5)
	return image.get_pixel(clampi(x0, 0, image.get_width() - 1), clampi(y0, 0, image.get_height() - 1))


static func median_stroke_pixel(image: Image, tip: Label, backing: Color) -> Color:
	if image == null:
		return Color.MAGENTA
	var rect: Rect2
	if tip != null:
		tip.force_update_transform()
		rect = tip.get_global_rect()
		var x0 := clampi(int(rect.position.x), 0, image.get_width() - 1)
		var x1 := clampi(int(rect.end.x), 0, image.get_width())
		var y0 := clampi(int(rect.position.y), 0, image.get_height() - 1)
		var y1 := clampi(int(rect.end.y), 0, image.get_height())
		rect = Rect2(x0, y0, x1 - x0, y1 - y0)
	else:
		rect = Rect2(0, 0, image.get_width(), image.get_height())
	var bg_lum := _lum(backing)
	var strokes: Array[Color] = []
	var x0i := clampi(int(rect.position.x), 0, image.get_width() - 1)
	var x1i := clampi(int(rect.end.x), 0, image.get_width())
	var y0i := clampi(int(rect.position.y), 0, image.get_height() - 1)
	var y1i := clampi(int(rect.end.y), 0, image.get_height())
	for y in range(y0i, y1i):
		for x in range(x0i, x1i):
			var px := image.get_pixel(x, y)
			if px.a < 0.08:
				continue
			if _lum(px) > bg_lum + 0.06:
				strokes.append(px)
	if strokes.is_empty():
		return Color.MAGENTA
	strokes.sort_custom(func(a: Color, b: Color) -> bool: return _lum(a) < _lum(b))
	return strokes[int(strokes.size() * 0.5)]


static func stroke_median_contrast(image: Image, tip: Label, plate: Control = null) -> float:
	var backing := backing_pixel(image, plate)
	var stroke := median_stroke_pixel(image, tip, backing)
	return ShellTheme.contrast_ratio(stroke, backing)


static func _lum(c: Color) -> float:
	return c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722