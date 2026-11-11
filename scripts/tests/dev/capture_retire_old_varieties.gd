extends SceneTree

const OUT := "docs/proof/retire-old-varieties"
const WINDOWS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080)]

var _main: Node
var _step := 0
var _phase := "boot"
var _window_i := 0
var _card := "lab"


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PROOF", "1")
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	_step += 1
	if _phase == "boot" and _step >= 2:
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		_size_and_pose()
		_phase = "wait"
		_step = 0
		return false
	if _main == null:
		return false
	if _phase == "wait" and _step >= 45:
		_pose_midgame()
		_phase = "shot"
		_step = 0
		return false
	if _phase == "shot" and _step >= 20:
		var win := WINDOWS[_window_i]
		var name := "%s-%dx%d" % [_card, win.x, win.y]
		var err := CaptureUtil.shoot_png(root, OUT, name)
		print("CAPTURE_RETIRE ", name, " err=", err)
		if err != OK:
			quit(1)
			return true
		if _card == "lab":
			_card = "collection"
			if _main.has_method("pose_crew"):
				_main.call("pose_crew")
			_phase = "wait"
			_step = 0
			return false
		if _card == "collection":
			_card = "raid"
			if _main.has_method("pose_raid_picker"):
				_main.call("pose_raid_picker", true)
			_phase = "wait"
			_step = 0
			return false
		_window_i += 1
		if _window_i >= WINDOWS.size():
			quit(0)
			return true
		_card = "lab"
		_size_and_pose()
		_phase = "wait"
		_step = 0
		return false
	if _step > 8000:
		push_error("CAPTURE_RETIRE stalled")
		quit(1)
		return true
	return false


func _size_and_pose() -> void:
	var win := WINDOWS[_window_i]
	root.size = win
	DisplayServer.window_set_size(win)
	if _main.has_method("apply_window_size"):
		_main.call("apply_window_size", win)
	_main.call_deferred("_enter_farm")
	if _main.has_method("pose_lab"):
		_main.call("pose_lab")


func _pose_midgame() -> void:
	var cat := Catalog.load_dir("res://data")
	var state: FarmState = _main.get("state")
	if state == null or cat.error != "":
		return
	Tutorial.finish(state)
	state.tutorial_done = true
	state.rebirths = 2
	state.brains = 900.0
	state.coins = 900.0
	state.unlocked["plain_potato"] = true
	state.unlocked["shambler_russet"] = true
	state.army["plain_potato"] = 6
	state.army["shambler_russet"] = 4
	for role_id in ["anchor", "brick", "cannonball"]:
		state.unlocked[role_id] = true
	var view: FarmView = _main.find_child("FarmView", true, false) as FarmView
	if view != null:
		view.refresh()
	match _card:
		"lab":
			if _main.has_method("pose_lab"):
				_main.call("pose_lab")
		"collection":
			if _main.has_method("pose_crew"):
				_main.call("pose_crew")
		"raid":
			if _main.has_method("pose_raid_picker"):
				_main.call("pose_raid_picker", true)
