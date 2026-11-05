extends Control
class_name SettingsMenu

signal closed
signal changed
signal quit_requested
signal replay_requested

const TABS: PackedStringArray = ["audio", "video", "controls", "gameplay", "accessibility"]

var settings: GameSettings
var native := Vector2i.ZERO
var tab := "audio"
var listening := ""
var content: VBoxContainer
var note: Label
var tab_buttons: Dictionary = {}


func setup(next_settings: GameSettings, native_size: Vector2i) -> void:
	settings = next_settings
	native = native_size
	_build()
	show_tab("audio")


func show_tab(name: String) -> void:
	if not TABS.has(name):
		return
	tab = name
	listening = ""
	_paint_tabs()
	_fill()


func cycle_tab() -> void:
	var index := TABS.find(tab)
	show_tab(TABS[(index + 1) % TABS.size()])


func handle_key(event: InputEventKey) -> bool:
	if listening == "":
		return false
	if event.echo or not event.pressed:
		return true
	var key := int(event.keycode)
	if key == 0:
		key = int(event.physical_keycode)
	if key == KEY_ESCAPE:
		listening = ""
		note.text = "Rebind cancelled."
		_fill()
		return true
	var trial := settings.binds.duplicate()
	trial[listening] = key
	var hits := GameSettings.conflicts(trial)
	if not hits.is_empty():
		note.text = "That key is already used by " + hits[0] + "."
		return true
	settings.binds[listening] = key
	listening = ""
	note.text = "Binding saved."
	changed.emit()
	_fill()
	return true


func _build() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0
	var dim := ColorRect.new()
	dim.name = "SettingsDim"
	dim.color = ShellTheme.SCRIM
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var card := Panel.new()
	card.name = "SettingsCard"
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.0
	card.anchor_bottom = 1.0
	card.offset_left = -440
	card.offset_top = 24
	card.offset_right = 440
	card.offset_bottom = -24
	card.grow_horizontal = GROW_DIRECTION_BOTH
	card.grow_vertical = GROW_DIRECTION_BOTH
	add_child(card)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 28)
	card.add_child(margin)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(column)
	var logo := TextureRect.new()
	logo.name = "PauseTitle"
	logo.texture = load("res://assets/ui/logo/pause_title.png")
	logo.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(320, 80)
	column.add_child(logo)
	var title := Label.new()
	title.name = "SettingsTitle"
	title.text = "Settings"
	title.visible = false
	column.add_child(title)
	var body := HBoxContainer.new()
	body.name = "SettingsBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	column.add_child(body)
	var tabs := VBoxContainer.new()
	tabs.name = "SettingsTabs"
	tabs.custom_minimum_size = Vector2(260, 0)
	tabs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(tabs)
	for tab_name in TABS:
		var button := Button.new()
		button.name = "Tab_" + tab_name
		button.text = tab_name.capitalize()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ShellTheme.pin_kit_height(button)
		button.pressed.connect(show_tab.bind(tab_name))
		tabs.add_child(button)
		tab_buttons[tab_name] = button
	var scroll := ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.custom_minimum_size = Vector2(480, 180)
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	content = VBoxContainer.new()
	content.name = "SettingsContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 4)
	scroll.add_child(content)
	note = Label.new()
	note.name = "SettingsNote"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color("b3a18c"))
	column.add_child(note)
	var actions := HBoxContainer.new()
	actions.name = "SettingsActions"
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 8)
	column.add_child(actions)
	var replay := Button.new()
	replay.name = "ReplayTutorial"
	replay.text = "Replay"
	ShellTheme.pin_kit_height(replay, 160)
	replay.pressed.connect(func() -> void: replay_requested.emit())
	actions.add_child(replay)
	var close := Button.new()
	close.name = "SettingsClose"
	close.text = "Resume"
	ShellTheme.pin_kit_height(close, 160)
	close.pressed.connect(func() -> void: closed.emit())
	actions.add_child(close)
	var quit := Button.new()
	quit.name = "QuitButton"
	quit.text = "Quit"
	quit.theme_type_variation = &"DangerButton"
	ShellTheme.pin_kit_height(quit, 160)
	quit.pressed.connect(func() -> void: quit_requested.emit())
	actions.add_child(quit)


func _fill() -> void:
	for child in content.get_children():
		child.queue_free()
	match tab:
		"audio":
			_fill_audio()
		"video":
			_fill_video()
		"controls":
			_fill_controls()
		"gameplay":
			_fill_gameplay()
		"accessibility":
			_fill_accessibility()


func _fill_audio() -> void:
	_slider("Master", settings.master, func(v: float) -> void: settings.master = v)
	_slider("Music", settings.music, func(v: float) -> void: settings.music = v)
	_slider("SFX", settings.sfx, func(v: float) -> void: settings.sfx = v)
	_slider("UI", settings.ui_volume, func(v: float) -> void: settings.ui_volume = v)
	_slider("Ambience", settings.ambience, func(v: float) -> void: settings.ambience = v)
	_check("Mute", settings.muted, func(v: bool) -> void: settings.muted = v)
	_check("Mute when the window is unfocused", settings.mute_unfocused, func(v: bool) -> void: settings.mute_unfocused = v)
	_reset("Reset audio", func() -> void: GameSettings.reset_audio(settings))


func _fill_video() -> void:
	var mode := OptionButton.new()
	mode.name = "WindowMode"
	for window_mode in GameSettings.WINDOW_MODES:
		mode.add_item(window_mode)
	mode.select(GameSettings.WINDOW_MODES.find(settings.window_mode))
	mode.item_selected.connect(func(idx: int) -> void:
		settings.window_mode = GameSettings.WINDOW_MODES[idx]
		changed.emit()
	)
	_labeled("Window", mode)
	var resolutions := DisplayScale.resolutions_for(native)
	var resolution := OptionButton.new()
	resolution.name = "Resolution"
	var selected := 0
	for i in resolutions.size():
		var size: Vector2i = resolutions[i]
		resolution.add_item(str(size.x) + " x " + str(size.y))
		if size == settings.resolution:
			selected = i
	resolution.select(selected)
	resolution.item_selected.connect(func(idx: int) -> void:
		settings.resolution = resolutions[idx]
		settings.window_mode = "windowed"
		changed.emit()
	)
	_labeled("Resolution", resolution)
	_check("VSync", settings.vsync, func(v: bool) -> void: settings.vsync = v)
	var fps := OptionButton.new()
	fps.name = "FpsCap"
	var fps_labels: PackedStringArray = ["30", "60", "120", "144", "Unlimited"]
	var selected_fps := 0
	for i in GameSettings.FPS_CAPS.size():
		fps.add_item(fps_labels[i])
		if GameSettings.FPS_CAPS[i] == settings.fps_cap:
			selected_fps = i
	fps.select(selected_fps)
	fps.item_selected.connect(func(idx: int) -> void:
		settings.fps_cap = GameSettings.FPS_CAPS[idx]
		changed.emit()
	)
	_labeled("FPS cap", fps)
	_slider("UI scale", (settings.ui_scale - 0.75) / 1.25, func(v: float) -> void:
		settings.ui_scale = 0.75 + v * 1.25
	)
	_check("Screen shake", settings.screen_shake, func(v: bool) -> void: settings.screen_shake = v)
	_check("Reduced flashing", settings.reduced_flashing, func(v: bool) -> void: settings.reduced_flashing = v)
	_reset("Reset video", func() -> void: GameSettings.reset_video(settings), 280.0)


func _fill_controls() -> void:
	for action in GameSettings.DEFAULT_BINDS.keys():
		var row := HBoxContainer.new()
		row.name = "BindRow_" + str(action)
		row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row.add_theme_constant_override("separation", 24)
		var label := Label.new()
		label.name = "BindLabel_" + str(action)
		label.text = _bind_label(str(action))
		label.custom_minimum_size = Vector2(360, 0)
		label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		label.add_theme_color_override("font_color", Color("f0e2c8"))
		row.add_child(label)
		var key_button := Button.new()
		key_button.name = "Bind_" + str(action)
		key_button.clip_text = false
		key_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_button.add_theme_font_size_override("font_size", 18)
		var key := int(settings.binds.get(action, GameSettings.DEFAULT_BINDS[action]))
		key_button.text = OS.get_keycode_string(key as Key) if listening != str(action) else "Press a key"
		key_button.pressed.connect(_listen.bind(str(action)))
		row.add_child(key_button)
		_fit_key_chip(key_button)
		content.add_child(row)
	_reset("Reset controls", func() -> void: GameSettings.reset_controls(settings))


func _fill_gameplay() -> void:
	var fmt := OptionButton.new()
	fmt.name = "NumberFormat"
	for format_name in GameSettings.FORMATS:
		fmt.add_item(format_name)
	fmt.select(GameSettings.FORMATS.find(settings.number_format))
	fmt.item_selected.connect(func(idx: int) -> void:
		settings.number_format = GameSettings.FORMATS[idx]
		changed.emit()
	)
	_labeled("Number format", fmt)
	_slider("Autosave", (settings.autosave_seconds - 5.0) / 115.0, func(v: float) -> void:
		settings.autosave_seconds = 5.0 + v * 115.0
	)
	_check("Confirm large spends", settings.confirm_large_spend, func(v: bool) -> void: settings.confirm_large_spend = v)
	_check("Show the away summary", settings.show_offline_popup, func(v: bool) -> void: settings.show_offline_popup = v)
	_check("Tooltips", settings.tooltips, func(v: bool) -> void: settings.tooltips = v)
	_reset("Reset gameplay", func() -> void: GameSettings.reset_gameplay(settings))


func _fill_accessibility() -> void:
	var text := OptionButton.new()
	text.name = "TextSize"
	for size_name in GameSettings.TEXT_SIZES:
		text.add_item(size_name)
	text.select(GameSettings.TEXT_SIZES.find(settings.text_size))
	text.item_selected.connect(func(idx: int) -> void:
		settings.text_size = GameSettings.TEXT_SIZES[idx]
		changed.emit()
	)
	_labeled("Text size", text)
	_check("Colorblind palette", settings.colorblind, func(v: bool) -> void: settings.colorblind = v)
	_check("Hold to confirm", settings.hold_to_confirm, func(v: bool) -> void: settings.hold_to_confirm = v)
	_reset("Reset accessibility", func() -> void: GameSettings.reset_accessibility(settings))


func _bind_label(action: String) -> String:
	match action:
		"start_or_skip_battle":
			return "Start or skip battle"
		"ability_1":
			return "Battle rally"
		"ability_2":
			return "Battle cheer"
		"open_workers":
			return "Open the crew"
		"open_mutation_lab":
			return "Open the mutation lab"
		_:
			var words := action.replace("_", " ")
			if words == "":
				return words
			return words.substr(0, 1).to_upper() + words.substr(1)


func _fit_key_chip(button: Button) -> void:
	button.theme_type_variation = &""
	button.clip_text = false
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(color_name, ShellTheme.INK)
	button.add_theme_constant_override("outline_size", 0)
	var font := button.get_theme_font("font")
	var px := button.get_theme_font_size("font_size")
	if px < 1:
		px = 18
	var text_w := 0.0
	if font != null:
		text_w = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var width := maxf(48.0, text_w + 24.0)
	button.custom_minimum_size = Vector2(width, 40.0)
	button.size = Vector2(width, 40.0)
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("6a5340")
		if state_name == "hover" or state_name == "focus":
			box.bg_color = Color("7a6248")
		elif state_name == "pressed":
			box.bg_color = Color("564432")
		box.set_corner_radius_all(8)
		box.content_margin_left = 12
		box.content_margin_right = 12
		box.content_margin_top = 0
		box.content_margin_bottom = 0
		button.add_theme_stylebox_override(state_name, box)


func _listen(action: String) -> void:
	listening = action
	note.text = "Press a key for " + action.replace("_", " ") + ". Esc cancels."
	call_deferred("_fill")


func _slider(label_text: String, value: float, on_change: Callable) -> void:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = clampf(value, 0.0, 1.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		on_change.call(v)
		changed.emit()
	)
	_labeled(label_text, slider)


func _check(label_text: String, value: bool, on_change: Callable) -> void:
	var check := CheckButton.new()
	check.text = label_text
	check.button_pressed = value
	check.toggled.connect(func(v: bool) -> void:
		on_change.call(v)
		changed.emit()
	)
	content.add_child(check)


func _labeled(label_text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(280, 0)
	label.add_theme_color_override("font_color", Color("f0e2c8"))
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if control is Button:
		ShellTheme.pin_kit_height(control)
	row.add_child(control)
	content.add_child(row)


func _paint_tabs() -> void:
	for key in tab_buttons.keys():
		var button := tab_buttons[key] as Button
		var active := str(key) == tab
		button.modulate = Color.WHITE
		var box := StyleBoxFlat.new()
		box.bg_color = Color("8a5a2b") if active else Color("5a3617")
		box.set_corner_radius_all(8)
		box.content_margin_left = 16
		box.content_margin_right = 16
		box.content_margin_top = 10
		box.content_margin_bottom = 10
		if active:
			box.border_color = Color("7fc24a")
			box.border_width_bottom = 4
		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state_name, box)
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
			button.add_theme_color_override(color_name, Color("f8efda"))
		button.add_theme_color_override("font_outline_color", Color("150801"))
		button.add_theme_constant_override("outline_size", 6)


func _reset(label_text: String, on_reset: Callable, width: float = -1.0) -> void:
	var button := Button.new()
	button.text = label_text
	button.theme_type_variation = &"SecondaryButton"
	button.pressed.connect(func() -> void:
		on_reset.call()
		changed.emit()
		call_deferred("_fill")
	)
	if width > 0.0:
		button.custom_minimum_size = Vector2(width, float(ShellTheme.KIT_HEIGHT))
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.alignment = BoxContainer.ALIGNMENT_END
		row.add_child(button)
		content.add_child(row)
		return
	content.add_child(button)
