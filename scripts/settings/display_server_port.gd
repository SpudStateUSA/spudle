extends RefCounted
class_name DisplayServerPort

static var _backend: DisplayServerBackend = null


static func get_port() -> DisplayServerBackend:
	if _backend == null:
		_backend = DisplayServerBackendReal.new()
	return _backend


static func use_backend(backend: DisplayServerBackend) -> void:
	_backend = backend


static func use_real() -> void:
	_backend = DisplayServerBackendReal.new()


class DisplayServerBackend:
	extends RefCounted

	func get_screen_count() -> int:
		return 1

	func window_get_current_screen() -> int:
		return 0

	func screen_get_position(screen_idx: int) -> Vector2i:
		return Vector2i.ZERO

	func screen_get_size(screen_idx: int) -> Vector2i:
		return Vector2i.ZERO

	func screen_get_usable_rect(screen_idx: int) -> Rect2i:
		return Rect2i()

	func screen_get_scale(screen_idx: int) -> float:
		return 1.0

	func screen_get_refresh_rate() -> float:
		return 60.0

	func window_get_mode() -> int:
		return DisplayServer.WINDOW_MODE_WINDOWED

	func window_set_mode(mode: int) -> void:
		pass

	func window_get_flag(flag: int) -> bool:
		return false

	func window_set_flag(flag: int, enabled: bool) -> void:
		pass

	func window_get_position() -> Vector2i:
		return Vector2i.ZERO

	func window_set_position(pos: Vector2i) -> void:
		pass

	func window_get_size() -> Vector2i:
		return Vector2i.ZERO

	func window_set_size(size: Vector2i) -> void:
		pass

	func window_get_size_with_decorations() -> Vector2i:
		return window_get_size()

	func window_get_position_with_decorations() -> Vector2i:
		return window_get_position()

	func decoration_insets() -> Vector2i:
		var client_pos := window_get_position()
		var outer_pos := window_get_position_with_decorations()
		if client_pos == outer_pos:
			return Vector2i.ZERO
		return client_pos - outer_pos

	func decoration_delta() -> Vector2i:
		var inner := window_get_size()
		var outer := window_get_size_with_decorations()
		return outer - inner

	func window_get_vsync_mode() -> int:
		return DisplayServer.VSYNC_ENABLED

	func window_set_vsync_mode(mode: int) -> void:
		pass


class DisplayServerBackendReal extends DisplayServerBackend:
	func get_screen_count() -> int:
		return DisplayServer.get_screen_count()

	func window_get_current_screen() -> int:
		return DisplayServer.window_get_current_screen()

	func screen_get_position(screen_idx: int) -> Vector2i:
		return DisplayServer.screen_get_position(screen_idx)

	func screen_get_size(screen_idx: int) -> Vector2i:
		return DisplayServer.screen_get_size(screen_idx)

	func screen_get_usable_rect(screen_idx: int) -> Rect2i:
		return DisplayServer.screen_get_usable_rect(screen_idx)

	func screen_get_scale(screen_idx: int) -> float:
		return DisplayServer.screen_get_scale(screen_idx)

	func screen_get_refresh_rate() -> float:
		return DisplayServer.screen_get_refresh_rate()

	func window_get_mode() -> int:
		return DisplayServer.window_get_mode()

	func window_set_mode(mode: int) -> void:
		DisplayServer.window_set_mode(mode)

	func window_get_flag(flag: int) -> bool:
		return DisplayServer.window_get_flag(flag)

	func window_set_flag(flag: int, enabled: bool) -> void:
		DisplayServer.window_set_flag(flag, enabled)

	func window_get_position() -> Vector2i:
		return DisplayServer.window_get_position()

	func window_set_position(pos: Vector2i) -> void:
		DisplayServer.window_set_position(pos)

	func window_get_size() -> Vector2i:
		return DisplayServer.window_get_size()

	func window_set_size(size: Vector2i) -> void:
		DisplayServer.window_set_size(size)

	func window_get_size_with_decorations() -> Vector2i:
		return DisplayServer.window_get_size_with_decorations()

	func window_get_position_with_decorations() -> Vector2i:
		return DisplayServer.window_get_position_with_decorations()

	func window_get_vsync_mode() -> int:
		return DisplayServer.window_get_vsync_mode()

	func window_set_vsync_mode(mode: int) -> void:
		DisplayServer.window_set_vsync_mode(mode)


class DisplayServerBackendFake extends DisplayServerBackend:
	var screens: Array = []
	var current_screen: int = 0
	var applied_mode: int = DisplayServer.WINDOW_MODE_WINDOWED
	var readback_mode: int = -1
	var borderless_flag: bool = false
	var window_set_mode_call_count: int = 0
	var window_position: Vector2i = Vector2i.ZERO
	var client_size: Vector2i = Vector2i(1280, 720)
	var decoration_for_size: Dictionary = {}
	var inset_for_size: Dictionary = {}
	var default_decoration: Vector2i = Vector2i.ZERO
	var default_insets: Vector2i = Vector2i.ZERO


	func configure_mixed_dpi_pc() -> void:
		screens = [
			{
				"position": Vector2i(2400, 0),
				"size": Vector2i(2560, 1440),
				"usable": Rect2i(2400, 0, 2560, 1380),
				"scale": 1.0,
			},
			{
				"position": Vector2i(-1920, 174),
				"size": Vector2i(1920, 1080),
				"usable": Rect2i(-1920, 174, 1920, 1080),
				"scale": 1.25,
			},
		]
		current_screen = 0
		default_decoration = Vector2i(18, 47)
		default_insets = Vector2i(9, 38)


	func configure_xvfb_like() -> void:
		screens = [
			{
				"position": Vector2i.ZERO,
				"size": Vector2i(1280, 720),
				"usable": Rect2i(0, 0, 1280, 720),
				"scale": 1.0,
			},
		]
		current_screen = 0
		default_decoration = Vector2i(18, 47)
		default_insets = Vector2i(9, 38)


	func configure_xvfb_2560() -> void:
		screens = [
			{
				"position": Vector2i.ZERO,
				"size": Vector2i(2560, 1440),
				"usable": Rect2i(0, 0, 2560, 1440),
				"scale": 1.0,
			},
		]
		current_screen = 0
		default_decoration = Vector2i.ZERO
		default_insets = Vector2i.ZERO


	func configure_win11_dual_monitor() -> void:
		screens = [
			{
				"position": Vector2i.ZERO,
				"size": Vector2i(2560, 1440),
				"usable": Rect2i(0, 0, 2560, 1380),
				"scale": 1.0,
				"insets": Vector2i(9, 38),
			},
			{
				"position": Vector2i(-1920, 174),
				"size": Vector2i(1920, 1080),
				"usable": Rect2i(-1920, 174, 1920, 1080),
				"scale": 1.25,
				# Estimated 125% taskbar/title insets; not measured on hardware this round.
				"insets": Vector2i(11, 48),
			},
		]
		current_screen = 0
		default_decoration = Vector2i(18, 47)
		default_insets = Vector2i(9, 38)


	func _screen(screen_idx: int) -> Dictionary:
		if screens.is_empty():
			return {"position": Vector2i.ZERO, "size": Vector2i.ZERO, "usable": Rect2i(), "scale": 1.0}
		var idx := clampi(screen_idx, 0, screens.size() - 1)
		return screens[idx]


	func get_screen_count() -> int:
		return maxi(screens.size(), 1)

	func window_get_current_screen() -> int:
		return current_screen

	func screen_get_position(screen_idx: int) -> Vector2i:
		return _screen(screen_idx)["position"]

	func screen_get_size(screen_idx: int) -> Vector2i:
		return _screen(screen_idx)["size"]

	func screen_get_usable_rect(screen_idx: int) -> Rect2i:
		return _screen(screen_idx)["usable"]

	func screen_get_scale(screen_idx: int) -> float:
		return float(_screen(screen_idx)["scale"])


	func window_get_mode() -> int:
		if readback_mode >= 0:
			return readback_mode
		return applied_mode

	func window_set_mode(mode: int) -> void:
		window_set_mode_call_count += 1
		applied_mode = mode
		if mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			var screen := _screen(current_screen)
			window_position = screen["position"]
			client_size = screen["size"]
		_maybe_promote_borderless()


	func window_get_flag(flag: int) -> bool:
		if flag == DisplayServer.WINDOW_FLAG_BORDERLESS:
			return borderless_flag
		return false

	func window_set_flag(flag: int, enabled: bool) -> void:
		if flag == DisplayServer.WINDOW_FLAG_BORDERLESS:
			borderless_flag = enabled
			_maybe_promote_borderless()


	func window_get_position() -> Vector2i:
		return window_position

	func window_set_position(pos: Vector2i) -> void:
		window_position = pos
		_maybe_promote_borderless()


	func window_get_size() -> Vector2i:
		return client_size

	func window_set_size(size: Vector2i) -> void:
		if applied_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			applied_mode = DisplayServer.WINDOW_MODE_WINDOWED
		client_size = size
		_maybe_promote_borderless()


	func _maybe_promote_borderless() -> void:
		if not borderless_flag:
			return
		var screen := _screen(current_screen)
		var screen_pos: Vector2i = screen["position"]
		var screen_size: Vector2i = screen["size"]
		if window_position == screen_pos and client_size == screen_size:
			applied_mode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


	func window_get_position_with_decorations() -> Vector2i:
		return window_get_position() - _insets_for()


	func decoration_insets() -> Vector2i:
		return _insets_for()


	func window_get_size_with_decorations() -> Vector2i:
		if borderless_flag or applied_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			return client_size
		return client_size + _decoration_for(client_size)


	func decoration_delta() -> Vector2i:
		if borderless_flag or applied_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			return Vector2i.ZERO
		return _decoration_for(client_size)


	func insets_for_screen(screen_idx: int) -> Vector2i:
		var screen := _screen(screen_idx)
		if screen.has("insets"):
			return screen["insets"]
		return default_insets


	func _decoration_for(size: Vector2i) -> Vector2i:
		var key := "%d,%d" % [size.x, size.y]
		if decoration_for_size.has(key):
			return decoration_for_size[key]
		return default_decoration


	func _insets_for() -> Vector2i:
		if borderless_flag:
			return Vector2i.ZERO
		var size := window_get_size()
		var key := "%d,%d" % [size.x, size.y]
		if inset_for_size.has(key):
			return inset_for_size[key]
		return insets_for_screen(current_screen)