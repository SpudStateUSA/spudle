extends RefCounted
class_name AppIcon

const MASTER_PNG := "res://assets/branding/spudle-icon-1024.png"
const ICON_512_PNG := "res://assets/branding/spudle-icon-512.png"
const WINDOWS_ICO := "res://assets/branding/spudle-icon.ico"
const WINDOWS_ICO_SHA256 := "res://assets/branding/spudle-icon.ico.sha256"
# Retired PT9-9 v3-sky stand-in .ico file hash (do not ship).
const RETIRED_V3_SKY_ICO_SHA256 := "398738953e67d2539172e4992f50fa2bb5136af7918f9f151e4bb49aeb40c617"
# Retired face-crop bytes from internal/pt9-icon (do not ship).
const RETIRED_FACE_CROP_ICO_SHA256 := "4492ee1e9002bd60b6b7a88406fcd45c466bb5961a9ae669f24ce17c5f70f6d2"
const RETIRED_FACE_CROP_MASTER_SHA256 := "9e4aecc79dbcdf52abac2f3ac5c48e14f3ec6e6d3856aaf8e54bcafcbb4fe274"
const RETIRED_FACE_CROP_512_SHA256 := "7bf0070842c59628850a208c7dbea070ef86192cdb7cab7410dafb3ad3da537c"
# Approved v5b bytes from internal/icon-v5b (do not regenerate).
const APPROVED_ICO_SHA256 := "9e9966296812d1082e88b97b732179afa99e9fb7756f7cc616d575e212b2ab42"
const APPROVED_MASTER_SHA256 := "3d3f425de711a163b2a237a117fe6ff2da1129e0dcc29126fe272084be8947e4"
const APPROVED_512_SHA256 := "b46d50cb7d07bde8e1603b584a22d8137fbe6b9cae2d2bfca91a63635ddec584"
const STANDIN_ICO_SHA256 := "bb5be6dc30da27ed8bc7e48e136b2b7e4bbfb0506e4ea9cbddc2996c0a1ca579"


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
	if not window.has_method("set_icon"):
		return
	var tex := load(MASTER_PNG) as Texture2D
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	window.set_icon(img)
