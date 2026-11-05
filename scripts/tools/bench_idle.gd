extends SceneTree

const FRAMES := 600

var _main: Node
var _wait := 0
var _frames := 0
var _start_usec := 0


func _init() -> void:
	_start_usec = Time.get_ticks_usec()


func _process(_delta: float) -> bool:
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
		_main.call_deferred("_enter_farm")
		_wait = 2
		_frames += 1
		return false
	_frames += 1
	if _frames < FRAMES:
		return false
	var elapsed := Time.get_ticks_usec() - _start_usec
	print(
		"BENCH_IDLE frames=%d usec=%d per_frame_usec=%.2f"
		% [FRAMES, elapsed, float(elapsed) / float(FRAMES)]
	)
	quit(0)
	return true
