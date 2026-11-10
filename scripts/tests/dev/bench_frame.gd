extends SceneTree

## Frame probe for the live farm.
## wall_us is the gap between entries to this main-loop _process, so it includes the fps-cap sleep.
## script_us is the gap from that entry to a sentinel processed after the farm, so it is node _process time only.
## TIME_PROCESS is the engine's one-second max and is not the per-frame number.

var _mode := "playing"
var _surface := "headless"
var _warmup := 180
var _sample := 600
var _main: Node
var _sentinel: FrameSentinel
var _phase := 0
var _i := 0
var _filled := 0
var _enter_us := 0
var _script_us := -1
var _wall := PackedFloat64Array()
var _script := PackedFloat64Array()
var _mem0 := 0
var _obj0 := 0
var _node0 := 0
var _orph0 := 0
var _save_before := 0
var _uncap := false


class FrameSentinel extends Node:
	var on_hit: Callable

	func _process(_delta: float) -> void:
		if on_hit.is_valid():
			on_hit.call()


func _init() -> void:
	var mode := OS.get_environment("SPUD_BENCH_MODE")
	if mode != "":
		_mode = mode
	var surface := OS.get_environment("SPUD_BENCH_SURFACE")
	if surface != "":
		_surface = surface
	var warm := OS.get_environment("SPUD_BENCH_WARMUP")
	if warm != "":
		_warmup = maxi(1, int(warm))
	var frames := OS.get_environment("SPUD_BENCH_FRAMES")
	if frames != "":
		_sample = maxi(30, int(frames))
	_uncap = _mode == "work" or _mode == "empty_work" or _mode == "sections"
	_wall.resize(_sample)
	_script.resize(_sample)
	_sentinel = FrameSentinel.new()
	_sentinel.name = "BenchSentinel"
	_sentinel.on_hit = _on_sentinel


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	if _phase == 2 and _enter_us > 0 and _script_us >= 0 and _filled < _sample:
		_wall[_filled] = float(now - _enter_us)
		_script[_filled] = float(_script_us)
		_filled += 1
	_enter_us = now
	_script_us = -1
	if _filled >= _sample:
		_report()
		quit(0)
		return true
	if _phase == 0:
		if _sentinel.get_parent() == null:
			root.add_child(_sentinel)
		if _mode == "empty" or _mode == "empty_work":
			_phase = 1
			_i = 0
			return false
		if _main == null:
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			root.move_child(_sentinel, root.get_child_count() - 1)
			root.size = Vector2i(1280, 720)
			DisplayServer.window_set_size(Vector2i(1280, 720))
			return false
		_main.call_deferred("_enter_farm")
		_phase = 1
		_i = 0
		return false
	if _phase == 1:
		_i += 1
		if _i == 8 and (_mode == "playing" or _mode == "work" or _mode == "sections"):
			_finish_tutorial()
		if _i < _warmup:
			return false
		if _mode == "sections":
			_report_sections()
			quit(0)
			return true
		if _mode != "empty" and _mode != "empty_work" and not _farm_ready():
			print("BENCH_FRAME fail=farm_not_ready mode=%s" % _mode)
			quit(1)
			return true
		if _uncap:
			Engine.max_fps = 0
			OS.low_processor_usage_mode = false
			_phase = 3
			_i = 0
			return false
		_begin_sample()
		return false
	if _phase == 3:
		_i += 1
		if _i < 60:
			return false
		_begin_sample()
		return false
	return false


func _report_sections() -> void:
	if not _farm_ready():
		print("BENCH_FRAME fail=farm_not_ready mode=sections")
		return
	var view = _main.get("view")
	var state = _main.get("state")
	var catalog = _main.get("catalog")
	var loops := 300
	print("BENCH_SECTION refresh_us=%.1f" % _time_calls(func() -> void: view.refresh(), loops))
	print("BENCH_SECTION style_nav_us=%.1f" % _time_calls(func() -> void: view._style_nav(), loops))
	print("BENCH_SECTION layout_iso_us=%.1f" % _time_calls(func() -> void: view._layout_iso(), loops))
	print("BENCH_SECTION sync_plots_us=%.1f" % _time_calls(func() -> void: view._sync_plot_visuals(1.0), loops))
	print("BENCH_SECTION rebuild_shop_us=%.1f" % _time_calls(func() -> void: view._rebuild_shop(), loops))
	print("BENCH_SECTION shop_signature_us=%.1f" % _time_calls(func() -> void: view._shop_signature(), loops))
	print("BENCH_SECTION advance_us=%.1f" % _time_calls(func() -> void: Farm.advance(catalog, state, 0.016), loops))
	var button := view.find_child("ScoopButton", true, false) as Button
	if button != null:
		print("BENCH_SECTION paint_scoop_us=%.1f" % _time_calls(func() -> void: ShellTheme.paint(button, "primary", "Scoop the ripe ones"), loops))


func _time_calls(fn: Callable, loops: int) -> float:
	fn.call()
	var t0 := Time.get_ticks_usec()
	for _i in loops:
		fn.call()
	return float(Time.get_ticks_usec() - t0) / float(loops)


func _begin_sample() -> void:
	_mem0 = OS.get_static_memory_usage()
	_obj0 = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_node0 = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_orph0 = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_save_before = _save_mtime()
	_phase = 2
	_filled = 0
	_script_us = -1
	_enter_us = 0


func _on_sentinel() -> void:
	if _phase != 2 or _enter_us == 0:
		return
	_script_us = Time.get_ticks_usec() - _enter_us


func _finish_tutorial() -> void:
	var state = _main.get("state")
	if state == null:
		return
	Tutorial.finish(state)
	var view = _main.get("view")
	if view != null and view.has_method("refresh"):
		view.refresh()


func _farm_ready() -> bool:
	if _main == null:
		return false
	var view = _main.get("view")
	if view == null or not bool(view.visible):
		return false
	var wallet := view.get_node_or_null("Wallet") as Label
	return wallet != null and wallet.text != ""


func _save_mtime() -> int:
	var path := "user://spudpocalypse_save.json"
	if not FileAccess.file_exists(path):
		return 0
	return int(FileAccess.get_modified_time(path))


func _report() -> void:
	var mem1 := OS.get_static_memory_usage()
	var obj1 := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var node1 := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orph1 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var save_changed := 0
	if _save_mtime() != _save_before:
		save_changed = 1
	var entered := 0
	var tutorial_done := 0
	var sim_hold := 0
	var plots := 0
	var wallet := ""
	if _mode != "empty" and _mode != "empty_work":
		entered = 1 if _farm_ready() else 0
		var state = _main.get("state")
		if state != null:
			tutorial_done = 1 if bool(state.tutorial_done) else 0
			sim_hold = 1 if bool(state.tutorial_sim_hold) else 0
			plots = int(state.plots.size())
		var view = _main.get("view")
		var label := view.get_node_or_null("Wallet") as Label
		if label != null:
			wallet = label.text.replace("\n", " ")
	var over_frame := 0
	for value in _wall:
		if value > 20000.0:
			over_frame += 1
	print(
		"BENCH_FRAME mode=%s surface=%s frames=%d entered=%d tutorial_done=%d sim_hold=%d plots=%d save_changed=%d wallet=%s"
		% [_mode, _surface, _sample, entered, tutorial_done, sim_hold, plots, save_changed, wallet]
	)
	print("BENCH_FRAME wall_us %s over_20ms=%d" % [_stats(_wall), over_frame])
	print("BENCH_FRAME script_us %s" % _stats(_script))
	print(
		"BENCH_FRAME memory_static start=%d end=%d delta=%d objects start=%d end=%d delta=%d nodes start=%d end=%d delta=%d orphans start=%d end=%d delta=%d"
		% [_mem0, mem1, mem1 - _mem0, _obj0, obj1, obj1 - _obj0, _node0, node1, node1 - _node0, _orph0, orph1, orph1 - _orph0]
	)
	print(
		"BENCH_FRAME max_fps=%d low_processor=%s"
		% [Engine.max_fps, str(OS.low_processor_usage_mode)]
	)


func _stats(values: PackedFloat64Array) -> String:
	var copy := values.duplicate()
	copy.sort()
	var n := copy.size()
	var med: float = copy[int(n / 2)]
	var p95: float = copy[int(0.95 * float(n - 1))]
	var sum := 0.0
	for value in copy:
		sum += value
	return "median=%.1f min=%.1f p95=%.1f max=%.1f mean=%.1f" % [med, copy[0], p95, copy[n - 1], sum / float(n)]
