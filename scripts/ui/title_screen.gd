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
const CONTROL_GAP_BASE := 12.0
const PLAY_FONT_BASE_PX := 28
const HERO_MOUND_RECT_720 := Rect2(380.0, 230.0, 520.0, 210.0)

var _bg: TextureRect
var _wordmark: TextureRect
var _play: Button
var _settings: Button
var _quit: Button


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


static func play_layout_rect(viewport: Vector2) -> Rect2:
	var scale := viewport_scale(viewport)
	var w := PLAY_BASE_W * scale
	var h := PLAY_BASE_H * scale
	var bottom := viewport.y * 0.95
	var top := bottom - h
	top = maxf(top, PLAY_SLOT_TOP_Y * scale)
	if top + h > bottom + 0.5:
		top = bottom - h
	return Rect2((viewport.x - w) * 0.5, top, w, h)


static func hero_mound_rect(viewport: Vector2) -> Rect2:
	var scale := viewport_scale(viewport)
	return Rect2(
		HERO_MOUND_RECT_720.position * scale,
		HERO_MOUND_RECT_720.size * scale
	)


static func secondary_button_rect(viewport: Vector2, slot_from_bottom: int) -> Rect2:
	var scale := viewport_scale(viewport)
	var play := play_layout_rect(viewport)
	var gap := CONTROL_GAP_BASE * scale
	var sec_h := SECONDARY_BASE_H * scale
	var play_w := play.size.x
	var sec_w := maxf(200.0 * scale, play_w * 0.72)
	var bottom := play.position.y - gap
	for i in slot_from_bottom:
		bottom -= sec_h + gap
	var top := bottom - sec_h
	return Rect2((viewport.x - sec_w) * 0.5, top, sec_w, sec_h)


static func title_control_rects(viewport: Vector2) -> Array:
	return [
		play_layout_rect(viewport),
		secondary_button_rect(viewport, 0),
		secondary_button_rect(viewport, 1),
	]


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
	var scale := viewport_scale(vp)
	var word_rect := wordmark_layout_rect(vp)
	_wordmark.position = word_rect.position
	_wordmark.size = word_rect.size
	_wordmark.custom_minimum_size = word_rect.size
	_style_play(scale)
	_style_secondary(_settings, "Settings", scale)
	_style_secondary(_quit, "Quit game", scale)
	_place_button(_play, play_layout_rect(vp))
	_place_button(_quit, secondary_button_rect(vp, 0))
	_place_button(_settings, secondary_button_rect(vp, 1))
	_bg.set_anchors_preset(PRESET_FULL_RECT)
	_bg.offset_left = 0.0
	_bg.offset_top = 0.0
	_bg.offset_right = 0.0
	_bg.offset_bottom = 0.0
