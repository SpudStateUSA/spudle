extends SceneTree

const OUT_DIR := "/cursor/stores/bc-6201118e-8554-43cb-a5c4-c1c91f579a6a/media"
const SIZE := Vector2i(1280, 720)

var main: Node
var phase := "boot"
var _wait := 0
var _hold := 0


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
				_set_phase("farm")
			else:
				_bump_timeout("title")
		"farm":
			if _visible("FarmView"):
				main.call("apply_window_size", SIZE)
				_click("CoachSkip")
				_set_phase("away_setup", 20)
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
			main.call("_show_away", report)
			_set_phase("away_shot", 8)
		"away_shot":
			if _visible("AwayPopup"):
				_shot("save-safety-welcome-back-1280x720.png")
				_click("AwayDismiss")
				_set_phase("save_open", 10)
			else:
				_bump_timeout("away popup")
		"save_open":
			_click("SaveDataButton")
			_set_phase("save_shot", 12)
		"save_shot":
			if _visible("SaveTransferPanel"):
				_shot("save-safety-export-import-1280x720.png")
				print("SAVE_SAFETY_CAPTURE_DONE")
				quit(0)
				return true
			_bump_timeout("save panel")
	return false


func _set_phase(next: String, hold_frames: int = 0) -> void:
	phase = next
	_wait = 0
	_hold = hold_frames


func _bump_timeout(label: String) -> void:
	_wait += 1
	if _wait > 300:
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
	var path := "%s/%s" % [OUT_DIR, file_name]
	var err := img.save_png(path)
	if err != OK:
		_fail("png write failed %s" % path)
	print("SAVE_SAFETY_CAPTURE %s" % path)


func _fail(msg: String) -> void:
	push_error(msg)
	quit(1)