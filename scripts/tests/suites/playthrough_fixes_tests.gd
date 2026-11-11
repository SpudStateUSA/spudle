extends RefCounted
class_name PlaythroughFixesTests

const CrewInfo = preload("res://scripts/ui/crew_info.gd")


static func run_all(host) -> void:
	_test_harvest_fills_raid_pile(host)
	_test_shambler_persists_rebirth(host)
	_test_collection_sorts_newest_find_first(host)
	_test_tutorial_starts_on_grow(host)
	_test_find_modal_gated_before_collection(host)
	_test_tutorial_coach_dwell(host)
	_test_raid_button_exists_when_ready(host)
	_test_empty_pile_copy(host)
	if host.has_method("queue_ptfix_rebirth_find"):
		host.call("queue_ptfix_rebirth_find")
	if host.has_method("begin_ptfix_live_tutorial"):
		host.call("begin_ptfix_live_tutorial")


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
	view.queue_free()


static func _test_empty_pile_copy(host) -> void:
	host.expect(not Raid.walk_home_tooltip(1.0).contains("Scoop"), "raid copy does not mention scooping")

