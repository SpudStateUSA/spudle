extends SceneTree

const OUT := "docs/proof/pt9"
var _tag := "pt9-farm-mounds-after-1920x1080"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for a in OS.get_cmdline_args():
		if a.begins_with("--tag="):
			_tag = a.substr(6)


var _main: Node
var _step := 0
var _phase := "boot"


func _process(_delta: float) -> bool:
	_step += 1
	if _phase == "boot" and _step >= 2:
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		root.size = Vector2i(1920, 1080)
		if _main.has_method("apply_window_size"):
			_main.call("apply_window_size", root.size)
		_main.call_deferred("_enter_farm")
		_phase = "wait"
		_step = 0
		return false
	if _main == null:
		return false
	if _phase == "wait" and _step >= 24:
		var state: FarmState = _main.get("state")
		if state != null:
			Tutorial.finish(state)
			var view: FarmView = _main.find_child("FarmView", true, false) as FarmView
			if view != null:
				view.refresh()
		_phase = "shot"
		_step = 0
		return false
	if _phase == "shot" and _step >= 8:
		var err := CaptureUtil.shoot_png(root, OUT, _tag)
		print("CAPTURE_PT9_FARM_MOUNDS ", _tag, " err=", err)
		quit(0 if err == OK else 1)
		return true
	if _step > 4000:
		push_error("CAPTURE_PT9_FARM_MOUNDS stalled")
		quit(1)
		return true
	return false
