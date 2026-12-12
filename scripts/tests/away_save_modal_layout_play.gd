extends RefCounted

const SIZES: Array[Vector2i] = [
	Vector2i(1024, 576),
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var expect: Callable
var root: Window
var shell: Node
var failed := false
var phase := "boot"
var age := 0.0
var size_i := 0
var last_click := 0
var _away_block_checked := false
var _phase_frames := 0
var _title_settings_asserted := false


func setup(host: SceneTree) -> void:
	expect = Callable(host, "expect")
	root = host.root
	_boot_shell()


func tick(delta: float) -> bool:
	if failed:
		return true
	age += maxf(delta, 1.0 / 60.0)
	if age > 45.0:
		_fail("away/save modal layout play timed out at %s" % phase)
		return true
	if shell == null or not is_instance_valid(shell):
		_fail("layout play shell missing")
		return true
	_phase_frames += 1
	match phase:
		"boot":
			if _phase_frames > 3:
				phase = "enter_farm"
				_title_settings_asserted = false
				_reset_phase_timer()
		"enter_farm":
			if str(shell.get("_screen")) == "title":
				if not _is_shown("SettingsMenu"):
					_click_named("SettingsButton")
					return false
				if not _title_settings_asserted:
					if _phase_frames < 2:
						return false
					expect.call(_is_shown("SettingsMenu"), "settings (Specs) open on title before farm at %s" % str(SIZES[size_i]))
					_title_settings_asserted = true
					if failed:
						return true
				_click_named("PlayButton")
				return false
			if str(shell.get("_screen")) != "farm":
				if _phase_frames > 240:
					_fail("play did not reach farm")
					return true
				return false
			_apply_viewport(SIZES[size_i])
			var pending := shell.get("_pending_away") as Dictionary
			expect.call(pending != null and not pending.is_empty(), "offline away queued behind Specs at %s" % str(SIZES[size_i]))
			expect.call(_is_shown("SettingsMenu"), "Specs still open when farm loads at %s" % str(SIZES[size_i]))
			expect.call(not _is_shown("AwayPopup"), "away not shown while Specs open at %s" % str(SIZES[size_i]))
			if failed:
				return true
			_away_block_checked = false
			phase = "close_specs"
			_reset_phase_timer()
		"close_specs":
			if not _is_shown("SettingsMenu"):
				phase = "away_show"
				_reset_phase_timer()
				return false
			shell.call("_toggle_settings")
			phase = "away_show"
			_reset_phase_timer()
		"away_show":
			if _is_shown("LaterNotice"):
				_click_named("Fine")
				return false
			if _phase_frames % 8 == 0:
				shell.call("_try_show_pending_away")
			var away := shell.find_child("AwayPopup", true, false) as CanvasItem
			if away == null or not away.visible:
				if _phase_frames > 120:
					var pending_left = shell.get("_pending_away") as Dictionary
					var blocked: bool = shell.call("_blocks_away_queue")
					var screen := str(shell.get("_screen"))
					_fail(
						"away blocked after Specs close at %s pending_empty=%s reason=%s"
						% [str(SIZES[size_i]), pending_left.is_empty(), _block_reason()]
					)
					return true
				return false
			if _phase_frames < 3:
				return false
			var card := shell.find_child("AwayCard", true, false) as Panel
			_assert_card_layout(card, "AwayCard", SIZES[size_i])
			if failed:
				return true
			shell.call("_on_away_dismiss")
			phase = "save_open"
			_reset_phase_timer()
		"save_open":
			var away_up := shell.find_child("AwayPopup", true, false) as CanvasItem
			if away_up != null and away_up.visible:
				shell.call("_on_away_dismiss")
				if _phase_frames > 30:
					_fail("away popup stuck open at %s" % str(SIZES[size_i]))
					return true
				return false
			if _phase_frames < 2:
				return false
			shell.call("_toggle_save_transfer")
			phase = "save_layout"
			_reset_phase_timer()
		"save_layout":
			var panel := shell.find_child("SaveTransferPanel", true, false) as CanvasItem
			var card := shell.find_child("SaveTransferCard", true, false) as Panel
			if panel == null or not panel.visible or card == null or not card.visible:
				if _phase_frames > 180:
					_fail("save transfer panel did not open at %s" % str(SIZES[size_i]))
					return true
				return false
			if card.get_global_rect().size.y < 80.0 and _phase_frames < 8:
				return false
			_assert_card_layout(card, "SaveTransferCard", SIZES[size_i])
			if failed:
				return true
			_click_named("SaveTransferClose")
			size_i += 1
			if size_i >= SIZES.size():
				shell.queue_free()
				expect.call(true, "away/save overlay dialog cards sized and centered at all viewports")
				return true
			shell.queue_free()
			shell = null
			_boot_shell()
			phase = "boot"
			_reset_phase_timer()
	return false


func _reset_phase_timer() -> void:
	age = 0.0
	_phase_frames = 0


func _find_shell(from: Node) -> Control:
	var n: Node = from
	while n != null:
		if n.has_method("confirm_layout_area") and n is Control:
			return n as Control
		n = n.get_parent()
	return null


func _assert_card_layout(card: Panel, label: String, size: Vector2i) -> void:
	if card == null:
		expect.call(false, "%s missing at %s" % [label, str(size)])
		return
	card.force_update_transform()
	var rect := card.get_global_rect()
	expect.call(rect.size.y >= 120.0, "%s height %.1f at %s" % [label, rect.size.y, str(size)])
	expect.call(rect.size.x >= 320.0, "%s width %.1f at %s" % [label, rect.size.x, str(size)])
	var frame := card.get_theme_stylebox("panel") as StyleBox
	expect.call(frame != null, "%s panel frame at %s" % [label, str(size)])
	expect.call(card.is_visible_in_tree(), "%s visible at %s" % [label, str(size)])
	var shell := _find_shell(card)
	var vp_size := shell.size if shell != null and shell.size.x > 1.0 else card.get_viewport().get_visible_rect().size
	var vp_center := vp_size * 0.5
	var card_center := rect.get_center()
	expect.call(absf(card_center.x - vp_center.x) <= 8.0, "%s centered x at %s got %.1f want %.1f" % [label, str(size), card_center.x, vp_center.x])
	expect.call(absf(card_center.y - vp_center.y) <= 14.0, "%s centered y at %s got %.1f want %.1f" % [label, str(size), card_center.y, vp_center.y])


func _block_reason() -> String:
	if shell == null:
		return "no_shell"
	var menu: CanvasItem = shell.get("menu") as CanvasItem
	if menu != null and menu.visible:
		return "menu"
	var away_node: CanvasItem = shell.get("away") as CanvasItem
	if away_node != null and away_node.visible:
		return "away"
	for key in ["confirm", "notice", "offer", "save_transfer_popup", "crew_card", "lab_card", "rebirth_card"]:
		var node: CanvasItem = shell.get(key) as CanvasItem
		if node != null and node.visible:
			return key
	return "none"


func _is_shown(node_name: String) -> bool:
	var n := shell.find_child(node_name, true, false) as CanvasItem
	return n != null and n.visible


func _tutorial_blocking() -> bool:
	var tut := shell.find_child("TutorialCard", true, false) as CanvasItem
	return tut != null and tut.is_visible_in_tree()


func _apply_viewport(size: Vector2i) -> void:
	root.size = size
	if shell != null:
		shell.size = size
		if shell.has_method("apply_window_size"):
			shell.call("apply_window_size", size)


func _boot_shell() -> void:
	var path := "user://away_layout_proof.json"
	OS.set_environment("SPUD_SAVE", path)
	var abs := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs):
		DirAccess.remove_absolute(abs)
	var now := int(Time.get_unix_time_from_system())
	var payload := {
		"version": Farm.SAVE_VERSION,
		"saved_at": now - 7200,
		"fertilizer": 24.0,
		"coins": 16.0,
		"grown": 4,
		"tutorial_done": true,
		"tutorial_step": 0,
		"tutorial_version": Tutorial.VERSION,
		"tutorial_offer": false,
		"upgrade_levels": {},
		"plots": [
			{"crop_id": "plain_potato", "elapsed": 0.5},
			{"crop_id": "plain_potato", "elapsed": 0.2},
			{"crop_id": "plain_potato", "elapsed": 0.0},
			{"crop_id": "plain_potato", "elapsed": 0.0},
		],
		"unlocked": {"plain_potato": true},
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	_title_settings_asserted = false
	shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.name = "LayoutPlayShell"
	root.add_child(shell)
	_apply_viewport(SIZES[0])
	var settings: GameSettings = shell.get("settings") as GameSettings
	if settings != null:
		settings.show_offline_popup = true
		settings.hold_to_confirm = false


func _click_named(node_name: String) -> void:
	var btn := shell.find_child(node_name, true, false) as BaseButton
	if btn == null:
		return
	var now := Time.get_ticks_msec()
	if now - last_click < 300:
		return
	last_click = now
	btn.emit_signal("pressed")


func _fail(msg: String) -> void:
	failed = true
	expect.call(false, msg)