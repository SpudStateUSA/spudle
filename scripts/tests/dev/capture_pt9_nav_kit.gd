extends SceneTree

const OUT := "docs/proof/pt9"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080)]

var _main: Node
var _step := 0
var _phase := "boot"
var _size_i := 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	_step += 1
	if _phase == "boot" and _step >= 2:
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		_phase = "size"
		_step = 0
		return false
	if _main == null:
		return false
	if _phase == "size":
		if _size_i >= SIZES.size():
			print("CAPTURE_PT9_NAV done ", OUT)
			quit(0)
			return true
		var sz := SIZES[_size_i]
		root.size = sz
		if _main.has_method("apply_window_size"):
			_main.call("apply_window_size", sz)
		_main.call_deferred("_enter_farm")
		_phase = "wait"
		_step = 0
		return false
	if _phase == "wait" and _step >= 20:
		var state: FarmState = _main.get("state")
		if state != null:
			Tutorial.finish(state)
			var view: FarmView = _main.find_child("FarmView", true, false) as FarmView
			if view != null:
				view.refresh()
		var sz2 := SIZES[_size_i]
		var name := "pt9-nav-kit-%dx%d" % [sz2.x, sz2.y]
		var err := CaptureUtil.shoot_png(root, OUT, name)
		print("CAPTURE_PT9_NAV ", name, " err=", err)
		_size_i += 1
		_phase = "size"
		_step = 0
		return false
	if _step > 4000:
		push_error("CAPTURE_PT9_NAV stalled")
		quit(1)
		return true
	return false
