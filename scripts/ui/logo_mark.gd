extends Control
class_name LogoMark

const OPEN_TEX := preload("res://assets/ui/logo/potato_open.png")
const BLINK_TEX := preload("res://assets/ui/logo/potato_blink.png")
const WORDMARK_TEX := preload("res://assets/ui/logo/potato_wordmark.png")

const MARK_W := 211.5
const MARK_H := 93.0
const DISPLAY_SCALE := 0.5
const PIVOT_DESIGN := Vector2(27.75, 71.0)

const BOB_AMP := 2.0
const BOB_PERIOD := 2.4
const BLINK_WAIT_MIN := 2.8
const BLINK_WAIT_MAX := 5.5
const BLINK_HOLD := 0.11
const DOUBLE_GAP := 0.09

var _wordmark: TextureRect
var _potato: TextureRect
var _potato_rest_y := 0.0
var _motion_allowed := false
var _bob_phase := 0.0
var _blink_rng := RandomNumberGenerator.new()
var _blink_timer: Timer
var _blink_close_timer: Timer
var _squash_tween: Tween
var _bob_active := false
var _double_blink := false
var _blink_stage := 0
var _sim_clock := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(MARK_W, MARK_H)
	size = Vector2(MARK_W, MARK_H)
	_blink_rng.seed = 91357
	_build_layers()


func _ready() -> void:
	set_motion_allowed(false)


func _build_layers() -> void:
	_wordmark = TextureRect.new()
	_wordmark.name = "Wordmark"
	_wordmark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wordmark.texture = WORDMARK_TEX
	_wordmark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_wordmark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wordmark.stretch_mode = TextureRect.STRETCH_SCALE
	_wordmark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_wordmark)
	_potato = TextureRect.new()
	_potato.name = "Potato"
	_potato.texture = OPEN_TEX
	_potato.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_potato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_potato.stretch_mode = TextureRect.STRETCH_SCALE
	_potato.set_anchors_preset(Control.PRESET_FULL_RECT)
	_potato.mouse_filter = Control.MOUSE_FILTER_STOP
	_potato.gui_input.connect(_on_potato_gui_input)
	_potato.pivot_offset = PIVOT_DESIGN * DISPLAY_SCALE
	add_child(_potato)
	_potato_rest_y = _potato.position.y
	_blink_timer = Timer.new()
	_blink_timer.one_shot = true
	_blink_timer.timeout.connect(_on_blink_wait_done)
	add_child(_blink_timer)
	_blink_close_timer = Timer.new()
	_blink_close_timer.one_shot = true
	_blink_close_timer.timeout.connect(_on_blink_close_done)
	add_child(_blink_close_timer)


func _exit_tree() -> void:
	_kill_motion()


func set_motion_allowed(on: bool) -> void:
	if on == _motion_allowed:
		return
	_motion_allowed = on
	_kill_motion()
	if on:
		_start_motion()
	else:
		_reset_rest()


func bob_offset() -> float:
	if not _motion_allowed:
		return 0.0
	return sin(_bob_phase * TAU / BOB_PERIOD) * BOB_AMP


func simulate_seconds(sec: float, step: float = 1.0 / 60.0) -> void:
	var left := sec
	while left > 0.0:
		var dt := minf(step, left)
		_sim_clock += dt
		if _motion_allowed and _bob_active:
			_bob_phase += dt
			_potato.position.y = _potato_rest_y + bob_offset()
		if _blink_timer != null and not _blink_timer.is_stopped():
			_blink_timer.start(maxf(0.001, _blink_timer.time_left - dt))
			if _blink_timer.time_left <= 0.001:
				_blink_timer.timeout.emit()
		if _blink_close_timer != null and not _blink_close_timer.is_stopped():
			_blink_close_timer.start(maxf(0.001, _blink_close_timer.time_left - dt))
			if _blink_close_timer.time_left <= 0.001:
				_blink_close_timer.timeout.emit()
		left -= dt


func simulate_click() -> void:
	if not _motion_allowed:
		return
	_play_squash()


func _start_motion() -> void:
	_bob_active = true
	set_process(true)
	_schedule_blink()


func _reset_rest() -> void:
	_potato.texture = OPEN_TEX
	_potato.scale = Vector2.ONE
	_potato.position.y = _potato_rest_y
	set_process(false)


func _kill_motion() -> void:
	_bob_active = false
	if _blink_timer != null:
		_blink_timer.stop()
	if _blink_close_timer != null:
		_blink_close_timer.stop()
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = null
	_blink_stage = 0
	_double_blink = false
	_potato.texture = OPEN_TEX
	set_process(false)


func _process(delta: float) -> void:
	if not _motion_allowed or not _bob_active:
		return
	_bob_phase += delta
	_potato.position.y = _potato_rest_y + bob_offset()


func _schedule_blink() -> void:
	if not _motion_allowed:
		return
	var wait := _blink_rng.randf_range(BLINK_WAIT_MIN, BLINK_WAIT_MAX)
	_blink_timer.start(wait)
	_double_blink = _blink_rng.randf() < 0.15
	_blink_stage = 0


func _on_blink_wait_done() -> void:
	if not _motion_allowed:
		return
	_begin_blink_close()


func _begin_blink_close() -> void:
	_potato.texture = BLINK_TEX
	_blink_close_timer.start(BLINK_HOLD)


func _on_blink_close_done() -> void:
	if not _motion_allowed:
		_potato.texture = OPEN_TEX
		return
	if _double_blink and _blink_stage == 0:
		_blink_stage = 1
		_potato.texture = OPEN_TEX
		_blink_close_timer.start(DOUBLE_GAP)
		return
	if _double_blink and _blink_stage == 1:
		_blink_stage = 2
		_begin_blink_close()
		return
	_potato.texture = OPEN_TEX
	_blink_stage = 0
	_schedule_blink()


func _on_potato_gui_input(event: InputEvent) -> void:
	if not _motion_allowed:
		if event is InputEventMouseButton and event.pressed:
			accept_event()
		return
	if event is InputEventMouseButton and event.pressed:
		_play_squash()
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_play_squash()
		accept_event()


func _play_squash() -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_potato.texture = BLINK_TEX
	_potato.scale = Vector2.ONE
	var from_y := _potato.position.y
	_squash_tween = create_tween()
	_squash_tween.tween_property(_potato, "scale", Vector2(1.10, 0.88), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(_potato, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_squash_tween.finished.connect(func() -> void:
		if _motion_allowed:
			_potato.texture = OPEN_TEX
		_potato.position.y = from_y
	, CONNECT_ONE_SHOT)