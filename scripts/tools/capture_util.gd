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
static func warp_pointer_hover(control: Control) -> void:
	if control == null or not control.is_visible_in_tree():
		return
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	var vp := control.get_viewport()
	if vp == null:
		return
	var center: Vector2 = control.get_screen_position() + control.size * 0.5
	var vp_pos: Vector2 = vp.get_screen_transform().affine_inverse() * center
	vp.warp_mouse(vp_pos)
	var motion := InputEventMouseMotion.new()
	motion.position = vp_pos
	motion.global_position = center
	vp.push_input(motion)
	if control is RaidNavButton:
		var raid := control as RaidNavButton
		raid.sync_hover_tip()
		if OS.get_environment("SPUD_CAPTURE") == "1" and raid.walk_home_locked and not raid.has_visible_walk_home_tip():
			raid.show_walk_home_tip_if_locked()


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


## Visible walk-home strip for proof shots (text from live state.raid_wait at shutter time).
static func spawn_walk_home_proof_tip(win: Window, anchor: Control, wait_sec: float) -> Control:
	if win == null or anchor == null:
		return null
	var tip := TooltipWrap.panel(Raid.walk_home_tooltip(wait_sec), win.size)
	win.add_child(tip)
	tip.top_level = true
	tip.z_index = 16384
	tip.show()
	anchor_tooltip_above(anchor, tip)
	var vp := anchor.get_viewport()
	if vp != null:
		var vis := vp.get_visible_rect()
		tip.global_position.y = clampf(tip.global_position.y, vis.position.y + 4.0, vis.end.y - tip.size.y - 4.0)
	return tip


static func find_open_tooltip(root_node: Node) -> Control:
	if root_node == null:
		return null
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


static func copy_png(out_dir: String, store_dir: String, filename: String) -> void:
	if store_dir == "":
		return
	var source := out_dir.path_join(filename)
	if not FileAccess.file_exists(source):
		return
	var dest := store_dir.path_join(filename)
	DirAccess.copy_absolute(source, dest)
