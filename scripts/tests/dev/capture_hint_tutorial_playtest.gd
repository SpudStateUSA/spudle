extends SceneTree

const SIZES := [
	Vector2i(1024, 576),
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var main: Node
var phase := "boot"
var size_i := 0
var out_dir := ""
var _wait_frames := 0
var _skipped := false


func _init() -> void:
	out_dir = OS.get_environment("SPUD_HINT_CAPTURE_OUT")
	if out_dir == "":
		_fail("SPUD_HINT_CAPTURE_OUT required")
	DirAccess.make_dir_recursive_absolute(out_dir)


func _process(_delta: float) -> bool:
	match phase:
		"boot":
			OS.set_environment("SPUD_SAVE", "user://hint_capture_fresh.json")
			var save := ProjectSettings.globalize_path("user://hint_capture_fresh.json")
			if FileAccess.file_exists(save):
				DirAccess.remove_absolute(save)
			var packed := load("res://scenes/main.tscn") as PackedScene
			if packed == null:
				_fail("main scene failed to load")
			main = packed.instantiate()
			root.add_child(main)
			phase = "play"
		"play":
			if _shown("FarmView"):
				if not _skipped:
					phase = "skip"
					_wait_frames = 0
				else:
					main.call("apply_window_size", SIZES[size_i])
					_phase_wait_shot()
			elif _shown("PlayButton"):
				_click(_must("PlayButton"))
			else:
				_wait_frames += 1
				if _wait_frames > 400:
					_fail("title did not reach farm")
		"skip":
			var skip_btn := main.find_child("CoachSkip", true, false) as Button
			if skip_btn != null and skip_btn.visible:
				_click(skip_btn)
				_skipped = true
				phase = "play"
				_wait_frames = 0
			else:
				_wait_frames += 1
				if _wait_frames > 120:
					_fail("CoachSkip did not appear on fresh farm")
		"wait_shot":
			_wait_frames += 1
			if _wait_frames < 12:
				return false
			_save_png()
			size_i += 1
			if size_i >= SIZES.size():
				print("HINT_CAPTURE_DONE %d" % SIZES.size())
				quit(0)
				return true
			main.call("apply_window_size", SIZES[size_i])
			var view: FarmView = main.get("view")
			if view != null:
				view.refresh()
			_phase_wait_shot()
	return false


func _phase_wait_shot() -> void:
	phase = "wait_shot"
	_wait_frames = 0


func _save_png() -> void:
	var sz: Vector2i = SIZES[size_i]
	var img := root.get_viewport().get_texture().get_image()
	var path := "%s/fresh-save-collection-tip-skip-%dx%d.png" % [out_dir, sz.x, sz.y]
	var err := img.save_png(path)
	if err != OK:
		_fail("save_png failed %s err %d" % [path, err])
	print("HINT_CAPTURE %s" % path)


func _shown(name: String) -> bool:
	var n := main.find_child(name, true, false)
	return n != null and n.visible


func _must(name: String) -> Control:
	var n := main.find_child(name, true, false) as Control
	if n == null:
		_fail("missing " + name)
	return n


func _click(node: Control) -> void:
	var at := node.get_global_rect().get_center()
	var vp := node.get_viewport()
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = at
	down.global_position = at
	vp.push_input(down, true)
	var up := down.duplicate() as InputEventMouseButton
	up.pressed = false
	vp.push_input(up, true)


func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)