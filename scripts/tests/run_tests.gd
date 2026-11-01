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
	_test_crew_and_lab()
	_test_rebirth_and_regions()
	_test_juice()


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
	return Catalog.from_parts(rules, crops, upgrades, [], [], [], [], [])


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
	var cat := Catalog.from_parts(rules, crops, bad, [], [], [], [], [])
	expect(cat.error.begins_with("unknown effect"), "unknown effect is rejected")
	var dup_crops: Array = crops.duplicate(true)
	dup_crops.append({"id": "spud_a", "name": "A2", "grow_seconds": 4.0, "brains": 1.0, "coins": 1.0})
	var dup := Catalog.from_parts(rules, dup_crops, [
		{"id": "ok", "name": "Ok", "description": "", "currency": "coins", "base_cost": 1.0, "cost_growth": 1.5, "max_level": 0, "effect": "coin_flat", "per_level": 1.0},
	], [], [], [], [], [])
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
	var rig_problem := AnimLibrary.validate({"id": "hero", "rig": "res://assets/hero_rig/rig.json"})
	expect(rig_problem == "", "hero rig validates " + rig_problem)
	var hero := CutoutRig.new()
	hero.name = "HeroRig"
	root.add_child(hero)
	var built := hero.build()
	expect(built == "", "hero rig builds " + built)
	if built == "":
		hero.play_idle()
		var idle_path := hero.body_path("idle")
		hero.seek(0.0)
		var lid := hero.get_node("idle/body/eye_0_blink") as CanvasItem
		expect(lid != null and not lid.visible, "blink starts shut")
		hero.seek(0.5)
		expect(lid.visible, "blink opens on the idle lid frame")
		expect(hero.body_path("idle") == idle_path, "idle body texture stays the one file")
		expect(idle_path.ends_with("idle_front/body.png"), "idle body loads from body.png")
		hero.play_walk()
		var walk_path := hero.body_path("walk")
		hero.seek(0.0)
		hero.seek(0.5)
		expect(hero.body_path("walk") == walk_path, "walk body texture stays the one file")
		expect(walk_path.ends_with("walk34/body.png"), "walk body loads from its own body.png")
		expect(idle_path != walk_path, "each set keeps its own body")
		var idle_leg := hero.get_node("idle/body/leg_l") as Node2D
		var walk_leg := hero.get_node("walk/body/leg_near") as Node2D
		expect(idle_leg.position.y < 40.0 and idle_leg.position.y > -80.0, "idle leg sits on the body got " + str(idle_leg.position))
		expect(walk_leg.position.y < 40.0 and walk_leg.position.y > -80.0, "walk leg sits on the body got " + str(walk_leg.position))
	hero.free()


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
	return Catalog.from_parts(rules, crops, upgrades, [], towns, types, [], [])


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
	var lost := Raid.auto_raid(short, shy)
	expect(bool(lost.ok) and str(lost.outcome) == "lose", "the idle policy marches a raid it would lose")
	expect_near(shy.brains, 1.0, "a lost idle raid pays consolation")
	expect(int(shy.army.get("spud_a", 0)) == 1, "a lost timeout still sends the spud home")
	expect(shy.active_raid == null, "a settled loss is not left pending")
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
	expect(defended == 7, "seven towns can be raided")
	var farm := Farm.new_game(shipped)
	Farm.apply_offline(shipped, farm, 300.0)
	var brains_before := farm.brains
	var coins_before := farm.coins
	var first := Raid.auto_raid(shipped, farm)
	expect(bool(first.ok) and str(first.outcome) == "win", "a five minute nap can win Grubhollow")
	var reward: Dictionary = shipped.towns[0].rewards
	expect_near(farm.brains, brains_before + float(reward.brains), "Grubhollow brains match the catalog")
	expect_near(farm.coins, coins_before + float(reward.coins), "Grubhollow coins match the catalog")


func _test_crew_and_lab() -> void:
	var plain := fixture()
	expect(str(plain.crops["spud_a"].rarity) == "common", "omitted rarity defaults to common")
	var locked_plots := Farm.new_game(plain)
	locked_plots.unlocked.erase("spud_b")
	locked_plots.plots.clear()
	Farm.advance(plain, locked_plots, 1.0)
	expect(str(locked_plots.plots[0].crop_id) == "spud_a", "an unlocked pattern crop is planted")
	expect(str(locked_plots.plots[1].crop_id) == "spud_a", "a locked pattern crop is skipped")

	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "crew catalog loads " + cat.error)
	if cat.error != "":
		return
	expect(str(cat.crops["shambler_russet"].rarity) == "common", "shambler keeps its rarity")
	expect(str(cat.crops["red_rot"].rarity) == "uncommon", "red rot keeps its rarity")
	expect(str(cat.crops["sweet_ghoul"].rarity) == "rare", "sweet ghoul keeps its rarity")
	expect(str(cat.crops["sleepy_russet"].rarity) == "uncommon", "sleepy russet is uncommon")
	expect(str(cat.crops["tart_rot"].rarity) == "uncommon", "tart rot keeps its rarity")
	expect(str(cat.crops["grave_crumble"].rarity) == "rare", "grave crumble keeps its rarity")
	expect(str(cat.crops["night_yam"].rarity) == "rare", "night yam keeps its rarity")
	for recipe_id in cat.mutation_order:
		var recipe: Dictionary = cat.mutations[recipe_id]
		var found := false
		for row in cat.zombie_types:
			if str(row.get("id", "")) != str(recipe_id):
				continue
			found = true
			expect(bool(row.get("playable", false)), str(recipe_id) + " is playable")
			expect(typeof(row.get("combat", null)) == TYPE_DICTIONARY, str(recipe_id) + " has combat")
			var parents: Array = recipe.parents
			expect(row.get("parents", []) == parents, str(recipe_id) + " parents match the recipe")
		expect(found, str(recipe_id) + " has a zombie row")

	var v1 := {
		"version": 1,
		"brains": 8.0,
		"coins": 5.0,
		"saved_at": 10,
		"upgrade_levels": {"extra_plot": 1},
		"plots": [
			{"crop_id": "shambler_russet", "elapsed": 12.0},
			{"crop_id": "red_rot", "elapsed": 3.5},
		],
	}
	var old := Farm.from_dict(cat, v1)
	expect(old != null, "a version 1 save loads")
	expect(old.crew.is_empty(), "a version 1 save has an empty crew")
	_expect_starters(old)
	expect(not bool(old.unlocked.get("sleepy_russet", false)), "a version 1 save leaves variants locked")
	expect_near(old.brains, 8.0, "a version 1 wallet keeps brains")
	expect_near(old.coins, 5.0, "a version 1 wallet keeps coins")
	expect_near(float(old.plots[0].elapsed), 12.0, "a version 1 plot keeps its progress")
	expect(str(old.plots[0].crop_id) == "shambler_russet", "a version 1 plot keeps its crop")
	expect(Farm.level(old, "extra_plot") == 1, "a version 1 save keeps the upgrade")

	var v2 := v1.duplicate(true)
	v2.version = 2
	v2.brains = 15.0
	v2.coins = 9.0
	v2.grown = 6
	v2.army = {"shambler_russet": 3}
	v2.battle_wins = {"grubhollow": 1}
	v2.raid_wait = 12.5
	v2.active_raid = {"town_id": "marrow_crossing", "squad": {"shambler_russet": 1}}
	var mid := Farm.from_dict(cat, v2)
	expect(mid != null, "a version 2 save loads")
	expect(mid.crew.is_empty(), "a version 2 save has an empty crew")
	_expect_starters(mid)
	expect_near(mid.brains, 15.0, "a version 2 wallet keeps brains")
	expect_near(mid.coins, 9.0, "a version 2 wallet keeps coins")
	expect_near(float(mid.plots[1].elapsed), 3.5, "a version 2 plot keeps its progress")
	expect(mid.grown == 6, "a version 2 save keeps grown")
	expect(int(mid.army.get("shambler_russet", 0)) == 3, "a version 2 save keeps the pile")
	expect(int(mid.battle_wins.get("grubhollow", 0)) == 1, "a version 2 save keeps wins")
	expect_near(mid.raid_wait, 12.5, "a version 2 save keeps the walk home")
	expect(str(mid.active_raid.town_id) == "marrow_crossing", "a version 2 save keeps the raid")

	var writer := Farm.new_game(cat)
	writer.brains = 11.0
	writer.coins = 6.0
	writer.army = {"shambler_russet": 3}
	expect(bool(Workers.assign(cat, writer, "guard", "shambler_russet", 1).ok), "a guard can be assigned before saving")
	writer.unlocked["sleepy_russet"] = true
	var blob := Farm.to_dict(writer)
	expect(int(blob.version) == 4, "saves are written as version 4")
	expect(old.eyes == 0 and old.rebirths == 0, "a version 1 save has no rebirth")
	expect(mid.eyes == 0 and mid.rebirths == 0, "a version 2 save has no rebirth")
	var round_trip := Farm.from_dict(cat, blob)
	expect(int(round_trip.eyes) == 0, "a fresh save has no eyes")
	expect(Workers.count(round_trip, "guard") == 1, "a version 3 save keeps the crew")
	expect(bool(round_trip.unlocked.get("sleepy_russet", false)), "a version 3 save keeps the unlock")
	expect(int(round_trip.army.get("shambler_russet", 0)) == 2, "a version 3 save keeps the pile")

	var lab := Farm.new_game(cat)
	lab.brains = 80.0
	lab.coins = 40.0
	expect(Lab.can_research(cat, lab, "sleepy_russet"), "sleepy russet can be researched at cost")
	var first := Lab.research(cat, lab, "sleepy_russet")
	expect(bool(first.ok), "research spends")
	expect(bool(lab.unlocked.get("sleepy_russet", false)), "research unlocks the new id")
	expect_near(lab.brains, 0.0, "research spends the brains once")
	expect_near(lab.coins, 0.0, "research spends the coins once")
	Lab.research(cat, lab, "sleepy_russet")
	expect_near(lab.brains, 0.0, "a second research does not spend brains")
	expect_near(lab.coins, 0.0, "a second research does not spend coins")
	expect(bool(lab.unlocked.get("sleepy_russet", false)), "the unlock sticks")
	expect(not Lab.can_research(cat, lab, "sleepy_russet"), "a researched recipe cannot be researched again")

	var blocked := Farm.new_game(cat)
	blocked.unlocked.erase("sweet_ghoul")
	blocked.brains = 1000.0
	blocked.coins = 1000.0
	var denied := Lab.research(cat, blocked, "night_yam")
	expect(not bool(denied.ok), "a locked parent blocks research")
	expect_near(blocked.brains, 1000.0, "a blocked recipe does not spend")
	expect(not bool(blocked.unlocked.get("night_yam", false)), "a blocked recipe stays locked")

	var march := Farm.new_game(cat)
	march.grown = 4
	march.army = {"sleepy_russet": 1}
	var refused := Raid.begin_raid(cat, march, "grubhollow", {"sleepy_russet": 1})
	expect(not bool(refused.ok), "a locked id is rejected by begin_raid")
	expect(str(refused.reason) != "", "a locked id names a reason")
	expect(int(march.army.get("sleepy_russet", 0)) == 1, "a rejected raid keeps the pile")

	var crew := Farm.new_game(cat)
	crew.army = {"shambler_russet": 5}
	var plus := Workers.assign(cat, crew, "harvest", "shambler_russet", 1)
	expect(bool(plus.ok), "assign plus moves a spud onto the job")
	expect(int(crew.army.get("shambler_russet", 0)) == 4, "assign plus removes one from the army")
	expect(Workers.count(crew, "harvest") == 1, "assign plus puts one on the job")
	expect(bool(Workers.assign(cat, crew, "harvest", "shambler_russet", 1).ok), "second harvest hire")
	expect(bool(Workers.assign(cat, crew, "harvest", "shambler_russet", 1).ok), "third harvest hire")
	expect(bool(Workers.assign(cat, crew, "harvest", "shambler_russet", 1).ok), "fourth harvest hire")
	expect(Workers.count(crew, "harvest") == 4, "harvest reaches its max")
	expect(int(crew.army.get("shambler_russet", 0)) == 1, "four hires leave one in the pile")
	var full := Workers.assign(cat, crew, "harvest", "shambler_russet", 1)
	expect(not bool(full.ok), "a full job refuses another spud")
	expect(Workers.count(crew, "harvest") == 4, "a refused hire keeps the job count")
	expect(int(crew.army.get("shambler_russet", 0)) == 1, "a refused hire keeps the pile")
	var returned := Workers.assign(cat, crew, "harvest", "shambler_russet", -1)
	expect(bool(returned.ok), "assign minus returns a spud")
	expect(Workers.count(crew, "harvest") == 3, "minus takes one off the job")
	expect(int(crew.army.get("shambler_russet", 0)) == 2, "minus puts the spud back on the pile")

	var scoop := Farm.new_game(cat)
	Farm.advance(cat, scoop, 90.0)
	expect(Farm.is_ready(cat, scoop, 0), "the first plot is ready")
	expect_near(scoop.brains, 0.0, "a ready plot stays unscooped without a crew")
	Farm.advance(cat, scoop, 5.0)
	expect_near(scoop.brains, 0.0, "an empty crew does not scoop")
	expect(Farm.is_ready(cat, scoop, 0), "the plot is still ready")
	scoop.army["shambler_russet"] = 1
	expect(bool(Workers.assign(cat, scoop, "harvest", "shambler_russet", 1).ok), "a scooper is hired")
	Farm.advance(cat, scoop, 1.0)
	expect_near(scoop.brains, 2.0, "one scooper harvests the first ready plot")
	expect(not Farm.is_ready(cat, scoop, 0), "the scooped plot starts over")
	expect(Farm.is_ready(cat, scoop, 1), "one scooper leaves the next ripe plot")

	var away := Farm.new_game(cat)
	away.army["shambler_russet"] = 1
	expect(bool(Workers.assign(cat, away, "harvest", "shambler_russet", 1).ok), "offline scooper is hired")
	var expected := _capped_offline_wallet(cat, away, float(8 * 3600))
	var report := Farm.apply_offline(cat, away, float(8 * 3600))
	expect(bool(report.capped), "a multi-hour gap stays capped")
	expect_near(float(report.applied_seconds), Farm.offline_cap(cat, away), "the gap stops at the offline cap")
	expect_near(away.brains, float(expected.brains), "harvest workers do not add a second payout")
	expect_near(away.coins, float(expected.coins), "harvest workers do not add extra coins")

	var seeded := Farm.new_game(cat)
	var old_elapsed := 45.0
	seeded.plots[0].elapsed = old_elapsed
	var old_crop := str(seeded.plots[0].crop_id)
	var old_dur := Farm.grow_duration(cat, seeded, old_crop)
	var ratio := old_elapsed / old_dur
	seeded.army["shambler_russet"] = 1
	expect(bool(Workers.assign(cat, seeded, "replant", "shambler_russet", 1).ok), "a seed duty spud is hired")
	Farm.advance(cat, seeded, 0.0)
	var best := str(seeded.plots[0].crop_id)
	expect(best == "sweet_ghoul", "plot 0 becomes the best unlocked crop")
	expect(str(seeded.plots[1].crop_id) == "red_rot", "one replant worker leaves plot 1 alone")
	var new_dur := Farm.grow_duration(cat, seeded, best)
	expect_near(float(seeded.plots[0].elapsed) / new_dur, ratio, "replant keeps the grow ratio")

	var guards := Farm.new_game(cat)
	guards.army = {"shambler_russet": 2}
	expect(bool(Workers.assign(cat, guards, "guard", "shambler_russet", 1).ok), "first guard")
	expect(bool(Workers.assign(cat, guards, "guard", "shambler_russet", 1).ok), "second guard")
	expect_near(Workers.guard_mult(guards), 1.16, "two guards multiply by 1.16")
	var guarded := BattleSim.build(cat, {"shambler_russet": 1}, _town_row(cat, "grubhollow"), Workers.guard_mult(guards))
	var farm_atk := 0.0
	var town_atk := 0.0
	for unit in guarded.units:
		if str(unit.side) == "farm":
			farm_atk = float(unit.atk)
		elif str(unit.side) == "town":
			town_atk = float(unit.atk)
	var shambler: Dictionary = _combat_of(cat, "shambler_russet")
	var scarecrow: Dictionary = _combat_of(cat, "grub_scarecrow")
	expect_near(farm_atk, float(shambler.atk) * 1.16, "a farm unit's attack takes the guard multiplier")
	expect_near(town_atk, float(scarecrow.atk), "a town unit is not multiplied")

	var squad := {"shambler_russet": 6}
	var grub := BattleSim.build(cat, squad, _town_row(cat, "grubhollow"))
	BattleSim.resolve(grub)
	expect(str(grub.outcome) == "win", "six shamblers beat Grubhollow")
	var bilge := BattleSim.build(cat, squad, _town_row(cat, "bilge_orchard"))
	BattleSim.resolve(bilge)
	expect(str(bilge.outcome) == "lose", "six shamblers lose to Bilge Orchard")


func _test_rebirth_and_regions() -> void:
	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "rebirth catalog loads " + cat.error)
	if cat.error != "":
		return
	expect(cat.regions.size() == 3, "three regions are on the map")
	var v3 := {
		"version": 3,
		"brains": 11.0,
		"coins": 4.0,
		"saved_at": 20,
		"upgrade_levels": {"extra_plot": 1},
		"grown": 6,
		"army": {"shambler_russet": 2},
		"battle_wins": {"grubhollow": 1},
		"crew": {"guard": {"shambler_russet": 1}},
		"unlocked": {"sleepy_russet": true},
		"plots": [{"crop_id": "shambler_russet", "elapsed": 4.0}],
	}
	var kept := Farm.from_dict(cat, v3)
	expect(kept != null, "a version 3 save loads")
	expect(kept.eyes == 0 and kept.rebirths == 0, "a version 3 save has no rebirth")
	expect(Workers.count(kept, "guard") == 1, "a version 3 save keeps the crew")
	expect(bool(kept.unlocked.get("sleepy_russet", false)), "a version 3 save keeps the unlock")
	expect_near(kept.brains, 11.0, "a version 3 wallet keeps brains")
	var fresh := Farm.new_game(cat)
	expect(not Rebirth.perform(cat, fresh).ok, "a new life cannot rebirth")
	expect(fresh.rebirths == 0, "a refused rebirth does not count")
	fresh.run_brains = 32000.0
	fresh.eyes = 2
	expect(Rebirth.preview(cat, fresh) == 1, "32000 counted brains bank one eye")
	expect(bool(Rebirth.buy(cat, fresh, "pocket_eyes").ok), "pocket eyes can be bought")
	expect(fresh.eyes == 0, "the buy spends the eyes")
	var before := Farm.grow_duration(cat, fresh, "shambler_russet")
	expect(bool(Rebirth.buy(cat, fresh, "old_soil").ok) == false, "old soil costs an eye the wallet no longer has")
	fresh.eyes = 1
	expect(bool(Rebirth.buy(cat, fresh, "old_soil").ok), "old soil buys")
	var faster := Farm.grow_duration(cat, fresh, "shambler_russet")
	expect_near(faster, before / 1.5, "old soil shortens the grow")
	var banked := Rebirth.perform(cat, fresh)
	expect(bool(banked.ok), "the life can rebirth")
	expect(int(banked.eyes) == 1, "the rebirth banks the one eye")
	expect(fresh.rebirths == 1, "the rebirth counts")
	expect(fresh.eyes == 1, "the banked eye is still there")
	expect(Rebirth.level(fresh, "old_soil") == 1, "old soil survives the rebirth")
	expect(Rebirth.level(fresh, "pocket_eyes") == 1, "pocket eyes survives the rebirth")
	expect_near(fresh.brains, 25.0, "the next life starts with the pocket brains")
	expect(fresh.grown == 0, "a rebirth clears the march gate")
	expect(fresh.battle_wins.is_empty(), "a rebirth clears town wins")
	expect(Workers.count(fresh, "guard") == 0, "a rebirth clears the crew")
	expect_near(fresh.run_brains, 0.0, "a rebirth starts a new count")
	expect(not Rebirth.perform(cat, fresh).ok, "a second rebirth with no count does nothing")
	expect(fresh.rebirths == 1, "the refused rebirth does not add another life")
	var grown := Farm.new_game(cat)
	grown.grown = 8
	expect(not Raid.town_unlocked(cat, grown, _town_row(cat, "brine_dock")), "the salt fen stays shut before Bilge falls")
	expect(not Raid.town_unlocked(cat, grown, _town_row(cat, "kiln_row")), "cinder stays shut before a rebirth")
	grown.battle_wins["bilge_orchard"] = 1
	expect(Raid.town_unlocked(cat, grown, _town_row(cat, "brine_dock")), "Bilge opens the salt fen")
	expect(not Raid.town_unlocked(cat, grown, _town_row(cat, "wick_post")), "Wick Post still waits on the dock")
	expect(not Raid.town_unlocked(cat, grown, _town_row(cat, "kiln_row")), "a heartland win does not open cinder")
	grown.rebirths = 1
	expect(Raid.town_unlocked(cat, grown, _town_row(cat, "kiln_row")), "a rebirth opens Kiln Row")
	expect(not Raid.town_unlocked(cat, grown, _town_row(cat, "ash_gate")), "Ash Gate waits on Kiln Row")
	var town := _town_row(cat, "brine_dock")
	grown.brains = 0.0
	grown.run_brains = 0.0
	grown.active_raid = {"town_id": "brine_dock", "squad": {}}
	var paid := Raid.settle_raid(cat, grown, {"outcome": "win", "units": []})
	expect_near(float(paid.brains), float(town.rewards.brains) * 1.5, "the salt fen pays time and a half")
	expect_near(grown.run_brains, float(paid.brains), "fen brains count toward the next eye")
	var kiln := _town_row(cat, "kiln_row")
	var squad := {"shambler_russet": 1}
	var plain := BattleSim.build(cat, squad, kiln, 1.0, 1.0)
	var hard := BattleSim.build(cat, squad, kiln, 1.0, Regions.modifier(cat, "kiln_row", "defender_hp"))
	var plain_hp := _town_hp(plain)
	var hard_hp := _town_hp(hard)
	expect(plain_hp > 0.0, "kiln has defenders")
	expect_near(hard_hp, plain_hp * 1.15, "cinder defenders are tougher")


func _town_hp(sim: Dictionary) -> float:
	for unit in sim.units:
		if str(unit.side) == "town":
			return float(unit.max_hp)
	return 0.0


func _expect_starters(state: FarmState) -> void:
	expect(bool(state.unlocked.get("shambler_russet", false)), "shambler stays unlocked")
	expect(bool(state.unlocked.get("red_rot", false)), "red rot stays unlocked")
	expect(bool(state.unlocked.get("sweet_ghoul", false)), "sweet ghoul stays unlocked")


func _capped_offline_wallet(cat: Catalog, state: FarmState, seconds: float) -> Dictionary:
	var applied := seconds
	var cap := Farm.offline_cap(cat, state)
	if applied > cap:
		applied = cap
	var brains := 0.0
	var coins := 0.0
	for plot in state.plots:
		var grow := Farm.grow_duration(cat, state, str(plot.crop_id))
		if grow <= 0.0:
			continue
		var gained := int(floor((float(plot.elapsed) + applied) / grow))
		var pay := Farm.payout(cat, state, str(plot.crop_id))
		brains += float(pay.brains) * float(gained)
		coins += float(pay.coins) * float(gained)
	return {"brains": brains, "coins": coins}


func _town_row(cat: Catalog, id: String) -> Dictionary:
	for town in cat.towns:
		if str(town.get("id", "")) == id:
			return town
	return {}


func _combat_of(cat: Catalog, id: String) -> Dictionary:
	for row in cat.zombie_types:
		if str(row.get("id", "")) != id:
			continue
		var combat = row.get("combat", {})
		if typeof(combat) == TYPE_DICTIONARY:
			return combat
	return {}


func _test_juice() -> void:
	var table := load("res://assets/audio/sounds.tres") as SoundTable
	expect(table != null, "shipped sound table loads")
	if table == null:
		return
	var shipped := table.missing()
	expect(shipped.is_empty(), "shipped sounds missing " + " | ".join(shipped))
	var buses := {
		SoundTable.HARVEST: "SFX",
		SoundTable.BUY: "SFX",
		SoundTable.HIT: "SFX",
		SoundTable.REBIRTH: "SFX",
		SoundTable.PRESS: "UI",
		SoundTable.PANEL: "UI",
		SoundTable.MUSIC: "Music",
		SoundTable.AMBIENCE: "Ambience",
	}
	for event_name in buses.keys():
		var cue := table.get_cue(event_name)
		expect(cue != null and String(cue.bus) == str(buses[event_name]), "bus for " + str(event_name))
	var music := table.get_cue(SoundTable.MUSIC)
	expect(music != null and music.loop and music.stream != null and music.stream.get_length() >= 8.0, "music bed is a loop of at least eight seconds")
	var ambience := table.get_cue(SoundTable.AMBIENCE)
	expect(ambience != null and ambience.loop and String(ambience.bus) == "Ambience" and ambience.stream != null and ambience.stream.get_length() >= 8.0, "ambience bed is a loop of at least eight seconds")
	var broken := SoundTable.new()
	var harvest := SoundCue.new()
	harvest.event = SoundTable.HARVEST
	harvest.bus = &"SFX"
	harvest.stream = load("res://assets/audio/harvest.wav")
	var again := SoundCue.new()
	again.event = SoundTable.HARVEST
	again.bus = &"Master"
	again.stream = harvest.stream
	broken.cues = [harvest, again]
	var problems := " ".join(broken.missing())
	expect(problems.contains("duplicate"), "a duplicate event shows up in missing")
	expect(problems.contains("Master"), "a bad bus shows up in missing")
	SettingsApply.ensure_buses()
	var board := SoundBoard.new()
	board.name = "SoundBoard"
	root.add_child(board)
	board.setup(table)
	board.play(SoundTable.HARVEST)
	var heard := false
	for child in board.get_children():
		var player := child as AudioStreamPlayer
		if player == null or player.stream != harvest.stream:
			continue
		heard = true
		expect(player.bus == "SFX", "harvest player uses the SFX bus")
		expect(is_equal_approx(player.volume_db, 0.0), "harvest player leaves volume_db at 0")
	expect(heard, "harvest play reaches a board player")
	board.free()
	var fresh := FarmState.new()
	expect(FarmHint.line(fresh) == "Click a ripe potato. The eyes are decorative. Probably.", "fresh state hint is the ripe-potato sentence")
	var lived := FarmState.new()
	lived.rebirths = 1
	lived.grown = 0
	expect(FarmHint.line(lived) != FarmHint.LINE, "a rebirth hides the ripe-potato sentence")
	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "juice catalog loads")
	if cat.error == "":
		var blocked := Farm.new_game(cat)
		blocked.unlocked.erase("sweet_ghoul")
		expect(Lab.block(cat, blocked, "night_yam") == "The parent spuds are still locked.", "a locked parent is the parent sentence")
	var plots_cat := fixture()
	var ripe := Farm.new_game(plots_cat)
	Farm.advance(plots_cat, ripe, 10.0)
	var scooped := Farm.collect_ready(plots_cat, ripe)
	var rows: Array = scooped.plots
	expect(rows.size() == 2, "two ripe plots return two plot entries")
	var summed := float(rows[0].brains) + float(rows[1].brains)
	expect_near(summed, float(scooped.brains), "plot entries sum to the collected brains")
	expect(Farm.SAVE_VERSION == 4, "save version stays 4")
	for version in [1, 2, 3, 4]:
		var loaded := Farm.from_dict(plots_cat, {"version": version, "brains": 4, "coins": 1, "plots": []})
		expect(loaded != null, "version %d fixture loads" % version)
		expect_near(loaded.brains, 4.0, "version %d keeps brains" % version)
	var band := ShellLayout.name_box(28, "Shambler Russet")
	expect(is_equal_approx(band.y, 36.0), "font 28 name band is 36")
	var plot := ShellLayout.plot_size(band)
	expect(plot == Vector2(280, 230), "font 28 plot is 280 by 230")
	var wrapped := ShellLayout.name_box(64, "Shambler Russet")
	expect(wrapped.y > 36.0, "a wrapping font grows the name band")
	expect(is_equal_approx(ShellLayout.plot_size(wrapped).y - 230.0, wrapped.y - 36.0), "the plot grows by only the extra band")
	var home := ShellLayout.hero(Vector2(1920, 1080), Vector2(1200, 800))
	expect(is_equal_approx(home.x, 48.0) and is_equal_approx(home.y, 764.0), "the 16:9 hero stays at x 48 and the bottom offset")
	var wide := ShellLayout.hero(Vector2(2560, 1080), Vector2(1840, 800))
	expect(is_equal_approx(wide.x, 48.0 + 320.0), "extra width moves the hero with the plots")
	var tall := ShellLayout.hero(Vector2(1920, 1200), Vector2(1200, 920))
	expect(is_equal_approx(tall.x, 48.0) and is_equal_approx(tall.y, 764.0), "extra height does not drop the hero")
	var quiet := GameSettings.defaults()
	quiet.reduced_flashing = true
	quiet.screen_shake = true
	expect(not GameSettings.allows_motion(quiet), "reduced flashing closes the motion gate")
	expect(not GameSettings.allows_shake(quiet), "reduced flashing closes the shake gate")


func _has_size(rows: Array[Vector2i], x: int, y: int) -> bool:
	for row in rows:
		if row.x == x and row.y == y:
			return true
	return false
