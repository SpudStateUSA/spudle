extends RefCounted

class_name SettingsTests

static func _test_settings_round_trip(host) -> void:
	var path := "/tmp/spudle-settings.cfg"
	DirAccess.remove_absolute(path)
	var settings := GameSettings.defaults()
	settings.master = 0.25
	settings.music = 0.4
	settings.muted = true
	settings.mute_unfocused = false
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(1920, 1080)
	settings.vsync = false
	settings.fps_cap = 144
	settings.ui_scale = 1.5
	settings.screen_shake = false
	settings.reduced_flashing = true
	settings.number_format = "engineering"
	settings.autosave_seconds = 40.0
	settings.confirm_large_spend = false
	settings.large_spend_threshold = 2500.0
	settings.shop_batch_index = 2
	settings.show_offline_popup = false
	settings.tooltips = false
	settings.text_size = "large"
	settings.colorblind = true
	settings.hold_to_confirm = true
	settings.binds["screenshot"] = KEY_F9
	host.expect(GameSettings.save_to(settings, path), "settings file writes")
	var loaded := GameSettings.load_from(path)
	host.expect_near(loaded.master, 0.25, "settings master")
	host.expect_near(loaded.music, 0.4, "settings music")
	host.expect(loaded.muted, "settings mute")
	host.expect(not loaded.mute_unfocused, "settings focus mute")
	host.expect(loaded.window_mode == "borderless", "settings window mode")
	host.expect(loaded.resolution == Vector2i(1920, 1080), "settings resolution")
	host.expect(not loaded.vsync, "settings vsync")
	host.expect(loaded.fps_cap == 144, "settings fps cap")
	host.expect_near(loaded.ui_scale, 1.5, "settings ui scale")
	host.expect(not loaded.screen_shake, "settings shake")
	host.expect(loaded.reduced_flashing, "settings reduced flashing")
	host.expect(loaded.number_format == "engineering", "settings number format")
	host.expect_near(loaded.autosave_seconds, 40.0, "settings autosave")
	host.expect(not loaded.confirm_large_spend, "settings confirm spend")
	host.expect_near(loaded.large_spend_threshold, 2500.0, "settings spend threshold")
	host.expect(loaded.shop_batch_index == 2, "settings shop batch index")
	host.expect(not loaded.show_offline_popup, "settings away popup")
	host.expect(not loaded.tooltips, "settings tooltips")
	host.expect(loaded.text_size == "large", "settings text size")
	host.expect(loaded.colorblind, "settings colorblind")
	host.expect(loaded.hold_to_confirm, "settings hold to confirm")
	host.expect(int(loaded.binds["screenshot"]) == KEY_F9, "settings keybind field")
	host.expect(GameSettings.PATH != SaveGame.DEFAULT_PATH, "settings file is not the farm save")
	var fresh := GameSettings.defaults()
	host.expect(fresh.shop_batch_index == 4, "default shop batch is Max")
	host.expect(GameSettings.needs_confirm(fresh, 1000.0), "large spend asks")
	host.expect(not GameSettings.needs_confirm(fresh, 999.0), "small spend does not ask")
	host.expect(not GameSettings.needs_confirm(loaded, 5000.0), "confirm can be turned off")
	var focus := GameSettings.defaults()
	host.expect(GameSettings.effective_mute(focus, false), "unfocused mute applies")
	host.expect(not GameSettings.effective_mute(focus, true), "focused window stays audible")
	focus.muted = true
	host.expect(GameSettings.effective_mute(focus, true), "mute wins while focused")
	GameSettings.reset_audio(loaded)
	host.expect_near(loaded.master, 0.8, "audio reset restores master")
	host.expect(loaded.reduced_flashing, "audio reset leaves video alone")
	SettingsApply.ensure_buses()
	var buses := AudioServer.bus_count
	SettingsApply.ensure_buses()
	host.expect(AudioServer.bus_count == buses, "audio buses are created once")
	SettingsApply.apply_audio(fresh, true)
	var master_idx := AudioServer.get_bus_index("Master")
	var music_idx := AudioServer.get_bus_index("Music")
	host.expect(master_idx >= 0 and music_idx >= 0, "master and music buses exist")
	host.expect(is_equal_approx(AudioServer.get_bus_volume_db(master_idx), linear_to_db(fresh.master)), "master volume is applied")
	DirAccess.remove_absolute(path)


static func _test_settings_menu_layout(host) -> void:
	for window in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		for tab_name in SettingsMenu.TABS:
			host._settings_queue.append({"window": window, "tab": tab_name})


static func _test_keybinds(host) -> void:
	var path := "/tmp/spudle-binds.cfg"
	var settings := GameSettings.defaults()
	settings.binds["collect_all"] = KEY_G
	settings.binds["ability_1"] = KEY_3
	host.expect(GameSettings.save_to(settings, path), "keybind file writes")
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("controls", "start_or_skip_battle", KEY_N)
	cfg.set_value("controls", "ability_2", KEY_2)
	host.expect(cfg.save(path) == OK, "legacy raid binds write into cfg")
	var loaded := GameSettings.load_from(path)
	host.expect(int(loaded.binds["collect_all"]) == KEY_G, "collect bind reloads")
	host.expect(not loaded.binds.has("ability_1"), "orphan ability bind is dropped on load")
	host.expect(not loaded.binds.has("start_or_skip_battle"), "orphan skip-ahead bind is dropped on load")
	host.expect(int(loaded.binds["settings_back"]) == KEY_ESCAPE, "escape bind survives")
	SettingsApply.apply_binds(loaded)
	host.expect(SettingsApply.bind_keycode("collect_all") == KEY_G, "collect bind reaches InputMap")
	host.expect(not InputMap.has_action("ability_2"), "retired ability actions leave InputMap")
	var clash := GameSettings.DEFAULT_BINDS.duplicate()
	clash["collect_all"] = KEY_U
	clash["open_upgrades"] = KEY_U
	host.expect(GameSettings.conflicts(clash).size() == 1, "shared keys are reported")
	host.expect(GameSettings.conflicts(GameSettings.DEFAULT_BINDS).is_empty(), "defaults do not conflict")
	GameSettings.reset_controls(loaded)
	host.expect(int(loaded.binds["collect_all"]) == KEY_C, "control reset restores collect")
	DirAccess.remove_absolute(path)


static func _test_scale_and_palette(host) -> void:
	host.expect_near(DisplayScale.uniform_scale(Vector2i(1920, 1080)), 1.0, "1080p matches the design canvas")
	host.expect_near(DisplayScale.uniform_scale(Vector2i(1280, 720)), 1280.0 / 1920.0, "720p downsamples the design")
	host.expect_near(DisplayScale.uniform_scale(Vector2i(1366, 768)), 768.0 / 1080.0, "768p uses the shorter axis")
	host.expect_near(DisplayScale.uniform_scale(Vector2i(1600, 900)), 900.0 / 1080.0, "900p downsamples")
	host.expect_near(DisplayScale.uniform_scale(Vector2i(1920, 1200)), 1.0, "16:10 keeps the design width")
	host.expect_near(DisplayScale.uniform_scale(Vector2i(2560, 1440)), 1440.0 / 1080.0, "1440p scales the design up")
	host.expect_near(DisplayScale.uniform_scale(Vector2i(3440, 1440)), 1440.0 / 1080.0, "ultrawide keeps height and adds width")
	host.expect_near(DisplayScale.uniform_scale(Vector2i(3840, 2160)), 2.0, "4K is twice the design")
	var hd := DisplayScale.resolutions_for(Vector2i(1920, 1080))
	host.expect(host._has_size(hd, 1920, 1080), "1080p list includes native")
	host.expect(host._has_size(hd, 1280, 720), "1080p list includes 720p")
	host.expect(not host._has_size(hd, 3840, 2160), "1080p list stops at the monitor")
	var wide := DisplayScale.resolutions_for(Vector2i(3440, 1440))
	host.expect(host._has_size(wide, 3440, 1440), "ultrawide list includes native")
	host.expect(DisplayScale.font_size(1.0, "medium", 1.0) == 28, "base font is sized for 1080p")
	host.expect(DisplayScale.font_size(2.0, "medium", 1.0) == 56, "ui scale doubles the font")
	host.expect(DisplayScale.font_size(1.0, "medium", 2.0) == 56, "screen scale doubles the font")
	host.expect(RarityColors.color_for("rare", false) != RarityColors.color_for("rare", true), "colorblind rare color changes")
	_test_rarity_ladder(host)
	var theme := ShellTheme.build(28)
	var tooltip_panel := theme.get_stylebox("panel", "TooltipPanel")
	host.expect(tooltip_panel is StyleBoxFlat, "TooltipPanel uses StyleBoxFlat not a 9-slice texture")
	host.expect(not (tooltip_panel is StyleBoxTexture), "TooltipPanel must not be StyleBoxTexture")


static func _test_fps_cap_apply(host) -> void:
	var settings := GameSettings.defaults()
	var refresh := DisplayServer.screen_get_refresh_rate()
	if refresh <= 1.0:
		refresh = float(ProjectSettings.get_setting("application/run/max_fps", 60))
	if refresh <= 1.0:
		refresh = 60.0
	for cap in [30, 60, 120]:
		for vsync_on in [true, false]:
			settings.fps_cap = cap
			settings.vsync = vsync_on
			var probe := Window.new()
			probe.visible = false
			host.root.add_child(probe)
			SettingsApply.apply_display(settings, probe)
			host.expect(Engine.max_fps == cap, "fps cap %d sets Engine.max_fps when vsync=%s" % [cap, str(vsync_on)])
			host.root.remove_child(probe)
			probe.free()
	# window_set_vsync_mode is not reliable in headless CI; check modes only on real displays.
	if refresh > 60.5:
		settings.vsync = true
		settings.fps_cap = 30
		var probe := Window.new()
		probe.visible = false
		host.root.add_child(probe)
		SettingsApply.apply_display(settings, probe)
		host.expect(
			DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED,
			"vsync turns off when cap is below monitor refresh"
		)
		host.root.remove_child(probe)
		probe.free()
	settings.fps_cap = 0
	settings.vsync = true
	var probe_legacy := Window.new()
	probe_legacy.visible = false
	host.root.add_child(probe_legacy)
	SettingsApply.apply_display(settings, probe_legacy)
	host.expect(Engine.max_fps == 60, "legacy fps_cap 0 applies as 60")
	host.root.remove_child(probe_legacy)
	probe_legacy.free()


static func _test_resolution_keeps_window_mode(host) -> void:
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(1920, 1080)
	settings.resolution = Vector2i(2560, 1440)
	host.expect(settings.window_mode == "borderless", "resolution change keeps borderless mode in settings")
	settings.window_mode = "fullscreen"
	settings.resolution = Vector2i(1280, 720)
	host.expect(settings.window_mode == "fullscreen", "resolution change keeps exclusive fullscreen mode")
	for mode in GameSettings.WINDOW_MODES:
		for res in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
			var trial := GameSettings.defaults()
			trial.window_mode = mode
			trial.resolution = res
			var probe := Window.new()
			probe.visible = false
			host.root.add_child(probe)
			SettingsApply.apply_display(trial, probe)
			host.expect(trial.window_mode == mode, "apply keeps mode %s at %s" % [mode, str(res)])
			host.expect(trial.resolution == res, "apply keeps resolution %s in mode %s" % [str(res), mode])
			host.expect(probe.content_scale_size == DisplayScale.BASE, "content scale stays at design base for mode %s at %s" % [mode, str(res)])
			host.root.remove_child(probe)
			probe.free()


static func _test_display_log_writes(host) -> void:
	var path := ProjectSettings.globalize_path(DisplayLog.PATH)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(1920, 1080)
	var probe := Window.new()
	probe.visible = false
	host.root.add_child(probe)
	SettingsApply.apply_display(settings, probe)
	host.root.remove_child(probe)
	probe.free()
	host.expect(not FileAccess.file_exists(path), "hidden probe windows do not write display.log")
	SettingsApply.apply_display(settings, host.root)
	DisplayLog.begin_test_capture()
	DisplayLog.log_apply(settings, host.root)
	var lines := DisplayLog.end_test_capture()
	host.expect(lines.size() >= 1, "display log captures apply line")
	host.expect(str(lines[0]).contains("tag=apply"), "display log tags apply")
	host.expect(str(lines[0]).contains("req_mode=borderless"), "display log records requested mode")
	host.expect(str(lines[0]).contains("req_res=(1920, 1080)"), "display log records requested resolution")
	host.expect(str(lines[0]).contains("content_scale_size=(1920, 1080)"), "display log records content scale base")


static func _test_display_log_dedupes_identical_apply(host) -> void:
	var settings := GameSettings.defaults()
	settings.window_mode = "windowed"
	settings.resolution = Vector2i(1280, 720)
	DisplayLog.begin_test_capture()
	DisplayLog.log_apply(settings, host.root)
	DisplayLog.log_apply(settings, host.root)
	var lines := DisplayLog.end_test_capture()
	host.expect(lines.size() == 1, "duplicate apply lines dedupe in capture")
	var stored := "2026-12-07 21:00:00+00 | tag=apply req_mode=windowed"
	host.expect(DisplayLog.stored_line_body(stored) == "tag=apply req_mode=windowed", "stored_line_body strips timestamp prefix")


static func _fake_begin(host) -> void:
	DisplayServerPort.use_real()


static func _fake_probe(host) -> Dictionary:
	var probe := Window.new()
	probe.visible = false
	host.root.add_child(probe)
	return {"probe": probe}


static func _fake_end(host, handles: Dictionary) -> void:
	if handles.has("probe"):
		host.root.remove_child(handles["probe"])
		handles["probe"].free()
	DisplayServerPort.use_real()


static func _fake_outer_rect(fake: DisplayServerPort.DisplayServerBackendFake, insets: Vector2i) -> Rect2i:
	var client_pos := fake.window_get_position()
	var client_size := fake.window_get_size()
	return Rect2i(client_pos - insets, client_size + fake.decoration_delta())


static func _test_borderless_from_centered_window(host) -> void:
	_fake_begin(host)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(2560, 1440)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_xvfb_2560()
	DisplayServerPort.use_backend(fake)
	var handles := _fake_probe(host)
	SettingsApply.apply_display(settings, handles["probe"])
	host.expect(
		fake.applied_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
		"borderless apply promotes screen-sized borderless to exclusive fullscreen on fake Windows"
	)
	host.expect(fake.borderless_flag, "borderless apply sets the borderless flag")
	host.expect(fake.client_size == Vector2i(2560, 1440), "borderless apply sizes to the screen")
	settings.window_mode = "windowed"
	settings.resolution = Vector2i(1280, 720)
	SettingsApply.apply_display(settings, handles["probe"])
	_fake_end(host, handles)


static func _test_windows_fake_fullscreen_size_drops_mode(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_xvfb_2560()
	fake.applied_mode = DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServerPort.use_backend(fake)
	host.expect(fake.applied_mode == DisplayServer.WINDOW_MODE_FULLSCREEN, "fake starts fullscreen")
	fake.window_set_size(Vector2i(2560, 1440))
	host.expect(
		fake.applied_mode == DisplayServer.WINDOW_MODE_WINDOWED,
		"fake size assignment while fullscreen drops to windowed like Godot Window"
	)
	fake.applied_mode = DisplayServer.WINDOW_MODE_FULLSCREEN
	fake.window_set_position(Vector2i(100, 100))
	host.expect(
		fake.applied_mode == DisplayServer.WINDOW_MODE_FULLSCREEN,
		"fake position assignment alone keeps fullscreen"
	)
	_fake_end(host, {})


static func _test_windows_fake_borderless_settle_keeps_fullscreen(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_xvfb_2560()
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(2560, 1440)
	var handles := _fake_probe(host)
	SettingsApply.apply_display(settings, handles["probe"])
	host.expect(
		fake.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
		"borderless apply readback is exclusive after Windows promotion"
	)
	host.expect(fake.borderless_flag, "borderless apply keeps the borderless flag before settle")
	fake.window_position = Vector2i(5, 0)
	var screen := DisplayLayout.screen_rect(fake, 0)
	host.expect(
		DisplayLayout.outer_rect(fake) != screen,
		"drifted position breaks borderless rect satisfaction before settle repair"
	)
	var mode_calls_before := fake.window_set_mode_call_count
	DisplayLog.run_settle_sync(settings, handles["probe"])
	host.expect(
		fake.window_set_mode_call_count > mode_calls_before,
		"borderless settle calls window_set_mode when screen rect is wrong"
	)
	host.expect(fake.borderless_flag, "borderless settle keeps the borderless flag")
	DisplayLog.begin_test_capture()
	DisplayLog.run_settle_sync(settings, handles["probe"])
	var lines := DisplayLog.end_test_capture()
	host.expect(lines.size() >= 1, "settle logs line with mode readback")
	host.expect(str(lines[0]).contains("outer_pos="), "settle log records OS outer position")
	host.expect(str(lines[0]).contains("borderless=true"), "settle log records borderless readback")
	_fake_end(host, handles)


static func _test_windows_fake_borderless_settle_skips_window_set_mode(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_xvfb_2560()
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(2560, 1440)
	var handles := _fake_probe(host)
	SettingsApply.apply_display(settings, handles["probe"])
	var screen := DisplayLayout.screen_rect(fake, 0)
	host.expect(DisplayLayout.borderless_rect_satisfied(fake, 0), "borderless apply satisfies screen rect")
	host.expect(
		_fake_outer_rect(fake, Vector2i.ZERO) == screen,
		"borderless outer rect matches screen after apply"
	)
	var mode_calls_before := fake.window_set_mode_call_count
	DisplayLog.run_settle_sync(settings, handles["probe"])
	host.expect(
		fake.window_set_mode_call_count == mode_calls_before,
		"borderless settle does not call window_set_mode when screen rect is satisfied"
	)
	host.expect(fake.client_size == Vector2i(2560, 1440), "borderless settle preserves full screen client size")
	host.expect(
		fake.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
		"borderless settle keeps exclusive readback after promotion"
	)
	_fake_end(host, handles)


static func _test_windows_fake_fullscreen_to_borderless(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_xvfb_2560()
	fake.applied_mode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	fake.client_size = Vector2i(2560, 1440)
	fake.window_position = Vector2i.ZERO
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(2560, 1440)
	var handles := _fake_probe(host)
	var mode_calls_before := fake.window_set_mode_call_count
	SettingsApply.apply_display(settings, handles["probe"])
	host.expect(fake.borderless_flag, "fullscreen to borderless sets borderless flag")
	host.expect(
		DisplayLayout.borderless_rect_satisfied(fake, 0),
		"fullscreen to borderless fills the screen rect"
	)
	DisplayLog.run_settle_sync(settings, handles["probe"])
	host.expect(
		fake.window_set_mode_call_count == mode_calls_before + 1,
		"apply issues one windowed mode set; settle does not add another"
	)
	host.expect(fake.client_size == Vector2i(2560, 1440), "fullscreen to borderless keeps full client size after settle")
	_fake_end(host, handles)


static func _test_windows_fake_borderless_fullscreen_screen(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_mixed_dpi_pc()
	fake.current_screen = 0
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(2560, 1440)
	var handles := _fake_probe(host)
	SettingsApply.apply_display(settings, handles["probe"])
	host.expect(
		fake.applied_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
		"fake borderless promotes to exclusive on Godot primary at (2400,0)"
	)
	host.expect(fake.borderless_flag, "fake borderless sets the borderless flag")
	host.expect(fake.window_get_position() == Vector2i(2400, 0), "borderless windowed uses Godot primary position")
	host.expect(fake.window_get_size() == Vector2i(2560, 1440), "borderless windowed uses Godot primary size")
	_fake_end(host, handles)


static func _test_windows_screen_index_selection(host) -> void:
	_fake_begin(host)
	host.expect(DisplayLayout.pick_screen_index(0, 2) == 0, "pick_screen_index keeps valid current screen")
	host.expect(DisplayLayout.pick_screen_index(1, 2) == 1, "pick_screen_index keeps secondary index")
	host.expect(DisplayLayout.pick_screen_index(9, 2, 0) == 0, "pick_screen_index falls back to primary")
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_mixed_dpi_pc()
	fake.current_screen = 1
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "windowed"
	settings.resolution = Vector2i(1920, 1080)
	var handles := _fake_probe(host)
	DisplayLog.begin_test_capture()
	SettingsApply.apply_display(settings, handles["probe"])
	var lines := DisplayLog.end_test_capture()
	host.expect(lines.size() >= 1, "screen index selection logs apply")
	host.expect(str(lines[0]).contains("screen_idx=1"), "apply uses current screen index through the port adapter")
	_fake_end(host, handles)


static func _test_windows_fake_windowed_mixed_dpi_16_9(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_mixed_dpi_pc()
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "windowed"
	settings.resolution = Vector2i(2560, 1440)
	var handles := _fake_probe(host)
	SettingsApply.apply_display(settings, handles["probe"])
	var want := DisplayLayout.largest_16_9_client(Rect2i(2400, 0, 2560, 1380), fake.decoration_delta())
	host.expect(fake.client_size == want, "oversized windowed shrinks to largest 16:9 that fits usable")
	host.expect(want.x * 9 == want.y * 16, "shrunk windowed resolution stays 16:9")
	_fake_end(host, handles)


static func _test_windows_fake_windowed_fitting_unchanged(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_xvfb_like()
	fake.default_decoration = Vector2i.ZERO
	fake.default_insets = Vector2i.ZERO
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "windowed"
	settings.resolution = Vector2i(1280, 720)
	var handles := _fake_probe(host)
	SettingsApply.apply_display(settings, handles["probe"])
	host.expect(fake.client_size == Vector2i(1280, 720), "fitting windowed keeps exact requested client size")
	host.expect(fake.window_get_position() == Vector2i.ZERO, "fitting windowed keeps centered position on xvfb")
	_fake_end(host, handles)


static func _test_windows_fake_windowed_title_bar_on_usable(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_win11_dual_monitor()
	DisplayServerPort.use_backend(fake)
	fake.window_position = Vector2i(165, 1)
	var settings := GameSettings.defaults()
	settings.window_mode = "windowed"
	settings.resolution = Vector2i(2560, 1440)
	var handles := _fake_probe(host)
	SettingsApply.apply_display(settings, handles["probe"])
	var primary_insets := fake.insets_for_screen(0)
	var primary_outer := _fake_outer_rect(fake, primary_insets)
	var primary_usable := fake.screen_get_usable_rect(0)
	host.expect(primary_outer.position.y >= primary_usable.position.y, "win11 primary outer top on usable")
	host.expect(primary_outer.position.x >= primary_usable.position.x, "win11 primary outer left on usable")
	var primary_right := primary_outer.position.x + primary_outer.size.x
	var primary_usable_right := primary_usable.position.x + primary_usable.size.x
	host.expect(primary_right <= primary_usable_right, "win11 primary outer right on usable")
	var primary_bottom := primary_outer.position.y + primary_outer.size.y
	var primary_usable_bottom := primary_usable.position.y + primary_usable.size.y
	host.expect(primary_bottom <= primary_usable_bottom, "win11 primary outer bottom on usable")
	fake.current_screen = 1
	fake.window_position = Vector2i(-500, 174)
	settings.resolution = Vector2i(1280, 720)
	SettingsApply.apply_display(settings, handles["probe"])
	var secondary_insets := fake.insets_for_screen(1)
	var secondary_outer := _fake_outer_rect(fake, secondary_insets)
	var secondary_usable := fake.screen_get_usable_rect(1)
	host.expect(secondary_outer.position.y >= secondary_usable.position.y, "win11 secondary outer top on usable")
	host.expect(secondary_outer.position.x >= secondary_usable.position.x, "win11 secondary outer left on usable")
	var secondary_right := secondary_outer.position.x + secondary_outer.size.x
	var secondary_usable_right := secondary_usable.position.x + secondary_usable.size.x
	host.expect(secondary_right <= secondary_usable_right, "win11 secondary outer right on usable")
	var secondary_bottom := secondary_outer.position.y + secondary_outer.size.y
	var secondary_usable_bottom := secondary_usable.position.y + secondary_usable.size.y
	host.expect(secondary_bottom <= secondary_usable_bottom, "win11 secondary outer bottom on usable")
	_fake_end(host, handles)


static func _test_borderless_apply_screen_rect_matches_monitor(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_xvfb_2560()
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(2560, 1440)
	var handles := _fake_probe(host)
	SettingsApply.apply_display(settings, handles["probe"])
	host.expect(
		fake.applied_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
		"borderless apply promotes to exclusive when outer rect covers the screen"
	)
	host.expect(fake.borderless_flag, "borderless apply enables the borderless flag")
	var screen := Rect2i(fake.screen_get_position(0), fake.screen_get_size(0))
	host.expect(fake.window_get_position() == screen.position, "borderless apply positions to the screen origin")
	host.expect(fake.window_get_size() == screen.size, "borderless apply sizes to the screen rect")
	host.expect(
		_fake_outer_rect(fake, Vector2i.ZERO) == screen,
		"borderless outer rect matches the screen rect with no slack"
	)
	_fake_end(host, handles)


static func _test_windows_fake_windowed_offscreen_pull(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_xvfb_like()
	fake.default_decoration = Vector2i.ZERO
	fake.default_insets = Vector2i.ZERO
	fake.window_position = Vector2i(5000, 5000)
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "windowed"
	settings.resolution = Vector2i(1280, 720)
	var handles := _fake_probe(host)
	SettingsApply.apply_display(settings, handles["probe"])
	host.expect(fake.client_size == Vector2i(1280, 720), "off-screen pull keeps requested size when it fits")
	host.expect(fake.window_get_position() == Vector2i.ZERO, "off-screen windowed outer is pulled onto usable rect")
	_fake_end(host, handles)


static func _test_windows_fake_log_mismatch_exclusive_borderless(host) -> void:
	_fake_begin(host)
	var fake := DisplayServerPort.DisplayServerBackendFake.new()
	fake.configure_mixed_dpi_pc()
	fake.readback_mode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	DisplayServerPort.use_backend(fake)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(2560, 1440)
	var handles := _fake_probe(host)
	DisplayLog.begin_test_capture()
	SettingsApply.apply_display(settings, handles["probe"])
	DisplayLog.run_settle_sync(settings, handles["probe"])
	var lines := DisplayLog.end_test_capture()
	host.expect(lines.size() >= 2, "mismatch capture logs apply and settle")
	host.expect(not str(lines[0]).contains(" | MISMATCH"), "borderless on full screen rect does not MISMATCH on apply")
	host.expect(str(lines[0]).contains("outer_pos="), "apply log records OS outer position")
	host.expect(str(lines[1]).contains("tag=settle"), "settle line is logged after apply")
	host.expect(not str(lines[1]).contains(" | MISMATCH"), "borderless settle does not MISMATCH when rect matches")
	_fake_end(host, handles)


static func _test_resolution_ui_keeps_borderless(host) -> void:
	var menu := SettingsMenu.new()
	host.root.add_child(menu)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	settings.resolution = Vector2i(1920, 1080)
	menu.setup(settings, Vector2i(2560, 1440))
	menu.show_tab("video")
	var resolution := menu.find_child("Resolution", true, false) as OptionButton
	host.expect(resolution != null, "resolution dropdown exists")
	var target_idx := -1
	for i in resolution.item_count:
		if resolution.get_item_text(i).replace(" ", "") == "2560x1440":
			target_idx = i
			break
	if target_idx < 0:
		for i in resolution.item_count:
			if resolution.get_item_text(i).find("2560") >= 0:
				target_idx = i
				break
	host.expect(target_idx >= 0, "2560x1440 option is listed")
	resolution.item_selected.emit(target_idx)
	host.expect(settings.window_mode == "borderless", "resolution item_selected keeps borderless mode")
	host.expect(settings.resolution == Vector2i(2560, 1440), "resolution item_selected updates resolution")
	menu.queue_free()


static func _test_fps_legacy_unlimited_migration(host) -> void:
	var path := "/tmp/spudle-settings-fps-legacy.cfg"
	DirAccess.remove_absolute(path)
	var cfg := ConfigFile.new()
	cfg.set_value("video", "fps_cap", 0)
	cfg.set_value("video", "vsync", true)
	host.expect(cfg.save(path) == OK, "legacy fps cfg writes")
	var loaded := GameSettings.load_from(path)
	host.expect(loaded.fps_cap == 60, "legacy fps_cap 0 migrates to 60")
	DirAccess.remove_absolute(path)


static func _test_rebind_cancel_on_tab_change(host) -> void:
	var menu := SettingsMenu.new()
	host.root.add_child(menu)
	menu.setup(GameSettings.defaults(), Vector2i(1280, 720))
	menu.show_tab("controls")
	var bind_btn := menu.find_child("Bind_collect_all", true, false) as Button
	host.expect(bind_btn != null, "collect bind chip exists")
	bind_btn.pressed.emit()
	host.expect(menu.rebind_action() == "collect_all", "rebind listens for collect")
	var note := menu.find_child("SettingsNote", true, false) as CanvasItem
	host.expect(note != null and note.visible, "rebind note shows while listening")
	menu.show_tab("audio")
	host.expect(menu.rebind_action() == "", "tab change cancels rebind")
	host.expect(not note.visible, "rebind note hides on tab change")
	menu.show_tab("controls")
	bind_btn = menu.find_child("Bind_collect_all", true, false) as Button
	host.expect(bind_btn != null and bind_btn.text != "Press a key", "bind chip leaves press mode")
	bind_btn.pressed.emit()
	host.expect(menu.rebind_action() == "collect_all", "rebind can start again")
	menu.cancel_rebind_listen()
	host.expect(menu.rebind_action() == "", "explicit cancel clears rebind")
	menu.queue_free()


static func run_all(host) -> void:
	_test_settings_round_trip(host)
	_test_settings_menu_layout(host)
	_test_keybinds(host)
	_test_rebind_cancel_on_tab_change(host)
	_test_scale_and_palette(host)
	_test_fps_cap_apply(host)
	_test_resolution_keeps_window_mode(host)
	_test_borderless_from_centered_window(host)
	_test_windows_fake_fullscreen_size_drops_mode(host)
	_test_windows_fake_borderless_settle_keeps_fullscreen(host)
	_test_windows_fake_borderless_settle_skips_window_set_mode(host)
	_test_windows_fake_fullscreen_to_borderless(host)
	_test_windows_screen_index_selection(host)
	_test_windows_fake_borderless_fullscreen_screen(host)
	_test_windows_fake_windowed_mixed_dpi_16_9(host)
	_test_windows_fake_windowed_fitting_unchanged(host)
	_test_windows_fake_windowed_title_bar_on_usable(host)
	_test_borderless_apply_screen_rect_matches_monitor(host)
	_test_windows_fake_windowed_offscreen_pull(host)
	_test_windows_fake_log_mismatch_exclusive_borderless(host)
	_test_resolution_ui_keeps_borderless(host)
	_test_display_log_writes(host)
	_test_display_log_dedupes_identical_apply(host)
	_test_fps_legacy_unlimited_migration(host)


static func _luminance(c: Color) -> float:
	var parts: Array[float] = []
	for v in [c.r, c.g, c.b]:
		parts.append(v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]


static func _contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Critic C3: standard loot ladder, grey/green/blue/purple/gold, 4.5:1 on the card fill.
static func _test_rarity_ladder(host) -> void:
	var want := {
		"common": Color("b8b2a8"),
		"uncommon": Color("6fbf4a"),
		"rare": Color("4f9cf0"),
		"epic": Color("b07ae8"),
		"legendary": Color("e8b830"),
	}
	for rarity in want.keys():
		host.expect(RarityColors.color_for(rarity, false).is_equal_approx(want[rarity]), "rarity ladder %s is %s" % [rarity, want[rarity].to_html(false)])
	var common := RarityColors.color_for("common", false)
	host.expect(common.s < 0.15, "common is a neutral grey")
	host.expect(RarityColors.color_for("uncommon", false).g > RarityColors.color_for("uncommon", false).r, "uncommon is green")
	host.expect(RarityColors.color_for("rare", false).b > RarityColors.color_for("rare", false).r, "rare is blue")
	var card := Color("1a120b")
	for blind in [false, true]:
		var seen := {}
		for rarity in ["common", "uncommon", "rare", "epic", "legendary"]:
			var swatch := RarityColors.color_for(str(rarity), blind)
			host.expect(_contrast(swatch, card) >= 4.5, "rarity %s colorblind=%s is at least 4.5:1 on #1a120b got %.2f" % [rarity, str(blind), _contrast(swatch, card)])
			host.expect(not seen.has(swatch.to_html(false)), "rarity %s colorblind=%s has its own swatch" % [rarity, str(blind)])
			seen[swatch.to_html(false)] = true
