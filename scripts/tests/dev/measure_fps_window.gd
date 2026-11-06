extends SceneTree

const SAMPLE := 180

var _main: Node
var _wait := 0
var _frames := 0
var _sum_delta := 0.0
var _cap := 60


func _init() -> void:
	var cap_text := OS.get_environment("SPUD_FPS_CAP")
	if cap_text != "":
		_cap = int(cap_text)


func _process(delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _main == null:
		var packed := load("res://scenes/main.tscn") as PackedScene
		_main = packed.instantiate()
		root.add_child(_main)
		root.size = Vector2i(1280, 720)
		_wait = 3
		return false
	if _frames == 0:
		var settings: GameSettings = _main.get("settings")
		settings.fps_cap = _cap
		settings.vsync = true
		SettingsApply.apply_display(settings, root)
		_main.call_deferred("_enter_farm")
		_wait = 8
		_frames = 1
		return false
	if _frames <= SAMPLE:
		_sum_delta += delta
		_frames += 1
		return false
	var avg := _sum_delta / float(SAMPLE - 1)
	var fps := 1.0 / avg if avg > 0.0 else 0.0
	print(
		"MEASURE_FPS cap=%d Engine.max_fps=%d vsync_mode=%d vsync_setting=%s avg_fps=%.2f peak_ok=%s"
		% [
			_cap,
			Engine.max_fps,
			DisplayServer.window_get_vsync_mode(),
			str(settings_vsync()),
			fps,
			str(_cap <= 0 or fps <= float(_cap) + 2.5),
		]
	)
	quit(0 if (_cap <= 0 or fps <= float(_cap) + 2.5) else 1)
	return true


func settings_vsync() -> bool:
	var settings: GameSettings = _main.get("settings")
	return settings != null and settings.vsync
