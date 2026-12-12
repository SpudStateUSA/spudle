extends RefCounted
class_name PlaythroughFixesTests

const CrewInfo = preload("res://scripts/ui/crew_info.gd")
const TutorialSpotRing = preload("res://scripts/ui/tutorial_spot_ring.gd")


static func run_all(host) -> void:
	_test_harvest_counts_grown(host)
	_test_shambler_persists_rebirth(host)
	_test_collection_sorts_ladder_order(host)
	_test_tutorial_starts_on_grow(host)
	_test_find_modal_gated_before_collection(host)
	_test_tutorial_coach_dwell(host)
	_test_tutorial_spotlight_ring_not_fill(host)
	_test_tutorial_card_width_stable(host)
	_test_nav_lock_glyph_only_when_locked(host)
	_test_tutorial_nav_all_locked_step1(host)
	_test_grow_spotlight_tracks_soil(host)
	_test_plot_draw_order_matches_with_coach(host)
	_test_rebirth_nav_soft_lock_no_new(host)
	_test_latest_unlock_save_roundtrip(host)
	_test_harvest_does_not_stock_a_pile(host)
	_test_proof_pngs_not_identical(host)
	_test_tutorial_idle_stays_on_step_one(host)
	_test_tutorial_sim_no_auto_events_on_hold(host)
	_test_shell_wallet_gain_gated_on_sim_hold(host)
	_test_tutorial_coach_clear_of_bottom_bar(host)
	_test_tutorial_player_step_order(host)
	_test_nav_tip_clear_of_bottom_bar(host)
	_test_nav_tip_after_skip(host)
	_test_nav_tip_after_tutorial_done(host)
	if host.has_method("queue_ptfix_main_raid_badge"):
		host.call("queue_ptfix_main_raid_badge")
	if host.has_method("begin_ptfix_live_tutorial"):
		host.call("begin_ptfix_live_tutorial")
	_test_nav_is_three_tabs(host)


static func _test_harvest_counts_grown(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	Tutorial.finish(Farm.new_game(cat))
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	host.expect(state.army.is_empty(), "pile starts empty")
	var grow := Farm.grow_duration(cat, state, "plain_potato")
	state.plots[0].elapsed = grow
	host.expect(bool(Farm.collect_plot(cat, state, 0).ok), "harvest pays")
	host.expect(state.army.is_empty(), "harvest does not stock a pile")
	host.expect(state.grown == 1, "harvest still counts toward unlock")


static func _test_shambler_persists_rebirth(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	state.unlocked["shambler_russet"] = true
	state.unlocked["specs"] = true
	state.run_fertilizer = 20000000000.0
	host.expect(bool(Rebirth.perform(cat, state).ok), "rebirth succeeds")
	host.expect(bool(state.unlocked.get("shambler_russet", false)), "shambler stays unlocked after rebirth")
	host.expect(bool(state.unlocked.get("specs", false)), "specs stays unlocked after rebirth")


static func _test_collection_sorts_ladder_order(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	state.unlocked["plain_potato"] = true
	state.unlocked["specs"] = true
	state.latest_unlock = "specs"
	var rows: Array = CrewInfo.collection_rows(cat, state)
	host.expect(rows.size() >= 2, "collection has multiple rows")
	host.expect(str(rows[0].get("id", "")) == "plain_potato", "collection stays in ladder order")
	host.expect(str(rows[1].get("id", "")) == "specs", "specs follows Potato on the shelf")


static func _test_tutorial_starts_on_grow(host) -> void:
	var state := Farm.new_game(Catalog.load_dir("res://data"))
	host.expect(not state.tutorial_done, "new game starts the tutorial")
	host.expect(state.tutorial_step == 0, "tutorial starts at step 0")
	var step: Dictionary = Tutorial.current(state)
	host.expect(str(step.get("id", "")) == "grow", "first coach beat is grow")
	Tutorial.sync_sim_hold(state)
	host.expect(Farm.sim_hold(state), "tutorial holds sim before the wallet lesson")


static func _test_find_modal_gated_before_collection(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	host.expect(not Tutorial.allows_find_modal(state), "find modal waits until collection beat")
	state.tutorial_step = Tutorial.STEPS.size()
	state.tutorial_done = true
	host.expect(Tutorial.allows_find_modal(state), "finished tutorial allows find modal")


static func _test_tutorial_coach_dwell(host) -> void:
	var state := Farm.new_game(Catalog.load_dir("res://data"))
	host.expect(Tutorial.coach_dwell_ms(state) >= 900, "grow beat has human-visible dwell")


static func _test_tutorial_card_width_stable(host) -> void:
	var target := Button.new()
	target.custom_minimum_size = Vector2(120, 80)
	target.size = target.custom_minimum_size
	target.position = Vector2(360, 260)
	host.root.add_child(target)
	var overlay := TutorialOverlay.new()
	host.root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.size = host.root.size
	overlay._ready()
	overlay.follow(Tutorial.STEPS[0], 1, 7, false, target)
	var w1: float = (overlay.find_child("TutorialCard", true, false) as Control).size.x
	var wallet := Control.new()
	wallet.custom_minimum_size = Vector2(300, 56)
	wallet.size = wallet.custom_minimum_size
	wallet.position = Vector2(40, 24)
	host.root.add_child(wallet)
	overlay.follow(Tutorial.STEPS[1], 2, 7, true, wallet)
	var w2: float = (overlay.find_child("TutorialCard", true, false) as Control).size.x
	host.expect(absf(w1 - w2) < 1.0, "coach card width stays stable when Back appears")
	wallet.free()
	target.free()
	overlay.free()


static func _test_tutorial_spotlight_ring_not_fill(host) -> void:
	var target := Button.new()
	target.custom_minimum_size = Vector2(120, 80)
	target.size = target.custom_minimum_size
	target.position = Vector2(360, 260)
	host.root.add_child(target)
	var overlay := TutorialOverlay.new()
	host.root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.size = host.root.size
	overlay._ready()
	overlay.follow(Tutorial.STEPS[0], 1, 7, false, target)
	var ring := overlay.find_child("TutorialSpotRing", true, false) as TutorialSpotRing
	var hole := overlay.find_child("TutorialHole", true, false) as Button
	var hole_box := hole.get_theme_stylebox("normal") if hole != null else null
	host.expect(ring != null, "tutorial installs a hollow spotlight ring")
	host.expect(hole_box is StyleBoxEmpty, "tutorial hole stays visually empty")
	var grow_event := str(Tutorial.STEPS[0].get("event", ""))
	host.expect(grow_event != "acknowledge", "grow step does not paint a filled hole")
	host.expect(not hole.visible, "non-ack steps hide the click catcher")
	target.free()
	overlay.free()


static func _test_tutorial_nav_all_locked_step1(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	state.tutorial_step = 0
	Tutorial.sync_sim_hold(state)
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1280, 720)
	view.setup(cat, state, GameSettings.defaults())
	view.refresh()
	for pair in [["CollectionButton", "collection"], ["LabButton", "lab"], ["RebirthButton", "rebirth"]]:
		var btn := view.find_child(str(pair[0]), true, false) as Button
		var system := str(pair[1])
		host.expect(btn != null and not btn.disabled, "tutorial step 1 keeps %s clickable for hints" % system)
		if btn != null:
			host.expect(btn.icon != null, "tutorial step 1 shows lock on %s" % system)
			host.expect(not Tutorial.nav_unlocked(state, system), "%s stays locked on step 1" % system)
	view.free()


static func _test_grow_spotlight_tracks_soil(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.sync_sim_hold(state)
	const PLOT_SCENE := preload("res://scenes/plot.tscn")
	host.root.size = Vector2i(1280, 720)
	var plot := PLOT_SCENE.instantiate() as PlotView
	plot.name = "Plot0"
	plot.position = Vector2(420, 260)
	host.root.add_child(plot)
	plot.apply_layout(1.0)
	host.expect(plot.spotlight_global_rect().size.x > 8.0, "grow coach soil bounds are measurable")
	var overlay := TutorialOverlay.new()
	host.root.add_child(overlay)
	overlay.size = Vector2(1280, 720)
	overlay._ready()
	overlay.follow(Tutorial.STEPS[0], 1, Tutorial.STEPS.size(), false, plot)
	var ring := overlay.find_child("TutorialSpotRing", true, false) as Control
	host.expect(ring != null and ring.visible, "grow step shows spotlight ring on Plot0")
	plot.free()
	overlay.free()


static func _assert_field_plot_stack(host, view: FarmView, label: String) -> void:
	var field := view.find_child("IsoField", true, false) as Control
	host.expect(field != null, "%s iso field exists" % label)
	if field == null:
		return
	var soil_bed := field.get_node_or_null("SoilBed") as CanvasItem
	host.expect(soil_bed != null, "%s soil bed exists" % label)
	if soil_bed == null:
		return
	host.expect(int(soil_bed.z_index) < 0, "%s soil bed sits under plot sprites" % label)
	for plot_node in view.plot_nodes:
		var plot := plot_node as PlotView
		if plot == null:
			continue
		host.expect(int(soil_bed.z_index) < int(plot.z_index), "%s soil bed under plot %s" % [label, plot.name])
		var potato := plot.get_node_or_null("PotatoSprite") as CanvasItem
		var soil := plot.get_node_or_null("SoilPatch") as CanvasItem
		if potato != null and soil != null:
			host.expect(int(soil.z_index) < int(potato.z_index), "%s mound above soil tile on %s" % [label, plot.name])


static func _test_plot_draw_order_matches_with_coach(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	view.setup(cat, state, GameSettings.defaults())
	var field := view.find_child("IsoField", true, false) as Control
	if field != null:
		field.size = Vector2(1100, 760)
	view.refresh()
	_assert_field_plot_stack(host, view, "tutorial off")
	var coach := Farm.new_game(cat)
	coach.tutorial_done = false
	coach.tutorial_step = 0
	Tutorial.sync_sim_hold(coach)
	view.setup(cat, coach, GameSettings.defaults())
	view.refresh()
	_assert_field_plot_stack(host, view, "coach step grow")
	for step_index in range(Tutorial.STEPS.size()):
		var trial := Farm.new_game(cat)
		trial.tutorial_done = false
		trial.tutorial_step = step_index
		Tutorial.sync_sim_hold(trial)
		view.setup(cat, trial, GameSettings.defaults())
		view.refresh()
		_assert_field_plot_stack(host, view, "coach step %d" % (step_index + 1))
	view.free()


static func _test_rebirth_nav_soft_lock_no_new(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	host.expect(Rebirth.nav_soft_lock(cat, state), "fresh life rebirth nav is soft locked")
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1280, 720)
	view.setup(cat, state, GameSettings.defaults())
	view.refresh()
	var rebirth := view.find_child("RebirthButton", true, false) as Button
	host.expect(rebirth != null and not rebirth.disabled and rebirth.icon != null, "soft locked rebirth shows lock glyph and stays clickable")
	var mark := rebirth.find_child("NewBadge", true, false) as CanvasItem
	host.expect(mark == null or not mark.visible, "soft locked rebirth has no New badge")
	view.free()


static func _test_nav_lock_glyph_only_when_locked(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	state.tutorial_step = 3
	Tutorial.sync_sim_hold(state)
	host.expect(Tutorial.nav_unlocked(state, "collection"), "collection nav unlocks on its beat")
	host.expect(not Tutorial.nav_unlocked(state, "lab"), "lab stays locked before rebirth")
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1280, 720)
	view.setup(cat, state, GameSettings.defaults())
	view.refresh()
	var collection := view.find_child("CollectionButton", true, false) as Button
	var lab := view.find_child("LabButton", true, false) as Button
	host.expect(collection != null and not collection.disabled, "unlocked collection is clickable")
	host.expect(lab != null and not lab.disabled, "locked lab stays clickable for hints")
	if collection != null:
		host.expect(collection.icon == null or str(collection.icon.resource_path).find("lock") < 0, "unlocked collection has no lock glyph")
	if lab != null:
		host.expect(lab.icon != null, "locked lab shows a lock glyph")
	view.free()


static func _test_latest_unlock_save_roundtrip(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	state.unlocked["specs"] = true
	state.latest_unlock = "specs"
	var blob := Farm.to_dict(state)
	var loaded := Farm.from_dict(cat, blob)
	host.expect(loaded != null, "save with latest_unlock reloads")
	host.expect(str(loaded.latest_unlock) == "specs", "latest_unlock survives save/load")
	var rows: Array = CrewInfo.collection_rows(cat, loaded)
	host.expect(rows.size() > 0 and str(rows[0].get("id", "")) == "plain_potato", "reload keeps ladder shelf order")


static func _test_harvest_does_not_stock_a_pile(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var grow := Farm.grow_duration(cat, state, "plain_potato")
	state.plots[0].elapsed = grow
	Farm.collect_plot(cat, state, 0)
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1280, 720)
	view.setup(cat, state, GameSettings.defaults())
	view.refresh()
	host.expect(view.find_child("RaidPileBadge", true, false) == null, "harvest does not add a pile badge")
	host.expect(state.grown == 1 and state.army.is_empty(), "harvest counts grown without a pile")
	view.free()


static func _test_nav_is_three_tabs(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var farm := Farm.new_game(cat)
	Tutorial.finish(farm)
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(cat, farm, GameSettings.defaults())
	view.refresh()
	host.expect(view.find_child("RaidButton", true, false) == null, "farm nav has no raid tab")
	var bar := view.find_child("BottomBar", true, false) as HBoxContainer
	host.expect(bar != null and bar.get_child_count() == 4, "farm nav is collection, lab, rebirth, and save data")
	view.free()


static func _test_tutorial_idle_stays_on_step_one(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.sync_sim_hold(state)
	host.expect(state.tutorial_step == 0, "idle fresh save stays on tutorial step 0")
	var fertilizer_before: Variant = state.fertilizer
	for _i in 120:
		Farm.advance(cat, state, 0.25)
	host.expect(state.tutorial_step == 0, "sim idle does not advance the tutorial beat")
	host.expect(state.upgrade_levels.is_empty(), "idle fresh save buys no upgrades")
	host.expect(LogMoney.parse(state.fertilizer).eq_approx(LogMoney.parse(fertilizer_before)), "idle fresh save wallet unchanged")
	Tutorial.pulse_step_sim(cat, state)
	host.expect(state.tutorial_step == 0, "pulse sim is gated while the tutorial runs")


static func _test_tutorial_sim_no_auto_events_on_hold(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var grow := Farm.new_game(cat)
	Tutorial.sync_sim_hold(grow)
	host.expect(not Tutorial.automation_allowed(grow), "sim hold keeps automation off")
	var grow_time := Farm.grow_duration(cat, grow, str(grow.plots[0].crop_id))
	grow.plots[0]["elapsed"] = grow_time * 0.5
	var step_before := grow.tutorial_step
	Tutorial.pulse_step_sim(cat, grow)
	host.expect(grow.tutorial_step == step_before, "pulse sim does not plot_ripe-advance on sim_hold")
	host.expect(not Tutorial.on_event(grow, "wallet_updated"), "wallet_updated does not skip the grow beat")
	grow.plots[0]["elapsed"] = grow_time
	host.expect(not Tutorial.on_event(grow, "wallet_updated"), "wallet_updated stays blocked before wallet beat")
	var wallet := Farm.new_game(cat)
	wallet.tutorial_step = 1
	Tutorial.sync_sim_hold(wallet)
	var fertilizer_before: Variant = wallet.fertilizer
	Tutorial.pulse_step_sim(cat, wallet)
	host.expect(wallet.tutorial_step == 1, "pulse sim does not wallet_updated-advance on sim_hold")
	host.expect(
		LogMoney.parse(wallet.fertilizer).eq_approx(LogMoney.parse(fertilizer_before)),
		"pulse sim does not auto-pay the wallet lesson"
	)
	var settings := GameSettings.defaults()
	settings.window_mode = "borderless"
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(cat, grow, settings)
	view.refresh()
	var frame := view.find_child("Frame", true, false) as MarginContainer
	host.expect(frame != null and frame.get_theme_constant("margin_left") == 0, "borderless drops the farm frame margin")
	view.free()


static func _test_shell_wallet_gain_gated_on_sim_hold(host) -> void:
	host.queue_shell_wallet_hold_test()


static func _test_tutorial_coach_clear_of_bottom_bar(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	for size in [Vector2(1024, 576), Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		for step_index in range(Tutorial.STEPS.size()):
			_assert_coach_clear_at_size(host, cat, size, step_index)


static func _prepare_tutorial_step(cat: Catalog, state: FarmState, step_index: int) -> void:
	state.tutorial_done = false
	state.tutorial_step = step_index
	state.tutorial_setup = ""
	if step_index == 0:
		return
	for i in range(step_index):
		var prev := Tutorial.STEPS[i]
		var setup := str(prev.get("setup", ""))
		_apply_tutorial_setup_kind(cat, state, setup)
		state.tutorial_setup = str(prev.get("id", ""))


static func _apply_tutorial_setup_kind(cat: Catalog, state: FarmState, setup: String) -> void:
	match setup:
		"speed_crop":
			if state.plots.is_empty():
				return
			var grow0 := Farm.grow_duration(cat, state, str(state.plots[0].crop_id))
			state.plots[0]["elapsed"] = grow0
		"speed_all":
			for i in state.plots.size():
				var plot: Dictionary = state.plots[i]
				var grow := Farm.grow_duration(cat, state, str(plot.get("crop_id", "")))
				plot["elapsed"] = grow
				state.plots[i] = plot
		"grant_upgrade":
			var price := Farm.cost(cat, state, "super_fertilizer")
			if price >= 0.0:
				state.fertilizer = LogMoney.larger(state.fertilizer, price)


static func _assert_coach_clear_at_size(host, cat: Catalog, size: Vector2, step_index: int) -> void:
	var state := Farm.new_game(cat)
	_prepare_tutorial_step(cat, state, step_index)
	var step := Tutorial.STEPS[step_index]
	_apply_tutorial_setup_kind(cat, state, str(step.get("setup", "")))
	state.tutorial_setup = str(step.get("id", ""))
	host.root.size = Vector2i(int(size.x), int(size.y))
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = size
	view.set_anchors_preset(Control.PRESET_TOP_LEFT)
	view.position = Vector2.ZERO
	view.setup(cat, state, GameSettings.defaults())
	view.refresh()
	view.prepare_tutorial_shop_layout()
	var overlay := TutorialOverlay.new()
	view.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.size = view.size
	overlay._ready()
	overlay.set_nav_dock_rect(view.get_nav_dock_global_rect())
	var target_name := str(step.get("target", ""))
	var target := view.find_child(target_name, true, false) as Control
	host.expect(target != null, "tutorial target %s exists at %s step %d" % [target_name, str(size), step_index])
	view.reveal_tutorial_target(target)
	target.force_update_transform()
	overlay.follow(step, step_index + 1, Tutorial.STEPS.size(), true, target)
	overlay.force_update_transform()
	var card := overlay.find_child("TutorialCard", true, false) as Control
	if card != null:
		card.force_update_transform()
	var bar := view.bottom_bar_rect()
	host.expect(card != null and not card.get_global_rect().intersects(bar, false), "coach card clears bottom bar at %s step %d" % [str(size), step_index])
	var target_rect := view.tutorial_target_global_rect(target)
	host.expect(
		not card.get_global_rect().intersects(target_rect, false),
		"coach card clears target %s at %s step %d" % [target_name, str(size), step_index]
	)
	var nav := view.find_child("CollectionButton", true, false) as Control
	if nav != null:
		var nav_rect := nav.get_global_rect()
		for child in overlay.get_children():
			var dim := child as ColorRect
			if dim == null or dim.size.x < 1.0 or dim.size.y < 1.0:
				continue
			host.expect(not dim.get_global_rect().intersects(nav_rect, false), "tutorial dim avoids nav dock at %s step %d" % [str(size), step_index])
	view.free()


static func _test_tutorial_player_step_order(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.sync_sim_hold(state)
	host.expect(str(Tutorial.current(state).get("id", "")) == "grow", "order starts at grow")
	var grow_time := Farm.grow_duration(cat, state, str(state.plots[0].crop_id))
	state.plots[0]["elapsed"] = grow_time
	host.expect(Tutorial.on_event(state, "plot_ripe"), "player plot_ripe advances grow")
	host.expect(str(Tutorial.current(state).get("id", "")) == "wallet_gain", "wallet_gain follows grow")
	state.tutorial_setup = ""
	Tutorial.take_setup(state)
	state.plots[0]["elapsed"] = grow_time
	var pay_before: Variant = state.fertilizer
	Farm.collect_plot(cat, state, 0)
	host.expect(LogMoney.parse(state.fertilizer).gt(LogMoney.parse(pay_before)), "harvest pays during wallet beat")
	host.expect(Tutorial.on_event(state, "wallet_updated"), "wallet_updated advances the wallet beat")
	host.expect(str(Tutorial.current(state).get("id", "")) == "buy_upgrade", "buy_upgrade follows wallet_gain")
	state.tutorial_setup = ""
	Tutorial.take_setup(state)
	var price := Farm.cost(cat, state, "super_fertilizer")
	if price >= 0.0:
		state.fertilizer = LogMoney.larger(state.fertilizer, price)
	host.expect(bool(Farm.buy(cat, state, "super_fertilizer").get("ok", false)), "buy_upgrade spends fertilizer")
	host.expect(Tutorial.on_event(state, "bought_upgrade"), "bought_upgrade advances the shop beat")


static func _test_nav_tip_clear_of_bottom_bar(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	for size in [Vector2(1024, 576), Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var state := Farm.new_game(cat)
		Tutorial.finish(state)
		state.tutorial_badges = {"collection": true, "lab": true}
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = size
		view.setup(cat, state, GameSettings.defaults())
		view.refresh()
		_expect_nav_collection_tip_in_viewport(host, view, size)
		view.free()


static func _expect_nav_collection_tip_in_viewport(host, view: FarmView, size: Vector2) -> void:
	host.expect(Tutorial.fresh_tip(view.state) != "", "collection nav tip is due at %s" % size)
	var tip := view.nav_tip_rect()
	var bar := view.bottom_bar_rect()
	var line_h := float(view.call("_font_px")) + 4.0
	host.expect(tip.size.y > 0.0, "nav tip band has height at %s" % size)
	host.expect(tip.size.y <= line_h * 2.0 + 0.5, "nav tip stays within two lines at %s" % size)
	host.expect(not tip.intersects(bar, false), "nav tip does not overlap bottom bar at %s" % size)
	host.expect(tip.position.y >= 0.0 and bar.end.y <= size.y + 0.5, "nav tip and bar stay in viewport at %s" % size)
	host.expect(str(view.find_child("NavTip", true, false).text).find("\n") < 0, "collection nav tip is one line at %s" % size)


static func _advance_main_tutorial_through_shop(cat: Catalog, state: FarmState) -> void:
	var grow_time := Farm.grow_duration(cat, state, str(state.plots[0].crop_id))
	state.plots[0]["elapsed"] = grow_time
	Tutorial.on_event(state, "plot_ripe")
	state.tutorial_setup = ""
	Tutorial.take_setup(state)
	state.plots[0]["elapsed"] = grow_time
	Farm.collect_plot(cat, state, 0)
	Tutorial.on_event(state, "wallet_updated")
	state.tutorial_setup = ""
	Tutorial.take_setup(state)
	var price := Farm.cost(cat, state, "super_fertilizer")
	if price >= 0.0:
		state.fertilizer = LogMoney.larger(state.fertilizer, price)
	Farm.buy(cat, state, "super_fertilizer")
	Tutorial.on_event(state, "bought_upgrade")


static func _finish_main_tutorial(cat: Catalog, state: FarmState) -> void:
	_advance_main_tutorial_through_shop(cat, state)
	Tutorial.on_event(state, "collection_opened")
	Tutorial.on_event(state, "acknowledge")


static func _test_nav_tip_after_skip(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	for size in [Vector2(1024, 576), Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var state := Farm.new_game(cat)
		host.expect(not bool(state.tutorial_badges.get("collection", false)), "fresh save collection badge not pre-acked")
		host.expect(Tutorial.skip(state), "skip ends the main tutorial")
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = size
		view.setup(cat, state, GameSettings.defaults())
		view.refresh()
		_expect_nav_collection_tip_in_viewport(host, view, size)
		view.free()


static func _test_nav_tip_after_tutorial_done(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	for size in [Vector2(1024, 576), Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var state := Farm.new_game(cat)
		host.expect(not bool(state.tutorial_badges.get("collection", false)), "player path collection badge not pre-acked")
		_finish_main_tutorial(cat, state)
		host.expect(state.tutorial_done, "all five tutorial beats complete")
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = size
		view.setup(cat, state, GameSettings.defaults())
		view.refresh()
		_expect_nav_collection_tip_in_viewport(host, view, size)
		view.free()


static func _test_proof_pngs_not_identical(host) -> void:
	var dir := "res://docs/proof/playthrough-fixes"
	var access := DirAccess.open(dir)
	if access == null:
		return
	var hashes: Dictionary = {}
	var files: PackedStringArray = access.get_files()
	for name in files:
		if not str(name).ends_with(".png"):
			continue
		var path := dir.path_join(str(name))
		if not FileAccess.file_exists(path):
			continue
		var hash: String = FileAccess.get_md5(path)
		if hashes.has(hash):
			host.expect(false, "proof %s duplicates %s" % [name, hashes[hash]])
			return
		hashes[hash] = name

