extends RefCounted
class_name DisplayLog

const PATH := "user://logs/display.log"
const MAX_LINES := 200
const FRAME_MARGIN_WINDOWED := 28

static var _test_lines: Array[String] = []
static var _test_capture := false
static var _runner_active := false


static func set_test_runner_active(active: bool) -> void:
	_runner_active = active


static func begin_test_capture() -> void:
	_test_lines.clear()
	_test_capture = true


static func end_test_capture() -> PackedStringArray:
	_test_capture = false
	return PackedStringArray(_test_lines)


static func stored_line_body(stored: String) -> String:
	var idx := stored.find("tag=")
	if idx >= 0:
		return stored.substr(idx)
	return stored


static func log_apply(settings: GameSettings, window: Window) -> void:
	if settings == null or window == null:
		return
	if _runner_active and not _test_capture:
		return
	if not _test_capture and not _should_persist(window):
		return
	var margin_px := _frame_margin_px(settings)
	var line := _format_line(settings, window, "apply", margin_px)
	_record_line(line)
	if window.is_inside_tree():
		_attach_settle(settings, window, margin_px)


static func _frame_margin_px(settings: GameSettings) -> int:
	if settings == null or settings.window_mode != "windowed":
		return 0
	return FRAME_MARGIN_WINDOWED


static func _should_persist(window: Window) -> bool:
	if window == null or not window.visible:
		return false
	var tree := window.get_tree()
	if tree == null:
		return false
	return window == tree.root


static func _format_line(settings: GameSettings, window: Window, tag: String, margin_px: int) -> String:
	var screen_idx := DisplayServer.window_get_current_screen()
	var screen_pos := DisplayServer.screen_get_position(screen_idx)
	var screen_size := DisplayServer.screen_get_size(screen_idx)
	var usable := DisplayServer.screen_get_usable_rect(screen_idx)
	var win_pos := DisplayServer.window_get_position()
	var win_size := DisplayServer.window_get_size()
	var vp_size := Vector2.ZERO
	if window != null:
		var viewport := window.get_viewport()
		if viewport != null:
			vp_size = viewport.get_visible_rect().size
	return (
		"tag=%s req_mode=%s req_res=%s frame_margin=%d "
		% [tag, settings.window_mode, str(settings.resolution), margin_px]
		+ "win_pos=%s win_size=%s ds_mode=%d borderless=%s "
		% [
			str(win_pos),
			str(win_size),
			DisplayServer.window_get_mode(),
			str(SettingsApply.borderless_active()),
		]
		+ "screen_idx=%d screen_pos=%s screen_size=%s screen_scale=%.3f usable=%s "
		% [screen_idx, str(screen_pos), str(screen_size), DisplayServer.screen_get_scale(), str(usable)]
		+ "content_scale_size=%s content_scale_mode=%d content_scale_aspect=%d vp_size=%s"
		% [str(window.content_scale_size), int(window.content_scale_mode), int(window.content_scale_aspect), str(vp_size)]
	)


static func _log_settle(settings: GameSettings, window: Window, margin_px: int) -> void:
	if settings == null or window == null:
		return
	if _runner_active and not _test_capture:
		return
	if not _test_capture and not _should_persist(window):
		return
	if settings.window_mode == "borderless":
		var screen_idx := DisplayServer.window_get_current_screen()
		var screen_pos := DisplayServer.screen_get_position(screen_idx)
		var screen_size := DisplayServer.screen_get_size(screen_idx)
		DisplayServer.window_set_position(screen_pos)
		DisplayServer.window_set_size(screen_size)
		window.position = screen_pos
		window.size = screen_size
	var line := _format_line(settings, window, "settle", margin_px)
	_record_line(line)


static func _attach_settle(settings: GameSettings, window: Window, margin_px: int) -> void:
	var runner := SettleRunner.new()
	runner.settings = settings
	runner.window = window
	runner.margin_px = margin_px
	window.call_deferred("add_child", runner)


static func _record_line(line: String) -> void:
	if _test_capture:
		if _test_lines.is_empty() or _test_lines[_test_lines.size() - 1] != line:
			_test_lines.append(line)
		return
	_append_file(line)


static func _append_file(line: String) -> void:
	if _runner_active:
		return
	DirAccess.make_dir_recursive_absolute(PATH.get_base_dir())
	var prior := ""
	if FileAccess.file_exists(PATH):
		prior = FileAccess.get_file_as_string(PATH)
	var stamp := Time.get_datetime_string_from_system(true, true)
	var full := "%s | %s" % [stamp, line]
	var lines: Array = prior.split("\n", false)
	if lines.size() > 0:
		var last_body := stored_line_body(str(lines[lines.size() - 1]))
		if last_body == line:
			return
	lines.append(full)
	while lines.size() > MAX_LINES:
		lines.remove_at(0)
	var out := "\n".join(lines)
	if out != "":
		out += "\n"
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("DisplayLog could not write %s err=%s" % [PATH, str(FileAccess.get_open_error())])
		return
	file.store_string(out)


class SettleRunner extends Node:
	var settings: GameSettings
	var window: Window
	var margin_px: int = 0

	func _ready() -> void:
		call_deferred("_run")


	func _run() -> void:
		await get_tree().process_frame
		DisplayLog._log_settle(settings, window, margin_px)
		queue_free()