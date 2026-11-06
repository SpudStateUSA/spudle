extends SceneTree

# Captures spend confirm at 1280x720 and 1920x1080 for docs/proof/m7/
const CaptureM7Assert = preload("res://scripts/tests/dev/capture_m7_assert.gd")
const OUT := "docs/proof/m7"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]

var _main: Node
var _wait := 0
var _phase := "boot"
var _size_i := 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			_phase = "prep_size"
			_wait = 3
		"prep_size":
			if _size_i >= SIZES.size():
				print("PT6_CONFIRM_SCREENSHOTS done")
				quit(0)
				return true
			var sz := SIZES[_size_i]
			root.size = sz
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", sz)
			_main.call_deferred("_enter_farm")
			_phase = "after_farm"
			_wait = 25
		"after_farm":
			if not _main.has_method("pose_spend_confirm"):
				push_error("PT6_CONFIRM missing pose_spend_confirm")
				quit(1)
				return true
			_main.call("pose_spend_confirm")
			_phase = "shot"
			_wait = 8
		"shot":
			if not CaptureM7Assert.spend_confirm(_main):
				push_error("PT6_CONFIRM abort — modal assert failed")
				quit(1)
				return true
			var sz := SIZES[_size_i]
			var path := "%s/pt6-spend-confirm-%dx%d.png" % [OUT, sz.x, sz.y]
			var img := root.get_viewport().get_texture().get_image()
			img.save_png(path)
			print("PT6_CONFIRM_SHOT ", path)
			var confirm: Panel = _main.get("confirm")
			if confirm != null:
				confirm.visible = false
			_size_i += 1
			_phase = "prep_size"
			_wait = 2
	return false
