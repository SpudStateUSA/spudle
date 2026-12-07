extends RefCounted
class_name SettingsApply

const BUS_NAMES: PackedStringArray = ["Master", "Music", "SFX", "UI", "Ambience"]


static func ensure_buses() -> void:
	for bus_name in ["Music", "SFX", "UI", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


static func apply_audio(settings: GameSettings, focused: bool) -> void:
	ensure_buses()
	_volume("Master", settings.master, GameSettings.effective_mute(settings, focused))
	_volume("Music", settings.music, false)
	_volume("SFX", settings.sfx, false)
	_volume("UI", settings.ui_volume, false)
	_volume("Ambience", settings.ambience, false)


static func apply_binds(settings: GameSettings) -> void:
	for action in GameSettings.DEFAULT_BINDS.keys():
		if not InputMap.has_action(str(action)):
			InputMap.add_action(str(action))
		InputMap.action_erase_events(str(action))
		var event := InputEventKey.new()
		event.keycode = int(settings.binds.get(action, GameSettings.DEFAULT_BINDS[action])) as Key
		event.physical_keycode = event.keycode
		InputMap.action_add_event(str(action), event)
	for retired in _retired_input_actions():
		if InputMap.has_action(retired):
			InputMap.erase_action(retired)


static func _retired_input_actions() -> PackedStringArray:
	return PackedStringArray([
		"open_buildings",
		"start_or_skip_battle",
		"ability_1",
		"ability_2",
	])


static func apply_display(settings: GameSettings, window: Window) -> void:
	if window == null or settings == null:
		return
	var res := settings.resolution
	var screen_idx := DisplayLayout.pick_screen_index(
		DisplayServer.window_get_current_screen(),
		DisplayServer.get_screen_count()
	)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	match settings.window_mode:
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var usable := DisplayServer.screen_get_usable_rect(screen_idx)
			var outer := DisplayLayout.outer_size(res)
			if usable.size.x < 1 or usable.size.y < 1:
				DisplayServer.window_set_size(res)
				window.size = res
			elif outer.x > usable.size.x or outer.y > usable.size.y:
				var presets: Array = []
				for p in DisplayScale.resolutions_for(DisplayServer.screen_get_size(screen_idx)):
					presets.append(p)
				var placement := DisplayLayout.windowed_placement(res, usable, presets)
				var outer_pos: Vector2i = placement["outer_pos"]
				var client_size: Vector2i = placement["client_size"]
				DisplayServer.window_set_position(outer_pos)
				DisplayServer.window_set_size(client_size)
				window.position = outer_pos
				window.size = client_size
			else:
				DisplayServer.window_set_size(res)
				window.size = res
	_apply_content_scale(window, settings)
	apply_fps_cap(settings)
	DisplayLog.log_apply(settings, window)


static func borderless_active() -> bool:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		return true
	return (
		mode == DisplayServer.WINDOW_MODE_WINDOWED
		and DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
	)


static func _apply_content_scale(window: Window, settings: GameSettings) -> void:
	window.content_scale_size = DisplayScale.BASE
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_factor = 1.0
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL


static func apply_fps_cap(settings: GameSettings) -> void:
	settings.fps_cap = GameSettings.normalize_fps_cap(settings.fps_cap)
	var cap := settings.fps_cap
	var refresh := DisplayServer.screen_get_refresh_rate()
	if refresh <= 1.0:
		refresh = float(ProjectSettings.get_setting("application/run/max_fps", 60))
	if refresh <= 1.0:
		refresh = 60.0
	if cap < int(refresh + 0.5):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	else:
		var capped_vsync := DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED
		DisplayServer.window_set_vsync_mode(capped_vsync)
	Engine.max_fps = cap


static func bind_keycode(action: String) -> int:
	if not InputMap.has_action(action):
		return 0
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return 0
	var event := events[0] as InputEventKey
	if event == null:
		return 0
	return int(event.keycode)


static func _volume(bus_name: String, linear: float, mute: bool) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var heard := maxf(linear, 0.0001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(heard))
	AudioServer.set_bus_mute(idx, mute)