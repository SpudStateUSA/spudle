extends RefCounted
class_name DisplayLayout

## Extra width/height beyond the requested client resolution (Win11 title bar + frame).
const WINDOW_OUTER_CHROME := Vector2i(18, 47)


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


static func outer_size(client: Vector2i) -> Vector2i:
	return client + WINDOW_OUTER_CHROME


static func largest_fitting_client(usable: Rect2i, presets: Array) -> Vector2i:
	var best := Vector2i.ZERO
	for raw in presets:
		var preset: Vector2i = raw
		var outer := outer_size(preset)
		if outer.x <= usable.size.x and outer.y <= usable.size.y:
			if preset.x > best.x or (preset.x == best.x and preset.y > best.y):
				best = preset
	return best


static func center_outer_pos(outer: Vector2i, usable: Rect2i) -> Vector2i:
	var pos := usable.position + (usable.size - outer) / 2
	pos.x = clampi(pos.x, usable.position.x, usable.position.x + usable.size.x - outer.x)
	pos.y = clampi(pos.y, usable.position.y, usable.position.y + usable.size.y - outer.y)
	return pos


static func windowed_placement(
	requested_client: Vector2i,
	usable: Rect2i,
	presets: Array,
) -> Dictionary:
	var client := requested_client
	var outer := outer_size(client)
	if outer.x > usable.size.x or outer.y > usable.size.y:
		var fit := largest_fitting_client(usable, presets)
		if fit.x < 1:
			fit = Vector2i(maxi(1, usable.size.x - WINDOW_OUTER_CHROME.x), maxi(1, usable.size.y - WINDOW_OUTER_CHROME.y))
		client = fit
		outer = outer_size(client)
	var pos := center_outer_pos(outer, usable)
	return {"client_size": client, "outer_pos": pos, "outer_size": outer}