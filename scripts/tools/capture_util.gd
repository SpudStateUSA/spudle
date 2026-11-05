extends RefCounted
class_name CaptureUtil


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
