extends RefCounted
class_name PlotSheets

## Farm tile strips. Crop battle strips stay on placeholders.
const FRAME := 256
const SHEETS := {
	"empty": {"strip": "res://assets/plots/plot_empty.png", "frames": 1, "fps": 1.0, "loop": false},
	"planted": {"strip": "res://assets/plots/plot_planted.png", "frames": 1, "fps": 1.0, "loop": false},
	"grow": {"strip": "res://assets/plots/plot_grow.png", "frames": 6, "fps": 8.0, "loop": false},
	"ready": {"strip": "res://assets/plots/plot_ready.png", "frames": 6, "fps": 8.0, "loop": true},
	"harvest": {"strip": "res://assets/plots/plot_harvest.png", "frames": 6, "fps": 12.0, "loop": false},
	"crater": {"strip": "res://assets/plots/plot_crater.png", "frames": 1, "fps": 1.0, "loop": false},
	"grass": {"strip": "res://assets/plots/plot_grass.png", "frames": 4, "fps": 6.0, "loop": true},
}

static var _frames: SpriteFrames


static func build() -> SpriteFrames:
	if _frames != null:
		return _frames
	var built := SpriteFrames.new()
	for state_name in SHEETS.keys():
		var spec: Dictionary = SHEETS[state_name]
		var path := str(spec.strip)
		if not ResourceLoader.exists(path):
			continue
		var texture := load(path) as Texture2D
		if texture == null:
			continue
		built.add_animation(state_name)
		built.set_animation_loop(state_name, bool(spec.loop))
		built.set_animation_speed(state_name, float(spec.fps))
		var count := int(spec.frames)
		for i in count:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(i * FRAME, 0, FRAME, FRAME)
			built.add_frame(state_name, atlas)
	_frames = built
	return _frames


static func validate() -> String:
	for state_name in SHEETS.keys():
		var spec: Dictionary = SHEETS[state_name]
		var path := str(spec.strip)
		if not ResourceLoader.exists(path):
			return "plot sheet missing: " + state_name
		var frames := int(spec.frames)
		if frames < 1:
			return "plot sheet empty: " + state_name
	return ""


static func grow_frame(ratio: float, count: int) -> int:
	if count < 1:
		return 0
	return clampi(int(clampf(ratio, 0.0, 1.0) * float(count)), 0, count - 1)
