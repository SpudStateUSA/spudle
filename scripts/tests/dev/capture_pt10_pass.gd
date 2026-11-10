extends SceneTree

const OUT := "docs/proof/pt10"

var _size := Vector2i(1920, 1080)
var _tag := "1920x1080"
var _main: Node
var _step := 0
var _phase := "boot"
var _shot := 0
var _only: PackedStringArray = PackedStringArray()


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PROOF", "1")
	DirAccess.make_dir_recursive_absolute(OUT)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts := arg.substr(7).split("x")
			if parts.size() == 2:
				_size = Vector2i(int(parts[0]), int(parts[1]))
				_tag = "%dx%d" % [_size.x, _size.y]
		elif arg.begins_with("--only="):
			_only = PackedStringArray(arg.substr(7).split(","))
	_advance_to_wanted()


func _process(_delta: float) -> bool:
	_step += 1
	if _phase == "boot" and _step >= 2:
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		root.size = _size
		DisplayServer.window_set_size(_size)
		if _main.has_method("apply_window_size"):
			_main.call("apply_window_size", _size)
		_main.call_deferred("_enter_farm")
		_phase = "settle"
		_step = 0
		return false
	if _main == null:
		return false
	if _phase == "settle" and _step >= 16:
		_phase = "pose"
		_step = 0
		return false
	if _phase == "pose" and _step == 1:
		_pose(_shot)
		_phase = "shot"
		_step = 0
		return false
	if _phase == "shot" and _step >= 10:
		var name := "%s-%s" % [_shot_name(_shot), _tag]
		var err := CaptureUtil.shoot_png(root, OUT, name)
		print("CAPTURE_PT10_PASS ", name, " err=", err)
		if err != OK:
			quit(1)
			return true
		_shot += 1
		_advance_to_wanted()
		if _shot >= _shot_count():
			quit(0)
			return true
		_phase = "pose"
		_step = 0
		return false
	if _step > 8000:
		push_error("CAPTURE_PT10_PASS stalled")
		quit(1)
		return true
	return false


func _shot_count() -> int:
	return 11


func _shot_name(index: int) -> String:
	match index:
		0:
			return "pt10-farm"
		1:
			return "pt10-shop"
		2:
			return "pt10-lab"
		3:
			return "pt10-rebirth-before"
		4:
			return "pt10-rebirth-after"
		5:
			return "pt10-collection"
		6:
			return "pt10-raid"
		7:
			return "pt10-settings"
		8:
			return "pt10-how-to"
		9:
			return "pt10-tutorial-coach"
		_:
			return "pt10-away"


func _advance_to_wanted() -> void:
	while _shot < _shot_count() and not _only.is_empty() and not _only.has(_shot_name(_shot)):
		_shot += 1


func _fresh_save() -> void:
	_main.call("pt7_farm_proof_prepare_starter")
	var state: FarmState = _main.get("state")
	if state != null:
		for system in Tutorial.SYSTEMS:
			Tutorial.ack_badge(state, system)
	var away := _main.find_child("AwayPopup", true, false) as CanvasItem
	if away != null:
		away.visible = false
	var view := _main.find_child("FarmView", true, false) as FarmView
	if view != null:
		view.refresh()


func _ready_farm() -> void:
	var state: FarmState = _main.get("state")
	if state == null:
		return
	Tutorial.finish(state)
	state.tutorial_done = true
	state.lab_tutorial_done = true
	state.rebirth_tutorial_done = true
	var view: FarmView = _main.find_child("FarmView", true, false) as FarmView
	if view != null:
		view.refresh()
		var status := view.find_child("Status", true, false) as Label
		if status != null:
			status.text = ""
	var away := _main.find_child("AwayPopup", true, false) as CanvasItem
	if away != null and _shot != 10:
		away.visible = false


func _pose(index: int) -> void:
	_ready_farm()
	var state: FarmState = _main.get("state")
	var cat: Catalog = _main.get("catalog")
	match index:
		0:
			_main.call("pose_bottom_nav")
		1:
			_main.call("pose_shop_mixed_price_rows")
		2:
			_fresh_save()
			state = _main.get("state")
			if state != null:
				state.rebirths = 1
				state.brains = 900.0
				state.coins = 900.0
				state.unlocked["plain_potato"] = true
				state.unlocked["shambler_russet"] = true
				state.unlocked["sleepy_russet"] = true
			var lab_view := _main.find_child("FarmView", true, false) as FarmView
			if lab_view != null:
				lab_view.refresh()
			_main.call("pose_lab")
		3:
			_fresh_save()
			state = _main.get("state")
			if state != null:
				state.rebirths = 0
				state.eyes = 0
				state.run_brains = 20000.0
			var rebirth_view := _main.find_child("FarmView", true, false) as FarmView
			if rebirth_view != null:
				rebirth_view.refresh()
			_main.call("pose_rebirth")
		4:
			_fresh_save()
			state = _main.get("state")
			cat = _main.get("catalog")
			if state != null and cat != null:
				state.rebirths = 0
				state.eyes = 0
				state.run_brains = 20000.0
				Rebirth.perform(cat, state)
			var after_view := _main.find_child("FarmView", true, false) as FarmView
			if after_view != null:
				after_view.refresh()
			_main.call("pose_rebirth")
		5:
			_fresh_save()
			state = _main.get("state")
			if state != null:
				state.unlocked["plain_potato"] = true
				state.unlocked["shambler_russet"] = true
				state.unlocked["sleepy_russet"] = true
			var crew_view := _main.find_child("FarmView", true, false) as FarmView
			if crew_view != null:
				crew_view.refresh()
			_main.call("pose_crew")
		6:
			_main.call("pose_raid_picker", true)
		7:
			_main.call("pose_settings")
		8:
			_main.call("pose_how_to")
		9:
			_main.call("pose_tutorial", "wallet_gain")
		_:
			_main.call("pose_away_minutes")
