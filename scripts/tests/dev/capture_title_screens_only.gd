extends SceneTree

const CaptureUtil = preload("res://scripts/tools/capture_util.gd")
const OUT := "docs/proof/playthrough-fixes"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2520, 1080)]

var _main: Node
var _frame := 0
var _shot := 0
var _warmup := 0


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_SAVE", "user://capture_title_screens.json")
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	if _main == null:
		if _frame < 3:
			_frame += 1
			return false
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		_frame = 0
		return false
	if _shot >= SIZES.size():
		quit(0)
		return true
	var size := SIZES[_shot]
	if _warmup <= 0:
		if _main.has_method("apply_window_size"):
			_main.call("apply_window_size", size)
		var win := root as Window
		if win != null:
			win.content_scale_size = size
			win.size = size
			DisplayServer.window_set_size(size)
		_pose_title(size)
		_warmup = 16
		return false
	_warmup -= 1
	if _warmup > 0:
		return false
	var err := _shoot_viewport(size)
	if err != OK:
		push_error("capture failed err=%s" % err)
		quit(1)
		return true
	_shot += 1
	_warmup = 0
	return false


func _pose_title(size: Vector2i) -> void:
	var cat: Catalog = _main.get("catalog")
	if cat != null:
		var state: FarmState = Farm.new_game(cat)
		Tutorial.finish(state)
		_main.set("state", state)
	var guide: Node = _main.get("guide")
	if guide != null and guide.has_method("hide_mark"):
		guide.call("hide_mark")
	if guide is CanvasItem:
		(guide as CanvasItem).visible = false
	var title := _main.get("title") as TitleScreen
	var view := _main.get("view") as CanvasItem
	if title != null:
		title.visible = true
		title.call("layout_for_viewport", Vector2(size))
	if view != null:
		view.visible = false
	_main.set("_screen", "title")
	_main.call("_hide_cards")
	_dismiss_notices()


func _dismiss_notices() -> void:
	var notice := _main.find_child("LaterNotice", true, false) as Control
	if notice != null:
		notice.visible = false
	var coach := _main.find_child("TutorialCoach", true, false) as CanvasItem
	if coach != null:
		coach.visible = false
	var ring := _main.find_child("TutorialSpotRing", true, false) as CanvasItem
	if ring != null:
		ring.visible = false


func _shoot_viewport(size: Vector2i) -> int:
	var win := root as Window
	var vp := win.get_viewport()
	var tex := vp.get_texture()
	if tex == null:
		return ERR_CANT_CREATE
	var image := tex.get_image()
	if image == null:
		return ERR_CANT_CREATE
	if image.get_width() != size.x or image.get_height() != size.y:
		image.resize(size.x, size.y)
	return image.save_png(OUT.path_join("title-screen-%dx%d.png" % [size.x, size.y]))
