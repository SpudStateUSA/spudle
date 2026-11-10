extends RefCounted
class_name AppIcon

const MASTER_PNG := "res://icon/branding/spudle-icon-1024.png"
const ICON_512_PNG := "res://icon/branding/spudle-icon-512.png"
const WINDOWS_ICO := "res://icon/branding/spudle-icon-windows.ico"


static func master_exists() -> bool:
	return ResourceLoader.exists(MASTER_PNG)


static func apply_window_icon(window: Window) -> void:
	if window == null or not master_exists():
		return
	var tex := load(MASTER_PNG) as Texture2D
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	window.set_icon(img)
