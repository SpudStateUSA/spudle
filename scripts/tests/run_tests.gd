extends SceneTree

var passed := 0
var failed := 0


func _init() -> void:
	_run()
	if failed > 0:
		print("FAILED %d passed %d" % [failed, passed])
		quit(1)
	else:
		print("OK %d tests" % passed)
		quit(0)


func _run() -> void:
	_test_format()
	_test_growth_and_collect()
	_test_costs_and_effects()
	_test_offline_cap()
	_test_resume_is_stable()
	_test_save_round_trip()
	_test_bad_catalog()
	_test_shipped_catalog()
	_test_number_modes()
	_test_settings_round_trip()
	_test_keybinds()
	_test_scale_and_palette()
	_test_animations()
	_test_battles()


func expect(cond: bool, name: String) -> void:
	if cond:
		passed += 1
		print("PASS ", name)
	else:
		failed += 1
		print("FAIL ", name)


func expect_near(actual: float, wanted: float, name: String) -> void:
	expect(is_equal_approx(actual, wanted), name + " got " + str(actual) + " wanted " + str(wanted))


func fixture() -> Catalog:
	var rules := {
		"starting_plots": 2,
		"max_plots": 6,
		"base_offline_seconds": 100.0,
		"autosave_seconds": 15.0,
		"starting_brains": 0.0,
		"starting_coins": 0.0,
		"plot_crop_pattern": ["spud_a", "spud_b"],
	}
	var crops: Array = [
		{"id": "spud_a", "name": "A", "grow_seconds": 10.0, "brains": 2.0, "coins": 1.0},
		{"id": "spud_b", "name": "B", "grow_seconds": 5.0, "brains": 1.0, "coins": 4.0},
	]
	var upgrades: Array = [
		{"id": "plots", "name": "Plots", "description": "more", "currency": "coins", "base_cost": 10.0, "cost_growth": 2.0, "max_level": 2, "effect": "plot_slots", "per_level": 1.0},
		{"id": "speed", "name": "Speed", "description": "faster", "currency": "brains", "base_cost": 5.0, "cost_growth": 3.0, "max_level": 0, "effect": "grow_speed", "per_level": 1.0},
		{"id": "yield", "name": "Yield", "description": "more", "currency": "coins", "base_cost": 8.0, "cost_growth": 2.0, "max_level": 0, "effect": "yield_mult", "per_level": 1.0},
		{"id": "nap", "name": "Nap", "description": "cap", "currency": "brains", "base_cost": 4.0, "cost_growth": 2.0, "max_level": 3, "effect": "offline_seconds", "per_level": 50.0},
		{"id": "gray", "name": "Gray", "description": "brains", "currency": "brains", "base_cost": 100.0, "cost_growth": 2.0, "max_level": 0, "effect": "brain_flat", "per_level": 1.0},
		{"id": "lint", "name": "Lint", "description": "coins", "currency": "coins", "base_cost": 100.0, "cost_growth": 2.0, "max_level": 0, "effect": "coin_flat", "per_level": 2.0},
	]
	return Catalog.from_parts(rules, crops, upgrades, [], [], [])


func _test_format() -> void:
	expect(BigNumber.format(0.0) == "0", "format zero")
	expect(BigNumber.format(999.0) == "999", "format below K")
	expect(BigNumber.format(12.5) == "12.5", "format one decimal")
	expect(BigNumber.format(1500.0) == "1.50K", "format thousands")
	expect(BigNumber.format(1000000.0) == "1.00M", "format millions")
	expect(BigNumber.format(1500000000.0) == "1.50B", "format billions")
	expect(BigNumber.format(-1500.0) == "-1.50K", "format negative")


func _test_growth_and_collect() -> void:
	var cat := fixture()
	expect(cat.error == "", "fixture catalog loads")
	var state := Farm.new_game(cat)
	expect(state.plots.size() == 2, "new game opens starting plots")
	Farm.advance(cat, state, 3.0)
	var early := Farm.collect_plot(cat, state, 0)
	expect(not bool(early.ok), "unready plot pays nothing")
	expect_near(state.brains, 0.0, "unready collect keeps brains")
	Farm.advance(cat, state, 7.0)
	expect(Farm.is_ready(cat, state, 0), "plot is ready at its grow time")
	var paid := Farm.collect_plot(cat, state, 0)
	expect(bool(paid.ok), "ready plot collects")
	expect_near(float(paid.brains), 2.0, "collect pays crop brains")
	expect_near(float(paid.coins), 1.0, "collect pays crop coins")
	expect_near(state.brains, 2.0, "wallet receives brains")
	var again := Farm.collect_plot(cat, state, 0)
	expect(not bool(again.ok), "second collect without growth pays nothing")
	expect_near(state.brains, 2.0, "second collect does not double brains")
	Farm.advance(cat, state, 10.0)
	Farm.advance(cat, state, 50.0)
	expect(Farm.is_ready(cat, state, 0), "online growth waits at ready")
	var one := Farm.collect_plot(cat, state, 0)
	expect_near(float(one.brains), 2.0, "waiting plot pays a single harvest")


func _test_costs_and_effects() -> void:
	var cat := fixture()
	var state := Farm.new_game(cat)
	expect_near(Farm.cost(cat, state, "plots"), 10.0, "first cost is the base")
	state.coins = 10.0
	expect(Farm.can_buy(cat, state, "plots"), "exact coins can buy")
	var bought := Farm.buy(cat, state, "plots")
	expect(bool(bought.ok), "buy spends")
	expect_near(state.coins, 0.0, "buy subtracts the cost")
	expect(Farm.level(state, "plots") == 1, "buy raises the level")
	expect(Farm.plot_count(cat, state) == 3, "plot upgrade opens a plot")
	expect(state.plots.size() == 3, "new plot is in the state")
	expect_near(Farm.cost(cat, state, "plots"), 20.0, "cost scales by growth")
	var broke := Farm.buy(cat, state, "plots")
	expect(not bool(broke.ok), "short wallet cannot buy")
	expect(Farm.level(state, "plots") == 1, "failed buy keeps the level")
	expect_near(state.coins, 0.0, "failed buy keeps the coins")
	state.coins = 1000.0
	Farm.buy(cat, state, "plots")
	expect(Farm.level(state, "plots") == 2, "second plot buy lands")
	expect(Farm.cost(cat, state, "plots") < 0.0, "maxed upgrade has no cost")
	expect(not Farm.can_buy(cat, state, "plots"), "maxed upgrade cannot be bought")
	var capped := Farm.buy(cat, state, "plots")
	expect(not bool(capped.ok), "buying maxed again changes nothing")
	expect(Farm.level(state, "plots") == 2, "maxed level stays")

	var speed := Farm.new_game(cat)
	speed.brains = 5.0
	expect_near(Farm.grow_duration(cat, speed, "spud_a"), 10.0, "base grow duration")
	expect(bool(Farm.buy(cat, speed, "speed").ok), "speed upgrade buys")
	expect_near(Farm.grow_duration(cat, speed, "spud_a"), 5.0, "speed upgrade halves grow time")
	Farm.advance(cat, speed, 5.0)
	expect(Farm.is_ready(cat, speed, 0), "faster plot is ready on the new timer")

	var rich := Farm.new_game(cat)
	rich.coins = 8.0
	rich.brains = 100.0
	Farm.buy(cat, rich, "yield")
	Farm.buy(cat, rich, "gray")
	Farm.advance(cat, rich, 10.0)
	var paid := Farm.collect_plot(cat, rich, 0)
	expect_near(float(paid.brains), 6.0, "flat brains are multiplied by yield")
	expect_near(float(paid.coins), 2.0, "yield doubles coin payout")


func _test_offline_cap() -> void:
	var cat := fixture()
	var state := Farm.new_game(cat)
	var report := Farm.apply_offline(cat, state, 250.0)
	expect(bool(report.capped), "offline time above the cap is marked capped")
	expect_near(float(report.applied_seconds), 100.0, "offline apply stops at the cap")
	expect(int(report.cycles) == 30, "capped offline completes the capped cycles")
	expect_near(float(report.brains), 40.0, "capped offline brains")
	expect_near(float(report.coins), 90.0, "capped offline coins")
	expect_near(state.brains, 40.0, "offline brains land in the wallet")
	var longer := Farm.new_game(cat)
	longer.brains = 4.0
	Farm.buy(cat, longer, "nap")
	expect_near(Farm.offline_cap(cat, longer), 150.0, "nap upgrade raises the cap")
	var raised := Farm.apply_offline(cat, longer, 1000.0)
	expect_near(float(raised.applied_seconds), 150.0, "raised cap is what gets applied")


func _test_resume_is_stable() -> void:
	var cat := fixture()
	var state := Farm.new_game(cat)
	state.saved_at = 1000
	var first := Farm.resume(cat, state, 1030)
	expect(int(first.cycles) > 0, "resume banks the gap")
	var brains := state.brains
	var coins := state.coins
	var second := Farm.resume(cat, state, 1030)
	expect(int(second.cycles) == 0, "resume at the same timestamp banks nothing")
	expect_near(state.brains, brains, "second resume keeps brains")
	expect_near(state.coins, coins, "second resume keeps coins")
	expect(state.saved_at == 1030, "resume stamps the timestamp it applied")


func _test_save_round_trip() -> void:
	var cat := fixture()
	var state := Farm.new_game(cat)
	state.brains = 12.5
	state.coins = 3.0
	state.saved_at = 50
	state.upgrade_levels["plots"] = 1
	Farm._ensure_plots(cat, state)
	state.plots[0].elapsed = 4.25
	var path := "/tmp/spudpocalypse-test-save.json"
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	DirAccess.remove_absolute(path + ".tmp")
	expect(SaveGame.write(state, path), "save writes")
	expect(FileAccess.file_exists(path), "save file exists")
	expect(not FileAccess.file_exists(path + ".tmp"), "temp save is not left behind")
	var loaded := SaveGame.load_or_new(cat, path)
	expect_near(loaded.brains, 12.5, "load keeps brains")
	expect_near(loaded.coins, 3.0, "load keeps coins")
	expect(loaded.saved_at == 50, "load keeps timestamp")
	expect(Farm.level(loaded, "plots") == 1, "load keeps upgrade level")
	expect_near(float(loaded.plots[0].elapsed), 4.25, "load keeps plot progress")
	loaded.brains = 99.0
	expect(SaveGame.write(loaded, path), "second save writes")
	var again := SaveGame.load_or_new(cat, path)
	expect_near(again.brains, 99.0, "second save replaces the first")
	expect_near(again.coins, 3.0, "second save keeps coins")
	var junk := {"version": 99, "brains": 5}
	var rejected = Farm.from_dict(cat, junk)
	expect(rejected == null, "unknown save version is rejected")
	DirAccess.remove_absolute(path)


func _test_bad_catalog() -> void:
	var rules := {
		"starting_plots": 1,
		"max_plots": 2,
		"base_offline_seconds": 10.0,
		"autosave_seconds": 15.0,
		"starting_brains": 0.0,
		"starting_coins": 0.0,
		"plot_crop_pattern": ["spud_a"],
	}
	var crops: Array = [
		{"id": "spud_a", "name": "A", "grow_seconds": 10.0, "brains": 1.0, "coins": 1.0},
	]
	var bad: Array = [
		{"id": "nope", "name": "Nope", "description": "", "currency": "coins", "base_cost": 1.0, "cost_growth": 1.5, "max_level": 0, "effect": "battle_damage", "per_level": 1.0},
	]
	var cat := Catalog.from_parts(rules, crops, bad, [], [], [])
	expect(cat.error.begins_with("unknown effect"), "unknown effect is rejected")
	var dup_crops: Array = crops.duplicate(true)
	dup_crops.append({"id": "spud_a", "name": "A2", "grow_seconds": 4.0, "brains": 1.0, "coins": 1.0})
	var dup := Catalog.from_parts(rules, dup_crops, [
		{"id": "ok", "name": "Ok", "description": "", "currency": "coins", "base_cost": 1.0, "cost_growth": 1.5, "max_level": 0, "effect": "coin_flat", "per_level": 1.0},
	], [], [], [])
	expect(dup.error.begins_with("duplicate crop"), "duplicate crop id is rejected")


func _test_shipped_catalog() -> void:
	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "shipped catalog loads: " + cat.error)
	if cat.error != "":
		return
	expect(cat.crop_order.size() >= 3, "at least 3 crops")
	expect(cat.upgrade_order.size() >= 6, "at least 6 upgrades")
	expect(cat.buildings.size() >= 4, "buildings catalog is present")
	expect(cat.towns.size() >= 1, "towns catalog is present")
	expect(cat.zombie_types.size() >= 3, "zombie types catalog is present")
	var state := Farm.new_game(cat)
	expect(state.plots.size() == int(cat.rules.starting_plots), "shipped new game matches starting plots")
	expect(GameTitle.NAME == "Spudpocalypse", "title constant")


func _test_number_modes() -> void:
	expect(BigNumber.format(1500.0, "scientific") == "1.50e3", "scientific thousands")
	expect(BigNumber.format(1500000.0, "engineering") == "1.50e6", "engineering millions")
	expect(BigNumber.format(12.5, "scientific") == "1.25e1", "scientific small")
	expect(BigNumber.format(0.0, "scientific") == "0", "scientific zero")
	expect(BigNumber.format(-1500.0, "scientific") == "-1.50e3", "scientific negative")
	expect(BigNumber.format(1500.0) == "1.50K", "default format stays short")


func _test_settings_round_trip() -> void:
	var path := "/tmp/spudpocalypse-settings.cfg"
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
	settings.show_offline_popup = false
	settings.tooltips = false
	settings.text_size = "large"
	settings.colorblind = true
	settings.hold_to_confirm = true
	settings.binds["screenshot"] = KEY_F9
	expect(GameSettings.save_to(settings, path), "settings file writes")
	var loaded := GameSettings.load_from(path)
	expect_near(loaded.master, 0.25, "settings master")
	expect_near(loaded.music, 0.4, "settings music")
	expect(loaded.muted, "settings mute")
	expect(not loaded.mute_unfocused, "settings focus mute")
	expect(loaded.window_mode == "borderless", "settings window mode")
	expect(loaded.resolution == Vector2i(1920, 1080), "settings resolution")
	expect(not loaded.vsync, "settings vsync")
	expect(loaded.fps_cap == 144, "settings fps cap")
	expect_near(loaded.ui_scale, 1.5, "settings ui scale")
	expect(not loaded.screen_shake, "settings shake")
	expect(loaded.reduced_flashing, "settings reduced flashing")
	expect(loaded.number_format == "engineering", "settings number format")
	expect_near(loaded.autosave_seconds, 40.0, "settings autosave")
	expect(not loaded.confirm_large_spend, "settings confirm spend")
	expect_near(loaded.large_spend_threshold, 2500.0, "settings spend threshold")
	expect(not loaded.show_offline_popup, "settings away popup")
	expect(not loaded.tooltips, "settings tooltips")
	expect(loaded.text_size == "large", "settings text size")
	expect(loaded.colorblind, "settings colorblind")
	expect(loaded.hold_to_confirm, "settings hold to confirm")
	expect(int(loaded.binds["screenshot"]) == KEY_F9, "settings keybind field")
	expect(GameSettings.PATH != SaveGame.DEFAULT_PATH, "settings file is not the farm save")
	var fresh := GameSettings.defaults()
	expect(GameSettings.needs_confirm(fresh, 1000.0), "large spend asks")
	expect(not GameSettings.needs_confirm(fresh, 999.0), "small spend does not ask")
	expect(not GameSettings.needs_confirm(loaded, 5000.0), "confirm can be turned off")
	var focus := GameSettings.defaults()
	expect(GameSettings.effective_mute(focus, false), "unfocused mute applies")
	expect(not GameSettings.effective_mute(focus, true), "focused window stays audible")
	focus.muted = true
	expect(GameSettings.effective_mute(focus, true), "mute wins while focused")
	GameSettings.reset_audio(loaded)
	expect_near(loaded.master, 0.8, "audio reset restores master")
	expect(loaded.reduced_flashing, "audio reset leaves video alone")
	SettingsApply.ensure_buses()
	var buses := AudioServer.bus_count
	SettingsApply.ensure_buses()
	expect(AudioServer.bus_count == buses, "audio buses are created once")
	SettingsApply.apply_audio(fresh, true)
	var master_idx := AudioServer.get_bus_index("Master")
	var music_idx := AudioServer.get_bus_index("Music")
	expect(master_idx >= 0 and music_idx >= 0, "master and music buses exist")
	expect(is_equal_approx(AudioServer.get_bus_volume_db(master_idx), linear_to_db(fresh.master)), "master volume is applied")
	DirAccess.remove_absolute(path)


func _test_keybinds() -> void:
	var path := "/tmp/spudpocalypse-binds.cfg"
	var settings := GameSettings.defaults()
	settings.binds["collect_all"] = KEY_G
	settings.binds["ability_1"] = KEY_3
	expect(GameSettings.save_to(settings, path), "keybind file writes")
	var loaded := GameSettings.load_from(path)
	expect(int(loaded.binds["collect_all"]) == KEY_G, "collect bind reloads")
	expect(int(loaded.binds["ability_1"]) == KEY_3, "ability bind reloads")
	expect(int(loaded.binds["settings_back"]) == KEY_ESCAPE, "escape bind survives")
	SettingsApply.apply_binds(loaded)
	expect(SettingsApply.bind_keycode("collect_all") == KEY_G, "collect bind reaches InputMap")
	expect(SettingsApply.bind_keycode("ability_2") == KEY_2, "second ability keeps its default")
	var clash := GameSettings.DEFAULT_BINDS.duplicate()
	clash["collect_all"] = KEY_U
	clash["open_upgrades"] = KEY_U
	expect(GameSettings.conflicts(clash).size() == 1, "shared keys are reported")
	expect(GameSettings.conflicts(GameSettings.DEFAULT_BINDS).is_empty(), "defaults do not conflict")
	GameSettings.reset_controls(loaded)
	expect(int(loaded.binds["collect_all"]) == KEY_C, "control reset restores collect")
	DirAccess.remove_absolute(path)


func _test_scale_and_palette() -> void:
	expect_near(DisplayScale.uniform_scale(Vector2i(1920, 1080)), 1.0, "1080p matches the design canvas")
	expect_near(DisplayScale.uniform_scale(Vector2i(1280, 720)), 1280.0 / 1920.0, "720p downsamples the design")
	expect_near(DisplayScale.uniform_scale(Vector2i(1366, 768)), 768.0 / 1080.0, "768p uses the shorter axis")
	expect_near(DisplayScale.uniform_scale(Vector2i(1600, 900)), 900.0 / 1080.0, "900p downsamples")
	expect_near(DisplayScale.uniform_scale(Vector2i(1920, 1200)), 1.0, "16:10 keeps the design width")
	expect_near(DisplayScale.uniform_scale(Vector2i(2560, 1440)), 1440.0 / 1080.0, "1440p scales the design up")
	expect_near(DisplayScale.uniform_scale(Vector2i(3440, 1440)), 1440.0 / 1080.0, "ultrawide keeps height and adds width")
	expect_near(DisplayScale.uniform_scale(Vector2i(3840, 2160)), 2.0, "4K is twice the design")
	var hd := DisplayScale.resolutions_for(Vector2i(1920, 1080))
	expect(_has_size(hd, 1920, 1080), "1080p list includes native")
	expect(_has_size(hd, 1280, 720), "1080p list includes 720p")
	expect(not _has_size(hd, 3840, 2160), "1080p list stops at the monitor")
	var wide := DisplayScale.resolutions_for(Vector2i(3440, 1440))
	expect(_has_size(wide, 3440, 1440), "ultrawide list includes native")
	expect(DisplayScale.font_size(1.0, "medium", 1.0) == 28, "base font is sized for 1080p")
	expect(DisplayScale.font_size(2.0, "medium", 1.0) == 56, "ui scale doubles the font")
	expect(DisplayScale.font_size(1.0, "medium", 2.0) == 56, "screen scale doubles the font")
	expect(RarityColors.color_for("rare", false) != RarityColors.color_for("rare", true), "colorblind rare color changes")
	expect(RarityColors.color_for("common", true) == Color("0072b2"), "colorblind common is blue")


func _test_animations() -> void:
	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "animation catalog loads")
	if cat.error != "":
		return
	var crop_ids: Dictionary = {}
	for id in cat.crop_order:
		crop_ids[id] = true
	for row in cat.zombie_types:
		var problem := AnimLibrary.validate(row)
		expect(problem == "", "animation states for " + str(row.get("id", "?")) + " " + problem)
		var anim: Dictionary = row.get("animations", {})
		expect(int(anim.get("frame_size", 0)) >= 256, "frames are at least 256 so 4K stays sharp")
		if bool(row.get("playable", false)):
			expect(crop_ids.has(str(row.get("id", ""))), "playable type has a crop")


func _battle_catalog(max_seconds: float) -> Catalog:
	var rules := {
		"starting_plots": 2,
		"max_plots": 6,
		"base_offline_seconds": 100.0,
		"autosave_seconds": 15.0,
		"starting_brains": 0.0,
		"starting_coins": 0.0,
		"plot_crop_pattern": ["spud_a", "spud_b"],
		"battle": {
			"stock_cap": 4,
			"squad_size": 2,
			"unlock_grown": 2,
			"tick_seconds": 1.0,
			"max_seconds": max_seconds,
			"lane_length": 200.0,
			"melee_range": 20.0,
			"sprite_layout": 200.0,
			"speeds": [1, 2, 4],
			"rally": {"name": "Spud huddle", "cooldown": 5.0, "duration": 2.0, "atk_mult": 2.0},
			"cheer": {"name": "Compost cheer", "cooldown": 4.0, "heal_fraction": 0.5},
		},
	}
	var crops: Array = [
		{"id": "spud_a", "name": "A", "grow_seconds": 10.0, "brains": 2.0, "coins": 1.0},
		{"id": "spud_b", "name": "B", "grow_seconds": 5.0, "brains": 1.0, "coins": 4.0},
	]
	var upgrades: Array = [
		{"id": "ok", "name": "Ok", "description": "", "currency": "coins", "base_cost": 10.0, "cost_growth": 2.0, "max_level": 0, "effect": "coin_flat", "per_level": 1.0},
	]
	var types: Array = [
		{"id": "spud_a", "name": "A", "playable": true, "combat": {"hp": 10, "atk": 5, "interval": 2, "speed": 30}},
		{"id": "spud_b", "name": "B", "playable": true, "combat": {"hp": 8, "atk": 4, "interval": 2, "speed": 30}},
		{"id": "dummy", "name": "Dummy", "playable": false, "combat": {"hp": 10, "atk": 3, "interval": 2, "speed": 0}},
	]
	var towns: Array = [
		{"id": "alpha", "name": "Alpha", "blurb": "A small town.", "requires": "", "cooldown_seconds": 10, "rewards": {"brains": 10, "coins": 7}, "consolation": {"brains": 1, "coins": 1}, "defenders": [{"type": "dummy", "count": 1}]},
		{"id": "beta", "name": "Beta", "blurb": "The next town.", "requires": "alpha", "cooldown_seconds": 10, "rewards": {"brains": 20, "coins": 20}, "consolation": {"brains": 0, "coins": 0}, "defenders": [{"type": "dummy", "count": 1}]},
	]
	return Catalog.from_parts(rules, crops, upgrades, [], towns, types)


func _farm_unit(sim: Dictionary) -> Dictionary:
	for unit in sim.units:
		if str(unit.side) == "farm":
			return unit
	return {}


func _test_battles() -> void:
	var long := _battle_catalog(12.0)
	expect(long.error == "", "battle fixture loads " + long.error)
	var town: Dictionary = long.towns[0]
	var plain := BattleSim.build(long, {"spud_a": 1}, town)
	expect_near(float(plain.units[0].x), 28.0, "farm spud starts one spacing in")
	expect_near(float(plain.units[1].x), 172.0, "dummy starts one spacing in from the far end")
	BattleSim.resolve(plain)
	expect(str(plain.outcome) == "win", "one spud beats the dummy")
	expect_near(float(plain.time), 8.0, "the walk and two swings take 8 seconds")
	expect_near(float(_farm_unit(plain).hp), 7.0, "the dummy lands one hit before it falls")
	var rallied := BattleSim.build(long, {"spud_a": 1}, town)
	BattleSim.resolve(rallied, [{"time": 5.0, "rally": true}])
	expect(str(rallied.outcome) == "win", "rally still wins")
	expect_near(float(rallied.time), 6.0, "rally drops the dummy on the first swing")
	expect_near(float(_farm_unit(rallied).hp), 10.0, "rally kills before the dummy swings")
	var cheered := BattleSim.build(long, {"spud_a": 1}, town)
	BattleSim.resolve(cheered, [{"time": 6.0, "cheer": true}])
	expect(str(cheered.outcome) == "win", "cheer still wins")
	expect_near(float(_farm_unit(cheered).hp), 10.0, "cheer tops the spud back up")
	var short := _battle_catalog(6.0)
	var timed := BattleSim.build(short, {"spud_a": 1}, short.towns[0])
	BattleSim.resolve(timed)
	expect(str(timed.outcome) == "lose", "a short clock is a loss")
	expect_near(float(timed.time), 6.0, "timeout stamps the clock")
	expect_near(float(_farm_unit(timed).hp), 7.0, "the spud is still standing at the timeout")

	var state := Farm.new_game(long)
	Farm.advance(long, state, 10.0)
	var paid := Farm.collect_plot(long, state, 0)
	expect(bool(paid.ok), "battle fixture can harvest")
	expect(state.grown == 1, "a scoop counts as grown")
	expect(int(state.army.get("spud_a", 0)) == 1, "a scoop joins the pile")
	expect(not bool(Farm.collect_plot(long, state, 0).ok), "a second scoop without growth pays nothing")
	expect(state.grown == 1, "a missed scoop does not grow the pile")
	state.army["spud_a"] = 4
	var brains := state.brains
	Farm.advance(long, state, 10.0)
	var capped := Farm.collect_plot(long, state, 0)
	expect(bool(capped.ok), "a full pile still pays")
	expect(state.brains > brains, "a full pile still receives brains")
	expect(state.grown == 2, "a full pile still counts as grown")
	expect(Raid.army_total(state) == 4, "a full pile does not grow past the cap")

	var early := Farm.new_game(long)
	early.grown = 1
	early.army = {"spud_a": 1}
	expect(not bool(Raid.begin_raid(long, early, "alpha", {"spud_a": 1}).ok), "a raid before the grown mark is refused")
	early.grown = 2
	expect(not bool(Raid.begin_raid(long, early, "alpha", {"spud_a": 2}).ok), "a raid over the pile is refused")
	expect(int(early.army.spud_a) == 1, "a refused raid keeps the pile")
	expect(not bool(Raid.begin_raid(long, early, "beta", {"spud_a": 1}).ok), "the second town stays shut")
	var begun := Raid.begin_raid(long, early, "alpha", {"spud_a": 1})
	expect(bool(begun.ok), "an unlocked raid leaves")
	expect(int(early.army.get("spud_a", 0)) == 0, "the marching spud leaves the pile")
	var fight := BattleSim.build(long, {"spud_a": 1}, long.towns[0])
	BattleSim.resolve(fight)
	var before_brains := early.brains
	var before_coins := early.coins
	var receipt := Raid.settle_raid(long, early, fight)
	expect(bool(receipt.ok), "a finished raid pays")
	expect_near(early.brains, before_brains + 10.0, "a win pays the town brains")
	expect_near(early.coins, before_coins + 7.0, "a win pays the town coins")
	expect(int(early.battle_wins.get("alpha", 0)) == 1, "a win is recorded")
	expect_near(early.raid_wait, 10.0, "a win starts the walk home")
	expect(int(early.army.get("spud_a", 0)) == 1, "the survivor comes home")
	expect(str(receipt.unlocked) == "beta", "the next town opens")
	var paid_brains := early.brains
	expect(not bool(Raid.settle_raid(long, early, fight).ok), "paying twice is refused")
	expect_near(early.brains, paid_brains, "a second pay does not change brains")

	var loss_state := Farm.new_game(short)
	loss_state.grown = 2
	loss_state.army = {"spud_a": 1}
	expect(bool(Raid.begin_raid(short, loss_state, "alpha", {"spud_a": 1}).ok), "a doomed raid can still leave")
	var doom := BattleSim.build(short, {"spud_a": 1}, short.towns[0])
	BattleSim.resolve(doom)
	var loss := Raid.settle_raid(short, loss_state, doom)
	expect(str(loss.outcome) == "lose", "timeout settles as a loss")
	expect(int(loss.get("survivors", {}).get("spud_a", 0)) == 1, "a timeout still sends the spud home")
	expect_near(loss_state.brains, 1.0, "a loss pays the consolation once")
	expect(int(loss_state.battle_wins.get("alpha", 0)) == 0, "a loss does not open the next town")
	expect(not bool(Raid.settle_raid(short, loss_state, doom).ok), "consolation is not paid twice")
	Raid.tick_wait(loss_state, 10.0)
	loss_state.army = {"spud_a": 1}
	expect(bool(Raid.begin_raid(short, loss_state, "alpha", {"spud_a": 1}).ok), "the walk home ends and another raid can leave")

	var saved := Farm.new_game(long)
	saved.grown = 3
	saved.army = {"spud_b": 2}
	saved.battle_wins = {"alpha": 1}
	saved.raid_wait = 4.5
	saved.active_raid = {"town_id": "beta", "squad": {"spud_b": 1}}
	var path := "/tmp/spudpocalypse-battle-save.json"
	expect(SaveGame.write(saved, path), "battle save writes")
	var loaded := SaveGame.load_or_new(long, path)
	expect(loaded.grown == 3, "save keeps grown")
	expect(int(loaded.army.get("spud_b", 0)) == 2, "save keeps the pile")
	expect(int(loaded.battle_wins.get("alpha", 0)) == 1, "save keeps wins")
	expect_near(loaded.raid_wait, 4.5, "save keeps the walk home")
	expect(str(loaded.active_raid.town_id) == "beta", "save keeps the raid in progress")
	var legacy := Farm.from_dict(long, {"version": 1, "brains": 3, "coins": 1, "upgrade_levels": {}, "plots": []})
	expect(legacy != null, "a version 1 farm still loads")
	expect(legacy.grown == 0, "a version 1 farm has not grown a pile")
	expect(legacy.army.is_empty(), "a version 1 farm has an empty pile")
	expect(legacy.active_raid == null, "a version 1 farm has no raid")
	DirAccess.remove_absolute(path)

	var pending := Farm.new_game(long)
	pending.grown = 2
	pending.army = {"spud_a": 1}
	pending.brains = 0.0
	expect(bool(Raid.begin_raid(long, pending, "alpha", {"spud_a": 1}).ok), "a pending raid leaves")
	var finished := Raid.finish_pending(long, pending)
	expect(bool(finished.ok) and str(finished.outcome) == "win", "coming back settles the raid")
	expect(pending.active_raid == null, "a settled raid is no longer pending")
	var settled_brains := pending.brains
	expect(not bool(Raid.finish_pending(long, pending).ok), "settling again does nothing")
	expect_near(pending.brains, settled_brains, "settling again keeps the wallet")

	var shy := Farm.new_game(short)
	shy.grown = 2
	shy.army = {"spud_a": 1}
	expect(not bool(Raid.auto_raid(short, shy).ok), "the idle policy skips a raid it would lose")
	expect(int(shy.army.get("spud_a", 0)) == 1, "a skipped raid keeps the pile")
	var bold := Farm.new_game(long)
	bold.grown = 2
	bold.army = {"spud_a": 1}
	var auto := Raid.auto_raid(long, bold)
	expect(bool(auto.ok) and str(auto.outcome) == "win", "the idle policy takes a raid it can win")
	expect_near(bold.brains, 10.0, "the idle raid pays the reward")
	expect(int(bold.army.get("spud_a", 0)) == 1, "the idle raid brings the survivor home")

	var shipped := Catalog.load_dir("res://data")
	expect(shipped.error == "", "shipped battle catalog loads " + shipped.error)
	if shipped.error != "":
		return
	var fighters := 0
	for row in shipped.zombie_types:
		expect(typeof(row.get("combat", null)) == TYPE_DICTIONARY, "combat row for " + str(row.get("id", "?")))
		fighters += 1
	expect(fighters >= 6, "playable spuds and town defenders are both in the catalog")
	var defended := 0
	for town_row in shipped.towns:
		if typeof(town_row.get("defenders", null)) == TYPE_ARRAY:
			defended += 1
	expect(defended == 3, "three towns can be raided")
	var farm := Farm.new_game(shipped)
	Farm.apply_offline(shipped, farm, 300.0)
	var brains_before := farm.brains
	var coins_before := farm.coins
	var first := Raid.auto_raid(shipped, farm)
	expect(bool(first.ok) and str(first.outcome) == "win", "a five minute nap can win Grubhollow")
	var reward: Dictionary = shipped.towns[0].rewards
	expect_near(farm.brains, brains_before + float(reward.brains), "Grubhollow brains match the catalog")
	expect_near(farm.coins, coins_before + float(reward.coins), "Grubhollow coins match the catalog")


func _has_size(rows: Array[Vector2i], x: int, y: int) -> bool:
	for row in rows:
		if row.x == x and row.y == y:
			return true
	return false
