extends RefCounted
class_name RoleRoster

const DATA_PATH := "res://data/role_roster.json"
const POTATO_SPRITE := "res://assets/placeholders/potato_plain_potato.png"
const POTATO_BUST := "res://assets/placeholders/potato_plain_potato_bust.png"
const SHAMBLER_BUST := "res://assets/placeholders/potato_shambler_russet_bust.png"

static var _table: Dictionary = {}
static var _scale := -1.0


static func table() -> Dictionary:
	if not _table.is_empty():
		return _table
	if not FileAccess.file_exists(DATA_PATH):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		_table = parsed
	return _table


static func roles() -> Array:
	var rows = table().get("roles", [])
	if typeof(rows) != TYPE_ARRAY:
		return []
	return rows


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for row in roles():
		if typeof(row) != TYPE_DICTIONARY:
			continue
		out.append(str(row.get("id", "")))
	return out


static func is_role(crop_id: String) -> bool:
	return ids().has(crop_id)


static func find_ids() -> PackedStringArray:
	var out := PackedStringArray()
	var rows = table().get("finds", [])
	if typeof(rows) != TYPE_ARRAY:
		return out
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var id := str(row.get("id", ""))
		if id != "":
			out.append(id)
	return out


## Collection finds and lab roles survive rebirth. Starter potato always returns via _read_unlocks.
static func keeps_unlock(crop_id: String) -> bool:
	if crop_id == "plain_potato":
		return true
	return is_role(crop_id) or find_ids().has(crop_id)


## Every roster bust (Potato, Shambler and the 15 roles) now comes out of the same
## bust pipeline, so none of them need the old eye-line crop.
static func uses_bust(_crop_id: String) -> bool:
	return false


static func pose_to_states() -> Dictionary:
	var mapped = table().get("pose_to_states", {})
	if typeof(mapped) != TYPE_DICTIONARY:
		return {}
	return mapped


static func state_pose(state_name: String) -> String:
	var mapped := pose_to_states()
	for pose in mapped.keys():
		var states = mapped[pose]
		if typeof(states) == TYPE_ARRAY and states.has(state_name):
			return str(pose)
	return ""


static func strip_path(role_id: String, state_name: String) -> String:
	return "res://assets/placeholders/anim/%s_%s.png" % [role_id, state_name]


static func bust_path(role_id: String) -> String:
	if role_id == "plain_potato":
		return POTATO_BUST
	if role_id == "shambler_russet":
		return SHAMBLER_BUST
	return "res://assets/placeholders/potato_%s_bust.png" % role_id


static func eye_y(crop_id: String) -> float:
	if crop_id == "plain_potato":
		var starter = table().get("starter_bust", {})
		if typeof(starter) != TYPE_DICTIONARY:
			return 0.0
		return float(starter.get("eye_y", 0))
	for row in roles():
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if str(row.get("id", "")) == crop_id:
			return float(row.get("eye_y", 0))
	return 0.0


static func portrait_place(tex_w: float, eye: float, center_x: float, frame: float) -> Dictionary:
	var margin := float(table().get("portrait_margin", 4))
	var frac := float(table().get("portrait_eye_fraction", 0.45))
	var drawn := frame - margin
	var scale := drawn / tex_w if tex_w > 0.0 else 1.0
	return {
		"drawn": drawn,
		"position": Vector2(frame * 0.5 - center_x * scale, frame * frac - eye * scale),
	}


static func opaque_center_x(image: Image) -> float:
	if image == null:
		return 0.0
	var min_x := image.get_width()
	var max_x := -1
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a < 0.16:
				continue
			min_x = mini(min_x, x)
			max_x = maxi(max_x, x)
	if max_x < min_x:
		return float(image.get_width()) * 0.5
	return float(min_x + max_x) * 0.5


static func opaque_min_x(image: Image) -> int:
	if image == null:
		return 0
	for x in image.get_width():
		for y in image.get_height():
			if image.get_pixel(x, y).a >= 0.16:
				return x
	return 0


static func body_height(image: Image) -> int:
	if image == null:
		return 0
	var width := image.get_width()
	var height := image.get_height()
	var x0 := int(float(width) * 0.35)
	var x1 := int(float(width) * 0.65)
	var feet := -1
	for y in range(height - 1, -1, -1):
		var hit := false
		for x in range(x0, x1):
			if image.get_pixel(x, y).a > 40.0 / 255.0:
				feet = y
				hit = true
				break
		if hit:
			break
	var sprout := -1
	var y_limit := int(float(height) * 0.42)
	var gx0 := int(float(width) * 0.30)
	var gx1 := int(float(width) * 0.70)
	for y in y_limit:
		for x in range(gx0, gx1):
			var pixel := image.get_pixel(x, y)
			if pixel.a < 160.0 / 255.0:
				continue
			var red := pixel.r * 255.0
			var green := pixel.g * 255.0
			var blue := pixel.b * 255.0
			if green > 80.0 and green > red + 15.0 and green > blue + 5.0:
				sprout = y
	if feet < 0 or sprout < 0:
		return 0
	return feet - sprout


static func _frame_image(tex: Texture2D) -> Image:
	if tex == null:
		return null
	var image := tex.get_image()
	if image == null:
		return null
	var size := int(table().get("frame_size", 256))
	if image.get_width() == size and image.get_height() == size:
		return image
	var frame := Image.create(size, size, false, image.get_format())
	frame.blit_rect(image, Rect2i(0, 0, size, size), Vector2i.ZERO)
	return frame


static func median_role_body() -> float:
	var heights: Array[float] = []
	for role_id in ids():
		var tex := load(strip_path(role_id, "idle")) as Texture2D
		heights.append(float(body_height(_frame_image(tex))))
	if heights.is_empty():
		return 0.0
	heights.sort()
	return heights[heights.size() / 2]


static func potato_body() -> Dictionary:
	var tex := load(POTATO_SPRITE) as Texture2D
	if tex == null or tex.get_image() == null:
		return {"height": 0.0, "width": 1.0}
	var image := tex.get_image()
	return {"height": float(body_height(image)), "width": float(image.get_width())}


static func body_scale() -> float:
	if _scale > 0.0:
		return _scale
	var median := median_role_body()
	var potato := potato_body()
	var frame := float(table().get("frame_size", 256))
	if median <= 0.0 or float(potato.width) <= 0.0 or frame <= 0.0:
		return 0.0
	_scale = (float(potato.height) / float(potato.width)) / (median / frame)
	return _scale


static func apply(cat: Catalog) -> String:
	if table().is_empty():
		return "role roster is missing"
	var timing = table().get("state_timing", {})
	if typeof(timing) != TYPE_DICTIONARY:
		return "role roster has no state timing"
	var crop_defaults = table().get("crop", {})
	if typeof(crop_defaults) != TYPE_DICTIONARY:
		return "role roster has no crop defaults"
	var frame_size := int(table().get("frame_size", 256))
	var frame_count := int(table().get("frames", 6))
	var pivot = table().get("pivot", [128, 256])
	for row in roles():
		if typeof(row) != TYPE_DICTIONARY:
			return "role row is not an object"
		var id := str(row.get("id", ""))
		var slug := str(row.get("slug", ""))
		if id == "" or id != slug:
			return "role id must match its slug"
		if cat.crops.has(id):
			cat.crops[id]["name"] = str(row.get("name", id))
			cat.crops[id]["portrait"] = bust_path(id)
		else:
			cat.crops[id] = {
				"id": id,
				"name": str(row.get("name", id)),
				"grow_seconds": float(crop_defaults.get("grow_seconds", 240)),
				"fertilizer": float(crop_defaults.get("fertilizer", 0)),
				"coins": float(crop_defaults.get("coins", 0)),
				"rarity": str(crop_defaults.get("rarity", "uncommon")),
				"portrait": bust_path(id),
			}
			cat.crop_order.append(id)
		if _has_zombie(cat, id):
			continue
		var states := {}
		for state_name in AnimLibrary.STATES:
			var spec = timing.get(state_name, {})
			if typeof(spec) != TYPE_DICTIONARY:
				return id + " is missing timing for " + state_name
			states[state_name] = {
				"strip": strip_path(id, state_name),
				"frames": frame_count,
				"fps": int(spec.get("fps", 6)),
				"loop": bool(spec.get("loop", false)),
			}
		cat.zombie_types.append({
			"id": id,
			"name": str(row.get("name", id)),
			"family": str(crop_defaults.get("family", "russet")),
			"playable": true,
			"parents": [],
			"animations": {
				"frame_size": frame_size,
				"pivot": pivot,
				"states": states,
			},
			"combat": {
				"hp": 48,
				"atk": 7,
				"interval": 1.4,
				"speed": 70,
			},
		})
	if cat.crops.has("plain_potato"):
		cat.crops["plain_potato"]["portrait"] = POTATO_BUST
	if cat.crops.has("shambler_russet"):
		cat.crops["shambler_russet"]["portrait"] = SHAMBLER_BUST
	return ""


static func claim(catalog: Catalog, state: FarmState) -> void:
	if catalog == null or state == null:
		return
	var rows = table().get("finds", [])
	if typeof(rows) != TYPE_ARRAY:
		return
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var id := str(row.get("id", ""))
		if id == "" or not catalog.crops.has(id) or bool(state.unlocked.get(id, false)):
			continue
		if not _reached(state, row):
			continue
		state.unlocked[id] = true
		state.latest_unlock = id
		state.pending_finds.append(id)


static func _reached(state: FarmState, row: Dictionary) -> bool:
	var kind := str(row.get("kind", ""))
	if kind == "grown":
		return state.grown >= int(row.get("count", 1))
	if kind == "upgrade":
		var levels: Dictionary = state.upgrade_levels
		return int(levels.get(str(row.get("upgrade", "")), 0)) >= int(row.get("level", 1))
	if kind == "rebirths":
		return state.rebirths >= int(row.get("count", 1))
	if kind == "unlock":
		return bool(state.unlocked.get(str(row.get("crop", "")), false))
	if kind == "farm_value":
		return LogMoney.parse(state.farm_value).ge(LogMoney.parse(row.get("goal", 0)))
	return false


static func _has_zombie(cat: Catalog, id: String) -> bool:
	for row in cat.zombie_types:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) == id:
			return true
	return false
