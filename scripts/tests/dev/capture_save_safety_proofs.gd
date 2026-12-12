extends SceneTree

static func _out_dir() -> String:
	var custom := OS.get_environment("SPUD_CAPTURE_OUT")
	return custom if custom != "" else "/tmp/spud-save-safety-captures"


const SIZES := [
	Vector2i(1024, 576),
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var main: Node
var phase := "boot"
var size_i := 0
var _wait := 0
var _hold := 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(_out_dir())


func _process(_delta: float) -> bool:
	if _hold > 0:
		_hold -= 1
		return false
	match phase:
		"boot":
			_write_save()
			OS.set_environment("SPUD_SAVE", "user://save_safety_proof.json")
			main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			root.add_child(main)
			var settings: GameSettings = main.get("settings") as GameSettings
			if settings != null:
				settings.show_offline_popup = true
			_set_phase("title")
		"title":
			if _visible("PlayButton"):
				if not _visible("SettingsMenu"):
					_click("SettingsButton")
					return false
				_click("PlayButton")
				_set_phase("farm", 6)
			else:
				_bump_timeout("title")
		"farm":
			if str(main.get("_screen")) != "farm":
				_bump_timeout("farm")
				return false
			root.size = SIZES[size_i]
			main.call("apply_window_size", SIZES[size_i])
			_set_phase("close_specs", 20)
		"close_specs":
			if _visible("LaterNotice"):
				_click("Fine")
				return false
			if _visible("SettingsMenu"):
				main.call("_toggle_settings")
				_set_phase("away_shot", 16)
			else:
				main.call("_try_show_pending_away")
				_set_phase("away_shot", 16)
		"away_shot":
			if _visible("AwayPopup") and _visible("AwayCard"):
				var card := main.find_child("AwayCard", true, false) as Control
				if card != null and card.get_global_rect().size.y < 80.0:
					return false
				var sz: Vector2i = SIZES[size_i]
				_shot("save-safety-welcome-back-%dx%d.png" % [sz.x, sz.y])
				main.call("_on_away_dismiss")
				_set_phase("save_open", 12)
			else:
				if _wait > 30:
					main.call("_try_show_pending_away")
				_bump_timeout("away popup")
		"save_open":
			main.call("_toggle_save_transfer")
			_set_phase("save_shot", 14)
		"save_shot":
			if _visible("SaveTransferPanel") and _visible("SaveTransferCard"):
				var card := main.find_child("SaveTransferCard", true, false) as Control
				if card != null and card.get_global_rect().size.y < 80.0:
					return false
				var sz: Vector2i = SIZES[size_i]
				_shot("save-safety-export-import-%dx%d.png" % [sz.x, sz.y])
				main.call("_toggle_save_transfer")
				size_i += 1
				if size_i >= SIZES.size():
					print("SAVE_SAFETY_CAPTURE_DONE")
					quit(0)
					return true
				main.queue_free()
				main = null
				phase = "boot"
				_wait = 0
				_hold = 4
			else:
				_bump_timeout("save panel")
	return false


func _write_save() -> void:
	var path := "user://save_safety_proof.json"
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


func _set_phase(next: String, hold_frames: int = 0) -> void:
	phase = next
	_wait = 0
	_hold = hold_frames


func _bump_timeout(label: String) -> void:
	_wait += 1
	if _wait > 360:
		_fail("%s timed out" % label)


func _visible(name: String) -> bool:
	if main == null:
		return false
	var n := main.find_child(name, true, false)
	return n != null and n.visible


func _click(name: String) -> void:
	var btn := main.find_child(name, true, false) as BaseButton
	if btn == null:
		return
	btn.emit_signal("pressed")


func _shot(file_name: String) -> void:
	var tex := root.get_viewport().get_texture()
	if tex == null:
		_fail("viewport texture missing for %s" % file_name)
	var img := tex.get_image()
	var path := "%s/%s" % [_out_dir(), file_name]
	var err := img.save_png(path)
	if err != OK:
		_fail("png write failed %s" % path)
	print("SAVE_SAFETY_CAPTURE %s" % path)


func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)