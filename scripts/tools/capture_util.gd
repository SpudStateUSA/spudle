extends RefCounted
class_name CaptureUtil

const ShellTheme = preload("res://scripts/ui/shell_theme.gd")
const TooltipWrap = preload("res://scripts/ui/tooltip_wrap.gd")
const WalkHomeTooltipPanel = preload("res://scripts/ui/walk_home_tooltip_panel.gd")
const RaidNavButton = preload("res://scripts/ui/raid_nav_button.gd")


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
static func _viewport_override_size(_vp: Viewport) -> Vector2:
	var w := float(ProjectSettings.get_setting("display/window/size/window_width_override", 1280))
	var h := float(ProjectSettings.get_setting("display/window/size/window_height_override", 720))
	return Vector2(maxf(1.0, w), maxf(1.0, h))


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
	if root_node is RaidNavButton:
		var raid := root_node as RaidNavButton
		var live := raid.get_walk_home_tip_panel()
		if live != null and live.visible:
			return live
	var search_root: Node = root_node.get_tree().root if root_node.get_tree() != null else root_node
	for node in search_root.find_children("*", "", true, false):
		if node is WalkHomeTooltipPanel:
			return node as Control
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


static func _shot_rect(control: Control) -> Rect2i:
	var vp := control.get_viewport()
	var r := control.get_global_rect()
	var vis := vp.get_visible_rect().size
	var win := vp.get_window()
	if win == null or vis.x < 1.0 or vis.y < 1.0:
		return Rect2i(r)
	var scale := Vector2(float(win.size.x) / vis.x, float(win.size.y) / vis.y)
	var pos := r.position * scale
	var size := r.size * scale
	return Rect2i(Vector2i(int(pos.x), int(pos.y)), Vector2i(int(size.x), int(size.y)))


## PT8-4: require cream tooltip pixels in the live panel rect on a saved proof PNG.
static func proof_has_walk_home_band(png_path: String, anchor: Control, min_ink_px: int = 48) -> bool:
	if anchor == null or not FileAccess.file_exists(png_path):
		return false
	var img := Image.load_from_file(png_path)
	if img == null:
		return false
	var band := Rect2i()
	if anchor is WalkHomeTooltipPanel:
		band = _shot_rect(anchor)
	elif anchor is RaidNavButton:
		var raid := anchor as RaidNavButton
		if not raid.has_visible_walk_home_tip():
			return false
		var nav := _shot_rect(raid)
		band = Rect2i(nav.position.x - 48, nav.position.y - 92, nav.size.x + 340, 88)
	band = band.grow(6)
	band = band.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if band.size.x < 4 or band.size.y < 4:
		return false
	var ink := ShellTheme.INK
	var outline := ShellTheme.OUTLINE
	var ink_hits := 0
	var text_hits := 0
	for y in range(band.position.y, band.end.y):
		for x in range(band.position.x, band.end.x):
			var px := img.get_pixel(x, y)
			if px.is_equal_approx(ink):
				ink_hits += 1
			var lum := px.r * 0.2126 + px.g * 0.7152 + px.b * 0.0722
			if lum < 0.35 or px.is_equal_approx(outline):
				text_hits += 1
	return ink_hits >= min_ink_px and text_hits >= 12


static func copy_png(out_dir: String, store_dir: String, filename: String) -> void:
	if store_dir == "":
		return
	var source := out_dir.path_join(filename)
	if not FileAccess.file_exists(source):
		return
	var dest := store_dir.path_join(filename)
	DirAccess.copy_absolute(source, dest)
