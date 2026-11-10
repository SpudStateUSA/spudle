extends SceneTree

# PT8 SC-35/36: step 4/7 crew_assign with Crew panel CLOSED, nav Crew spotlight + hover proofs.
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")

const OUT := "docs/proof/pt8-reprove"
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
			if _size_i >= SIZES.size() and _phase != "boot":
				pass
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "pose"
			_wait = 24
			_frame = 0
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
			_wait = 0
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
			_size_i += 1
			if _size_i < SIZES.size():
				_main.queue_free()
				_main = null
				_phase = "boot"
				_wait = 4
				return false
			_phase = "live_resize_boot"
			_wait = 2
			return false
		"live_resize_boot":
			if _main != null:
				_main.queue_free()
				_main = null
			var packed2 := load("res://scenes/main.tscn") as PackedScene
			_main = packed2.instantiate()
			root.add_child(_main)
			root.size = Vector2i(1920, 1080)
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", Vector2i(1920, 1080))
			_main.call_deferred("_enter_farm")
			_phase = "live_resize_pose"
			_wait = 24
			return false
		"live_resize_pose":
			if _main.has_method("pose_tutorial"):
				_main.call("pose_tutorial", "crew_assign")
			if _main.get("crew_card") != null:
				var crew_card2: Node = _main.get("crew_card")
				if crew_card2 is CanvasItem:
					(crew_card2 as CanvasItem).visible = false
			_phase = "live_resize_hold"
			_frame = 18
			_wait = 0
			return false
		"live_resize_hold":
			var crew2 := _main.find_child("CrewButton", true, false) as Control
			if crew2 != null:
				CaptureUtil.warp_pointer_hover(crew2)
			if _frame > 0:
				_frame -= 1
				_wait = 1
				return false
			_phase = "live_resize_mid"
			_wait = 6
			return false
		"live_resize_mid":
			root.size = Vector2i(1600, 900)
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", Vector2i(1600, 900))
			var view: FarmView = _main.get("view") as FarmView
			if view != null:
				view.refresh()
			_frame = 20
			_phase = "live_resize_warp"
			_wait = 0
			return false
		"live_resize_warp":
			var crew3 := _main.find_child("CrewButton", true, false) as Control
			if crew3 != null:
				CaptureUtil.warp_pointer_hover(crew3)
			if _frame > 0:
				_frame -= 1
				_wait = 1
				return false
			_phase = "live_resize_shot"
			_wait = 10
			return false
		"live_resize_shot":
			CaptureUtil.shoot_png(root, OUT, "pt8-crew-step4-live-resize-1600x900")
			root.size = Vector2i(1280, 720)
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", Vector2i(1280, 720))
			var view2: FarmView = _main.get("view") as FarmView
			if view2 != null:
				view2.refresh()
			_frame = 20
			_phase = "live_resize_warp2"
			_wait = 0
			return false
		"live_resize_warp2":
			var crew4 := _main.find_child("CrewButton", true, false) as Control
			if crew4 != null:
				CaptureUtil.warp_pointer_hover(crew4)
			if _frame > 0:
				_frame -= 1
				_wait = 1
				return false
			_phase = "live_resize_shot2"
			_wait = 8
			return false
		"live_resize_shot2":
			CaptureUtil.shoot_png(root, OUT, "pt8-crew-step4-live-resize-1280x720")
			print("PT8_REPROVE_CREW done")
			quit(0)
			return true
	return false
