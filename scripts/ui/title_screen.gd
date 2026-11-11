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

var _bg: TextureRect
var _wordmark: TextureRect
var _controls: VBoxContainer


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
	_controls = VBoxContainer.new()
	_controls.name = "TitleControls"
	_controls.alignment = BoxContainer.ALIGNMENT_CENTER
	_controls.add_theme_constant_override("separation", 12)
	add_child(_controls)
	var play := Button.new()
	play.name = "PlayButton"
	ShellTheme.paint(play, "primary", "Play")
	play.pressed.connect(func() -> void: play_pressed.emit())
	_controls.add_child(play)
	var settings := Button.new()
	settings.name = "TitleSettingsButton"
	ShellTheme.paint(settings, "secondary", "Settings")
	settings.pressed.connect(func() -> void: settings_pressed.emit())
	_controls.add_child(settings)
	var quit := Button.new()
	quit.name = "TitleQuitButton"
	ShellTheme.paint(quit, "secondary", "Quit game")
	quit.pressed.connect(func() -> void: quit_pressed.emit())
	_controls.add_child(quit)
	call_deferred("_layout_all")


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_all()


func layout_for_viewport(size: Vector2) -> void:
	if size.y < 1.0:
		return
	_layout_all(size)


func wordmark_display_width(viewport: Vector2) -> float:
	return WORDMARK_BASE_W * (viewport.y / WORDMARK_REF_H)


func wordmark_display_height(viewport: Vector2) -> float:
	return WORDMARK_BASE_H * (viewport.y / WORDMARK_REF_H)


func wordmark_layout_rect(viewport: Vector2) -> Rect2:
	var w := wordmark_display_width(viewport)
	var th := wordmark_display_height(viewport)
	var top := viewport.y * 0.05
	return Rect2((viewport.x - w) * 0.5, top, w, th)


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


func _layout_all(size: Vector2 = Vector2.ZERO) -> void:
	if _bg == null or _wordmark == null or _controls == null:
		return
	var vp := size if size.y >= 1.0 else get_viewport_rect().size
	if vp.y < 1.0:
		return
	var margin_bottom := vp.y * 0.05
	var word_w := wordmark_display_width(vp)
	var word_rect := wordmark_layout_rect(vp)
	_wordmark.position = word_rect.position
	_wordmark.size = word_rect.size
	_wordmark.custom_minimum_size = Vector2(word_w, word_rect.size.y)
	var controls_h := _controls.get_combined_minimum_size().y
	_controls.size = Vector2(word_w, controls_h)
	_controls.position = Vector2((vp.x - word_w) * 0.5, vp.y - margin_bottom - controls_h)
	_controls.custom_minimum_size = Vector2(word_w, 0.0)
	_bg.set_anchors_preset(PRESET_FULL_RECT)
	_bg.offset_left = 0.0
	_bg.offset_top = 0.0
	_bg.offset_right = 0.0
	_bg.offset_bottom = 0.0
