extends RefCounted

var expect: Callable
var root: Window
var shell: Node
var failed := false
var phase := "done_path"
var age := 0.0
var _frames := 0


func setup(host: SceneTree) -> void:
	expect = Callable(host, "expect")
	root = host.root
	_boot_shell()


func tick(delta: float) -> bool:
	if failed:
		return true
	age += maxf(delta, 1.0 / 60.0)
	if age > 25.0:
		_fail("rebirth coach play timed out at %s" % phase)
		return true
	if shell == null or not is_instance_valid(shell):
		_fail("rebirth coach shell missing")
		return true
	_frames += 1
	match phase:
		"done_path":
			if _frames > 2:
				shell.call("pose_tutorial", "rebirth_stay")
				shell.call("_sync_tutorial")
				phase = "stay_done_wait"
				_reset_frames()
		"stay_done_wait":
			if _frames < 4:
				return false
			_assert_stay_coach()
			var next := shell.find_child("TutorialNext", true, false) as BaseButton
			if next == null or not next.visible:
				return false
			next.pressed.emit()
			phase = "after_done"
			_reset_frames()
		"after_done":
			if _frames < 2:
				return false
			_assert_actions_back("done")
			_teardown_shell()
			_boot_shell()
			phase = "skip_path"
			age = 0.0
			_reset_frames()
		"skip_path":
			if _frames > 2:
				shell.call("pose_tutorial", "rebirth_stay")
				shell.call("_sync_tutorial")
				phase = "stay_skip_wait"
				_reset_frames()
		"stay_skip_wait":
			if _frames < 4:
				return false
			_assert_stay_coach()
			var skip := shell.find_child("CoachSkip", true, false) as BaseButton
			if skip == null or not skip.visible:
				return false
			skip.pressed.emit()
			phase = "after_skip"
			_reset_frames()
		"after_skip":
			if _frames < 2:
				return false
			_assert_actions_back("skip")
			_teardown_shell()
			return true
		_:
			return true
	return false


func _assert_stay_coach() -> void:
	var guide := shell.get("guide") as CanvasItem
	var card := shell.get("rebirth_card") as CanvasItem
	var actions := shell.find_child("RebirthActions", true, false) as CanvasItem
	expect.call(card != null and card.visible, "rebirth card stays open for what stays coach")
	expect.call(guide != null and guide.visible, "what stays coach shows with the card open")
	var keep := shell.find_child("RebirthClose", true, false) as BaseButton
	var rebirth_now := shell.find_child("DoRebirth", true, false) as BaseButton
	expect.call(actions != null and actions.visible, "rebirth actions stay visible during stays coach")
	expect.call(keep != null and keep.visible and keep.disabled, "keep it is disabled during stays coach")
	expect.call(rebirth_now != null and rebirth_now.visible and rebirth_now.disabled, "rebirth now is disabled during stays coach")


func _assert_actions_back(path: String) -> void:
	var actions := shell.find_child("RebirthActions", true, false) as CanvasItem
	var keep := shell.find_child("RebirthClose", true, false) as BaseButton
	var rebirth_now := shell.find_child("DoRebirth", true, false) as BaseButton
	expect.call(actions != null and actions.visible, "rebirth actions return after %s on what stays" % path)
	expect.call(keep != null and keep.visible and not keep.disabled, "keep it is enabled after %s" % path)
	expect.call(rebirth_now != null and rebirth_now.visible and not rebirth_now.disabled, "rebirth now is pressable after %s" % path)


func _boot_shell() -> void:
	_teardown_shell()
	shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.name = "RebirthCoachShell"
	root.add_child(shell)
	shell.call("apply_window_size", Vector2i(1280, 720))
	shell.set("_screen", "farm")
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