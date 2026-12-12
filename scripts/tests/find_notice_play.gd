extends RefCounted

const NavHintContrast = preload("res://scripts/tests/nav_hint_contrast.gd")

var expect: Callable
var root: Window
var shell: Node
var failed := false
var phase := "boot_done"
var age := 0.0
var _frames := 0
var _hint_probe: SubViewport = null


func setup(host: SceneTree) -> void:
	expect = Callable(host, "expect")
	root = host.root
	_boot("done")


func tick(_delta: float) -> bool:
	if failed:
		return true
	age += 0.016
	if age > 30.0:
		_fail("find notice play timed out at %s" % phase)
		return true
	if shell == null or not is_instance_valid(shell):
		_fail("find notice shell missing")
		return true
	_frames += 1
	match phase:
		"boot_done":
			if _frames < 8:
				return false
			var state = shell.get("state")
			Tutorial.finish(state)
			var notice_ctl := shell.get("notice") as Control
			if notice_ctl != null:
				notice_ctl.visible = false
			state.pending_finds = PackedStringArray(["specs"])
			shell.call("_present_finds")
			phase = "assert_done"
			_frames = 0
		"assert_done":
			if _frames < 3:
				return false
			var card := shell.get("notice_card") as Control
			if card != null and card.has_meta("center_wait") and _frames < 36:
				return false
			if shell.find_child("PortraitFrame_specs", true, false) == null and _frames < 36:
				return false
			if _frames < 12:
				return false
			_assert_find("done")
			_shot("find-done")
			_close_find()
			phase = "prep_skip"
			_frames = 0
		"prep_skip":
			if _frames < 6:
				return false
			var state = shell.get("state")
			state.tutorial_done = false
			state.tutorial_step = 0
			state.tutorial_replay = false
			state.pending_finds = PackedStringArray(["specs"])
			shell.call("_present_finds")
			expect.call(shell.get("_deferred_finds").size() > 0, "specs find defers until tutorial ends")
			shell.call("skip_tutorial")
			phase = "assert_skip"
			_frames = 0
		"assert_skip":
			var skip_card := shell.get("notice_card") as Control
			if skip_card != null and skip_card.has_meta("center_wait") and _frames < 36:
				return false
			if _frames < 12:
				return false
			_assert_find("skip")
			_shot("find-skip")
			_close_find()
			phase = "prep_hint"
			_frames = 0
		"prep_hint":
			if _frames < 6:
				return false
			var state = shell.get("state")
			Tutorial.finish(state)
			state.rebirths = 0
			shell.set("_screen", "farm")
			shell.call("_enter_farm")
			var view = shell.get("view")
			if view != null:
				view.call("refresh")
			var lab := shell.find_child("LabButton", true, false) as BaseButton
			if lab != null:
				lab.pressed.emit()
			phase = "assert_hint"
			_frames = 0
		"assert_hint":
			if _frames < 4:
				return false
			var tip0 := shell.find_child("NavTip", true, false) as Label
			if tip0 == null or not tip0.visible:
				return false
			if _hint_probe == null:
				_hint_probe = NavHintContrast.mount_probe(shell, tip0)
				return false
			if _frames < 10:
				return false
			_assert_hint()
			_shot("nav-hint")
			if _hint_probe != null and is_instance_valid(_hint_probe):
				_hint_probe.queue_free()
			_hint_probe = null
			_teardown()
			return true
	return false


func _close_find() -> void:
	var fine := shell.find_child("Fine", true, false) as BaseButton
	if fine != null:
		fine.pressed.emit()


func _assert_find(path: String) -> void:
	var notice := shell.find_child("LaterNotice", true, false) as Control
	var card := shell.get("notice_card") as Control
	var title := shell.find_child("FindTitle", true, false) as Label
	var fine := shell.find_child("Fine", true, false) as Control
	var art := shell.find_child("FindArt", true, false) as Control
	var portrait: Control = null
	if art != null:
		portrait = art.find_child("PortraitFrame_specs", true, false) as Control
	var find_row := shell.find_child("FindRow", true, false) as Control
	expect.call(
		notice != null and notice.visible and find_row != null and find_row.visible,
		"specs find notice is open on the %s path" % path
	)
	if card == null or title == null or fine == null or portrait == null:
		expect.call(false, "specs find notice builds on the %s path" % path)
		return
	var card_rect := card.get_global_rect()
	var title_lines := title.get_line_count()
	expect.call(title_lines == 1, "%s find title stays on one line got %d" % [path, title_lines])
	expect.call(absf(card_rect.size.x - 372.0) <= 12.0, "%s find card width %.0f" % [path, card_rect.size.x])
	expect.call(absf(card_rect.size.y - 184.0) <= 16.0, "%s find card hugs content got %.0f" % [path, card_rect.size.y])
	if art != null and title != null:
		art.force_update_transform()
		title.force_update_transform()
		expect.call(
			art.position.x + art.size.x <= title.position.x + 4.0,
			"%s bust sits left of the title" % path
		)
	var fine_rect := fine.get_global_rect()
	expect.call(
		fine_rect.position.x >= card_rect.position.x - 1.0
		and fine_rect.position.y >= card_rect.position.y - 1.0
		and fine_rect.end.x <= card_rect.end.x + 1.0
		and fine_rect.end.y <= card_rect.end.y + 1.0,
		"%s fine sits inside the frame" % path
	)


func _assert_hint() -> void:
	var tip := shell.find_child("NavTip", true, false) as Label
	var plate := shell.find_child("NavHintPlate", true, false) as Panel
	expect.call(
		tip != null and plate != null and plate.visible and tip.text == "Lab opens after your first rebirth.",
		"locked lab shows its unlock line on the farm"
	)
	if tip == null or plate == null:
		return
	var image: Image = NavHintContrast.probe_image(_hint_probe)
	if image == null or image.get_width() <= 2:
		var vp := shell.get_viewport()
		if vp != null:
			var tex := vp.get_texture()
			if tex != null:
				image = tex.get_image()
	expect.call(image != null and image.get_width() > 2, "locked nav hint render for contrast")
	if image != null:
		var ratio: float = NavHintContrast.stroke_median_contrast(image, tip, plate)
		expect.call(ratio >= 4.5, "locked nav hint median stroke clears 4.5:1 on backing got %.2f" % ratio)


func _boot(tag: String) -> void:
	_teardown()
	var path := "user://find_notice_%s.json" % tag
	OS.set_environment("SPUD_SAVE", path)
	var abs := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs):
		DirAccess.remove_absolute(abs)
	shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.name = "FindNoticeShell"
	root.add_child(shell)
	shell.call("apply_window_size", Vector2i(1280, 720))
	var settings: GameSettings = shell.get("settings") as GameSettings
	if settings != null:
		settings.reduced_flashing = true
	age = 0.0
	_frames = 0


func _teardown() -> void:
	if _hint_probe != null and is_instance_valid(_hint_probe):
		_hint_probe.queue_free()
	_hint_probe = null
	if shell != null and is_instance_valid(shell):
		shell.queue_free()
	shell = null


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
	DirAccess.make_dir_recursive_absolute("/tmp/spud-r7")
	image.save_png("/tmp/spud-r7/%s.png" % label)


func _fail(msg: String) -> void:
	failed = true
	expect.call(false, msg)