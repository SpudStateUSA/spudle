extends SceneTree

# PT8-12: crop name hides after click when pointer leaves; still shows on hover.
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")
const PlotView = preload("res://scripts/ui/plot_view.gd")
const FarmView = preload("res://scripts/ui/farm_view.gd")

const OUT := "docs/proof/pt8-farm"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _main: Node
var _wait := 0
var _size_i := 0
var _phase := "boot"


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PT7_FARM_PROOF", "1")
	DirAccess.make_dir_recursive_absolute(OUT)


func _pointer_click(control: Control) -> void:
	CaptureUtil.warp_pointer_hover(control)
	var vp := control.get_viewport()
	if vp == null:
		return
	var center := control.get_global_rect().get_center()
	var vp_mouse := CaptureUtil.canvas_to_viewport_mouse(vp, center)
	for pressed in [true, false]:
		var btn := InputEventMouseButton.new()
		btn.button_index = MOUSE_BUTTON_LEFT
		btn.pressed = pressed
		btn.position = vp_mouse
		btn.global_position = center
		Input.parse_input_event(btn)
		vp.push_input(btn)


func _pointer_canvas(vp: Viewport, canvas: Vector2) -> void:
	if vp == null:
		return
	var vp_mouse := CaptureUtil.canvas_to_viewport_mouse(vp, canvas)
	var win := vp.get_window()
	var win_ofs := win.position if win != null else Vector2i.ZERO
	DisplayServer.warp_mouse(Vector2i(int(canvas.x) + win_ofs.x, int(canvas.y) + win_ofs.y))
	vp.warp_mouse(vp_mouse)
	var motion := InputEventMouseMotion.new()
	motion.position = vp_mouse
	motion.global_position = canvas
	motion.velocity = Vector2.ZERO
	Input.parse_input_event(motion)
	vp.push_input(motion)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			_phase = "size"
			_wait = 2
			return false
		"size":
			if _size_i >= SIZES.size():
				print("PT8_12_PLOT_NAME done")
				quit(0)
				return true
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "prep"
			_wait = 8
			return false
		"prep":
			if _main.has_method("pt7_farm_proof_prepare_starter"):
				_main.call("pt7_farm_proof_prepare_starter")
			var view := _main.get("view") as FarmView
			if view == null or view.plot_nodes.is_empty():
				push_error("PT8_12 missing farm plots at %s" % str(SIZES[_size_i]))
				quit(1)
				return true
			view.pose_for_shot()
			view.refresh()
			var plot := view.plot_nodes[0] as PlotView
			var name := plot.get_node("CropName") as Label
			_pointer_click(plot)
			_wait = 3
			_phase = "away"
			_plot_shot = plot
			_name_shot = name
			_view_shot = view
			return false
		"away":
			var vp := _plot_shot.get_viewport()
			_pointer_canvas(vp, Vector2(48.0, 48.0))
			_plot_shot.mouse_exited.emit()
			_plot_shot._sync_crop_name_visible()
			if _name_shot.visible:
				push_error("PT8_12 crop name still visible after click+leave at %s" % str(SIZES[_size_i]))
				quit(1)
				return true
			var tag := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			var err := CaptureUtil.shoot_png(root, OUT, "pt8-12-farm-click-name-hidden-%s" % tag)
			if err != OK:
				push_error("PT8_12 capture failed " + tag)
				quit(1)
				return true
			_pointer_click(_plot_shot)
			_wait = 2
			_phase = "hover"
			return false
		"hover":
			CaptureUtil.hover_for_tooltip(_plot_shot)
			_plot_shot._sync_crop_name_visible()
			if not _name_shot.visible:
				push_error("PT8_12 crop name missing on hover at %s" % str(SIZES[_size_i]))
				quit(1)
				return true
			var tag := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			CaptureUtil.shoot_png(root, OUT, "pt8-12-farm-hover-name-%s" % tag)
			_size_i += 1
			_phase = "size"
			_wait = 2
			return false
	return false


var _plot_shot: PlotView
var _name_shot: Label
var _view_shot: FarmView
