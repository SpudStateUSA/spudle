extends SceneTree

const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1440)]
const MaxUpgradesBot = preload("res://scripts/tests/dev/max_upgrades_bot.gd")

var main: Node
var phase := "boot"
var size_i := 0
var out_root := ""
var _wait := 0


func _init() -> void:
	out_root = OS.get_environment("SPUD_NATIVE256_CAPTURE_OUT")
	if out_root == "":
		push_error("SPUD_NATIVE256_CAPTURE_OUT required")
		quit(1)
	DirAccess.make_dir_recursive_absolute(out_root)


func _process(_delta: float) -> bool:
	match phase:
		"boot":
			OS.set_environment("SPUD_SAVE", "user://native256_capture.json")
			var save := ProjectSettings.globalize_path("user://native256_capture.json")
			if FileAccess.file_exists(save):
				DirAccess.remove_absolute(save)
			var packed := load("res://scenes/main.tscn") as PackedScene
			main = packed.instantiate()
			root.add_child(main)
			phase = "play"
		"play":
			if _shown("FarmView"):
				phase = "max_plots"
				_wait = 0
			elif _shown("PlayButton"):
				_click(_must("PlayButton"))
			else:
				_tick(400, "title")
		"max_plots":
			var cat: Catalog = main.get("catalog")
			var state: FarmState = main.get("state")
			if cat == null or state == null:
				_tick(200, "state")
				return false
			state.tutorial_done = true
			MaxUpgradesBot.max_all_catalog(cat, state)
			var view: FarmView = main.get("view")
			if view != null:
				view.refresh()
			_wait += 1
			if _wait < 24:
				return false
			size_i = 0
			main.call("apply_window_size", SIZES[size_i])
			phase = "shot"
			_wait = 0
		"shot":
			_wait += 1
			if _wait < 20:
				return false
			var w := SIZES[size_i].x
			var h := SIZES[size_i].y
			var path := "%s/native-2560-farm-12plots-%dx%d.png" % [out_root, w, h]
			var img: Image = root.get_texture().get_image()
			if img == null:
				_fail("image null")
			var plate := view_plate_dims()
			if plate.x != 2560.0 or plate.y != 1440.0:
				_fail("FarmBackground plate %s not 2560x1440" % str(plate))
			img.save_png(path)
			print("NATIVE256_CAPTURE ", path, " plate=", plate)
			size_i += 1
			if size_i < SIZES.size():
				main.call("apply_window_size", SIZES[size_i])
				_wait = 0
				return false
			print("NATIVE256_CAPTURE_DONE")
			quit(0)
	return false


func view_plate_dims() -> Vector2:
	var view: FarmView = main.get("view")
	if view == null:
		return Vector2.ZERO
	var bg := view.find_child("FarmBackground", true, false) as TextureRect
	if bg == null or bg.texture == null:
		return Vector2.ZERO
	return Vector2(float(bg.texture.get_width()), float(bg.texture.get_height()))


func _shown(node_name: String) -> bool:
	var n := main.find_child(node_name, true, false) as CanvasItem
	return n != null and n.is_visible_in_tree()


func _must(node_name: String) -> Control:
	var n := main.find_child(node_name, true, false) as Control
	if n == null:
		_fail("missing " + node_name)
	return n


func _click(control: Control) -> void:
	var center := control.get_global_rect().get_center()
	var vp := control.get_viewport()
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = center
	down.global_position = center
	vp.push_input(down, true)
	var up := down.duplicate() as InputEventMouseButton
	up.pressed = false
	vp.push_input(up, true)


func _tick(limit: int, label: String) -> void:
	_wait += 1
	if _wait > limit:
		_fail("timeout " + label)


func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)