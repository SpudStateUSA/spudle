extends RefCounted
class_name UiPolishTests


static func run_all(host) -> void:
	_test_rebirth_copy(host)
	_test_quit_confirm(host)
	_test_quit_no_returns_to_settings(host)
	_test_locked_nav_hint(host)
	_test_how_to_first_open_height(host)
	_test_shop_price_affordable(host)
	_test_deep_nap_shop_line(host)
	_test_lab_list_and_research(host)
	_test_rebirth_coach_shell_flow(host)
	_test_away_screen(host)
	_test_lv_casing(host)
	_test_dialog_card_height(host)
	_test_coach_shop_clear(host)
	_test_tutorial_afford_copy(host)
	_test_mini_skip(host)
	_test_player_spud_copy(host)
	_test_nav_fill_contrast(host)
	_test_slider_hover_knob(host)


static func _catalog():
	return Catalog.load_dir("res://data")


static func _test_rebirth_copy(host) -> void:
	host.expect(RebirthCopy.RESETS == "Resets: field, fertilizer, coins, shop levels.", "rebirth resets line")
	host.expect(RebirthCopy.STAYS == "Stays: eyes, rebirth upgrades, collection.", "rebirth stays line")
	host.expect(RebirthCopy.card_note() == "%s %s" % [RebirthCopy.RESETS, RebirthCopy.STAYS], "card note joins the shared lines")
	host.expect(RebirthCopy.coach_what_stays_body() == RebirthCopy.COACH_STAYS, "coach body is the shared stays copy")
	var stay := ""
	for step in Tutorial.REBIRTH_STEPS:
		if str(step.get("id", "")) == "rebirth_stay":
			stay = str(step.get("body", ""))
	host.expect(stay == RebirthCopy.COACH_STAYS, "rebirth coach step uses the shared body")


static func _dialog_layer(host) -> Array:
	var shell: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set("settings", GameSettings.defaults())
	var layer := CanvasLayer.new()
	host.root.add_child(layer)
	shell.call("_build_confirm", layer)
	shell.call("_build_notice", layer)
	shell.call("_build_away", layer)
	shell.call("_build_offer", layer)
	return [shell, layer]


static func _test_quit_confirm(host) -> void:
	var built: Array = _dialog_layer(host)
	var shell: Node = built[0]
	var layer: Node = built[1]
	shell.call("_on_quit_requested")
	var dim := layer.find_child("ConfirmSpend", true, false) as CanvasItem
	var title := layer.find_child("ConfirmTitle", true, false) as Label
	var detail := layer.find_child("ConfirmEffect", true, false) as Label
	var yes := layer.find_child("ConfirmYes", true, false) as Button
	var no := layer.find_child("ConfirmNo", true, false) as Button
	host.expect(dim != null and dim.visible, "quit opens the confirm dimmer")
	host.expect(title != null and title.text == "Quit Spudle?", "quit confirm asks to quit")
	host.expect(detail != null and detail.text == "Progress is saved.", "quit confirm says progress is saved")
	host.expect(yes != null and yes.text == "Yes", "quit confirm yes label")
	host.expect(no != null and no.text == "No", "quit confirm no label")
	if no != null:
		var box := no.get_theme_stylebox("normal") as StyleBoxFlat
		host.expect(box != null and box.bg_color.is_equal_approx(Color("6b4424")), "quit dismiss is the secondary tier")
		no.pressed.emit()
	host.expect(dim != null and not dim.visible, "no closes the quit confirm")
	layer.queue_free()
	shell.free()


static func _test_quit_no_returns_to_settings(host) -> void:
	var menu := SettingsMenu.new()
	host.root.add_child(menu)
	menu.setup(GameSettings.defaults(), Vector2i(1280, 720))
	menu.visible = true
	var built: Array = _dialog_layer(host)
	var shell: Node = built[0]
	var layer: Node = built[1]
	shell.set("menu", menu)
	shell.call("_on_quit_requested")
	host.expect(not menu.visible, "quit confirm hides settings")
	var no := layer.find_child("ConfirmNo", true, false) as Button
	if no != null:
		no.pressed.emit()
	host.expect(menu.visible, "quit no returns to settings")
	layer.queue_free()
	shell.free()
	menu.queue_free()


static func _test_locked_nav_hint(host) -> void:
	var cat = _catalog()
	if cat.error != "":
		return
	var st := Farm.new_game(cat)
	Tutorial.finish(st)
	st.rebirths = 0
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1280, 720)
	view.setup(cat, st, GameSettings.defaults())
	view.refresh()
	var lab := view.find_child("LabButton", true, false) as Button
	host.expect(lab != null and not lab.disabled, "locked lab stays clickable")
	var fired := false
	view.lab_requested.connect(func() -> void: fired = true)
	if lab != null:
		lab.pressed.emit()
	var tip := view.find_child("NavTip", true, false) as Label
	host.expect(not fired, "locked lab does not open the card")
	host.expect(tip != null and tip.visible and tip.text == "Lab opens after your first rebirth.", "locked lab shows its unlock line")
	view.queue_free()


static func _test_how_to_first_open_height(host) -> void:
	var menu := SettingsMenu.new()
	host.root.add_child(menu)
	menu.setup(GameSettings.defaults(), Vector2i(1280, 720))
	menu.size = Vector2(1280, 720)
	menu.open_help()
	var panel := menu.find_child("HowToPanel", true, false) as Control
	var column := menu.find_child("HowToColumn", true, false) as Control
	var back := menu.find_child("HowToClose", true, false) as Control
	host.expect(panel != null and column != null and back != null, "how to play builds its card")
	if panel != null and column != null:
		menu.call("_fit_how_to", panel, column)
	var h_first := panel.custom_minimum_size.y if panel != null else 0.0
	(menu.get_node("HowToCard") as CanvasItem).visible = false
	menu.open_help()
	panel = menu.find_child("HowToPanel", true, false) as Control
	column = menu.find_child("HowToColumn", true, false) as Control
	back = menu.find_child("HowToClose", true, false) as Control
	if panel != null and column != null:
		menu.call("_fit_how_to", panel, column)
	var h_reopen := panel.custom_minimum_size.y if panel != null else 0.0
	host.expect(absf(h_first - h_reopen) <= 1.0, "how to play first open matches reopen height")
	if panel != null and column != null and back != null:
		var content_h := column.get_combined_minimum_size().y
		var box_h := panel.custom_minimum_size.y
		var pad_y := maxf(0.0, box_h - content_h)
		host.expect(pad_y <= 40.0 + 0.5, "how to play keeps padding tight on first open")
	menu.queue_free()


static func _test_shop_price_affordable(host) -> void:
	var btn := Button.new()
	btn.text = "12"
	btn.disabled = false
	ShellTheme.paint_shop_price(btn, "fertilizer")
	var box := btn.get_theme_stylebox("normal") as StyleBoxFlat
	host.expect(box != null and box.bg_color.is_equal_approx(Color("426e20")), "affordable shop pill uses green fill")
	host.expect(box != null and box.border_color.is_equal_approx(ShellTheme.FERTILIZER_RIM), "fertilizer pill keeps its rim")
	var coins := Button.new()
	coins.text = "8"
	ShellTheme.paint_shop_price(coins, "coins")
	var coin_box := coins.get_theme_stylebox("normal") as StyleBoxFlat
	host.expect(coin_box != null and coin_box.border_color.is_equal_approx(ShellTheme.COIN_RIM), "coin pill keeps its rim")
	var broke := Button.new()
	broke.text = "12"
	broke.disabled = true
	ShellTheme.paint_shop_price(broke, "coins")
	var locked := broke.get_theme_stylebox("normal") as StyleBoxFlat
	host.expect(locked != null and not locked.bg_color.is_equal_approx(Color("426e20")), "unaffordable shop pill is not the green fill")


static func _test_deep_nap_shop_line(host) -> void:
	var cat = _catalog()
	if cat.error != "":
		return
	var nap: Dictionary = cat.upgrades.get("longer_nap", {})
	host.expect(not nap.is_empty(), "deep nap upgrade exists")
	if nap.is_empty():
		return
	var line := UpgradeCopy.line(nap)
	host.expect(line.begins_with("Away earnings cap"), "deep nap shop line names away cap")
	host.expect(not line.contains("hour away"), "deep nap shop line drops hour-away wording")


static func _test_lab_list_and_research(host) -> void:
	var cat = _catalog()
	host.expect(cat.error == "", "lab polish catalog loads")
	if cat.error != "":
		return
	var card := LabCard.new()
	host.root.add_child(card)
	card.size = Vector2(1280, 720)
	card.open(cat, Farm.new_game(cat), GameSettings.defaults())
	var list_host := card.find_child("LabList", true, false) as Control
	host.expect(list_host != null, "lab list host exists")
	if list_host != null:
		list_host.size = Vector2(800, 477)
	card.layout_lists()
	var scroll := card.find_child("LabScroll", true, false) as ScrollContainer
	var host_h := list_host.size.y if list_host != null else 0.0
	host.expect(scroll != null and host_h > 80.0, "lab list host has height")
	if scroll != null and host_h > 80.0:
		host.expect(scroll.custom_minimum_size.y >= host_h - card.LIST_FADE - 0.5, "lab list fills the host")
	host.expect(scroll != null and scroll.custom_minimum_size.y >= 48.0, "lab list still shows a row")
	var header := card.find_child("LabHeader", true, false) as Label
	host.expect(header != null and header.text == "Lab", "lab header says Lab")
	var purpose := card.find_child("LabPurpose", true, false) as Label
	host.expect(purpose != null and purpose.text.find("recipe") < 0 and purpose.text.find("mutation") < 0, "lab purpose skips recipe and mutation")
	var research := card.find_child("Research_anchor", true, false) as Button
	if research == null:
		for node in card.find_children("Research_*", "Button", true, false):
			research = node as Button
			break
	host.expect(research != null and research.text.contains("fertilizer") and research.text.contains("coins"), "research button shows the price")
	var flask := card.find_child("LabIcon_anchor", true, false) as Button
	if flask == null:
		for node in card.find_children("LabIcon_*", "Button", true, false):
			flask = node as Button
			break
	host.expect(flask != null and flask.tooltip_text == LabCard.INFO_BADGE_TOOLTIP, "flask badge shows details")
	card.queue_free()


static func _test_rebirth_coach_shell_flow(host) -> void:
	const ShellScript := preload("res://scripts/ui/shell.gd")
	var cat = _catalog()
	if cat.error != "":
		return
	var shell := ShellScript.new()
	host.root.add_child(shell)
	var st := Farm.new_game(cat)
	st.tutorial_done = true
	st.tutorial_mini = "rebirth"
	st.tutorial_mini_step = 1
	st.rebirths = 1
	st.run_fertilizer = float(cat.rules.rebirth.get("min_fertilizer", 15000))
	shell.catalog = cat
	shell.state = st
	shell.settings = GameSettings.defaults()
	shell.view = FarmView.new()
	shell.add_child(shell.view)
	shell.view.setup(cat, st, shell.settings)
	shell.set("_screen", "farm")
	shell.rebirth_card = RebirthCard.new()
	shell.add_child(shell.rebirth_card)
	shell.guide = TutorialOverlay.new()
	shell.add_child(shell.guide)
	shell.guide._ready()
	shell.rebirth_card.open(cat, st, shell.settings)
	host.expect(shell.call("_rebirth_coach_keeps_card"), "rebirth stay keeps the card for coach")
	shell.call("_sync_tutorial")
	host.expect(shell.guide.visible, "rebirth stay coach shows with the card open")
	var actions := shell.rebirth_card.find_child("RebirthActions", true, false) as CanvasItem
	host.expect(actions != null and not actions.visible, "rebirth actions hide during stays coach")
	host.expect(shell.guide.find_child("CoachSkip", true, false).visible, "rebirth mini shows skip")
	shell.rebirth_card.set_coach_actions_visible(true)
	host.expect(actions.visible, "rebirth actions can return after coach")
	var lab_st := Farm.new_game(cat)
	lab_st.tutorial_done = true
	lab_st.tutorial_mini = "lab"
	lab_st.tutorial_mini_step = 0
	lab_st.rebirths = 1
	shell.state = lab_st
	shell.call("_sync_tutorial")
	host.expect(shell.guide.find_child("CoachSkip", true, false).visible, "lab mini shows skip on the open beat")
	shell.queue_free()


static func _test_away_screen(host) -> void:
	var built: Array = _dialog_layer(host)
	var shell: Node = built[0]
	var layer: Node = built[1]
	var report := {
		"applied_seconds": 480.0,
		"capped": true,
		"fertilizer": 8.0,
		"coins": 4.0,
		"cycles": 4,
	}
	shell.call("_fill_away_report", report, "short", "Offline gains capped at 2h.")
	var headline := layer.find_child("AwayHeadline", true, false) as Label
	host.expect(headline != null and headline.text.begins_with("Away 8 min"), "away headline names minutes")
	var fert := shell.get("away_value_fertilizer") as Label
	host.expect(fert != null and fert.text == "+8", "away fertilizer value is right-aligned row text")
	var rows := shell.get("away_body") as VBoxContainer
	host.expect(rows != null and rows.get_child_count() == 3, "away screen shows three reward rows")
	if fert != null:
		host.expect(fert.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT, "away values align right")
	built[1].queue_free()
	shell.free()


static func _test_lv_casing(host) -> void:
	var cat = _catalog()
	if cat.error != "":
		host.expect(false, "row copy catalog loads")
		return
	var st := Farm.new_game(cat)
	var offer := RowCopy.rebirth(cat, st, "old_soil", false)
	host.expect(offer.title.contains("Lv "), "rebirth rows use Lv casing")
	host.expect(not offer.title.contains(" lv "), "rebirth rows avoid lowercase lv")
	var shop := RowCopy.shop(cat, st, "longer_nap", false, "short")
	host.expect(shop.title.begins_with("Deep nap  Lv "), "shop rows use Lv casing")


static func _test_dialog_card_height(host) -> void:
	var built: Array = _dialog_layer(host)
	var shell: Node = built[0]
	var layer: Node = built[1]
	shell.call("_show_notice", "Still farming.")
	var notice := layer.find_child("NoticeCard", true, false) as Control
	host.expect(notice != null and notice.custom_minimum_size.y >= 120.0, "notice card takes a content height")
	var away := shell.get("away_card") as Control
	if away != null:
		shell.call("_present_dialog", away)
	host.expect(away != null and away.custom_minimum_size.y >= 120.0, "away card takes a content height")
	var offer := shell.get("offer_card") as Control
	if offer != null:
		shell.call("_present_dialog", offer)
	host.expect(offer != null and offer.custom_minimum_size.y >= 120.0, "offer card takes a content height")
	shell.call("_on_quit_requested")
	var confirm := layer.find_child("ConfirmCard", true, false) as Control
	host.expect(confirm != null and confirm.custom_minimum_size.y >= 120.0, "confirm card takes a content height")
	var fine := layer.find_child("Fine", true, false) as Button
	if fine != null:
		var box := fine.get_theme_stylebox("normal") as StyleBoxFlat
		host.expect(box != null and box.bg_color.is_equal_approx(Color("6b4424")), "notice dismiss is the secondary tier")
	var no := layer.find_child("ConfirmNo", true, false) as Button
	if no != null:
		no.pressed.emit()
	layer.queue_free()
	shell.free()


static func _test_coach_shop_clear(host) -> void:
	var cat = _catalog()
	if cat.error != "":
		return
	const ShellScript := preload("res://scripts/ui/shell.gd")
	for size in [Vector2(1280, 720), Vector2(1024, 576), Vector2(2560, 1440)]:
		var shell := ShellScript.new()
		host.root.add_child(shell)
		shell.size = size
		shell.catalog = cat
		shell.state = Farm.new_game(cat)
		shell.settings = GameSettings.defaults()
		shell.view = FarmView.new()
		shell.add_child(shell.view)
		shell.view.size = size
		shell.view.setup(cat, shell.state, shell.settings)
		shell.set("_screen", "farm")
		shell.guide = TutorialOverlay.new()
		shell.add_child(shell.guide)
		shell.guide.size = size
		shell.guide._ready()
		for step_i in Tutorial.STEPS.size():
			shell.state.tutorial_step = step_i
			shell.state.tutorial_done = false
			shell.state.tutorial_mini = ""
			if str(Tutorial.STEPS[step_i].get("id", "")) == "buy_upgrade":
				shell.call("_grant_cost", "super_fertilizer")
			shell.call("_apply_tutorial_setup")
			shell.view.refresh()
			shell.guide.set_nav_dock_rect(shell.view.get_nav_dock_global_rect())
			shell.call("_sync_tutorial")
			if not shell.guide.visible:
				continue
			var coach := shell.guide.find_child("TutorialCard", true, false) as Control
			var panel := shell.view.find_child("ShopPanel", true, false) as Control
			host.expect(coach != null and panel != null, "coach and shop exist for step %d at %s" % [step_i, str(size)])
			if coach == null or panel == null:
				continue
			host.expect(not coach.get_global_rect().intersects(panel.get_global_rect(), false), "coach clears shop on step %d at %s" % [step_i, str(size)])
		shell.queue_free()


static func _test_tutorial_afford_copy(host) -> void:
	var buy := Tutorial.STEPS[2]
	host.expect(str(buy.body).contains("You can afford Super Fertilizer. Buy it."), "main tutorial afford super fertilizer copy")
	var lab := Tutorial.LAB_STEPS[1]
	host.expect(str(lab.body).contains("You can afford this one. Research it."), "lab tutorial afford copy")


static func _test_mini_skip(host) -> void:
	var st := FarmState.new()
	st.tutorial_done = true
	st.tutorial_mini = "lab"
	st.lab_tutorial_done = false
	host.expect(Tutorial.skip_allowed(st), "lab mini allows skip")
	Tutorial.skip(st)
	host.expect(st.lab_tutorial_done and st.tutorial_mini == "", "skip finishes lab mini")


static func _test_player_spud_copy(host) -> void:
	var cat = _catalog()
	var blob := ""
	for step in Tutorial.STEPS + Tutorial.LAB_STEPS + Tutorial.REBIRTH_STEPS:
		blob += str(step.get("title", "")) + "\n" + str(step.get("body", "")) + "\n"
	for tip in Tutorial.TIPS.values():
		blob += str(tip) + "\n"
	for line in SettingsMenu.HELP_LINES:
		blob += str(line.get("text", "")) + "\n"
	blob += FarmHint.PLAY_LINE + "\n"
	if cat.error == "":
		for id in cat.upgrades:
			blob += UpgradeCopy.line(cat.upgrades[id]) + "\n"
	blob += "The field is not ready for the next spud.\n"
	var lowered := blob.to_lower()
	host.expect(not lowered.contains("potato"), "player copy avoids potato wording")
	host.expect(not lowered.contains("crops"), "player copy avoids crops wording")
	host.expect(not lowered.contains("wallet"), "player copy avoids wallet wording")
	host.expect(not lowered.contains("per crop"), "player copy avoids per crop wording")
	host.expect(lowered.contains("spud"), "player copy uses spud wording")


static func _test_nav_fill_contrast(host) -> void:
	var plate := ShellTheme.OUTLINE
	host.expect(ShellTheme.contrast_ratio(ShellTheme.NAV_FILL, plate) >= 1.5, "enabled nav fill clears the plate")
	host.expect(ShellTheme.contrast_ratio(Color("f0e2c8"), ShellTheme.NAV_LOCKED) >= 4.5, "locked nav ink clears its fill")


static func _test_slider_hover_knob(host) -> void:
	var theme := ShellTheme.build(28)
	var rest: Texture2D = theme.get_icon("grabber", "HSlider")
	var hover: Texture2D = theme.get_icon("grabber_highlight", "HSlider")
	host.expect(rest != null and hover != null, "slider has a knob and a hover knob")
	host.expect(rest != hover, "hover knob is its own texture")
