extends RefCounted

class_name SaveGameTests

const SaveGame = preload("res://scripts/economy/save_game.gd")
const SaveCodec = preload("res://scripts/economy/save_codec.gd")
const SaveFlush = preload("res://scripts/economy/save_flush.gd")


static func _tmp_root(tag: String) -> String:
	return "/tmp/spud-save-%s-%d" % [tag, int(Time.get_unix_time_from_system())]


static func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


static func _mini_catalog(host) -> Catalog:
	var cat: Catalog = Catalog.load_dir("res://data")
	host.expect(cat != null, "catalog loads for save tests")
	return cat


static func _sample_state(cat: Catalog) -> FarmState:
	var state := Farm.new_game(cat)
	state.fertilizer = LogMoney.from_number(99.0)
	state.coins = LogMoney.from_number(7.0)
	return state


static func _fertilizer_in_file(path: String) -> float:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return -1.0
	return LogMoney.parse(data.fertilizer).to_float()


static func _test_fresh_install_spudle_save(host) -> void:
	var root := _tmp_root("fresh")
	DirAccess.make_dir_recursive_absolute(root)
	var dest := root.path_join("spudle_save.json")
	var cat := _mini_catalog(host)
	host.expect(not FileAccess.file_exists(dest), "fresh dir has no save yet")
	var state := SaveGame.load_or_new(cat, dest)
	host.expect(state != null, "fresh install returns new farm")
	host.expect(SaveGame.write(state, dest), "fresh install can write")
	host.expect(FileAccess.file_exists(dest), "spudle_save.json exists after write")
	host.expect(not FileAccess.file_exists(root.path_join("save.json")), "no alternate save filename")


static func _test_run_fertilizer_round_trip(host) -> void:
	var root := _tmp_root("run-fertilizer")
	var dest := root.path_join("spudle_save.json")
	var cat := _mini_catalog(host)
	var state := Farm.new_game(cat)
	state.fertilizer = LogMoney.from_number(321.0)
	state.run_fertilizer = LogMoney.from_number(654.0)
	host.expect(SaveGame.write(state, dest), "run fertilizer write")
	var loaded := SaveGame.load_or_new(cat, dest)
	host.expect_near(LogMoney.parse(loaded.fertilizer).to_float(), 321.0, "run fertilizer round trip wallet")
	host.expect_near(LogMoney.parse(loaded.run_fertilizer).to_float(), 654.0, "run fertilizer round trip meter")


static func _test_default_path_save_round_trip(host) -> void:
	host.expect(SaveGame.DEFAULT_PATH == "user://spudle_save.json", "default save path is spudle_save.json")
	var root := _tmp_root("roundtrip")
	var dest := root.path_join("spudle_save.json")
	var cat := _mini_catalog(host)
	var state := _sample_state(cat)
	state.fertilizer = LogMoney.from_number(123.0)
	state.coins = LogMoney.from_number(45.0)
	host.expect(SaveGame.write(state, dest), "round trip write")
	var loaded := SaveGame.load_or_new(cat, dest)
	host.expect_near(LogMoney.parse(loaded.fertilizer).to_float(), 123.0, "round trip fertilizer")
	host.expect_near(LogMoney.parse(loaded.coins).to_float(), 45.0, "round trip coins")
	loaded.grown = 9
	host.expect(SaveGame.write(loaded, dest), "restart persistence write")
	var again := SaveGame.load_or_new(cat, dest)
	host.expect(again.grown == 9, "restart persistence reload")


static func _test_bak_rotation_four_tiers(host) -> void:
	var root := _tmp_root("bak4")
	var dest := root.path_join("spudle_save.json")
	var cat := _mini_catalog(host)
	for i in range(4):
		var state := Farm.new_game(cat)
		state.fertilizer = LogMoney.from_number(float(i + 1))
		host.expect(SaveGame.write(state, dest), "tier rotation write %d" % (i + 1))
	host.expect_near(_fertilizer_in_file(dest), 4.0, "primary holds generation 4")
	host.expect_near(_fertilizer_in_file(dest + ".bak"), 3.0, ".bak holds generation 3")
	host.expect_near(_fertilizer_in_file(dest + ".bak.1"), 2.0, ".bak.1 holds generation 2")
	host.expect_near(_fertilizer_in_file(dest + ".bak.2"), 1.0, ".bak.2 holds generation 1")
	var state5 := Farm.new_game(cat)
	state5.fertilizer = LogMoney.from_number(5.0)
	host.expect(SaveGame.write(state5, dest), "fifth write drops oldest backup")
	host.expect_near(_fertilizer_in_file(dest + ".bak.2"), 2.0, "fifth write drops generation 1 from chain")
	host.expect_near(_fertilizer_in_file(dest), 5.0, "primary holds generation 5")
	host.expect_near(_fertilizer_in_file(dest + ".bak"), 4.0, ".bak holds generation 4 before corrupt")
	_write_text(dest, "not-json")
	var loaded := SaveGame.load_or_new(cat, dest)
	host.expect_near(LogMoney.parse(loaded.fertilizer).to_float(), 4.0, "corrupt primary recovers from backup")
	host.expect(SaveGame.last_recovery_path.ends_with(".bak"), "recovery path is .bak")


static func _test_backup_rotation_chain_keeps_last_good(host) -> void:
	var root := _tmp_root("rotate")
	var dest := root.path_join("spudle_save.json")
	var cat := _mini_catalog(host)
	for i in range(3):
		var state := _sample_state(cat)
		state.fertilizer = LogMoney.from_number(float(10 + i * 11))
		host.expect(SaveGame.write(state, dest), "rotation write %d" % i)
	host.expect(FileAccess.file_exists(dest + ".bak"), "newest backup kept after write")
	host.expect(FileAccess.file_exists(dest + ".bak.1"), "middle tier rotated")
	var bak_text := FileAccess.get_file_as_string(dest + ".bak")
	var bak_json = JSON.parse_string(bak_text)
	host.expect(typeof(bak_json) == TYPE_DICTIONARY, "newest .bak is valid JSON")
	if bak_json is Dictionary:
		host.expect_near(LogMoney.parse(bak_json.fertilizer).to_float(), 21.0, "newest .bak holds prior generation")
	_write_text(dest, "not-json")
	var loaded := SaveGame.load_or_new(cat, dest)
	host.expect(loaded != null, "rotation chain recovers after corrupt primary")
	host.expect_near(LogMoney.parse(loaded.fertilizer).to_float(), 21.0, "recovery uses last good .bak")


static func _test_corrupt_main_recovers_from_backup(host) -> void:
	var root := _tmp_root("recover")
	var dest := root.path_join("spudle_save.json")
	var cat := _mini_catalog(host)
	var good := _sample_state(cat)
	host.expect(SaveGame.write(good, dest), "seed good save")
	SaveGame.write(good, dest)
	host.expect(FileAccess.file_exists(dest + ".bak"), "second write keeps a .bak backup")
	_write_text(dest, "not-json")
	var loaded := SaveGame.load_or_new(cat, dest)
	host.expect(loaded != null, "backup recovery returns a state")
	host.expect_near(LogMoney.parse(loaded.fertilizer).to_float(), 99.0, "backup recovery keeps fertilizer")
	host.expect(SaveGame.last_recovery_path.ends_with(".bak"), "recovery path recorded")


static func _test_export_import_round_trip(host) -> void:
	var cat := _mini_catalog(host)
	var state := _sample_state(cat)
	state.grown = 4
	var exported := SaveCodec.export_string(state)
	var imported: Dictionary = SaveCodec.import_string(cat, exported)
	host.expect(bool(imported.ok), "export import accepts valid string")
	var round: FarmState = imported.state
	host.expect(round != null, "import yields state")
	host.expect(round.grown == 4, "round trip keeps grown")


static func _test_bad_import_rejected(host) -> void:
	var cat := _mini_catalog(host)
	var state := _sample_state(cat)
	var exported := SaveCodec.export_string(state)
	var tampered := exported.substr(0, exported.length() - 2) + "ZZ"
	var bad: Dictionary = SaveCodec.import_string(cat, tampered)
	host.expect(not bool(bad.ok), "tampered import fails")
	host.expect(str(bad.error) == SaveCodec.ERR_CHECKSUM, "tampered import names checksum error")
	var nonsense: Dictionary = SaveCodec.import_string(cat, "definitely-not-a-save")
	host.expect(not bool(nonsense.ok), "garbage import fails")


static func _test_migration_from_old_export_string(host) -> void:
	var cat := _mini_catalog(host)
	var fixture := FileAccess.get_file_as_string("res://data/fixtures/save_v2_snapshot.json")
	host.expect(fixture != "", "v2 fixture readable")
	var parsed = JSON.parse_string(fixture)
	host.expect(typeof(parsed) == TYPE_DICTIONARY, "v2 fixture parses")
	var exported := SaveCodec.export_dict(parsed)
	var imported: Dictionary = SaveCodec.import_string(cat, exported)
	host.expect(bool(imported.ok), "old snapshot exports and imports")
	host.expect(imported.state != null, "migrated import state exists")


static func _test_focus_out_debounce_flushes_once(host) -> void:
	var flush := SaveFlush.new()
	flush.arm()
	flush.poll(0.1)
	host.expect(flush.flush_count == 0, "debounce does not flush early")
	flush.poll(0.26)
	host.expect(flush.flush_count == 1, "debounce flushes after quiet window")
	flush.arm()
	flush.poll(0.1)
	flush.arm()
	flush.poll(0.2)
	host.expect(flush.flush_count == 1, "re-arm extends debounce")
	flush.poll(0.2)
	host.expect(flush.flush_count == 2, "debounce eventually flushes re-armed request")


static func _rects_intersect(a: Rect2, b: Rect2) -> bool:
	return a.intersects(b)


static func _test_save_data_clear_of_gear(host) -> void:
	var cat: Catalog = Catalog.load_dir("res://data")
	var state := Farm.new_game(cat)
	var settings := GameSettings.defaults()
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		var view := FarmView.new()
		view.name = "SaveLayoutFarm"
		host.root.add_child(view)
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
		view.size = size
		view.setup(cat, state, settings)
		view.theme = ShellTheme.build(28)
		view.force_update_transform()
		var save_btn := view.find_child("SaveDataButton", true, false) as Control
		var gear := view.find_child("SettingsButton", true, false) as Control
		host.expect(save_btn != null, "save data button exists at %s" % str(size))
		host.expect(gear != null, "gear button exists at %s" % str(size))
		host.expect(
			not _rects_intersect(save_btn.get_global_rect(), gear.get_global_rect()),
			"save data does not overlap gear at %s" % str(size)
		)
		view.queue_free()


static func _test_away_body_cap_line(host) -> void:
	const ShellScript := preload("res://scripts/ui/shell.gd")
	var text: String = ShellScript.away_body_text(
		{
			"applied_seconds": 120.0,
			"capped": true,
			"fertilizer": 3.0,
			"coins": 2.0,
			"cycles": 2,
		},
		"short",
		"Offline gains capped at 2h."
	)
	host.expect(text.begins_with("Offline gains capped at 2h."), "away welcome copy leads with cap line")
	host.expect(text.contains("Fertilizer +"), "away welcome copy keeps reward lines")


static func _test_offline_cap_label_matches_constant(host) -> void:
	var cat := _mini_catalog(host)
	var state := Farm.new_game(cat)
	var expected_hours := Farm.offline_cap(cat, state) / 3600.0
	var label := Farm.offline_cap_label(cat, state)
	host.expect(label.contains("2"), "default away cap label shows 2h base")
	host.expect_near(expected_hours, 2.0, "catalog base_offline_seconds is two hours")
	host.expect(label == "Offline gains capped at 2h.", "welcome copy uses offline_cap helper")


static func _test_import_string_rejects_oversized(host) -> void:
	var cat := _mini_catalog(host)
	var huge := "x".repeat(SaveCodec.MAX_IMPORT_CHARS + 1)
	var bad: Dictionary = SaveCodec.import_string(cat, huge)
	host.expect(not bool(bad.ok), "oversized import string rejected")
	host.expect(str(bad.error) == SaveCodec.ERR_TOO_LARGE, "oversized import names length error")


static func _test_write_rename_fail_restores_primary(host) -> void:
	var root := _tmp_root("rename-fail")
	var dest := root.path_join("save.json")
	var cat := _mini_catalog(host)
	var first := _sample_state(cat)
	first.fertilizer = LogMoney.from_number(11.0)
	host.expect(SaveGame.write(first, dest), "seed primary before rename fail test")
	var prior := FileAccess.get_file_as_string(dest)
	OS.set_environment("SPUD_SAVE_FORCE_RENAME_FAIL", "1")
	var second := _sample_state(cat)
	second.fertilizer = LogMoney.from_number(22.0)
	host.expect(not SaveGame.write(second, dest), "forced rename failure returns false")
	OS.set_environment("SPUD_SAVE_FORCE_RENAME_FAIL", "")
	host.expect(FileAccess.file_exists(dest), "primary restored after rename failure")
	var after := SaveGame.load_or_new(cat, dest)
	host.expect_near(LogMoney.parse(after.fertilizer).to_float(), 11.0, "primary state unchanged after failed write")


static func _spawn_shell_import_fixture(host) -> Node:
	var shell_script: Script = load("res://scripts/ui/shell.gd") as Script
	host.expect(shell_script != null, "shell script loads for import fixture")
	if shell_script == null:
		return null
	var main := Control.new()
	main.set_script(shell_script)
	main.name = "ShellImportFixture"
	host.root.add_child(main)
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "catalog loads for shell import fixture")
	main.set("catalog", cat)
	main.set("state", Farm.new_game(cat))
	var overlay := CanvasLayer.new()
	overlay.name = "Overlay"
	main.add_child(overlay)
	main.call("_build_confirm", overlay)
	main.call("_build_save_transfer", overlay)
	return main


static func _test_save_import_waits_for_confirm(host) -> void:
	var main := _spawn_shell_import_fixture(host)
	if main == null:
		return
	var cat: Catalog = main.get("catalog")
	var live: FarmState = main.get("state")
	var fertilizer_before := LogMoney.parse(live.fertilizer).to_float()
	var field := main.find_child("SaveExportField", true, false) as LineEdit
	host.expect(field != null, "save export field built")
	var incoming := Farm.new_game(cat)
	incoming.fertilizer = LogMoney.from_number(999.0)
	field.text = SaveCodec.export_string(incoming)
	main.call("_on_save_transfer_import")
	host.expect(str(main.get("pending_confirm_action")) == "save_import", "import waits on confirm action")
	host.expect(main.get("_pending_import_state") != null, "import holds pending farm state")
	host.expect_near(LogMoney.parse(live.fertilizer).to_float(), fertilizer_before, "import does not replace live farm before confirm")
	var body := main.find_child("ConfirmTitle", true, false) as Label
	host.expect(body != null and body.text.find("backup") >= 0, "import confirm mentions backup")
	host.expect(main.find_child("ConfirmCard", true, false) != null and main.get("confirm_card").visible, "import confirm card visible")
	main.queue_free()


static func _test_recovery_notice_toast(host) -> void:
	var main := _spawn_shell_import_fixture(host)
	if main == null:
		return
	main.call("_build_notice", main.find_child("Overlay", true, false))
	SaveGame.last_recovery_path = "/tmp/spudle-save-recovery.bak"
	main.call("_show_save_recovery_notice")
	var body: Label = main.get("notice_body")
	host.expect(body != null, "notice body exists")
	host.expect(body.visible, "recovery notice body shown")
	host.expect(body.text == "Your save was restored from a backup.", "recovery toast copy")
	main.queue_free()


static func _test_pending_recovery_notice(host) -> void:
	SaveGame.pending_recovery_notice = false
	var root := _tmp_root("recovery-notice")
	var dest := root.path_join("save.json")
	var cat := _mini_catalog(host)
	var good := _sample_state(cat)
	host.expect(SaveGame.write(good, dest), "seed backup candidate")
	SaveGame.write(good, dest)
	_write_text(dest, "not-json")
	var _loaded := SaveGame.load_or_new(cat, dest)
	host.expect(SaveGame.pending_recovery_notice, "backup recovery sets pending recovery notice")
	host.expect(SaveGame.last_recovery_path.ends_with(".bak"), "backup recovery path set")


static func run_all(host) -> void:
	_test_fresh_install_spudle_save(host)
	_test_default_path_save_round_trip(host)
	_test_run_fertilizer_round_trip(host)
	_test_bak_rotation_four_tiers(host)
	_test_backup_rotation_chain_keeps_last_good(host)
	_test_corrupt_main_recovers_from_backup(host)
	_test_export_import_round_trip(host)
	_test_bad_import_rejected(host)
	_test_migration_from_old_export_string(host)
	_test_focus_out_debounce_flushes_once(host)
	_test_save_data_clear_of_gear(host)
	_test_away_body_cap_line(host)
	_test_offline_cap_label_matches_constant(host)
	_test_import_string_rejects_oversized(host)
	_test_write_rename_fail_restores_primary(host)
	_test_save_import_waits_for_confirm(host)
	_test_recovery_notice_toast(host)
	_test_pending_recovery_notice(host)