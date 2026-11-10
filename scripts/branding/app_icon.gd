extends RefCounted
class_name AppIcon

const MASTER_PNG := "res://assets/branding/spudle-icon-1024.png"
const ICON_512_PNG := "res://assets/branding/spudle-icon-512.png"
const WINDOWS_ICO := "res://assets/branding/spudle-icon.ico"
const WINDOWS_ICO_SHA256 := "res://assets/branding/spudle-icon.ico.sha256"
# Retired PT9-9 v3-sky stand-in .ico file hash (do not ship).
const RETIRED_V3_SKY_ICO_SHA256 := "398738953e67d2539172e4992f50fa2bb5136af7918f9f151e4bb49aeb40c617"


static func sha256_file(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while file.get_position() < file.get_length():
		ctx.update(file.get_buffer(65536))
	return ctx.finish().hex_encode()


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
