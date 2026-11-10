extends SceneTree

const OUT := "docs/proof/pt8-ui"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]

var _main: Node
var _wait := 0
var _phase := "boot"
var _size_i := 0


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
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
				print("PT8_11_SHOP_MIXED_PRICES done")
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
			if not _main.has_method("pose_shop_mixed_price_rows"):
				push_error("PT8_11 missing pose_shop_mixed_price_rows")
				quit(1)
				return true
			_main.call("pose_shop_mixed_price_rows")
			_phase = "shot"
			_wait = 6
		"shot":
			var sz := SIZES[_size_i]
			var path := "%s/pt8-11-mixed-shop-%dx%d.png" % [OUT, sz.x, sz.y]
			var img := root.get_viewport().get_texture().get_image()
			img.save_png(path)
			print("PT8_11_SHOP_MIXED_SHOT ", path)
			_size_i += 1
			_phase = "prep_size"
			_wait = 2
	return false
