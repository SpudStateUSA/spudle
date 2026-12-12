extends RefCounted

var expect: Callable
var root: Window
var shell: Node
var failed := false
var phase := "done_path"
var age := 0.0
var _frames := 0
var _coach_keep := Rect2()
var _coach_now := Rect2()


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
			_shot("rebirth-coach-locked")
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
			_shot("rebirth-coach-after-done")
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
			phase = "cooldown"
			_reset_frames()
		"cooldown":
			if _frames < 12:
				return false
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
	var keep_btn := keep as Button
	var now_btn := rebirth_now as Button
	expect.call(keep_btn != null and keep_btn.icon == null and now_btn != null and now_btn.icon == null, "coach lock does not add a lock icon")
	if keep != null:
		_coach_keep = keep.get_global_rect()
	if rebirth_now != null:
		_coach_now = rebirth_now.get_global_rect()


func _assert_actions_back(path: String) -> void:
	var actions := shell.find_child("RebirthActions", true, false) as CanvasItem
	var keep := shell.find_child("RebirthClose", true, false) as BaseButton
	var rebirth_now := shell.find_child("DoRebirth", true, false) as BaseButton
	expect.call(actions != null and actions.visible, "rebirth actions return after %s on what stays" % path)
	expect.call(keep != null and keep.visible and not keep.disabled, "keep it is enabled after %s" % path)
	expect.call(rebirth_now != null and rebirth_now.visible and not rebirth_now.disabled, "rebirth now is pressable after %s" % path)
	if path == "done" and keep != null and rebirth_now != null:
		var keep_now := keep.get_global_rect()
		var now_now := rebirth_now.get_global_rect()
		expect.call(keep_now.is_equal_approx(_coach_keep), "keep it rect matches the coach position after done coach %s after %s" % [_coach_keep, keep_now])
		expect.call(now_now.is_equal_approx(_coach_now), "rebirth now rect matches the coach position after done coach %s after %s" % [_coach_now, now_now])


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
		settings.reduced_flashing = true


func _teardown_shell() -> void:
	if shell != null and is_instance_valid(shell):
		shell.queue_free()
	shell = null
	_frames = 0


func _reset_frames() -> void:
	_frames = 0


func _shot(label: String) -> void:
	var vp := shell.get_viewport()
	if vp == null:
		return
	var tex := vp.get_texture()
	if tex == null:
		return
	var image := tex.get_image()
	if image == null or image.get_width() < 2:
		return
	DirAccess.make_dir_recursive_absolute("/tmp/spud-r5")
	image.save_png("/tmp/spud-r5/%s.png" % label)


func _fail(msg: String) -> void:
	failed = true
	expect.call(false, msg)