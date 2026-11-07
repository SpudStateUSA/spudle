extends SceneTree

# PT8-4 (SC-38): disabled Raid nav hover shows walk-home countdown (no RaidReturnChip).
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")

const OUT := "docs/proof/pt8-raid"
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
				print("PT8_RAID_WALK_HOME done")
				quit(0)
				return true
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "prep"
			_wait = 20
			return false
		"prep":
			var st: FarmState = _main.get("state") as FarmState
			if st != null:
				Tutorial.finish(st)
				st.raid_wait = 12.5
			var view: FarmView = _main.get("view") as FarmView
			if view != null:
				view.refresh()
			var raid := _main.find_child("RaidButton", true, false) as Control
			if raid != null:
				CaptureUtil.hover_for_tooltip(raid)
			_phase = "shot"
			_wait = 12
			return false
		"shot":
			var tag := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			CaptureUtil.shoot_png(root, OUT, "pt8-raid-walk-hover-%s" % tag)
			_size_i += 1
			_phase = "size"
			_wait = 4
			return false
	return false
