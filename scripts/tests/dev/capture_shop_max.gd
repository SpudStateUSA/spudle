extends SceneTree

const OUT := "docs/proof/shop-max"

var _main: Node
var _step := 0
var _phase := "boot"
var _index := 0
var _plan: Array = []


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PROOF", "1")
	DirAccess.make_dir_recursive_absolute(OUT)
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		var tag := "%dx%d" % [size.x, size.y]
		_plan.append({"size": size, "name": "shop-max-batch-%s" % tag, "pose": "pose_shop_max_batch_button"})
		_plan.append({"size": size, "name": "shop-unaffordable-max-%s" % tag, "pose": "pose_shop_unaffordable_max"})
		_plan.append({"size": size, "name": "shop-unaffordable-1x-%s" % tag, "pose": "pose_shop_unaffordable_1x"})
		_plan.append({"size": size, "name": "shop-long-max-label-%s" % tag, "pose": "pose_shop_long_max_label"})
		_plan.append({"size": size, "name": "farm-upgrade-confirm-cancelled-%s" % tag, "pose": "pose_upgrade_farm_confirm_cancelled"})
		_plan.append({"size": size, "name": "farm-upgrade-confirm-find-open-%s" % tag, "pose": "pose_upgrade_farm_confirm_find_open"})
		_plan.append({"size": size, "name": "farm-upgrade-confirm-find-closed-%s" % tag, "pose": "pose_upgrade_farm_confirm_find_closed"})
		_plan.append({"size": size, "name": "rebirth-confirm-cancelled-%s" % tag, "pose": "pose_rebirth_confirm_cancelled"})


func _process(_delta: float) -> bool:
	_step += 1
	if _phase == "boot" and _step >= 2:
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		_phase = "resize"
		_step = 0
		return false
	if _main == null:
		return false
	if _index >= _plan.size():
		quit(0)
		return true
	if _phase == "resize" and _step == 1:
		var size: Vector2i = _plan[_index].size
		root.size = size
		DisplayServer.window_set_size(size)
		if _main.has_method("apply_window_size"):
			_main.call("apply_window_size", size)
		if _main.has_method("_enter_farm"):
			_main.call("_enter_farm")
		_phase = "settle"
		_step = 0
		return false
	if _phase == "settle" and _step >= 18:
		_phase = "pose"
		_step = 0
		return false
	if _phase == "pose" and _step == 1:
		var pose := str(_plan[_index].pose)
		if _main.has_method(pose):
			_main.call(pose)
		_phase = "shot"
		_step = 0
		return false
	if _phase == "shot" and _step >= 12:
		var shot: Dictionary = _plan[_index]
		var err := CaptureUtil.shoot_png(root, OUT, str(shot.name))
		if err != OK:
			push_error("CAPTURE_SHOP_MAX failed " + str(shot.name))
			quit(1)
			return true
		_index += 1
		_phase = "resize"
		_step = 0
		return false
	return false