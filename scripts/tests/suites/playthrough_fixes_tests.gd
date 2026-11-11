extends RefCounted
class_name PlaythroughFixesTests

const CrewInfo = preload("res://scripts/ui/crew_info.gd")
const TutorialSpotRing = preload("res://scripts/ui/tutorial_spot_ring.gd")


static func run_all(host) -> void:
	_test_harvest_fills_raid_pile(host)
	_test_shambler_persists_rebirth(host)
	_test_collection_sorts_newest_find_first(host)
	_test_tutorial_starts_on_grow(host)
	_test_find_modal_gated_before_collection(host)
	_test_tutorial_coach_dwell(host)
	_test_tutorial_spotlight_ring_not_fill(host)
	_test_tutorial_card_width_stable(host)
	_test_nav_lock_glyph_only_when_locked(host)
	_test_tutorial_nav_all_locked_step1(host)
	_test_grow_spotlight_tracks_soil(host)
	_test_rebirth_nav_soft_lock_no_new(host)
	_test_latest_unlock_save_roundtrip(host)
	_test_raid_pile_badge_after_harvest(host)
	_test_proof_pngs_not_identical(host)
	if host.has_method("queue_ptfix_main_raid_badge"):
		host.call("queue_ptfix_main_raid_badge")
	if host.has_method("begin_ptfix_live_tutorial"):
		host.call("begin_ptfix_live_tutorial")
	_test_raid_button_exists_when_ready(host)
	_test_empty_pile_copy(host)


static func _test_harvest_fills_raid_pile(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	Tutorial.finish(Farm.new_game(cat))
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	host.expect(int(state.army.get("plain_potato", 0)) == 0, "pile starts empty")
	var grow := Farm.grow_duration(cat, state, "plain_potato")
	state.plots[0].elapsed = grow
	host.expect(bool(Farm.collect_plot(cat, state, 0).ok), "harvest pays")
	host.expect(int(state.army.get("plain_potato", 0)) == 1, "harvest stocks the raid pile")
	host.expect(state.grown == 1, "harvest still counts toward unlock")


static func _test_shambler_persists_rebirth(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	state.unlocked["shambler_russet"] = true
	state.unlocked["specs"] = true
	state.run_brains = 20000.0
	host.expect(bool(Rebirth.perform(cat, state).ok), "rebirth succeeds")
	host.expect(bool(state.unlocked.get("shambler_russet", false)), "shambler stays unlocked after rebirth")
	host.expect(bool(state.unlocked.get("specs", false)), "specs stays unlocked after rebirth")


static func _test_collection_sorts_newest_find_first(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	state.unlocked["plain_potato"] = true
	state.unlocked["specs"] = true
	state.latest_unlock = "specs"
	var rows: Array = CrewInfo.collection_rows(cat, state)
	host.expect(rows.size() >= 2, "collection has multiple rows")
	host.expect(str(rows[0].get("id", "")) == "specs", "newest find sorts to the top of collection")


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
	for pair in [["RaidButton", "raid"], ["CollectionButton", "collection"], ["LabButton", "lab"], ["RebirthButton", "rebirth"]]:
		var btn := view.find_child(str(pair[0]), true, false) as Button
		var system := str(pair[1])
		host.expect(btn != null and btn.disabled, "tutorial step 1 keeps %s disabled" % system)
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
	host.expect(rebirth != null and rebirth.disabled and rebirth.icon != null, "soft locked rebirth shows lock glyph")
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
	host.expect(Tutorial.nav_unlocked(state, "raid"), "raid nav unlocks before collection")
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
	host.expect(lab != null and lab.disabled, "locked lab stays disabled")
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
	host.expect(rows.size() > 0 and str(rows[0].get("id", "")) == "specs", "reload keeps newest-find-first sort")


static func _test_raid_pile_badge_after_harvest(host) -> void:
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
	var badge := view.find_child("RaidPileBadge", true, false) as Label
	host.expect(badge != null and badge.visible and badge.text == "1", "raid nav shows the pile count")
	view.free()


static func _test_raid_button_exists_when_ready(host) -> void:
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
	var raid := view.find_child("RaidButton", true, false)
	host.expect(raid != null, "RaidButton is on the farm nav")
	view.free()


static func _test_empty_pile_copy(host) -> void:
	host.expect(not Raid.walk_home_tooltip(1.0).contains("Scoop"), "raid copy does not mention scooping")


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

