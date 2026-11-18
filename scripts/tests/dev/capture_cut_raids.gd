extends SceneTree

const OUT := "docs/proof/cut-raids"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080)]

var _main: Node
var _frame := 0
var _plan: Array = []
var _shot_i := 0
var _warmup_left := 0


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PROOF", "1")
	OS.set_environment("SPUD_SAVE", "user://capture_cut_raids.json")
	DirAccess.make_dir_recursive_absolute(OUT)
	for size in SIZES:
		_plan.append({"size": size, "tag": "farm-nav", "pose": "nav_idle", "warmup": 10})
		_plan.append({"size": size, "tag": "tutorial-grow-beat", "pose": "grow", "warmup": 10})
		_plan.append({"size": size, "tag": "migrated-save-farm", "pose": "migrated", "warmup": 12})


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
		_clear_save()
		_pose(str(job.pose))
		_warmup_left = int(job.get("warmup", 10))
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
	_main.call("_hide_cards")
	var err := CaptureUtil.shoot_png(win, OUT, "%s-%dx%d" % [tag, w, h])
	print("CAPTURE_CUT_RAIDS %s-%dx%d err=%s" % [tag, w, h, err])
	if err != OK:
		push_error("capture save failed")
		quit(1)
		return true
	_shot_i += 1
	_warmup_left = 0
	return false


func _clear_save() -> void:
	var path := OS.get_environment("SPUD_SAVE")
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _pose(kind: String) -> void:
	var cat: Catalog = _main.get("catalog")
	if cat == null:
		return
	var state: FarmState
	match kind:
		"migrated":
			state = _migrated_state(cat)
		_:
			state = Farm.new_game(cat)
	_main.set("state", state)
	_main.call("_hide_cards")
	match kind:
		"grow":
			Tutorial.sync_sim_hold(state)
			state.tutorial_step = 0
			state.tutorial_setup = ""
			_main.set("state", state)
			_main.call("_enter_farm")
			_main.call("_sync_tutorial_capture_safe")
		"nav_idle":
			Tutorial.finish(state)
			state.brains = 24.0
			state.coins = 12.0
			state.grown = 8
			_main.set("state", state)
			_main.call("_enter_farm")
			var farm := _main.get("view") as FarmView
			if farm != null:
				farm.refresh()
		"migrated":
			_main.set("state", state)
			_main.call("_enter_farm")
			var migrated_farm := _main.get("view") as FarmView
			if migrated_farm != null:
				migrated_farm.refresh()


func _migrated_state(cat: Catalog) -> FarmState:
	var blob := {
		"version": 10,
		"brains": 120.0,
		"coins": 40.0,
		"saved_at": 1,
		"upgrade_levels": {"extra_plot": 1},
		"plots": [{"crop_id": "plain_potato", "elapsed": 0.0}],
		"grown": 25,
		"army": {"plain_potato": 3, "shambler_russet": 2},
		"battle_wins": {"grubhollow": 1},
		"raid_wait": 8.0,
		"active_raid": {"town_id": "grubhollow", "squad": {"anchor": 1}},
		"crew": {"harvest": {"plain_potato": 1}},
		"unlocked": {"plain_potato": true},
		"tutorial_done": true,
		"tutorial_version": 4,
	}
	var loaded := Farm.from_dict(cat, blob)
	if loaded == null:
		return Farm.new_game(cat)
	return loaded