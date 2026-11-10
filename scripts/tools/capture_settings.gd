extends SceneTree

const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1440)]
const TABS: PackedStringArray = ["audio", "video", "controls", "gameplay", "accessibility"]

var _out := ""
var _store := ""
var _main: Node
var _size_i := 0
var _tab_i := 0
var _wait := 0
var _phase := "boot"
var _once := false
var _once_tab := "audio"
var _once_size := Vector2i(1920, 1080)
var _once_tag := ""


func _init() -> void:
	_out = OS.get_environment("SPUD_OUT")
	if _out == "":
		_out = "docs/proof/m7"
	_store = OS.get_environment("SPUD_STORE")
	if _store == "":
		_store = "<store>/media/m7-playtest4-settings"
	DirAccess.make_dir_recursive_absolute(_out)
	if _store != "":
		DirAccess.make_dir_recursive_absolute(_store)
	var tab_env := OS.get_environment("SPUD_TAB")
	if tab_env != "":
		_once = true
		OS.set_environment("SPUD_CAPTURE", "1")
		_once_tab = tab_env
		var w := int(OS.get_environment("SPUD_W"))
		var h := int(OS.get_environment("SPUD_H"))
		if w > 0 and h > 0:
			_once_size = Vector2i(w, h)
		_once_tag = "settings-%s-%dx%d" % [_once_tab, _once_size.x, _once_size.y]
		_phase = "once_boot"


func _process(_delta: float) -> bool:
	if _once:
		return _process_once()
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			_phase = "resize"
			_wait = 2
		"resize":
			var size := SIZES[_size_i]
			root.size = size
			_main.apply_window_size(size)
			root.size = size
			_phase = "open"
			_wait = 8
		"open":
			_main.open_settings_tab(TABS[_tab_i])
			_phase = "shot"
			_wait = 4
		"shot":
			var size := SIZES[_size_i]
			var tag := "settings-%s-%dx%d" % [TABS[_tab_i], size.x, size.y]
			_shoot(tag)
			if _tab_i == 0 or _tab_i == 2:
				_copy_store(tag + ".png")
			_tab_i += 1
			if _tab_i >= TABS.size():
				_tab_i = 0
				_size_i += 1
				if _size_i >= SIZES.size():
					print("CAPTURE_SETTINGS done ", _out)
					quit(0)
					return true
				root.remove_child(_main)
				_main.free()
				_main = null
				_phase = "boot"
				_wait = 1
			else:
				_phase = "open"
				_wait = 2
	return false


func _process_once() -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _main == null:
		var packed := load("res://scenes/main.tscn") as PackedScene
		_main = packed.instantiate()
		root.add_child(_main)
		_wait = 2
		return false
	if not _main.has_meta("sized"):
		_main.set_meta("sized", true)
		root.size = _once_size
		_main.call_deferred("apply_window_size", _once_size)
		_wait = 10
		return false
	if not _main.has_meta("opened"):
		_main.set_meta("opened", true)
		_main.open_settings_tab(_once_tab)
		_wait = 12
		return false
	var err := _shoot(_once_tag)
	if err != OK:
		quit(1)
		return true
	if _store != "" and (_once_tab == "audio" or _once_tab == "controls"):
		_copy_store(_once_tag + ".png")
	print("CAPTURE_ONCE ", _once_tag, " err=", err)
	quit(0)
	return true


func _shoot(name: String) -> int:
	var err := CaptureUtil.shoot_png(root, _out, name)
	print("CAPTURE_SETTINGS ", name, " err=", err, " ", _out.path_join(name + ".png"))
	return err


func _copy_store(filename: String) -> void:
	CaptureUtil.copy_png(_out, _store, filename)
