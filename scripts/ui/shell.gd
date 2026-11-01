extends Control

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var view: FarmView
var menu: SettingsMenu
var picker: RaidPicker
var crew_card: CrewCard
var lab_card: LabCard
var rebirth_card: RebirthCard
var battle: BattleView
var away: Panel
var away_body: Label
var confirm: Panel
var confirm_body: Label
var notice: Panel
var notice_body: Label
var pending_buy := ""
var autosave_accum := 0.0
var sim_scale := 1.0
var paused := false
var focused := true
var capture := false


func _ready() -> void:
	capture = OS.get_environment("SPUD_CAPTURE") == "1"
	get_window().title = GameTitle.NAME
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
	SettingsApply.apply_binds(settings)
	SettingsApply.apply_display(settings, get_window())
	_apply_theme()
	state = SaveGame.load_or_new(catalog)
	var now := int(Time.get_unix_time_from_system())
	var report := Farm.resume(catalog, state, now)
	var pending := Raid.finish_pending(catalog, state)
	if not capture:
		SaveGame.write(state)
	view = FarmView.new()
	view.name = "FarmView"
	view.set_anchors_preset(PRESET_FULL_RECT)
	add_child(view)
	view.setup(catalog, state, settings)
	view.collect_plot.connect(_on_collect)
	view.buy_upgrade.connect(_on_buy)
	view.scoop_requested.connect(_on_scoop)
	view.raid_requested.connect(_on_raid_button)
	view.crew_requested.connect(_open_crew)
	view.rebirth_requested.connect(_open_rebirth)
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
	menu.set_anchors_preset(PRESET_FULL_RECT)
	overlay.add_child(menu)
	menu.setup(settings, DisplayServer.screen_get_size())
	menu.closed.connect(func() -> void: menu.visible = false)
	menu.changed.connect(_on_settings_changed)
	picker = RaidPicker.new()
	picker.name = "RaidPicker"
	picker.visible = false
	picker.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(picker)
	picker.march.connect(_on_march)
	picker.closed.connect(func() -> void: picker.visible = false)
	crew_card = CrewCard.new()
	crew_card.name = "CrewCard"
	crew_card.visible = false
	crew_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(crew_card)
	crew_card.closed.connect(func() -> void: crew_card.visible = false)
	crew_card.changed.connect(_on_crew_changed)
	lab_card = LabCard.new()
	lab_card.name = "LabCard"
	lab_card.visible = false
	lab_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(lab_card)
	lab_card.closed.connect(func() -> void: lab_card.visible = false)
	lab_card.changed.connect(_on_crew_changed)
	rebirth_card = RebirthCard.new()
	rebirth_card.name = "RebirthCard"
	rebirth_card.visible = false
	rebirth_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(rebirth_card)
	rebirth_card.closed.connect(func() -> void: rebirth_card.visible = false)
	rebirth_card.changed.connect(_on_crew_changed)
	battle = BattleView.new()
	battle.name = "BattleView"
	battle.visible = false
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(battle)
	battle.finished.connect(_on_battle_finished)
	battle.dismissed.connect(func() -> void: battle.visible = false)
	if bool(pending.get("ok", false)) and not capture:
		view.refresh()
		battle.catalog = catalog
		battle.settings = settings
		battle.show_results(pending)
	if settings.show_offline_popup and int(report.cycles) > 0 and not capture:
		_show_away(report)
	if capture:
		view.pose_for_shot()


func open_settings_tab(tab_name: String) -> void:
	if menu == null:
		return
	away.visible = false
	confirm.visible = false
	notice.visible = false
	menu.visible = true
	menu.show_tab(tab_name)


func apply_window_size(size: Vector2i) -> void:
	settings.resolution = size
	settings.window_mode = "windowed"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	SettingsApply.apply_display(settings, get_window())
	_apply_theme()


func _process(delta: float) -> void:
	if state == null or catalog == null or catalog.error != "":
		return
	if not paused:
		Farm.advance(catalog, state, delta * sim_scale)
	if battle != null and battle.visible:
		battle.paused = paused
	if view != null:
		view.refresh()
	if capture:
		return
	autosave_accum += delta
	if autosave_accum >= settings.autosave_seconds:
		autosave_accum = 0.0
		_stamp_and_save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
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


func _unhandled_input(event: InputEvent) -> void:
	if settings == null or menu == null:
		return
	if event is InputEventKey and menu.visible and menu.handle_key(event as InputEventKey):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("settings_back"):
		if battle != null and battle.showing_results():
			battle.visible = false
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
		elif menu.visible:
			menu.visible = false
		else:
			menu.visible = true
			menu.show_tab(menu.tab)
		return
	if not menu.visible:
		if event.is_action_pressed("collect_all"):
			_on_scoop()
		elif event.is_action_pressed("open_upgrades"):
			view.set_status("The shop is the row of questionable improvements.")
		elif event.is_action_pressed("open_mutation_lab"):
			_open_lab()
		elif event.is_action_pressed("open_workers"):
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
			_on_battle_key()
		elif event.is_action_pressed("screenshot"):
			_save_screenshot()
		elif event.is_action_pressed("ability_1"):
			if _battle_running():
				battle.press_rally()
		elif event.is_action_pressed("ability_2"):
			if _battle_running():
				battle.press_cheer()
	elif event.is_action_pressed("cycle_tabs"):
		menu.cycle_tab()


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
		view.set_status("The pile is empty. Scoop a few more.")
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
	picker.open(catalog, state)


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
	var town := Raid.town_by_id(catalog, town_id)
	var sim := Raid.make_sim(catalog, state, squad, town)
	_stamp_and_save()
	battle.begin(catalog, settings, sim, str(town.get("name", town_id)))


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
	var squad: Dictionary = Raid._auto_squad(catalog, state)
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


func pose_results_shot() -> void:
	if battle == null or battle.sim.is_empty():
		return
	battle.hold = false
	if str(battle.sim.get("outcome", "")) == "" or state.active_raid != null:
		battle.skip()


func _on_crew_changed() -> void:
	_stamp_and_save()
	if view != null:
		view.refresh()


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
	crew_card.open(catalog, state)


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
	rebirth_card.open(catalog, state)


func _open_lab() -> void:
	if lab_card == null or catalog == null or state == null:
		return
	if picker != null:
		picker.visible = false
	if crew_card != null:
		crew_card.visible = false
	if rebirth_card != null:
		rebirth_card.visible = false
	if battle != null and battle.showing_results():
		battle.visible = false
	lab_card.open(catalog, state)


func _on_battle_finished(sim: Dictionary) -> void:
	var receipt := Raid.settle_raid(catalog, state, sim)
	if not bool(receipt.ok):
		return
	_stamp_and_save()
	view.refresh()
	battle.show_results(receipt)


func _on_collect(index: int) -> void:
	var result := Farm.collect_plot(catalog, state, index)
	if not bool(result.ok):
		view.set_status("Still cooking. The dirt is not rushed.")
		return
	var motion := settings.screen_shake and not settings.reduced_flashing
	var juice := not settings.reduced_flashing
	view.play_harvest(index, juice)
	view.shake(motion)
	view.set_status("Scooped a %s." % str(catalog.crops[str(result.crop_id)].name))
	_stamp_and_save()


func _on_scoop() -> void:
	var ready: Array[int] = []
	var n := Farm.plot_count(catalog, state)
	for i in n:
		if Farm.is_ready(catalog, state, i):
			ready.append(i)
	var result := Farm.collect_ready(catalog, state)
	if not bool(result.ok):
		view.set_status("Nothing is ripe.")
		return
	var juice := not settings.reduced_flashing
	for index in ready:
		view.play_harvest(index, juice)
	view.shake(settings.screen_shake and juice)
	view.set_status("Scooped %d. The eyes were decorative. Probably." % int(result.count))
	_stamp_and_save()


func _on_buy(id: String) -> void:
	var price := Farm.cost(catalog, state, id)
	if GameSettings.needs_confirm(settings, price):
		pending_buy = id
		var upgrade: Dictionary = catalog.upgrades[id]
		confirm_body.text = "Spend %s %s on %s?" % [
			BigNumber.format(price, settings.number_format),
			str(upgrade.currency),
			str(upgrade.name),
		]
		confirm.visible = true
		return
	_commit_buy(id)


func _commit_buy(id: String) -> void:
	var before := Farm.level(state, id)
	var result := Farm.buy(catalog, state, id)
	if not bool(result.ok):
		view.set_status("That costs more than the dirt has coughed up.")
		return
	view.set_status("%s is now level %d." % [str(catalog.upgrades[id].name), before + 1])
	_stamp_and_save()


func _stamp_and_save() -> void:
	if state == null or capture:
		return
	state.saved_at = int(Time.get_unix_time_from_system())
	SaveGame.write(state)


func _on_settings_changed() -> void:
	SettingsApply.apply_audio(settings, focused)
	SettingsApply.apply_binds(settings)
	SettingsApply.apply_display(settings, get_window())
	_apply_theme()
	if not capture:
		GameSettings.save_to(settings)
	view.refresh()


func _toggle_settings() -> void:
	menu.visible = not menu.visible
	if menu.visible:
		menu.show_tab(menu.tab)


func _apply_theme() -> void:
	var theme := Theme.new()
	theme.default_font_size = DisplayScale.font_size(settings.ui_scale, settings.text_size, DisplayServer.screen_get_scale())
	self.theme = theme


func _show_away(report: Dictionary) -> void:
	var minutes := int(float(report.applied_seconds) / 60.0)
	var cap_note := ""
	if bool(report.capped):
		cap_note = " The nap hit its cap."
	away_body.text = "Counted %d min.%s\nBrains +%s\nCoins +%s\nHarvests %s" % [
		minutes,
		cap_note,
		BigNumber.format(float(report.brains), settings.number_format),
		BigNumber.format(float(report.coins), settings.number_format),
		str(report.cycles),
	]
	away.visible = true


func _build_away(overlay: CanvasLayer) -> void:
	away = Panel.new()
	away.name = "AwayPopup"
	away.visible = false
	away.set_anchors_preset(PRESET_FULL_RECT)
	var dim := StyleBoxFlat.new()
	dim.bg_color = Color(0, 0, 0, 0.55)
	away.add_theme_stylebox_override("panel", dim)
	overlay.add_child(away)
	var card := Panel.new()
	card.name = "AwayCard"
	card.set_anchors_preset(PRESET_CENTER)
	card.custom_minimum_size = Vector2(300, 150)
	card.offset_left = -150
	card.offset_top = -80
	card.offset_right = 150
	card.offset_bottom = 80
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("241c16")
	card_style.set_border_width_all(1)
	card_style.border_color = Color("c6d36a")
	card.add_theme_stylebox_override("panel", card_style)
	away.add_child(card)
	var title := Label.new()
	title.name = "AwayTitle"
	title.text = "While you were away"
	title.position = Vector2(16, 12)
	title.add_theme_color_override("font_color", Color("f0e2c8"))
	card.add_child(title)
	away_body = Label.new()
	away_body.name = "AwayBody"
	away_body.position = Vector2(16, 36)
	away_body.size = Vector2(270, 70)
	away_body.add_theme_color_override("font_color", Color("f0e2c8"))
	card.add_child(away_body)
	var dismiss := Button.new()
	dismiss.name = "AwayDismiss"
	dismiss.text = "Back to the dirt"
	dismiss.position = Vector2(16, 112)
	dismiss.pressed.connect(func() -> void: away.visible = false)
	card.add_child(dismiss)


func _build_confirm(overlay: CanvasLayer) -> void:
	confirm = Panel.new()
	confirm.name = "ConfirmSpend"
	confirm.visible = false
	confirm.set_anchors_preset(PRESET_FULL_RECT)
	var dim := StyleBoxFlat.new()
	dim.bg_color = Color(0, 0, 0, 0.55)
	confirm.add_theme_stylebox_override("panel", dim)
	overlay.add_child(confirm)
	var card := Panel.new()
	card.set_anchors_preset(PRESET_CENTER)
	card.offset_left = -150
	card.offset_top = -55
	card.offset_right = 150
	card.offset_bottom = 55
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241c16")
	style.set_border_width_all(1)
	style.border_color = Color("d4b15a")
	card.add_theme_stylebox_override("panel", style)
	confirm.add_child(card)
	confirm_body = Label.new()
	confirm_body.position = Vector2(12, 12)
	confirm_body.size = Vector2(276, 48)
	confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_body.add_theme_color_override("font_color", Color("f0e2c8"))
	card.add_child(confirm_body)
	var yes := Button.new()
	yes.name = "ConfirmYes"
	yes.text = "Spend it"
	yes.position = Vector2(12, 70)
	yes.pressed.connect(func() -> void:
		var id := pending_buy
		pending_buy = ""
		confirm.visible = false
		if id != "":
			_commit_buy(id)
	)
	card.add_child(yes)
	var no := Button.new()
	no.name = "ConfirmNo"
	no.text = "Keep it"
	no.position = Vector2(120, 70)
	no.pressed.connect(func() -> void:
		pending_buy = ""
		confirm.visible = false
	)
	card.add_child(no)


func _build_notice(overlay: CanvasLayer) -> void:
	notice = Panel.new()
	notice.name = "LaterNotice"
	notice.visible = false
	notice.set_anchors_preset(PRESET_FULL_RECT)
	var dim := StyleBoxFlat.new()
	dim.bg_color = Color(0, 0, 0, 0.55)
	notice.add_theme_stylebox_override("panel", dim)
	overlay.add_child(notice)
	var card := Panel.new()
	card.set_anchors_preset(PRESET_CENTER)
	card.offset_left = -170
	card.offset_top = -45
	card.offset_right = 170
	card.offset_bottom = 45
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241c16")
	style.set_border_width_all(1)
	style.border_color = Color("3d342c")
	card.add_theme_stylebox_override("panel", style)
	notice.add_child(card)
	notice_body = Label.new()
	notice_body.position = Vector2(12, 12)
	notice_body.size = Vector2(316, 36)
	notice_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_body.add_theme_color_override("font_color", Color("f0e2c8"))
	card.add_child(notice_body)
	var close := Button.new()
	close.text = "Fine"
	close.position = Vector2(12, 52)
	close.pressed.connect(func() -> void: notice.visible = false)
	card.add_child(close)


func _show_notice(text: String) -> void:
	notice_body.text = text
	notice.visible = true


func _save_screenshot() -> void:
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var image := get_viewport().get_texture().get_image()
	if image == null:
		return
	image.save_png("user://screenshots/shot-%d.png" % int(Time.get_unix_time_from_system()))
	view.set_status("Screenshot filed.")
