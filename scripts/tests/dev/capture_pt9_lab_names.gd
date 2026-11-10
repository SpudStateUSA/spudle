extends SceneTree

const OUT := "docs/proof/pt9"

var _main: Node
var _step := 0
var _phase := "boot"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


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
	if _phase == "wait" and _step >= 20:
		var cat := Catalog.load_dir("res://data")
		var state: FarmState = _main.get("state")
		if state != null and cat.error == "":
			Tutorial.finish(state)
			state.tutorial_done = true
			state.rebirths = 2
			state.brains = 900.0
			state.coins = 900.0
			state.unlocked["plain_potato"] = true
			state.unlocked["shambler_russet"] = true
			state.unlocked["sleepy_russet"] = true
			state.unlocked["tart_rot"] = false
			var view: FarmView = _main.find_child("FarmView", true, false) as FarmView
			if view != null:
				view.refresh()
		_main.call("pose_lab")
		_phase = "shot"
		_step = 0
		return false
	if _phase == "shot" and _step >= 10:
		var err := CaptureUtil.shoot_png(root, OUT, "pt9-lab-names-1920x1080")
		print("CAPTURE_PT9_LAB_NAMES err=", err)
		quit(0 if err == OK else 1)
		return true
	if _step > 4000:
		push_error("CAPTURE_PT9_LAB_NAMES stalled")
		quit(1)
		return true
	return false
