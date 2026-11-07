extends SceneTree

# Spud PT8 re-prove: tutorial step 4/7 (crew_assign) with real hover + one resize.
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")

const OUT := "docs/proof/pt8-reprove"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _main: Node
var _wait := 0
var _size_i := 0
var _phase := "boot"
var _hovered := false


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
				print("PT8_REPROVE_CREW done")
				quit(0)
				return true
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "pose"
			_wait = 18
			return false
		"pose":
			if _main.has_method("pose_tutorial"):
				_main.call("pose_tutorial", "crew_assign")
			_phase = "before"
			_wait = 14
			return false
		"before":
			var tag := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			CaptureUtil.shoot_png(root, OUT, "pt8-crew-step4-before-%s" % tag)
			_phase = "hover"
			_wait = 2
			return false
		"hover":
			for name in ["RaidButton", "CrewButton", "LabButton", "ScoopButton"]:
				var btn := _main.find_child(name, true, false) as Control
				if btn != null:
					CaptureUtil.hover_for_tooltip(btn)
					_hovered = true
			_phase = "after"
			_wait = 12
			return false
		"after":
			var tag2 := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			CaptureUtil.shoot_png(root, OUT, "pt8-crew-step4-hover-%s" % tag2)
			if _size_i == 1:
				_phase = "resize"
				_wait = 2
				return false
			_size_i += 1
			_phase = "size"
			_wait = 3
			return false
		"resize":
			root.size = Vector2i(1600, 900)
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", Vector2i(1600, 900))
			_wait = 20
			_phase = "resize_shot"
			return false
		"resize_shot":
			CaptureUtil.shoot_png(root, OUT, "pt8-crew-step4-resize-1600x900")
			_size_i += 1
			_phase = "size"
			_wait = 3
			return false
	return false
