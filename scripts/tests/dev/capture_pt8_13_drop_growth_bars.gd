extends SceneTree

# PT8-13: farm plots show grow progress on the mound only (no GrowthBar/GrowthTrack).
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")
const FarmView = preload("res://scripts/ui/farm_view.gd")

const OUT := "docs/proof/pt8-farm"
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
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PT7_FARM_PROOF", "1")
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
				print("PT8_13_GROWTH_BARS done")
				quit(0)
				return true
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "prep"
			_wait = 8
			return false
		"prep":
			if _main.has_method("pt7_farm_proof_prepare_starter"):
				_main.call("pt7_farm_proof_prepare_starter")
			var view := _main.get("view") as FarmView
			if view == null or view.plot_nodes.is_empty():
				push_error("PT8_13 missing farm plots at %s" % str(SIZES[_size_i]))
				quit(1)
				return true
			var cat = _main.get("catalog")
			var state = _main.get("state")
			var plot: Dictionary = state.plots[0]
			var grow := Farm.grow_duration(cat, state, str(plot.crop_id))
			plot.elapsed = grow * 0.42
			view.pose_for_shot()
			view.refresh()
			_phase = "shot"
			_wait = 3
			return false
		"shot":
			var tag := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			var err := CaptureUtil.shoot_png(root, OUT, "pt8-13-farm-mid-grow-%s" % tag)
			if err != OK:
				push_error("PT8_13 capture failed " + tag)
				quit(1)
				return true
			_size_i += 1
			_phase = "size"
			_wait = 2
			return false
	return false
