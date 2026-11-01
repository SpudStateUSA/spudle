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


static func apply_display(settings: GameSettings, window: Window) -> void:
	var mode := DisplayServer.WINDOW_MODE_WINDOWED
	if settings.window_mode == "borderless":
		mode = DisplayServer.WINDOW_MODE_FULLSCREEN
	elif settings.window_mode == "fullscreen":
		mode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	DisplayServer.window_set_mode(mode)
	if settings.window_mode == "windowed":
		window.size = settings.resolution
		DisplayServer.window_set_size(settings.resolution)
	var vsync_mode := DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync_mode)
	Engine.max_fps = settings.fps_cap
	window.content_scale_size = DisplayScale.BASE
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_factor = 1.0
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL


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
