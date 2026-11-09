extends SceneTree

const OUT := "docs/proof/pt8-ui"
const SIZE := Vector2i(1280, 720)

var _main: Node
var _wait := 0
var _phase := "boot"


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
			root.size = SIZE
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZE)
			_main.call_deferred("_enter_farm")
			_phase = "shot_5x"
			_wait = 30
		"shot_5x":
			_main.call("pose_shop_batch_5x_no_confirm")
			_wait = 6
			_phase = "save_5x"
		"save_5x":
			var path := "%s/pt8-shop-5x-no-confirm-%dx%d.png" % [OUT, SIZE.x, SIZE.y]
			root.get_viewport().get_texture().get_image().save_png(path)
			print("PT8_7_LEFTOVER_SHOT ", path)
			_phase = "shot_max_off"
			_wait = 4
		"shot_max_off":
			var state: FarmState = _main.get("state") as FarmState
			if state != null:
				state.upgrade_levels.erase("faster_rot")
			_main.call("pose_shop_max_confirm_off")
			_wait = 6
			_phase = "save_max_off"
		"save_max_off":
			var path2 := "%s/pt8-shop-max-noconfirm-%dx%d.png" % [OUT, SIZE.x, SIZE.y]
			root.get_viewport().get_texture().get_image().save_png(path2)
			print("PT8_7_LEFTOVER_SHOT ", path2)
			_phase = "shot_confirm"
			_wait = 4
		"shot_confirm":
			_main.call("pose_spend_confirm_max")
			_wait = 8
			_phase = "save_confirm"
		"save_confirm":
			var path3 := "%s/pt8-shop-max-confirm-%dx%d.png" % [OUT, SIZE.x, SIZE.y]
			root.get_viewport().get_texture().get_image().save_png(path3)
			print("PT8_7_LEFTOVER_SHOT ", path3)
			print("PT8_7_LEFTOVER_SCREENSHOTS done")
			quit(0)
			return true
	return false
