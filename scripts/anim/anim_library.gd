extends RefCounted
class_name AnimLibrary

const STATES: PackedStringArray = [
	"idle", "grow", "ready", "harvest", "walk", "attack", "hit", "death",
]


static func validate(type_row: Dictionary) -> String:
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
