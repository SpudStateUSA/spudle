extends Button
class_name PlotView

signal pressed_plot

@onready var soil: TextureRect = $SoilPatch
@onready var potato: AnimatedSprite2D = $PotatoSprite

var _mode := ""
var _harvesting := false
var _phase := 0.0
var _time := 0.0
var _motion := true
var _base := Vector2.ZERO
var _particles: CPUParticles2D


func _ready() -> void:
	flat = true
	focus_mode = FOCUS_ALL
	pressed.connect(func() -> void: pressed_plot.emit())
	texture_filter = TEXTURE_FILTER_LINEAR
	soil.visible = false
	soil.z_index = 0
	potato.z_index = 2
	potato.texture_filter = TEXTURE_FILTER_LINEAR
	potato.sprite_frames = PlotSheets.build()
	potato.animation_finished.connect(_on_anim_finished)
	_base = potato.position
	var clear := StyleBoxEmpty.new()
	add_theme_stylebox_override("normal", clear)
	add_theme_stylebox_override("hover", clear)
	add_theme_stylebox_override("pressed", clear)
	add_theme_stylebox_override("focus", clear)
	_particles = CPUParticles2D.new()
	_particles.name = "DirtParticles"
	_particles.amount = 8
	_particles.one_shot = true
	_particles.explosiveness = 1.0
	_particles.lifetime = 0.45
	_particles.gravity = Vector2(0, 50)
	_particles.direction = Vector2(0, -1)
	_particles.spread = 50.0
	_particles.initial_velocity_min = 12.0
	_particles.initial_velocity_max = 28.0
	_particles.color = Color("6b4a32")
	_particles.position = Vector2(140, 155)
	_particles.emitting = false
	add_child(_particles)
	set_process(false)


func _sync_sprite_layers() -> void:
	if soil == null:
		soil = get_node_or_null("SoilPatch") as TextureRect
	if potato == null:
		potato = get_node_or_null("PotatoSprite") as AnimatedSprite2D
	if soil != null:
		soil.z_index = 0
	if potato != null:
		potato.z_index = 2


func apply_layout(layout_scale: float = 1.0) -> void:
	_sync_sprite_layers()
	var ls := maxf(0.16, layout_scale)
	var plot := ShellLayout.mound_size() * ls
	var center := ShellLayout.mound_anchor() * ls
	var diamond := ShellLayout.diamond_size() * ls
	var diamond_top := ShellLayout.GAP * ls
	var diamond_bottom := diamond_top + diamond.y
	var pscale := ShellLayout.potato_scale() * ls
	custom_minimum_size = plot
	size = plot
	if soil != null:
		soil.z_index = 0
	if potato == null:
		return
	potato.z_index = 2
	potato.centered = true
	potato.scale = Vector2(pscale, pscale)
	potato.offset = ShellLayout.diamond_offset() * ls
	potato.position = center
	_base = potato.position
	soil.offset_left = center.x - diamond.x * 0.5
	soil.offset_top = diamond_top
	soil.offset_right = center.x + diamond.x * 0.5
	soil.offset_bottom = diamond_bottom
	if _particles != null:
		_particles.position = Vector2(center.x, diamond_bottom - 16.0 * ls)


func _has_point(point: Vector2) -> bool:
	if soil == null:
		return false
	var rect := soil.get_rect()
	return ShellLayout.diamond_contains(point, rect.get_center(), rect.size * 0.5)


func spotlight_global_rect() -> Rect2:
	if soil != null and is_inside_tree():
		return soil.get_global_rect()
	return get_global_rect()


func show_mound(elapsed: float, grow: float, ready: bool, motion: bool) -> void:
	_sync_sprite_layers()
	if potato.sprite_frames != PlotSheets.build():
		potato.sprite_frames = PlotSheets.build()
		_mode = ""
	var ratio := 0.0
	if grow > 0.0:
		ratio = clampf(elapsed / grow, 0.0, 1.0)
	_motion = motion
	if _harvesting:
		return
	if ready:
		_set_mode("ready")
	elif ratio <= 0.02:
		_set_mode("empty")
	elif ratio < 0.15:
		_set_mode("planted")
	else:
		_set_mode("grow")
		_scrub_grow(ratio)
	if not motion:
		potato.position = _base
	_sync_bob_process()


func play_harvest(motion: bool) -> void:
	_harvesting = true
	_set_mode("harvest")
	if not motion:
		_harvesting = false
		return
	_particles.restart()
	_particles.emitting = true


func flash_hit(motion: bool) -> void:
	_set_mode("hit")
	if not motion:
		potato.modulate = Color.WHITE
		return
	potato.modulate = Color(1.0, 0.65, 0.65)
	var tween := create_tween()
	tween.tween_property(potato, "modulate", Color.WHITE, 0.18)


func set_phase(phase: float) -> void:
	_phase = phase


func _sync_bob_process() -> void:
	set_process(_motion and (_mode == "ready" or _mode == "idle"))


func _process(delta: float) -> void:
	_time += delta
	if not _motion or (_mode != "ready" and _mode != "idle"):
		potato.position = _base
		return
	potato.position = _base + Vector2(0.0, sin(_time * 3.2 + _phase) * 0.7)


func _set_mode(mode: String) -> void:
	if potato.sprite_frames == null or not potato.sprite_frames.has_animation(mode):
		return
	if _mode == mode:
		return
	_mode = mode
	potato.play(mode)
	if mode == "grow":
		potato.pause()
	_sync_bob_process()


func _scrub_grow(ratio: float) -> void:
	if potato.sprite_frames == null or not potato.sprite_frames.has_animation("grow"):
		return
	var count := potato.sprite_frames.get_frame_count("grow")
	potato.pause()
	potato.frame = PlotSheets.grow_frame(ratio, count)


func _on_anim_finished() -> void:
	if potato.animation == "harvest":
		_harvesting = false
		_mode = ""
