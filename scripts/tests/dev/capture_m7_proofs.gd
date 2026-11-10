extends SceneTree

# Captures M7 tutorial / UX proofs into docs/proof/m7 at multiple resolutions.
const CaptureM7Assert = preload("res://scripts/tests/dev/capture_m7_assert.gd")
const OUT := "docs/proof/m7"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _main: Node
var _step := 0
var _phase := "boot"
var _size_i := 0
var _job_i := 0

var _jobs: Array[Dictionary] = [
	{"method": "pose_gated_nav", "tag": "nav-gated", "after": 12},
	{"method": "pose_scoop_chip", "tag": "scoop-chip", "after": 12},
	{"method": "pose_tutorial", "arg": "grow", "tag": "tutorial-grow", "after": 35},
	{"method": "pose_tutorial", "arg": "scoop_all", "tag": "tutorial-scoop_all", "after": 35},
	{"method": "pose_tutorial", "arg": "buy_upgrade", "tag": "tutorial-buy_upgrade", "after": 35},
	{"method": "pose_tutorial", "arg": "crew_assign", "tag": "tutorial-crew_assign", "after": 35},
	{"method": "pose_tutorial", "arg": "raid_quick", "tag": "tutorial-raid_quick", "after": 35},
	{"method": "pose_tutorial", "arg": "results", "tag": "tutorial-results", "after": 22},
	{"method": "pose_tutorial", "arg": "rebirth_preview", "tag": "tutorial-rebirth_preview", "after": 35},
	{"method": "pose_offline_welcome", "tag": "tutorial-away", "after": 15},
]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	_step += 1
	if _phase == "boot" and _step >= 2:
		var packed := load("res://scenes/main.tscn") as PackedScene
		_main = packed.instantiate()
		root.add_child(_main)
		_phase = "prep_size"
		_step = 0
		return false
	if _main == null:
		return false
	if _phase == "prep_size" and _step >= 2:
		if _size_i >= SIZES.size():
			print("CAPTURE_M7_PROOFS done ", OUT)
			quit(0)
			return true
		var sz := SIZES[_size_i]
		root.size = sz
		if _main.has_method("apply_window_size"):
			_main.call("apply_window_size", sz)
		_main.call_deferred("_enter_farm")
		_phase = "after_enter"
		_step = 0
		return false
	if _phase == "after_enter" and _step >= 25:
		_job_i = 0
		_phase = "invoke_job"
		_step = 0
		return false
	if _phase == "invoke_job":
		if _job_i >= _jobs.size():
			_hide_overlays()
			_size_i += 1
			_phase = "prep_size"
			_step = 0
			return false
		var job: Dictionary = _jobs[_job_i]
		var method := str(job.get("method", ""))
		_hide_overlays()
		if _main.has_method(method):
			if job.has("arg"):
				_main.call(method, str(job.get("arg", "")))
			else:
				_main.call(method)
		_phase = "wait_shot"
		_step = 0
		return false
	if _phase == "wait_shot":
		var job2: Dictionary = _jobs[_job_i]
		var need := int(job2.get("after", 30))
		if _step < need:
			return false
		var tag := str(job2.get("tag", "shot"))
		var ok := true
		match tag:
			"tutorial-grow":
				ok = CaptureM7Assert.tutorial_grow(_main)
			"nav-gated":
				ok = CaptureM7Assert.nav_gated(_main)
			"scoop-chip":
				ok = CaptureM7Assert.scoop_chip(_main)
			_:
				ok = true
		if not ok:
			push_error("CAPTURE_M7 abort — assert failed for " + tag)
			quit(1)
			return true
		var sz2 := SIZES[_size_i]
		var name := "%s-%dx%d" % [tag, sz2.x, sz2.y]
		var err := CaptureUtil.shoot_png(root, OUT, name)
		print("CAPTURE_M7 ", name, " err=", err)
		_job_i += 1
		_phase = "invoke_job"
		_step = 0
		return false
	if _step > 8000:
		push_error("CAPTURE_M7_PROOFS stalled in " + _phase)
		quit(1)
		return true
	return false


func _hide_overlays() -> void:
	if _main == null:
		return
	for prop in ["away", "confirm", "notice", "menu", "picker", "crew_card", "lab_card", "rebirth_card", "battle"]:
		var node: Variant = _main.get(prop)
		if node is CanvasItem:
			(node as CanvasItem).visible = false
