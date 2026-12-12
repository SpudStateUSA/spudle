extends Control
class_name SettingsMenu

signal closed
signal changed
signal quit_requested
signal replay_requested

const TABS: PackedStringArray = ["audio", "video", "controls", "gameplay", "accessibility"]
const CARD_MIN_W := 720.0
const CARD_MAX_W := 920.0
const TAB_COL_W := 196.0
const CARD_PAD := 28
const BODY_GAP := 24
const TAB_GAP := 8
const ROW_LABEL_W := 168.0

var settings: GameSettings
var native := Vector2i.ZERO
var tab := "audio"
var listening := ""
var content: VBoxContainer
var note: Label
var tab_buttons: Dictionary = {}
var _card: Panel
var _margin: MarginContainer
var _column: VBoxContainer
var _body: HBoxContainer
var _tabs: VBoxContainer
var _scroll: ScrollContainer


func setup(next_settings: GameSettings, native_size: Vector2i) -> void:
	settings = next_settings
	native = native_size
	_build()
	show_tab("audio")


func set_pause_context(context: String) -> void:
	var pause := find_child("PauseTitle", true, false) as Label
	if pause != null:
		pause.text = "Settings" if context == "title" else "PAUSED"


func show_tab(name: String) -> void:
	if not TABS.has(name):
		return
	cancel_rebind_listen()
	tab = name
	_paint_tabs()
	_fill()
	_sync_layout()


func rebind_action() -> String:
	return listening


func cancel_rebind_listen() -> void:
	if listening == "":
		if note != null:
			note.visible = false
		return
	listening = ""
	if note != null:
		note.visible = false
		note.text = ""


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
		cancel_rebind_listen()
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
	note.visible = false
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
	_card = Panel.new()
	_card.name = "SettingsCard"
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 0.5
	_card.anchor_bottom = 0.5
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_card)
	_margin = MarginContainer.new()
	_margin.name = "SettingsMargin"
	_margin.set_anchors_preset(PRESET_FULL_RECT)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		_margin.add_theme_constant_override(side, CARD_PAD)
	_card.add_child(_margin)
	_column = VBoxContainer.new()
	_column.name = "SettingsColumn"
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_column.add_theme_constant_override("separation", 16)
	_margin.add_child(_column)
	var column := _column
	var logo := Label.new()
	logo.name = "PauseTitle"
	logo.text = "PAUSED"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.clip_text = false
	logo.custom_minimum_size = Vector2(320, 64)
	ShellTheme.style_sized(logo, 48, ShellTheme.INK, true)
	column.add_child(logo)
	var title := Label.new()
	title.name = "SettingsTitle"
	title.text = "Settings"
	title.visible = false
	column.add_child(title)
	_body = HBoxContainer.new()
	_body.name = "SettingsBody"
	_body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", BODY_GAP)
	column.add_child(_body)
	var body := _body
	_tabs = VBoxContainer.new()
	_tabs.name = "SettingsTabs"
	_tabs.custom_minimum_size = Vector2(TAB_COL_W, 0)
	_tabs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tabs.add_theme_constant_override("separation", TAB_GAP)
	body.add_child(_tabs)
	for tab_name in TABS:
		var button := Button.new()
		button.name = "Tab_" + tab_name
		button.text = tab_name.capitalize()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_paint_tab_button(button)
		button.pressed.connect(show_tab.bind(tab_name))
		_tabs.add_child(button)
		tab_buttons[tab_name] = button
	_scroll = ScrollContainer.new()
	_scroll.name = "SettingsScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	var scroll := _scroll
	content = VBoxContainer.new()
	content.name = "SettingsContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 4)
	scroll.add_child(content)
	note = Label.new()
	note.name = "SettingsNote"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color("b3a18c"))
	note.visible = false
	column.add_child(note)
	var footer := HBoxContainer.new()
	footer.name = "SettingsFooter"
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	column.add_child(footer)
	var help := Button.new()
	help.name = "HowToPlay"
	help.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ShellTheme.paint(help, "secondary", "How to play")
	help.pressed.connect(_open_help)
	footer.add_child(help)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(gap)
	var quit := Button.new()
	quit.name = "QuitButton"
	ShellTheme.paint(quit, "danger", "Quit game")
	quit.pressed.connect(func() -> void: quit_requested.emit())
	footer.add_child(quit)
	var replay := Button.new()
	replay.name = "ReplayTutorial"
	ShellTheme.paint(replay, "secondary", "Replay tutorial")
	replay.pressed.connect(func() -> void: replay_requested.emit())
	footer.add_child(replay)
	var close := Button.new()
	close.name = "SettingsClose"
	ShellTheme.paint(close, "primary", "Resume")
	close.pressed.connect(func() -> void:
		cancel_rebind_listen()
		closed.emit()
	)
	footer.add_child(close)
	_sync_layout()


func _fill() -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.free()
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
		mode.add_item(GameSettings.window_mode_label(window_mode))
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
		changed.emit()
	)
	_labeled("Resolution", resolution)
	_check("VSync", settings.vsync, func(v: bool) -> void: settings.vsync = v)
	var fps := OptionButton.new()
	fps.name = "FpsCap"
	var fps_labels: PackedStringArray = ["30", "60", "120", "144"]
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
	_ui_scale_slider()
	_check("Screen shake", settings.screen_shake, func(v: bool) -> void: settings.screen_shake = v)
	_check("Reduced flashing", settings.reduced_flashing, func(v: bool) -> void: settings.reduced_flashing = v)
	_reset("Reset video", func() -> void: GameSettings.reset_video(settings), 280.0)


func _fill_controls() -> void:
	for action in GameSettings.DEFAULT_BINDS.keys():
		var row := HBoxContainer.new()
		row.name = "BindRow_" + str(action)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 24)
		var label := Label.new()
		label.name = "BindLabel_" + str(action)
		label.text = _bind_label(str(action))
		label.custom_minimum_size = Vector2(360, 0)
		label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		label.clip_text = false
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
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
		key_button.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(key_button)
		_fit_key_chip(key_button)
		content.add_child(row)
	_reset("Reset controls", func() -> void: GameSettings.reset_controls(settings))


func _fill_gameplay() -> void:
	var fmt := OptionButton.new()
	fmt.name = "NumberFormat"
	for format_name in GameSettings.FORMATS:
		fmt.add_item(GameSettings.number_format_label(format_name))
	fmt.select(GameSettings.FORMATS.find(settings.number_format))
	fmt.item_selected.connect(func(idx: int) -> void:
		settings.number_format = GameSettings.FORMATS[idx]
		changed.emit()
	)
	_labeled("Number format", fmt)
	_slider("Autosave", (settings.autosave_seconds - 5.0) / 115.0, func(v: float) -> void:
		settings.autosave_seconds = 5.0 + v * 115.0
	)
	_check("Show the away summary", settings.show_offline_popup, func(v: bool) -> void: settings.show_offline_popup = v)
	_check("Tooltips", settings.tooltips, func(v: bool) -> void: settings.tooltips = v)
	_reset("Reset gameplay", func() -> void: GameSettings.reset_gameplay(settings))


func _fill_accessibility() -> void:
	var text := OptionButton.new()
	text.name = "TextSize"
	for size_name in GameSettings.TEXT_SIZES:
		text.add_item(size_name.capitalize())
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
		"open_workers":
			return "Open the crew"
		"open_mutation_lab":
			return "Open the lab"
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
	var font := ShellTheme.body_font(700)
	button.add_theme_font_override("font", font)
	var px := 18
	button.add_theme_font_size_override("font_size", px)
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
	note.visible = true
	call_deferred("_fill")


func _ui_scale_slider() -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = "UI scale"
	label.custom_minimum_size = Vector2(ROW_LABEL_W, 0)
	label.add_theme_color_override("font_color", Color("f0e2c8"))
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	var t := (settings.ui_scale - 0.75) / 0.75
	slider.value = clampf(t, 0.0, 1.0)
	slider.custom_minimum_size.y = 32.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var readout := Label.new()
	readout.text = "%d%%" % int(round(settings.ui_scale * 100.0))
	readout.custom_minimum_size = Vector2(52, 0)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.add_theme_color_override("font_color", Color("b3a18c"))
	row.add_child(slider)
	row.add_child(readout)
	slider.value_changed.connect(func(v: float) -> void:
		settings.ui_scale = GameSettings.snap_ui_scale(0.75 + v * 0.75)
		readout.text = "%d%%" % int(round(settings.ui_scale * 100.0))
		changed.emit()
	)
	content.add_child(row)


func _slider(label_text: String, value: float, on_change: Callable) -> void:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = clampf(value, 0.0, 1.0)
	slider.custom_minimum_size.y = 32.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		on_change.call(v)
		changed.emit()
	)
	_labeled(label_text, slider)


func _check(label_text: String, value: bool, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color("f0e2c8"))
	row.add_child(label)
	var check := CheckButton.new()
	check.text = ""
	check.focus_mode = Control.FOCUS_ALL
	check.custom_minimum_size = Vector2(52, 40)
	check.size_flags_horizontal = Control.SIZE_SHRINK_END
	check.button_pressed = value
	ShellTheme.apply_toggle(check)
	check.toggled.connect(func(v: bool) -> void:
		on_change.call(v)
		changed.emit()
	)
	row.add_child(check)
	content.add_child(row)


func _labeled(label_text: String, control: Control, label_width: float = ROW_LABEL_W) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(label_width, 0)
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.clip_text = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.add_theme_color_override("font_color", Color("f0e2c8"))
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.size_flags_stretch_ratio = 1.0
	if control is Button and not (control is OptionButton):
		ShellTheme.paint(control as Button, "small")
	row.add_child(control)
	content.add_child(row)


func _paint_tabs() -> void:
	for key in tab_buttons.keys():
		var button := tab_buttons[key] as Button
		_paint_tab_button(button, str(key) == tab)


func _paint_tab_button(button: Button, active: bool = false) -> void:
	ShellTheme.paint(button, "tab_on" if active else "tab", button.text)
	if not active:
		for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
			var box := button.get_theme_stylebox(state_name) as StyleBoxFlat
			if box == null:
				continue
			box.border_color = Color("9a7550")
			box.set_border_width_all(1)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 40.0)


func _sync_layout() -> void:
	if _card == null or _column == null or _body == null or _scroll == null:
		return
	var view := get_viewport_rect().size
	var max_w := minf(CARD_MAX_W, view.x - 48.0)
	var card_w := clampf(max_w, CARD_MIN_W, max_w)
	var max_card_h := maxf(320.0, view.y - 48.0)
	var max_body_h := clampf(max_card_h - 240.0, 160.0, 560.0)
	_column.custom_minimum_size.x = card_w - CARD_PAD * 2.0
	_layout_sort(_column)
	var content_h := content.get_combined_minimum_size().y
	var tab_h := _tabs.get_combined_minimum_size().y
	var body_h := clampf(maxf(content_h, tab_h), 168.0, max_body_h)
	_body.custom_minimum_size = Vector2(0, body_h)
	_scroll.custom_minimum_size = Vector2(0, body_h)
	_layout_sort(_column)
	var col_h := _column.get_combined_minimum_size().y
	var total_h := minf(col_h + CARD_PAD * 2.0, max_card_h)
	_card.custom_minimum_size = Vector2(card_w, total_h)
	_card.size = _card.custom_minimum_size
	_card.offset_left = -card_w * 0.5
	_card.offset_right = card_w * 0.5
	_card.offset_top = -total_h * 0.5
	_card.offset_bottom = total_h * 0.5


func _layout_sort(node: Control) -> void:
	if node == null:
		return
	if node is Container:
		(node as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	for child in node.get_children():
		if child is Control:
			_layout_sort(child as Control)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		call_deferred("_sync_layout")


func inner_bounds() -> Rect2:
	if _margin == null:
		return Rect2()
	return _margin.get_global_rect()


func _reset(label_text: String, on_reset: Callable, width: float = -1.0) -> void:
	var button := Button.new()
	button.text = label_text
	ShellTheme.paint(button, "small", label_text)
	button.pressed.connect(func() -> void:
		on_reset.call()
		changed.emit()
		call_deferred("_fill")
	)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(button)
	content.add_child(row)


const HELP_LINES: Array[Dictionary] = [
	{"icon": "res://assets/ui/icons/glyph_sprout.png", "text": FarmHint.PLAY_LINE},
	{"icon": "res://assets/ui/icons/glyph_fertilizer.png", "text": "Fertilizer pays out when you harvest ripe spuds."},
	{"icon": "res://assets/ui/icons/glyph_coin.png", "text": "Coins and fertilizer buy upgrades and new plots."},
	{"icon": "res://assets/ui/icons/glyph_shield.png", "text": "Eyes bank across rebirths and unlock permanent bonuses."},
	{"icon": "res://assets/ui/icons/glyph_crew.png", "text": "Collection lists every spud type you have unlocked."},
	{"icon": "res://assets/ui/icons/glyph_flask.png", "text": "Research new spuds in the lab. Rebirth keeps a few bonuses."},
]


func open_help() -> void:
	_open_help()


func _set_pause_title_visible(show_title: bool) -> void:
	var pause := find_child("PauseTitle", true, false) as CanvasItem
	if pause != null:
		pause.visible = show_title


func _open_help() -> void:
	_set_pause_title_visible(false)
	if _card != null:
		_card.visible = false
	var existing := get_node_or_null("HowToCard")
	if existing != null:
		existing.visible = true
		existing.z_index = 20
		_schedule_fit_how_to(
			existing.find_child("HowToPanel", true, false) as Control,
			existing.find_child("HowToColumn", true, false) as Control
		)
		return
	var card := Control.new()
	card.name = "HowToCard"
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.z_index = 20
	add_child(card)
	var dim := ColorRect.new()
	dim.color = ShellTheme.SCRIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "HowToPanel"
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if _card != null:
		var frame := _card.get_theme_stylebox("panel")
		if frame != null:
			panel.add_theme_stylebox_override("panel", frame.duplicate())
	card.add_child(panel)
	var column := VBoxContainer.new()
	column.name = "HowToColumn"
	column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var title := Label.new()
	title.name = "HowToTitle"
	title.text = "How to play"
	title.clip_text = false
	ShellTheme.style_sized(title, ShellTheme.BODY_LG, Color("f8efda"), true)
	column.add_child(title)
	for line in HELP_LINES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = load(str(line.get("icon", ""))) as Texture2D
		row.add_child(icon)
		var label := Label.new()
		label.text = str(line.get("text", ""))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ShellTheme.style_body(label, ShellTheme.BODY_SM, false, Color("f8efda"))
		row.add_child(label)
		column.add_child(row)
	var back := Button.new()
	back.name = "HowToClose"
	ShellTheme.paint(back, "secondary", "Back")
	back.pressed.connect(func() -> void:
		card.visible = false
		if _card != null:
			_card.visible = true
		_set_pause_title_visible(true)
	)
	column.add_child(back)
	_schedule_fit_how_to(panel, column)


func _schedule_fit_how_to(panel: Control, column: Control) -> void:
	if panel == null or column == null:
		return
	_fit_how_to_when_ready(panel, column)


func _fit_how_to_when_ready(panel: Control, column: Control) -> void:
	if not is_inside_tree():
		call_deferred("_fit_how_to_when_ready", panel, column)
		return
	_prep_how_to_wrap(column)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(panel) or not is_instance_valid(column):
		return
	_fit_how_to(panel, column)


func _prep_how_to_wrap(column: Control) -> void:
	if column == null or not is_instance_valid(column):
		return
	var view := get_viewport_rect().size
	var inner_w := minf(520.0, maxf(280.0, view.x - 160.0))
	column.custom_minimum_size.x = inner_w
	for row in column.get_children():
		if not row is HBoxContainer:
			continue
		for child in row.get_children():
			if child is Label:
				(child as Label).custom_minimum_size.x = 0
	for row in column.get_children():
		if not row is HBoxContainer:
			continue
		for child in row.get_children():
			if child is Label:
				(child as Label).custom_minimum_size.x = maxf(160.0, inner_w - 40.0)


func _fit_how_to(panel: Control, column: Control) -> void:
	if panel == null or column == null or not is_instance_valid(panel) or not is_instance_valid(column):
		return
	_prep_how_to_wrap(column)
	var view := get_viewport_rect().size
	var inner := column.get_combined_minimum_size()
	var pad := Vector2(80, 80)
	var style := panel.get_theme_stylebox("panel")
	if style != null:
		pad = Vector2(
			style.content_margin_left + style.content_margin_right,
			style.content_margin_top + style.content_margin_bottom
		)
	var box := inner + pad
	box.x = minf(box.x, maxf(320.0, view.x - 48.0))
	box.y = minf(box.y, maxf(240.0, view.y - 48.0))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -box.x * 0.5
	panel.offset_top = -box.y * 0.5
	panel.offset_right = box.x * 0.5
	panel.offset_bottom = box.y * 0.5
	panel.custom_minimum_size = box
