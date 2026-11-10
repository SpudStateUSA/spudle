extends RefCounted
class_name MouseCanvasCoords

## Design-canvas mouse mapping for stretch / window override / letterbox (PT8-4 walk-home hit-test).


static func _viewport_override_size(_vp: Viewport) -> Vector2:
	var w := float(ProjectSettings.get_setting("display/window/size/window_width_override", 1280))
	var h := float(ProjectSettings.get_setting("display/window/size/window_height_override", 720))
	return Vector2(maxf(1.0, w), maxf(1.0, h))


## Map viewport mouse (project override space) to design canvas coords.
static func mouse_canvas_position(control: Control) -> Vector2:
	var vp := control.get_viewport()
	if vp == null:
		return Vector2.ZERO
	var mp := vp.get_mouse_position()
	var vis := vp.get_visible_rect().size
	var ovr := _viewport_override_size(vp)
	var canvas := Vector2(mp.x * vis.x / ovr.x, mp.y * vis.y / ovr.y)
	var win := vp.get_window()
	# GL Compatibility + expand: Y override mouse compresses when the window is taller than the design viewport.
	if win != null and float(win.size.y) > vis.y + 0.5:
		canvas.y *= float(win.size.y) / vis.y
	return canvas


## Inverse of [member mouse_canvas_position]: design canvas point → viewport warp coords.
static func canvas_to_viewport_mouse(vp: Viewport, canvas: Vector2) -> Vector2:
	var vis := vp.get_visible_rect().size
	var ovr := _viewport_override_size(vp)
	var mp := Vector2(canvas.x * ovr.x / vis.x, canvas.y * ovr.y / vis.y)
	var win := vp.get_window()
	if win != null and float(win.size.y) > vis.y + 0.5:
		mp.y /= maxf(1.0, float(win.size.y) / vis.y)
	return mp
