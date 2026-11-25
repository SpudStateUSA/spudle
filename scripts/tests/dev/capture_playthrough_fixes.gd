extends SceneTree

const OUT := "docs/proof/playthrough-fixes"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080)]

var _main: Node
var _frame := 0
var _plan: Array = []
var _shot_i := 0
var _warmup_left := 0


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_SAVE", "user://capture_playthrough_fixes.json")
	DirAccess.make_dir_recursive_absolute(OUT)
	for size in SIZES:
		_plan.append({"size": size, "tag": "title-screen", "pose": "title", "warmup": 6})
		_plan.append({"size": size, "tag": "s5-title-logo", "pose": "farm_wordmark", "warmup": 8})
		_plan.append({"size": size, "tag": "first-run-spotlight", "pose": "grow", "warmup": 8})
		_plan.append({"size": size, "tag": "first-run-1s", "pose": "wallet_coach", "warmup": 8})
		_plan.append({"size": size, "tag": "nav-collection-unlocked", "pose": "nav_collection", "warmup": 8})
		_plan.append({"size": size, "tag": "raid-pile-fill", "pose": "harvest_pile", "warmup": 8})
		_plan.append({"size": size, "tag": "raid-nav", "pose": "milestone_raid", "warmup": 8})
		_plan.append({"size": size, "tag": "collection-after-find", "pose": "collection_specs", "warmup": 8})
		_plan.append({"size": size, "tag": "rebirth-after-plus-eyes", "pose": "rebirth_gain", "warmup": 8})
		_plan.append({"size": size, "tag": "rebirth-find-over-card", "pose": "rebirth_find", "warmup": 8})
	_plan.append({"size": Vector2i(2520, 1080), "tag": "title-screen", "pose": "title", "warmup": 8})


func _process(_delta: float) -> bool:
	if _main == null:
		if _frame < 3:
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
	if _warmup_left <= 0:
		var size: Vector2i = job.size
		if _main.has_method("apply_window_size"):
			_main.call("apply_window_size", size)
		_reset_save()
		_pose(str(job.pose))
		_warmup_left = int(job.get("warmup", 8))
		return false
	_warmup_left -= 1
	if _warmup_left > 0:
		return false
	var tag: String = str(job.tag)
	var w := int(job.size.x)
	var h := int(job.size.y)
	var win := root as Window
	if win == null:
		quit(1)
		return true
	if str(job.pose) != "rebirth_find" and str(job.pose) != "grow" and str(job.pose) != "wallet_coach" and str(job.pose) != "nav_collection":
		_main.call("_hide_cards")
	_dismiss_notices()
	var err := CaptureUtil.shoot_png(win, OUT, "%s-%dx%d" % [tag, w, h])
	if err != OK:
		push_error("capture save failed %s err=%s" % [tag, err])
	_shot_i += 1
	_warmup_left = 0
	return false


func _reset_save() -> void:
	var path := OS.get_environment("SPUD_SAVE")
	if path == "":
		path = "user://capture_playthrough_fixes.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _dismiss_notices() -> void:
	if _main == null:
		return
	var notice := _main.find_child("LaterNotice", true, false) as Control
	if notice != null:
		notice.visible = false


func _pose(kind: String) -> void:
	var cat: Catalog = _main.get("catalog")
	if cat == null:
		return
	var state: FarmState = Farm.new_game(cat)
	_main.set("state", state)
	_main.call("_hide_cards")
	var guide: Node = _main.get("guide")
	if guide != null and guide.has_method("hide_mark"):
		guide.call("hide_mark")
	match kind:
		"title":
			var title := _main.get("title") as CanvasItem
			var view := _main.get("view") as CanvasItem
			if title != null:
				title.visible = true
				if title.has_method("layout_for_viewport"):
					title.call("layout_for_viewport", Vector2(_main.get_viewport().get_visible_rect().size))
			if view != null:
				view.visible = false
			_main.set("_screen", "title")
		"farm_wordmark":
			Tutorial.finish(state)
			state.grown = 12
			state.brains = 40.0
			state.coins = 20.0
			_main.set("state", state)
			_main.call("_enter_farm")
			var farm := _main.get("view") as FarmView
			if farm != null:
				farm.refresh()
		"grow":
			Tutorial.sync_sim_hold(state)
			state.tutorial_step = 0
			state.tutorial_setup = ""
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_sync_tutorial_capture_safe")
		"wallet_coach":
			Tutorial.sync_sim_hold(state)
			state.tutorial_step = 1
			state.tutorial_setup = ""
			state.brains = 8.0
			state.coins = 16.0
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_sync_tutorial_capture_safe")
		"nav_collection":
			Tutorial.sync_sim_hold(state)
			state.tutorial_step = 3
			state.unlocked["specs"] = true
			state.latest_unlock = "specs"
			state.army["plain_potato"] = 2
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_sync_tutorial_capture_safe")
		"harvest_pile":
			Tutorial.finish(state)
			state.grown = 6
			state.army["plain_potato"] = 5
			state.brains = 12.0
			state.coins = 6.0
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.get("view").refresh()
		"milestone_raid":
			Tutorial.finish(state)
			state.grown = 35
			state.army["plain_potato"] = 8
			state.brains = 80.0
			state.coins = 40.0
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
			state.run_brains = 20000000000.0
			state.pending_finds = PackedStringArray()
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_open_rebirth")
		"rebirth_find":
			Tutorial.finish(state)
			state.unlocked["doc"] = true
			state.pending_finds = PackedStringArray(["doc"])
			state.run_brains = 20000000000.0
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_open_rebirth")
			_main.call("_present_finds")
