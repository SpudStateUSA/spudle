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
			return DisplayServer.WINDOW_MODE_FULLSCREEN
		"fullscreen":
			return DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		_:
			return DisplayServer.WINDOW_MODE_WINDOWED


static func mode_satisfied(requested_mode: String, ds_mode: int, borderless_flag: bool) -> bool:
	match requested_mode:
		"borderless":
			return ds_mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		"fullscreen":
			return ds_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		_:
			return ds_mode == DisplayServer.WINDOW_MODE_WINDOWED and not borderless_flag


static func outer_size(client: Vector2i, decoration: Vector2i) -> Vector2i:
	return client + decoration


## Godot reports window position in client (inner) coordinates; decorations extend up/left.
static func decoration_insets(decoration: Vector2i) -> Vector2i:
	if decoration == Vector2i.ZERO:
		return Vector2i.ZERO
	var left := decoration.x / 2
	var bottom_chrome := mini(10, decoration.y)
	var top := decoration.y - bottom_chrome
	return Vector2i(left, top)


static func outer_pos_from_client(client_pos: Vector2i, decoration: Vector2i) -> Vector2i:
	return client_pos - decoration_insets(decoration)


static func client_pos_from_outer(outer_pos: Vector2i, decoration: Vector2i) -> Vector2i:
	return outer_pos + decoration_insets(decoration)


static func outer_rect_from_client(client_pos: Vector2i, client_size: Vector2i, decoration: Vector2i) -> Rect2i:
	return Rect2i(outer_pos_from_client(client_pos, decoration), outer_size(client_size, decoration))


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
	current_client_pos: Vector2i,
) -> Dictionary:
	var client := requested_client
	if needs_shrink(requested_client, usable, decoration):
		client = largest_16_9_client(usable, decoration)
	var outer := outer_size(client, decoration)
	var outer_pos := clamp_outer_pos(outer_pos_from_client(current_client_pos, decoration), outer, usable)
	var client_pos := client_pos_from_outer(outer_pos, decoration)
	return {"client_size": client, "client_pos": client_pos, "outer_pos": outer_pos, "outer_size": outer}