extends Button
class_name PlotView

signal pressed_plot

@onready var soil: TextureRect = $SoilPatch
@onready var potato: AnimatedSprite2D = $PotatoSprite
@onready var growth: ColorRect = $GrowthBar
@onready var crop_name: Label = $CropName
@onready var rarity: ColorRect = $RarityStripe

var _grow_width := 180.0
var _mode := ""
var _harvesting := false
var _phase := 0.0
var _time := 0.0
var _motion := true
var _base := Vector2.ZERO
var _particles: CPUParticles2D
var _pointer_over := false
var _press_down := false
var _focus_hint := false


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER:
		_focus_hint = not _pointer_over and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		_sync_crop_name_visible()
	elif what == NOTIFICATION_FOCUS_EXIT:
		_focus_hint = false
		_sync_crop_name_visible()


func _ready() -> void:
	flat = true
	focus_mode = FOCUS_ALL
	pressed.connect(func() -> void: pressed_plot.emit())
	texture_filter = TEXTURE_FILTER_LINEAR
	soil.visible = false
	potato.texture_filter = TEXTURE_FILTER_LINEAR
	potato.sprite_frames = PlotSheets.build()
	potato.animation_finished.connect(_on_anim_finished)
	_base = potato.position
	# Flat button so the Theme button chrome does not draw on each plot.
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
	mouse_entered.connect(func() -> void:
		_pointer_over = true
		_sync_crop_name_visible()
	)
	mouse_exited.connect(func() -> void:
		_pointer_over = false
		_sync_crop_name_visible()
	)
	focus_entered.connect(_sync_crop_name_visible)
	focus_exited.connect(_sync_crop_name_visible)
	button_down.connect(func() -> void:
		_press_down = true
		_sync_crop_name_visible()
	)
	button_up.connect(func() -> void:
		_press_down = false
		_sync_crop_name_visible()
	)


func _sync_crop_name_visible() -> void:
	if crop_name == null:
		return
	crop_name.visible = _pointer_over or is_hovered() or _focus_hint or _press_down


func set_phase(phase: float) -> void:
	_phase = phase


func apply_font(font_px: int, sample: String, layout_scale: float = 1.0) -> void:
	var ls := maxf(0.16, layout_scale)
	var base_box := ShellLayout.name_box(font_px, sample)
	var plot := ShellLayout.plot_size(base_box) * ls
	var box := Vector2(base_box.x * ls, base_box.y * ls)
	var pscale := ShellLayout.potato_scale() * ls
	var center := ShellLayout.plot_anchor(base_box) * ls
	var diamond := ShellLayout.diamond_size() * ls
	var diamond_top := (base_box.y + ShellLayout.GAP) * ls
	var diamond_bottom := diamond_top + diamond.y
	custom_minimum_size = plot
	size = plot
	crop_name.offset_left = 0.0
	crop_name.offset_top = 0.0
	crop_name.offset_right = plot.x
	crop_name.offset_bottom = box.y
	crop_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	crop_name.clip_text = true
	crop_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	crop_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crop_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var label_px := maxi(12, int(round(float(font_px) * ls)))
	var font := crop_name.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	while label_px > 12:
		var need := font.get_string_size(sample, HORIZONTAL_ALIGNMENT_CENTER, -1, label_px).x
		if need <= plot.x - 2.0:
			break
		label_px -= 1
	crop_name.add_theme_font_size_override("font_size", label_px)
	var fitted := font.get_string_size(sample, HORIZONTAL_ALIGNMENT_CENTER, -1, label_px).x
	if fitted <= plot.x - 2.0:
		crop_name.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	else:
		crop_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	potato.centered = true
	potato.scale = Vector2(pscale, pscale)
	potato.offset = ShellLayout.diamond_offset() * ls
	potato.position = center
	_base = potato.position
	soil.offset_left = center.x - diamond.x * 0.5
	soil.offset_top = diamond_top
	soil.offset_right = center.x + diamond.x * 0.5
	soil.offset_bottom = diamond_bottom
	rarity.offset_left = center.x - 24.0 * ls
	rarity.offset_right = center.x + 24.0 * ls
	rarity.offset_top = diamond_top + 8.0 * ls
	rarity.offset_bottom = rarity.offset_top + 6.0 * ls
	var track := get_node_or_null("GrowthTrack") as ColorRect
	if track == null:
		track = ColorRect.new()
		track.name = "GrowthTrack"
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.color = Color("3a3228")
		add_child(track)
		move_child(track, growth.get_index())
	var bar_left := center.x - 48.0 * ls
	var bar_w := 96.0 * ls
	track.offset_left = bar_left
	track.offset_right = bar_left + bar_w
	track.offset_top = diamond_bottom + ShellLayout.GAP * ls
	track.offset_bottom = track.offset_top + ShellLayout.BAR * ls
	growth.offset_left = bar_left
	growth.offset_top = track.offset_top
	growth.offset_bottom = track.offset_bottom
	_grow_width = bar_w
	if _particles != null:
		_particles.position = Vector2(center.x, diamond_bottom - 16.0 * ls)


func _has_point(point: Vector2) -> bool:
	if soil == null:
		return false
	var rect := soil.get_rect()
	return ShellLayout.diamond_contains(point, rect.get_center(), rect.size * 0.5)


func show_plot(
	crop_name_text: String,
	elapsed: float,
	grow: float,
	ready: bool,
	rarity_color: Color,
	motion: bool,
) -> void:
	crop_name.text = crop_name_text
	rarity.color = rarity_color
	if potato.sprite_frames != PlotSheets.build():
		potato.sprite_frames = PlotSheets.build()
		_mode = ""
	var ratio := 0.0
	if grow > 0.0:
		ratio = clampf(elapsed / grow, 0.0, 1.0)
	growth.offset_right = growth.offset_left + _grow_width * ratio
	if ready:
		growth.color = Color("c6d36a")
		crop_name.modulate = Color("f8efda")
	else:
		growth.color = Color("6d7a3e")
		crop_name.modulate = Color("b3a18c")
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
	_sync_crop_name_visible()


func play_harvest(motion: bool) -> void:
	_harvesting = true
	_set_mode("harvest")
	if not motion:
		_harvesting = false
		return
	# The plot harvest strip already pops. Scaling the whole tile would squash the diamond.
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
