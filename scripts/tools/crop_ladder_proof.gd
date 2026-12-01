extends RefCounted
class_name CropLadderProof

const STALE_MIS_CROP_SHA := "e28f96b492fa41afb26b70bba1ce0405ceb0354165e7f4fae0e60de267bc8413"
const BAD_HEADER_CROP_SHA := "a8d85bddb08f5a7299eed2d538db9decc3a24e06"

const GOLD_ZOOM_MAX_SIDE := 400
const GOLD_ZOOM_MIN_SIDE := 64
const GOLD_ZOOM_MIN_HITS := 48
const GOLD_ZOOM_MIN_FRAC := 0.035
const GOLD_ZOOM_BORDER_THICKNESS_FRAC := 0.14
const GOLD_ZOOM_RECT_MARGIN_PX := 6

const SPUDNIK_TILE_NODE := "PortraitFrame_spudnik"
const SPUDNIK_CARD_NODE := "CrewCollectible_spudnik"


static func is_gold_band_pixel(p: Color) -> bool:
	return p.a >= 0.5 and p.r > 0.62 and p.g > 0.48 and p.b < 0.58


static func gold_zoom_metrics(img: Image) -> Dictionary:
	var out := {
		"width": 0,
		"height": 0,
		"gold_hits": 0,
		"gold_frac": 0.0,
	}
	if img == null:
		return out
	out["width"] = img.get_width()
	out["height"] = img.get_height()
	var area := int(out["width"]) * int(out["height"])
	if area < 1:
		return out
	for y in img.get_height():
		for x in img.get_width():
			if is_gold_band_pixel(img.get_pixel(x, y)):
				out["gold_hits"] = int(out["gold_hits"]) + 1
	out["gold_frac"] = float(out["gold_hits"]) / float(area)
	return out


static func gold_border_metrics(img: Image) -> Dictionary:
	var out := {"gold_hits": 0, "border_pixels": 0, "gold_frac": 0.0}
	if img == null:
		return out
	var w := img.get_width()
	var h := img.get_height()
	var t := maxi(2, int(minf(float(w), float(h)) * GOLD_ZOOM_BORDER_THICKNESS_FRAC))
	var inner := Rect2i(t, t, w - t * 2, h - t * 2)
	for y in h:
		for x in w:
			var in_border := x < t or y < t or x >= w - t or y >= h - t
			if not in_border:
				continue
			out["border_pixels"] = int(out["border_pixels"]) + 1
			if is_gold_band_pixel(img.get_pixel(x, y)):
				out["gold_hits"] = int(out["gold_hits"]) + 1
	var denom := int(out["border_pixels"])
	if denom > 0:
		out["gold_frac"] = float(out["gold_hits"]) / float(denom)
	return out


static func canvas_rect_to_framebuffer(root: Window, canvas: Rect2) -> Rect2i:
	if root == null:
		return Rect2i()
	var win := Vector2(root.size)
	var on_screen := canvas.intersection(Rect2(Vector2.ZERO, win))
	if on_screen.size.x < 4.0 or on_screen.size.y < 4.0:
		return Rect2i()
	var tex_size: Vector2i = root.get_texture().get_size() if root.get_texture() != null else Vector2i.ZERO
	if tex_size.x < 8 or win.x < 8.0:
		return Rect2i()
	var scale := Vector2(float(tex_size.x) / win.x, float(tex_size.y) / win.y)
	return Rect2i(
		int(on_screen.position.x * scale.x),
		int(on_screen.position.y * scale.y),
		maxi(8, int(on_screen.size.x * scale.x)),
		maxi(8, int(on_screen.size.y * scale.y))
	)


static func control_canvas_rect(control: Control, margin_canvas: float = 0.0) -> Rect2:
	if control == null:
		return Rect2()
	control.force_update_transform()
	var xform := control.get_global_transform_with_canvas()
	var corners := PackedVector2Array([
		Vector2.ZERO,
		Vector2(control.size.x, 0.0),
		control.size,
		Vector2(0.0, control.size.y),
	])
	var min_v := Vector2(INF, INF)
	var max_v := Vector2(-INF, -INF)
	for p in corners:
		var g := xform * p
		min_v = min_v.min(g)
		max_v = max_v.max(g)
	var rect := Rect2(min_v, max_v - min_v)
	if margin_canvas > 0.0:
		rect = rect.grow(margin_canvas)
	return rect


static func control_viewport_crop_rect(root: Window, control: Control, margin_canvas: float = 2.0) -> Dictionary:
	var out := {
		"path": control.get_path(),
		"canvas_rect": Rect2(),
		"fb_rect": Rect2i(),
	}
	if control == null or root == null:
		return out
	var canvas := control_canvas_rect(control, margin_canvas)
	out["canvas_rect"] = canvas
	out["fb_rect"] = canvas_rect_to_framebuffer(root, canvas)
	return out


static func gold_zoom_tile_ok(img: Image) -> bool:
	if img == null:
		return false
	var w := img.get_width()
	var h := img.get_height()
	if w < GOLD_ZOOM_MIN_SIDE or h < GOLD_ZOOM_MIN_SIDE:
		return false
	if w > GOLD_ZOOM_MAX_SIDE or h > GOLD_ZOOM_MAX_SIDE:
		return false
	var ratio := float(w) / float(h)
	if ratio < 0.85 or ratio > 1.18:
		return false
	var m := gold_zoom_metrics(img)
	var border := gold_border_metrics(img)
	if int(m["gold_hits"]) < GOLD_ZOOM_MIN_HITS:
		return false
	if float(border["gold_frac"]) < GOLD_ZOOM_MIN_FRAC:
		return false
	return true


static func gold_zoom_matches_capture_rect(img: Image, fb_rect: Rect2i, output_scale: int = 2) -> bool:
	if img == null or fb_rect.size.x < 8:
		return false
	var want_w := fb_rect.size.x * output_scale
	var want_h := fb_rect.size.y * output_scale
	if absi(img.get_width() - want_w) > GOLD_ZOOM_RECT_MARGIN_PX * output_scale:
		return false
	if absi(img.get_height() - want_h) > GOLD_ZOOM_RECT_MARGIN_PX * output_scale:
		return false
	return true


static func log_gold_zoom_capture(path: String, node_path: NodePath, canvas_rect: Rect2, fb_rect: Rect2i) -> void:
	var sha := ""
	if FileAccess.file_exists(path):
		sha = AppIcon.sha256_file(path)
	log_gold_zoom_metrics(path)
	print(
		"GOLD_ZOOM_CAPTURE sha256=%s node=%s canvas=%s fb=%s"
		% [sha, str(node_path), str(canvas_rect), str(fb_rect)]
	)


static func log_gold_zoom_metrics(path: String) -> void:
	if not FileAccess.file_exists(path):
		print("GOLD_ZOOM_PROOF missing ", path)
		return
	var img := Image.load_from_file(path)
	if img == null:
		print("GOLD_ZOOM_PROOF load failed ", path)
		return
	var m := gold_zoom_metrics(img)
	var border := gold_border_metrics(img)
	print(
		"GOLD_ZOOM_PROOF path=%s w=%s h=%s hits=%s frac=%s border_frac=%s ok=%s"
		% [
			path,
			str(m["width"]),
			str(m["height"]),
			str(m["gold_hits"]),
			str(m["gold_frac"]),
			str(border["gold_frac"]),
			str(gold_zoom_tile_ok(img)),
		]
	)