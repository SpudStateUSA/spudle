extends Node2D
class_name CutoutRig

const RIG_PATH := "res://assets/hero_rig/rig.json"

var _player: AnimationPlayer
var _mode := ""
var _ready_rig := false


func build(path: String = RIG_PATH) -> String:
	var problem := AnimLibrary.validate_rig(path)
	if problem != "":
		return problem
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var base := path.get_base_dir()
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for child in get_children():
		child.free()
	_player = AnimationPlayer.new()
	_player.name = "Anim"
	add_child(_player)
	var library := AnimationLibrary.new()
	var sets: Dictionary = parsed.sets
	for set_name in ["walk", "idle"]:
		var spec: Dictionary = sets[set_name]
		var root := Node2D.new()
		root.name = set_name
		root.visible = false
		add_child(root)
		var parts: Dictionary = spec.parts
		var body := _sprite(parts.body, parts, base)
		body.name = "body"
		root.add_child(body)
		for part_name in parts.keys():
			if str(part_name) == "body":
				continue
			var part: Dictionary = parts[part_name]
			var sprite := _sprite(part, parts, base)
			sprite.name = str(part_name)
			sprite.visible = bool(part.get("visible", true))
			sprite.z_index = int(part.get("z", 0))
			body.add_child(sprite)
		var count := 8 if set_name == "walk" else 6
		var fps := 8.0 if set_name == "walk" else 6.0
		library.add_animation(set_name, _animation(set_name, parts, count, fps))
	_player.add_animation_library("", library)
	_ready_rig = true
	_mode = ""
	return ""


func play_idle() -> void:
	_show("idle")


func play_walk() -> void:
	_show("walk")


func seek(time: float) -> void:
	if _player == null:
		return
	_player.seek(time, true)


func body_path(set_name: String) -> String:
	var sprite := get_node_or_null(set_name + "/body") as Sprite2D
	if sprite == null or sprite.texture == null:
		return ""
	return sprite.texture.resource_path


func _show(set_name: String) -> void:
	if not _ready_rig:
		return
	for child in get_children():
		if child is AnimationPlayer:
			continue
		child.visible = str(child.name) == set_name
	if _mode == set_name and _player.is_playing():
		return
	_mode = set_name
	_player.play(set_name)


func _sprite(part: Dictionary, parts: Dictionary, base: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = load(base.path_join(str(part.file)))
	sprite.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var pivot: Array = part.pivot
	sprite.offset = Vector2(-float(pivot[0]), -float(pivot[1]))
	var rest: Dictionary = part.rest
	var pos: Array = rest.pos
	var scale: Array = rest.scale
	sprite.position = _pivot_pos(part, parts, Vector2.ZERO)
	sprite.rotation_degrees = float(rest.rot)
	sprite.scale = Vector2(float(scale[0]), float(scale[1]))
	sprite.z_as_relative = true
	sprite.z_index = int(part.get("z", 0))
	return sprite


func _animation(set_name: String, parts: Dictionary, count: int, fps: float) -> Animation:
	var anim := Animation.new()
	anim.length = float(count) / fps
	anim.loop_mode = Animation.LOOP_LINEAR
	var tracks := {}
	for index in count:
		var time := float(index) / fps
		var pose := _pose(set_name, index, count)
		for part_name in parts.keys():
			var part: Dictionary = parts[part_name]
			var rest: Dictionary = part.rest
			var delta: Dictionary = pose.get(str(part_name), {})
			var node := "body" if str(part_name) == "body" else "body/" + str(part_name)
			var path := set_name + "/" + node
			var off: Vector2 = delta.get("off", Vector2.ZERO)
			var rot := float(rest.rot) + float(delta.get("rot", 0.0))
			var rest_scale: Array = rest.scale
			var pose_scale: Vector2 = delta.get("scale", Vector2.ONE)
			var scale := Vector2(float(rest_scale[0]) * pose_scale.x, float(rest_scale[1]) * pose_scale.y)
			var position := _pivot_pos(part, parts, off)
			if not delta.is_empty():
				_key(anim, tracks, path + ":position", time, position)
				_key(anim, tracks, path + ":rotation_degrees", time, rot)
				_key(anim, tracks, path + ":scale", time, scale)
			if str(part.get("swap", "")) == "blink":
				var open := set_name == "idle" and index == 3
				_key(anim, tracks, path + ":visible", time, open, true)
	return anim


func _key(anim: Animation, tracks: Dictionary, path: String, time: float, value, discrete: bool = false) -> void:
	var idx := int(tracks.get(path, -1))
	if idx < 0:
		idx = anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(idx, NodePath(path))
		if discrete:
			anim.value_track_set_update_mode(idx, Animation.UPDATE_DISCRETE)
		else:
			anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_LINEAR)
		tracks[path] = idx
	anim.track_insert_key(idx, time, value)


func _pivot_pos(part: Dictionary, parts: Dictionary, off: Vector2) -> Vector2:
	var rest: Dictionary = part.rest
	var pos: Array = rest.pos
	var placed := Vector2(float(pos[0]) + off.x, float(pos[1]) + off.y)
	var parent = part.get("parent", null)
	if parent == null:
		return placed
	var owner: Dictionary = parts[str(parent)]
	var pivot: Array = owner.pivot
	return placed - Vector2(float(pivot[0]), float(pivot[1]))


func _pose(set_name: String, index: int, count: int) -> Dictionary:
	var t := TAU * float(index) / float(count)
	if set_name == "walk":
		var swing := sin(t)
		return {
			"leg_near": {"rot": -30.0 * swing},
			"leg_far": {"rot": 30.0 * swing},
			"arm_near": {"rot": 20.0 * swing},
			"arm_far": {"rot": -20.0 * swing},
			"body": {"off": Vector2(0, -8.0 * abs(cos(t))), "rot": 3.0},
			"sprout": {"rot": 10.0 * sin(2.0 * t - 1.2)},
		}
	var q := sin(t)
	var inv := Vector2(1.0 / (1.0 + 0.02 * q), 1.0 / (1.0 - 0.025 * q))
	return {
		"body": {"scale": Vector2(1.0 + 0.02 * q, 1.0 - 0.025 * q)},
		"arm_l": {"rot": 3.0 * q},
		"arm_r": {"rot": -3.0 * q},
		"sprout": {"rot": 7.0 * sin(t - 1.0)},
		"leg_l": {"scale": inv},
		"leg_r": {"scale": inv},
	}
