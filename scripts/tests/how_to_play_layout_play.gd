extends RefCounted

const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1024, 576),
	Vector2i(2560, 1440),
]

var expect: Callable
var root: Window
var shell: Node
var failed := false
var phase := "boot"
var size_i := 0
var age := 0.0
var _frames := 0
var _h_first := 0.0
var _h_reopen := 0.0


func setup(host: SceneTree) -> void:
	expect = Callable(host, "expect")
	root = host.root
	_boot_shell()


func tick(delta: float) -> bool:
	if failed:
		return true
	age += maxf(delta, 1.0 / 60.0)
	if age > 30.0:
		_fail("how to play layout play timed out at %s size %s" % [phase, str(SIZES[size_i])])
		return true
	if shell == null or not is_instance_valid(shell):
		_fail("how to play shell missing")
		return true
	_frames += 1
	match phase:
		"boot":
			if _frames > 2:
				phase = "open_first"
				_reset_frames()
		"open_first":
			shell.call("pose_settings")
			var help := shell.find_child("HowToPlay", true, false) as BaseButton
			if help == null:
				return false
			if _frames <= 1:
				return false
			if _frames == 2:
				help.pressed.emit()
			if _frames < 5:
				return false
			_assert_first_open()
			phase = "close"
			_reset_frames()
		"close":
			if _frames < 1:
				return false
			var back := shell.find_child("HowToClose", true, false) as BaseButton
			if back != null:
				back.pressed.emit()
			phase = "open_second"
			_reset_frames()
		"open_second":
			if _frames < 1:
				return false
			var help2 := shell.find_child("HowToPlay", true, false) as BaseButton
			if help2 == null:
				return false
			if _frames == 1:
				help2.pressed.emit()
			if _frames < 4:
				return false
			_assert_reopen()
			if _finish_size():
				return true
			return false
		_:
			return true
	return false


func _assert_first_open() -> void:
	var panel := shell.find_child("HowToPanel", true, false) as Control
	var column := shell.find_child("HowToColumn", true, false) as Control
	var back := shell.find_child("HowToClose", true, false) as Control
	expect.call(panel != null and column != null and back != null, "how to play builds its card at %s" % str(SIZES[size_i]))
	if panel == null:
		_fail("how to panel missing on first open")
		return
	_h_first = panel.custom_minimum_size.y
	var gap_below := 999.0
	if back != null:
		gap_below = panel.get_global_rect().end.y - back.get_global_rect().end.y
	expect.call(gap_below <= 40.0 + 0.5, "how to play keeps padding tight on first open at %s got %.1f below back" % [str(SIZES[size_i]), gap_below])


func _assert_reopen() -> void:
	var panel := shell.find_child("HowToPanel", true, false) as Control
	if panel == null:
		_fail("how to panel missing on reopen")
		return
	_h_reopen = panel.custom_minimum_size.y
	expect.call(absf(_h_first - _h_reopen) <= 2.0, "how to play first open matches reopen at %s got first %.1f reopen %.1f" % [str(SIZES[size_i]), _h_first, _h_reopen])


func _finish_size() -> bool:
	_teardown_shell()
	size_i += 1
	if size_i >= SIZES.size():
		return true
	_boot_shell()
	phase = "boot"
	age = 0.0
	return false


func _boot_shell() -> void:
	_teardown_shell()
	shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.name = "HowToPlayShell"
	root.add_child(shell)
	shell.call("apply_window_size", SIZES[size_i])
	var settings: GameSettings = shell.get("settings") as GameSettings
	if settings != null:
		settings.hold_to_confirm = false


func _teardown_shell() -> void:
	if shell != null and is_instance_valid(shell):
		shell.queue_free()
	shell = null
	_frames = 0


func _reset_frames() -> void:
	_frames = 0


func _fail(msg: String) -> void:
	failed = true
	expect.call(false, msg)