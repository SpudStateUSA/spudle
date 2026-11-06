extends SceneTree

# PT7-5 farm background proof (readable HUD) at 720p / 1080p / 1440p.
# Max-plot clearance is asserted in scripts/tests/run_tests.gd (see FarmView.assert_max_plot_field_clearance).
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")

const OUT := "docs/proof"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _main: Node
var _wait := 0
var _size_i := 0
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
			_phase = "size"
			_wait = 2
			return false
		"size":
			if _size_i >= SIZES.size():
				print("PT7_FARM_PROOFS done")
				quit(0)
				return true
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "pose"
			_wait = 25
			return false
		"pose":
			var view: FarmView = _main.get("view") as FarmView
			if view != null:
				view.pose_for_shot()
				view.refresh()
			_phase = "shot"
			_wait = 15
			return false
		"shot":
			var sz := SIZES[_size_i]
			var err := CaptureUtil.shoot_png(root, OUT, "pt7-farm-%d" % sz.y)
			print("PT7_FARM err=", err, " ", OUT.path_join("pt7-farm-%d.png" % sz.y))
			_size_i += 1
			_phase = "size"
			_wait = 2
			return false
		_:
			return false
