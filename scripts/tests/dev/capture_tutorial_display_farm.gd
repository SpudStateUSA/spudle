extends SceneTree

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]

var main: Node
var phase := "boot"
var size_i := 0
var out_root := ""
var _wait_frames := 0
var _fullname := ""


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "")
	out_root = OS.get_environment("SPUD_TDF_CAPTURE_OUT")
	if out_root == "":
		_fail("SPUD_TDF_CAPTURE_OUT required")
	DirAccess.make_dir_recursive_absolute(out_root)


func _process(_delta: float) -> bool:
	match phase:
		"boot":
			OS.set_environment("SPUD_SAVE", "user://tdf_fresh_capture.json")
			var save := ProjectSettings.globalize_path("user://tdf_fresh_capture.json")
			if FileAccess.file_exists(save):
				DirAccess.remove_absolute(save)
			var packed := load("res://scenes/main.tscn") as PackedScene
			if packed == null:
				_fail("main scene load")
			main = packed.instantiate()
			root.add_child(main)
			print("TDF_CAPTURE phase boot done")
			phase = "play"
		"play":
			if _shown("FarmView"):
				phase = "grow_coach"
				_wait_frames = 0
			elif _shown("PlayButton"):
				_click(_must("PlayButton"))
			else:
				_tick(400, "title boot")
		"grow_coach":
			var coach := main.find_child("CoachLine", true, false) as Label
			if coach == null or not coach.is_visible_in_tree() or coach.text == "":
				_tick(350, "grow coach")
				return false
			_wait_frames += 1
			if _wait_frames < 24:
				return false
			var plot0 := main.find_child("Plot0", true, false) as Control
			if plot0 == null or not _plot_ready(0):
				_tick(250, "plot0 ripe")
				return false
			_click(plot0)
			phase = "wallet_coach"
			_wait_frames = 0
		"wallet_coach":
			var title := main.find_child("TutorialTitle", true, false) as Label
			if title == null or title.text.find("Harvest") < 0:
				_tick(250, "wallet coach title")
				return false
			phase = "wait_shot"
			size_i = 0
			_fullname = ""
			main.call("apply_window_size", SIZES[size_i])
			_wait_frames = 0
		"wait_shot":
			_wait_frames += 1
			if _wait_frames < 16:
				return false
			_save_png()
			size_i += 1
			if size_i < SIZES.size():
				main.call("apply_window_size", SIZES[size_i])
				_wait_frames = 0
				return false
			phase = "fullscreen"
			_wait_frames = 0
		"fullscreen":
			var settings: GameSettings = main.get("settings")
			settings.window_mode = "borderless"
			settings.resolution = Vector2i(2560, 1440)
			SettingsApply.apply_display(settings, main.get_window())
			var view: FarmView = main.get("view")
			if view != null:
				view.refresh()
			_wait_frames += 1
			if _wait_frames < 20:
				return false
			_fullname = "fullscreen-borderless-2560x1440.png"
			_save_png()
			print("TDF_CAPTURE_DONE %d" % (SIZES.size() + 1))
			quit(0)
			return true
	return false


func _plot_ready(index: int) -> bool:
	var state: FarmState = main.get("state")
	var catalog: Catalog = main.get("catalog")
	if state == null or catalog == null:
		return false
	return Farm.is_ready(catalog, state, index)


func _save_png() -> void:
	var sub := out_root.path_join("tutorial-step2-harvest-wallet")
	DirAccess.make_dir_recursive_absolute(sub)
	var size := SIZES[size_i] if _fullname == "" else Vector2i(2560, 1440)
	var fname := _fullname if _fullname != "" else "tutorial-step2-%dx%d.png" % [size.x, size.y]
	var path := sub.path_join(fname)
	var img: Image = root.get_texture().get_image()
	if img == null:
		_fail("image null for " + path)
	img.save_png(path)
	print("TDF_CAPTURE ", path)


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
	_wait_frames += 1
	if _wait_frames > limit:
		_fail("timeout " + label)


func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)