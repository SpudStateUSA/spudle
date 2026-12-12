extends Control

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var view: FarmView
var title: TitleScreen
var menu: SettingsMenu
var crew_card: CrewCard
var lab_card: LabCard
var rebirth_card: RebirthCard
var guide: TutorialOverlay
var away: Panel
var away_body: VBoxContainer
var away_headline: Label
var away_cap_line: Label
var away_value_fertilizer: Label
var away_value_coins: Label
var away_value_harvests: Label
var _quit_confirm_from_settings := false
var confirm: Panel
var confirm_body: Label
var confirm_icon: TextureRect
var confirm_detail: Label
var confirm_cost: Label
var notice: Panel
var notice_body: Label
var find_row: HBoxContainer
var find_art: Control
var find_title: Label
var pending_buy_qty := 1
var pending_confirm_action := ""
var _pending_import_state: FarmState
var _autosave_timer: Timer
var _blur_save_timer: Timer
var save_transfer_popup: Panel
var save_transfer_card: Panel
var save_export_field: LineEdit
var save_transfer_status: Label
var sim_scale := 1.0
var paused := false
var focused := true
var capture := false
var board: SoundBoard
var away_card: Panel
var confirm_card: Panel
var confirm_icon_row: HBoxContainer
var notice_card: Panel
var _hover: BaseButton
var _pressed: BaseButton
var _screen := "title"
var _pending_away: Dictionary = {}
var offer: Panel
var offer_card: Panel
var _offer_open := false
var _harvest_step := ""
var _harvest_baseline := 0
var _wallet_baseline = null
var _tutorial_pulse_key := ""
var _tutorial_step_key := ""
var _tutorial_step_frames := 0
var _tutorial_step_entered_ms := 0
var _deferred_finds: PackedStringArray = PackedStringArray()
var _deferred_notice_text := ""
var ui_host: Control


func _ready() -> void:
	capture = OS.get_environment("SPUD_CAPTURE") == "1"
	get_window().title = GameTitle.NAME
	AppIcon.apply_window_icon(get_window())
	DisplayServer.window_set_min_size(Vector2i(1280, 720))
	catalog = Catalog.load_dir("res://data")
	if catalog.error != "":
		var label := Label.new()
		label.text = catalog.error
		label.position = Vector2(16, 16)
		add_child(label)
		return
	settings = GameSettings.load_from()
	SettingsApply.ensure_buses()
	SettingsApply.apply_audio(settings, true)
	board = SoundBoard.new()
	board.name = "SoundBoard"
	add_child(board)
	board.setup(load("res://assets/audio/sounds.tres") as SoundTable)
	if OS.get_environment("SPUD_EXPORT_CHECK") != "1":
		_cue(SoundTable.MUSIC)
		_cue(SoundTable.AMBIENCE)
	SettingsApply.apply_binds(settings)
	SettingsApply.apply_display(settings, get_window())
	_apply_theme()
	state = SaveGame.load_or_new(catalog)
	if SaveGame.pending_recovery_notice:
		SaveGame.pending_recovery_notice = false
		call_deferred("_show_save_recovery_notice")
	# PT7-5 proof capture: `capture_pt7_farm_proofs.gd` needs a **starter** plot count (minimum) with no
	# save bleed; normal runs keep the player save.
	if OS.get_environment("SPUD_PT7_FARM_PROOF") == "1":
		# In-memory fresh game only (do not write over a real save during proof runs).
		state = Farm.new_game(catalog)
		# Dismiss tutorial so composition shots show the farm plate (not full-screen step chrome).
		Tutorial.finish(state)
	Tutorial.sync_sim_hold(state)
	var now := int(Time.get_unix_time_from_system())
	var report := Farm.resume(catalog, state, now)
	if not capture:
		SaveGame.write(state)
	title = TitleScreen.new()
	title.name = "TitleScreen"
	title.set_anchors_preset(PRESET_FULL_RECT)
	add_child(title)
	title.play_pressed.connect(_enter_farm)
	title.settings_pressed.connect(_toggle_settings)
	title.quit_pressed.connect(func() -> void:
		_stamp_and_save()
		get_tree().quit()
	)
	view = FarmView.new()
	view.name = "FarmView"
	view.set_anchors_preset(PRESET_FULL_RECT)
	view.visible = false
	add_child(view)
	view.setup(catalog, state, settings)
	view.collect_plot.connect(_on_collect)
	view.buy_upgrade.connect(_on_buy)
	view.upgrade_farm_requested.connect(_on_upgrade_farm)
	view.crew_requested.connect(_open_crew)
	view.rebirth_requested.connect(_open_rebirth)
	view.lab_requested.connect(_open_lab)
	view.settings_requested.connect(_toggle_settings)
	view.save_transfer_requested.connect(_toggle_save_transfer)
	var overlay := CanvasLayer.new()
	overlay.name = "Overlay"
	overlay.layer = 20
	add_child(overlay)
	ui_host = DisplayScale.ui_scale_host("UiScaleHost")
	overlay.add_child(ui_host)
	_build_away(ui_host)
	_build_confirm(ui_host)
	_build_notice(ui_host)
	_build_save_transfer(ui_host)
	menu = SettingsMenu.new()
	menu.name = "SettingsMenu"
	menu.visible = false
	menu.z_index = 80
	menu.set_anchors_preset(PRESET_FULL_RECT)
	ui_host.add_child(menu)
	menu.setup(settings, DisplayServer.screen_get_size())
	menu.closed.connect(func() -> void:
		menu.visible = false
		call_deferred("_try_show_pending_away")
		call_deferred("_sync_tutorial")
	)
	menu.quit_requested.connect(_on_quit_requested)
	menu.changed.connect(_on_settings_changed)
	menu.replay_requested.connect(_on_replay_tutorial)
	crew_card = CrewCard.new()
	crew_card.name = "CrewCard"
	crew_card.visible = false
	crew_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_host.add_child(crew_card)
	crew_card.closed.connect(func() -> void:
		crew_card.visible = false
		_set_nav("")
	)
	crew_card.changed.connect(_on_crew_changed)
	lab_card = LabCard.new()
	lab_card.name = "LabCard"
	lab_card.visible = false
	lab_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_host.add_child(lab_card)
	lab_card.closed.connect(func() -> void: lab_card.visible = false)
	lab_card.changed.connect(_on_lab_changed)
	rebirth_card = RebirthCard.new()
	rebirth_card.name = "RebirthCard"
	rebirth_card.visible = false
	rebirth_card.z_index = 10
	rebirth_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_host.add_child(rebirth_card)
	rebirth_card.closed.connect(func() -> void:
		rebirth_card.visible = false
		_set_nav("")
		_flush_deferred_finds()
	)
	rebirth_card.changed.connect(_on_crew_changed)
	rebirth_card.reborn.connect(func(_eyes: int) -> void: _cue(SoundTable.REBIRTH))
	rebirth_card.rebirth_now_requested.connect(_on_rebirth_now_requested)
	guide = TutorialOverlay.new()
	guide.name = "TutorialOverlay"
	guide.theme = Theme.new()
	guide.visible = false
	guide.z_index = 35
	guide.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_host.add_child(guide)
	guide.went_back.connect(_on_tutorial_back)
	guide.skipped.connect(_on_tutorial_skip)
	guide.acknowledged.connect(_on_tutorial_ack)
	guide.fallback_next.connect(_on_tutorial_fallback)
	_build_offer(ui_host)
	# CanvasLayer sits between this Control and the cards, so the theme stops there.
	_apply_theme()
	_apply_ui_scale()
	get_viewport().size_changed.connect(_apply_ui_scale)
	if view != null:
		view.refresh()
	_autosave_timer = Timer.new()
	_autosave_timer.name = "AutosaveTimer"
	_autosave_timer.timeout.connect(_stamp_and_save)
	add_child(_autosave_timer)
	_blur_save_timer = Timer.new()
	_blur_save_timer.name = "BlurSaveTimer"
	_blur_save_timer.one_shot = true
	_blur_save_timer.wait_time = 0.35
	_blur_save_timer.timeout.connect(_stamp_and_save)
	add_child(_blur_save_timer)
	_sync_autosave_timer()
	_pending_away = report if settings.show_offline_popup and int(report.cycles) > 0 else {}
	var pt7_ui_proof := OS.get_environment("SPUD_PT7_UI_PROOF") == "1"
	if capture and not pt7_ui_proof:
		_enter_farm()
		view.pose_for_shot()
	if OS.get_environment("SPUD_EXPORT_CHECK") == "1":
		_enter_farm()
		var timer := get_tree().create_timer(8.0)
		timer.timeout.connect(_finish_export_check)


func _finish_export_check() -> void:
	var failed := false
	if view == null:
		push_error("export_smoke: FarmView missing")
		failed = true
	else:
		var bg := view.find_child("FarmBackground", true, false) as TextureRect
		if bg == null:
			push_error("export_smoke: FarmBackground missing")
			failed = true
		elif ResourceLoader.exists("res://assets/farm/farm_background.png") and bg.texture == null:
			push_error("export_smoke: farm_background.png is in the project but FarmBackground texture is null")
			failed = true
		elif bg.texture != null:
			print("export_smoke: FarmBackground ok ", bg.texture.get_width(), "x", bg.texture.get_height())
		else:
			print("export_smoke: FarmBackground node ok (no plate file yet)")
		if view.find_child("IsoField", true, false) == null:
			push_error("export_smoke: IsoField missing")
			failed = true
	if board != null:
		board.silence()
		board.table = null
		board.queue_free()
		board = null
	await get_tree().process_frame
	if failed:
		push_error("export_smoke: SPUD_EXPORT_CHECK failed (see errors above)")
	else:
		print("export_smoke: SPUD_EXPORT_CHECK finished (farm shown, audio idle, quit next frame)")
	get_tree().quit(1 if failed else 0)


## PT7-5 proof: reset to **new_game** starter economics + max tutorial level, then rebind [member FarmView].
## Call once per resolution before starter capture so [member MaxUpgradesBot] from the prior shot cannot bleed across sizes.
func pt7_farm_proof_prepare_starter() -> void:
	if catalog == null:
		return
	state = Farm.new_game(catalog)
	Tutorial.finish(state)
	Tutorial.sync_sim_hold(state)
	if view != null:
		view.setup(catalog, state, settings)
	_sync_tutorial()


func crop_ladder_proof_hud_tier() -> void:
	if state == null or view == null:
		return
	state.farm_tier_index = 6
	state.unlocked[CropLadder.crop_id_for(6)] = true
	view.setup(catalog, state, settings)
	view.refresh()


func crop_ladder_proof_harvest_chip() -> void:
	if state == null or view == null:
		return
	Tutorial.finish(state)
	var crop := Farm.field_crop_id(catalog, state)
	var grow := Farm.grow_duration(catalog, state, crop)
	if state.plots.size() > 0:
		state.plots[0].elapsed = grow
	view.refresh()
	view.show_scoop(
		[{"index": 0, "fertilizer": 120.0, "coins": 80.0, "crop_id": crop}],
		settings,
	)


func crop_ladder_proof_upgrade_sparkle() -> void:
	if state == null or view == null:
		return
	state.farm_tier_index = 2
	state.farm_value = CropLadder.upgrade_goal(3)
	state.unlocked[CropLadder.crop_id_for(3)] = true
	view.refresh()
	TierFrame.play_band_cross_sparkle(view, CropLadder.crop_id_for(3), GameSettings.allows_motion(settings))


func open_settings_tab(tab_name: String) -> void:
	if menu == null:
		return
	away.visible = false
	confirm.visible = false
	notice.visible = false
	menu.visible = true
	menu.set_pause_context("farm" if _screen == "farm" else "title")
	menu.show_tab(tab_name)
	_raise_pause()
	_reveal_settings()


func apply_window_size(size: Vector2i) -> void:
	if settings == null:
		settings = GameSettings.load_from()
	settings.resolution = size
	settings.window_mode = "windowed"
	self.size = size
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	var win := get_window()
	if win != null:
		SettingsApply.apply_display(settings, win)
	_apply_theme()
	_apply_ui_scale()
	if title != null and title.has_method("layout_for_viewport"):
		title.call("layout_for_viewport", Vector2(size))


func _enter_farm() -> void:
	_wallet_baseline = null if state == null else LogMoney.parse(state.fertilizer)
	if _screen == "farm":
		if view != null:
			view.refresh()
		return
	_screen = "farm"
	if title != null:
		title.visible = false
	if view != null:
		view.visible = true
		view.refresh()
	if not capture:
		_try_show_pending_away()
	Tutorial.sync_sim_hold(state)
	if _autosave_timer != null:
		_autosave_timer.start()


func _sync_autosave_timer() -> void:
	if _autosave_timer == null or settings == null:
		return
	_autosave_timer.wait_time = maxf(1.0, settings.autosave_seconds)


func _process(delta: float) -> void:
	if state == null or catalog == null or catalog.error != "":
		return
	if _screen != "farm":
		_track_pointer()
		return
	# Capture runs many idle frames before the PNG; do not advance the farm sim
	# (avoids ripening the grow step or shifting tutorial state).
	if not capture and not paused and not Farm.sim_hold(state):
		Farm.advance(catalog, state, delta * sim_scale)
		_note_wallet_gain()
	if view != null:
		view.refresh()
	_sync_tutorial_capture_safe()
	_track_pointer()
	_present_finds()
	if capture:
		return
	_track_pointer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if board != null:
			board.silence()
		if _blur_save_timer != null:
			_blur_save_timer.stop()
		_stamp_and_save()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		if settings != null:
			SettingsApply.apply_audio(settings, false)
		if _blur_save_timer != null and not capture:
			_blur_save_timer.start()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		if settings != null:
			SettingsApply.apply_audio(settings, true)


func _handle_settings_back() -> void:
	if menu != null and menu.visible:
		return
	if rebirth_card != null and rebirth_card.visible:
		rebirth_card.visible = false
	elif lab_card != null and lab_card.visible:
		lab_card.visible = false
	elif crew_card != null and crew_card.visible:
		crew_card.visible = false
	elif notice.visible:
		notice.visible = false
	elif confirm.visible:
		var dismiss_action := pending_confirm_action
		_clear_confirm_dialog()
		_restore_shell_after_confirm_cancel(dismiss_action)
		_drain_deferred_modals()
	else:
		_toggle_settings()


func _unhandled_input(event: InputEvent) -> void:
	if settings == null or menu == null:
		return
	if menu.visible:
		_pause_input(event)
		return
	if event.is_action_pressed("settings_back"):
		_handle_settings_back()
		return
	if event.is_action_pressed("open_upgrades"):
		view.set_status("The shop is the row of questionable improvements.")
	elif event.is_action_pressed("open_mutation_lab"):
		if Tutorial.lab_unlocked(state) and _tutorial_allows("lab_opened"):
			_open_lab()
	elif event.is_action_pressed("open_workers"):
		if _tutorial_allows("collection_opened"):
			_open_crew()
	elif event.is_action_pressed("toggle_pause"):
		paused = not paused
		view.set_status("The dirt is paused." if paused else "The dirt is moving again.")
	elif event.is_action_pressed("toggle_speed"):
		sim_scale = 1.0 if sim_scale > 1.5 else 2.0
		view.set_status("Time is %sx." % str(int(sim_scale)))
	elif event.is_action_pressed("screenshot"):
		_save_screenshot()


func _pause_input(event: InputEvent) -> void:
	if event is InputEventKey and menu.handle_key(event as InputEventKey):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("settings_back"):
		menu.cancel_rebind_listen()
		menu.visible = false
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("cycle_tabs"):
		menu.cycle_tab()
		get_viewport().set_input_as_handled()
		return
	if _game_hotkey(event):
		get_viewport().set_input_as_handled()


func _game_hotkey(event: InputEvent) -> bool:
	for action in [
		"collect_all",
		"open_upgrades",
		"open_mutation_lab",
		"open_workers",
		"toggle_pause",
		"toggle_speed",
		"screenshot",
	]:
		if event.is_action_pressed(action):
			return true
	return false


func _raise_pause() -> void:
	if menu == null:
		return
	menu.z_index = 80
	var overlay := menu.get_parent()
	if overlay != null:
		overlay.move_child(menu, overlay.get_child_count() - 1)

func skip_tutorial() -> void:
	if state == null:
		return
	Tutorial.finish(state)
	if view != null:
		view.refresh()
	_sync_tutorial()
	_flush_deferred_finds()
	_stamp_and_save()


func _sync_tutorial_after_pose() -> void:
	if capture:
		_sync_tutorial_capture_safe()
	else:
		_sync_tutorial()


func pose_tutorial(step_id: String) -> void:
	if state == null or catalog == null:
		return
	_hide_cards()
	if view != null:
		view.dismiss_upgrade_info()
	if menu != null:
		menu.visible = false
	Tutorial.reset_shot(state)
	_tutorial_pulse_key = ""
	Tutorial.prepare_new(state)
	var placed := false
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == step_id:
			state.tutorial_step = i
			placed = true
			break
	if not placed:
		state.tutorial_done = true
		state.lab_tutorial_done = true
		state.rebirth_tutorial_done = true
		if step_id.begins_with("lab"):
			state.lab_tutorial_done = false
			state.tutorial_mini = "lab"
			state.tutorial_focus = "anchor"
			state.fertilizer = LogMoney.larger(state.fertilizer, 200.0)
			state.coins = LogMoney.larger(state.coins, 200.0)
			state.tutorial_mini_step = 0 if step_id == "lab_open" else 1
		elif step_id.begins_with("rebirth"):
			state.rebirth_tutorial_done = false
			state.tutorial_mini = "rebirth"
			var eye_line: float = 20000000000.0
			if catalog != null and catalog.rules.has("rebirth"):
				eye_line = float(catalog.rules.rebirth.get("min_fertilizer", eye_line))
			state.run_fertilizer = LogMoney.larger(state.run_fertilizer, eye_line)
			state.tutorial_mini_step = 0 if step_id == "rebirth_open" else 1
	state.tutorial_setup = ""
	_apply_tutorial_setup()
	if step_id == "lab_research":
		_open_lab()
	elif step_id == "rebirth_stay":
		_open_rebirth()
	if view != null:
		view.refresh()
	_sync_tutorial_after_pose()


func pose_info_panel() -> void:
	if state == null or view == null:
		return
	_hide_cards()
	Tutorial.finish(state)
	if menu != null:
		menu.visible = false
	view.refresh()
	view.show_upgrade_info("faster_rot")


func pose_settings() -> void:
	if menu == null:
		return
	_hide_cards()
	if view != null:
		view.dismiss_upgrade_info()
	Tutorial.finish(state)
	menu.visible = true
	menu.show_tab("gameplay")
	_raise_pause()
	var help := menu.get_node_or_null("HowToCard")
	if help != null:
		help.visible = false
	if guide != null:
		guide.hide_mark()


func pose_how_to() -> void:
	if menu == null:
		return
	_hide_cards()
	if view != null:
		view.dismiss_upgrade_info()
	Tutorial.finish(state)
	menu.visible = true
	menu.show_tab("gameplay")
	_raise_pause()
	menu.open_help()
	if guide != null:
		guide.hide_mark()


func pose_bottom_nav() -> void:
	if state == null or view == null:
		return
	_hide_cards()
	view.dismiss_upgrade_info()
	Tutorial.finish(state)
	state.run_fertilizer = 0.0
	for system in Tutorial.SYSTEMS:
		Tutorial.ack_badge(state, system)
	if menu != null:
		menu.visible = false
	view.set_nav_selected("")
	view.refresh()
	_sync_tutorial()


func pose_gated_nav() -> void:
	if state == null or view == null or catalog == null:
		return
	_hide_cards()
	if menu != null:
		menu.visible = false
	view.dismiss_upgrade_info()
	if offer != null:
		offer.visible = false
	_offer_open = false
	Tutorial.reset_shot(state)
	state.tutorial_version = Tutorial.VERSION
	state.tutorial_done = true
	state.tutorial_step = 0
	state.tutorial_replay = false
	state.lab_tutorial_done = false
	state.rebirth_tutorial_done = false
	state.nav_force_locked = true
	state.grown = 0
	state.fertilizer = float(catalog.rules.starting_fertilizer)
	state.coins = float(catalog.rules.starting_coins)
	state.upgrade_levels = {}
	state.crew = {}
	view.set_nav_selected("")
	view.refresh()
	_sync_tutorial_after_pose()
	if guide != null:
		guide.hide_mark()


func pose_offline_welcome() -> void:
	if state == null:
		return
	_hide_cards()
	if menu != null:
		menu.visible = false
	if guide != null:
		guide.hide_mark()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_step = Tutorial.STEPS.size()
	state.lab_tutorial_done = true
	state.rebirth_tutorial_done = true
	_sync_tutorial_after_pose()
	if guide != null:
		guide.hide_mark()
	_show_away({
		"applied_seconds": 3600.0,
		"capped": false,
		"fertilizer": 12.0,
		"coins": 8.0,
		"cycles": 3,
	})


func pose_away_minutes() -> void:
	if state == null or away == null or away_body == null or away_card == null:
		return
	_hide_cards()
	if menu != null:
		menu.visible = false
	if guide != null:
		guide.hide_mark()
	Tutorial.finish(state)
	for system in Tutorial.SYSTEMS:
		Tutorial.ack_badge(state, system)
	if view != null:
		view.refresh()
	var format_name := "short" if settings == null else settings.number_format
	_fill_away_report({
		"applied_seconds": 480.0,
		"capped": false,
		"fertilizer": 8.0,
		"coins": 4.0,
		"cycles": 4,
	}, format_name)
	away.visible = true
	away.z_index = 85
	_present_dialog(away_card)


func _hide_cards() -> void:
	if crew_card != null:
		crew_card.visible = false
	if lab_card != null:
		lab_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	if away != null:
		away.visible = false
	if notice != null:
		notice.visible = false
	if find_row != null:
		find_row.visible = false
	if state != null:
		state.pending_finds = PackedStringArray()


## Spend-confirm modal for proof shots (icon + effect line; cost is in the effect string).
func pose_spend_confirm() -> void:
	if state == null or catalog == null or view == null or settings == null:
		return
	_hide_cards()
	if menu != null:
		menu.visible = false
	if guide != null:
		guide.hide_mark()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	if away != null:
		away.visible = false
	if confirm != null:
		confirm.visible = false
	settings.confirm_large_spend = true
	settings.large_spend_threshold = 1.0
	state.fertilizer = 1.0e15
	state.coins = 1.0e15
	state.upgrade_levels.erase("faster_rot")
	view.refresh()
	_sync_tutorial_after_pose()
	_on_buy("faster_rot")


## Max-batch spend confirm for PT8-7 proof shots (long Buy N copy + full wallet).
func pose_shop_batch_5x_no_confirm() -> void:
	if state == null or catalog == null or view == null or settings == null:
		return
	_hide_cards()
	if menu != null:
		menu.visible = false
	if guide != null:
		guide.hide_mark()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	if away != null:
		away.visible = false
	if confirm != null:
		confirm.visible = false
	settings.confirm_large_spend = true
	settings.large_spend_threshold = 1000.0
	state.fertilizer = 1.0e15
	state.coins = 1.0e15
	state.upgrade_levels.erase("faster_rot")
	var batch := view.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 1
		batch.item_selected.emit(1)
	view.refresh()
	_sync_tutorial_after_pose()
	var buy := view.find_child("Buy_faster_rot", true, false) as Button
	if buy != null:
		buy.pressed.emit()


func pose_shop_max_confirm_off() -> void:
	if state == null or catalog == null or view == null or settings == null:
		return
	_hide_cards()
	if menu != null:
		menu.visible = false
	if guide != null:
		guide.hide_mark()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	if away != null:
		away.visible = false
	if confirm != null:
		confirm.visible = false
	settings.confirm_large_spend = false
	state.fertilizer = 1.0e15
	state.coins = 1.0e15
	state.upgrade_levels.erase("faster_rot")
	var batch := view.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 4
		batch.item_selected.emit(4)
	view.refresh()
	_sync_tutorial_after_pose()
	var buy := view.find_child("Buy_faster_rot", true, false) as Button
	if buy != null:
		buy.pressed.emit()


func pose_shop_max_batch_button() -> void:
	if state == null or catalog == null or view == null or settings == null:
		return
	_hide_cards()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	if confirm != null:
		confirm.visible = false
	settings.shop_batch_index = 4
	state.fertilizer = 5000.0
	state.coins = 5000.0
	state.upgrade_levels.erase("faster_rot")
	_apply_shop_batch_from_view()
	view.refresh()
	_sync_tutorial_after_pose()


func pose_shop_unaffordable_max() -> void:
	if state == null or catalog == null or view == null or settings == null:
		return
	_hide_cards()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	if confirm != null:
		confirm.visible = false
	settings.shop_batch_index = 4
	settings.hold_to_confirm = false
	state.fertilizer = 0.5
	state.coins = 0.0
	state.upgrade_levels.erase("faster_rot")
	_apply_shop_batch_from_view()
	view.refresh()
	_sync_tutorial_after_pose()


func pose_shop_unaffordable_1x() -> void:
	if state == null or catalog == null or view == null or settings == null:
		return
	_hide_cards()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	if confirm != null:
		confirm.visible = false
	settings.shop_batch_index = 0
	settings.hold_to_confirm = false
	state.fertilizer = 0.5
	state.coins = 0.0
	state.upgrade_levels.erase("faster_rot")
	_apply_shop_batch_from_view()
	view.refresh()
	_sync_tutorial_after_pose()


func pose_shop_long_max_label() -> void:
	if state == null or catalog == null or view == null or settings == null:
		return
	_hide_cards()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	if confirm != null:
		confirm.visible = false
	settings.shop_batch_index = 4
	settings.hold_to_confirm = false
	state.fertilizer = 9.5e8
	state.upgrade_levels.erase("faster_rot")
	_apply_shop_batch_from_view()
	view.refresh()
	_sync_tutorial_after_pose()


func pose_upgrade_farm_confirm_cancelled() -> void:
	if state == null or catalog == null or view == null:
		return
	_hide_cards()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	state.farm_tier_index = 0
	state.farm_value = CropLadder.upgrade_goal(1)
	state.fertilizer = 900.0
	state.coins = 1100.0
	view.refresh()
	_sync_tutorial_after_pose()
	_on_upgrade_farm()


func pose_rebirth_confirm_cancelled() -> void:
	if state == null or catalog == null or view == null or rebirth_card == null:
		return
	_hide_cards()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	state.run_fertilizer = LogMoney.parse(2.5e10)
	view.refresh()
	_open_rebirth()
	_on_rebirth_now_requested()


func pose_upgrade_farm_confirm_find_mid() -> void:
	if state == null or catalog == null or view == null:
		return
	_hide_cards()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.unlocked["specs"] = true
	state.pending_finds = PackedStringArray(["specs"])
	state.farm_tier_index = 0
	state.farm_value = CropLadder.upgrade_goal(1)
	state.fertilizer = 900.0
	state.coins = 1100.0
	view.refresh()
	_sync_tutorial_after_pose()
	_on_upgrade_farm()


func pose_upgrade_farm_confirm_find_open() -> void:
	if state == null or catalog == null or view == null:
		return
	_hide_cards()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.unlocked["specs"] = true
	state.pending_finds = PackedStringArray(["specs"])
	_present_finds()
	state.farm_tier_index = 0
	state.farm_value = CropLadder.upgrade_goal(1)
	state.fertilizer = 900.0
	state.coins = 1100.0
	view.refresh()
	_sync_tutorial_after_pose()
	_on_upgrade_farm()


func pose_upgrade_farm_confirm_find_closed() -> void:
	if state == null or catalog == null:
		return
	pose_upgrade_farm_confirm_find_open()
	_on_confirm_no()


func _apply_shop_batch_from_view() -> void:
	var batch := view.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null and settings != null:
		batch.selected = clampi(settings.shop_batch_index, 0, 4)
		batch.item_selected.emit(batch.selected)


func pose_shop_mixed_price_rows() -> void:
	if state == null or catalog == null or view == null:
		return
	_hide_cards()
	if menu != null:
		menu.visible = false
	if guide != null:
		guide.hide_mark()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	if away != null:
		away.visible = false
	if confirm != null:
		confirm.visible = false
	state.coins = 200.0
	state.fertilizer = 1.0e6
	state.upgrade_levels["faster_rot"] = 68
	state.upgrade_levels["longer_nap"] = 8
	view.refresh()
	_sync_tutorial_after_pose()


func pose_spend_confirm_max() -> void:
	if state == null or catalog == null or view == null or settings == null:
		return
	_hide_cards()
	if menu != null:
		menu.visible = false
	if guide != null:
		guide.hide_mark()
	Tutorial.reset_shot(state)
	state.tutorial_done = true
	state.tutorial_mini = ""
	if away != null:
		away.visible = false
	if confirm != null:
		confirm.visible = false
	settings.confirm_large_spend = true
	settings.large_spend_threshold = 0.01
	state.fertilizer = 1.0e15
	state.coins = 1.0e15
	state.upgrade_levels.erase("faster_rot")
	var batch := view.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 4
		batch.item_selected.emit(4)
	view.refresh()
	_sync_tutorial_after_pose()
	_on_buy("faster_rot", 0, true)


func pose_ready_crop() -> void:
	if catalog == null or state == null or state.plots.is_empty() or view == null:
		return
	var plot: Dictionary = state.plots[0]
	plot["elapsed"] = Farm.grow_duration(catalog, state, str(plot.get("crop_id", "")))
	state.plots[0] = plot
	view.refresh()

func pose_crew() -> void:
	_open_crew()


func pose_lab() -> void:
	_open_lab()


func pose_rebirth() -> void:
	_open_rebirth()

func _set_nav(which: String) -> void:
	if view != null:
		view.set_nav_selected(which)


func _tutorial_ctx() -> Dictionary:
	return {
		"crew_open": crew_card != null and crew_card.visible,
		"results_open": false,
		"lab_open": lab_card != null and lab_card.visible,
		"rebirth_open": rebirth_card != null and rebirth_card.visible,
	}


func _sync_tutorial_capture_safe() -> void:
	_sync_tutorial_impl(not capture)


func _sync_tutorial() -> void:
	_sync_tutorial_impl(true)


func _sync_tutorial_impl(run_tutorial_automation: bool) -> void:
	if guide == null or state == null or catalog == null:
		_try_show_pending_away()
		return
	if away != null and away.visible:
		guide.hide_mark()
		guide.visible = false
		return
	_sync_offer()
	if _screen != "farm":
		guide.hide_mark()
		_try_show_pending_away()
		return
	if not _pending_away.is_empty():
		_try_show_pending_away()
		if away != null and away.visible:
			guide.hide_mark()
			return
	var step_peek := Tutorial.current(state)
	# tutorial_play rebirth_preview: collection leaves CrewCard open and blocks coach until nav target is uncovered.
	if not step_peek.is_empty():
		var peek_target_name := Tutorial.target_for(state, _tutorial_ctx())
		_uncover(_find_tutorial_target(peek_target_name))
	_sync_rebirth_action_row()
	if _farm_modal_open() and not _rebirth_coach_keeps_card():
		guide.hide_mark()
		_try_show_pending_away()
		return
	if state.tutorial_offer:
		guide.hide_mark()
		_try_show_pending_away()
		return
	Tutorial.sync_sim_hold(state)
	if not Farm.sim_hold(state):
		_tutorial_pulse_key = ""
	_watch_harvest()
	_apply_tutorial_setup()
	var step := Tutorial.current(state)
	if not step.is_empty() and str(step.get("id", "")) == "buy_upgrade":
		if not Farm.can_buy(catalog, state, "super_fertilizer"):
			_grant_cost("super_fertilizer")
	if run_tutorial_automation and Tutorial.automation_allowed(state):
		Tutorial.consider_mini(catalog, state)
	if step.is_empty():
		if rebirth_card != null:
			rebirth_card.set_coach_actions_visible(true)
		guide.hide_mark()
		_try_show_pending_away()
		return
	var target_name := Tutorial.target_for(state, _tutorial_ctx())
	var target := _find_tutorial_target(target_name)
	_uncover(target)
	if view != null and target != null:
		view.reveal_tutorial_target(target)
	var where := Tutorial.progress(state)
	if view != null:
		guide.set_nav_dock_rect(view.get_nav_dock_global_rect())
	guide.follow(step, where.x, where.y, Tutorial.skip_allowed(state), target)
	_sync_rebirth_action_row()
	_try_show_pending_away()


func _uncover(target: Control) -> void:
	for card in [crew_card, lab_card, rebirth_card]:
		if card == null or not card.visible:
			continue
		if target != null and (target == card or card.is_ancestor_of(target)):
			continue
		card.visible = false


func _find_tutorial_target(target_name: String) -> Control:
	if target_name == "":
		return null
	var node := find_child(target_name, true, false) as Control
	if node != null:
		return node
	if target_name.begins_with("JobPlus_harvest"):
		for child in find_children("JobPlus_harvest_*", "Button", true, false):
			return child as Control
	return null


func _tutorial_pulse_step_sim() -> void:
	if state == null or catalog == null:
		return
	var key := Tutorial.pulse_key(state)
	if key == "" or key == _tutorial_pulse_key:
		return
	_tutorial_pulse_key = key
	Tutorial.pulse_step_sim(catalog, state)
	_note_wallet_gain()


func _watch_harvest() -> void:
	var step := Tutorial.current(state)
	var id := str(step.get("id", ""))
	if id == _harvest_step:
		return
	_harvest_step = id
	_harvest_baseline = Workers.count(state, "harvest")


func _apply_tutorial_setup() -> void:
	var setup := Tutorial.take_setup(state)
	if setup == "":
		return
	match setup:
		"speed_crop":
			_ripen_plots(false)
		"speed_all":
			_ripen_plots(true)
		"grant_upgrade":
			_grant_cost("super_fertilizer")
		"grant_plot":
			_grant_cost("extra_plot")
		"grant_research":
			_grant_research()


func _speed_plots(all_plots: bool) -> void:
	if state.plots.is_empty():
		return
	var last := state.plots.size() if all_plots else 1
	for i in last:
		var plot: Dictionary = state.plots[i]
		var grow := Farm.grow_duration(catalog, state, str(plot.get("crop_id", "")))
		plot["elapsed"] = maxf(0.0, grow - 1.2)
		state.plots[i] = plot


func _ripen_plots(all_plots: bool) -> void:
	if state.plots.is_empty():
		return
	var last := state.plots.size() if all_plots else 1
	for i in last:
		var plot: Dictionary = state.plots[i]
		var grow := Farm.grow_duration(catalog, state, str(plot.get("crop_id", "")))
		plot["elapsed"] = grow
		state.plots[i] = plot


func _grant_cost(id: String) -> void:
	var price := Farm.cost(catalog, state, id)
	if price < 0.0:
		return
	var upgrade: Dictionary = catalog.upgrades[id]
	if str(upgrade.get("currency", "")) == "fertilizer":
		state.fertilizer = LogMoney.larger(state.fertilizer, price)
	else:
		state.coins = LogMoney.larger(state.coins, price)

func _grant_research() -> void:
	var recipe_id := state.tutorial_focus
	if recipe_id == "" or not catalog.mutations.has(recipe_id):
		return
	var recipe: Dictionary = catalog.mutations[recipe_id]
	state.fertilizer = LogMoney.larger(state.fertilizer, float(recipe.get("fertilizer", 0)))
	state.coins = LogMoney.larger(state.coins, float(recipe.get("coins", 0)))


func _note_wallet_gain() -> void:
	if state == null:
		return
	if _wallet_baseline == null:
		_wallet_baseline = LogMoney.parse(state.fertilizer)
		return
	if LogMoney.parse(state.fertilizer).gt(LogMoney.parse(_wallet_baseline).add(0.0001)):
		if Tutorial.automation_allowed(state) or str(Tutorial.current(state).get("event", "")) == "wallet_updated":
			_note_tutorial("wallet_updated")
	_wallet_baseline = LogMoney.larger(_wallet_baseline, state.fertilizer)


func _tutorial_allows(event_name: String) -> bool:
	if state == null or not Tutorial.active(state):
		return true
	return str(Tutorial.current(state).get("event", "")) == event_name


func _tutorial_skips_destructive_confirm() -> bool:
	if state == null or state.tutorial_done:
		return false
	return Tutorial.active(state)


func _confirm_dialog_open() -> bool:
	return (
		confirm_card != null
		and confirm_card.visible
		and confirm != null
		and confirm.visible
		and pending_confirm_action != ""
	)


func _clear_confirm_dialog() -> void:
	if confirm != null:
		confirm.visible = false
	if confirm_card != null:
		confirm_card.visible = false
		_reset_confirm_card_size()
	pending_buy_qty = 1
	pending_confirm_action = ""


func _reset_confirm_card_size() -> void:
	if confirm_card == null:
		return
	var w := confirm_card.custom_minimum_size.x
	if w < 1.0:
		w = ShellLayout.reading_width(_font_px())
	confirm_card.custom_minimum_size = Vector2(w, 0.0)
	confirm_card.size = Vector2(w, 0.0)
	confirm_card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	confirm_card.remove_meta("confirm_reflow_queued")


func _set_confirm_visible(on: bool) -> void:
	if confirm != null:
		confirm.visible = on
	if confirm_card != null:
		confirm_card.visible = on


func _shell_viewport_rect() -> Rect2:
	if size.x >= 1.0 and size.y >= 1.0:
		return Rect2(Vector2.ZERO, size)
	if not is_inside_tree():
		return Rect2(Vector2.ZERO, Vector2(1280, 720))
	var viewport := get_viewport()
	if viewport == null:
		return Rect2(Vector2.ZERO, Vector2(1280, 720))
	return viewport.get_visible_rect()


func confirm_layout_area() -> Rect2:
	var vp := _shell_viewport_rect()
	if view == null:
		return vp
	var shop := view.find_child("ShopScroll", true, false) as Control
	if shop == null:
		return vp
	shop.force_update_transform()
	var shop_left := shop.get_global_rect().position.x
	shop_left = clampf(shop_left, vp.position.x, vp.position.x + vp.size.x)
	var farm_w := shop_left - vp.position.x
	if farm_w < vp.size.x * 0.45:
		return vp
	return Rect2(vp.position, Vector2(maxf(320.0, farm_w), vp.size.y))


func _enqueue_deferred_find(role_id: String) -> void:
	var id := str(role_id)
	if id == "" or _deferred_finds.has(id):
		return
	_deferred_finds.append(id)


func _park_visible_notice_for_confirm() -> void:
	if notice == null or not notice.visible:
		return
	if find_row != null and find_row.visible and state != null:
		var id := str(state.collection_focus)
		if id == "" and state.pending_finds.size() > 0:
			id = str(state.pending_finds[0])
		if id != "":
			_enqueue_deferred_find(id)
	elif notice_body != null and notice_body.visible:
		var line := str(notice_body.text)
		if line != "":
			_deferred_notice_text = line
	notice.visible = false
	if notice_card != null:
		notice_card.visible = false
		notice_card.custom_minimum_size.y = 0.0
		notice_card.size.y = 0.0


func _drain_deferred_modals() -> void:
	_flush_deferred_finds()
	if _deferred_notice_text != "":
		var line := _deferred_notice_text
		_deferred_notice_text = ""
		_show_notice(line)


func _restore_shell_after_confirm_cancel(action: String) -> void:
	if action == "rebirth" and rebirth_card != null:
		rebirth_card.visible = true
	if action == "quit" and _quit_confirm_from_settings and menu != null:
		menu.visible = true
		menu.set_pause_context("farm" if _screen == "farm" else "title")
		menu.show_tab(menu.tab)
		_raise_pause()
		_reveal_settings()
	_quit_confirm_from_settings = false


func _note_tutorial(event_name: String) -> void:
	if state == null:
		return
	if Tutorial.on_event(state, event_name):
		_stamp_and_save()


func _on_tutorial_back() -> void:
	if state == null:
		return
	Tutorial.back(state)
	_stamp_and_save()


func _on_tutorial_skip() -> void:
	if state == null:
		return
	if Tutorial.skip(state):
		if view != null:
			view.refresh()
		_sync_tutorial()
		_flush_deferred_finds()
		_stamp_and_save()


func _on_tutorial_ack() -> void:
	if state == null:
		return
	if Tutorial.on_event(state, "acknowledge"):
		_stamp_and_save()
	_sync_tutorial()


func _on_tutorial_fallback() -> void:
	if state == null:
		return
	var step := Tutorial.current(state)
	if step.is_empty():
		return
	_note_tutorial(str(step.get("event", "")))


func _on_replay_tutorial() -> void:
	if state == null:
		return
	Tutorial.replay(state)
	if menu != null:
		menu.visible = false
	_stamp_and_save()


func _on_crew_changed() -> void:
	var harvest := Workers.count(state, "harvest")
	if harvest > _harvest_baseline:
		_note_tutorial("crew_assigned")
	_harvest_baseline = harvest
	_stamp_and_save()
	if view != null:
		view.refresh()


func _on_lab_changed() -> void:
	_on_crew_changed()
	_note_tutorial("researched")

func _open_crew() -> void:
	if crew_card == null or catalog == null or state == null:
		return
	if lab_card != null:
		lab_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	crew_card.open(catalog, state, settings)
	_set_nav("collection")
	_cue(SoundTable.PANEL)
	Tutorial.ack_badge(state, "collection")
	_note_tutorial("collection_opened")


func _open_rebirth() -> void:
	if rebirth_card == null or catalog == null or state == null:
		return
	if crew_card != null:
		crew_card.visible = false
	if lab_card != null:
		lab_card.visible = false
	rebirth_card.open(catalog, state, settings)
	_set_nav("rebirth")
	_cue(SoundTable.PANEL)
	Tutorial.ack_badge(state, "rebirth")
	_note_tutorial("rebirth_opened")


func _open_lab() -> void:
	if lab_card == null or catalog == null or state == null:
		return
	if not Tutorial.lab_unlocked(state):
		view.set_status("The lab opens after your first rebirth.")
		return
	if crew_card != null:
		crew_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	lab_card.open(catalog, state, settings)
	_cue(SoundTable.PANEL)
	Tutorial.ack_badge(state, "lab")
	_note_tutorial("lab_opened")

func _on_collect(index: int) -> void:
	if not Farm.is_ready(catalog, state, index):
		if Farm.tap_nudge_grow(catalog, state, index):
			view.set_status("Cannonball tap: the mound jumps ahead.")
			view.refresh()
			_stamp_and_save()
			return
		view.set_status("Still cooking. The dirt is not rushed.")
		return
	if str(Tutorial.current(state).get("event", "")) == "plot_ripe":
		_note_tutorial_plot_ripe()
		view.refresh()
		_stamp_and_save()
		return
	var result := Farm.collect_plot(catalog, state, index)
	if not bool(result.ok):
		if Farm.tap_nudge_grow(catalog, state, index):
			view.set_status("Cannonball tap: the mound jumps ahead.")
			view.refresh()
			_stamp_and_save()
			return
		view.set_status("Still cooking. The dirt is not rushed.")
		return
	view.show_scoop([{
		"index": index,
		"fertilizer": float(result.fertilizer),
		"coins": float(result.coins),
		"crop_id": str(result.crop_id),
	}], settings)
	_cue(SoundTable.HARVEST)
	view.set_status("Harvested a %s." % str(catalog.crops[str(result.crop_id)].name))
	view.refresh()
	_note_wallet_gain()
	_stamp_and_save()


func _note_tutorial_plot_ripe() -> void:
	_note_tutorial("plot_ripe")


func _on_upgrade_farm() -> void:
	if catalog == null or state == null or view == null:
		return
	if not Farm.can_upgrade_farm(catalog, state):
		view.set_status("The field is not ready for the next spud.")
		return
	if _tutorial_skips_destructive_confirm():
		_commit_upgrade_farm()
		return
	_show_upgrade_farm_confirm()


func _show_upgrade_farm_confirm() -> void:
	var next_name := Farm.next_farm_name(catalog, state)
	if next_name == "":
		next_name = "the next spud"
	pending_confirm_action = "upgrade_farm"
	var path := UpgradeConfirm.icon_path(Farm.field_crop_id(catalog, state))
	var tex: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	confirm_body.text = "Upgrade farm to %s?" % next_name
	confirm_icon.texture = tex
	confirm_icon.visible = tex != null
	if confirm_icon_row != null:
		confirm_icon_row.visible = tex != null
	var fmt := "short" if settings == null else settings.number_format
	var coins_fmt := BigNumber.format_shop(LogMoney.parse(state.coins).to_float(), fmt)
	confirm_detail.text = (
		"Harvests pay about 5× more. "
		+ "Coins %s reset and plots clear. Shop upgrades and your collection stay." % coins_fmt
	)
	confirm_cost.visible = false
	_set_confirm_actions("Keep it", "Upgrade farm", true)
	_park_visible_notice_for_confirm()
	_set_confirm_visible(true)
	_present_dialog(confirm_card)


func _commit_upgrade_farm() -> void:
	if catalog == null or state == null or view == null:
		return
	var from_band := CropLadder.band(CropLadder.crop_id_for(state.farm_tier_index))
	var result := Farm.upgrade_farm(catalog, state)
	if not bool(result.get("ok", false)):
		view.set_status("The field is not ready for the next spud.")
		return
	var to_band := CropLadder.band(CropLadder.crop_id_for(state.farm_tier_index))
	view.refresh()
	if from_band != to_band:
		TierFrame.play_band_cross_sparkle(view, CropLadder.crop_id_for(state.farm_tier_index), GameSettings.allows_motion(settings))
	_stamp_and_save()
	view.set_status("The field is now %s." % str(result.get("name", "")))


func _on_rebirth_now_requested() -> void:
	if catalog == null or state == null or rebirth_card == null:
		return
	if _tutorial_skips_destructive_confirm():
		rebirth_card.perform_rebirth()
		return
	var gain := Rebirth.preview(catalog, state)
	if gain < 1:
		return
	pending_confirm_action = "rebirth"
	if rebirth_card != null:
		rebirth_card.visible = false
	var word := "eye" if gain == 1 else "eyes"
	var fmt := "short" if settings == null else settings.number_format
	var run_fertilizer_fmt := BigNumber.format(LogMoney.parse(state.run_fertilizer).to_float(), fmt)
	var coins_fmt := BigNumber.format_shop(LogMoney.parse(state.coins).to_float(), fmt)
	var wallet_fertilizer_fmt := BigNumber.format(LogMoney.parse(state.fertilizer).to_float(), fmt)
	var starter_fertilizer := float(catalog.rules.starting_fertilizer) + Rebirth.effect_total(catalog, state, "start_fertilizer")
	var wallet_after_fmt := BigNumber.format(maxf(0.0, starter_fertilizer), fmt)
	var total_eyes := state.eyes + gain
	confirm_body.text = "Rebirth now?"
	confirm_icon.visible = false
	confirm_icon.texture = null
	if confirm_icon_row != null:
		confirm_icon_row.visible = false
	var eye_gain := "+%d %s (you'll have %d)." % [gain, word, total_eyes]
	confirm_detail.text = (
		"%s You lose %s run fertilizer, %s fertilizer and %s coins.%s"
		% [eye_gain, run_fertilizer_fmt, wallet_fertilizer_fmt, coins_fmt, RebirthCopy.confirm_loss_suffix()]
	)
	confirm_cost.visible = false
	_set_confirm_actions("Keep it", "Rebirth now", true)
	_suppress_farm_modals_for_confirm()
	_set_confirm_visible(true)
	_present_dialog(confirm_card)


func _on_buy(id: String, quantity: int = 1, max_buy: bool = false) -> void:
	var quote := Farm.quote_batch(catalog, state, id, 0 if max_buy else maxi(1, quantity), max_buy)
	if int(quote.get("quantity", 0)) < 1:
		view.set_status("That costs more than the dirt has coughed up.")
		return
	var qty := int(quote.quantity)
	pending_buy_qty = qty
	_commit_buy(id)


func _commit_buy(id: String) -> void:
	var before := Farm.level(state, id)
	var qty := maxi(1, pending_buy_qty)
	var result := Farm.buy_batch(catalog, state, id, qty, false)
	pending_buy_qty = 1
	if not bool(result.ok):
		view.set_status("That costs more than the dirt has coughed up.")
		return
	_cue(SoundTable.BUY)
	var bought := int(result.get("quantity", 1))
	var after := Farm.level(state, id)
	view.punch_wallet()
	if view.has_method("pulse_shop_upgrade"):
		view.pulse_shop_upgrade(id, after)
	if bought <= 1:
		view.set_status("%s is now level %d." % [str(catalog.upgrades[id].name), after])
	else:
		view.set_status("%s bought %d levels (now %d)." % [str(catalog.upgrades[id].name), bought, after])
	_stamp_and_save()
	_note_tutorial("bought_plot" if id == "extra_plot" else "bought_upgrade")


func _stamp_and_save() -> void:
	if state == null or capture:
		return
	Tutorial.sync_sim_hold(state)
	state.saved_at = int(Time.get_unix_time_from_system())
	SaveGame.write(state)


func _on_settings_changed() -> void:
	SettingsApply.apply_audio(settings, focused)
	SettingsApply.apply_binds(settings)
	SettingsApply.apply_display(settings, get_window())
	_apply_theme()
	_apply_ui_scale()
	_sync_autosave_timer()
	if not capture:
		GameSettings.save_to(settings)
	_snap_press()
	view.refresh()


func _toggle_save_transfer() -> void:
	if save_transfer_popup == null:
		return
	if save_transfer_popup.visible:
		save_transfer_popup.visible = false
		if save_transfer_card != null:
			save_transfer_card.visible = false
		return
	if _blocks_away_queue() and away != null and away.visible:
		return
	_refresh_save_transfer_export()
	if save_transfer_status != null:
		save_transfer_status.text = ""
	save_transfer_popup.visible = true
	save_transfer_card.visible = true
	_present_dialog(save_transfer_card)
	_raise_pause()


func _show_save_recovery_notice() -> void:
	_show_notice("Your save was restored from a backup.")


func _apply_imported_save(imported: FarmState) -> void:
	if imported == null or state == null:
		return
	SaveGame.write(state)
	state = imported
	state.saved_at = int(Time.get_unix_time_from_system())
	SaveGame.write(state)
	_refresh_save_transfer_export()
	if view != null:
		view.refresh()


func _on_quit_requested() -> void:
	_quit_confirm_from_settings = menu != null and menu.visible
	if menu != null:
		menu.visible = false
	pending_confirm_action = "quit"
	confirm_body.text = "Quit Spudle?"
	confirm_detail.text = "Progress is saved."
	confirm_icon.visible = false
	if confirm_icon_row != null:
		confirm_icon_row.visible = false
	confirm_cost.visible = false
	_set_confirm_actions("No", "Yes", false)
	_set_confirm_visible(true)
	_present_dialog(confirm_card)


func _toggle_settings() -> void:
	menu.visible = not menu.visible
	if save_transfer_popup != null:
		save_transfer_popup.visible = false
	if menu.visible:
		menu.set_pause_context("farm" if _screen == "farm" else "title")
		menu.show_tab(menu.tab)
		_raise_pause()
		_reveal_settings()
	else:
		call_deferred("_try_show_pending_away")
		call_deferred("_sync_tutorial")


func _apply_ui_scale() -> void:
	if settings == null or not is_inside_tree():
		return
	var s := DisplayScale.snap_ui_scale(settings.ui_scale)
	DisplayScale.configure_ui_scale_host(ui_host, s, _shell_viewport_rect().size)
	if title != null:
		title.set_ui_scale(s)
	if view != null:
		view.set_ui_scale(s)


func _apply_theme() -> void:
	var px := DisplayScale.font_size(settings.text_size, DisplayServer.screen_get_scale())
	var next := ShellTheme.build(px)
	self.theme = next
	for node in [
		title,
		view,
		menu,
		crew_card,
		lab_card,
		rebirth_card,
		away,
		confirm,
		notice,
		confirm_card,
		notice_card,
		away_card,
		offer_card,
		save_transfer_popup,
		save_transfer_card,
	]:
		if node != null:
			node.theme = next


static func away_time_label(applied_seconds: float) -> String:
	if applied_seconds < 1.0:
		return "No away time counted."
	var minutes := int(floor(applied_seconds / 60.0))
	if minutes < 1:
		return "Away under 1 min."
	return "Away %d min" % minutes


static func away_body_text(report: Dictionary, number_format: String, offline_cap_label: String = "") -> String:
	var lines: PackedStringArray = []
	if offline_cap_label != "":
		lines.append(offline_cap_label)
	var cap_note := ""
	if bool(report.get("capped", false)):
		cap_note = " The nap hit its cap."
	lines.append("%s%s" % [away_time_label(float(report.get("applied_seconds", 0.0))), cap_note])
	lines.append("Fertilizer +%s" % BigNumber.format(float(report.get("fertilizer", 0.0)), number_format))
	lines.append("Coins +%s" % BigNumber.format(float(report.get("coins", 0.0)), number_format))
	lines.append("Harvests %s" % str(report.get("cycles", 0)))
	return "\n".join(lines)


static func _away_row_value(report: Dictionary, key: String, number_format: String) -> String:
	match key:
		"fertilizer":
			return "+%s" % BigNumber.format(float(report.get("fertilizer", 0.0)), number_format)
		"coins":
			return "+%s" % BigNumber.format(float(report.get("coins", 0.0)), number_format)
		"harvests":
			return str(report.get("cycles", 0))
	return ""


func _fill_away_report(report: Dictionary, number_format: String, offline_cap_label: String = "") -> void:
	if away_headline == null or away_body == null:
		return
	if away_cap_line != null:
		away_cap_line.text = offline_cap_label
		away_cap_line.visible = offline_cap_label != ""
	var cap_note := ""
	if bool(report.get("capped", false)):
		cap_note = " The nap hit its cap."
	away_headline.text = "%s%s" % [away_time_label(float(report.get("applied_seconds", 0.0))), cap_note]
	if away_value_fertilizer != null:
		away_value_fertilizer.text = _away_row_value(report, "fertilizer", number_format)
	if away_value_coins != null:
		away_value_coins.text = _away_row_value(report, "coins", number_format)
	if away_value_harvests != null:
		away_value_harvests.text = _away_row_value(report, "harvests", number_format)


func _make_away_reward_row(icon_path: String, label_text: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = load(icon_path) as Texture2D
	row.add_child(icon)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.style_body(label, 16, false)
	row.add_child(label)
	var value := Label.new()
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.style_body(value, 16, false)
	row.add_child(value)
	away_body.add_child(row)
	return value


func _show_away(report: Dictionary) -> void:
	if capture or OS.get_environment("SPUD_PROOF") == "1":
		return
	if _screen != "farm":
		_pending_away = report
		return
	if _blocks_away_queue():
		_pending_away = report
		return
	_present_away_report(report)


func _try_show_pending_away() -> void:
	if _pending_away.is_empty() or capture or OS.get_environment("SPUD_PROOF") == "1":
		return
	if _screen != "farm" or _blocks_away_queue():
		return
	var report := _pending_away
	_pending_away = {}
	_present_away_report(report)


func _present_away_report(report: Dictionary) -> void:
	if away == null or away_body == null or away_card == null:
		return
	var format_name := "short" if settings == null else settings.number_format
	var cap_copy := ""
	if catalog != null and state != null:
		cap_copy = Farm.offline_cap_label(catalog, state)
	_fill_away_report(report, format_name, cap_copy)
	if guide != null:
		guide.hide_mark()
		guide.visible = false
	away.visible = true
	away_card.visible = true
	_present_dialog(away_card)


func _build_away(overlay: Node) -> void:
	away = _dimmer("AwayPopup")
	away.z_index = 84
	overlay.add_child(away)
	away_card = _dialog_card()
	away_card.name = "AwayCard"
	away_card.z_index = 85
	away_card.visible = false
	overlay.add_child(away_card)
	var box := _dialog_box(away_card)
	var title := Label.new()
	title.name = "AwayTitle"
	title.text = "While you were away"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.clip_text = false
	ShellTheme.style_panel_header(title)
	box.add_child(title)
	away_cap_line = Label.new()
	away_cap_line.name = "AwayCapLine"
	away_cap_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	away_cap_line.clip_text = false
	away_cap_line.visible = false
	ShellTheme.style_body(away_cap_line, ShellTheme.BODY_SM, false, Color("b3a18c"))
	box.add_child(away_cap_line)
	away_headline = Label.new()
	away_headline.name = "AwayHeadline"
	away_headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	away_headline.clip_text = false
	ShellTheme.style_sized(away_headline, ShellTheme.BODY_LG, Color("f8efda"), true)
	box.add_child(away_headline)
	away_body = VBoxContainer.new()
	away_body.name = "AwayBody"
	away_body.add_theme_constant_override("separation", 8)
	box.add_child(away_body)
	away_value_fertilizer = _make_away_reward_row(
		"res://assets/ui/icons/glyph_fertilizer.png",
		"Fertilizer"
	)
	away_value_coins = _make_away_reward_row("res://assets/ui/icons/glyph_coin.png", "Coins")
	away_value_harvests = _make_away_reward_row("res://assets/ui/icons/glyph_sprout.png", "Harvests")
	var dismiss := Button.new()
	dismiss.name = "AwayDismiss"
	ShellTheme.paint(dismiss, "secondary", "Back to farm")
	dismiss.pressed.connect(_on_away_dismiss)
	box.add_child(dismiss)


func _build_save_transfer(overlay: Node) -> void:
	save_transfer_popup = _dimmer("SaveTransferPanel")
	save_transfer_popup.z_index = 82
	overlay.add_child(save_transfer_popup)
	save_transfer_card = _dialog_card()
	save_transfer_card.name = "SaveTransferCard"
	save_transfer_card.z_index = 83
	save_transfer_card.visible = false
	overlay.add_child(save_transfer_card)
	var box := _dialog_box(save_transfer_card)
	var title := Label.new()
	title.name = "SaveTransferTitle"
	title.text = "Copy or restore save"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ShellTheme.style_panel_header(title)
	box.add_child(title)
	var hint := Label.new()
	hint.name = "SaveTransferHint"
	hint.text = "Export copies a checksummed string. Import replaces this save after backing up the current file."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	save_export_field = LineEdit.new()
	save_export_field.name = "SaveExportField"
	save_export_field.placeholder_text = "Paste save string to import"
	save_export_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(save_export_field)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var copy_btn := Button.new()
	copy_btn.name = "SaveCopyButton"
	ShellTheme.paint(copy_btn, "primary", "Copy export")
	copy_btn.pressed.connect(_on_save_transfer_copy)
	row.add_child(copy_btn)
	var import_btn := Button.new()
	import_btn.name = "SaveImportButton"
	ShellTheme.paint(import_btn, "secondary", "Import paste")
	import_btn.pressed.connect(_on_save_transfer_import)
	row.add_child(import_btn)
	var close := Button.new()
	close.name = "SaveTransferClose"
	ShellTheme.paint(close, "secondary", "Close")
	close.pressed.connect(_on_save_transfer_close)
	box.add_child(close)
	save_transfer_status = Label.new()
	save_transfer_status.name = "SaveTransferStatus"
	save_transfer_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(save_transfer_status)


func _refresh_save_transfer_export() -> void:
	if save_export_field == null or state == null:
		return
	save_export_field.text = SaveCodec.export_string(state)


func _on_save_transfer_copy() -> void:
	_refresh_save_transfer_export()
	if save_export_field != null:
		DisplayServer.clipboard_set(save_export_field.text)
	if save_transfer_status != null:
		save_transfer_status.text = "Export copied to clipboard."


func _on_save_transfer_import() -> void:
	if catalog == null or save_export_field == null:
		return
	var result := SaveCodec.import_string(catalog, save_export_field.text)
	if not bool(result.ok):
		if save_transfer_status != null:
			save_transfer_status.text = str(result.error)
		return
	_pending_import_state = result.state
	pending_confirm_action = "save_import"
	confirm_body.text = "Replace your current farm? It will be kept as a backup."
	confirm_icon.visible = false
	if confirm_icon_row != null:
		confirm_icon_row.visible = false
	confirm_detail.visible = false
	confirm_cost.visible = false
	_set_confirm_actions("Cancel", "Replace farm", true)
	_park_visible_notice_for_confirm()
	_set_confirm_visible(true)
	_present_dialog(confirm_card)
	if save_transfer_status != null:
		save_transfer_status.text = ""


func _on_save_transfer_close() -> void:
	if save_transfer_popup != null:
		save_transfer_popup.visible = false
	if save_transfer_card != null:
		save_transfer_card.visible = false
	_try_show_pending_away()


func _on_away_dismiss() -> void:
	if away != null:
		away.visible = false
	if away_card != null:
		away_card.visible = false
	if guide != null:
		guide.visible = true
	_sync_tutorial()
	_try_show_pending_away()


func _suppress_farm_modals_for_confirm() -> void:
	_park_visible_notice_for_confirm()
	if offer != null:
		offer.visible = false
		_offer_open = false


func _build_confirm(overlay: Node) -> void:
	confirm = _dimmer("ConfirmSpend")
	confirm.z_index = 92
	overlay.add_child(confirm)
	confirm_card = _dialog_card()
	confirm_card.name = "ConfirmCard"
	confirm_card.z_index = 93
	confirm_card.visible = false
	overlay.add_child(confirm_card)
	var box := _dialog_box(confirm_card)
	confirm_body = Label.new()
	confirm_body.name = "ConfirmTitle"
	confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_body.clip_text = false
	confirm_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.style_panel_header(confirm_body)
	box.add_child(confirm_body)
	confirm_icon_row = HBoxContainer.new()
	confirm_icon_row.name = "ConfirmIconRow"
	confirm_icon_row.visible = false
	confirm_icon_row.add_theme_constant_override("separation", 0)
	box.add_child(confirm_icon_row)
	confirm_icon = TextureRect.new()
	confirm_icon.name = "ConfirmIcon"
	confirm_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	confirm_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	confirm_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	confirm_icon.custom_minimum_size = Vector2(48, 48)
	confirm_icon_row.add_child(confirm_icon)
	confirm_detail = Label.new()
	confirm_detail.name = "ConfirmEffect"
	confirm_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.style_body(confirm_detail, ShellTheme.BODY_SM, false, Color("b3a18c"))
	box.add_child(confirm_detail)
	confirm_cost = Label.new()
	confirm_cost.name = "ConfirmCost"
	confirm_cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.style_body(confirm_cost, 20, true, Color("ffe14d"))
	box.add_child(confirm_cost)
	var row := HBoxContainer.new()
	row.name = "ConfirmActions"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var no := Button.new()
	no.name = "ConfirmNo"
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.paint(no, "secondary", "Keep it")
	no.pressed.connect(_on_confirm_no)
	row.add_child(no)
	var yes := Button.new()
	yes.name = "ConfirmYes"
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.paint(yes, "primary", "Spend it")
	yes.pressed.connect(_on_confirm_yes)
	row.add_child(yes)


func _set_confirm_actions(no_label: String, yes_label: String, destructive: bool = false) -> void:
	var no := confirm_card.find_child("ConfirmNo", true, false) as Button
	var yes := confirm_card.find_child("ConfirmYes", true, false) as Button
	if no != null:
		ShellTheme.paint(no, "secondary", no_label)
	if yes != null:
		ShellTheme.paint(yes, "destructive" if destructive else "primary", yes_label)


func _on_confirm_no() -> void:
	var action := pending_confirm_action
	_clear_confirm_dialog()
	_restore_shell_after_confirm_cancel(action)
	_drain_deferred_modals()


func _on_confirm_yes() -> void:
	var action := pending_confirm_action
	_clear_confirm_dialog()
	_drain_deferred_modals()
	match action:
		"upgrade_farm":
			_commit_upgrade_farm()
		"rebirth":
			if rebirth_card != null:
				rebirth_card.visible = true
				rebirth_card.perform_rebirth()
		"save_import":
			if _pending_import_state != null:
				_apply_imported_save(_pending_import_state)
				_pending_import_state = null
				if save_transfer_status != null:
					save_transfer_status.text = "Import applied."
		"quit":
			_stamp_and_save()
			get_tree().quit()


func _build_offer(overlay: Node) -> void:
	offer = _dimmer("TutorialOffer")
	offer.z_index = 90
	overlay.add_child(offer)
	offer_card = _dialog_card()
	offer_card.name = "TutorialOfferCard"
	offer.add_child(offer_card)
	var box := _dialog_box(offer_card)
	var title := Label.new()
	title.name = "TutorialOfferTitle"
	title.text = "There's a new tutorial. Take it now?"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var later := Button.new()
	later.name = "NotNow"
	ShellTheme.paint(later, "secondary", "Not now")
	later.pressed.connect(_decline_tutorial_offer)
	row.add_child(later)
	var take := Button.new()
	take.name = "TakeTutorial"
	ShellTheme.paint(take, "primary", "Take tutorial")
	take.pressed.connect(_accept_tutorial_offer)
	row.add_child(take)


func _sync_rebirth_action_row() -> void:
	if rebirth_card == null or state == null:
		return
	var step := Tutorial.current(state)
	var hide_actions := (
		state.tutorial_mini == "rebirth"
		and str(step.get("id", "")) == "rebirth_stay"
	)
	if hide_actions:
		rebirth_card.set_coach_actions_locked(true)
	else:
		rebirth_card.set_coach_actions_locked(false)


func _rebirth_coach_keeps_card() -> bool:
	if state == null or rebirth_card == null or not rebirth_card.visible:
		return false
	if state.tutorial_mini != "rebirth":
		return false
	var step := Tutorial.current(state)
	return str(step.get("id", "")) == "rebirth_stay"


func _farm_modal_open() -> bool:
	if _rebirth_coach_keeps_card():
		return false
	return _overlay_modal_open()


func _overlay_modal_open() -> bool:
	if menu != null and menu.visible:
		return true
	if away != null and away.visible:
		return true
	if confirm != null and confirm.visible:
		return true
	if notice != null and notice.visible:
		return true
	if offer != null and offer.visible:
		return true
	if save_transfer_popup != null and save_transfer_popup.visible:
		return true
	if crew_card != null and crew_card.visible:
		return true
	if lab_card != null and lab_card.visible:
		return true
	if rebirth_card != null and rebirth_card.visible:
		return true
	return false


func _tutorial_modal_open() -> bool:
	if guide == null:
		return false
	var tut_card := guide.find_child("TutorialCard", true, false) as CanvasItem
	return tut_card != null and tut_card.is_visible_in_tree()


func _blocks_away_queue() -> bool:
	if menu != null and menu.visible:
		return true
	if confirm != null and confirm.visible:
		return true
	if notice != null and notice.visible:
		return true
	if offer != null and offer.visible:
		return true
	if save_transfer_popup != null and save_transfer_popup.visible:
		return true
	if crew_card != null and crew_card.visible:
		return true
	if lab_card != null and lab_card.visible:
		return true
	if rebirth_card != null and rebirth_card.visible:
		return true
	if away != null and away.visible:
		return true
	return false


func _sync_offer() -> void:
	if offer == null or state == null:
		return
	var show := state.tutorial_offer and _screen == "farm" and not _farm_modal_open()
	if show == offer.visible and (not show or _offer_open):
		return
	offer.visible = show
	_offer_open = show
	if show:
		_present_dialog(offer_card)


func _accept_tutorial_offer() -> void:
	if state == null:
		return
	Tutorial.accept_offer(state)
	if offer != null:
		offer.visible = false
	_offer_open = false
	_sync_tutorial()
	_stamp_and_save()


func _decline_tutorial_offer() -> void:
	if state == null:
		return
	Tutorial.decline_offer(state)
	if offer != null:
		offer.visible = false
	_offer_open = false
	_sync_tutorial()
	_stamp_and_save()


func _build_notice(overlay: Node) -> void:
	notice = _dimmer("LaterNotice")
	notice.z_index = 40
	overlay.add_child(notice)
	notice_card = _dialog_card()
	notice_card.name = "NoticeCard"
	notice.add_child(notice_card)
	var box := _dialog_box(notice_card)
	find_row = HBoxContainer.new()
	find_row.name = "FindRow"
	find_row.visible = false
	find_row.alignment = BoxContainer.ALIGNMENT_CENTER
	find_row.add_theme_constant_override("separation", 12)
	find_art = Control.new()
	find_art.name = "FindArt"
	find_art.custom_minimum_size = Vector2(72, 72)
	find_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	find_row.add_child(find_art)
	find_title = Label.new()
	find_title.name = "FindTitle"
	find_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	find_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	find_row.add_child(find_title)
	box.add_child(find_row)
	notice_body = Label.new()
	notice_body.name = "NoticeBody"
	notice_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_body.clip_text = false
	box.add_child(notice_body)
	var close := Button.new()
	close.name = "Fine"
	ShellTheme.paint(close, "secondary", "Fine")
	close.pressed.connect(func() -> void:
		notice.visible = false
		_present_finds()
	)
	box.add_child(close)


func _show_notice(text: String) -> void:
	if find_row != null:
		find_row.visible = false
	notice_body.visible = true
	notice_body.text = text
	notice_card.custom_minimum_size = Vector2(480, 0)
	if notice_card != null:
		notice_card.visible = true
	notice.visible = true
	_present_dialog(notice_card)


func _show_find(text: String, role_id: String) -> void:
	_clear_notice_dialog_reflow()
	notice_body.visible = false
	find_row.visible = true
	find_title.text = text
	find_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	for child in find_art.get_children():
		find_art.remove_child(child)
		child.queue_free()
	var tex := RosterPortrait.texture(catalog, role_id)
	RosterPortrait.mount_frame(find_art, tex, role_id, 72, RoleRoster.uses_bust(role_id))
	var font := find_title.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var px := find_title.get_theme_font_size("font_size")
	if px < 1:
		px = 28
	var text_w := font.get_string_size(find_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var row_w := 72.0 + 12.0 + text_w
	var fine := notice_card.find_child("Fine", true, false) as Control
	var button_h := 48.0
	var button_w := 96.0
	if fine != null and fine.custom_minimum_size.y > 1.0:
		button_h = fine.custom_minimum_size.y
		button_w = maxf(fine.custom_minimum_size.x, 1.0)
	var width := maxf(row_w, button_w) + 56.0
	var height := 56.0 + 72.0 + 8.0 + button_h
	notice_card.custom_minimum_size = Vector2(width, height)
	find_row.custom_minimum_size = Vector2(row_w, 72.0)
	find_row.size = Vector2(row_w, 72.0)
	find_row.notification(Container.NOTIFICATION_SORT_CHILDREN)
	if notice_card != null:
		notice_card.visible = true
	notice.visible = true
	ShellLayout.center_on(notice_card, width)
	PanelMotion.reveal(notice_card, settings)
	_cue(SoundTable.PANEL)
	if state != null:
		state.collection_focus = role_id

func _flush_deferred_finds() -> void:
	if state == null or catalog == null or _deferred_finds.is_empty():
		return
	state.pending_finds = _deferred_finds
	_deferred_finds = PackedStringArray()
	_present_finds()


func _present_finds() -> void:
	if state == null or catalog == null or state.pending_finds.is_empty():
		return
	if away != null and away.visible:
		return
	if not Tutorial.allows_find_modal(state):
		for id in state.pending_finds:
			_enqueue_deferred_find(str(id))
		state.pending_finds = PackedStringArray()
		return
	if _confirm_dialog_open():
		for id in state.pending_finds:
			_enqueue_deferred_find(str(id))
		state.pending_finds = PackedStringArray()
		return
	if notice != null and notice.visible:
		return
	if notice == null or find_row == null:
		return
	var crop_id := str(state.pending_finds[0])
	if crop_id == "" or not catalog.crops.has(crop_id):
		state.pending_finds.remove_at(0)
		_present_finds()
		return
	var name := str(catalog.crops[crop_id].name)
	state.pending_finds.remove_at(0)
	var line := "You found %s." % name
	_show_find(line, crop_id)


func _dimmer(node_name: String) -> Panel:
	var dimmer := Panel.new()
	dimmer.name = node_name
	dimmer.visible = false
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := StyleBoxFlat.new()
	dim.bg_color = ShellTheme.SCRIM
	dimmer.add_theme_stylebox_override("panel", dim)
	return dimmer


func _dialog_card() -> Panel:
	var card := Panel.new()
	card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.custom_minimum_size = Vector2(480, 0)
	return card


func _layout_dialog_content(card: Panel, width: float, font_px: int) -> float:
	var margin := card.find_child("DialogMargin", true, false) as MarginContainer
	if margin == null:
		return 0.0
	var pad := ShellLayout.dialog_margin(font_px)
	var wood := int(ShellLayout.PANEL_WOOD_INSET)
	var panel_style := card.get_theme_stylebox("panel") as StyleBox
	var inner := ShellLayout.dialog_content_width(width, font_px, panel_style)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 0)
	margin.set_anchors_preset(Control.PRESET_TOP_LEFT)
	margin.position = Vector2(wood + pad, wood + pad)
	margin.custom_minimum_size.x = inner
	var content_box := _confirm_content_box(card)
	if content_box != null:
		content_box.custom_minimum_size.x = inner
	return inner


func _dialog_box(card: Panel) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = "DialogMargin"
	margin.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.add_child(margin)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	return box


func _apply_dialog_margin(card: Control) -> int:
	var pad := ShellLayout.dialog_margin(_font_px())
	if card == null:
		return pad
	var margin := card.find_child("DialogMargin", true, false) as MarginContainer
	if margin == null and card.get_child_count() > 0:
		margin = card.get_child(0) as MarginContainer
	if margin != null:
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			margin.add_theme_constant_override(side, 0)
	return pad


func _present_dialog(card: Control) -> void:
	if card == null:
		return
	var pad := _apply_dialog_margin(card)
	var width := ShellLayout.reading_width(_font_px())
	var inner := _layout_dialog_content(card, width, _font_px())
	card.custom_minimum_size.y = 0
	_size_labels(card, inner)
	if card == confirm_card:
		var layout_area := confirm_layout_area()
		var ui_s := 1.0
		if settings != null:
			ui_s = DisplayScale.snap_ui_scale(settings.ui_scale)
		var farm_w := layout_area.size.x / ui_s
		var inset := float(ShellLayout.dialog_margin(_font_px()) * 2)
		width = mini(width, maxf(320.0, farm_w - inset))
		_apply_dialog_card_height(confirm_card, width, pad)
		ShellLayout.center_in_area(confirm_card, width, layout_area)
		_queue_confirm_reflow()
	elif (
		card == away_card
		or card == save_transfer_card
		or card == notice_card
		or card == offer_card
	):
		_apply_dialog_card_height(card, width, pad)
		var viewport_area := _shell_viewport_rect()
		ShellLayout.center_in_area(card, width, viewport_area)
		_queue_dialog_card_reflow(card as Panel, viewport_area)
	else:
		ShellLayout.center_on(card, width)
	var actions := card.find_child("ConfirmActions", true, false) as Control
	if actions != null:
		actions.custom_minimum_size.x = inner
	PanelMotion.reveal(card, settings)
	_cue(SoundTable.PANEL)
	var keep := card.find_child("ConfirmNo", true, false) as Button
	if keep != null and keep.visible:
		keep.call_deferred("grab_focus")


func _confirm_content_box(card: Panel) -> Control:
	var margin := card.find_child("DialogMargin", true, false) as MarginContainer
	if margin == null or margin.get_child_count() < 1:
		return null
	return margin.get_child(0) as Control


func _dialog_card_content_height(card: Panel, _pad: int) -> float:
	var margin := card.find_child("DialogMargin", true, false) as MarginContainer
	if margin == null:
		return 120.0
	margin.queue_sort()
	if card.is_inside_tree():
		card.force_update_transform()
	var pad := ShellLayout.dialog_margin(_font_px())
	var wood := ShellLayout.PANEL_WOOD_INSET
	return maxf(120.0, wood + pad + margin.get_combined_minimum_size().y + wood + pad)


func _apply_dialog_card_height(card: Panel, width: float, pad: int, max_h: float = 720.0) -> void:
	if card == null:
		return
	card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.custom_minimum_size.x = width
	card.custom_minimum_size.y = 0.0
	card.size = Vector2(width, 0.0)
	var margin := card.find_child("DialogMargin", true, false) as MarginContainer
	if margin != null:
		margin.queue_sort()
	card.force_update_transform()
	var min_h := _dialog_card_content_height(card, pad)
	card.custom_minimum_size.y = minf(min_h, max_h)


func _apply_confirm_card_height(card: Panel, width: float, pad: int) -> void:
	_apply_dialog_card_height(card, width, pad)


func _confirm_content_height(card: Panel, pad: int) -> float:
	return _dialog_card_content_height(card, pad)


func _queue_dialog_card_reflow(card: Panel, area: Rect2) -> void:
	if card == null or not card.visible:
		return
	var tree := get_tree()
	if tree == null:
		return
	var meta_key := "dialog_reflow_queued_%d" % area.get_area()
	if card.has_meta(meta_key):
		return
	card.set_meta(meta_key, true)
	var card_id := card.get_instance_id()
	var area_copy := area
	call_deferred("_reflow_dialog_card_by_id", card_id, area_copy)
	tree.process_frame.connect(func() -> void:
		var waiting := instance_from_id(card_id) as Panel
		if waiting != null and waiting.has_meta(meta_key):
			waiting.remove_meta(meta_key)
		_reflow_dialog_card_by_id(card_id, area_copy)
	, CONNECT_ONE_SHOT)


func _reflow_dialog_card_by_id(card_id: int, area: Rect2) -> void:
	var card := instance_from_id(card_id) as Panel
	_reflow_dialog_card(card, area)


func _clear_notice_dialog_reflow() -> void:
	if notice_card == null:
		return
	for key in notice_card.get_meta_list():
		if str(key).begins_with("dialog_reflow_queued_"):
			notice_card.remove_meta(key)


func _reflow_dialog_card(card: Panel, area: Rect2) -> void:
	if card == null or not card.visible:
		return
	if card == notice_card and find_row != null and find_row.visible:
		return
	var pad := ShellLayout.dialog_margin(_font_px())
	var width := ShellLayout.reading_width(_font_px())
	var inner := _layout_dialog_content(card, width, _font_px())
	_size_labels(card, inner)
	_apply_dialog_card_height(card, width, pad)
	ShellLayout.center_in_area(card, width, area)


func _queue_confirm_reflow() -> void:
	_queue_dialog_card_reflow(confirm_card, confirm_layout_area())


func _reflow_confirm_card() -> void:
	_reflow_dialog_card(confirm_card, confirm_layout_area())


func _size_labels(node: Node, width: float) -> void:
	for child in node.get_children():
		var label_width := width
		if child is HBoxContainer:
			label_width = _hbox_label_width(child as HBoxContainer, width)
		if child is Label:
			var label := child as Label
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.clip_text = false
			label.custom_minimum_size.x = label_width
		_size_labels(child, label_width)


func _hbox_label_width(hbox: HBoxContainer, width: float) -> float:
	var sep := float(hbox.get_theme_constant("separation", "BoxContainer"))
	var fixed := 0.0
	var expanders := 0
	for sib in hbox.get_children():
		if sib is Control:
			var ctrl := sib as Control
			if (ctrl.size_flags_horizontal & Control.SIZE_EXPAND_FILL) != 0:
				expanders += 1
			else:
				fixed += ctrl.get_combined_minimum_size().x
	if expanders < 1:
		return width
	var gaps := maxi(0, hbox.get_child_count() - 1)
	return maxf(0.0, (width - fixed - float(gaps) * sep) / float(expanders))


func _reveal_settings() -> void:
	if menu == null:
		return
	var card := menu.find_child("SettingsCard", true, false) as Control
	PanelMotion.reveal(card, settings)
	_cue(SoundTable.PANEL)


func _font_px() -> int:
	if theme == null or theme.default_font_size < 1:
		return 28
	return theme.default_font_size


func _cue(event: StringName) -> void:
	if capture or board == null:
		return
	board.play(event)


func _track_pointer() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	if _hover != null and not is_instance_valid(_hover):
		_hover = null
	if _pressed != null and not is_instance_valid(_pressed):
		_pressed = null
	var under := vp.gui_get_hovered_control() as BaseButton
	if under == _hover:
		return
	if _hover != null and _hover != _pressed:
		_hover.scale = Vector2.ONE
	_hover = under
	_apply_hover()


func _apply_hover() -> void:
	if _hover == null or _hover == _pressed:
		return
	if _can_scale(_hover):
		_hover.pivot_offset = _hover.size * 0.5
		_hover.scale = Vector2(1.03, 1.03)
	else:
		_hover.scale = Vector2.ONE


func _can_scale(button: BaseButton) -> bool:
	return button != null and not button.disabled and not (button is PlotView) and GameSettings.allows_motion(settings)


func _snap_press() -> void:
	if _hover != null and is_instance_valid(_hover):
		_hover.scale = Vector2.ONE
	if _pressed != null and is_instance_valid(_pressed):
		_pressed.scale = Vector2.ONE
	_pressed = null


func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse := event as InputEventMouseButton
	if mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if mouse.pressed:
		var vp := get_viewport()
		if vp == null:
			return
		var under := vp.gui_get_hovered_control() as BaseButton
		if under == null or under.disabled:
			return
		_pressed = under
		_cue(SoundTable.PRESS)
		if _can_scale(under):
			under.pivot_offset = under.size * 0.5
			under.scale = Vector2(0.97, 0.97)
		return
	if _pressed != null and is_instance_valid(_pressed):
		_pressed.scale = Vector2.ONE
	_pressed = null
	_apply_hover()


func _save_screenshot() -> void:
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var image := get_viewport().get_texture().get_image()
	if image == null:
		return
	image.save_png("user://screenshots/shot-%d.png" % int(Time.get_unix_time_from_system()))
	view.set_status("Screenshot filed.")
