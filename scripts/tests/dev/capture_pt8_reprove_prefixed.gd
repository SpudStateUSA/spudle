extends SceneTree

# PT8 SC-35/36: pre-fix crew step-4 shots — run from git worktree at a68a5cb (before scrim overlap).
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")

const OUT := "docs/proof/pt8-reprove/pre-a68a5cb"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _main: Node
var _wait := 0
var _frame := 0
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
			if _size_i >= SIZES.size():
				print("PT8_REPROVE_PREFIX done")
				quit(0)
				return true
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "pose"
			_wait = 24
			return false
		"pose":
			if _main.has_method("pose_tutorial"):
				_main.call("pose_tutorial", "crew_assign")
			if _main.get("crew_card") != null:
				var crew_card: Node = _main.get("crew_card")
				if crew_card is CanvasItem:
					(crew_card as CanvasItem).visible = false
			_phase = "settle"
			_wait = 8
			return false
		"settle":
			_phase = "before"
			_wait = 4
			return false
		"before":
			var tag := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			CaptureUtil.shoot_png(root, OUT, "pt8-crew-step4-before-%s" % tag)
			_phase = "warp"
			_frame = 24
			return false
		"warp":
			var crew := _main.find_child("CrewButton", true, false) as Control
			if crew != null:
				CaptureUtil.warp_pointer_hover(crew)
			if _frame > 0:
				_frame -= 1
				_wait = 1
				return false
			_phase = "hover"
			_wait = 8
			return false
		"hover":
			var tag2 := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			CaptureUtil.shoot_png(root, OUT, "pt8-crew-step4-hover-%s" % tag2)
			_main.queue_free()
			_main = null
			_size_i += 1
			_phase = "boot"
			_wait = 4
			return false
	return false
