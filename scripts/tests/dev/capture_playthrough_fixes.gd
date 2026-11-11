extends SceneTree

const OUT := "docs/proof/playthrough-fixes"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080)]

var _main: Node
var _frame := 0
var _plan: Array = []
var _shot_i := 0
var _pose_warmup := 0


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_SAVE", "user://capture_playthrough_fixes.json")
	DirAccess.make_dir_recursive_absolute(OUT)
	for size in SIZES:
		_plan.append({"size": size, "tag": "title-screen", "pose": "title", "warmup": 4})
		_plan.append({"size": size, "tag": "first-run-spotlight", "pose": "grow", "warmup": 4})
		_plan.append({"size": size, "tag": "first-run-1s", "pose": "wallet_coach", "warmup": 4})
		_plan.append({"size": size, "tag": "nav-collection-unlocked", "pose": "nav_collection", "warmup": 4})
		_plan.append({"size": size, "tag": "raid-pile-fill", "pose": "harvest_pile", "warmup": 4})
		_plan.append({"size": size, "tag": "raid-nav", "pose": "milestone_raid", "warmup": 4})
		_plan.append({"size": size, "tag": "collection-after-find", "pose": "collection_specs", "warmup": 4})
		_plan.append({"size": size, "tag": "rebirth-after-plus-eyes", "pose": "rebirth_gain", "warmup": 4})
		_plan.append({"size": size, "tag": "rebirth-find-over-card", "pose": "rebirth_find", "warmup": 4})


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
		_pose_warmup = int(job.get("warmup", 4))
		_frame = 1
		return false
	if _frame <= _pose_warmup:
		_frame += 1
		return false
	var tag: String = str(job.tag)
	var w := int(job.size.x)
	var h := int(job.size.y)
	var win := root as Window
	if win == null:
		quit(1)
		return true
	var err := CaptureUtil.shoot_png(win, OUT, "%s-%dx%d" % [tag, w, h])
	if err != OK:
		push_error("capture save failed %s err=%s" % [tag, err])
	_shot_i += 1
	_frame = 0
	return false


func _pose(kind: String) -> void:
	var cat: Catalog = _main.get("catalog")
	var state: FarmState = _main.get("state")
	if cat == null or state == null:
		return
	_main.call("_hide_cards")
	if _main.get("guide") != null:
		var guide: CanvasItem = _main.get("guide")
		if str(kind) != "grow" and str(kind) != "wallet_coach" and str(kind) != "nav_collection":
			guide.call("hide_mark")
	match kind:
		"title":
			state = Farm.new_game(cat)
			_main.set("state", state)
			var title := _main.get("title") as CanvasItem
			if title != null:
				title.visible = true
			var view := _main.get("view") as CanvasItem
			if view != null:
				view.visible = false
		"grow":
			state = Farm.new_game(cat)
			Tutorial.sync_sim_hold(state)
			state.tutorial_step = 0
			state.tutorial_setup = ""
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_sync_tutorial_capture_safe")
		"wallet_coach":
			state = Farm.new_game(cat)
			Tutorial.sync_sim_hold(state)
			state.tutorial_step = 1
			state.tutorial_setup = ""
			state.brains = 8.0
			state.coins = 16.0
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_sync_tutorial_capture_safe")
		"nav_collection":
			state = Farm.new_game(cat)
			Tutorial.sync_sim_hold(state)
			state.tutorial_step = 3
			state.unlocked["specs"] = true
			state.latest_unlock = "specs"
			state.tutorial_setup = ""
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_sync_tutorial_capture_safe")
		"milestone_raid":
			Tutorial.finish(state)
			state.grown = 35
			state.army["plain_potato"] = 6
			state.brains = 80.0
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.get("view").refresh()
		"harvest_pile":
			Tutorial.finish(state)
			state.grown = 12
			state.army["plain_potato"] = 5
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.get("view").refresh()
		"collection_specs":
			Tutorial.finish(state)
			state.unlocked["plain_potato"] = true
			state.unlocked["specs"] = true
			state.latest_unlock = "specs"
			state.collection_focus = "specs"
			state.pending_finds = PackedStringArray()
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_open_crew")
		"rebirth_gain":
			Tutorial.finish(state)
			state.run_brains = 15000.0
			state.pending_finds = PackedStringArray()
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_open_rebirth")
		"rebirth_find":
			Tutorial.finish(state)
			state.unlocked["doc"] = true
			state.pending_finds = PackedStringArray(["doc"])
			state.run_brains = 20000.0
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_open_rebirth")
			_main.call("_present_finds")
