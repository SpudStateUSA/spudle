extends RefCounted
class_name AnimLibrary

const STATES: PackedStringArray = [
	"idle", "grow", "ready", "harvest", "walk", "attack", "hit", "death",
]


static func validate(type_row: Dictionary) -> String:
	var rig_path := str(type_row.get("rig", ""))
	if rig_path != "":
		return validate_rig(rig_path)
	var anim = type_row.get("animations", null)
	if typeof(anim) != TYPE_DICTIONARY:
		return str(type_row.get("id", "type")) + " has no animations"
	var states = anim.get("states", null)
	if typeof(states) != TYPE_DICTIONARY:
		return str(type_row.get("id", "type")) + " has no animation states"
	for state_name in STATES:
		if not states.has(state_name):
			return str(type_row.get("id", "type")) + " missing " + state_name
		var spec = states[state_name]
		if typeof(spec) != TYPE_DICTIONARY:
			return state_name + " is not an object"
		var frames := int(spec.get("frames", 0))
		if frames < 4 or frames > 8:
			return state_name + " frame count is out of range"
		var path := str(spec.get("strip", ""))
		if path == "" or not FileAccess.file_exists(path):
			return state_name + " strip is missing"
	return ""


static func validate_rig(path: String) -> String:
	if path == "" or not FileAccess.file_exists(path):
		return "rig file is missing"
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return "rig json is not an object"
	if int(parsed.get("version", 0)) != 2:
		return "rig version is not 2"
	var sets = parsed.get("sets", null)
	if typeof(sets) != TYPE_DICTIONARY:
		return "rig has no sets"
	var base := path.get_base_dir()
	for set_name in ["walk", "idle"]:
		var spec = sets.get(set_name, null)
		if typeof(spec) != TYPE_DICTIONARY:
			return set_name + " set is missing"
		var parts = spec.get("parts", null)
		if typeof(parts) != TYPE_DICTIONARY:
			return set_name + " set has no parts"
		var body = parts.get("body", null)
		if typeof(body) != TYPE_DICTIONARY:
			return set_name + " set has no body"
		if str(body.get("swap", "")) != "":
			return set_name + " body is not a fixed texture"
		var body_file := str(body.get("file", ""))
		if body_file == "" or not FileAccess.file_exists(base.path_join(body_file)):
			return set_name + " body file is missing"
		var bodies := 0
		for part_name in parts.keys():
			var part = parts[part_name]
			if typeof(part) != TYPE_DICTIONARY:
				return set_name + " " + str(part_name) + " is not an object"
			if str(part_name) == "body":
				bodies += 1
			var file := str(part.get("file", ""))
			if file == "" or file.contains("..") or not FileAccess.file_exists(base.path_join(file)):
				return set_name + " " + str(part_name) + " file is missing"
			var swap := str(part.get("swap", ""))
			if swap == "blink":
				if bool(part.get("visible", true)):
					return set_name + " blink starts visible"
			elif swap != "":
				return set_name + " has an unknown swap"
			var parent = part.get("parent", null)
			if parent != null and not parts.has(str(parent)):
				return set_name + " " + str(part_name) + " parent is missing"
		if bodies != 1:
			return set_name + " body is not one texture"
	return ""


static func build(type_row: Dictionary) -> SpriteFrames:
	var frames := SpriteFrames.new()
	var anim: Dictionary = type_row.animations
	var states: Dictionary = anim.states
	var size := int(anim.get("frame_size", 32))
	for state_name in STATES:
		var spec: Dictionary = states[state_name]
		frames.add_animation(state_name)
		frames.set_animation_loop(state_name, bool(spec.get("loop", false)))
		frames.set_animation_speed(state_name, float(spec.get("fps", 6)))
		var texture := load(str(spec.strip)) as Texture2D
		var count := int(spec.frames)
		for i in count:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(i * size, 0, size, size)
			frames.add_frame(state_name, atlas)
	return frames
