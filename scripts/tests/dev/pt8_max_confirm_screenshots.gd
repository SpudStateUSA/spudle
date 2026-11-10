extends SceneTree

const CaptureM7Assert = preload("res://scripts/tests/dev/capture_m7_assert.gd")
const OUT := "docs/proof/pt8-ui"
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
				print("PT8_MAX_CONFIRM_SCREENSHOTS done")
				quit(0)
				return true
			var sz := SIZES[_size_i]
			root.size = sz
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", sz)
			_main.call_deferred("_enter_farm")
			_phase = "pose"
			_wait = 25
		"pose":
			if not _main.has_method("pose_spend_confirm_max"):
				push_error("PT8_MAX_CONFIRM missing pose_spend_confirm_max")
				quit(1)
				return true
			_main.call("pose_spend_confirm_max")
			_phase = "shot_confirm"
			_wait = 8
		"shot_confirm":
			if not CaptureM7Assert.spend_confirm(_main):
				push_error("PT8_MAX_CONFIRM abort — modal assert failed")
				quit(1)
				return true
			var sz := SIZES[_size_i]
			var path := "%s/pt8-shop-max-confirm-%dx%d.png" % [OUT, sz.x, sz.y]
			var img := root.get_viewport().get_texture().get_image()
			img.save_png(path)
			print("PT8_MAX_CONFIRM_SHOT ", path)
			var yes := _main.find_child("ConfirmYes", true, false) as Button
			if yes != null:
				yes.pressed.emit()
			_phase = "shot_bought"
			_wait = 12
		"shot_bought":
			var sz_b := SIZES[_size_i]
			var path_b := "%s/pt8-shop-max-purchase-%dx%d.png" % [OUT, sz_b.x, sz_b.y]
			var img_b := root.get_viewport().get_texture().get_image()
			img_b.save_png(path_b)
			print("PT8_MAX_PURCHASE_SHOT ", path_b)
			_size_i += 1
			_phase = "prep_size"
			_wait = 2
	return false
