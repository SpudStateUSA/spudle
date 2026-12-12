extends RefCounted

var expect: Callable
var root: Window
var shell: Node
var failed := false
var phase := "boot_done"
var age := 0.0
var _frames := 0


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
			if _frames < 4:
				return false
			var state = shell.get("state")
			Tutorial.finish(state)
			state.pending_finds = PackedStringArray(["specs"])
			shell.call("_present_finds")
			phase = "assert_done"
			_frames = 0
		"assert_done":
			if _frames < 3:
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
			if _frames < 6:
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
			var view = shell.get("view")
			if view != null:
				view.call("refresh")
			var lab := shell.find_child("LabButton", true, false) as BaseButton
			if lab != null:
				lab.pressed.emit()
			phase = "assert_hint"
			_frames = 0
		"assert_hint":
			if _frames < 3:
				return false
			_assert_hint()
			_shot("nav-hint")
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
	expect.call(notice != null and notice.visible, "specs find notice is open on the %s path" % path)
	if card == null or title == null or fine == null or portrait == null:
		expect.call(false, "specs find notice builds on the %s path" % path)
		return
	var card_rect := card.get_global_rect()
	var inner := ShellLayout.panel_frame_inner_rect(card as Panel)
	var title_lines := title.get_line_count()
	expect.call(title_lines == 1, "%s find title stays on one line got %d" % [path, title_lines])
	expect.call(card_rect.size.x <= 380.0, "%s find card width %.0f" % [path, card_rect.size.x])
	expect.call(card_rect.size.y <= 200.0 and card_rect.size.y > 72.0, "%s find card hugs content got %.0f" % [path, card_rect.size.y])
	var port := portrait.get_global_rect()
	var corner := Rect2(inner.position, Vector2(36, 36))
	expect.call(port.intersects(corner), "%s portrait overlaps the card corner" % path)
	expect.call(
		port.position.x - inner.position.x < 24.0 and port.position.y - inner.position.y < 24.0,
		"%s portrait sits on the top-left corner" % path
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
	expect.call(tip != null and tip.visible and tip.text == "Lab opens after your first rebirth.", "locked lab shows its unlock line on the farm")
	if tip == null:
		return
	var ink := tip.label_settings.font_color if tip.label_settings != null else tip.get_theme_color("font_color")
	var node: Node = tip
	while node is CanvasItem:
		var item := node as CanvasItem
		ink = Color(
			ink.r * item.modulate.r * item.self_modulate.r,
			ink.g * item.modulate.g * item.self_modulate.g,
			ink.b * item.modulate.b * item.self_modulate.b,
			ink.a * item.modulate.a * item.self_modulate.a
		)
		node = node.get_parent()
	var image := root.get_texture().get_image()
	var bg := Color("774c20")
	if image != null:
		var rect := tip.get_global_rect()
		var sample := Vector2i(int(rect.position.x) + 4, int(rect.position.y) - 6)
		sample.x = clampi(sample.x, 0, image.get_width() - 1)
		sample.y = clampi(sample.y, 0, image.get_height() - 1)
		bg = image.get_pixel(sample.x, sample.y)
	if ink.a < 0.999:
		ink = Color(
			ink.r * ink.a + bg.r * (1.0 - ink.a),
			ink.g * ink.a + bg.g * (1.0 - ink.a),
			ink.b * ink.a + bg.b * (1.0 - ink.a),
			1.0
		)
	expect.call(ShellTheme.contrast_ratio(ink, bg) >= 4.5, "locked nav hint drawn ink clears 4.5:1 ink %s on %s" % [ink, bg])
	if image != null:
		var rect := tip.get_global_rect()
		var glyph := bg
		var best := -1.0
		var x0 := clampi(int(rect.position.x), 0, image.get_width() - 1)
		var x1 := clampi(int(rect.end.x), 0, image.get_width())
		var y0 := clampi(int(rect.position.y), 0, image.get_height() - 1)
		var y1 := clampi(int(rect.end.y), 0, image.get_height())
		for y in range(y0, y1, 2):
			for x in range(x0, x1, 2):
				var px := image.get_pixel(x, y)
				var lum := px.r * 0.2126 + px.g * 0.7152 + px.b * 0.0722
				if lum > best:
					best = lum
					glyph = px
		expect.call(ShellTheme.contrast_ratio(glyph, bg) >= 4.5, "locked nav hint pixels clear 4.5:1 glyph %s on %s" % [glyph, bg])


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
	DirAccess.make_dir_recursive_absolute("/tmp/spud-r5")
	image.save_png("/tmp/spud-r5/%s.png" % label)


func _fail(msg: String) -> void:
	failed = true
	expect.call(false, msg)