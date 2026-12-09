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
	var port := DisplayServerPort.get_port()
	var res := settings.resolution
	var screen_idx := DisplayLayout.pick_screen_index(
		port.window_get_current_screen(),
		port.get_screen_count()
	)
	port.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	match settings.window_mode:
		"borderless":
			_apply_borderless(screen_idx, window, port)
		"fullscreen":
			port.window_set_mode(DisplayLayout.display_server_mode("fullscreen"))
		_:
			_apply_windowed(res, screen_idx, window, port)
	_apply_content_scale(window, settings)
	apply_fps_cap(settings)
	DisplayLog.log_apply(settings, window)


static func _apply_borderless(screen_idx: int, window: Window, port: DisplayServerPort.DisplayServerBackend) -> void:
	port.window_set_mode(DisplayLayout.display_server_mode("borderless"))
	port.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	var screen_pos := port.screen_get_position(screen_idx)
	var screen_size := port.screen_get_size(screen_idx)
	port.window_set_position(screen_pos)
	port.window_set_size(screen_size)
	window.position = screen_pos
	window.size = screen_size


static func _apply_windowed(res: Vector2i, screen_idx: int, window: Window, port: DisplayServerPort.DisplayServerBackend) -> void:
	port.window_set_mode(DisplayLayout.display_server_mode("windowed"))
	port.window_set_size(res)
	var usable := port.screen_get_usable_rect(screen_idx)
	var decoration := port.decoration_delta()
	var insets := port.decoration_insets()
	if usable.size.x < 1 or usable.size.y < 1:
		window.size = res
		return
	var placement := DisplayLayout.windowed_placement(
		res, usable, decoration, insets, port.window_get_position()
	)
	var client_pos: Vector2i = placement["client_pos"]
	var client_size: Vector2i = placement["client_size"]
	port.window_set_position(client_pos)
	port.window_set_size(client_size)
	window.position = client_pos
	window.size = client_size


static func borderless_active() -> bool:
	var port := DisplayServerPort.get_port()
	return (
		port.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
		and port.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
	)


static func _apply_content_scale(window: Window, settings: GameSettings) -> void:
	window.content_scale_size = DisplayScale.BASE
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_factor = 1.0
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL


static func apply_fps_cap(settings: GameSettings) -> void:
	var port := DisplayServerPort.get_port()
	settings.fps_cap = GameSettings.normalize_fps_cap(settings.fps_cap)
	var cap := settings.fps_cap
	var refresh := port.screen_get_refresh_rate()
	if refresh <= 1.0:
		refresh = float(ProjectSettings.get_setting("application/run/max_fps", 60))
	if refresh <= 1.0:
		refresh = 60.0
	if cap < int(refresh + 0.5):
		port.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	else:
		var capped_vsync := DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED
		port.window_set_vsync_mode(capped_vsync)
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