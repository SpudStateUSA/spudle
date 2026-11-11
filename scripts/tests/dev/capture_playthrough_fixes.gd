extends SceneTree

const OUT := "res://docs/proof/playthrough-fixes"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080)]

var _main: Node
var _frame := 0
var _plan: Array = []
var _shot_i := 0


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_SAVE", "user://capture_playthrough_fixes.json")
	for size in SIZES:
		_plan.append({"size": size, "tag": "first-run-frame", "pose": "grow"})
		_plan.append({"size": size, "tag": "raid-nav", "pose": "milestone_raid"})
		_plan.append({"size": size, "tag": "collection-after-find", "pose": "collection_specs"})
		_plan.append({"size": size, "tag": "rebirth-find-modal", "pose": "rebirth_find"})


func _process(_delta: float) -> bool:
	if _main == null:
		if _frame < 2:
			_frame += 1
			return false
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		_frame = 0
		return false
	if _shot_i >= _plan.size():
		quit(0)
		return true
	var job: Dictionary = _plan[_shot_i]
	if _frame == 0:
		var size: Vector2i = job.size
		if _main.has_method("apply_window_size"):
			_main.call("apply_window_size", size)
		_pose(str(job.pose))
		_frame = 1
		return false
	if _frame < 4:
		_frame += 1
		return false
	var tag: String = str(job.tag)
	var w := int(job.size.x)
	var h := int(job.size.y)
	CaptureUtil.shoot_png(_main, OUT, "%s-%dx%d" % [tag, w, h])
	_shot_i += 1
	_frame = 0
	return false


func _pose(kind: String) -> void:
	var cat: Catalog = _main.get("catalog")
	var state: FarmState = _main.get("state")
	if cat == null or state == null:
		return
	if _main.has_method("_hide_cards"):
		_main.call("_hide_cards")
	match kind:
		"grow":
			state = Farm.new_game(cat)
			Tutorial.sync_sim_hold(state)
			state.tutorial_step = 0
			state.tutorial_setup = ""
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_sync_tutorial")
		"milestone_raid":
			Tutorial.finish(state)
			state.grown = 35
			state.army["plain_potato"] = 6
			state.brains = 80.0
			_main.set("state", state)
			_main.call("_enter_farm")
			if _main.has_method("pose_tutorial"):
				pass
			_main.get("view").refresh()
		"collection_specs":
			Tutorial.finish(state)
			state.unlocked["specs"] = true
			state.collection_focus = "specs"
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_open_crew")
		"rebirth_find":
			Tutorial.finish(state)
			state.unlocked["doc"] = true
			state.pending_finds = PackedStringArray(["doc"])
			state.run_brains = 20000.0
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_open_rebirth")
			_main.call("_present_finds")


func _hide_cards() -> void:
	pass
