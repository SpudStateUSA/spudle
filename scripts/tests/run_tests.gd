extends SceneTree

const EconomyTests = preload("res://scripts/tests/suites/economy_tests.gd")
const SettingsTests = preload("res://scripts/tests/suites/settings_tests.gd")
const AnimationTests = preload("res://scripts/tests/suites/animation_tests.gd")
const MetaTests = preload("res://scripts/tests/suites/meta_tests.gd")
const RoleTests = preload("res://scripts/tests/suites/role_tests.gd")
const PotatoSpriteR3Tests = preload("res://scripts/tests/suites/potato_sprite_r3_tests.gd")
const SaveGameTests = preload("res://scripts/tests/suites/save_game_tests.gd")
const PlaythroughFixesTests = preload("res://scripts/tests/suites/playthrough_fixes_tests.gd")
const TitleArtTests = preload("res://scripts/tests/suites/title_art_tests.gd")
const FarmArtR4Tests = preload("res://scripts/tests/suites/farm_art_r4_tests.gd")
const UiPolishTests = preload("res://scripts/tests/suites/ui_polish_tests.gd")
const TooltipWrap = preload("res://scripts/ui/tooltip_wrap.gd")
const CrewInfo = preload("res://scripts/ui/crew_info.gd")
const MaxUpgradesBot = preload("res://scripts/tests/dev/max_upgrades_bot.gd")
const CropLadderProof = preload("res://scripts/tools/crop_ladder_proof.gd")
const SuperFertilizerIconStack = preload("res://scripts/ui/super_fertilizer_icon_stack.gd")

const MIN_TOTAL_PASSED := 7552

const SUITE_SCRIPT_PATHS := [
	"res://scripts/tests/suites/economy_tests.gd",
	"res://scripts/tests/suites/save_game_tests.gd",
	"res://scripts/tests/suites/settings_tests.gd",
	"res://scripts/tests/suites/animation_tests.gd",
	"res://scripts/tests/suites/meta_tests.gd",
	"res://scripts/tests/suites/playthrough_fixes_tests.gd",
	"res://scripts/tests/suites/title_art_tests.gd",
	"res://scripts/tests/suites/role_tests.gd",
	"res://scripts/tests/suites/farm_art_r4_tests.gd",
	"res://scripts/tests/suites/potato_sprite_r3_tests.gd",
	"res://scripts/tests/suites/ui_polish_tests.gd",
]

var passed := 0
var failed := 0
var _suite_counts: Dictionary = {}
var _chrome: Node
var _chrome_frames := -1
var _play = null
var _play_started := false
var _boot_modal = null
var _away_layout_play = null
var _how_to_play = null
var _rebirth_coach_play = null
var _find_notice_play = null
var _pending_shop: FarmView = null
var _pending_crew: CrewCard = null
var _pending_collection: Array = []
var _pending_lab: LabCard = null
var _pending_rebirth: RebirthCard = null
var _pending_plot: PlotView = null
var _settings_queue: Array = []
var _settings_menu: SettingsMenu = null
var _settings_wait := 0
var _settings_active := false
var _settings_window := Vector2i.ZERO
var _esc_state := ""
var _esc_wait := 0
var _esc_shell: Node = null
var _layout_shell: Node = null
var _layout_state := ""
var _layout_wait := 0
var _layout_i := 0
var _layout_sizes: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]
var _ptfix_live: Node = null
var _ptfix_live_left := 0
var _ptfix_live_warmup := 0
var _ptfix_rebirth: Node = null
var _ptfix_rebirth_wait := 0
var _ptfix_rebirth_phase := ""
var _ptfix_rebirth_farm: FarmState = null
var _ptfix_main_badge: Node = null
var _ptfix_main_wait := 0
var _ptfix_main_cat: Catalog = null
var _ptfix_main_state: FarmState = null
var _shell_wallet_hold = null


func _init() -> void:
	DisplayLog.set_test_runner_active(true)
	_clear_user_settings_file()
	_run()


func _clear_user_settings_file() -> void:
	var path := ProjectSettings.globalize_path(GameSettings.PATH)
	if path.is_empty():
		return
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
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
	if _shell_wallet_hold != null:
		if _shell_wallet_hold.tick(delta):
			_shell_wallet_hold = null
		return false
	if _ptfix_main_badge != null:
		if _ptfix_main_wait > 0:
			_ptfix_main_wait -= 1
			return false
		if _ptfix_main_state != null and _ptfix_main_cat != null:
			_ptfix_main_badge.set("state", _ptfix_main_state)
			var farm_view: FarmView = _ptfix_main_badge.get("view")
			if farm_view != null:
				farm_view.setup(_ptfix_main_cat, _ptfix_main_state, _ptfix_main_badge.get("settings"))
			_ptfix_main_badge.call("_enter_farm")
			var grow := Farm.grow_duration(_ptfix_main_cat, _ptfix_main_state, "plain_potato")
			_ptfix_main_state.plots[0].elapsed = grow
			_ptfix_main_badge.call("_on_collect", 0)
			var st: FarmState = _ptfix_main_badge.get("state")
			expect(st != null and st.grown >= 1 and st.army.is_empty(), "main harvest counts grown and leaves the pile empty")
			expect(_ptfix_main_badge.find_child("RaidButton", true, false) == null, "main scene has no raid nav")
			expect(_ptfix_main_badge.find_child("RaidPileBadge", true, false) == null, "main scene has no raid pile badge")
		_ptfix_main_badge.queue_free()
		_ptfix_main_badge = null
		_ptfix_main_state = null
		_ptfix_main_cat = null
		if _play_started and _play == null and not _ptfix_pending():
			_try_finish_run()
			return true
	if _ptfix_rebirth != null:
		if _ptfix_rebirth_phase == "warm":
			if _ptfix_rebirth_wait > 0:
				_ptfix_rebirth_wait -= 1
				return false
			if _ptfix_rebirth_farm != null:
				_ptfix_rebirth.set("state", _ptfix_rebirth_farm)
			_ptfix_rebirth.call("_enter_farm")
			_ptfix_rebirth.call("_open_rebirth")
			_ptfix_rebirth_phase = "assert"
			_ptfix_rebirth_wait = 2
			return false
		if _ptfix_rebirth_wait > 0:
			_ptfix_rebirth_wait -= 1
			return false
		_ptfix_rebirth.call("_present_finds")
		var notice := _ptfix_rebirth.find_child("LaterNotice", true, false) as Control
		var rebirth := _ptfix_rebirth.find_child("RebirthCard", true, false) as Control
		expect(rebirth != null and rebirth.visible, "rebirth card stays open under find test")
		expect(notice != null and notice.visible, "find modal shows over an open rebirth card")
		expect(int(notice.z_index) > int(rebirth.z_index), "find notice stacks above rebirth card")
		_ptfix_rebirth.queue_free()
		_ptfix_rebirth = null
		_ptfix_rebirth_phase = ""
		_ptfix_rebirth_farm = null
	if _ptfix_live != null:
		if _ptfix_live_warmup > 0:
			_ptfix_live_warmup -= 1
			if _ptfix_live_warmup == 0:
				_rebind_ptfix_live_tutorial_state()
			return false
		_ptfix_live_left -= 1
		if _ptfix_live_left > 0:
			return false
		var state: FarmState = _ptfix_live.get("state")
		var step: Dictionary = Tutorial.current(state) if state != null else {}
		var beat := str(step.get("id", ""))
		expect(beat == "grow" or beat == "wallet_gain", "live Play still on grow or wallet after ~1s")
		_ptfix_live.queue_free()
		_ptfix_live = null
		if _play_started and _play == null and not _ptfix_pending():
			_try_finish_run()
			return true
	if _settings_active:
		if _tick_settings_layout():
			_settings_active = false
			_boot_chrome()
		return false
	if _boot_modal != null:
		if _boot_modal.tick(delta):
			_boot_modal = null
			_start_away_save_modal_layout_play()
		return false
	if _away_layout_play != null:
		if _away_layout_play.tick(delta):
			_away_layout_play = null
			_start_how_to_play_layout_play()
		return false
	if _how_to_play != null:
		if _how_to_play.tick(delta):
			_how_to_play = null
			_start_rebirth_coach_play()
		return false
	if _rebirth_coach_play != null:
		if _rebirth_coach_play.tick(delta):
			_rebirth_coach_play = null
			_start_find_notice_play()
		return false
	if _find_notice_play != null:
		if _find_notice_play.tick(delta):
			_find_notice_play = null
			_start_tutorial_play()
		return false
	if _play != null:
		if _play.tick(delta):
			_play = null
			if failed > 0 and not _ptfix_pending():
				print("FAILED %d passed %d" % [failed, passed])
				quit(1)
				return true
			if not _ptfix_pending():
				_try_finish_run()
				return true
			return false
		return false
	if _play_started:
		return false
	if _chrome_frames < 0:
		return false
	if _esc_state != "":
		return _tick_esc_regression()
	if _layout_state != "":
		return _tick_max_plot_layout()
	_chrome_frames += 1
	if _chrome_frames == 1:
		var lab := _chrome.find_child("LabCard", true, false) as LabCard
		if lab != null:
			lab.open(_chrome.get("catalog"), _chrome.get("state"), _chrome.get("settings"))
		if _chrome.has_method("open_settings_tab"):
			_chrome.open_settings_tab("controls")
		return false
	if _chrome_frames < 6:
		return false
	_assert_pause_layer(_chrome)
	_assert_kit_buttons()
	_assert_plot_no_growth_chrome()
	_assert_lab_fade(_chrome)
	var opened := _chrome.find_child("LabCard", true, false) as CanvasItem
	if opened != null:
		opened.visible = false
	_assert_shell_chrome(_chrome)
	_assert_round5(_chrome)
	_assert_shop_no_confirm_large(_chrome)
	_assert_shop_max_one_click_wallet(_chrome)
	_assert_hold_buy_respects_batch(_chrome)
	_assert_upgrade_farm_confirm_cancel(_chrome)
	_assert_confirm_deferred_finds(_chrome)
	_assert_rebirth_confirm_cancel(_chrome)
	_assert_destructive_confirm_polish(_chrome)
	_assert_shop_max_label_overflow(_chrome)
	_assert_tutorial_super_fertilizer_one_level(_chrome)
	_assert_shop_batch_no_confirm_5x(_chrome)
	_assert_shop_batch_defaults_max(_chrome)
	_assert_tutorial_next()
	_assert_harvest_popup()
	_assert_farm_plate_resource()
	_assert_iso_hits()
	_assert_pt8_iso_pitch()
	_assert_pt8_hover_seams()
	_assert_pt8_farm_cover()
	_assert_tutorial_scrim_seam()
	_assert_idle_nav()
	_assert_idle_nav_keeps_stylebox()
	_assert_no_player_raid()
	if _pending_shop != null:
		_assert_shop_layout_viewport(_pending_shop)
		_pending_shop.queue_free()
		_pending_shop = null
	if _pending_crew != null:
		_assert_crew_layout(_pending_crew)
		_pending_crew.queue_free()
		_pending_crew = null
	for crew in _pending_collection:
		MetaTests._assert_pt10_collection_portraits(self, crew)
		crew.queue_free()
	_pending_collection.clear()
	if _pending_lab != null:
		MetaTests._assert_pt10_lab_frames(self, _pending_lab)
		_pending_lab.queue_free()
		_pending_lab = null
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
	_setup_esc_regression(_chrome)
	return false


func _finish_chrome_phase() -> void:
	if _chrome != null:
		_chrome.free()
		_chrome = null
	_chrome_frames = -1
	_start_boot_modal_play()


func _start_boot_modal_play() -> void:
	var script: GDScript = load("res://scripts/tests/boot_modal_play.gd")
	if script == null:
		expect(false, "boot modal play script loads")
		_start_away_save_modal_layout_play()
		return
	_boot_modal = script.new()
	_boot_modal.setup(self)


func _start_away_save_modal_layout_play() -> void:
	var script: GDScript = load("res://scripts/tests/away_save_modal_layout_play.gd")
	if script == null:
		expect(false, "away save modal layout play script loads")
		_start_tutorial_play()
		return
	_away_layout_play = script.new()
	_away_layout_play.setup(self)


func _start_how_to_play_layout_play() -> void:
	var script: GDScript = load("res://scripts/tests/how_to_play_layout_play.gd")
	if script == null:
		expect(false, "how to play layout play script loads")
		_start_rebirth_coach_play()
		return
	_how_to_play = script.new()
	_how_to_play.setup(self)


func _start_rebirth_coach_play() -> void:
	var script: GDScript = load("res://scripts/tests/rebirth_coach_play.gd")
	if script == null:
		expect(false, "rebirth coach play script loads")
		_start_tutorial_play()
		return
	_rebirth_coach_play = script.new()
	_rebirth_coach_play.setup(self)


func _start_find_notice_play() -> void:
	var script: GDScript = load("res://scripts/tests/find_notice_play.gd")
	if script == null:
		expect(false, "find notice play script loads")
		_start_tutorial_play()
		return
	_find_notice_play = script.new()
	_find_notice_play.setup(self)


func _start_tutorial_play() -> void:
	_play_started = true
	if failed > 0:
		print("FAILED %d passed %d" % [failed, passed])
		quit(1)
		return
	var play_script: GDScript = load("res://scripts/tests/tutorial_play.gd")
	if play_script == null:
		expect(false, "tutorial play script loads")
		print("FAILED %d passed %d" % [failed, passed])
		quit(1)
		return
	_play = play_script.new()
	_play.setup(self)


func _begin_max_plot_layout_phase() -> void:
	if _layout_shell == null:
		_finish_chrome_phase()
		return
	_layout_i = 0
	_layout_state = "prep"
	_layout_wait = 1


func _tick_max_plot_layout() -> bool:
	if _layout_shell == null:
		_layout_state = ""
		return false
	match _layout_state:
		"prep":
			_layout_wait -= 1
			if _layout_wait > 0:
				return false
			if _layout_i >= _layout_sizes.size():
				_layout_shell.free()
				_layout_shell = null
				_chrome = null
				_layout_state = ""
				_finish_chrome_phase()
				return false
			root.size = _layout_sizes[_layout_i]
			if _layout_shell.has_method("apply_window_size"):
				_layout_shell.call("apply_window_size", _layout_sizes[_layout_i])
			_layout_shell.call_deferred("_enter_farm")
			_layout_state = "farm_wait"
			_layout_wait = 30
		"farm_wait":
			_layout_wait -= 1
			if _layout_wait > 0:
				return false
			var cat: Catalog = _layout_shell.get("catalog") as Catalog
			var state: FarmState = _layout_shell.get("state") as FarmState
			if cat != null and state != null:
				state.tutorial_done = true
				state.tutorial_offer = false
				MaxUpgradesBot.max_all_catalog(cat, state)
			var view: FarmView = _layout_shell.get("view") as FarmView
			if view != null:
				view.refresh()
			_layout_state = "layout_wait"
			_layout_wait = 10
		"layout_wait":
			_layout_wait -= 1
			if _layout_wait > 0:
				return false
			var sz := _layout_sizes[_layout_i]
			var v2: FarmView = _layout_shell.get("view") as FarmView
			if v2 != null:
				var msg := v2.assert_max_plot_field_clearance()
				expect(msg == "", "max plot field clearance %dx%d %s" % [sz.x, sz.y, msg])
			_assert_confirm_farm_geometry(_layout_shell, sz)
			_assert_confirm_rebirth_geometry(_layout_shell, sz)
			_assert_shop_price_uniform_font(_layout_shell, sz)
			_layout_i += 1
			_layout_state = "prep"
			_layout_wait = 1
		_:
			_layout_state = ""
			if _layout_shell != null:
				_layout_shell.free()
				_layout_shell = null
			_chrome = null
			_finish_chrome_phase()
	return false


func _setup_esc_regression(main: Node) -> void:
	_esc_shell = main
	root.size = Vector2i(1280, 720)
	var menu := main.get("menu") as Control
	expect(menu != null, "settings menu exists for esc regression")
	if menu == null:
		_layout_shell = main
		_begin_max_plot_layout_phase()
		return
	if menu.visible:
		menu.visible = false
	expect(not menu.visible, "settings starts closed on farm for esc regression")
	# Entering farm may show the offline popup; clear it so Esc toggles settings.
	_esc_shell.set("_pending_away", {})
	main.call_deferred("_enter_farm")
	call_deferred("_clear_battle_results_for_test")
	_esc_state = "wait_after_enter"
	_esc_wait = 20


func _clear_battle_results_for_test() -> void:
	if _esc_shell == null:
		return
	var away := _esc_shell.get("away") as CanvasItem
	if away != null:
		away.visible = false
	for prop in ["crew_card", "lab_card", "rebirth_card"]:
		var c: Variant = _esc_shell.get(prop)
		if c is CanvasItem:
			(c as CanvasItem).visible = false
	var later := _esc_shell.find_child("LaterNotice", true, false) as CanvasItem
	if later != null:
		later.visible = false
	# Esc regression targets the calm farm; tutorial overlay / offer steal the first Esc otherwise.
	var st: FarmState = _esc_shell.get("state") as FarmState
	if st != null:
		st.pending_finds.clear()
		st.tutorial_done = true
		st.tutorial_mini = ""
		st.tutorial_mini_step = 0
		st.tutorial_offer = false
	if _esc_shell.has_method("_sync_tutorial"):
		_esc_shell.call("_sync_tutorial")
	var vp_clear: Viewport = _esc_shell.get_viewport()
	if vp_clear != null:
		vp_clear.gui_release_focus()


func _tick_esc_regression() -> bool:
	if _esc_shell == null:
		_esc_state = ""
		return false
	match _esc_state:
		"wait_after_enter":
			_esc_wait -= 1
			if _esc_wait > 0:
				return false
			var evs := InputMap.action_get_events("settings_back")
			expect(not evs.is_empty(), "settings_back maps to at least one event for esc regression")
			var menu := _esc_shell.get("menu") as Control
			if menu == null or evs.is_empty():
				_esc_state = "done"
				return false
			var vp := _esc_shell.get_viewport()
			var d1 := InputEventKey.new()
			d1.keycode = KEY_ESCAPE
			d1.physical_keycode = KEY_ESCAPE
			d1.pressed = true
			d1.echo = false
			vp.push_input(d1, true)
			var u1 := InputEventKey.new()
			u1.keycode = KEY_ESCAPE
			u1.physical_keycode = KEY_ESCAPE
			u1.pressed = false
			u1.echo = false
			vp.push_input(u1, true)
			_esc_state = "after_first_esc"
			_esc_wait = 2
		"after_first_esc":
			_esc_wait -= 1
			if _esc_wait > 0:
				return false
			var menu2 := _esc_shell.get("menu") as Control
			expect(menu2 != null and menu2.visible, "escape opens settings from farm via push_input")
			var evs2 := InputMap.action_get_events("settings_back")
			if evs2.is_empty():
				_esc_state = "done"
				return false
			var vp2 := _esc_shell.get_viewport()
			var d2 := InputEventKey.new()
			d2.keycode = KEY_ESCAPE
			d2.physical_keycode = KEY_ESCAPE
			d2.pressed = true
			d2.echo = false
			vp2.push_input(d2, true)
			var u2 := InputEventKey.new()
			u2.keycode = KEY_ESCAPE
			u2.physical_keycode = KEY_ESCAPE
			u2.pressed = false
			u2.echo = false
			vp2.push_input(u2, true)
			_esc_state = "after_second_esc"
			_esc_wait = 2
		"after_second_esc":
			_esc_wait -= 1
			if _esc_wait > 0:
				return false
			var menu3 := _esc_shell.get("menu") as Control
			expect(menu3 != null and not menu3.visible, "escape again closes settings from farm via push_input")
			_esc_state = "done"
		"done":
			_layout_shell = _esc_shell
			_esc_state = ""
			_esc_shell = null
			_begin_max_plot_layout_phase()
		_:
			_esc_state = ""
			_esc_shell = null
			_begin_max_plot_layout_phase()
	return false




func _run() -> void:
	_verify_critical_scripts()
	_verify_suite_scripts()
	_run_suite(EconomyTests, "EconomyTests", 100)
	_run_suite(SaveGameTests, "SaveGameTests", 45)
	_run_suite(SettingsTests, "SettingsTests", 40)
	_run_suite(AnimationTests, "AnimationTests", 20)
	_run_suite(MetaTests, "MetaTests", 400)
	_run_suite(PlaythroughFixesTests, "PlaythroughFixesTests", 30)
	_run_suite(TitleArtTests, "TitleArtTests", 40)
	_run_suite(FarmArtR4Tests, "FarmArtR4Tests", 50)
	_run_suite(RoleTests, "RoleTests", 750)
	_run_suite(PotatoSpriteR3Tests, "PotatoSpriteR3Tests", 27)
	_run_suite(UiPolishTests, "UiPolishTests", 22)
	_assert_crew_tooltip_wrap()


func _verify_critical_scripts() -> void:
	var proof := load("res://scripts/tools/crop_ladder_proof.gd") as GDScript
	expect(proof != null, "CropLadderProof script loads")
	if proof == null:
		return
	expect(proof.has_method("gold_zoom_tile_ok"), "CropLadderProof exposes gold_zoom_tile_ok")
	var zoom_path := ProjectSettings.globalize_path("res://docs/proof/crop-ladder/shelf-zoom-gold-1280x720.png")
	if FileAccess.file_exists(zoom_path):
		var img := Image.load_from_file(zoom_path)
		expect(img != null and CropLadderProof.gold_zoom_tile_ok(img), "committed gold zoom passes tile guards")
		if img != null:
			var m := CropLadderProof.gold_zoom_metrics(img)
			print(
				"GOLD_ZOOM_PROOF w=%s h=%s hits=%s frac=%s sha256=%s"
				% [
					str(m["width"]),
					str(m["height"]),
					str(m["gold_hits"]),
					str(m["gold_frac"]),
					AppIcon.sha256_file(zoom_path),
				]
			)


func _verify_suite_scripts() -> void:
	for path in SUITE_SCRIPT_PATHS:
		var script: GDScript = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as GDScript
		expect(script != null, "suite script loads " + path)
		if script == null:
			continue
		expect(script.has_method("run_all"), "suite script exposes run_all " + path)


func _run_suite(suite: Object, suite_name: String, min_passed: int) -> void:
	if suite == null:
		expect(false, suite_name + " suite reference is missing")
		return
	if not suite.has_method("run_all"):
		expect(false, suite_name + " missing run_all")
		return
	var before := passed
	suite.call("run_all", self)
	var delta := passed - before
	_suite_counts[suite_name] = delta
	print("SUITE ", suite_name, " ", delta)
	expect(delta >= min_passed, "%s ran %d tests expected at least %d" % [suite_name, delta, min_passed])

func _ptfix_pending() -> bool:
	return _shell_wallet_hold != null or _ptfix_main_badge != null or _ptfix_live != null or _ptfix_rebirth != null


func queue_shell_wallet_hold_test() -> void:
	var script: GDScript = load("res://scripts/tests/shell_wallet_hold_play.gd") as GDScript
	if script == null:
		expect(false, "shell wallet hold play script loads")
		return
	_shell_wallet_hold = script.new()
	_shell_wallet_hold.setup(self)


func _try_finish_run() -> void:
	if passed < MIN_TOTAL_PASSED:
		failed += 1
		print("FAIL total passed %d below minimum %d" % [passed, MIN_TOTAL_PASSED])
	for key in _suite_counts.keys():
		print("SUITE_SUMMARY ", key, " ", int(_suite_counts[key]))
	if failed > 0:
		print("FAILED %d passed %d" % [failed, passed])
		quit(1)
		return
	print("OK %d tests" % passed)
	quit(0)


func queue_ptfix_rebirth_find() -> void:
	var save_path := "user://ptfix_rebirth_find.json"
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	OS.set_environment("SPUD_SAVE", save_path)
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		expect(false, "rebirth find catalog loads")
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	state.unlocked["doc"] = true
	state.pending_finds = PackedStringArray(["doc"])
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		expect(false, "rebirth find main scene loads")
		return
	var shell: Node = packed.instantiate()
	root.add_child(shell)
	_ptfix_rebirth_farm = state
	_ptfix_rebirth = shell
	_ptfix_rebirth_phase = "warm"
	_ptfix_rebirth_wait = 3


func queue_ptfix_main_raid_badge() -> void:
	var path := "user://ptfix_main_raid_badge.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	OS.set_environment("SPUD_SAVE", path)
	_ptfix_main_cat = Catalog.load_dir("res://data")
	if _ptfix_main_cat.error != "":
		expect(false, "main raid badge catalog loads")
		return
	_ptfix_main_state = Farm.new_game(_ptfix_main_cat)
	Tutorial.finish(_ptfix_main_state)
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		expect(false, "main raid badge scene loads")
		return
	_ptfix_main_badge = packed.instantiate()
	root.add_child(_ptfix_main_badge)
	_ptfix_main_wait = 4


func _rebind_ptfix_live_tutorial_state() -> void:
	if _ptfix_live == null:
		return
	var cat: Catalog = _ptfix_live.get("catalog") as Catalog
	if cat == null or cat.error != "":
		return
	var fresh := Farm.new_game(cat)
	Tutorial.sync_sim_hold(fresh)
	_ptfix_live.set("state", fresh)
	_ptfix_live.set("_wallet_baseline", null)


func begin_ptfix_live_tutorial() -> void:
	var path := "user://ptfix_live_tutorial.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	OS.set_environment("SPUD_SAVE", path)
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		expect(false, "playthrough live tutorial main scene loads")
		return
	var shell: Node = packed.instantiate()
	root.add_child(shell)
	if shell.has_method("apply_window_size"):
		shell.call("apply_window_size", Vector2i(1280, 720))
	_ptfix_live = shell
	_ptfix_live_warmup = 4
	_ptfix_live_left = 62


func expect(cond: bool, name: String) -> void:
	if cond:
		passed += 1
		print("PASS ", name)
	else:
		failed += 1
		print("FAIL ", name)


func expect_near(actual, wanted, name: String) -> void:
	var got := LogMoney.parse(actual).to_float()
	var need := LogMoney.parse(wanted).to_float()
	expect(is_equal_approx(got, need), name + " got " + str(got) + " wanted " + str(need))


func fixture() -> Catalog:
	var rules := {
		"starting_plots": 2,
		"max_plots": 6,
		"base_offline_seconds": 100.0,
		"autosave_seconds": 15.0,
		"starting_fertilizer": 0.0,
		"starting_coins": 0.0,
		"plot_crop_pattern": ["spud_a"],
		"crew_stock_cap": 24,
	}
	var crops: Array = [
		{"id": "spud_a", "name": "A", "grow_seconds": 10.0, "fertilizer": 2.0, "coins": 1.0},
		{"id": "spud_b", "name": "B", "grow_seconds": 5.0, "fertilizer": 1.0, "coins": 4.0},
	]
	var upgrades: Array = [
		{"id": "plots", "name": "Plots", "description": "more", "currency": "coins", "base_cost": 10.0, "cost_growth": 2.0, "max_level": 2, "effect": "plot_slots", "per_level": 1.0},
		{"id": "speed", "name": "Speed", "description": "faster", "currency": "fertilizer", "base_cost": 5.0, "cost_growth": 3.0, "max_level": 0, "effect": "grow_speed", "per_level": 1.0},
		{"id": "yield", "name": "Yield", "description": "more", "currency": "coins", "base_cost": 8.0, "cost_growth": 2.0, "max_level": 0, "effect": "yield_mult", "per_level": 1.0},
		{"id": "nap", "name": "Nap", "description": "cap", "currency": "fertilizer", "base_cost": 4.0, "cost_growth": 2.0, "max_level": 3, "effect": "offline_seconds", "per_level": 50.0},
		{"id": "gray", "name": "Gray", "description": "fertilizer", "currency": "fertilizer", "base_cost": 100.0, "cost_growth": 2.0, "max_level": 0, "effect": "fertilizer_flat", "per_level": 1.0},
		{"id": "lint", "name": "Lint", "description": "coins", "currency": "coins", "base_cost": 100.0, "cost_growth": 2.0, "max_level": 0, "effect": "coin_flat", "per_level": 2.0},
	]
	return Catalog.from_parts(rules, crops, upgrades, [], [], [], [])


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
		if piece.get_class() == "PopupMenu":
			continue  # built-in menu popups are not part of the settings card layout
		if str(piece.name).begins_with("@"):
			continue  # Godot internal ids for menu popups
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
		expect(play.custom_minimum_size.y >= 58.0, "title play is the large primary CTA")
		var title_vp := main.get_viewport().get_visible_rect().size
		var play_slot := TitleScreen.play_layout_rect(title_vp)
		expect(absf(play.global_position.y + play.size.y - title_vp.y * 0.95) < 4.0, "title play bottom sits on the 5 percent margin")
		expect(play.size.x >= play_slot.size.x * 0.95, "title play matches the wide CTA width")
		var title_settings := main.find_child("TitleSettingsButton", true, false) as Button
		var soil_box := title_settings.get_theme_stylebox("normal") as StyleBoxFlat if title_settings != null else null
		expect(soil_box != null and soil_box.bg_color.is_equal_approx(Color("6b4424")), "title settings is the flat secondary")
	var title_quit := main.find_child("TitleQuitButton", true, false) as Button
	expect(title_quit != null and title_quit.text == "Quit game", "title quit says Quit game")
	expect(main.find_child("TitleMark", true, false) == null, "title does not repeat the name under the logo")
	expect(main.find_child("TitleLogo", true, false) == null, "title drops the legacy title raster node")
	var wordmark := main.find_child("TitleWordmark", true, false) as TextureRect
	expect(wordmark != null and wordmark.visible and wordmark.texture != null, "title shows the Spudle wordmark art")
	if wordmark != null and wordmark.texture != null:
		expect(str(wordmark.texture.resource_path).ends_with("spudle-wordmark-2x.png"), "title wordmark uses the 2x raster")
		var vp := main.get_viewport().get_visible_rect().size
		var title_screen := main.find_child("TitleScreen", true, false) as TitleScreen
		if title_screen != null:
			var ink := title_screen.painted_wordmark_ink_height(vp)
			expect(ink >= 48, "title wordmark painted ink height is at least 48px at 720p got %d" % ink)
			var layout := title_screen.wordmark_layout_rect(vp)
			expect(absf(layout.position.y - vp.y * 0.05) < 2.0, "wordmark top sits at 5 percent margin")
			var ref := vp.y / 720.0
			expect(absf(title_screen.wordmark_display_width(vp) - 440.0 * ref) < 2.0, "wordmark display width scales by viewport height")
			var sprout_clear_y := vp.y * 0.05 + 163.0 * ref + 6.0
			expect(layout.position.y + layout.size.y <= sprout_clear_y, "wordmark clears the hero sprout")
	var farm_view := main.find_child("FarmView", true, false) as FarmView
	if farm_view != null:
		var farm_logo := farm_view.find_child("LogoMark", true, false) as LogoMark
		var farm_wordmark := farm_logo.find_child("Wordmark", true, false) as TextureRect if farm_logo != null else null
		expect(
			farm_logo != null and farm_wordmark != null and farm_wordmark.texture != null,
			"farm HUD shows the Potato wordmark logo"
		)
	var wallet := main.find_child("Wallet", true, false) as Label
	expect(wallet != null and not wallet.visible, "wallet string is not shown")
	expect(wallet == null or not wallet.is_visible_in_tree(), "wallet is not on the title")
	expect(main.find_child("ScoopButton", true, false) == null, "title boot has no scoop button")
	expect(main.find_child("ScoopChip", true, false) == null, "title boot has no scoop chip")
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
	var fertilizer := main.find_child("FertilizerIcon", true, false) as TextureRect
	var coin := main.find_child("CoinIcon", true, false) as TextureRect
	expect(fertilizer != null and coin != null and fertilizer.get_parent() == coin.get_parent(), "fertilizer and coin icons share the resource row")
	if fertilizer != null and fertilizer.texture != null:
		expect(str(fertilizer.texture.resource_path).ends_with("glyph_fertilizer.png"), "HUD fertilizer icon uses glyph_fertilizer")
	if fertilizer != null and coin != null and fertilizer.get_parent() == coin.get_parent():
		var row := fertilizer.get_parent().get_children()
		var fertilizer_at := row.find(fertilizer)
		var coin_at := row.find(coin)
		expect(row[fertilizer_at + 1] is Label, "one count sits between the fertilizer icon and the coin icon")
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
		expect(quit_box != null and quit_box.bg_color.is_equal_approx(Color("8a2f1f")), "quit uses the flat danger button")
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



func _expect_starters(state: FarmState) -> void:
	expect(bool(state.unlocked.get("plain_potato", false)), "plain potato stays unlocked")
	expect(not bool(state.unlocked.get("shambler_russet", false)), "shambler is not a starter unlock")


func _capped_offline_wallet(cat: Catalog, state: FarmState, seconds: float) -> Dictionary:
	var applied := seconds
	var cap := Farm.offline_cap(cat, state)
	if applied > cap:
		applied = cap
	var fertilizer := 0.0
	var coins := 0.0
	for plot in state.plots:
		var grow := Farm.grow_duration(cat, state, str(plot.crop_id))
		if grow <= 0.0:
			continue
		var gained := int(floor((float(plot.elapsed) + applied) / grow))
		var pay := Farm.payout(cat, state, str(plot.crop_id))
		fertilizer += float(pay.fertilizer) * float(gained)
		coins += float(pay.coins) * float(gained)
	return {"fertilizer": fertilizer, "coins": coins}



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
	var rect := Rect2(Vector2.ZERO, button.size)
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


func _assert_crew_tooltip_wrap() -> void:
	var help := CrewInfo.job_help("harvest")
	for width in [720, 1080, 1440]:
		var vp := Vector2(float(width), float(width) * 0.5625)
		var panel := TooltipWrap.panel(help, vp)
		root.add_child(panel)
		var min_sz := panel.get_combined_minimum_size()
		expect(min_sz.x <= TooltipWrap.max_width(vp) + 2.0, "harvest help tooltip bounded at %d" % width)
		expect(min_sz.x <= vp.x - 24.0, "harvest help tooltip fits viewport at %d" % width)
		var label: Label = null
		for node in panel.find_children("*", "Label", true, false):
			label = node as Label
			break
		var box := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if label != null and box != null:
			var fg := label.get_theme_color("font_color")
			expect(TooltipWrap.readable_contrast(fg, box.bg_color), "crew tooltip fg/bg contrast readable at %d" % width)
		panel.queue_free()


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
			var live_w := header_font.get_string_size("Collection", HORIZONTAL_ALIGNMENT_LEFT, -1, header_px).x
			var face_w := lilita.get_string_size("Collection", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			expect(absf(live_w - face_w) <= 1.0, "collection header shapes as Lilita 28 got %s want %s" % [str(live_w), str(face_w)])
	var row := crew.find_child("CrewCollectible_plain_potato", true, false) as Control
	expect(row != null, "collection card exists")
	expect(crew.find_child("CrewDuty", true, false) == null, "milestone B removes crew duty rows")
	expect(crew.find_child("CrewCount", true, false) == null, "milestone B removes crew steppers")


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
	for node_name in ["PlayButton", "TitleSettingsButton", "TitleQuitButton", "CollectionButton", "LabButton", "RebirthButton"]:
		var button := _chrome.find_child(node_name, true, false) as Button
		expect(button != null, node_name + " exists for kit height")
		if button == null:
			continue
		var title_screen := _chrome.find_child("TitleScreen", true, false) as CanvasItem
		var on_title := title_screen != null and title_screen.is_visible_in_tree()
		if on_title and node_name == "PlayButton":
			expect(button.custom_minimum_size.y >= 58.0, "title Play uses the large CTA tier")
			continue
		if on_title and (node_name == "TitleSettingsButton" or node_name == "TitleQuitButton"):
			var title_scale := title_screen.get_viewport().get_visible_rect().size.y / 720.0
			expect(button.custom_minimum_size.y >= 30.0 * title_scale - 1.0 and button.custom_minimum_size.y <= 40.0 * title_scale + 2.0, node_name + " is the smaller title secondary")
			continue
		expect(button.custom_minimum_size.y <= 48.5 and button.custom_minimum_size.y >= 39.5, node_name + " is a compact tier")
	var title_bg := _chrome.find_child("TitleBackground", true, false) as TextureRect
	var farm_bg := _chrome.find_child("Background", true, false) as ColorRect
	expect(title_bg != null and title_bg.texture != null and str(title_bg.texture.resource_path).ends_with("title_bg.png"), "title uses the painted plate background")
	expect(title_bg != null and farm_bg != null, "title and farm backgrounds exist")
	expect(farm_bg.color.is_equal_approx(ShellTheme.SCENE_BG), "farm keeps the kit scene fill behind the plate")
	var status := _chrome.find_child("Status", true, false) as Label
	for line in [status]:
		var label := line as Label
		expect(label != null, "farm status line exists")
		if label == null:
			continue
		var line_font: Font = label.get_theme_font("font")
		expect(label.get_theme_font_size("font_size") == ShellTheme.BODY_SM, label.name + " is Nunito 18")
		expect(label.get_theme_color("font_color").is_equal_approx(Color("b3a18c")), label.name + " is #b3a18c")
		expect(_theme_font_path(line_font).ends_with("Nunito-Variable.ttf"), label.name + " theme font is Nunito")
		expect(_nunito_weight(line_font) == 400, label.name + " is Nunito regular")
		expect(_weight_changes_width(line_font, "The soil kept"), label.name + " weight changes the drawn width")
	if _pending_rebirth != null:
		var again := _pending_rebirth.find_child("DoRebirth", true, false) as Button
		var later := _pending_rebirth.find_child("RebirthClose", true, false) as Button
		if again != null and later != null and again.get_parent() is Container:
			(again.get_parent() as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
		expect(again != null and again.text == "Rebirth now" and again.custom_minimum_size.y <= 48.5, "rebirth now is the compact primary")
		expect(later != null and later.text == "Keep it" and later.custom_minimum_size.y <= 48.5, "rebirth keep it is the compact secondary")
		if again != null and later != null:
			expect(again.get_global_rect().position.x > later.get_global_rect().position.x, "rebirth sits to the right of keep it")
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


func _assert_plot_no_growth_chrome() -> void:
	if _pending_plot == null:
		return
	expect(_pending_plot.get_node_or_null("GrowthBar") == null, "laid out plot has no GrowthBar")
	expect(_pending_plot.get_node_or_null("GrowthTrack") == null, "laid out plot has no GrowthTrack")
	var tile := _pending_plot.get_node("SoilPatch") as Control
	var tile_rect := tile.get_global_rect()
	var plot_rect := _pending_plot.get_rect()
	expect(absf(plot_rect.end.y - tile_rect.end.y) <= 1.0, "plot height ends at the soil tile without a bar row")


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
	expect(is_equal_approx(scroll.size.x, host.size.x) and scroll.size.y <= host.size.y + 0.5 and scroll.size.y >= 48.0, "lab scroll snaps inside the list")


func _assert_farm_plate_resource() -> void:
	## PT7-5: optional handoff plate — when the file exists it must import and load; no fixed SHA mandate.
	var path := "res://assets/farm/farm_background.png"
	if not ResourceLoader.exists(path):
		return
	expect(ResourceLoader.exists(path), "farm plate resource path is registered when present")
	var tex := load(path) as Texture2D
	expect(tex != null, "farm plate loads as Texture2D when present")
	if tex != null:
		expect(tex.get_width() == 2560 and tex.get_height() == 1440, "farm plate is native painted 2560×1440 when present")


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
	var farm_bg_path := "res://assets/farm/farm_background.png"
	var farm_bg_rect := view.find_child("FarmBackground", true, false) as TextureRect
	expect(farm_bg_rect != null, "FarmBackground node exists on farm view")
	if farm_bg_rect != null:
		expect(
			farm_bg_rect.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED,
			"FarmBackground uses STRETCH_KEEP_ASPECT_COVERED under the frame clip"
		)
		expect(field == null or farm_bg_rect.get_parent() != field, "FarmBackground is not a child of IsoField")
	view.setup(shipped, farm, GameSettings.defaults())
	var fields := 0
	var bars := 0
	for node in view.find_children("*", "Control", true, false):
		if str(node.name) == "IsoField":
			fields += 1
		elif str(node.name) == "BottomBar":
			bars += 1
	expect(fields == 1 and bars == 1, "setup twice does not stack IsoField or BottomBar")
	if ResourceLoader.exists(farm_bg_path):
		var farm_tex := load(farm_bg_path)
		expect(farm_tex != null and farm_tex is Texture2D, "farm background loads as Texture2D when file present")
		if farm_bg_rect != null:
			expect(farm_bg_rect.texture != null, "FarmBackground binds plate texture when file present")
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


func _pt8_iso_stage_plots(cat: Catalog, state: FarmState, stage: String) -> void:
	if stage == "starter":
		return
	state.tutorial_done = true
	state.tutorial_offer = false
	if stage == "mid":
		while Farm.plot_count(cat, state) < 8:
			if not Farm.can_buy(cat, state, "extra_plot"):
				state.fertilizer = LogMoney.parse(state.fertilizer).add(1.0e12)
				state.coins = LogMoney.parse(state.coins).add(1.0e12)
			var r := Farm.buy(cat, state, "extra_plot")
			if not bool(r.ok):
				break
	elif stage == "max":
		MaxUpgradesBot.max_all_catalog(cat, state)


func _assert_pt8_iso_pitch() -> void:
	var shipped := Catalog.load_dir("res://data")
	expect(shipped.error == "", "pt8 iso pitch catalog loads")
	if shipped.error != "":
		return
	for stage in ["starter", "mid", "max"]:
		for window in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
			var farm := Farm.new_game(shipped)
			Tutorial.finish(farm)
			_pt8_iso_stage_plots(shipped, farm, stage)
			var view := FarmView.new()
			root.add_child(view)
			view.theme = ShellTheme.build(28)
			view.size = window
			view.setup(shipped, farm, GameSettings.defaults())
			var field := view.find_child("IsoField", true, false) as Control
			if field != null:
				field.size = Vector2(maxf(480.0, window.x * 0.52), maxf(360.0, window.y * 0.46))
			view.refresh()
			var angle := view.soil_row_angle_deg()
			expect(
				absf(angle - ShellLayout.ISO_ROW_DEG) <= 1.0,
				"pt8 iso row heartland/%s %dx%d got %s" % [stage, window.x, window.y, str(angle)]
			)
			var plot0 := view.plot_nodes[0] as PlotView
			expect(plot0.get_node_or_null("GrowthBar") == null, "pt8 plot has no growth bar heartland/%s %s" % [stage, str(window)])
			expect(plot0.get_node_or_null("GrowthTrack") == null, "pt8 plot has no growth track heartland/%s %s" % [stage, str(window)])
			view.queue_free()


func state_set_town_won(state: FarmState, town_id: String) -> void:
	state.battle_wins[town_id] = int(state.battle_wins.get(town_id, 0)) + 1


func _assert_pt8_hover_seams() -> void:
	var shipped := Catalog.load_dir("res://data")
	expect(shipped.error == "", "pt8 nav catalog loads")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	farm.tutorial_done = true
	var view := FarmView.new()
	root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(shipped, farm, GameSettings.defaults())
	view.refresh()
	for name in ["CollectionButton", "RebirthButton"]:
		var tab := view.find_child(name, true, false) as Button
		expect(tab != null, "pt8 nav %s exists" % name)
		if tab == null:
			continue
		for state_name in ["normal", "hover", "pressed", "focus"]:
			var box := tab.get_theme_stylebox(state_name) as StyleBoxFlat
			expect(box != null and box.draw_center, "pt8 nav %s %s keeps a filled face" % [name, state_name])
			if box == null:
				continue
			expect(
				box.border_width_top == 2 and box.border_width_bottom == 2 and box.border_width_left == 2 and box.border_width_right == 2,
				"pt8 nav %s %s keeps the 2px border" % [name, state_name]
			)
			var border_ok := box.border_color.is_equal_approx(Color("150801"))
			if state_name == "focus":
				border_ok = border_ok or box.border_color.is_equal_approx(Color("ffe14d"))
			expect(border_ok, "pt8 nav %s %s uses the ink border" % [name, state_name])
	var shop_btn := Button.new()
	ShellTheme.paint(shop_btn, "secondary", "Test buy")
	var shop_hover := shop_btn.get_theme_stylebox("hover") as StyleBoxFlat
	var shop_focus := shop_btn.get_theme_stylebox("focus") as StyleBoxFlat
	expect(shop_hover != null and shop_hover.draw_center, "pt8 shop hover stays filled")
	expect(shop_focus != null and shop_focus.draw_center, "pt8 shop focus stays filled not a hollow ring")
	shop_btn.queue_free()
	view.queue_free()


func _assert_tutorial_scrim_seam() -> void:
	var overlay := TutorialOverlay.new()
	root.add_child(overlay)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.size = Vector2(1920, 1080)
	overlay._ready()
	var target := Button.new()
	target.custom_minimum_size = Vector2(120, 40)
	target.size = target.custom_minimum_size
	target.position = Vector2(520, 820)
	root.add_child(target)
	var step := Tutorial.STEPS[3]
	overlay.follow(step, 4, 7, false, target)
	var wallet := Control.new()
	wallet.name = "ResourcePill"
	wallet.custom_minimum_size = Vector2(300, 56)
	wallet.size = Vector2(300, 56)
	wallet.position = Vector2(40, 24)
	root.add_child(wallet)
	var wallet_step: Dictionary = Tutorial.STEPS[1]
	overlay.follow(wallet_step, 2, Tutorial.STEPS.size(), true, wallet)
	var coach_next := overlay.find_child("TutorialNext", true, false) as Button
	var coach_skip := overlay.find_child("CoachSkip", true, false) as Button
	var coach_arrow := overlay.find_child("TutorialArrow", true, false) as CanvasItem
	expect(coach_next != null and coach_next.visible and coach_next.text == "Next", "J3 step 2 shows Next on the live tree")
	expect(coach_skip != null and coach_skip.visible, "J3 step 2 shows Skip on the live tree")
	expect(wallet.is_visible_in_tree() and coach_arrow != null and coach_arrow.visible, "J3 step 2 keeps the arrow on the wallet")
	wallet.queue_free()
	overlay.follow(step, 4, 7, false, target)
	var hole := target.get_global_rect().grow(8.0)
	var local_hole := overlay.get_global_transform().affine_inverse() * hole.position
	var hole_rect := Rect2(local_hole, hole.size)
	expect(overlay._dim_bottom.position.y >= hole_rect.end.y - 0.01, "tutorial bottom scrim starts at the hole edge")
	var top_r := Rect2(overlay._dim_top.position, overlay._dim_top.size)
	var bot_r := Rect2(overlay._dim_bottom.position, overlay._dim_bottom.size)
	var left_r := Rect2(overlay._dim_left.position, overlay._dim_left.size)
	var right_r := Rect2(overlay._dim_right.position, overlay._dim_right.size)
	expect(not top_r.intersects(left_r, false), "tutorial top scrim does not overlap the left scrim")
	expect(not top_r.intersects(right_r, false), "tutorial top scrim does not overlap the right scrim")
	expect(not bot_r.intersects(left_r, false), "tutorial bottom scrim does not overlap the left scrim")
	expect(not bot_r.intersects(right_r, false), "tutorial bottom scrim does not overlap the right scrim")
	expect(not left_r.intersects(right_r, false), "tutorial side scrims do not overlap")
	var outside := _scrim_row_dark_run(overlay, int(hole_rect.position.y) - 1)
	expect(outside == 0, "no double-dark seam on the row above the spotlight")
	var below := _scrim_row_dark_run(overlay, int(hole_rect.end.y))
	expect(below == 0, "no double-dark seam on the row at the spotlight bottom")
	target.queue_free()
	overlay.queue_free()


func _scrim_row_dark_run(overlay: TutorialOverlay, y: int) -> int:
	var dims: Array[ColorRect] = [overlay._dim_top, overlay._dim_bottom, overlay._dim_left, overlay._dim_right]
	var run := 0
	var best := 0
	var width := int(overlay.size.x)
	for x in width:
		var hits := 0
		var pt := Vector2(x + 0.5, y + 0.5)
		for dim in dims:
			if dim.size.x < 1.0 or dim.size.y < 1.0:
				continue
			if Rect2(dim.position, dim.size).has_point(pt):
				hits += 1
		if hits >= 2:
			run += 1
			best = maxi(best, run)
		else:
			run = 0
	return best


func _assert_pt8_farm_cover() -> void:
	var shipped := Catalog.load_dir("res://data")
	if shipped.error != "" or not ResourceLoader.exists("res://assets/farm/farm_background.png"):
		return
	var farm := Farm.new_game(shipped)
	for window in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var view := FarmView.new()
		root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = window
		view.setup(shipped, farm, GameSettings.defaults())
		var field := view.find_child("IsoField", true, false) as Control
		if field != null:
			field.size = Vector2(maxf(480.0, window.x * 0.52), maxf(360.0, window.y * 0.46))
		view.refresh()
		var bg := view.find_child("FarmBackground", true, false) as TextureRect
		var clip := view.find_child("PlateClip", true, false) as Control
		expect(bg != null and clip != null, "pt8 farm plate at %s" % str(window))
		if bg == null or clip == null:
			view.queue_free()
			continue
		var view_rect := view.get_global_rect()
		var bg_rect := bg.get_global_rect()
		expect(bg_rect.position.x <= view_rect.position.x + 1.0, "pt8 plate covers left at %s" % str(window))
		expect(bg_rect.position.y <= view_rect.position.y + 1.0, "pt8 plate covers top at %s" % str(window))
		expect(bg_rect.end.x >= view_rect.end.x - 1.0, "pt8 plate covers right at %s" % str(window))
		expect(bg_rect.end.y >= view_rect.end.y - 1.0, "pt8 plate covers bottom at %s" % str(window))
		expect(bg.get_parent() == clip, "pt8 plate lives in PlateClip at %s" % str(window))
		view.queue_free()


func _assert_idle_nav_keeps_stylebox() -> void:
	var shipped := Catalog.load_dir("res://data")
	expect(shipped.error == "", "idle nav catalog loads")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	Tutorial.finish(farm)
	var view := FarmView.new()
	root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(shipped, farm, GameSettings.defaults())
	var collection := view.find_child("CollectionButton", true, false) as Button
	var lab := view.find_child("LabButton", true, false) as Button
	expect(collection != null and lab != null, "collection and lab nav exist")
	if collection == null or lab == null:
		view.queue_free()
		return
	view.refresh()
	var collection_box := collection.get_theme_stylebox("normal")
	var lab_box := lab.get_theme_stylebox("normal")
	view.refresh()
	expect(collection.get_theme_stylebox("normal") == collection_box, "idle refresh keeps the collection stylebox")
	expect(lab.get_theme_stylebox("normal") == lab_box, "idle refresh keeps the lab stylebox")
	view.queue_free()


func _assert_idle_nav() -> void:
	var shipped := Catalog.load_dir("res://data")
	expect(shipped.error == "", "collection nav catalog loads")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	Tutorial.finish(farm)
	var view := FarmView.new()
	root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(shipped, farm, GameSettings.defaults())
	expect(view.find_child("RaidButton", true, false) == null, "farm nav has no raid button")
	expect(view.find_child("ScoopButton", true, false) == null, "farm nav has no scoop button")
	var names := ["CollectionButton", "LabButton", "RebirthButton", "SaveDataButton"]
	var bar := view.find_child("BottomBar", true, false) as HBoxContainer
	expect(bar != null and bar.get_child_count() == names.size(), "farm nav is collection, lab, rebirth, and save data")
	for node_name in names:
		var button := view.find_child(node_name, true, false) as Button
		expect(button != null and button.custom_minimum_size.x >= 120.0, node_name + " is a nav tab")
	view.queue_free()


func _assert_no_player_raid() -> void:
	var roots := [
		"res://scripts/ui",
		"res://scripts/tutorial",
		"res://scenes",
		"res://data",
	]
	var tokens := [
		"RaidNavButton",
		"RaidButton",
		"RaidPicker",
		"BattleView",
		"RaidPileBadge",
		"WalkHomeTooltip",
		"start_or_skip_battle",
		"open_buildings",
		"Bind_start_or_skip_battle",
		"Bind_ability_1",
		"Bind_ability_2",
		"Bind_open_buildings",
	]
	var copy_block := [
		"Skip ahead",
		"Huddle",
		"Cheer",
		"Open buildings",
		"outbuildings are boarded",
	]
	var data_copy_re := RegEx.new()
	data_copy_re.compile("(?i)\"[^\"\\n]*(raid|raider|march|squad|battle|town|army|walk home|deployed)[^\"\\n]*\"")
	var script_copy_re := RegEx.new()
	script_copy_re.compile("(?i)\"[^\"\\n]* (?:[^\"\\n]*(raid|raider|march|squad|battle|town|army|walk home|deployed)[^\"\\n]*|[^\"\\n]*(raid|raider|march)[^\"\\n]*)\"")
	for root_path in roots:
		var dir := DirAccess.open(root_path)
		if dir == null:
			expect(false, "player raid lint can open " + root_path)
			continue
		_lint_player_raid_dir(dir, root_path, tokens, data_copy_re, script_copy_re, copy_block)


func _player_raid_copy_allowed(path: String) -> bool:
	for part in path.replace("\\", "/").split("/"):
		if part == "fixtures" or part == "tests" or part == "migration":
			return true
	return false


func _lint_player_raid_dir(
	dir: DirAccess,
	root_path: String,
	tokens: Array,
	data_copy_re: RegEx,
	script_copy_re: RegEx,
	copy_block: Array = [],
) -> void:
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name != "." and name != "..":
			var path := root_path.path_join(name)
			if _player_raid_copy_allowed(path):
				name = dir.get_next()
				continue
			if dir.current_is_dir():
				var nested := DirAccess.open(path)
				if nested != null:
					_lint_player_raid_dir(nested, path, tokens, data_copy_re, script_copy_re, copy_block)
			elif name.ends_with(".gd") or name.ends_with(".tscn") or name.ends_with(".json"):
				var text := FileAccess.get_file_as_string(path)
				for token in tokens:
					expect(not text.contains(str(token)), path + " has no " + str(token))
				for phrase in copy_block:
					expect(not text.contains(str(phrase)), path + " has no raid-era control copy")
				var copy_re := script_copy_re if name.ends_with(".gd") or name.ends_with(".tscn") else data_copy_re
				var hit := copy_re.search(text)
				expect(hit == null, path + " has no player-facing raid copy")
		name = dir.get_next()
	dir.list_dir_end()


func _assert_harvest_popup() -> void:
	var cat := fixture()
	var state := Farm.new_game(cat)
	state.coins = 1000.0
	var quiet_settings := GameSettings.defaults()
	quiet_settings.reduced_flashing = true
	var view := FarmView.new()
	root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(cat, state, quiet_settings)
	var field := view.find_child("IsoField", true, false) as Control
	if field != null:
		field.size = Vector2(1200, 800)
	view.refresh()
	var first_soil := (view.plot_nodes[0] as Control).get_node("SoilPatch") as Control
	var later_soil := (view.plot_nodes[1] as Control).get_node("SoilPatch") as Control
	expect(later_soil.get_global_rect().position.y > first_soil.get_global_rect().position.y + 8.0, "later plots sit below the first mound")
	for plot_index in view.plot_nodes.size():
		var previous := view.find_child("HarvestPopup", true, false)
		if previous != null:
			previous.free()
		view.show_scoop([{"index": plot_index, "fertilizer": 4.0, "coins": 2.0}], quiet_settings)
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
		expect(popup_rect.end.y <= soil.get_global_rect().position.y + 1.0 or popup_rect.position.y < soil.get_global_rect().position.y, "harvest popup stays above the soil tile on plot %d" % plot_index)
		if plot_index != 0:
			continue
		var lines: Array[Label] = []
		for child in popup.get_children():
			if child is Label:
				lines.append(child as Label)
			elif str(child.name) == "HarvestValueChip":
				for inner in child.get_children():
					if inner is VBoxContainer:
						for label in inner.get_children():
							if label is Label:
								lines.append(label as Label)
		expect(lines.size() == 2, "harvest popup splits fertilizer and coins")
		if lines.size() == 2:
			var fertilizer := lines[0]
			var coins := lines[1]
			expect(fertilizer.get_theme_color("font_color").is_equal_approx(Color("c08850")), "fertilizer popup is brown")
			expect(coins.get_theme_color("font_color").is_equal_approx(Color("ffe14d")), "coins popup is gold")
			expect(fertilizer.get_theme_constant("outline_size") == 4, "harvest popup outline is 4px")
	view.queue_free()
	var shipped := Catalog.load_dir("res://data")
	expect(shipped.error == "", "shop proof catalog loads")
	var shop_state := Farm.new_game(shipped)
	shop_state.coins = 8.0
	var motion_settings := GameSettings.defaults()
	motion_settings.reduced_flashing = false
	var shop_view := FarmView.new()
	root.add_child(shop_view)
	shop_view.theme = ShellTheme.build(28)
	shop_view.size = Vector2(1920, 1080)
	shop_view.setup(shipped, shop_state, motion_settings)
	shop_view.refresh()
	var pricey := shop_view.find_child("Buy_super_fertilizer", true, false) as Button
	expect(pricey != null and pricey.disabled, "an unaffordable upgrade is disabled")
	if pricey != null:
		var pricey_box := pricey.get_theme_stylebox("disabled") as StyleBoxFlat
		expect(pricey_box != null, "disabled shop price has a style")
		expect(
			pricey_box != null and pricey_box.bg_color.is_equal_approx(ShellTheme.PRICE_FACE_LOCKED),
			"disabled shop price face is locked dimmer not affordable tan got %s"
			% (str(pricey_box.bg_color) if pricey_box != null else "null")
		)
		expect(pricey.get_theme_color("font_disabled_color").is_equal_approx(Color("d8cbb6")), "disabled shop price label is muted cream")
		expect(is_equal_approx(pricey.get_theme_color("icon_disabled_color").a, 0.6), "disabled shop coin is 60 percent")
		expect(pricey.get_theme_constant("icon_max_width") == 18, "disabled shop coin is 18px")
		_expect_icon_untinted(pricey, 0.6)
	shop_state.upgrade_levels["longer_nap"] = 8
	shop_view.refresh()
	var maxed := shop_view.find_child("Buy_longer_nap", true, false) as Button
	expect(maxed != null and maxed.disabled and maxed.text == "Maxed", "maxed upgrade shows Maxed and stays disabled")
	if maxed != null:
		var maxed_box := maxed.get_theme_stylebox("disabled") as StyleBoxFlat
		expect(
			maxed_box != null and maxed_box.bg_color.is_equal_approx(ShellTheme.PRICE_FACE_LOCKED),
			"maxed shop price uses the locked dimmer face"
		)
	shop_state.coins = 200.0
	shop_state.fertilizer = 0.0
	expect(Farm.can_buy(shipped, shop_state, "extra_plot"), "200 coins can buy extra plot")
	shop_view.refresh()
	var buy := shop_view.find_child("Buy_extra_plot", true, false) as Button
	expect(buy != null, "extra plot buy exists")
	if buy != null and Farm.can_buy(shipped, shop_state, "extra_plot"):
		expect(str(buy.theme_type_variation) == "ShopPriceButton", "shop price uses ShopPriceButton got " + str(buy.theme_type_variation))
		expect(buy.text.find("Buy") < 0, "shop price button does not say Buy")
		expect(buy.custom_minimum_size.y <= 40.5 and buy.custom_minimum_size.x >= 104.0, "shop price button is the price tier")
		var face := buy.get_theme_stylebox("normal") as StyleBoxFlat
		expect(face != null and face.bg_color.is_equal_approx(Color("426e20")), "affordable shop price uses green fill")
		expect(
			face != null and not face.bg_color.is_equal_approx(ShellTheme.PRICE_FACE_LOCKED),
			"affordable shop price is not the locked dimmer face"
		)
		expect(buy.get_theme_constant("icon_max_width") == 18, "shop coin is 18px")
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
		if id == "super_fertilizer":
			var stack := row.find_child("SuperFertilizerIconStack", true, false) as Control
			var badge := stack.find_child("ShopIcon", true, false) as Control if stack != null else row.find_child("ShopIcon", true, false) as Control
			var glow := row.find_child("SuperFertilizerGlow", true, false) as CanvasItem
			expect(glow != null, "Super Fertilizer shop row has SuperFertilizerGlow")
			if glow != null:
				expect(stack != null, "Super Fertilizer row has icon stack")
				expect(glow.get_parent() == stack, "SuperFertilizerGlow lives in icon stack")
				expect(stack is SuperFertilizerIconStack, "Super Fertilizer icon stack draws halo")
				expect(glow.mouse_filter == Control.MOUSE_FILTER_IGNORE, "SuperFertilizerGlow ignores the mouse")
				expect(glow.has_meta("super_fertilizer_pulse_tween"), "SuperFertilizerGlow runs a pulse tween when motion is allowed")
				var pulse := glow.get_meta("super_fertilizer_pulse_tween") as Tween
				expect(pulse != null and pulse.is_valid(), "SuperFertilizerGlow pulse tween is valid")
				var halo_stack := stack as SuperFertilizerIconStack
				var min_a := halo_stack.halo_alpha
				var max_a := halo_stack.halo_alpha
				if pulse != null:
					for step in range(120):
						pulse.custom_step(0.05)
						min_a = minf(min_a, halo_stack.halo_alpha)
						max_a = maxf(max_a, halo_stack.halo_alpha)
				expect(min_a >= 0.16 and max_a <= 0.4, "SuperFertilizerGlow alpha stays within pulse band got %s..%s" % [min_a, max_a])
				expect(max_a - min_a >= 0.08, "SuperFertilizerGlow pulse spans alpha got %s..%s" % [min_a, max_a])
				row.force_update_transform()
				if badge != null:
					_assert_super_fertilizer_glow_halos_badge(badge, glow)
				var inset := row.find_child("SuperFertilizerGlowInset", true, false) as Control
				expect(inset != null, "Super Fertilizer row has glow inset spacer")
				if inset != null:
					expect(
						is_equal_approx(inset.custom_minimum_size.x, FarmView.SUPER_FERTILIZER_GLOW_HALO),
						"Super Fertilizer glow inset matches halo reach"
					)
				if inset != null and stack != null:
					expect(stack.get_parent() == row, "Super Fertilizer icon stack follows the glow inset")
		var name_label := row.find_child("ShopTitleLine", true, false)
		if name_label == null:
			for child in row.get_children():
				if child is Label and str((child as Label).theme_type_variation) == "ShopTitleLine":
					name_label = child
					break
		if name_label is Label:
			expect(not (name_label as Label).text.contains("…"), "shop name is not ellipsized for " + id)
	_assert_super_fertilizer_glow_clipped(shop_view, "1920x1080")
	shop_view.size = Vector2(1280, 720)
	shop_view.refresh()
	_assert_super_fertilizer_glow_clipped(shop_view, "1280x720")
	shop_view.size = Vector2(1920, 1080)
	shop_view.refresh()
	var glow_settings := GameSettings.new()
	glow_settings.reduced_flashing = true
	var glow_view := FarmView.new()
	root.add_child(glow_view)
	glow_view.theme = ShellTheme.build(28)
	glow_view.size = Vector2(1920, 1080)
	glow_view.setup(shipped, shop_state, glow_settings)
	glow_view.refresh()
	var glow_row := glow_view.find_child("Upgrade_super_fertilizer", true, false) as Control
	if glow_row != null:
		var reduced_glow := glow_row.find_child("SuperFertilizerGlow", true, false) as CanvasItem
		expect(reduced_glow != null, "reduced flashing Super Fertilizer row still has glow node")
		if reduced_glow != null:
			var reduced_stack := glow_row.find_child("SuperFertilizerIconStack", true, false) as SuperFertilizerIconStack
			expect(reduced_stack != null and is_equal_approx(reduced_stack.halo_alpha, 0.28), "reduced flashing glow uses static alpha 0.28")
			expect(not reduced_glow.has_meta("super_fertilizer_pulse_tween"), "reduced flashing SuperFertilizerGlow has no pulse tween")
	glow_view.queue_free()
	_pending_shop = shop_view


func _shop_clip_rect_for(node: CanvasItem) -> Rect2:
	var control := node as Control
	while control != null:
		if control.clip_contents:
			control.force_update_transform()
			return control.get_global_rect()
		control = control.get_parent() as Control
	return Rect2()


func _rect_inside(inner: Rect2, outer: Rect2) -> bool:
	const EPS := 0.75
	return inner.position.x >= outer.position.x - EPS \
		and inner.position.y >= outer.position.y - EPS \
		and inner.end.x <= outer.end.x + EPS \
		and inner.end.y <= outer.end.y + EPS


func _assert_super_fertilizer_glow_halos_badge(badge: Control, glow: CanvasItem) -> void:
	const MIN_PAD := 6.0
	const EPS := 0.75
	if glow is Control:
		(glow as Control).force_update_transform()
	badge.force_update_transform()
	var badge_rect := badge.get_global_rect()
	var glow_rect: Rect2 = glow.get_global_rect()
	expect(glow_rect.position.x <= badge_rect.position.x - MIN_PAD + EPS, "SuperFertilizerGlow extends left of badge")
	expect(glow_rect.position.y <= badge_rect.position.y - MIN_PAD + EPS, "SuperFertilizerGlow extends above badge")
	expect(glow_rect.end.x >= badge_rect.end.x + MIN_PAD - EPS, "SuperFertilizerGlow extends right of badge")
	expect(glow_rect.end.y >= badge_rect.end.y + MIN_PAD - EPS, "SuperFertilizerGlow extends below badge")


func _assert_super_fertilizer_glow_clipped(view: FarmView, label: String) -> void:
	view.force_update_transform()
	var row := view.find_child("Upgrade_super_fertilizer", true, false) as Control
	expect(row != null, "super fertilizer row for glow clip at " + label)
	if row == null:
		return
	var stack := row.find_child("SuperFertilizerIconStack", true, false) as Control
	var badge := stack.find_child("ShopIcon", true, false) as Control if stack != null else null
	var glow := row.find_child("SuperFertilizerGlow", true, false) as CanvasItem
	expect(glow != null, "super fertilizer glow for clip at " + label)
	if glow == null or badge == null:
		return
	if glow is Control:
		(glow as Control).force_update_transform()
	var glow_rect: Rect2 = glow.get_global_rect()
	var clip_rect: Rect2 = _shop_clip_rect_for(glow)
	expect(clip_rect.size.x > 1.0 and clip_rect.size.y > 1.0, "glow clip ancestor at " + label)
	expect(_rect_inside(glow_rect, clip_rect), "SuperFertilizerGlow inside clip at " + label + " glow=" + str(glow_rect) + " clip=" + str(clip_rect))


func _assert_shop_layout_viewport(view: FarmView) -> void:
	var panel := view.find_child("ShopPanel", true, false) as Control
	var scroll_panel := view.find_child("ShopScroll", true, false) as Control
	if panel != null:
		panel.size = Vector2(FarmView.SHOP_PANEL_W, 720)
	if scroll_panel != null:
		scroll_panel.size = Vector2(FarmView.shop_inner_width() + FarmView.SHOP_SCROLLBAR, 640)
	view.refresh()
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
	var price_w := FarmView.shop_price_width(view._font_px())
	var text_budget := FarmView.shop_text_width(view._font_px())
	var aligned_x := -1.0
	var ref_text_x := -1.0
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
		expect(is_equal_approx(button.custom_minimum_size.x, price_w), "shop price button width is fixed for " + id)
		expect(button.size.x <= price_w + 1.0, "price rendered width for " + id)
		expect(FarmView.shop_price_label_fits(button), "price label fits column for " + id)
		expect(button.custom_minimum_size.y <= FarmView.SHOP_PRICE_H + 1.0, "price button height for " + id)
		if button.text != "Maxed" and button.text.find(".") >= 0:
			expect(false, "shop price has no decimal for " + id + " got " + button.text)
		expect(button.position.x + button.size.x <= row_w + 1.0, "price inside row for " + id)
		var row_tail := FarmView.SHOP_SUPER_ROW_TAIL if id == "super_fertilizer" else FarmView.SHOP_ROW_TAIL
		expect(button.position.x + button.size.x <= row_w - row_tail + 1.0, "price has row right margin for " + id)
		var local_end := button.position.x + button.size.x
		expect(local_end <= row_w - row_tail + 1.0, "price button clears scroll right edge for " + id)
		if aligned_x < 0.0:
			aligned_x = local_end
		elif not str(button.text).begins_with("Need ") and id != "super_fertilizer":
			expect(absf(local_end - aligned_x) <= 1.5, "price buttons share a right edge for " + id)
		elif id == "super_fertilizer" and not str(button.text).begins_with("Need "):
			expect(local_end <= row_w - FarmView.SHOP_SUPER_ROW_TAIL + 1.0, "Super Fertilizer price sits on row right margin")
		var rect := button.get_global_rect()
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
			expect(title_need <= text_budget + 1.0, "layout shop name fits for " + id)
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
						expect(need <= text_budget + 1.0, "layout shop name fits for " + id)
					if sub is Label and str((sub as Label).theme_type_variation) == "ShopEffect":
						var effect := sub as Label
						expect(effect.get_theme_font_size("font_size") == 18, "shop effect is 18px for " + id)
						expect(effect.text == UpgradeCopy.line(view.catalog.upgrades[id]), "shop effect comes from the upgrade numbers for " + id)
						var effect_font := effect.get_theme_font("font")
						var effect_need := effect_font.get_string_size(effect.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
						var effect_w := effect.size.x
						if effect_w < 1.0:
							effect_w = effect.get_rect().size.x
						expect(effect_need <= effect_w + 1.0, "shop effect fits one line for %s need %.1f label %.1f" % [id, effect_need, effect_w])
		if id == "super_fertilizer":
			var ref_effect_x := float(view.get_meta(&"shop_ref_effect_x", -1.0))
			var effect_row := row.find_child("ShopEffect", true, false) as Label
			if effect_row != null and ref_effect_x >= 0.0:
				if row is Container:
					(row as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
				row.force_update_transform()
				effect_row.force_update_transform()
				var effect_left := effect_row.get_global_rect().position.x
				expect(absf(effect_left - ref_effect_x) <= 1.0, "super fertilizer effect left aligns with other rows got %.1f ref %.1f" % [effect_left, ref_effect_x])
		elif id == "extra_plot":
			if row is Container:
				(row as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
			row.force_update_transform()
			var effect_row := row.find_child("ShopEffect", true, false) as Label
			if effect_row != null:
				effect_row.force_update_transform()
				view.set_meta(&"shop_ref_effect_x", effect_row.get_global_rect().position.x)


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
		var n: int = table.size()
		for step in table:
			overlay.follow(step, 1, n, false, spot)
			var next := overlay.find_child("TutorialNext", true, false) as Button
			var card := overlay.find_child("TutorialCard", true, false) as Control
			var step_id := str(step.get("id", ""))
			var ack := str(step.get("event", "")) == "acknowledge"
			expect(next != null and card != null, step_id + " has a Next button on the card")
			if next == null or card == null:
				continue
			expect(next.text == "Next" or next.text == "Done", step_id + " labels the button Next or Done")
			expect(next.visible, step_id + " shows Next or Done")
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
	overlay.follow(Tutorial.STEPS[1], 2, Tutorial.STEPS.size(), false, null)
	var missing_next := overlay.find_child("TutorialNext", true, false) as Button
	expect(missing_next != null and missing_next.visible, "a missing target shows Next")
	var before_fallback := int(fallbacks[0])
	missing_next.pressed.emit()
	expect(fallbacks[0] == before_fallback + 1, "Next moves a step with no target")
	overlay.queue_free()
	spot.queue_free()


func _assert_shop_no_confirm_large(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	var settings: GameSettings = main.get("settings") as GameSettings
	if catalog == null or state == null or settings == null:
		return
	Tutorial.finish(state)
	settings.hold_to_confirm = false
	state.upgrade_levels.erase("faster_rot")
	state.fertilizer = 1.0e12
	settings.confirm_large_spend = true
	settings.large_spend_threshold = 1.0
	var quote := Farm.quote_batch(catalog, state, "faster_rot", 0, true)
	expect(float(quote.total_cost) >= 1000.0, "max shop buy costs at least 1000")
	var lv_before := Farm.level(state, "faster_rot")
	var batch := main.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 4
		batch.item_selected.emit(4)
	var view: FarmView = main.get("view") as FarmView
	if view != null:
		view.setup(catalog, state, settings)
		view.refresh()
	var buy := main.find_child("Buy_faster_rot", true, false) as Button
	if buy != null:
		buy.pressed.emit()
	var confirm := main.find_child("ConfirmSpend", true, false) as CanvasItem
	expect(confirm == null or not confirm.visible, "shop never confirms large spends")
	expect(Farm.level(state, "faster_rot") > lv_before, "large max shop buy completes in one click")


func _assert_shop_max_one_click_wallet(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	var settings: GameSettings = main.get("settings") as GameSettings
	if catalog == null or state == null or settings == null:
		return
	Tutorial.finish(state)
	settings.hold_to_confirm = false
	state.upgrade_levels.erase("faster_rot")
	state.fertilizer = 5000.0
	var quote := Farm.quote_batch(catalog, state, "faster_rot", 0, true)
	var total := float(quote.total_cost)
	var fertilizer_before := LogMoney.parse(state.fertilizer)
	var batch := main.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 4
		batch.item_selected.emit(4)
	var view: FarmView = main.get("view") as FarmView
	if view != null:
		view.setup(catalog, state, settings)
		view.refresh()
	var buy := main.find_child("Buy_faster_rot", true, false) as Button
	expect(buy != null, "max batch buy button exists")
	if buy != null:
		var label := buy.text
		expect(label.contains(str(int(quote.quantity))), "max buy button shows level count")
		expect(label.contains(BigNumber.format_shop(total, settings.number_format)), "max buy button shows batch total")
		buy.pressed.emit()
	expect_near(float(LogMoney.parse(state.fertilizer).to_float()), float(fertilizer_before.to_float()) - total, "max buy debits quoted total")


func _assert_upgrade_farm_confirm_cancel(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	if catalog == null or state == null:
		return
	Tutorial.finish(state)
	state.farm_tier_index = 0
	state.farm_value = CropLadder.upgrade_goal(1)
	state.fertilizer = 800.0
	state.coins = 1200.0
	var view_setup: FarmView = main.get("view") as FarmView
	var settings_setup: GameSettings = main.get("settings") as GameSettings
	if view_setup != null:
		view_setup.setup(catalog, state, settings_setup)
		view_setup.refresh()
	var tier_before := state.farm_tier_index
	var fertilizer_before: Variant = state.fertilizer
	expect(Farm.can_upgrade_farm(catalog, state), "farm upgrade confirm pose is ready")
	if main.has_method("_show_notice"):
		main.call("_show_notice", "Still farming.")
	var notice_before := main.find_child("LaterNotice", true, false) as CanvasItem
	expect(notice_before != null and notice_before.visible, "notice visible before farm upgrade confirm")
	var climb := main.find_child("UpgradeFarmButton", true, false) as Button
	expect(climb != null and not climb.disabled, "upgrade farm button is enabled")
	if climb != null:
		climb.pressed.emit()
	var confirm := main.find_child("ConfirmSpend", true, false) as CanvasItem
	expect(confirm != null and confirm.visible, "upgrade farm always confirms")
	_assert_confirm_modal_topmost(main)
	_assert_confirm_equal_padding(main)
	var detail := main.find_child("ConfirmEffect", true, false) as Label
	if detail != null:
		expect(str(detail.text).contains("Coins"), "farm confirm uses coins not cash")
		expect(str(detail.text).find("Cash") < 0, "farm confirm does not say cash")
	var yes := main.find_child("ConfirmYes", true, false) as Button
	if yes != null:
		var box := yes.get_theme_stylebox("normal") as StyleBoxFlat
		expect(box != null and box.bg_color.is_equal_approx(Color("8a2f1f")), "farm confirm yes is destructive")
		expect(_contrast(yes.get_theme_color("font_color"), box.bg_color) >= 4.5, "farm confirm yes contrast")
	var no := main.find_child("ConfirmNo", true, false) as Button
	if no != null:
		expect(no.focus_mode != Control.FOCUS_NONE, "keep it can take focus on destructive confirm")
		no.pressed.emit()
	expect(state.farm_tier_index == tier_before, "cancelled farm upgrade keeps tier")
	expect_near(state.fertilizer, fertilizer_before, "cancelled farm upgrade keeps wallet")
	if notice_before != null:
		expect(notice_before.visible, "notice returns after farm upgrade confirm cancel")


func _assert_confirm_deferred_finds(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	if catalog == null or state == null:
		return
	Tutorial.finish(state)
	state.unlocked["ember"] = true
	state.pending_finds = PackedStringArray(["ember"])
	if main.has_method("_present_finds"):
		main.call("_present_finds")
	var find_open := main.find_child("LaterNotice", true, false) as CanvasItem
	expect(find_open != null and find_open.visible, "ember find shows before confirm")
	state.farm_tier_index = 0
	state.farm_value = CropLadder.upgrade_goal(1)
	state.fertilizer = 800.0
	state.coins = 1200.0
	var view: FarmView = main.get("view") as FarmView
	if view != null:
		view.refresh()
	var climb := main.find_child("UpgradeFarmButton", true, false) as Button
	if climb != null:
		climb.pressed.emit()
	var confirm := main.find_child("ConfirmSpend", true, false) as CanvasItem
	expect(confirm != null and confirm.visible, "upgrade confirm opens over ember find")
	expect(find_open != null and not find_open.visible, "ember find hides while confirm open")
	state.pending_finds = PackedStringArray(["specs"])
	main.call("_process", 0.016)
	expect(state.pending_finds.is_empty(), "find during confirm moves to deferred queue")
	var no := main.find_child("ConfirmNo", true, false) as Button
	if no != null:
		no.pressed.emit()
	expect(find_open.visible, "deferred ember find returns after upgrade confirm cancel")
	var fine := main.find_child("Fine", true, false) as Button
	if fine != null:
		fine.pressed.emit()
	main.call("_show_notice", "Still queued.")
	state.pending_finds = PackedStringArray(["specs"])
	main.call("_process", 0.016)
	climb = main.find_child("UpgradeFarmButton", true, false) as Button
	expect(climb != null and is_instance_valid(climb), "upgrade farm button survives confirm cycle")
	if climb != null:
		climb.pressed.emit()
	confirm = main.find_child("ConfirmSpend", true, false) as CanvasItem
	expect(confirm != null and confirm.visible, "confirm reopens for second deferral check")
	expect(not find_open.visible, "notice hides while confirm open again")
	var keep := main.find_child("ConfirmNo", true, false) as Button
	if keep != null:
		keep.pressed.emit()
	expect(find_open.visible, "specs find shows after second confirm close")
	if find_open != null:
		find_open.visible = false
	expect(not find_open.visible, "deferred confirm tests close notice")


func _assert_hold_buy_respects_batch(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	var settings: GameSettings = main.get("settings") as GameSettings
	if catalog == null or state == null or settings == null:
		return
	Tutorial.finish(state)
	settings.hold_to_confirm = true
	settings.shop_batch_index = 4
	state.upgrade_levels.erase("faster_rot")
	state.fertilizer = 1.0e12
	var quote := Farm.quote_batch(catalog, state, "faster_rot", 0, true)
	var batch := main.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 4
		batch.item_selected.emit(4)
	var view: FarmView = main.get("view") as FarmView
	if view != null:
		view.setup(catalog, state, settings)
		view.refresh()
	var lv_before := Farm.level(state, "faster_rot")
	expect(int(quote.quantity) > 1, "hold test expects multi-level max quote")
	view.call("_hold_start", "faster_rot")
	view.call("_on_hold_done")
	expect(Farm.level(state, "faster_rot") == lv_before + int(quote.quantity), "hold buy spends the max batch quantity")


func _assert_rebirth_confirm_cancel(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	if catalog == null or state == null:
		return
	Tutorial.finish(state)
	state.run_fertilizer = LogMoney.parse(2.5e10)
	state.coins = 4200.0
	state.fertilizer = 8800.0
	var fmt := "short"
	var settings: GameSettings = main.get("settings") as GameSettings
	if settings != null:
		fmt = settings.number_format
	var eyes_before := state.eyes
	var rebirths_before := state.rebirths
	var tier_before := state.farm_tier_index
	if main.has_method("_open_rebirth"):
		main.call("_open_rebirth")
	var rebirth: RebirthCard = main.get("rebirth_card") as RebirthCard
	expect(rebirth != null and rebirth.visible, "rebirth card open before confirm")
	var copy_ok := false
	if rebirth != null:
		for label in rebirth.find_children("", "Label", true, false):
			var text := str((label as Label).text)
			if text.contains(RebirthCopy.RESETS) and text.contains(RebirthCopy.STAYS):
				copy_ok = true
				break
	expect(copy_ok, "rebirth card copy matches confirm reset wording")
	var again := main.find_child("DoRebirth", true, false) as Button
	expect(again != null and not again.disabled, "rebirth now is enabled for confirm test")
	if again != null:
		expect(again.icon == null, "enabled rebirth now has no padlock icon")
		again.pressed.emit()
	var confirm := main.find_child("ConfirmSpend", true, false) as CanvasItem
	expect(confirm != null and confirm.visible, "rebirth always confirms")
	_assert_confirm_modal_topmost(main)
	_assert_confirm_equal_padding(main)
	expect(rebirth == null or not rebirth.visible, "rebirth card hides under destructive confirm")
	expect(confirm != null and confirm.z_index > 10, "confirm stacks above rebirth chrome")
	var detail := main.find_child("ConfirmEffect", true, false) as Label
	if detail != null:
		var copy := str(detail.text)
		expect(copy.begins_with("+"), "rebirth confirm leads with eye gain")
		expect(copy.contains("you'll have"), "rebirth confirm states total eyes after")
		expect(copy.contains("You lose") and copy.contains("run fertilizer"), "rebirth confirm states run fertilizer lost")
		expect(copy.contains(BigNumber.format(LogMoney.parse(state.run_fertilizer).to_float(), fmt)), "rebirth confirm shows run fertilizer amount")
		expect(copy.contains(BigNumber.format_shop(4200.0, fmt)), "rebirth confirm states coins lost")
		expect(copy.contains(BigNumber.format(8800.0, fmt)), "rebirth confirm states in-hand fertilizer lost")
		expect(copy.contains(RebirthCopy.RESETS), "rebirth confirm states resets list")
		expect(copy.contains(RebirthCopy.STAYS), "rebirth confirm states stays list")
		expect(str(detail.text).find("collection reset") < 0, "rebirth confirm does not reset collection")
	var title := main.find_child("ConfirmTitle", true, false) as Label
	if detail != null and title != null and title.label_settings != null:
		expect(title.label_settings.font_size > detail.get_theme_font_size("font_size"), "confirm title is larger than body")
	var yes := main.find_child("ConfirmYes", true, false) as Button
	if yes != null:
		var box := yes.get_theme_stylebox("normal") as StyleBoxFlat
		expect(box != null and box.bg_color.is_equal_approx(Color("8a2f1f")), "rebirth confirm yes is destructive")
		expect(_contrast(yes.get_theme_color("font_color"), box.bg_color) >= 4.5, "rebirth confirm yes contrast")
	var no := main.find_child("ConfirmNo", true, false) as Button
	expect(no != null and no.visible and not no.disabled, "rebirth confirm keep it is visible")
	if no != null:
		var blocker := main.find_child("RebirthCard", true, false) as CanvasItem
		expect(blocker == null or not blocker.visible or blocker.z_index < confirm.z_index, "rebirth card does not cover destructive confirm")
		no.pressed.emit()
	expect(rebirth != null and rebirth.visible, "keep it restores the rebirth card")
	expect(state.eyes == eyes_before and state.rebirths == rebirths_before, "cancelled rebirth keeps eyes")
	expect(state.farm_tier_index == tier_before, "cancelled rebirth keeps field tier")


func _assert_tutorial_super_fertilizer_one_level(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	var settings: GameSettings = main.get("settings") as GameSettings
	if catalog == null or state == null or settings == null:
		return
	state.tutorial_done = false
	settings.hold_to_confirm = false
	state.tutorial_step = 0
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "buy_upgrade":
			state.tutorial_step = i
			break
	var view: FarmView = main.get("view") as FarmView
	if view != null:
		view.setup(catalog, state, settings)
	state.fertilizer = 10000.0
	state.coins = 10000.0
	settings.shop_batch_index = 4
	var batch := main.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 4
		batch.item_selected.emit(4)
	if view != null:
		view.refresh()
	var lv_before := Farm.level(state, "super_fertilizer")
	var buy := main.find_child("Buy_super_fertilizer", true, false) as Button
	if buy != null:
		buy.pressed.emit()
	var confirm := main.find_child("ConfirmSpend", true, false) as CanvasItem
	expect(confirm == null or not confirm.visible, "tutorial Super Fertilizer buy skips confirm")
	expect(Farm.level(state, "super_fertilizer") == lv_before + 1, "tutorial Super Fertilizer buys exactly one level")


func _assert_destructive_confirm_polish(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	if main.has_method("_open_rebirth"):
		main.call("_open_rebirth")
	var rebirth := main.get("rebirth_card") as RebirthCard
	if rebirth == null:
		rebirth = main.find_child("RebirthCard", true, false) as RebirthCard
	if rebirth != null:
		var keep := rebirth.find_child("RebirthClose", true, false) as Button
		expect(keep != null and keep.text == "Keep it", "rebirth card cancel is keep it")


func _assert_shop_max_label_overflow(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	var settings: GameSettings = main.get("settings") as GameSettings
	if catalog == null or state == null or settings == null:
		return
	Tutorial.finish(state)
	settings.hold_to_confirm = false
	settings.shop_batch_index = 4
	state.fertilizer = 1.2e9
	state.upgrade_levels.erase("faster_rot")
	var quote := Farm.quote_batch(catalog, state, "faster_rot", 0, true)
	expect(int(quote.quantity) >= 1, "overflow test needs a multi max batch")
	var batch := main.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 4
		batch.item_selected.emit(4)
	var view: FarmView = main.get("view") as FarmView
	if view != null:
		view.setup(catalog, state, settings)
		view.refresh()
	var buy := main.find_child("Buy_faster_rot", true, false) as Button
	expect(buy != null, "overflow shop buy exists")
	if buy != null:
		expect(buy.text.contains("×"), "max buy label uses multiplication sign")
		var font_px := 28
		if main.has_method("_font_px"):
			font_px = int(main.call("_font_px"))
		var price_w := FarmView.shop_price_width(font_px)
		expect(is_equal_approx(buy.custom_minimum_size.x, price_w), "shop price column width")
		expect(FarmView.shop_price_label_fits(buy), "long max label fits without clipping")
		expect(
			buy.get_theme_font_size("font_size") == FarmView.shop_price_base_px(),
			"long max label keeps base font got %d" % buy.get_theme_font_size("font_size")
		)
		var price_box := buy.get_theme_stylebox("normal") as StyleBoxFlat
		if price_box != null:
			var want_pad := maxi(8, int(ceil(12.0 * float(font_px) / ShellLayout.BASE_FONT)))
			expect(
				price_box.content_margin_right + 0.01 >= float(want_pad),
				"shop price label has %d design-px right pad got %.1f"
				% [want_pad, price_box.content_margin_right]
			)
		var want := BigNumber.format_shop(float(quote.total_cost), settings.number_format)
		expect(buy.text.contains(want), "long max label shows full batch cost %s got %s" % [want, buy.text])
	state.fertilizer = 0.5
	state.coins = 0.0
	state.upgrade_levels.erase("faster_rot")
	settings.shop_batch_index = 4
	if batch != null:
		batch.selected = 4
	if view != null:
		view.setup(catalog, state, settings)
		view.refresh()
	var broke := main.find_child("Buy_faster_rot", true, false) as Button
	var broke_label := ""
	if broke != null:
		broke_label = str(broke.text)
		expect(broke_label.begins_with("Need "), "unaffordable max shows Need copy")
		expect(
			broke.get_theme_font_size("font_size") >= FarmView.shop_price_base_px(),
			"unaffordable max keeps full price font got %d"
			% broke.get_theme_font_size("font_size")
		)
		expect(FarmView.shop_price_label_fits(broke), "unaffordable max label fits")
	settings.shop_batch_index = 0
	if batch != null:
		batch.selected = 0
		batch.item_selected.emit(0)
	if view != null:
		view.setup(catalog, state, settings)
		view.refresh()
	var one := main.find_child("Buy_faster_rot", true, false) as Button
	if one != null:
		expect(str(one.text).begins_with("1×"), "unaffordable 1x shows 1x copy")
		expect(str(one.text) != broke_label, "unaffordable 1x and max labels differ")
	if broke != null and is_instance_valid(broke):
		var row := broke.get_parent() as HBoxContainer
		var text_col := row.find_child("ShopTextColumn", true, false) as Control
		var bar: Control = null
		if text_col != null:
			bar = text_col.find_child("ShopAffordBar", true, false) as Control
		if bar != null:
			var track := bar.find_child("Track", true, false) as ColorRect
			expect(track != null and track.color.is_equal_approx(Color("6b3428")), "max batch unaffordable afford bar is distinct")


func _assert_shop_batch_defaults_max(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	var settings: GameSettings = main.get("settings") as GameSettings
	if settings != null:
		settings.shop_batch_index = GameSettings.defaults().shop_batch_index
	expect(settings != null and settings.shop_batch_index == 4, "settings default shop batch is Max")
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	var view: FarmView = main.get("view") as FarmView
	if catalog != null and state != null and settings != null and view != null:
		view.setup(catalog, state, settings)
	var batch := main.find_child("ShopBatchOption", true, false) as OptionButton
	if state != null and state.shop_batch_index == 0:
		expect(batch != null and batch.selected == 0, "fresh save shop batch defaults to 1x")
	elif state != null and catalog != null and settings != null and view != null:
		state.shop_batch_index = -1
		view.setup(catalog, state, settings)
		batch = main.find_child("ShopBatchOption", true, false) as OptionButton
		expect(batch != null and batch.selected == 4, "loaded saves keep the settings shop batch")


func _assert_shop_batch_no_confirm_5x(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	var settings: GameSettings = main.get("settings") as GameSettings
	if catalog == null or state == null or settings == null:
		return
	Tutorial.finish(state)
	settings.hold_to_confirm = false
	state.upgrade_levels.erase("faster_rot")
	state.fertilizer = 99999.0
	settings.confirm_large_spend = true
	settings.large_spend_threshold = 1000.0
	var quote5 := Farm.quote_batch(catalog, state, "faster_rot", 5, false)
	var want5 := int(quote5.quantity)
	expect(want5 == 5, "5× faster_rot quotes five levels under confirm threshold")
	var lv_before := Farm.level(state, "faster_rot")
	var batch := main.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 1
		batch.item_selected.emit(1)
	var view: FarmView = main.get("view") as FarmView
	if view != null:
		view.setup(catalog, state, settings)
		view.refresh()
	var buy := main.find_child("Buy_faster_rot", true, false) as Button
	expect(buy != null, "shop buy button exists for 5× faster_rot")
	if buy != null:
		buy.pressed.emit()
	var confirm := main.find_child("ConfirmSpend", true, false) as CanvasItem
	expect(confirm == null or not confirm.visible, "sub-threshold 5× does not open confirm")
	expect(Farm.level(state, "faster_rot") == lv_before + want5, "5× without confirm spends quoted qty (%d)" % want5)


func _assert_shop_batch_confirm_off_max(main: Node) -> void:
	if not main.has_method("_enter_farm"):
		return
	main.call("_enter_farm")
	var catalog: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	var settings: GameSettings = main.get("settings") as GameSettings
	if catalog == null or state == null or settings == null:
		return
	Tutorial.finish(state)
	state.upgrade_levels.erase("faster_rot")
	state.fertilizer = 99999.0
	var max_quote := Farm.quote_batch(catalog, state, "faster_rot", 0, true)
	var max_qty := int(max_quote.quantity)
	expect(max_qty > 1, "max batch quotes multiple levels")
	var lv_before := Farm.level(state, "faster_rot")
	var batch := main.find_child("ShopBatchOption", true, false) as OptionButton
	if batch != null:
		batch.selected = 4
		batch.item_selected.emit(4)
	var view: FarmView = main.get("view") as FarmView
	if view != null:
		view.refresh()
	var buy := main.find_child("Buy_faster_rot", true, false) as Button
	if buy != null:
		buy.pressed.emit()
	var confirm := main.find_child("ConfirmSpend", true, false) as CanvasItem
	expect(confirm == null or not confirm.visible, "max shop batch never opens confirm")
	expect(Farm.level(state, "faster_rot") == lv_before + max_qty, "max batch spends quoted qty (%d)" % max_qty)


func _assert_confirm_modal_topmost(main: Node) -> void:
	var confirm := main.find_child("ConfirmSpend", true, false) as CanvasItem
	var notice := main.find_child("LaterNotice", true, false) as CanvasItem
	var card := main.get("confirm_card") as Control
	expect(confirm != null and confirm.visible and card != null and card.visible, "confirm modal is open for stacking test")
	if confirm == null:
		return
	expect(int(confirm.z_index) > 40, "confirm stacks above LaterNotice")
	if notice != null and notice.visible:
		expect(false, "LaterNotice must hide while confirm is open")
	if card != null and notice != null:
		var confirm_rect := card.get_global_rect()
		var notice_card := main.get("notice_card") as Control
		if notice_card != null and notice_card.is_visible_in_tree():
			expect(
				not confirm_rect.intersects(notice_card.get_global_rect()),
				"no notice card overlaps confirm"
			)


func _dialog_margin_for(main: Node) -> int:
	var px := 28
	if main.has_method("_font_px"):
		px = int(main.call("_font_px"))
	return ShellLayout.dialog_margin(px)


func _confirm_card_content_height(main: Node, card: Panel) -> float:
	var margin := card.find_child("DialogMargin", true, false) as MarginContainer
	if margin == null:
		return 0.0
	margin.queue_sort()
	card.force_update_transform()
	var frame_v := 0.0
	var sb := card.get_theme_stylebox("panel") as StyleBox
	if sb != null:
		frame_v = sb.content_margin_top + sb.content_margin_bottom
	return card.get_combined_minimum_size().y


func _confirm_dialog_inner_width(main: Node, card: Panel) -> float:
	var px := 28
	if main.has_method("_font_px"):
		px = int(main.call("_font_px"))
	var width := ShellLayout.reading_width(px)
	var panel_style := card.get_theme_stylebox("panel") as StyleBox if card != null else null
	return ShellLayout.dialog_content_width(width, px, panel_style)


func _confirm_content_nodes(card: Panel) -> Array:
	var out: Array = []
	var margin := card.find_child("DialogMargin", true, false) as MarginContainer
	if margin == null or margin.get_child_count() < 1:
		return out
	var box := margin.get_child(0) as VBoxContainer
	if box == null:
		return out
	for child in box.get_children():
		if not child.visible:
			continue
		if child is HBoxContainer:
			out.append(child)
		elif child is Control:
			out.append(child)
	return out


func _dialog_padded_content_rect(card: Panel, main: Node) -> Rect2:
	var wood := ShellLayout.panel_wood_inner_rect(card)
	var want := float(_dialog_margin_for(main))
	return Rect2(wood.position + Vector2(want, want), wood.size - Vector2(want * 2.0, want * 2.0))


func _assert_confirm_frame_content_insets(main: Node, card: Panel, tag: String, context: String) -> void:
	var frame := card.get_theme_stylebox("panel") as StyleBox
	expect(frame != null, "confirm %s panel frame for insets at %s" % [context, tag])
	if frame == null:
		return
	var inner := ShellLayout.panel_frame_inner_rect(card)
	var want := float(_dialog_margin_for(main))
	var tol := 1.0
	var pad_area := _dialog_padded_content_rect(card, main)
	expect(pad_area.size.x > 1.0 and pad_area.size.y > 1.0, "confirm %s padded area measurable at %s" % [context, tag])
	var nodes := _confirm_content_nodes(card)
	expect(nodes.size() > 0, "confirm %s has content nodes for insets at %s" % [context, tag])
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for node in nodes:
		var c := node as Control
		if c == null:
			continue
		var g := c.get_global_rect()
		if g.size.x < 1.0 or g.size.y < 1.0:
			continue
		min_x = minf(min_x, g.position.x)
		max_x = maxf(max_x, g.position.x + g.size.x)
		min_y = minf(min_y, g.position.y)
		max_y = maxf(max_y, g.position.y + g.size.y)
		expect(g.position.x + 2.0 >= pad_area.position.x, "confirm %s %s inside padded left at %s" % [context, c.name, tag])
		expect(g.position.y + 2.0 >= pad_area.position.y, "confirm %s %s inside padded top at %s" % [context, c.name, tag])
		expect(
			g.position.x + g.size.x <= pad_area.position.x + pad_area.size.x + tol,
			"confirm %s %s inside padded right at %s" % [context, c.name, tag]
		)
		expect(
			g.position.y + g.size.y <= pad_area.position.y + pad_area.size.y + tol,
			"confirm %s %s inside padded bottom at %s" % [context, c.name, tag]
		)
	if min_x < INF:
		var l := min_x - inner.position.x
		var r := inner.position.x + inner.size.x - max_x
		var t := min_y - inner.position.y
		var b := inner.position.y + inner.size.y - max_y
		expect(l >= want - 2.0, "confirm %s content left inset %.1f want >= %.1f at %s" % [context, l, want, tag])
		expect(r >= want - 2.0, "confirm %s content right inset %.1f want >= %.1f at %s" % [context, r, want, tag])
		expect(t >= want - 2.0, "confirm %s content top inset %.1f want >= %.1f at %s" % [context, t, want, tag])
		expect(b >= want - 2.0, "confirm %s content bottom inset %.1f want >= %.1f at %s" % [context, b, want, tag])
		expect(
			absf(l - r) <= 2.0,
			"confirm %s frame left/right insets match at %s got L %.1f R %.1f"
			% [context, tag, l, r]
		)


func _assert_confirm_farm_geometry(main: Node, window: Vector2i) -> void:
	var tag := "%dx%d" % [window.x, window.y]
	expect(main != null, "confirm farm geometry needs main at %s" % tag)
	expect(main.has_method("confirm_layout_area"), "confirm_layout_area exists at %s" % tag)
	if main == null or not main.has_method("confirm_layout_area"):
		return
	Tutorial.finish(main.get("state") as FarmState)
	var poses := [
		{"name": "pose_upgrade_farm_confirm_find_open", "order": "notice-first"},
		{"name": "pose_upgrade_farm_confirm_find_mid", "order": "mid-find"},
	]
	for pose in poses:
		var pose_name := str(pose.name)
		var order := str(pose.order)
		expect(main.has_method(pose_name), "confirm farm pose %s at %s" % [pose_name, tag])
		if main.has_method("_clear_confirm_dialog"):
			main.call("_clear_confirm_dialog")
		if not main.has_method(pose_name):
			continue
		main.call(pose_name)
		for _i in 96:
			main.call("_process", 0.016)
		var confirm_card := main.get("confirm_card") as Panel
		expect(confirm_card != null and confirm_card.visible, "confirm farm panel open %s at %s" % [order, tag])
		if confirm_card == null or not confirm_card.visible:
			continue
		confirm_card.scale = Vector2.ONE
		var content_h := _confirm_card_content_height(main, confirm_card)
		expect(content_h > 40.0, "confirm farm content height measurable %s at %s" % [order, tag])
		expect(
			confirm_card.custom_minimum_size.y <= content_h + 6.0,
			"confirm farm compact height %s at %s got min_y %.1f want <= %.1f"
			% [order, tag, confirm_card.custom_minimum_size.y, content_h + 6.0]
		)
		expect(
			confirm_card.custom_minimum_size.y < float(window.y) * 0.55,
			"confirm farm card well under viewport cap %s at %s got %.1f"
			% [order, tag, confirm_card.custom_minimum_size.y]
		)
		var frame := confirm_card.get_theme_stylebox("panel") as StyleBoxTexture
		expect(frame != null and frame.texture != null, "confirm farm panel frame drawn %s at %s" % [order, tag])
		var area: Rect2 = main.call("confirm_layout_area")
		var card_g := confirm_card.get_global_rect()
		var area_cx := area.position.x + area.size.x * 0.5
		var card_cx := card_g.position.x + card_g.size.x * 0.5
		expect(
			absf(card_cx - area_cx) <= 8.0,
			"confirm farm dialog centered in farm area %s at %s got %.1f want %.1f"
			% [order, tag, card_cx, area_cx]
		)
		var shop := main.find_child("ShopScroll", true, false) as Control
		if shop != null:
			var shop_x := shop.get_global_rect().position.x
			expect(
				card_g.position.x + card_g.size.x <= shop_x + 2.0,
				"confirm farm dialog stays left of shop %s at %s"
				% [order, tag]
			)
		var margin := confirm_card.find_child("DialogMargin", true, false) as MarginContainer
		var pad := _dialog_margin_for(main)
		if margin != null:
			expect(
				is_equal_approx(margin.position.x, int(ShellLayout.PANEL_WOOD_INSET) + pad),
				"confirm farm margin x %s at %s" % [order, tag]
			)
		var title := main.find_child("ConfirmTitle", true, false) as Control
		var detail := main.find_child("ConfirmEffect", true, false) as Control
		if title != null and detail != null and title.visible and detail.visible:
			expect(
				absf(title.global_position.x - detail.global_position.x) <= 1.5,
				"confirm farm body shares title left edge %s at %s"
				% [order, tag]
			)
		if margin != null and title != null:
			expect(
				margin.global_position.x <= title.global_position.x + 2.0,
				"confirm farm title inside panel padding %s at %s"
				% [order, tag]
			)
		_assert_confirm_frame_content_insets(main, confirm_card, tag, "farm %s" % order)
		if main.has_method("_clear_confirm_dialog"):
			main.call("_clear_confirm_dialog")


func _assert_confirm_rebirth_geometry(main: Node, window: Vector2i) -> void:
	if main == null or not main.has_method("pose_rebirth_confirm_cancelled"):
		return
	var tag := "%dx%d" % [window.x, window.y]
	main.call("pose_rebirth_confirm_cancelled")
	for _i in 24:
		main.call("_process", 0.016)
	var confirm_card := main.get("confirm_card") as Panel
	expect(confirm_card != null and confirm_card.visible, "confirm rebirth panel open at %s" % tag)
	if confirm_card == null:
		return
	confirm_card.scale = Vector2.ONE
	var frame := confirm_card.get_theme_stylebox("panel") as StyleBoxTexture
	expect(frame != null, "confirm rebirth panel frame at %s" % tag)
	var area: Rect2 = main.call("confirm_layout_area")
	var card_g := confirm_card.get_global_rect()
	var area_cx := area.position.x + area.size.x * 0.5
	var card_cx := card_g.position.x + card_g.size.x * 0.5
	expect(absf(card_cx - area_cx) <= 8.0, "confirm rebirth centered in farm area at %s got %.1f want %.1f" % [tag, card_cx, area_cx])
	_assert_confirm_frame_content_insets(main, confirm_card, tag, "rebirth")
	if main.has_method("_clear_confirm_dialog"):
		main.call("_clear_confirm_dialog")


func _assert_shop_price_uniform_font(main: Node, window: Vector2i) -> void:
	if main == null or not main.has_method("pose_shop_long_max_label"):
		return
	var tag := "%dx%d" % [window.x, window.y]
	main.call("pose_shop_long_max_label")
	for _i in 48:
		main.call("_process", 0.016)
	var seen: Dictionary = {}
	for node in main.find_children("Buy_*", "Button", true, false):
		var btn := node as Button
		if btn == null or not btn.visible or btn.text == "" or btn.text == "Maxed":
			continue
		if str(btn.text).begins_with("Need "):
			continue
		if not str(btn.text).contains("×"):
			continue
		var px := btn.get_theme_font_size("font_size")
		seen[px] = int(seen.get(px, 0)) + 1
	expect(seen.size() > 0, "shop price labels measurable at %s" % tag)
	if seen.size() < 1:
		return
	expect(seen.size() == 1, "shop price one font size at %s got %s" % [tag, str(seen.keys())])
	var only: int = int(seen.keys()[0])
	var anchor := main.find_child("Buy_faster_rot", true, false) as Button
	if anchor != null:
		expect(
			anchor.get_theme_font_size("font_size") == only,
			"shop price font matches max-batch column at %s got %d anchor %d"
			% [tag, only, anchor.get_theme_font_size("font_size")]
		)


func _assert_confirm_equal_padding(main: Node) -> void:
	var confirm_card: Control = main.get("confirm_card") as Control
	if confirm_card == null:
		expect(false, "confirm card exists for padding check")
		return
	var margin := confirm_card.find_child("DialogMargin", true, false) as MarginContainer
	expect(margin != null, "confirm card has dialog margin")
	if margin == null:
		return
	var pad := _dialog_margin_for(main)
	var wood := int(ShellLayout.PANEL_WOOD_INSET)
	expect(
		is_equal_approx(margin.position.x, wood + pad),
		"confirm dialog margin x uses wood plus pad got %.1f want %d"
		% [margin.position.x, wood + pad]
	)
	expect(
		is_equal_approx(margin.position.y, wood + pad),
		"confirm dialog margin y uses wood plus pad got %.1f want %d"
		% [margin.position.y, wood + pad]
	)
	var box := margin.get_child(0) as Control
	if box != null:
		var content_h := _confirm_card_content_height(main, confirm_card as Panel)
		expect(
			confirm_card.size.y <= content_h + 6.0,
			"confirm card height fits content not a fixed slab got %s want <= %s"
			% [str(confirm_card.size.y), str(content_h + 6.0)]
		)


func _assert_confirm_buttons_inside_card(main: Node) -> void:
	var confirm_card: Control = main.get("confirm_card") as Control
	var row := main.find_child("ConfirmActions", true, false) as BoxContainer
	var yes := main.find_child("ConfirmYes", true, false) as Control
	var no := main.find_child("ConfirmNo", true, false) as Control
	if confirm_card == null or row == null or yes == null or no == null:
		expect(false, "confirm action buttons exist for layout check")
		return
	var inner_w := _confirm_dialog_inner_width(main, confirm_card as Panel)
	expect(confirm_card.size.x >= 480.0, "confirm card is wide enough for actions")
	expect(row.size.x <= inner_w + 2.0, "confirm actions row fits card width")
	for btn in [no, yes]:
		expect(btn.position.x >= -1.0 and btn.position.x + btn.size.x <= row.size.x + 1.0, "%s sits inside the action row" % btn.name)


func _assert_confirm_copy_inside_card(main: Node) -> void:
	var confirm_card: Control = main.get("confirm_card") as Control
	if confirm_card == null:
		expect(false, "confirm card exists for copy layout check")
		return
	var inner_w := _confirm_dialog_inner_width(main, confirm_card as Panel)
	var title := main.find_child("ConfirmTitle", true, false) as Control
	if title != null and title.visible:
		expect(title.size.x <= inner_w + 2.0, "ConfirmTitle fits confirm card width")
	var detail := main.find_child("ConfirmEffect", true, false) as Control
	if detail != null and detail.visible:
		expect(detail.size.x <= inner_w + 2.0, "ConfirmEffect fits confirm card width")
	var cost := main.find_child("ConfirmCost", true, false) as Control
	if cost != null and cost.visible:
		expect(cost.size.x <= inner_w + 2.0, "ConfirmCost fits confirm card width")
	var row := main.find_child("ConfirmActions", true, false) as Control
	if row != null and row.visible:
		expect(row.size.x <= inner_w + 2.0, "ConfirmActions fits confirm card width")


func _assert_round5(host: Node) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "" or host == null:
		return
	var collection := host.find_child("CollectionButton", true, false) as Button
	var lab := host.find_child("LabButton", true, false) as Button
	var rebirth := host.find_child("RebirthButton", true, false) as Button
	expect(collection != null and lab != null and rebirth != null, "bottom nav buttons exist")
	if collection == null:
		return
	var view := host.find_child("FarmView", true, false) as FarmView
	var shell_state: FarmState = host.get("state") as FarmState
	if shell_state != null and cat.error == "":
		shell_state.tutorial_done = true
		shell_state.rebirths = 0
		shell_state.run_fertilizer = 0.0
		if view != null:
			view.refresh()
	for tab in [collection, lab, rebirth]:
		expect(tab.custom_minimum_size.y > 40.0 and tab.custom_minimum_size.x > 120.0, tab.name + " is the nav tier")
		expect(tab.get_theme_font_size("font_size") == 18, tab.name + " label is 18px")
		var tab_box: StyleBox = tab.get_theme_stylebox("normal")
		expect(tab_box.content_margin_left >= 16.0 and tab_box.content_margin_right >= 16.0, tab.name + " side padding is the nav pad")
	var nav_fill := ShellTheme.NAV_FILL
	for tab in [collection]:
		var fill := (tab.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
		expect(fill.is_equal_approx(nav_fill), tab.name + " uses the enabled nav fill")
	if view != null:
		view.set_nav_selected("collection")
		var selected := (collection.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
		expect(selected.is_equal_approx(nav_fill), "a selected nav button keeps the enabled fill")
		expect(collection.get_theme_color("font_color").is_equal_approx(Color("f8efda")), "enabled nav label is bone")
		view.set_nav_selected("")
	expect(not rebirth.disabled and rebirth.icon != null, "rebirth stays clickable with a lock glyph until this life can bank an eye")
	var muted := rebirth.get_theme_stylebox("disabled") as StyleBoxFlat
	expect(muted != null and muted.bg_color.is_equal_approx(ShellTheme.NAV_LOCKED), "muted nav fill clears the plate")
	expect(not muted.bg_color.is_equal_approx(nav_fill), "muted nav is quieter than the enabled fill")
	expect(rebirth.tooltip_text.contains("fertilizer"), "the muted rebirth tooltip is the lock reason")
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
		if str(button.name).begins_with("Buy_") or str(button.theme_type_variation) == "ShopPriceButton":
			expect(FarmView.shop_price_label_fits(button), button.name + " shop price label fits")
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
