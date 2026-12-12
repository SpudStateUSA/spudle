extends RefCounted

var expect: Callable
var root: Window
var shell: Node
var age := 0.0
var last_click := 0
var failed := false
var phase := "boot"
var _away_seen := false


func setup(host: SceneTree) -> void:
	expect = Callable(host, "expect")
	root = host.root
	_write_save()
	phase = "boot"
	age = 0.0
	shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.name = "BootModalShell"
	root.add_child(shell)
	if shell.has_method("apply_window_size"):
		shell.call("apply_window_size", Vector2i(1280, 720))
	var settings: GameSettings = shell.get("settings") as GameSettings
	if settings != null:
		settings.hold_to_confirm = false


func tick(delta: float) -> bool:
	if failed:
		return true
	age += delta
	if age > 45.0:
		_fail("boot modal sequence did not finish")
		return true
	if shell == null or not is_instance_valid(shell):
		_fail("boot shell missing")
		return true
	if phase == "boot" and age > 0.05:
		phase = "play"
	if phase == "play":
		if str(shell.get("_screen")) == "title":
			var play := shell.find_child("PlayButton", true, false) as Control
			if play != null and play.is_visible_in_tree():
				_click(play)
			if age > 4.0:
				_fail("play did not open the farm")
				return true
			if str(shell.get("_screen")) != "farm":
				return false
			phase = "wait_away"
			age = 0.0
			return false
	if phase == "wait_away":
		if str(shell.get("_screen")) != "farm":
			if age > 2.0:
				_fail("away wait left the farm screen")
				return true
			return false
		var away := shell.find_child("AwayPopup", true, false) as CanvasItem
		if away == null or not away.visible:
			_away_seen = false
			if age > 0.5:
				shell.call(
					"_show_away",
					{
						"applied_seconds": 7200.0,
						"capped": false,
						"fertilizer": 12.0,
						"coins": 8.0,
						"cycles": 3,
					}
				)
				age = 0.0
			return false
		if not _away_seen:
			_away_seen = true
			age = 0.0
		if age < 0.75:
			return false
		var guide := shell.find_child("TutorialOverlay", true, false) as CanvasItem
		var coach := shell.find_child("CoachLine", true, false) as Label
		var coach_visible := coach != null and coach.is_visible_in_tree() and coach.text != ""
		expect.call(not coach_visible, "coach stays hidden while away is open")
		var away_card := shell.find_child("AwayCard", true, false) as Control
		if away_card != null:
			away_card.force_update_transform()
			var card_rect := away_card.get_global_rect()
			expect.call(card_rect.size.x >= 320.0, "away card uses framed dialog width")
			expect.call(card_rect.size.y >= 120.0, "away card has measurable height")
			var frame := away_card.get_theme_stylebox("panel") as StyleBox
			expect.call(frame != null, "away card panel frame present")
		expect.call(guide == null or not guide.visible, "tutorial overlay hidden while away is open")
		if failed:
			return true
		var dismiss := shell.find_child("AwayDismiss", true, false) as Control
		if dismiss == null:
			_fail("AwayDismiss missing")
			return true
		_click(dismiss)
		shell.call("_sync_tutorial")
		phase = "wait_coach"
		age = 0.0
		return false
	if phase == "wait_coach":
		shell.call("_sync_tutorial")
		var away := shell.find_child("AwayPopup", true, false) as CanvasItem
		if away != null and away.visible:
			if age > 2.0:
				_fail("away popup stayed open after dismiss")
				return true
			return false
		var coach := shell.find_child("CoachLine", true, false) as Label
		if coach == null or not coach.is_visible_in_tree() or coach.text == "":
			if age > 6.0:
				_fail("coach did not appear after away dismiss")
				return true
			return false
		var state: FarmState = shell.get("state")
		expect.call(state != null and str(Tutorial.current(state).get("id", "")) == "buy_upgrade", "resume lands on buy_upgrade")
		if failed:
			return true
		var buy := shell.find_child("Buy_super_fertilizer", true, false) as Control
		if buy == null or not buy.is_visible_in_tree():
			_fail("buy upgrade target missing")
			return true
		_click(buy)
		phase = "wait_buy"
		age = 0.0
		return false
	if phase == "wait_buy":
		var yes := shell.find_child("ConfirmYes", true, false) as BaseButton
		if yes != null and yes.visible:
			yes.emit_signal("pressed")
		var state: FarmState = shell.get("state")
		if state != null and int(state.upgrade_levels.get("super_fertilizer", 0)) >= 1:
			expect.call(true, "buy_upgrade advances after away then coach")
			shell.queue_free()
			return true
		if int(age * 4) % 4 == 0:
			var buy := shell.find_child("Buy_super_fertilizer", true, false) as BaseButton
			if buy != null and buy.visible:
				buy.emit_signal("pressed")
		if age > 8.0:
			_fail("buy_upgrade did not stick after modal sequence")
			return true
		return false
	return false


func _write_save() -> void:
	var path := "user://boot_modal_resume.json"
	for suffix in ["", ".tmp", ".bak"]:
		var candidate: String = path + str(suffix)
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(candidate))
	var buy_i := 2
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "buy_upgrade":
			buy_i = i
			break
	var now := int(Time.get_unix_time_from_system())
	var payload := {
		"version": Farm.SAVE_VERSION,
		"saved_at": now - 7200,
		"fertilizer": 24.0,
		"coins": 16.0,
		"grown": 4,
		"upgrade_levels": {},
		"plots": [
			{"crop_id": "plain_potato", "elapsed": 0.5},
			{"crop_id": "plain_potato", "elapsed": 0.2},
			{"crop_id": "plain_potato", "elapsed": 0.0},
			{"crop_id": "plain_potato", "elapsed": 0.0},
		],
		"tutorial_done": false,
		"tutorial_step": buy_i,
		"tutorial_version": Tutorial.VERSION,
		"tutorial_offer": false,
		"unlocked": {"plain_potato": true},
	}
	OS.set_environment("SPUD_SAVE", path)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(payload))
	file.close()


func _click(node: Control) -> void:
	var at := node.get_global_rect().get_center()
	var vp := node.get_viewport()
	if vp == null:
		return
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	vp.push_input(motion, true)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = at
	down.global_position = at
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	vp.push_input(down, true)
	var up := down.duplicate() as InputEventMouseButton
	up.pressed = false
	up.button_mask = 0
	vp.push_input(up, true)


func _fail(message: String) -> void:
	failed = true
	expect.call(false, message)
