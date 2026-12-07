extends SceneTree

static func _out_dir() -> String:
	var custom := OS.get_environment("SPUD_CAPTURE_OUT")
	return custom if custom != "" else "/tmp/spud-save-safety-captures"
const SIZES := [Vector2i(1280, 720), Vector2i(2560, 1440)]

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
			var save_path := "user://save_safety_proof.json"
			var abs := ProjectSettings.globalize_path(save_path)
			if FileAccess.file_exists(abs):
				DirAccess.remove_absolute(abs)
			OS.set_environment("SPUD_SAVE", save_path)
			var packed := load("res://scenes/main.tscn") as PackedScene
			main = packed.instantiate()
			root.add_child(main)
			_set_phase("title")
		"title":
			if _visible("PlayButton"):
				_click("PlayButton")
				_set_phase("farm", 4)
			else:
				_bump_timeout("title")
		"farm":
			if _visible("FarmView"):
				main.call("apply_window_size", SIZES[size_i])
				_click("CoachSkip")
				_set_phase("away_setup", 24)
			else:
				_bump_timeout("farm")
		"away_setup":
			var cat: Catalog = main.get("catalog")
			var state: FarmState = main.get("state")
			if cat == null or state == null:
				_fail("missing catalog or state")
			var now := int(Time.get_unix_time_from_system())
			state.saved_at = now - 8000
			var report := Farm.resume(cat, state, now)
			main.call("_present_away_report", report)
			_set_phase("away_shot", 10)
		"away_shot":
			if _visible("AwayPopup") and _visible("AwayCard"):
				var sz: Vector2i = SIZES[size_i]
				_shot("save-safety-welcome-back-%dx%d.png" % [sz.x, sz.y])
				_click("AwayDismiss")
				_set_phase("save_open", 16)
			else:
				_bump_timeout("away popup")
		"save_open":
			if _tutorial_blocking():
				_set_phase("save_open", 8)
				return false
			_click("SaveDataButton")
			_set_phase("save_shot", 12)
		"save_shot":
			if _visible("SaveTransferPanel") and _visible("SaveTransferCard"):
				var sz: Vector2i = SIZES[size_i]
				_shot("save-safety-export-import-%dx%d.png" % [sz.x, sz.y])
				_click("SaveTransferClose")
				size_i += 1
				if size_i >= SIZES.size():
					print("SAVE_SAFETY_CAPTURE_DONE")
					quit(0)
					return true
				main.call("apply_window_size", SIZES[size_i])
				_set_phase("farm", 8)
			else:
				_bump_timeout("save panel")
	return false


func _tutorial_blocking() -> bool:
	var tut := main.find_child("TutorialCard", true, false) as CanvasItem
	return tut != null and tut.is_visible_in_tree()


func _set_phase(next: String, hold_frames: int = 0) -> void:
	phase = next
	_wait = 0
	_hold = hold_frames


func _bump_timeout(label: String) -> void:
	_wait += 1
	if _wait > 360:
		_fail("%s timed out" % label)


func _visible(name: String) -> bool:
	var n := main.find_child(name, true, false)
	return n != null and n.visible


func _click(name: String) -> void:
	var btn := main.find_child(name, true, false) as BaseButton
	if btn == null:
		return
	btn.emit_signal("pressed")


func _shot(file_name: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	var path := "%s/%s" % [_out_dir(), file_name]
	var err := img.save_png(path)
	if err != OK:
		_fail("png write failed %s" % path)
	print("SAVE_SAFETY_CAPTURE %s" % path)


func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)