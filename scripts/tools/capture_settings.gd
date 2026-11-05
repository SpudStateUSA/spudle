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


func _shoot(name: String) -> void:
	var image := root.get_texture().get_image()
	if image == null:
		print("CAPTURE_SETTINGS null ", name)
		return
	var path := _out.path_join(name + ".png")
	var err := image.save_png(path)
	print("CAPTURE_SETTINGS ", name, " err=", err, " ", path)


func _copy_store(filename: String) -> void:
	var source := _out.path_join(filename)
	if not FileAccess.file_exists(source):
		return
	var bytes := FileAccess.get_file_as_bytes(source)
	var dest := _store.path_join(filename)
	var out := FileAccess.open(dest, FileAccess.WRITE)
	if out == null:
		return
	out.store_buffer(bytes)
	out.close()
