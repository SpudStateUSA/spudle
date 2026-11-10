extends SceneTree

const OUT := "docs/proof/m7"

var _main: Node
var _wait := 0
var _ready := false
var _queue: Array[Dictionary] = [
	{"tag": "tooltip-collection", "node": "CollectionButton", "tip": "Spuds you have unlocked."},
	{"tag": "tooltip-lab", "node": "LabButton", "tip": "Breed a new crop."},
	{"tag": "tooltip-rebirth", "node": "RebirthButton", "tip": "Start over and keep a few bonuses."},
]
var _job: Dictionary = {}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _main == null:
		var packed := load("res://scenes/main.tscn") as PackedScene
		_main = packed.instantiate()
		root.add_child(_main)
		root.size = Vector2i(1280, 720)
		_wait = 3
		return false
	if not _ready:
		_main.call_deferred("_enter_farm")
		_wait = 18
		_ready = true
		return false
	if _job.is_empty():
		if _queue.is_empty():
			print("CAPTURE_TOOLTIPS done ", OUT)
			quit(0)
			return true
		_job = _queue[0]
		_queue.remove_at(0)
		var node := _main.find_child(str(_job.node), true, false) as Control
		if node == null:
			push_error("missing " + str(_job.node))
			_job = {}
			return false
		node.tooltip_text = str(_job.tip)
		var center := node.get_global_rect().get_center()
		var motion := InputEventMouseMotion.new()
		motion.global_position = center
		Input.parse_input_event(motion)
		_wait = 45
		return false
	var path := "%s/%s-1280x720.png" % [OUT, str(_job.tag)]
	var img := root.get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("CAPTURE_TOOLTIP ", path, " err=", err)
	_job = {}
	_wait = 3
	return false
