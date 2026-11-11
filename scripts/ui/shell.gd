extends Control

const UserDataCompat = preload("res://scripts/economy/user_data_compat.gd")

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var view: FarmView
var title: TitleScreen
var menu: SettingsMenu
var picker: RaidPicker
var crew_card: CrewCard
var lab_card: LabCard
var rebirth_card: RebirthCard
var battle: BattleView
var guide: TutorialOverlay
var away: Panel
var away_body: Label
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
var pending_buy := ""
var pending_buy_qty := 1
var _autosave_timer: Timer
var sim_scale := 1.0
var paused := false
var focused := true
var capture := false
var board: SoundBoard
var away_card: Panel
var confirm_card: Panel
var notice_card: Panel
var _hover: BaseButton
var _pressed: BaseButton
var _screen := "title"
var _pending_away: Dictionary = {}
var _pending_raid: Dictionary = {}
var offer: Panel
var offer_card: Panel
var _offer_open := false
var _harvest_step := ""
var _harvest_baseline := 0
var _wallet_baseline := -1.0
var _tutorial_pulse_key := ""
var _tutorial_step_key := ""
var _tutorial_step_frames := 0
var _tutorial_step_entered_ms := 0
var _deferred_finds: PackedStringArray = PackedStringArray()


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
	var mig: Dictionary = UserDataCompat.migrate_legacy_user_data()
	if mig.has("failed") and (mig.failed as PackedStringArray).size() > 0:
		push_warning("UserDataCompat: migration failures %s" % str(mig.failed))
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
	var pending := Raid.finish_pending(catalog, state)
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
	view.raid_requested.connect(_on_raid_button)
	view.crew_requested.connect(_open_crew)
	view.rebirth_requested.connect(_open_rebirth)
	view.lab_requested.connect(_open_lab)
	view.settings_requested.connect(_toggle_settings)
	var overlay := CanvasLayer.new()
	overlay.name = "Overlay"
	overlay.layer = 20
	add_child(overlay)
	_build_away(overlay)
	_build_confirm(overlay)
	_build_notice(overlay)
	menu = SettingsMenu.new()
	menu.name = "SettingsMenu"
	menu.visible = false
	menu.z_index = 80
	menu.set_anchors_preset(PRESET_FULL_RECT)
	overlay.add_child(menu)
	menu.setup(settings, DisplayServer.screen_get_size())
	menu.closed.connect(func() -> void: menu.visible = false)
	menu.quit_requested.connect(func() -> void:
		_stamp_and_save()
		get_tree().quit()
	)
	menu.changed.connect(_on_settings_changed)
	menu.replay_requested.connect(_on_replay_tutorial)
	picker = RaidPicker.new()
	picker.name = "RaidPicker"
	picker.visible = false
	picker.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(picker)
	picker.march.connect(_on_march)
	picker.town_chosen.connect(func() -> void: _note_tutorial("town_picked"))
	picker.fighter_added.connect(func() -> void: _note_tutorial("fighter_added"))
	picker.closed.connect(func() -> void:
		picker.visible = false
		_set_nav("")
	)
	crew_card = CrewCard.new()
	crew_card.name = "CrewCard"
	crew_card.visible = false
	crew_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(crew_card)
	crew_card.closed.connect(func() -> void:
		crew_card.visible = false
		_set_nav("")
	)
	crew_card.changed.connect(_on_crew_changed)
	lab_card = LabCard.new()
	lab_card.name = "LabCard"
	lab_card.visible = false
	lab_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(lab_card)
	lab_card.closed.connect(func() -> void: lab_card.visible = false)
	lab_card.changed.connect(_on_lab_changed)
	rebirth_card = RebirthCard.new()
	rebirth_card.name = "RebirthCard"
	rebirth_card.visible = false
	rebirth_card.z_index = 10
	rebirth_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(rebirth_card)
	rebirth_card.closed.connect(func() -> void:
		rebirth_card.visible = false
		_set_nav("")
		_flush_deferred_finds()
		_try_pending_raid_results()
	)
	rebirth_card.changed.connect(_on_crew_changed)
	rebirth_card.reborn.connect(func(_eyes: int) -> void: _cue(SoundTable.REBIRTH))
	battle = BattleView.new()
	battle.name = "BattleView"
	battle.visible = false
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(battle)
	battle.finished.connect(_on_battle_finished)
	battle.hit_landed.connect(func() -> void: _cue(SoundTable.HIT))
	battle.dismissed.connect(_on_results_dismiss)
	battle.rallied.connect(func() -> void: _note_tutorial("huddled"))
	guide = TutorialOverlay.new()
	guide.name = "TutorialOverlay"
	guide.theme = Theme.new()
	guide.visible = false
	guide.z_index = 35
	guide.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(guide)
	guide.went_back.connect(_on_tutorial_back)
	guide.skipped.connect(_on_tutorial_skip)
	guide.acknowledged.connect(_on_tutorial_ack)
	guide.fallback_next.connect(_on_tutorial_fallback)
	_build_offer(overlay)
	# CanvasLayer sits between this Control and the cards, so the theme stops there.
	_apply_theme()
	if view != null:
		view.refresh()
	_autosave_timer = Timer.new()
	_autosave_timer.name = "AutosaveTimer"
	_autosave_timer.timeout.connect(_stamp_and_save)
	add_child(_autosave_timer)
	_sync_autosave_timer()
	_pending_raid = pending if bool(pending.get("ok", false)) else {}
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
		var field := view.find_child("IsoField", true, false) as Control
		if field == null:
			push_error("export_smoke: IsoField missing")
			failed = true
		else:
			var bg := field.find_child("FarmBackground", true, false) as TextureRect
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


func open_settings_tab(tab_name: String) -> void:
	if menu == null:
		return
	away.visible = false
	confirm.visible = false
	notice.visible = false
	menu.visible = true
	menu.show_tab(tab_name)
	_raise_pause()
	_reveal_settings()


func apply_window_size(size: Vector2i) -> void:
	if settings == null:
		settings = GameSettings.load_from()
	settings.resolution = size
	settings.window_mode = "windowed"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	var win := get_window()
	if win != null:
		SettingsApply.apply_display(settings, win)
	_apply_theme()
	if title != null and title.has_method("layout_for_viewport"):
		title.call("layout_for_viewport", Vector2(size))


func _enter_farm() -> void:
	_wallet_baseline = -1.0 if state == null else state.brains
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
	_try_pending_raid_results()
	if not _pending_away.is_empty() and not capture:
		_show_away(_pending_away)
		_pending_away = {}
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
		if view != null and Raid.army_total(state) > 0:
			view.clear_status_if_substring("pile is empty")
	if battle != null and battle.visible:
		battle.paused = paused or Farm.sim_hold(state)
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
		_stamp_and_save()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		if settings != null:
			SettingsApply.apply_audio(settings, false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		if settings != null:
			SettingsApply.apply_audio(settings, true)


func _handle_settings_back() -> void:
	if menu != null and menu.visible:
		return
	if battle != null and battle.showing_results():
		_on_results_dismiss()
	elif picker != null and picker.visible:
		picker.visible = false
	elif _battle_running():
		paused = not paused
		view.set_status("The dirt is paused." if paused else "The dirt is moving again.")
	elif rebirth_card != null and rebirth_card.visible:
		rebirth_card.visible = false
	elif lab_card != null and lab_card.visible:
		lab_card.visible = false
	elif crew_card != null and crew_card.visible:
		crew_card.visible = false
	elif notice.visible:
		notice.visible = false
	elif confirm.visible:
		confirm.visible = false
		pending_buy = ""
		pending_buy_qty = 1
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
	elif event.is_action_pressed("open_buildings"):
		_show_notice("The outbuildings are boarded up.")
	elif event.is_action_pressed("toggle_pause"):
		paused = not paused
		view.set_status("The dirt is paused." if paused else "The dirt is moving again.")
	elif event.is_action_pressed("toggle_speed"):
		if _battle_running():
			battle.cycle_speed()
		else:
			sim_scale = 1.0 if sim_scale > 1.5 else 2.0
			view.set_status("Time is %sx." % str(int(sim_scale)))
	elif event.is_action_pressed("start_or_skip_battle"):
		if _tutorial_allows("marched") or _tutorial_allows("results_seen"):
			_on_battle_key()
	elif event.is_action_pressed("screenshot"):
		_save_screenshot()
	elif event.is_action_pressed("ability_1"):
		if _battle_running() and _tutorial_allows("huddled"):
			battle.press_rally()
	elif event.is_action_pressed("ability_2"):
		if _battle_running():
			battle.press_cheer()


func _pause_input(event: InputEvent) -> void:
	if event is InputEventKey and menu.handle_key(event as InputEventKey):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("settings_back"):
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
		"open_buildings",
		"toggle_pause",
		"toggle_speed",
		"start_or_skip_battle",
		"screenshot",
		"ability_1",
		"ability_2",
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


func _battle_running() -> bool:
	return battle != null and battle.visible and not battle.showing_results()


func _on_raid_button() -> void:
	if catalog == null or not catalog.rules.has("battle"):
		_show_notice("Nothing is attacking. Yet.")
		return
	var rules: Dictionary = catalog.rules.battle
	if state.grown < int(rules.unlock_grown):
		view.set_status("Grow a few more spuds before they march.")
		return
	if state.raid_wait > 0.0:
		view.set_status("The squad is still walking home.")
		return
	if Raid.army_total(state) < 1:
		view.set_status("The pile is empty. Harvest a few more.")
		return
	if menu.visible:
		menu.visible = false
	battle.visible = false
	if crew_card != null:
		crew_card.visible = false
	if lab_card != null:
		lab_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	if state.rebirths < 1:
		_set_nav("raid")
		var town_id := Raid.first_unlocked_town_id(catalog, state)
		if town_id == "":
			view.set_status("No town is ready yet.")
			return
		var squad := Raid.auto_squad(catalog, state)
		if squad.is_empty():
			view.set_status("The pile is empty. Harvest a few more.")
			return
		_cue(SoundTable.PANEL)
		Tutorial.ack_badge(state, "raid")
		_on_march(town_id, squad)
		return
	picker.open(catalog, state, settings)
	_set_nav("raid")
	_cue(SoundTable.PANEL)
	Tutorial.ack_badge(state, "raid")


func _on_battle_key() -> void:
	if battle != null and battle.showing_results():
		battle.visible = false
		return
	if _battle_running():
		battle.skip()
		return
	if picker != null and picker.visible:
		picker.try_march()
		return
	_on_raid_button()


func _on_march(town_id: String, squad: Dictionary) -> void:
	var begun := Raid.begin_raid(catalog, state, town_id, squad)
	if not bool(begun.ok):
		view.set_status(str(begun.reason))
		return
	if view != null:
		view.clear_status_if_substring("pile is empty")
	var town := Raid.town_by_id(catalog, town_id)
	var sim := Raid.make_sim(catalog, state, squad, town)
	_stamp_and_save()
	battle.begin(catalog, settings, sim, str(town.get("name", town_id)))
	_note_tutorial("marched")


func pose_battle_shot() -> void:
	if catalog == null or state == null or not catalog.rules.has("battle"):
		return
	Raid.finish_pending(catalog, state)
	var rules: Dictionary = catalog.rules.battle
	state.grown = max(state.grown, int(rules.unlock_grown))
	state.raid_wait = 0.0
	var size := int(rules.squad_size)
	for row in catalog.zombie_types:
		if typeof(row) != TYPE_DICTIONARY or not bool(row.get("playable", false)):
			continue
		var id := str(row.get("id", ""))
		if int(state.army.get(id, 0)) < size:
			state.army[id] = size
	var squad: Dictionary = Raid.auto_squad(catalog, state)
	var begun := Raid.begin_raid(catalog, state, "grubhollow", squad)
	if not bool(begun.ok):
		return
	_stamp_and_save()
	away.visible = false
	notice.visible = false
	confirm.visible = false
	menu.visible = false
	picker.visible = false
	if crew_card != null:
		crew_card.visible = false
	if lab_card != null:
		lab_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	var town := Raid.town_by_id(catalog, "grubhollow")
	var sim := Raid.make_sim(catalog, state, squad, town)
	battle.begin(catalog, settings, sim, str(town.get("name", "Grubhollow")))
	var guard := 0
	while guard < 400:
		guard += 1
		var attacking := false
		for unit in battle.sim.units:
			if str(unit.get("side", "")) == "farm" and str(unit.get("state", "")) == "attack":
				attacking = true
		if attacking or float(battle.sim.time) > 4.0 or str(battle.sim.outcome) != "":
			break
		battle.step_for_pose()
	battle.hold = true


func skip_tutorial() -> void:
	if state == null:
		return
	Tutorial.finish(state)
	_sync_tutorial()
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
			state.brains = maxf(state.brains, 200.0)
			state.coins = maxf(state.coins, 200.0)
			state.tutorial_mini_step = 0 if step_id == "lab_open" else 1
		elif step_id.begins_with("rebirth"):
			state.rebirth_tutorial_done = false
			state.tutorial_mini = "rebirth"
			state.run_brains = maxf(state.run_brains, 20000.0)
			state.tutorial_mini_step = 0 if step_id == "rebirth_open" else 1
	state.tutorial_setup = ""
	if step_id.begins_with("raid") or step_id == "results" or step_id == "raid_quick":
		_arm_raid()
	_apply_tutorial_setup()
	if step_id == "raid_quick":
		pass
	elif step_id == "raid_town" or step_id == "raid_fighter" or step_id == "raid_march":
		_on_raid_button()
		if step_id == "raid_march" and picker != null:
			picker._change("shambler_russet", 1)
	elif step_id == "huddle":
		pose_battle_shot()
	elif step_id == "results":
		pose_results_card()
	elif step_id == "lab_research":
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
	state.run_brains = 0.0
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
	state.brains = float(catalog.rules.starting_brains)
	state.coins = float(catalog.rules.starting_coins)
	state.upgrade_levels = {}
	state.crew = {}
	state.army = {}
	var starter := Farm.plot_count(catalog, state)
	state.army["shambler_russet"] = maxi(starter, 4)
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
		"brains": 12.0,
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
	away_body.text = away_body_text({
		"applied_seconds": 480.0,
		"capped": false,
		"brains": 8.0,
		"coins": 4.0,
		"cycles": 4,
	}, format_name)
	away.visible = true
	away.z_index = 85
	_present_dialog(away_card)


func _hide_cards() -> void:
	if picker != null:
		picker.visible = false
	if crew_card != null:
		crew_card.visible = false
	if lab_card != null:
		lab_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	if battle != null:
		battle.visible = false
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
	state.brains = 1.0e15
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
	state.brains = 1.0e15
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
	state.brains = 1.0e15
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
	state.brains = 1.0e6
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
	state.brains = 1.0e15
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


func pose_raid_picker(filled: bool) -> void:
	if catalog == null or state == null or picker == null or not catalog.rules.has("battle"):
		return
	var rules: Dictionary = catalog.rules.battle
	state.grown = maxi(state.grown, int(rules.unlock_grown))
	state.raid_wait = 0.0
	var size := int(rules.squad_size)
	for row in catalog.zombie_types:
		if typeof(row) != TYPE_DICTIONARY or not bool(row.get("playable", false)):
			continue
		var id := str(row.get("id", ""))
		if int(state.army.get(id, 0)) < size:
			state.army[id] = size
	if menu != null:
		menu.visible = false
	if crew_card != null:
		crew_card.visible = false
	if lab_card != null:
		lab_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	picker.open(catalog, state, settings)
	if filled:
		picker.fill_for_pose()
	_set_nav("raid")


func pose_crew() -> void:
	_open_crew()


func pose_lab() -> void:
	_open_lab()


func pose_rebirth() -> void:
	_open_rebirth()


func pose_results_card() -> void:
	if picker != null:
		picker.visible = false
	if crew_card != null:
		crew_card.visible = false
	if lab_card != null:
		lab_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	if menu != null:
		menu.visible = false
	if battle == null:
		return
	battle.catalog = catalog
	battle.settings = settings
	battle.show_results({
		"outcome": "win",
		"brains": 12.0,
		"coins": 8.0,
		"survivors": {"shambler_russet": 2},
		"fallen": {},
		"town_id": "grubhollow",
	})
	_set_nav("")


func close_raid_picker() -> void:
	if picker != null:
		picker.visible = false
	_set_nav("")


func pose_results_shot() -> void:
	if battle == null or battle.sim.is_empty():
		return
	battle.hold = false
	if str(battle.sim.get("outcome", "")) == "" or state.active_raid != null:
		battle.skip()


func _set_nav(which: String) -> void:
	if view != null:
		view.set_nav_selected(which)


func _tutorial_ctx() -> Dictionary:
	var battle_visible := battle != null and battle.visible
	var results_open := battle != null and battle.showing_results()
	var battle_open := battle_visible and not results_open
	return {
		"crew_open": crew_card != null and crew_card.visible,
		"raid_open": picker != null and picker.visible,
		"battle_open": battle_open,
		"results_open": results_open,
		"lab_open": lab_card != null and lab_card.visible,
		"rebirth_open": rebirth_card != null and rebirth_card.visible,
	}


func _sync_tutorial_capture_safe() -> void:
	_sync_tutorial_impl(not capture)


func _sync_tutorial() -> void:
	_sync_tutorial_impl(true)


func _sync_tutorial_impl(run_tutorial_automation: bool) -> void:
	if guide == null or state == null or catalog == null:
		return
	_sync_offer()
	if _screen != "farm" or _farm_modal_open():
		guide.hide_mark()
		return
	if state.tutorial_offer:
		guide.hide_mark()
		return
	Tutorial.sync_sim_hold(state)
	if not Farm.sim_hold(state):
		_tutorial_pulse_key = ""
	_watch_harvest()
	_apply_tutorial_setup()
	var step := Tutorial.current(state)
	if not step.is_empty() and str(step.get("id", "")) == "buy_upgrade":
		if not Farm.can_buy(catalog, state, "extra_gray_matter"):
			_grant_cost("extra_gray_matter")
	if run_tutorial_automation:
		var step_id := str(step.get("id", "")) if not step.is_empty() else ""
		if step_id != _tutorial_step_key:
			_tutorial_step_key = step_id
			_tutorial_step_frames = 0
			_tutorial_step_entered_ms = Time.get_ticks_msec()
		else:
			_tutorial_step_frames += 1
		var dwell_ms := Tutorial.coach_dwell_ms(state)
		var elapsed_ms := Time.get_ticks_msec() - _tutorial_step_entered_ms
		if _tutorial_step_frames >= 2 and elapsed_ms >= dwell_ms:
			_tutorial_pulse_step_sim()
		Tutorial.consider_mini(catalog, state)
	if step.is_empty():
		guide.hide_mark()
		return
	var target_name := Tutorial.target_for(state, _tutorial_ctx())
	var target := _find_tutorial_target(target_name)
	_uncover(target)
	var where := Tutorial.progress(state)
	guide.follow(step, where.x, where.y, Tutorial.skip_allowed(state), target)


func _uncover(target: Control) -> void:
	for card in [crew_card, picker, lab_card, rebirth_card, battle]:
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
	if target_name.begins_with("SquadPlus_"):
		for child in find_children("SquadPlus_*", "Button", true, false):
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
	var step := Tutorial.current(state)
	if step.is_empty():
		return
	if str(step.get("id", "")) == "results" and battle != null and battle.visible and not battle.showing_results():
		battle.skip()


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
			_speed_plots(false)
		"speed_all":
			_speed_plots(true)
		"grant_upgrade":
			_grant_cost("extra_gray_matter")
		"grant_plot":
			_grant_cost("extra_plot")
		"arm_raid":
			_arm_raid()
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


func _grant_cost(id: String) -> void:
	var price := Farm.cost(catalog, state, id)
	if price < 0.0:
		return
	var upgrade: Dictionary = catalog.upgrades[id]
	if str(upgrade.get("currency", "")) == "brains":
		state.brains = maxf(state.brains, price)
	else:
		state.coins = maxf(state.coins, price)


func _arm_raid() -> void:
	if not catalog.rules.has("battle"):
		return
	var rules: Dictionary = catalog.rules.battle
	state.grown = maxi(state.grown, int(rules.get("unlock_grown", 1)))
	state.raid_wait = 0.0
	var crop_id := "shambler_russet"
	if not state.plots.is_empty():
		crop_id = str(state.plots[0].get("crop_id", crop_id))
	state.army[crop_id] = maxi(int(state.army.get(crop_id, 0)), 4)


func _grant_research() -> void:
	var recipe_id := state.tutorial_focus
	if recipe_id == "" or not catalog.mutations.has(recipe_id):
		return
	var recipe: Dictionary = catalog.mutations[recipe_id]
	state.brains = maxf(state.brains, float(recipe.get("brains", 0)))
	state.coins = maxf(state.coins, float(recipe.get("coins", 0)))


func _note_wallet_gain() -> void:
	if state == null:
		return
	if _wallet_baseline < 0.0:
		_wallet_baseline = state.brains
		return
	if state.brains > _wallet_baseline + 0.0001:
		_note_tutorial("wallet_updated")
	_wallet_baseline = maxf(_wallet_baseline, state.brains)


func _tutorial_allows(event_name: String) -> bool:
	if state == null or not Tutorial.active(state):
		return true
	return str(Tutorial.current(state).get("event", "")) == event_name


func _tutorial_skips_spend_confirm(upgrade_id: String) -> bool:
	if state == null or state.tutorial_done:
		return false
	var step := Tutorial.current(state)
	if step.is_empty():
		return false
	if str(step.get("id", "")) != "buy_upgrade":
		return false
	return str(step.get("target", "")) == "Buy_" + upgrade_id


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
		_stamp_and_save()


func _on_tutorial_ack() -> void:
	_note_tutorial("acknowledge")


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


func _on_results_dismiss() -> void:
	if battle != null:
		battle.dismiss_results_overlay()
		battle.visible = false
	if state == null:
		return
	var step := Tutorial.current(state)
	if step.is_empty():
		return
	match str(step.get("event", "")):
		"huddled":
			_note_tutorial("huddled")
		"results_seen":
			_note_tutorial("results_seen")


func _open_crew() -> void:
	if crew_card == null or catalog == null or state == null:
		return
	if picker != null:
		picker.visible = false
	if lab_card != null:
		lab_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	if battle != null and battle.showing_results():
		battle.visible = false
	crew_card.open(catalog, state, settings)
	_set_nav("collection")
	_cue(SoundTable.PANEL)
	Tutorial.ack_badge(state, "collection")
	_note_tutorial("collection_opened")


func _open_rebirth() -> void:
	if rebirth_card == null or catalog == null or state == null:
		return
	if picker != null:
		picker.visible = false
	if crew_card != null:
		crew_card.visible = false
	if lab_card != null:
		lab_card.visible = false
	if battle != null and battle.showing_results():
		battle.visible = false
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
	if picker != null:
		picker.visible = false
	if crew_card != null:
		crew_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	if battle != null and battle.showing_results():
		battle.visible = false
	lab_card.open(catalog, state, settings)
	_cue(SoundTable.PANEL)
	Tutorial.ack_badge(state, "lab")
	_note_tutorial("lab_opened")


func _on_battle_finished(sim: Dictionary) -> void:
	var receipt := Raid.settle_raid(catalog, state, sim)
	if not bool(receipt.ok):
		return
	_stamp_and_save()
	view.refresh()
	battle.show_results(receipt)
	_cue(SoundTable.PANEL)


func _on_collect(index: int) -> void:
	var result := Farm.collect_plot(catalog, state, index)
	if not bool(result.ok):
		view.set_status("Still cooking. The dirt is not rushed.")
		return
	view.show_scoop([{
		"index": index,
		"brains": float(result.brains),
		"coins": float(result.coins),
		"crop_id": str(result.crop_id),
	}], settings)
	_cue(SoundTable.HARVEST)
	view.set_status("Harvested a %s." % str(catalog.crops[str(result.crop_id)].name))
	view.refresh()
	_stamp_and_save()


func _on_buy(id: String, quantity: int = 1, max_buy: bool = false) -> void:
	var quote := Farm.quote_batch(catalog, state, id, 0 if max_buy else maxi(1, quantity), max_buy)
	if int(quote.get("quantity", 0)) < 1:
		view.set_status("That costs more than the dirt has coughed up.")
		return
	var qty := int(quote.quantity)
	var total := float(quote.total_cost)
	if GameSettings.needs_confirm(settings, total) and not _tutorial_skips_spend_confirm(id):
		pending_buy = id
		pending_buy_qty = qty
		var upgrade: Dictionary = catalog.upgrades[id]
		var cur := str(upgrade.currency)
		confirm_body.text = "Spend on %s?" % str(upgrade.name)
		var path := UpgradeConfirm.icon_path(id)
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
		confirm_icon.texture = tex
		confirm_icon.visible = tex != null
		var effect := UpgradeConfirm.effect_delta_batch(catalog, state, id, qty) if qty > 1 else UpgradeConfirm.effect_delta(catalog, state, id)
		if effect == "":
			effect = UpgradeCopy.line(upgrade)
		if qty > 1:
			effect = "Buy %d levels. %s" % [qty, effect]
		var cost_str := "%s %s" % [BigNumber.format_shop(total, settings.number_format), cur]
		confirm_detail.text = "%s. %s" % [effect, cost_str]
		confirm_cost.visible = false
		confirm.visible = true
		_present_dialog(confirm_card)
		return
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
	view.punch_wallet()
	var bought := int(result.get("quantity", 1))
	var after := Farm.level(state, id)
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
	_sync_autosave_timer()
	if not capture:
		GameSettings.save_to(settings)
	_snap_press()
	view.refresh()


func _toggle_settings() -> void:
	menu.visible = not menu.visible
	if menu.visible:
		menu.show_tab(menu.tab)
		_raise_pause()
		_reveal_settings()


func _apply_theme() -> void:
	var px := DisplayScale.font_size(settings.ui_scale, settings.text_size, DisplayServer.screen_get_scale())
	var next := ShellTheme.build(px)
	self.theme = next
	for node in [title, view, menu, picker, crew_card, lab_card, rebirth_card, battle, away, confirm, notice]:
		if node != null:
			node.theme = next


static func away_time_label(applied_seconds: float) -> String:
	if applied_seconds < 1.0:
		return "No away time counted."
	var minutes := int(floor(applied_seconds / 60.0))
	if minutes < 1:
		return "Counted under 1 min."
	return "Counted %d min." % minutes


static func away_body_text(report: Dictionary, number_format: String) -> String:
	var cap_note := ""
	if bool(report.get("capped", false)):
		cap_note = " The nap hit its cap."
	return "%s%s\nBrains +%s\nCoins +%s\nHarvests %s" % [
		away_time_label(float(report.get("applied_seconds", 0.0))),
		cap_note,
		BigNumber.format(float(report.get("brains", 0.0)), number_format),
		BigNumber.format(float(report.get("coins", 0.0)), number_format),
		str(report.get("cycles", 0)),
	]


func _show_away(report: Dictionary) -> void:
	if capture or OS.get_environment("SPUD_PROOF") == "1":
		return
	var format_name := "short" if settings == null else settings.number_format
	away_body.text = away_body_text(report, format_name)
	if guide != null:
		guide.hide_mark()
	away.visible = true
	away.z_index = 85
	_present_dialog(away_card)


func _build_away(overlay: CanvasLayer) -> void:
	away = _dimmer("AwayPopup")
	overlay.add_child(away)
	away_card = _dialog_card()
	away_card.name = "AwayCard"
	away.add_child(away_card)
	var box := _dialog_box(away_card)
	var title := Label.new()
	title.name = "AwayTitle"
	title.text = "While you were away"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.clip_text = false
	box.add_child(title)
	away_body = Label.new()
	away_body.name = "AwayBody"
	away_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	away_body.clip_text = false
	box.add_child(away_body)
	var dismiss := Button.new()
	dismiss.name = "AwayDismiss"
	ShellTheme.paint(dismiss, "primary", "Back to farm")
	dismiss.pressed.connect(_on_away_dismiss)
	box.add_child(dismiss)


func _on_away_dismiss() -> void:
	if away != null:
		away.visible = false
	_sync_tutorial()


func _build_confirm(overlay: CanvasLayer) -> void:
	confirm = _dimmer("ConfirmSpend")
	overlay.add_child(confirm)
	confirm_card = _dialog_card()
	confirm.add_child(confirm_card)
	var box := _dialog_box(confirm_card)
	confirm_body = Label.new()
	confirm_body.name = "ConfirmTitle"
	confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_body.clip_text = false
	box.add_child(confirm_body)
	var detail_row := HBoxContainer.new()
	detail_row.add_theme_constant_override("separation", 16)
	detail_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.add_child(detail_row)
	confirm_icon = TextureRect.new()
	confirm_icon.name = "ConfirmIcon"
	confirm_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	confirm_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	confirm_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	confirm_icon.custom_minimum_size = Vector2(48, 48)
	detail_row.add_child(confirm_icon)
	var detail_col := VBoxContainer.new()
	detail_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_col.add_theme_constant_override("separation", 4)
	detail_row.add_child(detail_col)
	confirm_detail = Label.new()
	confirm_detail.name = "ConfirmEffect"
	confirm_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_col.add_child(confirm_detail)
	confirm_cost = Label.new()
	confirm_cost.name = "ConfirmCost"
	ShellTheme.style_body(confirm_cost, 20, true, Color("ffe14d"))
	detail_col.add_child(confirm_cost)
	var row := HBoxContainer.new()
	row.name = "ConfirmActions"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var no := Button.new()
	no.name = "ConfirmNo"
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.paint(no, "secondary", "Keep it")
	no.pressed.connect(func() -> void:
		pending_buy = ""
		pending_buy_qty = 1
		confirm.visible = false
	)
	row.add_child(no)
	var yes := Button.new()
	yes.name = "ConfirmYes"
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ShellTheme.paint(yes, "primary", "Spend it")
	yes.pressed.connect(func() -> void:
		var id := pending_buy
		pending_buy = ""
		confirm.visible = false
		if id != "":
			_commit_buy(id)
	)
	row.add_child(yes)


func _build_offer(overlay: CanvasLayer) -> void:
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


func _farm_modal_open() -> bool:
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
	_try_pending_raid_results()
	_sync_tutorial()
	_stamp_and_save()


func _decline_tutorial_offer() -> void:
	if state == null:
		return
	Tutorial.decline_offer(state)
	if offer != null:
		offer.visible = false
	_offer_open = false
	_try_pending_raid_results()
	_sync_tutorial()
	_stamp_and_save()


func _build_notice(overlay: CanvasLayer) -> void:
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
	ShellTheme.paint(close, "primary", "Fine")
	close.pressed.connect(func() -> void: notice.visible = false)
	box.add_child(close)


func _show_notice(text: String) -> void:
	if find_row != null:
		find_row.visible = false
	notice_body.visible = true
	notice_body.text = text
	notice_card.custom_minimum_size = Vector2(520, 280)
	notice.visible = true
	_present_dialog(notice_card)


func _show_find(text: String, role_id: String) -> void:
	notice_body.visible = false
	find_row.visible = true
	find_title.text = text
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
	notice.visible = true
	ShellLayout.center_on(notice_card, width)
	PanelMotion.reveal(notice_card, settings)
	_cue(SoundTable.PANEL)
	if state != null:
		state.collection_focus = role_id


func _try_pending_raid_results() -> void:
	if _pending_raid.is_empty() or capture or catalog == null or battle == null:
		return
	if state != null and state.tutorial_offer:
		return
	if offer != null and offer.visible:
		return
	battle.catalog = catalog
	battle.settings = settings
	battle.show_results(_pending_raid)
	_cue(SoundTable.PANEL)
	_pending_raid = {}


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
		return
	if notice != null and notice.visible:
		return
	var found_ids := state.pending_finds.duplicate()
	var names := PackedStringArray()
	for id in found_ids:
		var crop_id := str(id)
		if catalog.crops.has(crop_id):
			names.append(str(catalog.crops[crop_id].name))
	state.pending_finds = PackedStringArray()
	if names.is_empty():
		return
	var line := "You found %s." % ", ".join(names)
	if notice == null or find_row == null:
		return
	_show_find(line, str(found_ids[0]))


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
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.custom_minimum_size = Vector2(520, 280)
	return card


func _dialog_box(card: Panel) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 28)
	card.add_child(margin)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	return box


func _present_dialog(card: Control) -> void:
	if card == null:
		return
	var width := ShellLayout.reading_width(_font_px())
	var inner := maxf(0.0, width - 56.0)
	_size_labels(card, inner)
	ShellLayout.center_on(card, width)
	var actions := card.find_child("ConfirmActions", true, false) as Control
	if actions != null:
		actions.custom_minimum_size.x = inner
	PanelMotion.reveal(card, settings)
	_cue(SoundTable.PANEL)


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
	if _hover != null and not is_instance_valid(_hover):
		_hover = null
	if _pressed != null and not is_instance_valid(_pressed):
		_pressed = null
	var under := get_viewport().gui_get_hovered_control() as BaseButton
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
		var under := get_viewport().gui_get_hovered_control() as BaseButton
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
