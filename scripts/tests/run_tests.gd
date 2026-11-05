extends SceneTree

var passed := 0
var failed := 0
var _chrome: Node
var _chrome_frames := -1
var _play = null
var _play_started := false
var _pending_shop: FarmView = null
var _pending_crew: CrewCard = null
var _pending_battle: BattleView = null
var _pending_rebirth: RebirthCard = null
var _pending_plot: PlotView = null
var _settings_queue: Array = []
var _settings_menu: SettingsMenu = null
var _settings_wait := 0
var _settings_active := false
var _settings_window := Vector2i.ZERO


func _init() -> void:
	_run()
	if _settings_queue.is_empty():
		_boot_chrome()
	else:
		_settings_active = true
		_settings_wait = 0


func _boot_chrome() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_chrome = packed.instantiate()
	root.add_child(_chrome)
	_chrome_frames = 0


func _process(delta: float) -> bool:
	if _settings_active:
		if _tick_settings_layout():
			_settings_active = false
			_boot_chrome()
		return false
	if _play != null:
		if _play.tick(delta):
			_play = null
			if failed > 0:
				print("FAILED %d passed %d" % [failed, passed])
				quit(1)
			else:
				print("OK %d tests" % passed)
				quit(0)
			return true
		return false
	if _play_started:
		return false
	if _chrome_frames < 0:
		return false
	_chrome_frames += 1
	if _chrome_frames == 1:
		var lab := _chrome.find_child("LabCard", true, false) as LabCard
		if lab != null:
			lab.open(_chrome.get("catalog"), _chrome.get("state"), _chrome.get("settings"))
		if _chrome.has_method("open_settings_tab"):
			_chrome.open_settings_tab("controls")
		if _pending_battle != null:
			_pending_battle.show_results({"outcome": "win", "brains": 4.0, "coins": 2.0, "survivors": {}, "fallen": {}, "town_id": "grubhollow"})
		return false
	if _chrome_frames < 6:
		return false
	_assert_pause_layer(_chrome)
	_assert_kit_buttons()
	_assert_plot_bar()
	_assert_lab_fade(_chrome)
	var opened := _chrome.find_child("LabCard", true, false) as CanvasItem
	if opened != null:
		opened.visible = false
	_assert_shell_chrome(_chrome)
	_assert_round5(_chrome)
	_assert_tutorial_next()
	_assert_harvest_popup()
	_assert_iso_hits()
	if _pending_shop != null:
		_assert_shop_layout_viewport(_pending_shop)
		_pending_shop.queue_free()
		_pending_shop = null
	if _pending_crew != null:
		_assert_crew_layout(_pending_crew)
		_pending_crew.queue_free()
		_pending_crew = null
	if _pending_battle != null:
		_pending_battle.queue_free()
		_pending_battle = null
	if _pending_rebirth != null:
		_pending_rebirth.queue_free()
		_pending_rebirth = null
	if _pending_plot != null:
		_pending_plot.queue_free()
		_pending_plot = null
	var lab_header := _chrome.find_child("LabHeader", true, false) as Label
	if lab_header != null:
		expect(lab_header.get_theme_font_size("font_size") == 28, "lab header font size is 28 after layout")
		expect(lab_header.label_settings != null and lab_header.label_settings.font_size == 28, "lab header label settings stay 28")
	_chrome.free()
	_play_started = true
	if failed > 0:
		print("FAILED %d passed %d" % [failed, passed])
		quit(1)
		return true
	var play_script: GDScript = load("res://scripts/tests/tutorial_play.gd")
	if play_script == null:
		expect(false, "tutorial play script loads")
		print("FAILED %d passed %d" % [failed, passed])
		quit(1)
		return true
	_play = play_script.new()
	_play.setup(self)
	return false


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
	_test_settings_menu_layout()
	_test_keybinds()
	_test_scale_and_palette()
	_test_animations()
	_test_battles()
	_test_crew_and_lab()
	_test_rebirth_and_regions()
	_test_juice()
	_test_balance_pacing()
	_test_save_fixture()
	_test_critic_ui()
	_test_playtest()
	_test_tutorial()
	_test_tutorial_catch_up()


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


func _test_settings_menu_layout() -> void:
	for window in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		for tab_name in SettingsMenu.TABS:
			_settings_queue.append({"window": window, "tab": tab_name})


func _tick_settings_layout() -> bool:
	if _settings_wait > 0:
		_settings_wait -= 1
		return false
	if _settings_queue.is_empty():
		if _settings_menu != null:
			_settings_menu.queue_free()
			_settings_menu = null
		return true
	var job: Dictionary = _settings_queue[0]
	var window: Vector2i = job.window
	var tab_name: String = job.tab
	if _settings_menu == null or _settings_window != window:
		if _settings_menu != null:
			_settings_menu.queue_free()
		_settings_window = window
		root.size = window
		_settings_menu = SettingsMenu.new()
		_settings_menu.name = "LayoutMenu"
		_settings_menu.theme = ShellTheme.build(28)
		root.add_child(_settings_menu)
		_settings_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
		_settings_menu.size = window
		_settings_menu.setup(GameSettings.defaults(), window)
		_settings_wait = 1
		return false
	_settings_menu.show_tab(tab_name)
	_assert_settings_tab_layout(_settings_menu, tab_name, window)
	_settings_queue.remove_at(0)
	_settings_wait = 1
	return false


func _assert_settings_tab_layout(menu: SettingsMenu, tab_name: String, window: Vector2i) -> void:
	var inner := menu.inner_bounds()
	var view := menu.get_viewport_rect().size
	expect(inner.size.x > 100.0 and inner.size.y > 100.0, "settings inner bounds exist for %s at %s" % [tab_name, str(window)])
	var card := menu.find_child("SettingsCard", true, false) as Control
	if card != null:
		expect(absf(card.get_global_rect().get_center().x - view.x * 0.5) <= 6.0, "settings card is centered on tab %s at %s" % [tab_name, str(window)])
		expect(card.size.y <= view.y - 40.0, "settings card fits vertically on tab %s at %s" % [tab_name, str(window)])
		expect(card.size.x >= 719.0 and card.size.x <= 921.0, "settings card width is sensible on tab %s at %s got %s" % [tab_name, str(window), str(card.size.x)])
	var scroll := menu.find_child("SettingsScroll", true, false) as Control
	var tabs := menu.find_child("SettingsTabs", true, false) as Control
	var clip := scroll.get_global_rect() if scroll != null else inner
	if scroll != null and tabs != null:
		expect(scroll.size.x > tabs.size.x + 16.0, "settings scroll fills beside tabs on %s at %s" % [tab_name, str(window)])
	for node in menu.find_children("Tab_*", "Button", true, false):
		var tab_btn := node as Button
		expect(tab_btn.custom_minimum_size.y >= 39.5 and tab_btn.custom_minimum_size.y <= 41.0, tab_btn.name + " is 40px tall on tab %s" % tab_name)
		expect(tab_btn.get_theme_font_size("font_size") == 18, tab_btn.name + " uses the menu tab type scale")
	var resume := menu.find_child("SettingsClose", true, false) as Button
	var help := menu.find_child("HowToPlay", true, false) as Button
	var footer := menu.find_child("SettingsFooter", true, false) as Control
	if resume != null and help != null and footer != null:
		expect(help.get_parent() == footer and resume.get_parent() == footer, "pause footer is one row on tab %s" % tab_name)
		expect(resume.get_global_rect().position.x > help.get_global_rect().position.x, "resume sits right of how to play on tab %s" % tab_name)
	for node in menu.find_children("*", "Control", true, false):
		var piece := node as Control
		if not piece.visible or piece.size.x < 1.0 or piece.size.y < 1.0:
			continue
		if piece.name in ["SettingsDim", "SettingsMargin", "SettingsColumn", "SettingsBody", "SettingsScroll", "SettingsContent", "SettingsTabs", "SettingsCard"]:
			continue
		if piece is ScrollContainer:
			continue
		if _inside_scroll(piece):
			var rect := piece.get_global_rect()
			if rect.size.x < 1.0 or rect.size.y < 1.0:
				continue
			if not clip.intersects(rect):
				continue
			expect(inner.position.x - 1.0 <= rect.position.x, "%s sits inside the card on tab %s at %s" % [piece.name, tab_name, str(window)])
			expect(rect.end.x <= inner.end.x + 1.0, "%s stays inside the card on tab %s at %s" % [piece.name, tab_name, str(window)])
			if piece is Label:
				var label := piece as Label
				expect(not label.clip_text, "label %s is not clipped on tab %s" % [label.name, tab_name])
				expect(not label.text.contains("…"), "label %s is not ellipsized on tab %s" % [label.name, tab_name])
			continue
		var rect := piece.get_global_rect()
		if rect.size.x < 1.0 or rect.size.y < 1.0:
			continue
		if not inner.grow(-2.0).encloses(rect):
			expect(false, "%s leaks outside the pause card on tab %s at %s got %s in %s" % [piece.name, tab_name, str(window), str(rect), str(inner)])
		if piece is Label:
			var label := piece as Label
			expect(not label.clip_text, "label %s is not clipped on tab %s" % [label.name, tab_name])
			expect(not label.text.contains("…"), "label %s is not ellipsized on tab %s" % [label.name, tab_name])
		if piece is HSlider:
			expect(rect.end.x <= inner.end.x + 0.5, "slider %s stays inside the card on tab %s" % [piece.name, tab_name])
		if piece is CheckButton:
			expect(rect.end.x <= inner.end.x + 0.5, "toggle stays inside the card on tab %s" % tab_name)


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
	var plot_problem := PlotSheets.validate()
	expect(plot_problem == "", "plot sheets validate " + plot_problem)
	var plot_frames := PlotSheets.build()
	expect(plot_frames.has_animation("ready"), "plot sheets include ready")
	expect(plot_frames.get_frame_count("grow") == 6, "plot grow has six frames")
	expect(plot_frames.get_frame_count("ready") == 6, "plot ready has six frames")
	expect(PlotSheets.grow_frame(0.0, 6) == 0, "grow scrub starts on frame 0")
	expect(PlotSheets.grow_frame(0.99, 6) == 5, "grow scrub reaches the sprout frame before ready")
	expect(PlotSheets.grow_frame(1.0, 6) == 5, "grow scrub clamps to the last frame")
	var ready_atlas := plot_frames.get_frame_texture("ready", 0) as AtlasTexture
	var grow_atlas := plot_frames.get_frame_texture("grow", 0) as AtlasTexture
	expect(ready_atlas != null and ready_atlas.atlas != null and str(ready_atlas.atlas.resource_path).ends_with("plot_ready.png"), "ready animation comes from plot_ready")
	expect(grow_atlas != null and grow_atlas.atlas != null and str(grow_atlas.atlas.resource_path).ends_with("plot_grow.png"), "grow animation comes from plot_grow")
	expect(DirAccess.open("res://assets/art_drop") == null, "art_drop staging is gone")
	expect(FileAccess.file_exists("res://assets/ui/logo/logo_title.png"), "title logo is in place")
	expect(FileAccess.file_exists("res://assets/fonts/LilitaOne-Regular.ttf"), "Lilita One is in place")
	var theme := ShellTheme.build(28)
	expect(theme != null, "ShellTheme builds")
	var variation := theme.default_font as FontVariation
	expect(variation != null and variation.base_font != null, "ShellTheme sets a font variation")
	expect(variation != null and variation.base_font != null and str(variation.base_font.resource_path).ends_with("LilitaOne-Regular.ttf"), "theme font is Lilita One")
	expect(variation != null and variation.spacing_glyph == 2, "caps tracking is 6 percent of 28")
	var green := theme.get_stylebox("normal", "Button") as StyleBoxFlat
	var soil := theme.get_stylebox("normal", "SecondaryButton") as StyleBoxFlat
	var battle := theme.get_stylebox("normal", "BattleButton") as StyleBoxFlat
	var danger := theme.get_stylebox("normal", "DangerButton") as StyleBoxFlat
	var panel := theme.get_stylebox("panel", "Panel") as StyleBoxTexture
	expect(green != null and green.bg_color.is_equal_approx(Color("426e20")), "primary button is the flat green")
	expect(green != null and is_equal_approx(green.content_margin_left, 24.0), "primary side padding is 24")
	expect(soil != null and soil.bg_color.is_equal_approx(Color("6b4424")), "secondary button is the flat soil")
	var option := theme.get_stylebox("normal", "OptionButton") as StyleBoxFlat
	expect(option != null and option.bg_color.is_equal_approx(Color("6b4424")), "option rows are flat soil")
	expect(battle != null and battle is StyleBoxFlat, "battle button is flat")
	expect(danger != null and danger.bg_color.is_equal_approx(Color("9b3a2e")), "quit button is the flat danger")
	var pressed := theme.get_stylebox("pressed", "Button") as StyleBoxFlat
	expect(pressed != null and pressed.shadow_offset == Vector2.ZERO, "pressed primary drops the shadow")
	expect(panel != null and panel.texture_margin_left == 48, "panel frame uses the 48px slice")
	var panel_import := FileAccess.get_file_as_string("res://assets/ui/panels/panel_frame.png.import")
	var plot_import := FileAccess.get_file_as_string("res://assets/plots/plot_ready.png.import")
	expect(panel_import.contains("mipmaps/generate=true"), "kit panel generates mipmaps")
	expect(plot_import.contains("mipmaps/generate=true"), "plot sheets generate mipmaps")


func _assert_shell_chrome(main: Node) -> void:
	var card := main.find_child("SettingsCard", true, false) as Panel
	expect(card != null, "settings card exists")
	if card != null:
		var panel_box := card.get_theme_stylebox("panel") as StyleBoxTexture
		expect(panel_box != null and panel_box.texture != null and str(panel_box.texture.resource_path).ends_with("panel_frame.png"), "settings card uses the kit frame")
	var title := main.find_child("TitleScreen", true, false) as CanvasItem
	expect(title != null and title.is_visible_in_tree(), "title is on screen before play")
	var farm := main.find_child("FarmView", true, false) as CanvasItem
	expect(farm != null and not farm.is_visible_in_tree(), "farm stays hidden on the title")
	expect(str(main.get("_screen")) == "title", "shell screen is title")
	var play := main.find_child("PlayButton", true, false) as Button
	expect(play != null and play.is_visible_in_tree() and play.text == "Play", "play is on the title")
	if play != null:
		var play_box := play.get_theme_stylebox("normal") as StyleBoxFlat
		expect(play_box != null and play_box.bg_color.is_equal_approx(Color("426e20")), "play is the flat primary")
		expect(play.custom_minimum_size.y <= 48.5, "play is the compact primary")
		var title_settings := main.find_child("TitleSettingsButton", true, false) as Button
		var soil_box := title_settings.get_theme_stylebox("normal") as StyleBoxFlat if title_settings != null else null
		expect(soil_box != null and soil_box.bg_color.is_equal_approx(Color("6b4424")), "title settings is the flat secondary")
	var title_quit := main.find_child("TitleQuitButton", true, false) as Button
	expect(title_quit != null and title_quit.text == "Quit game", "title quit says Quit game")
	expect(main.find_child("TitleMark", true, false) == null, "title does not repeat the name under the logo")
	var logo := main.find_child("TitleLogo", true, false) as TextureRect
	expect(logo != null and logo.texture != null and str(logo.texture.resource_path).ends_with("logo_title.png"), "title logo stays")
	var wallet := main.find_child("Wallet", true, false) as Label
	expect(wallet != null and not wallet.visible, "wallet string is not shown")
	expect(wallet == null or not wallet.is_visible_in_tree(), "wallet is not on the title")
	var scoop := main.find_child("ScoopButton", true, false) as Button
	if scoop != null:
		var scoop_box := scoop.get_theme_stylebox("normal") as StyleBoxFlat
		expect(scoop_box != null and scoop_box.bg_color.is_equal_approx(Color("426e20")), "scoop stays the #426e20 primary")
	var gear := main.find_child("SettingsButton", true, false) as Button
	expect(gear != null and gear.text == "" and gear.custom_minimum_size == Vector2(48, 48), "farm settings is a 48px gear")
	if gear != null and gear.icon != null:
		expect(str(gear.icon.resource_path).ends_with("icon_gear.png"), "farm settings uses the gear icon")
	var status := main.find_child("Status", true, false) as Label
	var host := main.find_child("ShakeHost", true, false) as Control
	expect(status != null and host != null and status.get_parent() == host.get_parent(), "status sits with the field column")
	if status != null and host != null and status.get_parent() == host.get_parent():
		var column := status.get_parent()
		expect(column.get_children().find(status) < column.get_children().find(host), "status is below the HUD and above the field")
	var bottom := main.find_child("BottomBar", true, false)
	expect(bottom != null and bottom.find_child("Status", true, false) == null, "status is not in the button bar")
	var brain := main.find_child("BrainIcon", true, false) as TextureRect
	var coin := main.find_child("CoinIcon", true, false) as TextureRect
	expect(brain != null and coin != null and brain.get_parent() == coin.get_parent(), "brain and coin icons share the resource row")
	if brain != null and coin != null and brain.get_parent() == coin.get_parent():
		var row := brain.get_parent().get_children()
		var brain_at := row.find(brain)
		var coin_at := row.find(coin)
		expect(row[brain_at + 1] is Label, "one count sits between the brain icon and the coin icon")
		expect(row[coin_at + 1] is Label, "the coin icon has its own count")
		var coin_count := row[coin_at + 1] as Label
		expect(coin_count.get_theme_color("font_color").is_equal_approx(Color("ffe14d")), "coin count is gold")
		expect(main.find_child("EyeIcon", true, false) != null, "eyes have an icon")
	var pill := main.find_child("ResourcePill", true, false) as Control
	if pill != null:
		var top := main.find_child("TopBar", true, false) as Container
		if top != null:
			top.notification(Container.NOTIFICATION_SORT_CHILDREN)
		expect(pill.custom_minimum_size == Vector2(300, 56), "resource pill minimum is 300 by 56")
		expect(pill.size.x >= 300.0 and pill.size.y >= 56.0 and pill.size.y <= 72.0, "resource pill lays out near 300 by 56 got " + str(pill.size))
	var menu := main.find_child("SettingsMenu", true, false)
	if menu != null:
		menu.show_tab("video")
		var video_tab := menu.find_child("Tab_video", true, false) as Button
		var audio_tab := menu.find_child("Tab_audio", true, false) as Button
		expect(video_tab != null and audio_tab != null, "pause tabs exist")
		if video_tab != null and audio_tab != null:
			expect(video_tab.modulate == Color.WHITE and audio_tab.modulate == Color.WHITE, "pause tabs are not dimmed with modulate")
			var active_box := video_tab.get_theme_stylebox("normal") as StyleBoxFlat
			var idle_box := audio_tab.get_theme_stylebox("normal") as StyleBoxFlat
			expect(active_box != null and active_box.bg_color.is_equal_approx(Color("734d25")) and active_box.border_width_left == 3, "active pause tab is selected soil with a gold mark")
			expect(idle_box != null and idle_box.bg_color.is_equal_approx(Color("2a1d12")), "inactive pause tab is the dark fill")
			expect(video_tab.get_theme_color("font_color").is_equal_approx(Color("f8efda")), "pause tab label is bone")
			expect(audio_tab.get_theme_color("font_color").is_equal_approx(Color("b3a18c")), "inactive pause tab label is soil")
		var reset_video: Button = null
		for node in menu.find_children("*", "Button", true, false):
			var candidate := node as Button
			if candidate.text == "Reset video":
				reset_video = candidate
		expect(reset_video != null and reset_video.custom_minimum_size.y <= 36.5, "reset video is the small tier")
		if reset_video != null:
			expect(reset_video.size_flags_horizontal != Control.SIZE_EXPAND_FILL, "reset video is not full width")
		var resolution := menu.find_child("Resolution", true, false) as OptionButton
		expect(resolution != null, "resolution dropdown exists")
		if resolution != null:
			var arrow := resolution.get_theme_icon("arrow")
			expect(arrow != null and arrow.get_width() == 24 and arrow.get_height() == 24, "option arrow is 24px")
			var option_box := resolution.get_theme_stylebox("normal")
			expect(option_box != null and option_box.content_margin_right >= 40, "option text leaves room for the arrow")
	var quit_button := main.find_child("QuitButton", true, false) as Button
	expect(quit_button != null, "quit button exists")
	if quit_button != null:
		var quit_box := quit_button.get_theme_stylebox("normal") as StyleBoxFlat
		expect(quit_box != null and quit_box.bg_color.is_equal_approx(Color("9b3a2e")), "quit uses the flat danger button")
		expect(quit_button.text == "Quit game", "quit says Quit game")
	var resume := main.find_child("SettingsClose", true, false) as Button
	expect(resume != null, "resume button exists")
	if resume != null:
		var resume_box := resume.get_theme_stylebox("normal") as StyleBoxFlat
		expect(resume_box != null and resume_box.bg_color.is_equal_approx(Color("426e20")), "resume uses the flat primary")
		expect(resume.text == "Resume", "resume stays Resume")
	var crew := main.find_child("CrewCard", true, false)
	expect(crew != null, "crew card exists")
	if crew != null:
		crew.open(main.get("catalog"), main.get("state"), main.get("settings"))
		var crew_panel: Panel = null
		for child in crew.get_children():
			if child is Panel:
				crew_panel = child
		expect(crew_panel != null, "crew panel exists")
		if crew_panel != null:
			var crew_box := crew_panel.get_theme_stylebox("panel") as StyleBoxTexture
			expect(crew_box != null and crew_box.texture != null and str(crew_box.texture.resource_path).ends_with("panel_frame.png"), "crew card uses the kit frame")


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
	farm.grown = maxi(farm.grown, int(shipped.rules.battle.unlock_grown))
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
	expect(int(blob.version) == 5, "saves are written as version 5")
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
	var grow0 := Farm.grow_duration(cat, scoop, str(scoop.plots[0].crop_id))
	Farm.advance(cat, scoop, grow0)
	expect(Farm.is_ready(cat, scoop, 0), "the first plot is ready")
	expect_near(scoop.brains, 0.0, "a ready plot stays unscooped without a crew")
	Farm.advance(cat, scoop, 5.0)
	expect_near(scoop.brains, 0.0, "an empty crew does not scoop")
	expect(Farm.is_ready(cat, scoop, 0), "the plot is still ready")
	scoop.army["shambler_russet"] = 1
	Tutorial.finish(scoop)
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
	Tutorial.finish(seeded)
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
	fresh.run_brains = 15000.0
	fresh.eyes = 2
	expect(Rebirth.preview(cat, fresh) == 1, "15000 counted brains bank one eye")
	expect(bool(Rebirth.buy(cat, fresh, "pocket_eyes").ok), "pocket eyes can be bought")
	expect(fresh.eyes == 0, "the buy spends the eyes")
	var before := Farm.grow_duration(cat, fresh, "shambler_russet")
	expect(bool(Rebirth.buy(cat, fresh, "old_soil").ok) == false, "old soil costs an eye the wallet no longer has")
	var poor := RowCopy.rebirth(cat, fresh, "old_soil", false)
	expect(poor.button == "Spend 1 eye", "one eye stays singular")
	expect(poor.body.find("Short") < 0, "rebirth rows do not add a short line")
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
	grown.grown = 30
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
	expect(music != null and music.loop and music.stream != null and music.stream.get_length() >= 60.0, "music bed is a loop of at least sixty seconds")
	expect(music != null and music.stream is AudioStreamOggVorbis, "music bed is an ogg")
	expect(absf(linear_to_db(GameSettings.defaults().music) + 12.0) < 0.05, "default music bus is about -12 dB")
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
	expect(Farm.SAVE_VERSION == 5, "save version is 5")
	for version in [1, 2, 3, 4, 5]:
		var loaded := Farm.from_dict(plots_cat, {"version": version, "brains": 4, "coins": 1, "plots": []})
		expect(loaded != null, "version %d fixture loads" % version)
		expect_near(loaded.brains, 4.0, "version %d keeps brains" % version)
		expect(not loaded.tutorial_done and loaded.tutorial_step == 0, "version %d restarts the guided tutorial" % version)
		expect(loaded.tutorial_version == Tutorial.VERSION, "version %d adopts the tutorial version" % version)
	var band := ShellLayout.name_box(28, "Shambler Russet")
	expect(is_equal_approx(band.y, 36.0), "font 28 name band is one line")
	var long_name := ShellLayout.name_box(28, "Shambler Russet Shambler Russet")
	expect(is_equal_approx(long_name.y, band.y), "a long crop name stays one line")
	var plot := ShellLayout.plot_size(band)
	expect(is_equal_approx(plot.x, 192.0), "font 28 plot is 192 wide so the potato can sit near 180")
	var bigger := ShellLayout.name_box(64, "Shambler Russet")
	expect(bigger.y > band.y, "a larger font grows the one-line band")
	expect(is_equal_approx(ShellLayout.plot_size(bigger).y - plot.y, bigger.y - band.y), "the plot grows by only the extra band")
	var step := ShellLayout.pitch(band)
	expect(step.x >= band.x + 16.0, "same-y plot names keep a 16px gap")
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


func _battle_text_clears_lip(box: StyleBox, _pressed: bool = false) -> bool:
	var tex := box as StyleBoxTexture
	if tex == null:
		return false
	return tex.texture_margin_top + tex.texture_margin_bottom < float(ShellTheme.KIT_HEIGHT)


func _test_critic_ui() -> void:
	var theme := ShellTheme.build(28)
	var flat := theme.get_stylebox("normal", "PrimaryFlat") as StyleBoxFlat
	var flat_off := theme.get_stylebox("disabled", "PrimaryFlat") as StyleBoxFlat
	expect(flat != null and flat.bg_color.is_equal_approx(Color("426e20")), "primary flat fill is #426e20")
	expect(theme.get_color("font_color", "PrimaryFlat").is_equal_approx(Color("f8efda")), "primary flat label is bone")
	expect(flat_off != null and flat_off.bg_color.is_equal_approx(Color("8a7f6c")), "primary flat disabled is the grey face")
	expect(theme.get_color("font_disabled_color", "PrimaryFlat").is_equal_approx(Color("150801")), "primary flat disabled label is ink")
	expect(theme.get_color("font_color", "LockLine").is_equal_approx(Color("ffe14d")), "lock line is gold")
	var title_font := theme.get_font("font", "TitleMark") as FontVariation
	expect(title_font != null and title_font.base_font != null and str(title_font.base_font.resource_path).ends_with("LilitaOne-Regular.ttf"), "TitleMark theme font is Lilita One")
	var plot := load("res://scenes/plot.tscn").instantiate() as PlotView
	root.add_child(plot)
	if not plot.is_node_ready():
		plot.notification(Node.NOTIFICATION_READY)
	plot.apply_font(28, "Shambler Russet")
	plot.show_plot("Shambler Russet", 0.0, 120.0, false, Color.WHITE, true)
	var name_label := plot.get_node("CropName") as Label
	expect(name_label.text == "Shambler Russet", "shambler russet shows the full plot name")
	expect(not name_label.text.contains("…"), "shambler russet plot name is not truncated")
	name_label.text = "Shambler Russet and another Shambler Russet"
	plot.apply_font(28, name_label.text)
	expect(name_label.autowrap_mode == TextServer.AUTOWRAP_OFF, "crop name does not wrap")
	expect(name_label.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "crop name ellipsizes on one line")
	expect(name_label.get_line_count() == 1, "crop name stays on one line")
	var name_rect := name_label.get_rect()
	var tile := (plot.get_node("SoilPatch") as Control).get_rect()
	var bar := plot.get_node("GrowthBar") as ColorRect
	var bar_rect := bar.get_rect()
	expect(not name_rect.intersects(bar_rect), "plot name and growth bar do not overlap")
	expect(is_equal_approx(name_rect.get_center().x, tile.get_center().x), "name is centered on the tile")
	expect(is_equal_approx(tile.position.y, name_rect.end.y + 8.0), "name sits 8px above the tile")
	expect(is_equal_approx(bar.offset_top, tile.end.y + 8.0), "growth bar sits 8px below the tile")
	var track := plot.get_node("GrowthTrack") as ColorRect
	expect(track != null, "growth track exists")
	if track != null:
		var track_rect := track.get_rect()
		expect(is_equal_approx(track_rect.size.x, 96.0), "growth track is 96px")
		expect(is_equal_approx(track_rect.get_center().x, tile.get_center().x), "growth track is centered on the tile")
		expect(is_equal_approx(track.offset_top, tile.end.y + 8.0), "growth track sits 8px below the tile")
	var sprite := plot.get_node("PotatoSprite") as AnimatedSprite2D
	var drawn := 256.0 * sprite.scale.x
	expect(drawn >= 176.0 and drawn <= 200.0, "potato tile is about 180px wide got " + str(drawn))
	expect(sprite.position.distance_to(tile.get_center()) < 1.0, "potato center sits on the tile")
	_pending_plot = plot
	var shipped := Catalog.load_dir("res://data")
	expect(shipped.error == "", "critic catalog loads")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	farm.unlocked["sleepy_russet"] = true
	farm.unlocked["red_rot"] = true
	farm.army["shambler_russet"] = 2
	farm.army["red_rot"] = 2
	farm.brains = 200.0
	farm.coins = 200.0
	var lab := LabCard.new()
	root.add_child(lab)
	lab.theme = theme
	lab.open(shipped, farm, GameSettings.defaults())
	var saw_stats := false
	var saw_tail := false
	for node in lab.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text.find("Uncommon · Drowsy") >= 0:
			saw_stats = true
		if label.text.find("Already in the dirt.") >= 0:
			saw_tail = true
	expect(saw_stats, "lab stats are title case with a middle dot")
	expect(not saw_tail, "unlocked lab cost does not repeat already in the dirt")
	var research := lab.find_child("Research_tart_rot", true, false) as Button
	expect(research != null and research.get_theme_stylebox("normal") is StyleBoxFlat, "research is a flat button")
	expect(research != null and research.custom_minimum_size.y <= 36.5, "research is the small tier")
	expect(research != null and research.size_flags_horizontal == Control.SIZE_SHRINK_CENTER, "research button does not stretch full width")
	expect(research != null and research.get_theme_color("font_color").is_equal_approx(Color("f8efda")), "research label uses bone")
	var crew_title := lab.find_child("PanelHeader", true, false)
	for node in lab.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text == "Mutation lab":
			expect(label.get_theme_font_size("font_size") == 28, "lab header is 28px")
			expect(label.label_settings != null and label.label_settings.font_size == 28, "lab header label settings are 28px")
			var lab_font: Font = label.label_settings.font if label.label_settings != null else null
			var lab_path := lab_font.resource_path if lab_font != null else ""
			expect(lab_path.ends_with("LilitaOne-Regular.ttf"), "lab header font is Lilita One")
			break
	var fade := lab.find_child("LabFade", true, false) as Control
	expect(fade != null and fade.mouse_filter == Control.MOUSE_FILTER_IGNORE, "lab fade does not block the list")
	lab.free()
	var crew := CrewCard.new()
	root.add_child(crew)
	crew.theme = theme
	crew.open(shipped, farm, GameSettings.defaults())
	var blob := ""
	for node in crew.find_children("*", "Label", true, false):
		blob += (node as Label).text + "\n"
	expect(blob.contains("Scoop duty"), "scoop duty heading is present")
	expect(blob.contains("Seed duty"), "seed duty heading is present")
	expect(blob.find("Scoop duty.") < 0, "job headings have no period after the name")
	expect(blob.contains("Shambler Russet  Pile 2"), "crop rows drop the trailing period")
	expect(blob.find("Pile 2.") < 0, "crop rows have no trailing period")
	var crew_title_label: Label = null
	for node in crew.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text == "The crew":
			crew_title_label = label
			break
	expect(crew_title_label != null, "crew title exists")
	if crew_title_label != null:
		expect(crew_title_label.get_theme_font_size("font_size") == 28, "crew header is 28px on the rendered label")
		expect(_theme_font_path(crew_title_label.get_theme_font("font")).ends_with("LilitaOne-Regular.ttf"), "crew header font is Lilita One")
	var crew_rows := crew.find_children("CrewCropRow", "HBoxContainer", true, false)
	expect(crew_rows.size() >= 1, "crew crop row exists")
	crew.size = Vector2(1280, 720)
	_pending_crew = crew
	var parked_settings := GameSettings.defaults()
	parked_settings.reduced_flashing = true
	var parked_catalog := Catalog.load_dir("res://data")
	expect(parked_catalog.error == "", "parked critic catalog loads")
	var battle := BattleView.new()
	root.add_child(battle)
	battle.theme = ShellTheme.build(28)
	battle.size = Vector2(1920, 1080)
	battle.begin(parked_catalog, parked_settings, {"outcome": "", "tick_seconds": 0.25, "rally_cd": 0.0, "cheer_cd": 0.0}, "Grubhollow")
	var rally := battle.find_child("RallyButton", true, false) as Button
	expect(rally != null and rally.custom_minimum_size.y <= 36.5, "battle top bar buttons are the small tier")
	expect(rally != null and is_equal_approx(rally.get_theme_stylebox("normal").expand_margin_bottom, 0.0), "battle top bar face is not shrunk")
	_pending_battle = battle
	var rebirth := RebirthCard.new()
	root.add_child(rebirth)
	rebirth.theme = ShellTheme.build(28)
	rebirth.size = Vector2(1920, 1080)
	var rebirth_state := Farm.new_game(parked_catalog)
	rebirth_state.eyes = 1
	rebirth.open(parked_catalog, rebirth_state, parked_settings)
	_pending_rebirth = rebirth


func _theme_font_path(font: Font) -> String:
	if font == null:
		return ""
	if font is FontVariation:
		var base := (font as FontVariation).base_font
		return base.resource_path if base != null else ""
	return font.resource_path


func _nunito_weight(font: Font) -> int:
	if font is FontVariation:
		return int((font as FontVariation).variation_opentype.get(ShellTheme.WGHT_TAG, 0))
	return 0


func _weight_changes_width(font: Font, sample: String) -> bool:
	if not (font is FontVariation):
		return false
	var variation := font as FontVariation
	if variation.base_font == null or sample == "":
		return false
	var plain := FontVariation.new()
	plain.base_font = variation.base_font
	var live_w := variation.get_string_size(sample, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	var plain_w := plain.get_string_size(sample, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	return live_w > plain_w + 1.0


func _assert_key_chip(button: Button) -> void:
	var rect := button.get_global_rect()
	var font := button.get_theme_font("font")
	var px := button.get_theme_font_size("font_size")
	var text_w := 0.0
	if font != null:
		text_w = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var want := maxf(48.0, text_w + 24.0)
	expect(absf(rect.size.y - 40.0) <= 1.0, "key chip %s is 40px tall got %s" % [button.text, str(rect.size)])
	expect(rect.size.x + 0.5 >= 48.0, "key chip %s is at least 48px wide got %s" % [button.text, str(rect.size.x)])
	expect(absf(rect.size.x - want) <= 1.5, "key chip %s width is text plus 12px padding got %s want %s" % [button.text, str(rect.size.x), str(want)])
	var box := button.get_theme_stylebox("normal")
	var inner := rect.size.x - box.content_margin_left - box.content_margin_right
	expect(text_w <= inner + 0.5, "key chip %s text fits got text %s inner %s" % [button.text, str(text_w), str(inner)])
	expect(button.alignment == HORIZONTAL_ALIGNMENT_CENTER, "key chip text is centered")
	expect(is_equal_approx(box.content_margin_left, 12.0) and is_equal_approx(box.content_margin_right, 12.0), "key chip has 12px horizontal padding")
	expect(is_equal_approx(box.content_margin_top, box.content_margin_bottom), "key chip text is vertically centered")


func _assert_crew_layout(crew: CrewCard) -> void:
	var header := crew.find_child("CrewHeader", true, false) as Label
	expect(header != null, "crew header node exists")
	if header != null:
		var header_font := header.get_theme_font("font")
		var header_px := header.get_theme_font_size("font_size")
		expect(header_px == 28, "crew header font size is 28 after layout")
		expect(_theme_font_path(header_font).ends_with("LilitaOne-Regular.ttf"), "crew header theme font is Lilita One after layout")
		var lilita := load(ShellTheme.FONT_PATH) as Font
		if lilita != null and header_font != null:
			var live_w := header_font.get_string_size("The crew", HORIZONTAL_ALIGNMENT_LEFT, -1, header_px).x
			var face_w := lilita.get_string_size("The crew", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			expect(absf(live_w - face_w) <= 1.0, "crew header shapes as Lilita 28 got %s want %s" % [str(live_w), str(face_w)])
	var duty := crew.find_child("CrewDuty", true, false) as Label
	var crop := crew.find_child("CrewCropLabel", true, false) as Label
	expect(duty != null and crop != null, "crew duty and crop labels exist")
	if duty != null and crop != null:
		expect(crop.get_theme_font_size("font_size") == duty.get_theme_font_size("font_size"), "crew child font size matches the parent row")
		var body_font := crop.get_theme_font("font")
		var body_px := crop.get_theme_font_size("font_size")
		expect(body_px == 18, "crew body is Nunito 18")
		expect(crop.get_theme_color("font_color").is_equal_approx(Color("f8efda")), "crew body is bone")
		expect(duty.get_theme_color("font_color").is_equal_approx(Color("f8efda")), "crew duty is bone")
		expect(_theme_font_path(body_font).ends_with("Nunito-Variable.ttf"), "crew body font is Nunito")
		expect(_theme_font_path(duty.get_theme_font("font")).ends_with("Nunito-Variable.ttf"), "crew duty font is Nunito")
		expect(duty.get_theme_font_size("font_size") == 18, "crew duty is 18px")
		expect(_nunito_weight(body_font) == 700, "crew body theme font is Nunito bold")
		expect(_weight_changes_width(body_font, "Scoop duty"), "crew body weight changes the drawn width")
	for node in crew.find_children("JobPlus_*", "Button", true, false):
		var button := node as Button
		if button.get_parent() is Container:
			(button.get_parent() as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
		var rect := button.get_global_rect()
		expect(button.custom_minimum_size.x <= 36.5 and button.custom_minimum_size.y <= 36.5, "stepper button is 36px got " + str(button.custom_minimum_size))
		expect(button.get_theme_stylebox("normal") is StyleBoxFlat, "stepper is a round flat button")
		expect(button.get_theme_font_size("font_size") == 22, "stepper glyph is 22px")
		expect(button.get_theme_color("font_color").is_equal_approx(Color("f8efda")), "stepper glyph is bone")
		var step_font := button.get_theme_font("font")
		var step_path := step_font.resource_path if step_font != null else ""
		expect(step_path.ends_with("LilitaOne-Regular.ttf"), "stepper glyph is Lilita One")
		var font := button.get_theme_font("font")
		var px := button.get_theme_font_size("font_size")
		var glyph := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_CENTER, -1, px)
		var box := button.get_theme_stylebox("normal")
		var inner_w := rect.size.x - box.content_margin_left - box.content_margin_right
		var inner_h := rect.size.y - box.content_margin_top - box.content_margin_bottom
		expect(glyph.x <= inner_w + 0.5 and glyph.y <= inner_h + 0.5, "stepper glyph sits inside the button got glyph %s inner %s" % [str(glyph), str(Vector2(inner_w, inner_h))])
		break
	var count := crew.find_child("CrewCount", true, false) as Label
	expect(count != null and count.label_settings != null and count.label_settings.font_size == 22, "crew count is Lilita 22")


func _hotkey(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	event.echo = false
	event.keycode = code
	event.physical_keycode = code
	return event


func _assert_pause_layer(main: Node) -> void:
	var menu := main.find_child("SettingsMenu", true, false) as Control
	var lab := main.find_child("LabCard", true, false) as Control
	expect(menu != null and lab != null and menu.visible and lab.visible, "pause and lab are both open")
	if menu == null or lab == null:
		return
	expect(menu.z_index > lab.z_index, "pause draws above the lab")
	expect(menu.get_index() > lab.get_index(), "pause is the top overlay sibling")
	var card := menu.find_child("SettingsCard", true, false) as Control
	expect(card != null and card.size.x >= 719.0 and card.size.x <= 921.0, "pause card width fits the kit got %s" % str(card.size if card != null else Vector2.ZERO))
	var scroll := menu.find_child("SettingsScroll", true, false) as Control
	var tab_col := menu.find_child("SettingsTabs", true, false) as Control
	expect(scroll != null and tab_col != null and scroll.size.x > tab_col.size.x + 16.0, "settings scroll fills beside tabs got scroll %s tabs %s" % [str(scroll.size if scroll != null else Vector2.ZERO), str(tab_col.size if tab_col != null else Vector2.ZERO)])
	var body := menu.find_child("SettingsBody", true, false) as BoxContainer
	expect(body != null and int(body.get_theme_constant("separation")) == 24, "pause tabs have a 24px gap")
	var label := menu.find_child("BindLabel_collect_all", true, false) as Label
	var chip := menu.find_child("Bind_collect_all", true, false) as Button
	expect(label != null and label.text == "Collect all", "control labels are sentence case")
	if label != null and chip != null and label.get_parent() is Container:
		(label.get_parent() as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
		expect(is_equal_approx(label.custom_minimum_size.x, 360.0), "control label column is 360px")
		var gap := chip.position.x - (label.position.x + label.size.x)
		expect(absf(gap - 24.0) <= 1.5, "key chip sits 24px after the label got " + str(gap))
		_assert_key_chip(chip)
	var escape := menu.find_child("Bind_settings_back", true, false) as Button
	expect(escape != null and escape.text == "Escape", "escape chip is present")
	if escape != null:
		if escape.get_parent() is Container:
			(escape.get_parent() as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
		_assert_key_chip(escape)
	var resume := menu.find_child("SettingsClose", true, false) as Button
	var quit := menu.find_child("QuitButton", true, false) as Button
	var footer := menu.find_child("SettingsFooter", true, false) as Control
	if resume != null and quit != null and footer != null:
		if footer is Container:
			(footer as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
		expect(resume.get_parent() == footer and quit.get_parent() == footer, "pause footer is one row")
		expect(resume.get_global_rect().position.x > quit.get_global_rect().position.x, "resume sits to the right of quit")
		expect(resume.custom_minimum_size.y <= 48.5 and quit.custom_minimum_size.y <= 48.5, "pause footer buttons are compact")
		if card != null:
			expect(quit.get_global_rect().end.x <= card.get_global_rect().end.x - 20.0, "footer buttons sit inside the card")
	var dim := menu.find_child("SettingsDim", true, false) as ColorRect
	expect(dim != null and dim.color.is_equal_approx(ShellTheme.SCRIM), "pause scrim is 60 percent #0d0805")
	var was_paused := bool(main.get("paused"))
	lab.visible = false
	main.call("_unhandled_input", _hotkey(KEY_M))
	expect(not lab.visible, "mutation lab hotkey is blocked while pause is open")
	main.call("_unhandled_input", _hotkey(KEY_P))
	expect(bool(main.get("paused")) == was_paused, "pause hotkey is blocked while the menu is open")
	lab.visible = true
	main.call("_unhandled_input", _hotkey(KEY_ESCAPE))
	expect(not menu.visible, "escape closes pause")
	expect(lab.visible, "escape on pause leaves the lab open underneath")


func _assert_kit_buttons() -> void:
	if _chrome == null:
		return
	for node_name in ["PlayButton", "TitleSettingsButton", "TitleQuitButton", "ScoopButton", "RaidButton", "CrewButton", "RebirthButton"]:
		var button := _chrome.find_child(node_name, true, false) as Button
		expect(button != null, node_name + " exists for kit height")
		if button == null:
			continue
		expect(button.custom_minimum_size.y <= 48.5 and button.custom_minimum_size.y >= 39.5, node_name + " is a compact tier")
	var title_bg := _chrome.find_child("TitleBackground", true, false) as ColorRect
	var farm_bg := _chrome.find_child("Background", true, false) as ColorRect
	expect(title_bg != null and farm_bg != null and title_bg.color.is_equal_approx(farm_bg.color) and title_bg.color.is_equal_approx(ShellTheme.SCENE_BG), "title and farm share one dark background")
	var flavor := _chrome.find_child("Flavor", true, false) as Label
	var status := _chrome.find_child("Status", true, false) as Label
	for line in [flavor, status]:
		var label := line as Label
		expect(label != null, "farm status line exists")
		if label == null:
			continue
		var line_font: Font = label.get_theme_font("font")
		expect(label.get_theme_font_size("font_size") == 16, label.name + " is Nunito 16")
		expect(label.get_theme_color("font_color").is_equal_approx(Color("b3a18c")), label.name + " is #b3a18c")
		expect(_theme_font_path(line_font).ends_with("Nunito-Variable.ttf"), label.name + " theme font is Nunito")
		expect(_nunito_weight(line_font) == 400, label.name + " is Nunito regular")
		expect(_weight_changes_width(line_font, "The soil kept"), label.name + " weight changes the drawn width")
	if _pending_battle != null:
		var battle_bg := _pending_battle.find_child("BattleBackground", true, false) as ColorRect
		var lane := _pending_battle.find_child("BattleLane", true, false) as ColorRect
		expect(battle_bg != null and battle_bg.color.is_equal_approx(ShellTheme.SCENE_BG), "battle uses the shared background")
		expect(lane != null and _contrast(lane.color, ShellTheme.SCENE_BG) >= 3.0, "battle lane contrast is at least 3 to 1")
		var results_dim := _pending_battle.get("_results_dim") as ColorRect
		expect(results_dim != null and results_dim.color.is_equal_approx(ShellTheme.SCRIM), "results scrim is 60 percent #0d0805")
		for node_name in ["RallyButton", "CheerButton", "SpeedButton", "SkipButton", "ResultsDismiss"]:
			var button := _pending_battle.find_child(node_name, true, false) as Button
			expect(button != null and button.custom_minimum_size.y <= 48.5, node_name + " is compact got " + str(button.custom_minimum_size if button != null else Vector2.ZERO))
		var results_title := _pending_battle.find_child("ResultsTitle", true, false) as Label
		expect(results_title != null and results_title.get_theme_font_size("font_size") == 28, "results title is Lilita 28")
		var grid := _pending_battle.find_child("ResultsGrid", true, false) as GridContainer
		expect(grid != null and grid.columns == 2, "results body is a two-column grid")
	if _pending_rebirth != null:
		var again := _pending_rebirth.find_child("DoRebirth", true, false) as Button
		var later := _pending_rebirth.find_child("RebirthClose", true, false) as Button
		if again != null and later != null and again.get_parent() is Container:
			(again.get_parent() as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
		expect(again != null and again.text == "Rebirth now" and again.custom_minimum_size.y <= 48.5, "rebirth now is the compact primary")
		expect(later != null and later.text == "Not yet" and later.custom_minimum_size.y <= 48.5, "not yet is the compact secondary")
		if again != null and later != null:
			expect(again.get_global_rect().position.x > later.get_global_rect().position.x, "rebirth sits to the right of not yet")
		var spend := _pending_rebirth.find_child("RebirthBuy_old_soil", true, false) as Button
		expect(spend != null and spend.text == "Spend 1 eye", "rebirth spend says 1 eye")
		expect(spend != null and spend.custom_minimum_size.y <= 36.5, "rebirth spend is the small tier")
		expect(spend != null and spend.size_flags_horizontal != Control.SIZE_EXPAND_FILL, "rebirth spend is not full width")
		var fade := _pending_rebirth.find_child("RebirthFade", true, false) as Control
		expect(fade != null and fade.mouse_filter == Control.MOUSE_FILTER_IGNORE, "rebirth list fades instead of hard clipping")
		expect(fade != null and fade.size.y >= 63.5, "rebirth fade is 64px")
		var pocket := _pending_rebirth.find_child("RebirthBuy_pocket_eyes", true, false) as Button
		var scroll := _pending_rebirth.find_child("RebirthScroll", true, false) as Control
		expect(pocket != null and scroll != null, "pocket eyes row is in the rebirth list")
		if pocket != null and scroll != null:
			var row := pocket.get_global_rect()
			var view := scroll.get_global_rect()
			expect(row.position.y >= view.position.y - 0.5 and row.end.y <= view.end.y + 0.5, "pocket eyes is fully inside the list, not hard-clipped")


func _assert_plot_bar() -> void:
	if _pending_plot == null:
		return
	var tile := _pending_plot.get_node("SoilPatch") as Control
	var track := _pending_plot.get_node("GrowthTrack") as Control
	var tile_rect := tile.get_global_rect()
	var track_rect := track.get_global_rect()
	expect(absf(track_rect.size.x - 96.0) <= 1.0, "laid out growth track is 96px")
	expect(absf(track_rect.get_center().x - tile_rect.get_center().x) <= 1.0, "laid out growth track is centered")
	expect(absf(track_rect.position.y - tile_rect.end.y - 8.0) <= 1.0, "laid out growth track is 8px under the tile")


func _contrast(a: Color, b: Color) -> float:
	var hi := maxf(_luma(a), _luma(b))
	var lo := minf(_luma(a), _luma(b))
	return (hi + 0.05) / (lo + 0.05)


func _luma(color: Color) -> float:
	return 0.2126 * _linear(color.r) + 0.7152 * _linear(color.g) + 0.0722 * _linear(color.b)


func _linear(channel: float) -> float:
	if channel <= 0.04045:
		return channel / 12.92
	return pow((channel + 0.055) / 1.055, 2.4)


func _assert_lab_fade(main: Node) -> void:
	var host := main.find_child("LabList", true, false) as Control
	var fade := main.find_child("LabFade", true, false) as Control
	var scroll := main.find_child("LabScroll", true, false) as Control
	expect(host != null and fade != null and scroll != null and host.size.y > 24.0, "lab list has a scroll host")
	if host == null or fade == null or scroll == null:
		return
	expect(is_equal_approx(fade.size.y, 24.0), "lab list fades across the bottom 24px")
	expect(is_equal_approx(fade.position.y, host.size.y - 24.0), "lab fade sits on the bottom of the list")
	expect(is_equal_approx(fade.size.x, host.size.x), "lab fade spans the list width")
	expect(is_equal_approx(scroll.size.x, host.size.x) and is_equal_approx(scroll.size.y, host.size.y), "lab scroll fills the list")


func _assert_iso_hits() -> void:
	var shipped := Catalog.load_dir("res://data")
	expect(shipped.error == "", "iso catalog loads")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	var view := FarmView.new()
	root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(shipped, farm, GameSettings.defaults())
	var field := view.find_child("IsoField", true, false) as Control
	if field != null:
		field.size = Vector2(1200, 800)
	view.refresh()
	expect(view.plot_nodes.size() >= 4, "iso field has the starting four plots")
	for index in view.plot_nodes.size():
		var plot_node := view.plot_nodes[index] as Control
		var potato := plot_node.get_node("PotatoSprite") as Node2D
		var point := potato.global_position
		var local: Vector2 = plot_node.get_global_transform().affine_inverse() * point
		expect(bool(plot_node.call("_has_point", local)), "plot %d potato center hits its own tile" % index)
		for other_index in view.plot_nodes.size():
			if other_index == index:
				continue
			var other := view.plot_nodes[other_index] as Control
			var other_local: Vector2 = other.get_global_transform().affine_inverse() * point
			expect(not bool(other.call("_has_point", other_local)), "plot %d potato center is not on plot %d" % [index, other_index])
	view.queue_free()


func _assert_harvest_popup() -> void:
	var cat := fixture()
	var state := Farm.new_game(cat)
	state.coins = 1000.0
	var settings := GameSettings.defaults()
	settings.reduced_flashing = true
	var view := FarmView.new()
	root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(cat, state, settings)
	var field := view.find_child("IsoField", true, false) as Control
	if field != null:
		field.size = Vector2(1200, 800)
	view.refresh()
	var first_name := (view.plot_nodes[0] as Control).get_node("CropName") as Control
	var later_name := (view.plot_nodes[1] as Control).get_node("CropName") as Control
	expect(later_name.get_global_rect().position.y > first_name.get_global_rect().position.y + 8.0, "later plots sit below the first crop name")
	for plot_index in view.plot_nodes.size():
		var previous := view.find_child("HarvestPopup", true, false)
		if previous != null:
			previous.free()
		view.show_scoop([{"index": plot_index, "brains": 4.0, "coins": 2.0}], settings)
		var popup := view.find_child("HarvestPopup", true, false) as Control
		var plot := view.plot_nodes[plot_index] as Control
		expect(popup != null and plot != null, "harvest popup spawns on the clicked plot")
		if popup == null or plot == null:
			continue
		var soil := plot.get_node("SoilPatch") as Control
		var popup_rect := popup.get_global_rect()
		expect(is_equal_approx(popup_rect.get_center().x, soil.get_global_rect().get_center().x), "harvest popup is centered on the tile")
		expect(popup.z_index > plot.z_index, "harvest popup draws above the plot")
		expect(popup_rect.size.y > 1.0, "harvest popup has height at spawn")
		var covered := ""
		for node in view.find_children("CropName", "Label", true, false):
			var label := node as Label
			if label == null or not label.is_visible_in_tree():
				continue
			if popup_rect.intersects(label.get_global_rect()):
				covered = label.text
				break
		expect(covered == "", "harvest popup does not cover a crop name on plot %d %s" % [plot_index, covered])
		var crop := plot.get_node_or_null("CropName") as Control
		if crop != null:
			var gap := crop.get_global_rect().position.y - popup_rect.end.y
			expect(gap >= 4.0, "harvest popup sits at least 4px above the crop name got " + str(gap))
		if plot_index != 0:
			continue
		var lines := popup.get_children()
		expect(lines.size() == 2, "harvest popup splits brains and coins")
		if lines.size() == 2:
			var brains := lines[0] as Label
			var coins := lines[1] as Label
			expect(brains.get_theme_color("font_color").is_equal_approx(Color("e17d86")), "brains popup is pink")
			expect(coins.get_theme_color("font_color").is_equal_approx(Color("ffe14d")), "coins popup is gold")
			expect(brains.get_theme_constant("outline_size") == 4, "harvest popup outline is 4px")
	view.queue_free()
	var shipped := Catalog.load_dir("res://data")
	expect(shipped.error == "", "shop proof catalog loads")
	var shop_state := Farm.new_game(shipped)
	shop_state.coins = 8.0
	var shop_view := FarmView.new()
	root.add_child(shop_view)
	shop_view.theme = ShellTheme.build(28)
	shop_view.size = Vector2(1920, 1080)
	shop_view.setup(shipped, shop_state, settings)
	shop_view.refresh()
	var pricey := shop_view.find_child("Buy_extra_gray_matter", true, false) as Button
	expect(pricey != null and pricey.disabled, "an unaffordable upgrade is disabled")
	if pricey != null:
		var pricey_box := pricey.get_theme_stylebox("disabled")
		expect(pricey_box != null, "disabled shop price has a style")
		expect(pricey.get_theme_color("font_disabled_color").is_equal_approx(Color("150801")), "disabled shop price label is ink")
		expect(is_equal_approx(pricey.get_theme_color("icon_disabled_color").a, 0.6), "disabled shop coin is 60 percent")
		expect(pricey.get_theme_constant("icon_max_width") == 20, "disabled shop coin is 20px")
		_expect_icon_untinted(pricey, 0.6)
	shop_state.coins = 200.0
	shop_state.brains = 0.0
	expect(Farm.can_buy(shipped, shop_state, "extra_plot"), "200 coins can buy extra plot")
	shop_view.refresh()
	var buy := shop_view.find_child("Buy_extra_plot", true, false) as Button
	expect(buy != null, "extra plot buy exists")
	if buy != null and Farm.can_buy(shipped, shop_state, "extra_plot"):
		expect(str(buy.theme_type_variation) == "ShopPriceButton", "shop price uses ShopPriceButton got " + str(buy.theme_type_variation))
		expect(buy.text.find("Buy") < 0, "shop price button does not say Buy")
		expect(buy.custom_minimum_size.y <= 40.5 and buy.custom_minimum_size.x >= 104.0, "shop price button is the price tier")
		var face := buy.get_theme_stylebox("normal") as StyleBoxFlat
		expect(face != null and face.bg_color.is_equal_approx(Color("8a7f6c")), "shop price face is one #8a7f6c fill")
		expect(buy.get_theme_constant("icon_max_width") == 20, "shop coin is 20px")
		expect(buy.get_theme_constant("h_separation") == 6, "shop coin has a 6px gap")
		expect(buy.expand_icon, "shop coin expands to the icon slot")
		expect(buy.get_theme_color("icon_normal_color").a == 1.0, "shop coin is full opacity")
		_expect_icon_untinted(buy, 0.6)
		expect(buy.icon != null and buy.icon.get_width() < 100 and buy.icon.get_width() > 40, "shop coin texture is trimmed to the glyph got %s" % str(buy.icon.get_width() if buy.icon != null else 0))
	var shop_panel := shop_view.find_child("ShopPanel", true, false) as Control
	expect(shop_panel != null and is_equal_approx(shop_panel.custom_minimum_size.x, 480.0), "shop panel is 480px wide")
	var shop_list := shop_view.find_child("ShopList", true, false) as VBoxContainer
	expect(shop_list != null, "shop list exists")
	if shop_list != null:
		expect(shop_list.custom_minimum_size.x <= FarmView.shop_inner_width() + 0.5, "shop list width fits panel")
		expect(shop_list.custom_minimum_size.x >= FarmView.shop_inner_width() - 32.0, "shop list width uses scroll viewport")
	expect(int(shop_list.get_theme_constant("separation")) == int(FarmView.SHOP_ROW_GAP), "shop rows use 8px gap")
	for id in shipped.upgrade_order:
		var row := shop_view.find_child("Upgrade_%s" % id, true, false) as Control
		expect(row != null, "shop row exists for " + id)
		if row == null:
			continue
		var row_buy := shop_view.find_child("Buy_%s" % id, true, false) as Button
		expect(row_buy != null, "shop price button exists for " + id)
		expect(is_equal_approx(row.custom_minimum_size.y, FarmView.SHOP_ROW), "shop row height is 88px for " + id)
		var name_label := row.find_child("ShopTitleLine", true, false)
		if name_label == null:
			for child in row.get_children():
				if child is Label and str((child as Label).theme_type_variation) == "ShopTitleLine":
					name_label = child
					break
		if name_label is Label:
			expect(not (name_label as Label).text.contains("…"), "shop name is not ellipsized for " + id)
	_pending_shop = shop_view


func _test_balance_pacing() -> void:
	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "balance pacing catalog loads " + cat.error)
	if cat.error != "":
		return
	var result := BalancePacing.check_all(cat)
	print("balance_pacing\n", result.report)
	expect(bool(result.ok), "balance pacing targets met\n" + str(result.report))


func _test_save_fixture() -> void:
	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "save fixture catalog loads")
	if cat.error != "":
		return
	var path := "res://data/fixtures/save_v2_snapshot.json"
	expect(FileAccess.file_exists(path), "save fixture file exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	expect(typeof(parsed) == TYPE_DICTIONARY, "save fixture parses")
	var loaded := Farm.from_dict(cat, parsed)
	expect(loaded != null, "save fixture loads in m7")
	if loaded == null:
		return
	expect(Farm.level(loaded, "extra_plot") == 1, "fixture keeps extra_plot level")
	expect(int(loaded.army.get("shambler_russet", 0)) == 3, "fixture keeps the pile")


func _assert_shop_layout_viewport(view: FarmView) -> void:
	var list_w := 0.0
	var shop_list := view.find_child("ShopList", true, false) as Control
	if shop_list != null:
		list_w = shop_list.custom_minimum_size.x
	if list_w < 1.0:
		list_w = FarmView.shop_inner_width()
	var scroll := view.find_child("ShopScroll", true, false) as Control
	var safe_right := INF
	if scroll != null:
		safe_right = scroll.get_global_rect().end.x - FarmView.SHOP_PAD - FarmView.SHOP_SCROLLBAR
	var aligned_x := -1.0
	for id in view.catalog.upgrade_order:
		var row := view.find_child("Upgrade_%s" % id, true, false) as Control
		var button := view.find_child("Buy_%s" % id, true, false) as Button
		expect(row != null and button != null, "layout row and price for " + id)
		if row == null or button == null:
			continue
		if row is Container:
			(row as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
		var row_w := row.size.x
		expect(row_w >= list_w - 1.0, "shop row spans list width for " + id)
		expect(button.custom_minimum_size.y <= FarmView.SHOP_PRICE_H + 1.0, "price button height for " + id)
		expect(button.position.x + button.size.x <= row_w + 1.0, "price inside row for " + id)
		expect(button.position.x + button.size.x <= row_w - FarmView.SHOP_PAD + 1.0, "price has row right margin for " + id)
		var rect := button.get_global_rect()
		if scroll != null:
			expect(rect.end.x <= safe_right + 1.5, "price button clears scroll right edge for " + id)
		if aligned_x < 0.0:
			aligned_x = rect.end.x
		else:
			expect(absf(rect.end.x - aligned_x) <= 1.5, "price buttons share a right edge for " + id)
		var icon := row.find_child("ShopIcon", true, false) as Control
		var text_col := row.find_child("ShopTextColumn", true, false) as Control
		expect(icon != null and text_col != null, "shop icon and text column for " + id)
		if icon != null and text_col != null:
			var icon_rect := icon.get_global_rect()
			var text_rect := text_col.get_global_rect()
			expect(icon_rect.size.x >= 47.5 and icon_rect.size.y >= 47.5, "shop icon is 48px for %s got %s" % [id, str(icon_rect.size)])
			expect(not icon_rect.intersects(text_rect), "shop icon does not cover the text for %s" % id)
			expect(absf(icon_rect.get_center().y - rect.get_center().y) <= 2.0, "shop icon is centered on the price button for " + id)
		var title_line := row.find_child("ShopTitleLine", true, false) as Label
		if title_line != null:
			expect(title_line.get_theme_font_size("font_size") == 22, "shop name is Lilita 22 for " + id)
			expect(not title_line.text.contains("…"), "layout shop name not ellipsized for " + id)
			var title_font := title_line.get_theme_font("font")
			var title_px := title_line.get_theme_font_size("font_size")
			var title_need := title_font.get_string_size(title_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_px).x
			expect(title_need <= FarmView.shop_text_width() + 1.0, "layout shop name fits for " + id)
		for child in row.get_children():
			if child is VBoxContainer:
				for sub in (child as VBoxContainer).get_children():
					if sub is Label and str((sub as Label).theme_type_variation) == "ShopTitleLine":
						var name := sub as Label
						expect(name.get_theme_font_size("font_size") == 22, "shop name is Lilita 22 for " + id)
						expect(not name.text.contains("…"), "layout shop name not ellipsized for " + id)
						var font := name.get_theme_font("font")
						var px := name.get_theme_font_size("font_size")
						var need := font.get_string_size(name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
						expect(need <= FarmView.shop_text_width() + 1.0, "layout shop name fits for " + id)
					if sub is Label and str((sub as Label).theme_type_variation) == "ShopEffect":
						var effect := sub as Label
						expect(effect.get_theme_font_size("font_size") == 18, "shop effect is 18px for " + id)
						expect(effect.text == UpgradeCopy.line(view.catalog.upgrades[id]), "shop effect comes from the upgrade numbers for " + id)
						var effect_font := effect.get_theme_font("font")
						var effect_need := effect_font.get_string_size(effect.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
						expect(effect_need <= text_col.size.x + 1.0, "shop effect fits one line for " + id)


func _test_playtest() -> void:
	var frames := PlotSheets.build()
	for state_name in PlotSheets.SHEETS.keys():
		expect(frames.has_animation(state_name), "plot sheets include " + str(state_name))
		var spec: Dictionary = PlotSheets.SHEETS[state_name]
		expect(frames.get_frame_count(str(state_name)) == int(spec.frames), "plot %s frame count" % str(state_name))
	for path in DirAccess.get_files_at("res://assets/ui/buttons"):
		if not path.ends_with(".png.import"):
			continue
		var text := FileAccess.get_file_as_string("res://assets/ui/buttons/" + path)
		expect(text.contains("mipmaps/generate=false"), path + " has mipmaps off")
	var battle_image := Image.load_from_file(ProjectSettings.globalize_path("res://assets/ui/buttons/btn_battle_normal.png"))
	expect(battle_image != null, "battle button image loads")
	if battle_image != null:
		var red := false
		for y in range(100, mini(112, battle_image.get_height())):
			for x in range(battle_image.get_width()):
				var pixel := battle_image.get_pixel(x, y)
				if pixel.r > 0.6 and pixel.g < 0.35 and pixel.b < 0.4 and pixel.a > 0.5:
					red = true
		expect(not red, "battle button has no red stripe")
	var fresh := FarmState.new()
	Tutorial.prepare_new(fresh)
	expect(Tutorial.active(fresh), "a new game starts the guided tutorial")
	expect(str(Tutorial.current(fresh).get("id", "")) == "welcome", "the first step is the farm")
	expect(not Tutorial.on_event(fresh, "plot_ripe"), "the welcome step ignores a ripe plot")
	expect(Tutorial.on_event(fresh, "acknowledge"), "the welcome step advances on its event")
	expect(fresh.tutorial_step == 1, "acknowledge moves to the grow step")
	Tutorial.back(fresh)
	expect(fresh.tutorial_step == 0, "back returns to the previous step")
	expect(not Tutorial.skip(fresh), "the first run has no skip")
	Tutorial.replay(fresh)
	expect(fresh.tutorial_replay and Tutorial.skip(fresh) and fresh.tutorial_done, "replay can skip")
	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "playtest catalog loads")
	if cat.error != "":
		return
	for id in cat.upgrade_order:
		var upgrade: Dictionary = cat.upgrades[id]
		var sentence := UpgradeCopy.line(upgrade)
		expect(sentence.length() <= 28, "upgrade line stays short for " + id)
		var per := float(upgrade.per_level)
		if str(upgrade.effect) == "grow_speed":
			expect(sentence.contains(str(int(round(per * 100.0)))), "grow line uses per_level")
		elif str(upgrade.effect) == "plot_slots":
			expect(sentence == "One more plot.", "extra plot line")
		elif str(upgrade.effect) == "brain_flat":
			expect(sentence.contains("0.5"), "brain line uses per_level")
	var round_state := Farm.new_game(cat)
	round_state.tutorial_done = false
	round_state.tutorial_step = 3
	var again := Farm.from_dict(cat, Farm.to_dict(round_state))
	expect(again != null and not again.tutorial_done and again.tutorial_step == 3, "a current save keeps the tutorial step")
	expect(again.tutorial_version == Tutorial.VERSION, "a current save keeps the tutorial version")
	var old := Farm.from_dict(cat, {"version": 4, "brains": 1, "coins": 1, "plots": []})
	expect(old != null and not old.tutorial_done and old.tutorial_step == 0, "a version 4 save restarts the guided tutorial")


func _test_tutorial() -> void:
	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "tutorial catalog loads")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	expect(not Tutorial.system_visible(state, "raid"), "raid stays hidden until its step")
	expect(not Tutorial.system_visible(state, "crew"), "crew stays hidden until its step")
	expect(not Tutorial.system_visible(state, "lab"), "lab stays hidden until its step")
	expect(not Tutorial.system_visible(state, "rebirth"), "rebirth stays hidden until its step")
	for step in Tutorial.STEPS:
		expect(str(Tutorial.current(state).get("id", "")) == str(step.get("id", "")), "tutorial is on " + str(step.get("id", "")))
		var body := str(step.get("body", ""))
		var lines := body.split("\n", false)
		expect(str(step.get("title", "")) != "" and lines.size() >= 1 and lines.size() <= 2, "step copy is one or two lines for " + str(step.get("id", "")))
		expect(str(step.get("target", "")) != "" and str(step.get("event", "")) != "", "step has a target and an event for " + str(step.get("id", "")))
		expect(not Tutorial.on_event(state, "not-this-step"), "a different event does not advance " + str(step.get("id", "")))
		expect(Tutorial.on_event(state, str(step.get("event", ""))), "the step event advances " + str(step.get("id", "")))
	expect(state.tutorial_done, "the last step finishes the tutorial")
	expect(Tutorial.system_visible(state, "raid") and Tutorial.system_visible(state, "lab"), "finished tutorial shows the systems")
	var raid_state := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "raid_open":
			raid_state.tutorial_step = i
	expect(Tutorial.badge_due(raid_state, "raid"), "raid shows a new badge when it appears")
	expect(Tutorial.fresh_tip(raid_state) != "", "a new system has a one-line tip")
	Tutorial.ack_badge(raid_state, "raid")
	expect(not Tutorial.badge_due(raid_state, "raid"), "the new badge is one time")
	var offline := Farm.new_game(cat)
	var before_brains := offline.brains
	var report := Farm.apply_offline(cat, offline, 200.0)
	expect(int(report.cycles) > 0, "offline time completes a cycle")
	expect(Raid.army_total(offline) > 0, "offline harvest adds spuds to the pile")
	expect(Raid.army_total(offline) <= Workers.stock_cap(cat, offline), "offline harvest respects the pile cap")
	expect(offline.brains > before_brains, "offline harvest still pays brains")
	var full := Farm.new_game(cat)
	full.army["shambler_russet"] = Workers.stock_cap(cat, full)
	var piled := Raid.army_total(full)
	var paid := full.brains
	Farm.apply_offline(cat, full, 400.0)
	expect(Raid.army_total(full) == piled, "a full pile does not grow while away")
	expect(full.brains > paid, "a full pile still pays brains and coins")
	for id in cat.upgrade_order:
		var upgrade: Dictionary = cat.upgrades[id]
		var text := UpgradeInfo.shop(cat, state, upgrade)
		expect(text.contains("Lost on rebirth."), id + " says the upgrade is lost on rebirth")
		expect(text.contains("Level"), id + " info names the level")
		var effect := str(upgrade.get("effect", ""))
		var marker := ""
		match effect:
			"plot_slots":
				marker = "One more plot"
			"grow_speed":
				marker = "15%"
			"yield_mult":
				marker = "20%"
			"offline_seconds":
				marker = "1 hour"
			"brain_flat", "coin_flat":
				marker = "0.5"
		expect(marker != "" and text.contains(marker), id + " info uses its effect numbers")
	for id in cat.rebirth_order:
		var row: Dictionary = cat.rebirth[id]
		var text := UpgradeInfo.rebirth(cat, state, row)
		expect(text.contains("Stays after a rebirth."), id + " stays after a rebirth")
		expect(text.contains("Level"), id + " info names the level")
		var marker := ""
		match str(row.get("effect", "")):
			"grow_speed":
				marker = "50%"
			"yield_mult":
				marker = "20%"
			"start_brains":
				marker = "25"
		expect(marker != "" and text.contains(marker), id + " info uses its effect numbers")
	var lab_text := UpgradeInfo.lab(cat, "sleepy_russet")
	expect(lab_text.contains("Sleepy Russet") and lab_text.contains("Lost on rebirth."), "lab info names the crop and the rebirth rule")
	var mini := Farm.new_game(cat)
	mini.tutorial_done = true
	mini.brains = 500.0
	mini.coins = 500.0
	Tutorial.consider_mini(cat, mini)
	expect(mini.tutorial_mini == "lab", "the lab mini starts when a recipe is affordable")
	expect(Tutorial.on_event(mini, "lab_opened"), "opening the lab advances the mini")
	expect(Tutorial.on_event(mini, "researched"), "research finishes the lab mini")
	expect(mini.lab_tutorial_done and mini.tutorial_mini == "", "the lab mini does not repeat")
	mini.run_brains = 20000.0
	Tutorial.consider_mini(cat, mini)
	expect(mini.tutorial_mini == "rebirth", "the rebirth mini starts when an eye is ready")
	expect(not Tutorial.skip(mini), "a first-run mini cannot be skipped")
	var broke := Farm.new_game(cat)
	broke.tutorial_done = true
	broke.brains = 0.0
	broke.coins = 0.0
	Tutorial.consider_mini(cat, broke)
	expect(broke.tutorial_mini == "lab", "the lab lesson starts once a parent is unlocked")
	var held := Farm.new_game(cat)
	held.army["shambler_russet"] = 1
	expect(bool(Workers.assign(cat, held, "harvest", "shambler_russet", 1).ok), "the lesson hires a scooper")
	var grow := Farm.grow_duration(cat, held, str(held.plots[0].crop_id))
	Farm.advance(cat, held, grow)
	expect(Farm.is_ready(cat, held, 0), "crew does not scoop before the scoop lesson")
	expect(held.ripened_plots.has(0), "a ripe plot is an event from the farm")
	expect_near(held.brains, 0.0, "the ripe event does not pay the crew early")
	held.tutorial_step = Tutorial.STEPS.size()
	held.tutorial_done = true
	Farm.advance(cat, held, 0.2)
	expect(not Farm.is_ready(cat, held, 0), "crew scoops again after the scoop lesson")
	var veteran := {
		"version": 4,
		"brains": 12,
		"coins": 4,
		"grown": 6,
		"army": {"shambler_russet": 2},
		"crew": {"harvest": {"shambler_russet": 1}},
		"plots": [{"crop_id": "shambler_russet", "elapsed": 0}],
	}
	var kept := Farm.from_dict(cat, veteran)
	expect(kept != null and kept.tutorial_done and kept.tutorial_offer, "a progressed save is not forced through the tutorial")
	expect(kept.grown == 6 and Workers.count(kept, "harvest") == 1, "a progressed save keeps the crew and the harvests")
	Tutorial.decline_offer(kept)
	expect(not kept.tutorial_offer and kept.lab_tutorial_done, "Not now dismisses the offer")
	var taking := Farm.from_dict(cat, veteran)
	Tutorial.accept_offer(taking)
	expect(not taking.tutorial_offer and taking.tutorial_replay and not taking.tutorial_done, "Take tutorial replays and allows skip")
	expect(Tutorial.skip_allowed(taking), "the replay can be skipped")


func _test_tutorial_catch_up() -> void:
	var cat := Catalog.load_dir("res://data")
	expect(cat.error == "", "catch-up catalog loads")
	if cat.error != "":
		return
	var grow_state := Farm.new_game(cat)
	grow_state.tutorial_step = 1
	var grow_time := Farm.grow_duration(cat, grow_state, str(grow_state.plots[0].crop_id))
	Farm.advance(cat, grow_state, grow_time)
	grow_state.ripened_plots.clear()
	expect(Tutorial.catch_up(cat, grow_state, {}, {}), "a ready plot catch-up finishes grow")
	expect(str(Tutorial.current(grow_state).get("id", "")) == "scoop_one", "grow catch-up lands on scoop one")
	var scoop := Farm.new_game(cat)
	scoop.tutorial_step = 2
	scoop.army["shambler_russet"] = 2
	var marks := {"army": 0}
	expect(Tutorial.catch_up(cat, scoop, {}, marks), "a bigger pile catch-up finishes scoop one")
	expect(str(Tutorial.current(scoop).get("id", "")) == "pile", "scoop one catch-up lands on pile")
	var upgrade := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "buy_upgrade":
			upgrade.tutorial_step = i
			break
	upgrade.brains = 100.0
	Farm.buy(cat, upgrade, "extra_gray_matter")
	expect(Tutorial.catch_up(cat, upgrade, {}, {"gray_level": 0}), "an bought upgrade catch-up advances the step")
	expect(str(Tutorial.current(upgrade).get("id", "")) == "buy_plot", "upgrade catch-up lands on buy plot")
	var huddle := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "huddle":
			huddle.tutorial_step = i
			break
	expect(Tutorial.catch_up(cat, huddle, {"results_open": true}, {}), "results showing catch-up skips huddle")
	expect(str(Tutorial.current(huddle).get("id", "")) == "results", "huddle catch-up lands on results")
	var results := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "results":
			results.tutorial_step = i
			break
	expect(Tutorial.catch_up(cat, results, {"results_open": false}, {"saw_results": true}), "a dismissed receipt catch-up advances results")
	expect(str(Tutorial.current(results).get("id", "")) == "away", "results catch-up lands on away")
	var lab := Farm.new_game(cat)
	lab.tutorial_done = true
	lab.tutorial_mini = "lab"
	lab.tutorial_mini_step = 1
	lab.tutorial_focus = "sleepy_russet"
	lab.unlocked["sleepy_russet"] = true
	expect(Tutorial.catch_up(cat, lab, {}, {}), "an unlocked recipe catch-up finishes the lab mini")
	expect(lab.lab_tutorial_done and lab.tutorial_mini == "", "lab catch-up clears the mini")
	var raid_open := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "raid_open":
			raid_open.tutorial_step = i
			break
	expect(Tutorial.catch_up(cat, raid_open, {"raid_open": true}, {}), "an open raid picker catch-up finishes raid open")
	expect(str(Tutorial.current(raid_open).get("id", "")) == "raid_town", "raid open catch-up lands on raid town")
	var raid_town := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "raid_town":
			raid_town.tutorial_step = i
			break
	expect(Tutorial.catch_up(cat, raid_town, {"battle_resolved": true}, {}), "a finished fight catch-up skips raid town")
	expect(str(Tutorial.current(raid_town).get("id", "")) == "raid_fighter", "raid town catch-up lands on raid fighter")
	var raid_march := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "raid_march":
			raid_march.tutorial_step = i
			break
	expect(Tutorial.catch_up(cat, raid_march, {"battle_active": true}, {}), "an active battle catch-up finishes march")
	expect(str(Tutorial.current(raid_march).get("id", "")) == "huddle", "raid march catch-up lands on huddle")
	var huddle_resolved := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "huddle":
			huddle_resolved.tutorial_step = i
			break
	expect(Tutorial.catch_up(cat, huddle_resolved, {"battle_resolved": true}, {}), "a resolved battle catch-up skips huddle")
	expect(str(Tutorial.current(huddle_resolved).get("id", "")) == "results", "battle resolved catch-up lands on results")


func _assert_tutorial_next() -> void:
	var overlay := TutorialOverlay.new()
	root.add_child(overlay)
	overlay.size = Vector2(1280, 720)
	var spot := Control.new()
	root.add_child(spot)
	spot.custom_minimum_size = Vector2(80, 48)
	spot.size = Vector2(80, 48)
	spot.position = Vector2(400, 360)
	var hits := [0]
	var fallbacks := [0]
	overlay.acknowledged.connect(func() -> void: hits[0] += 1)
	overlay.fallback_next.connect(func() -> void: fallbacks[0] += 1)
	var tables: Array = [Tutorial.STEPS, Tutorial.LAB_STEPS, Tutorial.REBIRTH_STEPS]
	for table in tables:
		for step in table:
			overlay.follow(step, 1, 8, false, spot)
			var next := overlay.find_child("TutorialNext", true, false) as Button
			var card := overlay.find_child("TutorialCard", true, false) as Control
			var step_id := str(step.get("id", ""))
			var ack := str(step.get("event", "")) == "acknowledge"
			expect(next != null and card != null, step_id + " has a Next button on the card")
			if next == null or card == null:
				continue
			expect(next.text == "Next", step_id + " labels the button Next")
			expect(next.visible == ack, step_id + " shows Next only on an acknowledge step")
			expect(card.z_index > 0, step_id + " keeps the card above the dim")
			if not ack:
				continue
			expect(next.is_visible_in_tree(), step_id + " renders a visible Next button")
			var before := int(hits[0])
			for keycode in [KEY_SPACE, KEY_ENTER]:
				var key := InputEventKey.new()
				key.pressed = true
				key.echo = false
				key.keycode = keycode
				overlay._unhandled_input(key)
			expect(hits[0] == before + 2, step_id + " advances on Space and Enter")
	overlay.follow(Tutorial.STEPS[1], 2, 8, false, null)
	var missing_next := overlay.find_child("TutorialNext", true, false) as Button
	expect(missing_next != null and missing_next.visible, "a missing target shows Next")
	var before_fallback := int(fallbacks[0])
	missing_next.pressed.emit()
	expect(fallbacks[0] == before_fallback + 1, "Next moves a step with no target")
	overlay.queue_free()
	spot.queue_free()


func _assert_round5(host: Node) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "" or host == null:
		return
	var scoop := host.find_child("ScoopButton", true, false) as Button
	var raid := host.find_child("RaidButton", true, false) as Button
	var crew := host.find_child("CrewButton", true, false) as Button
	var rebirth := host.find_child("RebirthButton", true, false) as Button
	expect(scoop != null and raid != null and crew != null and rebirth != null, "bottom nav buttons exist")
	if scoop == null:
		return
	var scoop_box := scoop.get_theme_stylebox("normal")
	expect(scoop_box.content_margin_left >= 24.0 and scoop_box.content_margin_right >= 24.0, "scoop side padding is at least 24px")
	expect(scoop.custom_minimum_size.y <= 48.5 and scoop.custom_minimum_size.x >= 128.0, "scoop is the compact primary")
	expect(scoop.get_theme_font_size("font_size") == 22, "scoop label is Lilita 22")
	var scoop_font := scoop.get_theme_font("font")
	var scoop_text := scoop_font.get_string_size(scoop.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 22).x
	expect(scoop.custom_minimum_size.x + 0.5 >= scoop_text + scoop_box.content_margin_left + scoop_box.content_margin_right, "scoop label fits the button")
	var scoop_fill := (scoop.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
	expect(scoop_fill.is_equal_approx(Color("426e20")), "scoop fill stays #426e20")
	for tab in [raid, crew, rebirth]:
		expect(tab.custom_minimum_size.y <= 40.5 and tab.custom_minimum_size.x >= 96.0, tab.name + " is the nav tier")
		expect(tab.get_theme_font_size("font_size") == 18, tab.name + " label is 18px")
		var tab_box: StyleBox = tab.get_theme_stylebox("normal")
		expect(tab_box.content_margin_left >= 16.0 and tab_box.content_margin_right >= 16.0, tab.name + " side padding is the nav pad")
	expect(raid.icon != null, "raid tab shows the fist")
	expect(raid.get_theme_constant("icon_max_width") == 20, "raid fist is 20px")
	_expect_icon_untinted(raid, 1.0)
	var view := host.find_child("FarmView", true, false) as FarmView
	var nav_fill := Color("6b4424")
	for tab in [raid, crew]:
		var fill := (tab.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
		expect(fill.is_equal_approx(nav_fill), tab.name + " uses the enabled nav fill")
	if view != null:
		view.set_nav_selected("crew")
		var selected := (crew.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
		expect(selected.is_equal_approx(nav_fill), "a selected nav button keeps the enabled fill")
		expect(crew.get_theme_color("font_color").is_equal_approx(Color("f8efda")), "enabled nav label is bone")
		view.set_nav_selected("")
	expect(rebirth.disabled, "rebirth is muted until this life can bank an eye")
	var muted := rebirth.get_theme_stylebox("disabled") as StyleBoxFlat
	expect(muted != null and muted.bg_color.is_equal_approx(Color("3a2a1c")), "muted nav fill is the dark brown")
	expect(not muted.bg_color.is_equal_approx(nav_fill), "muted nav is quieter than the enabled fill")
	expect(rebirth.tooltip_text.contains("brains"), "the muted rebirth tooltip is the lock reason")
	var picker := RaidPicker.new()
	root.add_child(picker)
	picker.theme = ShellTheme.build(28)
	picker.size = Vector2(1920, 1080)
	var raid_state := Farm.new_game(cat)
	raid_state.grown = 99
	raid_state.army["shambler_russet"] = 4
	picker.open(cat, raid_state, GameSettings.defaults())
	var march := picker.find_child("MarchButton", true, false) as Button
	var stay := picker.find_child("RaidClose", true, false) as Button
	var card := picker.find_child("RaidCard", true, false) as Control
	expect(card != null and march != null and stay != null, "raid card has march and stay home")
	if march != null and stay != null:
		var march_rect := march.get_global_rect()
		var stay_rect := stay.get_global_rect()
		expect(march_rect.end.x <= 1528.5 and march_rect.end.y <= 908.5, "march stays inside the raid card got " + str(march_rect))
		expect(stay_rect.end.x <= 1528.5 and stay_rect.end.y <= 908.5, "stay home stays inside the raid card got " + str(stay_rect))
		expect(march.custom_minimum_size.y <= 48.5 and stay.custom_minimum_size.y <= 48.5, "raid footer buttons are compact")
		expect(stay.text == "Stay home", "stay home label stays")
		expect(march.disabled, "an empty squad cannot march")
	var hint := picker.find_child("SquadHint", true, false) as Label
	expect(hint != null and hint.visible and hint.text == "Add a crew member to march.", "empty squad hint is shown")
	var grub := picker.find_child("Town_grubhollow", true, false) as Button
	expect(grub != null and not grub.disabled, "grubhollow is a selectable town")
	var locked := picker.find_child("Town_kiln_row", true, false) as Button
	var lock_line := picker.find_child("Lock_kiln_row", true, false) as Label
	expect(locked != null and locked.disabled, "a locked town is not a yellow pill")
	if locked != null:
		var locked_box := locked.get_theme_stylebox("disabled") as StyleBoxFlat
		expect(locked_box != null and not locked_box.bg_color.is_equal_approx(Color("ffe14d")), "locked town fill is not yellow")
	expect(lock_line != null and lock_line.get_theme_color("font_color").is_equal_approx(Color("b3a18c")), "lock line is soil not gold")
	expect(grub.custom_minimum_size.y <= 44.5, "town rows are 44px")
	var stepper := picker.find_child("SquadPlus_shambler_russet", true, false) as Button
	expect(stepper != null and stepper.custom_minimum_size.y <= 36.5, "raid steppers are 36px")
	_assert_flat_buttons(picker)
	_assert_labels_fit(picker)
	for window in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		picker.size = window
		picker.notification(Control.NOTIFICATION_RESIZED)
		var modal := picker.find_child("RaidCard", true, false) as Control
		expect(modal != null and modal.get_global_rect().end.x <= picker.get_global_rect().end.x + 1.0 and modal.get_global_rect().end.y <= picker.get_global_rect().end.y + 1.0, "raid card stays inside %s" % str(window))
		if modal == null:
			continue
		for node in modal.find_children("*", "Control", true, false):
			var control := node as Control
			if not control.visible or _inside_scroll(control):
				continue
			var rect := control.get_global_rect()
			if rect.size.x < 1.0 or rect.size.y < 1.0:
				continue
			var bounds := modal.get_global_rect().grow(2.0)
			expect(bounds.encloses(rect), "%s stays inside the raid card at %s got %s" % [control.name, str(window), str(rect)])
	picker.queue_free()
	_assert_flat_buttons(host)
	_assert_labels_fit(host)


func _expect_icon_untinted(button: Button, disabled_alpha: float) -> void:
	if button == null:
		return
	var states := ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]
	for state_name in states:
		var color := button.get_theme_color("icon_%s_color" % state_name)
		expect(color.r > 0.9 and color.g > 0.9 and color.b > 0.9, button.name + " icon stays full color in " + state_name + " got " + str(color))
		var want := disabled_alpha if state_name == "disabled" else 1.0
		expect(is_equal_approx(color.a, want), button.name + " icon alpha in " + state_name)


func _inside_scroll(node: Node) -> bool:
	var parent := node.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false


func _assert_flat_buttons(root_node: Node) -> void:
	if root_node == null:
		return
	for node in root_node.find_children("*", "Button", true, false):
		var button := node as Button
		for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
			expect(not (button.get_theme_stylebox(state_name) is StyleBoxTexture), button.name + " " + state_name + " is not a texture style")


func _assert_labels_fit(root_node: Node) -> void:
	if root_node == null:
		return
	for node in root_node.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == "" or button is OptionButton or button is CheckButton:
			continue
		var font := button.get_theme_font("font")
		var px := button.get_theme_font_size("font_size")
		var box := button.get_theme_stylebox("normal")
		if font == null or box == null or px < 1:
			continue
		var text_w := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_CENTER, -1, px).x
		var pad := box.content_margin_left + box.content_margin_right
		var extra := 32.0 if button.icon != null and button.custom_minimum_size.x > button.custom_minimum_size.y + 8.0 else 0.0
		var width := maxf(button.custom_minimum_size.x, button.size.x)
		expect(text_w + pad + extra <= width + 1.0, button.name + " label fits got text %s pad %s width %s" % [str(text_w), str(pad), str(width)])


func _has_size(rows: Array[Vector2i], x: int, y: int) -> bool:
	for row in rows:
		if row.x == x and row.y == y:
			return true
	return false
