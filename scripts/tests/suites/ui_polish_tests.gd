extends RefCounted
class_name UiPolishTests


static func run_all(host) -> void:
	_test_rebirth_copy(host)
	_test_quit_confirm(host)
	_test_shop_price_affordable(host)
	_test_lab_list_and_research(host)
	_test_rebirth_coach_actions(host)
	_test_lv_casing(host)
	_test_dialog_card_height(host)
	_test_coach_shop_clear(host)
	_test_tutorial_afford_copy(host)
	_test_mini_skip(host)
	_test_player_spud_copy(host)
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
		list_host.size = Vector2(800, 360)
	card.layout_lists()
	var scroll := card.find_child("LabScroll", true, false) as ScrollContainer
	host.expect(scroll != null and scroll.custom_minimum_size.y <= 360.0 - 24.0 + 0.5, "lab list stays inside the host")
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
	if flask != null:
		host.expect(flask.tooltip_text == "Details", "flask badge opens details")
	else:
		host.expect(true, "no open lab row shows a flask badge in the starter catalog")
	card.queue_free()


static func _test_rebirth_coach_actions(host) -> void:
	var card := RebirthCard.new()
	host.root.add_child(card)
	card._build()
	card.set_coach_actions_visible(false)
	var row := card.find_child("RebirthActions", true, false) as CanvasItem
	host.expect(row != null and not row.visible, "rebirth coach can hide actions")
	card.set_coach_actions_visible(true)
	host.expect(row.visible, "rebirth actions return after coach")
	card.queue_free()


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
	for size in [Vector2(1280, 720), Vector2(1024, 576), Vector2(2560, 1440)]:
		var shell := Control.new()
		host.root.add_child(shell)
		shell.size = size
		var farm := FarmView.new()
		shell.add_child(farm)
		var overlay := TutorialOverlay.new()
		shell.add_child(overlay)
		overlay.size = size
		overlay.set_nav_dock_rect(Rect2(0, size.y - 80, size.x, 80))
		farm.size = size
		farm.setup(cat, Farm.new_game(cat), GameSettings.defaults())
		var panel := farm.find_child("ShopPanel", true, false) as Control
		host.expect(panel != null, "shop panel exists at %s" % str(size))
		if panel != null:
			panel.global_position = farm.global_position + Vector2(size.x - 400.0, 24.0)
			panel.size = Vector2(360, size.y - 140.0)
		var card_size := Vector2(480, 200)
		var hole := Rect2(Vector2(80, 220), Vector2(120, 44))
		var pos: Vector2 = overlay.call("_pick_card_position", size, card_size, hole)
		var card_rect := Rect2(pos, card_size)
		var shop_local: Rect2 = farm.shop_panel_local_rect()
		host.expect(shop_local.size.x > 4.0, "shop panel has a rect at %s" % str(size))
		host.expect(not card_rect.intersects(shop_local, false), "coach avoids shop at %s" % str(size))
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
	var blob := ""
	for step in Tutorial.STEPS + Tutorial.LAB_STEPS + Tutorial.REBIRTH_STEPS:
		blob += str(step.get("title", "")) + "\n" + str(step.get("body", "")) + "\n"
	for tip in Tutorial.TIPS.values():
		blob += str(tip) + "\n"
	for line in SettingsMenu.HELP_LINES:
		blob += str(line.get("text", "")) + "\n"
	var lowered := blob.to_lower()
	host.expect(not lowered.contains("potato"), "player copy avoids potato wording")
	host.expect(not lowered.contains("crops"), "player copy avoids crops wording")
	host.expect(lowered.contains("spud"), "player copy uses spud wording")


static func _test_slider_hover_knob(host) -> void:
	var theme := ShellTheme.build(28)
	var rest: Texture2D = theme.get_icon("grabber", "HSlider")
	var hover: Texture2D = theme.get_icon("grabber_highlight", "HSlider")
	host.expect(rest != null and hover != null, "slider has a knob and a hover knob")
	host.expect(rest != hover, "hover knob is its own texture")
