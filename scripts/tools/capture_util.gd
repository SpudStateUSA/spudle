extends RefCounted
class_name CaptureUtil

const ShellTheme = preload("res://scripts/ui/shell_theme.gd")
const TooltipWrap = preload("res://scripts/ui/tooltip_wrap.gd")


static func hover_for_tooltip(control: Control) -> void:
	if control == null or not control.is_visible_in_tree():
		return
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	var center := control.get_global_rect().get_center()
	for _i in 2:
		var motion := InputEventMouseMotion.new()
		motion.global_position = center
		motion.position = center
		Input.parse_input_event(motion)
	control.mouse_entered.emit()


## Spud PT8-4: warp the OS pointer and feed motion through the viewport (no synthetic mouse_entered).
static func _window_letterbox(vp: Viewport) -> Vector2:
	var win := vp.get_window() if vp != null else null
	if win == null:
		return Vector2.ZERO
	var vis := vp.get_visible_rect().size
	return Vector2(
		maxf(0.0, (float(win.size.x) - vis.x) * 0.5),
		maxf(0.0, (float(win.size.y) - vis.y) * 0.5)
	)


static func _letterboxed(vp: Viewport) -> bool:
	var win := vp.get_window() if vp != null else null
	if win == null:
		return false
	var vis := vp.get_visible_rect().size
	return win.size.x > vis.x + 0.5 or win.size.y > vis.y + 0.5


static func mouse_canvas_position(control: Control) -> Vector2:
	return MouseCanvasCoords.mouse_canvas_position(control)


static func canvas_to_viewport_mouse(vp: Viewport, canvas: Vector2) -> Vector2:
	return MouseCanvasCoords.canvas_to_viewport_mouse(vp, canvas)


static func warp_pointer_hover(control: Control) -> void:
	if control == null or not control.is_visible_in_tree():
		return
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	var vp := control.get_viewport()
	if vp == null:
		return
	var center := control.get_global_rect().get_center()
	var vp_mouse := canvas_to_viewport_mouse(vp, center)
	var win := vp.get_window()
	var win_ofs := win.position if win != null else Vector2i.ZERO
	var letterbox := _window_letterbox(vp)
	var screen_mouse := center + letterbox
	DisplayServer.warp_mouse(Vector2i(int(screen_mouse.x) + win_ofs.x, int(screen_mouse.y) + win_ofs.y))
	vp.warp_mouse(vp_mouse)
	var motion := InputEventMouseMotion.new()
	motion.position = vp_mouse
	motion.global_position = center
	motion.velocity = Vector2.ZERO
	Input.parse_input_event(motion)
	vp.push_input(motion)


static func anchor_tooltip_above(anchor: Control, tip: Control) -> void:
	if anchor == null or tip == null:
		return
	tip.size = tip.get_combined_minimum_size()
	var above := anchor.get_screen_position() + Vector2(0.0, -tip.size.y - 10.0)
	tip.global_position = above


static func mount_tip_for_shot(win: Window, tip: Control, anchor: Control) -> void:
	if win == null or tip == null or anchor == null:
		return
	tip.size = tip.get_combined_minimum_size()
	if tip.get_parent() != win:
		var parent := tip.get_parent()
		if parent != null:
			parent.remove_child(tip)
		win.add_child(tip)
	tip.top_level = true
	tip.visible = true
	anchor_tooltip_above(anchor, tip)
	var vp := anchor.get_viewport()
	if vp != null:
		var vis := vp.get_visible_rect()
		tip.global_position.y = clampf(tip.global_position.y, vis.position.y + 4.0, vis.end.y - tip.size.y - 4.0)
	tip._process(0.0)


static func find_open_tooltip(root_node: Node) -> Control:
	if root_node == null:
		return null
	var search_root: Node = root_node.get_tree().root if root_node.get_tree() != null else root_node
	for node in search_root.find_children("*", "PanelContainer", true, false):
		var panel := node as PanelContainer
		if panel == null or not panel.visible:
			continue
		if panel.is_ancestor_of(root_node) or not panel.is_inside_tree():
			continue
		if panel.get_theme_stylebox("panel") is StyleBoxFlat:
			var bg := (panel.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
			if bg.is_equal_approx(ShellTheme.INK):
				return panel
	return null


static func focus_for_tooltip(control: Control) -> void:
	if control == null or not control.is_visible_in_tree():
		return
	hover_for_tooltip(control)
	control.grab_focus()


static func shoot_png(root: Window, out_dir: String, name: String) -> int:
	var tex := root.get_texture()
	var image := tex.get_image() if tex != null else null
	if image == null:
		return ERR_CANT_CREATE
	var path := out_dir.path_join(name + ".png")
	return image.save_png(path)


static func shoot_crop(root: Window, out_dir: String, name: String, rect: Rect2i, scale: int = 2) -> int:
	var tex := root.get_texture()
	var image := tex.get_image() if tex != null else null
	if image == null:
		return ERR_CANT_CREATE
	rect = rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if rect.size.x < 8 or rect.size.y < 8:
		return ERR_CANT_CREATE
	var slice := image.get_region(rect)
	if scale > 1:
		slice.resize(slice.get_width() * scale, slice.get_height() * scale, Image.INTERPOLATE_NEAREST)
	var path := out_dir.path_join(name + ".png")
	return slice.save_png(path)


static func copy_png(out_dir: String, store_dir: String, filename: String) -> void:
	if store_dir == "":
		return
	var source := out_dir.path_join(filename)
	if not FileAccess.file_exists(source):
		return
	var dest := store_dir.path_join(filename)
	DirAccess.copy_absolute(source, dest)
