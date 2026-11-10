extends Control
class_name TitleScreen

signal play_pressed
signal settings_pressed
signal quit_pressed

const LOGO_TEX := preload("res://assets/ui/logo/logo_title.png")


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.name = "TitleBackground"
	bg.color = ShellTheme.SCENE_BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	var center := CenterContainer.new()
	center.name = "TitleCenter"
	center.set_anchors_preset(PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.name = "TitleColumn"
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 28)
	center.add_child(column)
	var logo := TextureRect.new()
	logo.name = "TitleLogo"
	logo.texture = LOGO_TEX
	logo.visible = false
	logo.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(900, 220)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(logo)
	var title := Label.new()
	title.name = "TitleWordmark"
	title.text = GameTitle.NAME
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ShellTheme.style_panel_header(title)
	title.custom_minimum_size = Vector2(480, 120)
	column.add_child(title)
	column.add_theme_constant_override("separation", 12)
	var play := Button.new()
	play.name = "PlayButton"
	ShellTheme.paint(play, "primary", "Play")
	play.pressed.connect(func() -> void: play_pressed.emit())
	column.add_child(play)
	var settings := Button.new()
	settings.name = "TitleSettingsButton"
	ShellTheme.paint(settings, "secondary", "Settings")
	settings.pressed.connect(func() -> void: settings_pressed.emit())
	column.add_child(settings)
	var quit := Button.new()
	quit.name = "TitleQuitButton"
	ShellTheme.paint(quit, "secondary", "Quit game")
	quit.pressed.connect(func() -> void: quit_pressed.emit())
	column.add_child(quit)
