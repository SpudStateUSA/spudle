extends RefCounted
class_name DisplayLayout


static func pick_screen_index(current: int, screen_count: int, primary_fallback: int = 0) -> int:
	if screen_count < 1:
		return 0
	if current >= 0 and current < screen_count:
		return current
	if primary_fallback >= 0 and primary_fallback < screen_count:
		return primary_fallback
	return 0


static func display_server_mode(window_mode: String) -> int:
	match window_mode:
		"borderless":
			return DisplayServer.WINDOW_MODE_WINDOWED
		"fullscreen":
			return DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		_:
			return DisplayServer.WINDOW_MODE_WINDOWED


static func screen_rect(port: DisplayServerPort.DisplayServerBackend, screen_idx: int) -> Rect2i:
	return Rect2i(port.screen_get_position(screen_idx), port.screen_get_size(screen_idx))


static func outer_rect(port: DisplayServerPort.DisplayServerBackend) -> Rect2i:
	return Rect2i(port.window_get_position_with_decorations(), port.window_get_size_with_decorations())


static func borderless_rect_satisfied(port: DisplayServerPort.DisplayServerBackend, screen_idx: int) -> bool:
	if not port.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS):
		return false
	return outer_rect(port) == screen_rect(port, screen_idx)


static func mode_satisfied(
	requested_mode: String,
	port: DisplayServerPort.DisplayServerBackend,
	screen_idx: int,
) -> bool:
	match requested_mode:
		"borderless":
			return borderless_rect_satisfied(port, screen_idx)
		"fullscreen":
			return port.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		_:
			return (
				port.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
				and not port.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
			)


static func outer_size(client: Vector2i, decoration: Vector2i) -> Vector2i:
	return client + decoration


static func outer_pos_from_client(client_pos: Vector2i, insets: Vector2i) -> Vector2i:
	return client_pos - insets


static func client_pos_from_outer(outer_pos: Vector2i, insets: Vector2i) -> Vector2i:
	return outer_pos + insets


static func clamp_outer_pos(pos: Vector2i, outer: Vector2i, usable: Rect2i) -> Vector2i:
	var out := pos
	out.x = clampi(out.x, usable.position.x, usable.position.x + usable.size.x - outer.x)
	out.y = clampi(out.y, usable.position.y, usable.position.y + usable.size.y - outer.y)
	return out


static func center_outer_pos(outer: Vector2i, usable: Rect2i) -> Vector2i:
	var pos := usable.position + (usable.size - outer) / 2
	return clamp_outer_pos(pos, outer, usable)


static func largest_16_9_client(usable: Rect2i, decoration: Vector2i) -> Vector2i:
	var max_inner_h := usable.size.y - decoration.y
	var max_inner_w := usable.size.x - decoration.x
	if max_inner_h < 1 or max_inner_w < 1:
		return Vector2i(1, 1)
	for w in range(mini(max_inner_w, max_inner_h * 16 / 9), 0, -1):
		if w * 9 % 16 != 0:
			continue
		var h := w * 9 / 16
		if h >= 1 and h <= max_inner_h:
			return Vector2i(w, h)
	return Vector2i(1, 1)


static func needs_shrink(requested_client: Vector2i, usable: Rect2i, decoration: Vector2i) -> bool:
	if usable.size.x < 1 or usable.size.y < 1:
		return false
	var outer := outer_size(requested_client, decoration)
	return outer.x > usable.size.x or outer.y > usable.size.y


static func windowed_placement(
	requested_client: Vector2i,
	usable: Rect2i,
	decoration: Vector2i,
	insets: Vector2i,
	current_client_pos: Vector2i,
) -> Dictionary:
	var client := requested_client
	if needs_shrink(requested_client, usable, decoration):
		client = largest_16_9_client(usable, decoration)
	var outer := outer_size(client, decoration)
	var outer_pos := clamp_outer_pos(outer_pos_from_client(current_client_pos, insets), outer, usable)
	var client_pos := client_pos_from_outer(outer_pos, insets)
	return {"client_size": client, "client_pos": client_pos, "outer_pos": outer_pos, "outer_size": outer}