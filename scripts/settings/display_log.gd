extends RefCounted
class_name DisplayLog

const PATH := "user://logs/display.log"
const MAX_LINES := 200


static func log_apply(settings: GameSettings, window: Window) -> void:
	if settings == null or window == null:
		return
	var viewport := window.get_viewport()
	var vp_rect := viewport.get_visible_rect() if viewport != null else Rect2()
	var farm_bg := ""
	if window.is_inside_tree():
		var tree := window.get_tree()
		if tree != null:
			var shell := tree.root.get_node_or_null("Main")
			if shell != null:
				var bg := shell.find_child("FarmBackground", true, false) as Control
				if bg != null:
					farm_bg = "farm_bg_global=%s" % str(bg.get_global_rect())
	var line := (
		"req_mode=%s req_res=%s "
		% [settings.window_mode, str(settings.resolution)]
		+ "ds_mode=%d borderless=%s ds_size=%s screen=%s scale=%.3f dpi=%.2f "
		% [
			DisplayServer.window_get_mode(),
			str(SettingsApply.borderless_active()),
			str(DisplayServer.window_get_size()),
			str(DisplayServer.screen_get_size()),
			DisplayServer.screen_get_scale(),
			DisplayServer.screen_get_dpi(),
		]
		+ "content_scale_size=%s mode=%d aspect=%d factor=%.3f stretch=%d "
		% [
			str(window.content_scale_size),
			int(window.content_scale_mode),
			int(window.content_scale_aspect),
			window.content_scale_factor,
			int(window.content_scale_stretch),
		]
		+ "window_size=%s vp=%s %s"
		% [str(window.size), str(vp_rect.size), farm_bg]
	)
	_append(line)


static func _append(line: String) -> void:
	DirAccess.make_dir_recursive_absolute(PATH.get_base_dir())
	var prior := ""
	if FileAccess.file_exists(PATH):
		prior = FileAccess.get_file_as_string(PATH)
	var stamp := Time.get_datetime_string_from_system(true, true)
	var lines: Array = prior.split("\n", false)
	lines.append("%s %s" % [stamp, line])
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