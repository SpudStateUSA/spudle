extends SceneTree

var _sizes: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]
var _proof_sizes: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1440)]
var _tabs: PackedStringArray = ["audio", "video", "controls", "gameplay", "accessibility"]
var _main: Node
var _step := 0
var _phase := "boot"
var _size_i := 0
var _tab_i := 0
var _out := ""
var _store := ""


func _init() -> void:
	_out = OS.get_environment("SPUD_OUT")
	if _out == "":
		_out = "docs/proof/m7"
	_store = OS.get_environment("SPUD_STORE")
	if _store == "":
		_store = "<store>/media/m7-playtest4-settings"
	DirAccess.make_dir_recursive_absolute(_out)
	DirAccess.make_dir_recursive_absolute(_store)


func _process(_delta: float) -> bool:
	_step += 1
	if _phase == "boot" and _step == 2:
		var packed := load("res://scenes/main.tscn") as PackedScene
		_main = packed.instantiate()
		root.add_child(_main)
		_phase = "resize"
		_step = 0
		return false
	if _main == null:
		if _step > 30:
			print("CAPTURE main scene never started")
			quit(1)
		return false
	if _phase == "resize" and _step >= 2:
		root.size = _sizes[_size_i]
		_main.apply_window_size(_sizes[_size_i])
		root.size = _sizes[_size_i]
		_phase = "farm"
		_step = 0
		return false
	if _phase == "farm" and _step >= 10:
		_shoot("farm-%dx%d" % [_sizes[_size_i].x, _sizes[_size_i].y])
		_print_scale()
		if _sizes[_size_i] == Vector2i(1280, 720):
			_phase = "tab"
			_tab_i = 0
		elif _proof_sizes.has(_sizes[_size_i]):
			_phase = "tab"
			_tab_i = 0
		else:
			_phase = "settings-one"
		_step = 0
		return false
	if _phase == "tab" and _step >= 2:
		_main.open_settings_tab(_tabs[_tab_i])
		_phase = "tab-shot"
		_step = 0
		return false
	if _phase == "tab-shot" and _step >= 3:
		var tag := "settings-%s-%dx%d" % [_tabs[_tab_i], _sizes[_size_i].x, _sizes[_size_i].y]
		_shoot(tag)
		if _proof_sizes.has(_sizes[_size_i]) and (_tab_i == 0 or _tab_i == 2):
			_copy_store(tag + ".png")
		_tab_i += 1
		if _tab_i >= _tabs.size():
			_advance_size()
		else:
			_phase = "tab"
			_step = 0
		return false
	if _phase == "settings-one" and _step >= 2:
		_main.open_settings_tab("video")
		_phase = "settings-shot"
		_step = 0
		return false
	if _phase == "settings-shot" and _step >= 3:
		_shoot("settings-video-%dx%d" % [_sizes[_size_i].x, _sizes[_size_i].y])
		_advance_size()
		return false
	if _step > 120:
		print("CAPTURE stalled in ", _phase)
		quit(1)
	return false


func _advance_size() -> void:
	_size_i += 1
	if _size_i >= _sizes.size():
		print("CAPTURE done ", _out)
		quit(0)
		return
	if _main != null:
		root.remove_child(_main)
		_main.free()
		_main = null
	_phase = "boot"
	_step = 0


func _shoot(name: String) -> void:
	var image := root.get_texture().get_image()
	if image == null:
		print("CAPTURE null ", name)
		return
	var path := _out.path_join(name + ".png")
	var err := image.save_png(path)
	print("CAPTURE ", name, " ", image.get_width(), "x", image.get_height(), " err=", err, " ", path)


func _copy_store(filename: String) -> void:
	var source := _out.path_join(filename)
	if not FileAccess.file_exists(source):
		return
	var dest := _store.path_join(filename)
	DirAccess.copy_absolute(source, dest)


func _print_scale() -> void:
	var window := root as Window
	var size := DisplayServer.window_get_size()
	print(
		"SCALE size=%dx%d root=%dx%d canvas_scale=%.3f stretch=%s"
		% [
			size.x,
			size.y,
			window.size.x,
			window.size.y,
			DisplayScale.uniform_scale(size),
			str(window.content_scale_stretch),
		]
	)
