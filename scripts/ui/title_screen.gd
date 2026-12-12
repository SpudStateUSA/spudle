extends Control
class_name TitleScreen

signal play_pressed
signal settings_pressed
signal quit_pressed

const BG_TEX := preload("res://assets/ui/title/title_bg.png")
const WORDMARK_TEX := preload("res://assets/ui/logo/spudle-wordmark-2x.png")
const WORDMARK_BASE_W := 440.0
const WORDMARK_BASE_H := 163.0
const WORDMARK_REF_H := 720.0
const INK_ALPHA_MIN := 0.12
const PLAY_BASE_W := 292.0
const PLAY_BASE_H := 63.0
const PLAY_SLOT_TOP_Y := 604.0
const PLAY_SLOT_BOTTOM_Y := 684.0
const SECONDARY_BASE_H := 36.0
const PLAY_FONT_BASE_PX := 28
const SECONDARY_GAP_BASE := 8.0
# Cover-fit title_bg saturation mask (measure_title_hero_bbox.gd): potato + mound ink at 720p.
const HERO_MOUND_RECT_1280_720 := Rect2(167.0, 159.0, 639.0, 461.0)
const HERO_MOUND_RECT_1920_1080 := Rect2(250.0, 238.0, 959.0, 690.0)
const HERO_MOUND_RECT_2520_1080 := Rect2(328.0, 238.0, 1259.0, 690.0)

var _bg: TextureRect
var _wordmark: TextureRect
var _play: Button
var _settings: Button
var _quit: Button
var _ui_scale := 1.0


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = TextureRect.new()
	_bg.name = "TitleBackground"
	_bg.texture = BG_TEX
	_bg.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_preset(PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_wordmark = TextureRect.new()
	_wordmark.name = "TitleWordmark"
	_wordmark.texture = WORDMARK_TEX
	_wordmark.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_wordmark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wordmark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wordmark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wordmark)
	_play = Button.new()
	_play.name = "PlayButton"
	_play.pressed.connect(func() -> void: play_pressed.emit())
	add_child(_play)
	_settings = Button.new()
	_settings.name = "TitleSettingsButton"
	_settings.pressed.connect(func() -> void: settings_pressed.emit())
	add_child(_settings)
	_quit = Button.new()
	_quit.name = "TitleQuitButton"
	_quit.pressed.connect(func() -> void: quit_pressed.emit())
	add_child(_quit)
	call_deferred("_layout_all")


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_all()


func layout_for_viewport(size: Vector2) -> void:
	if size.y < 1.0:
		return
	_layout_all(size)


## Buttons grow with [param scale] and stay anchored to the screen; the title art does not scale.
func set_ui_scale(scale: float) -> void:
	_ui_scale = scale
	_layout_all()


static func viewport_scale(viewport: Vector2) -> float:
	return viewport.y / WORDMARK_REF_H


func wordmark_display_width(viewport: Vector2) -> float:
	return WORDMARK_BASE_W * viewport_scale(viewport)


func wordmark_display_height(viewport: Vector2) -> float:
	return WORDMARK_BASE_H * viewport_scale(viewport)


func wordmark_layout_rect(viewport: Vector2) -> Rect2:
	var w := wordmark_display_width(viewport)
	var th := wordmark_display_height(viewport)
	var top := viewport.y * 0.05
	return Rect2((viewport.x - w) * 0.5, top, w, th)


static func play_layout_rect(viewport: Vector2, ui_scale: float = 1.0) -> Rect2:
	var scale := viewport_scale(viewport)
	var w := PLAY_BASE_W * scale * ui_scale
	var h := PLAY_BASE_H * scale * ui_scale
	var bottom := viewport.y * 0.95
	var top := bottom - h
	top = maxf(top, PLAY_SLOT_TOP_Y * scale)
	if top + h > bottom + 0.5:
		top = bottom - h
	return Rect2((viewport.x - w) * 0.5, top, w, h)


static func hero_mound_rect(viewport: Vector2) -> Rect2:
	var key := Vector2i(int(viewport.x), int(viewport.y))
	match key:
		Vector2i(1280, 720):
			return HERO_MOUND_RECT_1280_720
		Vector2i(1920, 1080):
			return HERO_MOUND_RECT_1920_1080
		Vector2i(2520, 1080):
			return HERO_MOUND_RECT_2520_1080
	var scale := viewport_scale(viewport)
	return Rect2(HERO_MOUND_RECT_1280_720.position * scale, HERO_MOUND_RECT_1280_720.size * scale)


static func secondary_size_estimates(viewport: Vector2) -> Array:
	var scale := viewport_scale(viewport)
	var h := SECONDARY_BASE_H * scale
	return [Vector2(132.0 * scale, h), Vector2(168.0 * scale, h)]


static func secondary_layout_rects(viewport: Vector2, settings_size: Vector2, quit_size: Vector2, ui_scale: float = 1.0) -> Array:
	var margin_x := viewport.x * 0.05
	var bottom := viewport.y * 0.95
	var gap := SECONDARY_GAP_BASE * viewport_scale(viewport) * ui_scale
	var right := viewport.x - margin_x
	var play := play_layout_rect(viewport, ui_scale)
	var quit_rect := Rect2(right - quit_size.x, bottom - quit_size.y, quit_size.x, quit_size.y)
	var settings_rect := Rect2(
		right - quit_size.x - gap - settings_size.x,
		bottom - settings_size.y,
		settings_size.x,
		settings_size.y
	)
	if settings_rect.position.x < play.position.x + play.size.x + gap:
		quit_rect = Rect2(right - quit_size.x, bottom - quit_size.y, quit_size.x, quit_size.y)
		settings_rect = Rect2(
			right - settings_size.x,
			quit_rect.position.y - gap - settings_size.y,
			settings_size.x,
			settings_size.y
		)
	return [settings_rect, quit_rect]


static func title_control_rects(viewport: Vector2) -> Array:
	var sizes := secondary_size_estimates(viewport)
	var play := play_layout_rect(viewport)
	var secondaries := secondary_layout_rects(viewport, sizes[0], sizes[1])
	return [play, secondaries[0], secondaries[1]]


static func rects_intersect(a: Rect2, b: Rect2) -> bool:
	return a.intersects(b)


static func texture_ink_height(tex: Texture2D, alpha_min: float = INK_ALPHA_MIN) -> int:
	if tex == null:
		return 0
	var image := tex.get_image()
	if image == null or image.is_empty():
		return 0
	var top := image.get_height()
	var bottom := -1
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a >= alpha_min:
				top = mini(top, y)
				bottom = maxi(bottom, y)
				break
	if bottom < 0:
		return 0
	return bottom - top + 1


func painted_wordmark_ink_height(viewport: Vector2) -> int:
	var src_h := texture_ink_height(WORDMARK_TEX)
	if src_h <= 0 or WORDMARK_TEX == null or WORDMARK_TEX.get_width() <= 0:
		return 0
	var scale := wordmark_display_width(viewport) / float(WORDMARK_TEX.get_width())
	return int(round(float(src_h) * scale))


func _style_play(scale: float) -> void:
	ShellTheme.paint(_play, "primary", "Play")
	var px := int(round(float(PLAY_FONT_BASE_PX) * scale))
	_play.add_theme_font_size_override("font_size", px)


func _style_secondary(button: Button, label: String, scale: float) -> void:
	ShellTheme.paint(button, "secondary", label)
	var px := int(round(18.0 * scale))
	button.add_theme_font_size_override("font_size", px)


func _place_button(button: Button, rect: Rect2) -> void:
	button.custom_minimum_size = rect.size
	button.size = rect.size
	button.position = rect.position


func _layout_all(size: Vector2 = Vector2.ZERO) -> void:
	if _bg == null or _wordmark == null or _play == null:
		return
	var vp := size if size.y >= 1.0 else get_viewport_rect().size
	if vp.y < 1.0:
		return
	var button_scale := viewport_scale(vp) * _ui_scale
	var word_rect := wordmark_layout_rect(vp)
	_wordmark.position = word_rect.position
	_wordmark.size = word_rect.size
	_wordmark.custom_minimum_size = word_rect.size
	_style_play(button_scale)
	_style_secondary(_settings, "Settings", button_scale)
	_style_secondary(_quit, "Quit game", button_scale)
	_place_button(_play, play_layout_rect(vp, _ui_scale))
	var secondary := secondary_layout_rects(
		vp,
		_settings.get_combined_minimum_size(),
		_quit.get_combined_minimum_size(),
		_ui_scale
	)
	_place_button(_settings, secondary[0])
	_place_button(_quit, secondary[1])
	_bg.set_anchors_preset(PRESET_FULL_RECT)
	_bg.offset_left = 0.0
	_bg.offset_top = 0.0
	_bg.offset_right = 0.0
	_bg.offset_bottom = 0.0
