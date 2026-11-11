extends Control
class_name TitleScreen

signal play_pressed
signal settings_pressed
signal quit_pressed

const LOGO_TEX := preload("res://assets/ui/logo/logo_title.png")

var _logo: TextureRect
var _wordmark: Label
var _column: VBoxContainer


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.name = "TitleBackground"
	bg.color = ShellTheme.SCENE_BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var center := CenterContainer.new()
	center.name = "TitleCenter"
	center.set_anchors_preset(PRESET_FULL_RECT)
	add_child(center)
	_column = VBoxContainer.new()
	_column.name = "TitleColumn"
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.add_theme_constant_override("separation", 28)
	center.add_child(_column)
	_logo = TextureRect.new()
	_logo.name = "TitleLogo"
	_logo.texture = LOGO_TEX
	_logo.visible = false
	_logo.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(480, 56)
	_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(_logo)
	_wordmark = Label.new()
	_wordmark.name = "TitleWordmark"
	_wordmark.text = GameTitle.NAME
	_wordmark.visible = true
	_wordmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ShellTheme.style_panel_header(_wordmark)
	_wordmark.custom_minimum_size = Vector2(480, 120)
	_column.add_child(_wordmark)
	_column.add_theme_constant_override("separation", 12)
	var play := Button.new()
	play.name = "PlayButton"
	ShellTheme.paint(play, "primary", "Play")
	play.pressed.connect(func() -> void: play_pressed.emit())
	_column.add_child(play)
	var settings := Button.new()
	settings.name = "TitleSettingsButton"
	ShellTheme.paint(settings, "secondary", "Settings")
	settings.pressed.connect(func() -> void: settings_pressed.emit())
	_column.add_child(settings)
	var quit := Button.new()
	quit.name = "TitleQuitButton"
	ShellTheme.paint(quit, "secondary", "Quit game")
	quit.pressed.connect(func() -> void: quit_pressed.emit())
	_column.add_child(quit)
	call_deferred("_layout_wordmark")


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_wordmark()


func layout_for_viewport(size: Vector2) -> void:
	if size.y < 1.0:
		return
	var cap := clampi(int(round(size.y * 56.0 / 720.0)), 48, 64)
	if _logo != null:
		var w := clampf(float(cap) * 7.5, 360.0, 720.0)
		_logo.custom_minimum_size = Vector2(w, float(cap))
	_layout_wordmark()


func _layout_wordmark() -> void:
	if _column == null:
		return
	var vp := get_viewport_rect().size
	var cap := clampi(int(round(vp.y * 56.0 / 720.0)), 48, 64)
	if _wordmark != null:
		_wordmark.custom_minimum_size = Vector2(clampf(float(cap) * 7.5, 360.0, 720.0), float(cap))
		if _wordmark.label_settings != null:
			_wordmark.label_settings.font_size = cap
		_wordmark.add_theme_font_size_override("font_size", cap)
	var gap := 28 if cap >= 56 else 22
	_column.add_theme_constant_override("separation", gap)
