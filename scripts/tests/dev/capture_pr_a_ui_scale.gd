extends SceneTree

const SCALES := [0.75, 1.0, 1.5]
const WINDOW_720 := Vector2i(1280, 720)
const WINDOW_1440 := Vector2i(2560, 1440)

var main: Node
var phase := "boot"
var out_root := ""
var shot_idx := 0
var shots: Array[Dictionary] = [
	{"window": WINDOW_720, "scale": 0.75},
	{"window": WINDOW_720, "scale": 1.0},
	{"window": WINDOW_720, "scale": 1.5},
	{"window": WINDOW_1440, "scale": 1.5},
]
var _wait := 0


func _init() -> void:
	out_root = OS.get_environment("SPUD_PR_A_CAPTURE_OUT")
	if out_root == "":
		push_error("SPUD_PR_A_CAPTURE_OUT required")
		quit(1)
	DirAccess.make_dir_recursive_absolute(out_root)
	_print_notation_table()


func _print_notation_table() -> void:
	print("NOTATION_TABLE_BEGIN")
	var modes := ["short", "letters", "scientific", "engineering"]
	for exp in range(3, 61, 3):
		var money := LogMoney.from_parts(1.0, exp)
		var row := "1e%d" % exp
		for mode in modes:
			row += "\t%s/%s" % [BigNumber.format(money, mode), BigNumber.format_shop(money, mode)]
		print(row)
	print("NOTATION_TABLE_END")


func _process(_delta: float) -> bool:
	match phase:
		"boot":
			OS.set_environment("SPUD_SAVE", "user://pr_a_capture.json")
			var packed := load("res://scenes/main.tscn") as PackedScene
			main = packed.instantiate()
			root.add_child(main)
			Tutorial.finish(main.get("state"))
			phase = "play"
		"play":
			if main.get("_screen") == "farm":
				phase = "capture"
				shot_idx = 0
				_apply_shot()
			elif _find("PlayButton") != null:
				_click(_find("PlayButton"))
			else:
				_tick(120, "title")
		"capture":
			_wait += 1
			if _wait < 25:
				return false
			var spec: Dictionary = shots[shot_idx]
			var w: int = spec["window"].x
			var h: int = spec["window"].y
			var scale: float = spec["scale"]
			var pct := int(round(scale * 100.0))
			var path := "%s/farm-%dx%d-ui%d.png" % [out_root, w, h, pct]
			var img: Image = root.get_texture().get_image()
			if img == null:
				push_error("capture image null")
				quit(1)
			img.save_png(path)
			print("PR_A_CAPTURE ", path)
			shot_idx += 1
			if shot_idx < shots.size():
				_apply_shot()
				_wait = 0
				return false
			print("PR_A_CAPTURE_DONE")
			quit(0)
	return false


func _apply_shot() -> void:
	var spec: Dictionary = shots[shot_idx]
	main.call("apply_window_size", spec["window"])
	var settings: GameSettings = main.get("settings")
	settings.ui_scale = GameSettings.snap_ui_scale(spec["scale"])
	main.call("_on_settings_changed")


func _find(name: String) -> Control:
	return main.find_child(name, true, false) as Control


func _shown(name: String) -> bool:
	var node := _find(name)
	return node != null and node.is_visible_in_tree()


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


func _tick(max_frames: int, label: String) -> void:
	_wait += 1
	if _wait > max_frames:
		push_error("timeout at %s" % label)
		quit(1)