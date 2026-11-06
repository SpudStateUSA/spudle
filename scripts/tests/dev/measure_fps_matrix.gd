extends SceneTree

# Runs under X11; logs PT6_FPS_MATRIX lines for docs/proof/m7/pt6-fps-matrix.log

var _main: Node
var _wait := 0
var _queue: Array[Dictionary] = []
var _job: Dictionary = {}
var _sample := 0
var _sum := 0.0
const SAMPLE_FRAMES := 120


func _init() -> void:
	for cap in [30, 60, 120]:
		for vs in [true, false]:
			_queue.append({"cap": cap, "vsync": vs})


func _process(delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _main == null:
		var packed := load("res://scenes/main.tscn") as PackedScene
		_main = packed.instantiate()
		root.add_child(_main)
		root.size = Vector2i(1280, 720)
		_wait = 2
		return false
	if _job.is_empty():
		if _queue.is_empty():
			print("PT6_FPS_MATRIX done")
			quit(0)
			return true
		_job = _queue[0]
		_queue.remove_at(0)
		var settings: GameSettings = _main.get("settings")
		settings.fps_cap = int(_job.cap)
		settings.vsync = bool(_job.vsync)
		SettingsApply.apply_display(settings, root)
		_main.call_deferred("_enter_farm")
		_sample = 0
		_sum = 0.0
		_wait = 25
		return false
	if _sample < SAMPLE_FRAMES:
		_sum += delta
		_sample += 1
		return false
	var avg := _sum / float(SAMPLE_FRAMES)
	var fps := 1.0 / avg if avg > 0.0 else 0.0
	var cap: int = int(_job.cap)
	var vs: bool = bool(_job.vsync)
	print(
		"PT6_FPS_MATRIX cap=%d vsync_setting=%s Engine.max_fps=%d vsync_mode=%d avg_fps=%.2f"
		% [cap, str(vs), Engine.max_fps, DisplayServer.window_get_vsync_mode(), fps]
	)
	_job = {}
	_wait = 2
	return false
