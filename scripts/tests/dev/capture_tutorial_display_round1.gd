extends SceneTree

var main: Node
var phase := "boot"
var out_root := ""
var _wait := 0


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "")
	out_root = OS.get_environment("SPUD_TDF_CAPTURE_OUT")
	if out_root == "":
		_fail("SPUD_TDF_CAPTURE_OUT required")
	DirAccess.make_dir_recursive_absolute(out_root)


func _process(_delta: float) -> bool:
	match phase:
		"boot":
			OS.set_environment("SPUD_SAVE", "user://tdf_round1_capture.json")
			var save := ProjectSettings.globalize_path("user://tdf_round1_capture.json")
			if FileAccess.file_exists(save):
				DirAccess.remove_absolute(save)
			main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			root.add_child(main)
			phase = "play"
		"play":
			if _shown("FarmView"):
				phase = "shot_windowed"
				_wait = 0
			elif _shown("PlayButton"):
				_click(_must("PlayButton"))
			else:
				_tick(400, "title")
		"shot_windowed":
			var settings: GameSettings = main.get("settings")
			settings.window_mode = "windowed"
			settings.resolution = Vector2i(1280, 720)
			main.call("apply_window_size", Vector2i(1280, 720))
			SettingsApply.apply_display(settings, main.get_window())
			_wait += 1
			if _wait < 18:
				return false
			_save("farm-windowed-1280x720.png")
			phase = "borderless"
			_wait = 0
		"borderless":
			var bset: GameSettings = main.get("settings")
			bset.window_mode = "borderless"
			bset.resolution = Vector2i(2560, 1440)
			SettingsApply.apply_display(bset, main.get_window())
			var view: FarmView = main.get("view")
			if view != null:
				view.refresh()
			_wait += 1
			if _wait < 22:
				return false
			_save("farm-borderless-2560x1440.png")
			phase = "grow_coach"
			_wait = 0
		"grow_coach":
			var coach := main.find_child("CoachLine", true, false) as Label
			if coach == null or not coach.is_visible_in_tree() or coach.text == "":
				_tick(350, "grow coach")
				return false
			_wait += 1
			if _wait < 20:
				return false
			var plot0 := main.find_child("Plot0", true, false) as Control
			if plot0 == null or not _plot_ready(0):
				_tick(250, "ripe plot")
				return false
			_click(plot0)
			phase = "wallet_coach"
			_wait = 0
		"wallet_coach":
			var title := main.find_child("TutorialTitle", true, false) as Label
			if title == null or title.text.find("Harvest") < 0:
				_tick(300, "wallet coach")
				return false
			_wait += 1
			if _wait < 16:
				return false
			_save("tutorial-step2-harvest-wallet.png")
			print("TDF_CAPTURE_DONE 3")
			quit(0)
			return true
	return false


func _plot_ready(index: int) -> bool:
	var state: FarmState = main.get("state")
	var catalog: Catalog = main.get("catalog")
	return state != null and catalog != null and Farm.is_ready(catalog, state, index)


func _save(name: String) -> void:
	var path := out_root.path_join(name)
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		_fail("no image")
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
	_wait += 1
	if _wait > limit:
		_fail("timeout " + label)


func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)