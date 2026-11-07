extends RefCounted
class_name CaptureUtil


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
