extends Button
class_name PlotView

signal pressed_plot

@onready var soil: TextureRect = $SoilPatch
@onready var potato: AnimatedSprite2D = $PotatoSprite
@onready var growth: ColorRect = $GrowthBar
@onready var crop_name: Label = $CropName
@onready var rarity: ColorRect = $RarityStripe

var _grow_width := 180.0
var _style := StyleBoxFlat.new()
var _mode := ""
var _harvesting := false
var _phase := 0.0
var _time := 0.0
var _motion := true
var _base := Vector2.ZERO
var _particles: CPUParticles2D


func _ready() -> void:
	flat = true
	focus_mode = FOCUS_NONE
	pressed.connect(func() -> void: pressed_plot.emit())
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	soil.texture = load("res://assets/placeholders/soil.png")
	soil.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	potato.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	potato.animation_finished.connect(_on_anim_finished)
	_base = potato.position
	_style.bg_color = Color(0, 0, 0, 0)
	_style.set_border_width_all(0)
	add_theme_stylebox_override("normal", _style)
	add_theme_stylebox_override("hover", _style)
	add_theme_stylebox_override("pressed", _style)
	add_theme_stylebox_override("focus", _style)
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


func set_phase(phase: float) -> void:
	_phase = phase


func show_plot(
	crop_name_text: String,
	frames: SpriteFrames,
	elapsed: float,
	grow: float,
	ready: bool,
	rarity_color: Color,
	motion: bool,
) -> void:
	crop_name.text = crop_name_text
	rarity.color = rarity_color
	if frames != null and potato.sprite_frames != frames:
		potato.sprite_frames = frames
		_mode = ""
	var ratio := 0.0
	if grow > 0.0:
		ratio = clampf(elapsed / grow, 0.0, 1.0)
	growth.offset_right = growth.offset_left + _grow_width * ratio
	if ready:
		growth.color = Color("c6d36a")
		crop_name.modulate = Color("f0e2c8")
		soil.modulate = Color(1.08, 1.12, 0.96)
	else:
		growth.color = Color("6d7a3e")
		crop_name.modulate = Color("b3a18c")
		soil.modulate = Color.WHITE
	_motion = motion
	if _harvesting:
		return
	if ready:
		_set_mode("ready")
	else:
		_set_mode("grow")
		_scrub_grow(ratio)
	if not motion:
		potato.position = _base


func play_harvest(motion: bool) -> void:
	_harvesting = true
	_set_mode("harvest")
	if not motion:
		_harvesting = false
		return
	var rest := potato.scale
	var tween := create_tween()
	tween.tween_property(potato, "scale", rest * Vector2(1.28, 0.72), 0.06)
	tween.tween_property(potato, "scale", rest * Vector2(0.86, 1.18), 0.08)
	tween.tween_property(potato, "scale", rest, 0.1)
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


func _scrub_grow(ratio: float) -> void:
	if potato.sprite_frames == null:
		return
	var count := potato.sprite_frames.get_frame_count("grow")
	if count < 1:
		return
	potato.pause()
	potato.frame = clampi(int(ratio * float(count - 1)), 0, count - 1)


func _on_anim_finished() -> void:
	if potato.animation == "harvest":
		_harvesting = false
		_mode = ""
