extends SceneTree

var _main: Node
var _wait := 0
var _tab := "audio"
var _size := Vector2i(1920, 1080)
var _out := "docs/proof/m7"
var _store := ""
var _tag := ""


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	_tab = OS.get_environment("SPUD_TAB")
	if _tab == "":
		_tab = "audio"
	var w := int(OS.get_environment("SPUD_W"))
	var h := int(OS.get_environment("SPUD_H"))
	if w > 0 and h > 0:
		_size = Vector2i(w, h)
	_out = OS.get_environment("SPUD_OUT")
	if _out == "":
		_out = "docs/proof/m7"
	_store = OS.get_environment("SPUD_STORE")
	DirAccess.make_dir_recursive_absolute(_out)
	if _store != "":
		DirAccess.make_dir_recursive_absolute(_store)
	_tag = "settings-%s-%dx%d" % [_tab, _size.x, _size.y]
	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	_wait = 2


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _main == null:
		quit(1)
		return true
	if not _main.has_meta("sized"):
		_main.set_meta("sized", true)
		root.size = _size
		_main.call_deferred("apply_window_size", _size)
		_wait = 10
		return false
	if not _main.has_meta("opened"):
		_main.set_meta("opened", true)
		_main.open_settings_tab(_tab)
		_wait = 12
		return false
	var tex := root.get_texture()
	var image := tex.get_image() if tex != null else null
	var path := _out.path_join(_tag + ".png")
	if image == null:
		print("CAPTURE_ONCE null ", _tag)
		quit(1)
		return true
	var err := image.save_png(path)
	print("CAPTURE_ONCE ", _tag, " err=", err, " ", path)
	if _store != "" and (_tab == "audio" or _tab == "controls"):
		var bytes := FileAccess.get_file_as_bytes(path)
		var copy := FileAccess.open(_store.path_join(_tag + ".png"), FileAccess.WRITE)
		if copy != null:
			copy.store_buffer(bytes)
			copy.close()
	quit(0 if err == OK else 1)
	return true
