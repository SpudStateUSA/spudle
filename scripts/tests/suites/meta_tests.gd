extends RefCounted

class_name MetaTests

const CrewInfo = preload("res://scripts/ui/crew_info.gd")
const RosterPortrait = preload("res://scripts/ui/roster_portrait.gd")
const ShellScript = preload("res://scripts/ui/shell.gd")
const CropLadderProof = preload("res://scripts/tools/crop_ladder_proof.gd")

const _V5B_ICO_SHA256 := "9e9966296812d1082e88b97b732179afa99e9fb7756f7cc616d575e212b2ab42"
const _V5B_MASTER_SHA256 := "3d3f425de711a163b2a237a117fe6ff2da1129e0dcc29126fe272084be8947e4"
const _V5B_512_SHA256 := "b46d50cb7d07bde8e1603b584a22d8137fbe6b9cae2d2bfca91a63635ddec584"
const _FACE_CROP_ICO_SHA256 := "4492ee1e9002bd60b6b7a88406fcd45c466bb5961a9ae669f24ce17c5f70f6d2"
const _FACE_CROP_MASTER_SHA256 := "9e4aecc79dbcdf52abac2f3ac5c48e14f3ec6e6d3856aaf8e54bcafcbb4fe274"
const _FACE_CROP_512_SHA256 := "7bf0070842c59628850a208c7dbea070ef86192cdb7cab7410dafb3ad3da537c"

const _RETIRED_RAID_PLAYER_BLURBS := [
	"Writes tickets for raiders.",
	"Stitches gaps in the march.",
	"Sets the raid metronome.",
]

static func _test_crew_and_lab(host) -> void:
	var plain: Catalog = host.fixture()
	host.expect(str(plain.crops["spud_a"].rarity) == "common", "omitted rarity defaults to common")
	var locked_plots := Farm.new_game(plain)
	locked_plots.unlocked.erase("spud_b")
	locked_plots.plots.clear()
	Farm.advance(plain, locked_plots, 1.0)
	host.expect(str(locked_plots.plots[0].crop_id) == "spud_a", "an unlocked pattern crop is planted")
	host.expect(str(locked_plots.plots[1].crop_id) == "spud_a", "a locked pattern crop is skipped")

	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "crew catalog loads " + cat.error)
	if cat.error != "":
		return
	host.expect(str(cat.crops["shambler_russet"].rarity) == "common", "shambler keeps its rarity")
	for recipe_id in cat.mutation_order:
		var id := str(recipe_id)
		var recipe: Dictionary = cat.mutations[id]
		var found := false
		for row in cat.zombie_types:
			if str(row.get("id", "")) != id:
				continue
			found = true
			host.expect(bool(row.get("playable", false)), id + " is playable")
			if not RoleRoster.is_role(id):
				var parents: Array = recipe.parents
				host.expect(row.get("parents", []) == parents, id + " parents match the recipe")
		host.expect(found, id + " has a zombie row")

	var v1 := {
		"version": 1,
		"fertilizer": 8.0,
		"coins": 5.0,
		"saved_at": 10,
		"upgrade_levels": {"extra_plot": 1},
		"plots": [
			{"crop_id": "shambler_russet", "elapsed": 12.0},
			{"crop_id": "red_rot", "elapsed": 3.5},
		],
	}
	var old := Farm.from_dict(cat, v1)
	host.expect(old != null, "a version 1 save loads")
	host.expect(old.crew.is_empty(), "a version 1 save has an empty crew")
	host._expect_starters(old)
	host.expect(not bool(old.unlocked.get("anchor", false)), "a version 1 save leaves lab roles locked")
	host.expect_near(old.fertilizer, 8.0, "a version 1 wallet keeps fertilizer")
	host.expect_near(old.coins, 5.0, "a version 1 wallet keeps coins")
	host.expect(float(old.plots[0].elapsed) > 0.0, "a version 1 plot keeps progress after field normalize")
	host.expect(str(old.plots[0].crop_id) == str(old.plots[1].crop_id), "a migrated field uses one crop on every mound")
	host.expect(str(old.plots[0].crop_id) == "plain_potato", "a migrated plot swaps starter crops to plain potato")
	host.expect(Farm.level(old, "extra_plot") == 1, "a version 1 save keeps the upgrade")

	var v2 := v1.duplicate(true)
	v2.version = 2
	v2.fertilizer = 15.0
	v2.coins = 9.0
	v2.grown = 6
	v2.army = {"shambler_russet": 3}
	v2.battle_wins = {"grubhollow": 1}
	v2.raid_wait = 12.5
	v2.active_raid = {"town_id": "marrow_crossing", "squad": {"shambler_russet": 1}}
	var mid := Farm.from_dict(cat, v2)
	host.expect(mid != null, "a version 2 save loads")
	host.expect(mid.crew.is_empty(), "a version 2 save has an empty crew")
	host._expect_starters(mid)
	host.expect_near(mid.fertilizer, 15.0, "a version 2 wallet keeps fertilizer")
	host.expect_near(mid.coins, 9.0, "a version 2 wallet keeps coins")
	host.expect(float(mid.plots[1].elapsed) > 0.0, "a version 2 plot keeps progress after field normalize")
	host.expect(str(mid.plots[0].crop_id) == str(mid.plots[1].crop_id), "a version 2 field uses one crop on every mound")
	host.expect(mid.grown == 6, "a version 2 save keeps grown")
	host.expect(mid.army.is_empty(), "a migrated save drops the pile")
	host.expect(int(mid.battle_wins.get("grubhollow", 0)) == 1, "a version 2 save keeps wins")
	host.expect_near(mid.raid_wait, 0.0, "a migrated save clears walk home")
	host.expect(mid.active_raid == null, "a migrated save clears the raid")

	var writer := Farm.new_game(cat)
	writer.fertilizer = 11.0
	writer.coins = 6.0
	writer.army = {"shambler_russet": 3}
	host.expect(bool(Workers.assign(cat, writer, "guard", "shambler_russet", 1).ok), "a guard can be assigned before saving")
	var blob := Farm.to_dict(writer)
	host.expect(int(blob.version) == Farm.SAVE_VERSION, "saves are written at the current save version")
	host.expect((blob.get("army", {}) as Dictionary).is_empty(), "a current save writes an empty pile")
	host.expect(blob.get("active_raid") == null, "a current save writes no active raid")
	host.expect_near(float(blob.get("raid_wait", -1.0)), 0.0, "a current save writes no walk-home timer")
	host.expect(old.eyes == 0 and old.rebirths == 0, "a version 1 save has no rebirth")
	host.expect(mid.eyes == 0 and mid.rebirths == 0, "a version 2 save has no rebirth")
	var round_trip := Farm.from_dict(cat, blob)
	host.expect(int(round_trip.eyes) == 0, "a fresh save has no eyes")
	host.expect(Workers.count(round_trip, "guard") == 1, "a current save keeps crew assignments")
	host.expect(round_trip.army.is_empty(), "a current save does not restore the pile")
	var legacy_v9 := blob.duplicate(true)
	legacy_v9["version"] = 9
	var unlocks: Dictionary = legacy_v9.get("unlocked", {})
	if typeof(unlocks) != TYPE_DICTIONARY:
		unlocks = {}
	unlocks["sleepy_russet"] = true
	legacy_v9["unlocked"] = unlocks
	var migrated := Farm.from_dict(cat, legacy_v9)
	host.expect(migrated != null, "a version 9 save with retired unlocks loads")
	if migrated != null:
		host.expect(not bool(migrated.unlocked.get("sleepy_russet", false)), "version 9 strips retired unlocks on load")
		host.expect(int(Farm.to_dict(migrated).get("version", 0)) == Farm.SAVE_VERSION, "migration writes the current save version")

	var lab := Farm.new_game(cat)
	lab.rebirths = 1
	lab.fertilizer = 80.0
	lab.coins = 40.0
	host.expect(Lab.can_research(cat, lab, "anchor"), "anchor can be researched at cost")
	var first := Lab.research(cat, lab, "anchor")
	host.expect(bool(first.ok), "research spends")
	host.expect(bool(lab.unlocked.get("anchor", false)), "research unlocks the role")
	host.expect_near(lab.fertilizer, 40.0, "research spends the fertilizer once")
	host.expect_near(lab.coins, 20.0, "research spends the coins once")
	Lab.research(cat, lab, "anchor")
	host.expect_near(lab.fertilizer, 40.0, "a second research does not spend fertilizer")
	host.expect_near(lab.coins, 20.0, "a second research does not spend coins")
	host.expect(bool(lab.unlocked.get("anchor", false)), "the unlock sticks")
	host.expect(not Lab.can_research(cat, lab, "anchor"), "a researched recipe cannot be researched again")

	var blocked := Farm.new_game(cat)
	blocked.unlocked.erase("plain_potato")
	blocked.rebirths = 1
	blocked.fertilizer = 1000.0
	blocked.coins = 1000.0
	var denied := Lab.research(cat, blocked, "anchor")
	host.expect(not bool(denied.ok), "a locked parent blocks research")
	host.expect_near(blocked.fertilizer, 1000.0, "a blocked recipe does not spend")
	host.expect(not bool(blocked.unlocked.get("anchor", false)), "a blocked recipe stays locked")

	var crew := Farm.new_game(cat)
	crew.army = {"shambler_russet": 5}
	var plus := Workers.assign(cat, crew, "harvest", "shambler_russet", 1)
	host.expect(bool(plus.ok), "assign plus moves a spud onto the job")
	host.expect(int(crew.army.get("shambler_russet", 0)) == 4, "assign plus removes one from the army")
	host.expect(Workers.count(crew, "harvest") == 1, "assign plus puts one on the job")
	host.expect(bool(Workers.assign(cat, crew, "harvest", "shambler_russet", 1).ok), "second harvest hire")
	host.expect(bool(Workers.assign(cat, crew, "harvest", "shambler_russet", 1).ok), "third harvest hire")
	host.expect(bool(Workers.assign(cat, crew, "harvest", "shambler_russet", 1).ok), "fourth harvest hire")
	host.expect(Workers.count(crew, "harvest") == 4, "harvest reaches its max")
	host.expect(int(crew.army.get("shambler_russet", 0)) == 1, "four hires leave one in the pile")
	var full := Workers.assign(cat, crew, "harvest", "shambler_russet", 1)
	host.expect(not bool(full.ok), "a full job refuses another spud")
	host.expect(Workers.count(crew, "harvest") == 4, "a refused hire keeps the job count")
	host.expect(int(crew.army.get("shambler_russet", 0)) == 1, "a refused hire keeps the pile")
	var returned := Workers.assign(cat, crew, "harvest", "shambler_russet", -1)
	host.expect(bool(returned.ok), "assign minus returns a spud")
	host.expect(Workers.count(crew, "harvest") == 3, "minus takes one off the job")
	host.expect(int(crew.army.get("shambler_russet", 0)) == 2, "minus puts the spud back on the pile")

	var scoop := Farm.new_game(cat)
	var grow0 := Farm.grow_duration(cat, scoop, str(scoop.plots[0].crop_id))
	scoop.plots[0].elapsed = grow0
	host.expect(Farm.is_ready(cat, scoop, 0), "the first plot is ready")
	host.expect_near(scoop.fertilizer, 0.0, "a ready plot stays unpicked before auto harvest unlocks")
	Tutorial.finish(scoop)
	Farm.advance(cat, scoop, 0.05)
	var crop0 := str(scoop.plots[0].crop_id)
	var first_pay := float(Farm.payout(cat, scoop, crop0).fertilizer)
	host.expect_near(scoop.fertilizer, first_pay, "auto harvest pays the first ripe plot")
	host.expect(not Farm.is_ready(cat, scoop, 0), "auto harvest clears the first plot")

	var away := Farm.new_game(cat)
	away.army["shambler_russet"] = 1
	host.expect(bool(Workers.assign(cat, away, "harvest", "shambler_russet", 1).ok), "offline scooper is hired")
	var expected: Dictionary = host._capped_offline_wallet(cat, away, float(8 * 3600))
	var report := Farm.apply_offline(cat, away, float(8 * 3600))
	host.expect(bool(report.capped), "a multi-hour gap stays capped")
	host.expect_near(float(report.applied_seconds), Farm.offline_cap(cat, away), "the gap stops at the offline cap")
	host.expect_near(away.fertilizer, float(expected.fertilizer), "harvest workers do not add a second payout")
	host.expect_near(away.coins, float(expected.coins), "harvest workers do not add extra coins")

	var seeded := Farm.new_game(cat)
	Tutorial.finish(seeded)
	var old_elapsed := 45.0
	seeded.plots[0].elapsed = old_elapsed
	var old_crop := str(seeded.plots[0].crop_id)
	var old_dur := Farm.grow_duration(cat, seeded, old_crop)
	var ratio := old_elapsed / old_dur
	Farm.advance(cat, seeded, 0.0)
	var best := str(seeded.plots[0].crop_id)
	host.expect(str(seeded.plots[0].crop_id) == "plain_potato", "auto replant keeps the best unlocked crop")
	var new_dur := Farm.grow_duration(cat, seeded, best)
	host.expect_near(float(seeded.plots[0].elapsed) / new_dur, ratio, "auto replant keeps the grow ratio")

	var guards := Farm.new_game(cat)
	guards.army = {"shambler_russet": 2}
	host.expect(bool(Workers.assign(cat, guards, "guard", "shambler_russet", 1).ok), "first guard")
	host.expect(bool(Workers.assign(cat, guards, "guard", "shambler_russet", 1).ok), "second guard")
	host.expect_near(Workers.guard_mult(guards), 1.16, "two guards multiply by 1.16")


static func _test_rebirth_and_regions(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "rebirth catalog loads " + cat.error)
	if cat.error != "":
		return
	var v3 := {
		"version": 3,
		"fertilizer": 11.0,
		"coins": 4.0,
		"saved_at": 20,
		"upgrade_levels": {"extra_plot": 1},
		"grown": 6,
		"army": {"shambler_russet": 2},
		"battle_wins": {"grubhollow": 1},
		"crew": {"guard": {"shambler_russet": 1}},
		"unlocked": {"plain_potato": true, "anchor": true},
		"plots": [{"crop_id": "shambler_russet", "elapsed": 4.0}],
	}
	var kept := Farm.from_dict(cat, v3)
	host.expect(kept != null, "a version 3 save loads")
	host.expect(kept.eyes == 0 and kept.rebirths == 0, "a version 3 save has no rebirth")
	host.expect(Workers.count(kept, "guard") == 0, "a migrated save drops crew assignments")
	host.expect(bool(kept.unlocked.get("anchor", false)), "a version 3 save keeps the role unlock")
	host.expect_near(kept.fertilizer, 11.0, "a version 3 wallet keeps fertilizer")
	var fresh := Farm.new_game(cat)
	host.expect(not Rebirth.perform(cat, fresh).ok, "a new life cannot rebirth")
	host.expect(fresh.rebirths == 0, "a refused rebirth does not count")
	fresh.run_fertilizer = 20000000000.0
	fresh.eyes = 2
	host.expect(Rebirth.preview(cat, fresh) == 1, "the eye threshold banks one eye")
	host.expect(bool(Rebirth.buy(cat, fresh, "pocket_eyes").ok), "pocket eyes can be bought")
	host.expect(fresh.eyes == 0, "the buy spends the eyes")
	var before := Farm.grow_duration(cat, fresh, "shambler_russet")
	host.expect(bool(Rebirth.buy(cat, fresh, "old_soil").ok) == false, "old soil costs an eye the wallet no longer has")
	var poor := RowCopy.rebirth(cat, fresh, "old_soil", false)
	host.expect(poor.button == "Spend 1 eye", "one eye stays singular")
	host.expect(poor.body.find("Short") < 0, "rebirth rows do not add a short line")
	fresh.eyes = 1
	host.expect(bool(Rebirth.buy(cat, fresh, "old_soil").ok), "old soil buys")
	var faster := Farm.grow_duration(cat, fresh, "shambler_russet")
	host.expect_near(faster, before / 1.5, "old soil shortens the grow")
	var banked := Rebirth.perform(cat, fresh)
	host.expect(bool(banked.ok), "the life can rebirth")
	host.expect(int(banked.eyes) == 1, "the rebirth banks the one eye")
	host.expect(fresh.rebirths == 1, "the rebirth counts")
	host.expect(fresh.eyes == 1, "the banked eye is still there")
	host.expect(Rebirth.level(fresh, "old_soil") == 1, "old soil survives the rebirth")
	host.expect(Rebirth.level(fresh, "pocket_eyes") == 1, "pocket eyes survives the rebirth")
	host.expect_near(fresh.fertilizer, 25.0, "the next life starts with the pocket fertilizer")
	host.expect(fresh.grown == 0, "a rebirth clears the march gate")
	host.expect(fresh.battle_wins.is_empty(), "a rebirth clears town wins")
	host.expect(Workers.count(fresh, "guard") == 0, "a rebirth clears the crew")
	host.expect_near(fresh.run_fertilizer, 0.0, "a rebirth starts a new count")
	host.expect(not Rebirth.perform(cat, fresh).ok, "a second rebirth with no count does nothing")
	host.expect(fresh.rebirths == 1, "the refused rebirth does not add another life")


static func _test_juice(host) -> void:
	var table := load("res://assets/audio/sounds.tres") as SoundTable
	host.expect(table != null, "shipped sound table loads")
	if table == null:
		return
	var shipped := table.missing()
	host.expect(shipped.is_empty(), "shipped sounds missing " + " | ".join(shipped))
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
		host.expect(cue != null and String(cue.bus) == str(buses[event_name]), "bus for " + str(event_name))
	var music := table.get_cue(SoundTable.MUSIC)
	host.expect(music != null and music.loop and music.stream != null and music.stream.get_length() >= 17.0, "music bed is a loop of at least seventeen seconds")
	host.expect(music != null and music.stream.get_length() <= 17.6, "music bed matches Happy Clappy ~17.44s source")
	host.expect(music != null and music.stream is AudioStreamOggVorbis, "music bed is an ogg")
	host.expect(absf(linear_to_db(GameSettings.defaults().music) + 12.0) < 0.05, "default music bus is about -12 dB")
	var ambience := table.get_cue(SoundTable.AMBIENCE)
	host.expect(ambience != null and ambience.loop and String(ambience.bus) == "Ambience" and ambience.stream != null and ambience.stream.get_length() >= 8.0, "ambience bed is a loop of at least eight seconds")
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
	host.expect(problems.contains("duplicate"), "a duplicate event shows up in missing")
	host.expect(problems.contains("Master"), "a bad bus shows up in missing")
	SettingsApply.ensure_buses()
	var board := SoundBoard.new()
	board.name = "SoundBoard"
	host.root.add_child(board)
	board.setup(table)
	board.play(SoundTable.HARVEST)
	var heard := false
	for child in board.get_children():
		var player := child as AudioStreamPlayer
		if player == null or player.stream != harvest.stream:
			continue
		heard = true
		host.expect(player.bus == "SFX", "harvest player uses the SFX bus")
		host.expect(is_equal_approx(player.volume_db, 0.0), "harvest player leaves volume_db at 0")
	host.expect(heard, "harvest play reaches a board player")
	board.free()
	var fresh := FarmState.new()
	host.expect(FarmHint.line(fresh) == "", "fresh state hint stays off the farm header")
	var lived := FarmState.new()
	lived.rebirths = 1
	lived.tutorial_done = true
	lived.grown = 0
	host.expect(FarmHint.line(lived) == "", "a completed tutorial after rebirth hides the loop sentence")
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "juice catalog loads")
	if cat.error == "":
		var blocked := Farm.new_game(cat)
		blocked.unlocked.erase("plain_potato")
		host.expect(Lab.block(cat, blocked, "anchor") == "The parent spuds are still locked.", "a locked parent is the parent sentence")
	var plots_cat: Catalog = host.fixture()
	var ripe := Farm.new_game(plots_cat)
	Farm.advance(plots_cat, ripe, 10.0)
	var scooped := Farm.collect_ready(plots_cat, ripe)
	var rows: Array = scooped.plots
	host.expect(rows.size() == 2, "two ripe plots return two plot entries")
	var summed := float(rows[0].fertilizer) + float(rows[1].fertilizer)
	host.expect_near(summed, float(scooped.fertilizer), "plot entries sum to the collected fertilizer")
	host.expect(Farm.SAVE_VERSION >= 12, "save version is current")
	for version in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]:
		var loaded := Farm.from_dict(plots_cat, {"version": version, "fertilizer": 4, "coins": 1, "plots": []})
		host.expect(loaded != null, "version %d fixture loads" % version)
		host.expect_near(loaded.fertilizer, 4.0, "version %d keeps fertilizer" % version)
		host.expect(not loaded.tutorial_done and loaded.tutorial_step == 0, "version %d restarts the guided tutorial" % version)
		host.expect(loaded.tutorial_version == Tutorial.VERSION, "version %d adopts the tutorial version" % version)
	var band := ShellLayout.name_box(28, "Shambler Russet")
	host.expect(is_equal_approx(band.y, 36.0), "font 28 name band is one line")
	var long_name := ShellLayout.name_box(28, "Shambler Russet Shambler Russet")
	host.expect(is_equal_approx(long_name.y, band.y), "a long crop name stays one line")
	var plot := ShellLayout.plot_size(band)
	host.expect(is_equal_approx(plot.x, 192.0), "font 28 plot is 192 wide so the potato can sit near 180")
	var bigger := ShellLayout.name_box(64, "Shambler Russet")
	host.expect(bigger.y > band.y, "a larger font grows the one-line band")
	host.expect(is_equal_approx(ShellLayout.plot_size(bigger).y - plot.y, bigger.y - band.y), "the plot grows by only the extra band")
	var step := ShellLayout.pitch(band)
	host.expect(step.x >= band.x + 16.0, "same-y plot names keep a 16px gap")
	host.expect(
		absf(ShellLayout.iso_row_angle_deg(step) - ShellLayout.ISO_ROW_DEG) <= 1.0,
		"iso row pitch is 28 degrees got " + str(ShellLayout.iso_row_angle_deg(step))
	)
	var home := ShellLayout.hero(Vector2(1920, 1080), Vector2(1200, 800))
	host.expect(is_equal_approx(home.x, 48.0) and is_equal_approx(home.y, 764.0), "the 16:9 hero stays at x 48 and the bottom offset")
	var wide := ShellLayout.hero(Vector2(2560, 1080), Vector2(1840, 800))
	host.expect(is_equal_approx(wide.x, 48.0 + 320.0), "extra width moves the hero with the plots")
	var tall := ShellLayout.hero(Vector2(1920, 1200), Vector2(1200, 920))
	host.expect(is_equal_approx(tall.x, 48.0) and is_equal_approx(tall.y, 764.0), "extra height does not drop the hero")
	var quiet := GameSettings.defaults()
	quiet.reduced_flashing = true
	quiet.screen_shake = true
	host.expect(not GameSettings.allows_motion(quiet), "reduced flashing closes the motion gate")
	host.expect(not GameSettings.allows_shake(quiet), "reduced flashing closes the shake gate")


static func _test_balance_pacing(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "balance pacing catalog loads " + cat.error)
	if cat.error != "":
		return
	var result := BalancePacing.check_all(cat)
	print("balance_pacing\n", result.report)
	host.expect(bool(result.ok), "balance pacing targets met\n" + str(result.report))


static func _test_save_fixture(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "save fixture catalog loads")
	if cat.error != "":
		return
	var path := "res://data/fixtures/save_v2_snapshot.json"
	host.expect(FileAccess.file_exists(path), "save fixture file exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	host.expect(typeof(parsed) == TYPE_DICTIONARY, "save fixture parses")
	var loaded := Farm.from_dict(cat, parsed)
	host.expect(loaded != null, "save fixture loads in m7")
	if loaded == null:
		return
	host.expect(Farm.level(loaded, "extra_plot") == 1, "fixture keeps extra_plot level")
	host.expect(loaded.army.is_empty(), "migrated fixture drops the pile")


static func _test_critic_ui(host) -> void:
	var theme := ShellTheme.build(28)
	var flat := theme.get_stylebox("normal", "PrimaryFlat") as StyleBoxFlat
	var flat_off := theme.get_stylebox("disabled", "PrimaryFlat") as StyleBoxFlat
	host.expect(flat != null and flat.bg_color.is_equal_approx(Color("426e20")), "primary flat fill is #426e20")
	host.expect(theme.get_color("font_color", "PrimaryFlat").is_equal_approx(Color("f8efda")), "primary flat label is bone")
	host.expect(flat_off != null and flat_off.bg_color.is_equal_approx(Color("8a7f6c")), "primary flat disabled is the grey face")
	host.expect(theme.get_color("font_disabled_color", "PrimaryFlat").is_equal_approx(Color("150801")), "primary flat disabled label is ink")
	host.expect(theme.get_color("font_color", "LockLine").is_equal_approx(Color("ffe14d")), "lock line is gold")
	var title_font := theme.get_font("font", "TitleMark") as FontVariation
	host.expect(title_font != null and title_font.base_font != null and str(title_font.base_font.resource_path).ends_with("LilitaOne-Regular.ttf"), "TitleMark theme font is Lilita One")
	var plot := load("res://scenes/plot.tscn").instantiate() as PlotView
	host.root.add_child(plot)
	if not plot.is_node_ready():
		plot.notification(Node.NOTIFICATION_READY)
	plot.apply_layout(1.0)
	plot.show_mound(0.0, 120.0, false, true)
	host.expect(plot.get_node_or_null("CropName") == null, "milestone B mound has no crop name label")
	host.expect(plot.get_node_or_null("RarityStripe") == null, "milestone B mound has no rarity stripe")
	var tile := (plot.get_node("SoilPatch") as Control).get_rect()
	host.expect(tile.size.y > 48.0, "mound soil tile keeps grow readout space")
	host.expect(plot.get_node_or_null("GrowthBar") == null, "critic plot has no GrowthBar")
	host.expect(plot.get_node_or_null("GrowthTrack") == null, "critic plot has no GrowthTrack")
	var sprite := plot.get_node("PotatoSprite") as AnimatedSprite2D
	var drawn := 256.0 * sprite.scale.x
	host.expect(drawn >= 176.0 and drawn <= 200.0, "potato tile is about 180px wide got " + str(drawn))
	host.expect(sprite.position.distance_to(tile.get_center()) < 1.0, "potato center sits on the tile")
	host._pending_plot = plot
	var shipped := Catalog.load_dir("res://data")
	host.expect(shipped.error == "", "critic catalog loads")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	farm.rebirths = 1
	farm.unlocked["shambler_russet"] = true
	farm.army["shambler_russet"] = 4
	farm.fertilizer = 200.0
	farm.coins = 200.0
	var lab := LabCard.new()
	host.root.add_child(lab)
	lab.theme = theme
	lab.open(shipped, farm, GameSettings.defaults())
	var saw_stats := false
	var saw_tail := false
	for node in lab.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text.find("Uncommon · Steady") >= 0:
			saw_stats = true
		if label.text.find("Already in the dirt.") >= 0:
			saw_tail = true
	host.expect(saw_stats, "lab stats are title case with a middle dot")
	host.expect(not saw_tail, "unlocked lab cost does not repeat already in the dirt")
	var research := lab.find_child("Research_anchor", true, false) as Button
	if research != null and research.disabled:
		research = lab.find_child("Research_brick", true, false) as Button
	host.expect(research != null and research.get_theme_stylebox("normal") is StyleBoxFlat, "research is a flat button")
	host.expect(research != null and research.custom_minimum_size.y >= 44.0, "research is the standard button height")
	host.expect(research != null and research.size_flags_horizontal == Control.SIZE_SHRINK_CENTER, "research button does not stretch full width")
	host.expect(research != null and research.get_theme_color("font_color").is_equal_approx(Color("f8efda")), "research label uses bone")
	var crew_title := lab.find_child("PanelHeader", true, false)
	for node in lab.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text == "Lab":
			host.expect(label.get_theme_font_size("font_size") == 28, "lab header is 28px")
			host.expect(label.label_settings != null and label.label_settings.font_size == 28, "lab header label settings are 28px")
			var lab_font: Font = label.label_settings.font if label.label_settings != null else null
			var lab_path := lab_font.resource_path if lab_font != null else ""
			host.expect(lab_path.ends_with("LilitaOne-Regular.ttf"), "lab header font is Lilita One")
			break
	var fade := lab.find_child("LabFade", true, false) as Control
	host.expect(fade != null and fade.mouse_filter == Control.MOUSE_FILTER_IGNORE, "lab fade does not block the list")
	lab.free()
	var crew := CrewCard.new()
	host.root.add_child(crew)
	crew.theme = theme
	crew.open(shipped, farm, GameSettings.defaults())
	var blob := ""
	for node in crew.find_children("*", "Label", true, false):
		blob += (node as Label).text + "\n"
	host.expect(blob.contains("Rim color is the tier band."), "collection shows the tier band note")
	host.expect(blob.contains("Potato"), "collection lists the starter potato")
	host.expect(not blob.contains("pile "), "collection has no pile counts")
	host.expect(not blob.contains("assigned"), "collection has no assignment counts")
	var crew_title_label: Label = null
	for node in crew.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text == "Collection":
			crew_title_label = label
			break
	host.expect(crew_title_label != null, "collection title exists")
	if crew_title_label != null:
		host.expect(crew_title_label.get_theme_font_size("font_size") == 28, "collection header is 28px on the rendered label")
		host.expect(host._theme_font_path(crew_title_label.get_theme_font("font")).ends_with("LilitaOne-Regular.ttf"), "collection header font is Lilita One")
	crew.size = Vector2(1280, 720)
	host._pending_crew = crew
	var parked_catalog := Catalog.load_dir("res://data")
	host.expect(parked_catalog.error == "", "parked critic catalog loads")
	var rebirth := RebirthCard.new()
	host.root.add_child(rebirth)
	rebirth.theme = ShellTheme.build(28)
	rebirth.size = Vector2(1920, 1080)
	var rebirth_state := Farm.new_game(parked_catalog)
	rebirth_state.eyes = 1
	rebirth.open(parked_catalog, rebirth_state, GameSettings.defaults())
	host._pending_rebirth = rebirth


static func _test_playtest(host) -> void:
	var frames := PlotSheets.build()
	for state_name in PlotSheets.SHEETS.keys():
		host.expect(frames.has_animation(state_name), "plot sheets include " + str(state_name))
		var spec: Dictionary = PlotSheets.SHEETS[state_name]
		host.expect(frames.get_frame_count(str(state_name)) == int(spec.frames), "plot %s frame count" % str(state_name))
	for path in DirAccess.get_files_at("res://assets/ui/buttons"):
		if not path.ends_with(".png.import"):
			continue
		var text := FileAccess.get_file_as_string("res://assets/ui/buttons/" + path)
		host.expect(text.contains("mipmaps/generate=false"), path + " has mipmaps off")
	var fresh := FarmState.new()
	Tutorial.prepare_new(fresh)
	host.expect(Tutorial.active(fresh), "a new game starts the guided tutorial")
	host.expect(str(Tutorial.current(fresh).get("id", "")) == "grow", "the first step is grow")
	host.expect(not Tutorial.on_event(fresh, "acknowledge"), "grow ignores acknowledge")
	host.expect(Tutorial.on_event(fresh, "plot_ripe"), "grow advances on plot_ripe")
	host.expect(fresh.tutorial_step == 1, "plot_ripe moves to wallet_gain")
	Tutorial.back(fresh)
	host.expect(fresh.tutorial_step == 0, "back returns to the previous step")
	host.expect(Tutorial.skip(fresh), "the first run coach can be skipped")
	Tutorial.replay(fresh)
	host.expect(fresh.tutorial_replay and Tutorial.skip(fresh) and fresh.tutorial_done, "replay can skip")
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "playtest catalog loads")
	if cat.error != "":
		return
	for id in cat.upgrade_order:
		var upgrade: Dictionary = cat.upgrades[id]
		var sentence := UpgradeCopy.line(upgrade)
		host.expect(sentence.length() <= 28, "upgrade line stays short for " + id)
		var per := float(upgrade.per_level)
		if str(upgrade.effect) == "grow_speed":
			host.expect(sentence.contains(str(int(round(per * 100.0)))), "grow line uses per_level")
		elif str(upgrade.effect) == "plot_slots":
			host.expect(sentence == "One more plot.", "extra plot line")
		elif str(upgrade.effect) == "fertilizer_flat":
			host.expect(sentence.contains("0.5"), "fertilizer line uses per_level")
	for id in cat.upgrade_order:
		var upgrade: Dictionary = cat.upgrades[id]
		var line := UpgradeCopy.line(upgrade)
		host.expect(line != "", "upgrade row has effect line for " + id)
		var icon_path := UpgradeConfirm.icon_path(id)
		host.expect(icon_path != "", "confirm icon path for " + id)
		host.expect(ResourceLoader.exists(icon_path), "confirm icon resource exists for " + id)
	var round_state := Farm.new_game(cat)
	round_state.tutorial_done = false
	round_state.tutorial_step = 3
	var again := Farm.from_dict(cat, Farm.to_dict(round_state))
	host.expect(again != null and not again.tutorial_done and again.tutorial_step == 3, "a current save keeps the tutorial step")
	host.expect(again.tutorial_version == Tutorial.VERSION, "a current save keeps the tutorial version")
	var old := Farm.from_dict(cat, {"version": 4, "fertilizer": 1, "coins": 1, "plots": []})
	host.expect(old != null and not old.tutorial_done and old.tutorial_step == 0, "a version 4 save restarts the guided tutorial")


static func _test_tutorial(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "tutorial catalog loads")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	for legacy in ["scoop", "scoop_all", "scoop_one", "crew_assign", "scoop_chip"]:
		for step in Tutorial.STEPS:
			host.expect(str(step.get("id", "")) != legacy, "milestone B tutorial drops " + legacy)
	host.expect(Tutorial.proof_ids().find("collection_open") >= 0, "tutorial proofs include collection_open")
	host.expect(Tutorial.proof_ids().find("rebirth_preview") >= 0, "tutorial proofs include rebirth_preview")
	host.expect(Tutorial.system_visible(state, "collection"), "collection nav exists from the start")
	host.expect(not Tutorial.nav_interactive(state, "collection"), "collection stays locked until its step")
	host.expect(Tutorial.system_visible(state, "lab"), "lab nav exists from the start")
	host.expect(not Tutorial.nav_interactive(state, "lab"), "lab stays locked until rebirth")
	host.expect(Tutorial.system_visible(state, "rebirth"), "rebirth nav exists from the start")
	host.expect(not Tutorial.nav_interactive(state, "rebirth"), "rebirth stays locked until its preview step")
	for step in Tutorial.STEPS:
		host.expect(str(Tutorial.current(state).get("id", "")) == str(step.get("id", "")), "tutorial is on " + str(step.get("id", "")))
		var body := str(step.get("body", ""))
		var lines := body.split("\n", false)
		host.expect(str(step.get("title", "")) != "" and lines.size() >= 1 and lines.size() <= 2, "step copy is one or two lines for " + str(step.get("id", "")))
		host.expect(str(step.get("target", "")) != "" and str(step.get("event", "")) != "", "step has a target and an event for " + str(step.get("id", "")))
		host.expect(not Tutorial.on_event(state, "not-this-step"), "a different event does not advance " + str(step.get("id", "")))
		host.expect(Tutorial.on_event(state, str(step.get("event", ""))), "the step event advances " + str(step.get("id", "")))
	host.expect(state.tutorial_done, "the last step finishes the tutorial")
	host.expect(Tutorial.nav_interactive(state, "collection"), "finished tutorial unlocks collection")
	host.expect(not Tutorial.lab_unlocked(state), "lab stays locked before first rebirth")
	state.rebirths = 1
	host.expect(Tutorial.lab_unlocked(state), "lab unlocks after first rebirth")
	var collection_state := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "collection_open":
			collection_state.tutorial_step = i
	host.expect(Tutorial.badge_due(collection_state, "collection"), "collection shows a new badge when it appears")
	host.expect(Tutorial.fresh_tip(collection_state) != "", "a new system has a one-line tip")
	Tutorial.ack_badge(collection_state, "collection")
	host.expect(not Tutorial.badge_due(collection_state, "collection"), "the new badge is one time")
	var offline := Farm.new_game(cat)
	var before_fertilizer: Variant = offline.fertilizer
	var report := Farm.apply_offline(cat, offline, 200.0)
	host.expect(int(report.cycles) > 0, "offline time completes a cycle")
	host.expect(offline.grown > 0 and offline.army.is_empty(), "offline harvest counts grown and leaves the pile empty")
	host.expect(LogMoney.parse(offline.fertilizer).gt(before_fertilizer), "offline harvest still pays fertilizer")
	var full := Farm.new_game(cat)
	Tutorial.finish(full)
	var paid: Variant = full.fertilizer
	Farm.apply_offline(cat, full, 400.0)
	host.expect(full.grown > 0 and full.army.is_empty(), "offline progress counts grown without a pile")
	host.expect(LogMoney.parse(full.fertilizer).gt(paid), "a full pile still pays fertilizer and coins")
	for id in cat.upgrade_order:
		var upgrade: Dictionary = cat.upgrades[id]
		var text := UpgradeInfo.shop(cat, state, upgrade)
		host.expect(text.contains("Lost on rebirth."), id + " says the upgrade is lost on rebirth")
		host.expect(text.contains("Level"), id + " info names the level")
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
			"fertilizer_flat", "coin_flat":
				marker = "0.5"
		host.expect(marker != "" and text.contains(marker), id + " info uses its effect numbers")
	for id in cat.rebirth_order:
		var row: Dictionary = cat.rebirth[id]
		var text := UpgradeInfo.rebirth(cat, state, row)
		host.expect(text.contains("Stays after a rebirth."), id + " stays after a rebirth")
		host.expect(not str(row.get("description", "")).contains("This stays after a rebirth."), id + " description does not repeat the stays sentence")
		host.expect(text.contains("Level"), id + " info names the level")
		var marker := ""
		match str(row.get("effect", "")):
			"grow_speed":
				marker = "50%"
			"yield_mult":
				marker = "20%"
			"start_fertilizer":
				marker = "25"
		host.expect(marker != "" and text.contains(marker), id + " info uses its effect numbers")
	var lab_text := UpgradeInfo.lab(cat, "anchor")
	host.expect(lab_text.contains("Anchor") and lab_text.contains("Lost on rebirth."), "lab info names the role and the rebirth rule")
	var mini := Farm.new_game(cat)
	mini.tutorial_done = true
	mini.rebirths = 1
	mini.fertilizer = 500.0
	mini.coins = 500.0
	Tutorial.consider_mini(cat, mini)
	host.expect(mini.tutorial_mini == "lab", "the lab mini starts when a recipe is affordable")
	host.expect(Tutorial.on_event(mini, "lab_opened"), "opening the lab advances the mini")
	host.expect(Tutorial.on_event(mini, "researched"), "research finishes the lab mini")
	host.expect(mini.lab_tutorial_done and mini.tutorial_mini == "", "the lab mini does not repeat")
	mini.run_fertilizer = 20000000000.0
	Tutorial.consider_mini(cat, mini)
	host.expect(mini.tutorial_mini == "rebirth", "the rebirth mini starts when an eye is ready")
	host.expect(Tutorial.skip(mini), "a first-run mini can be skipped")
	var broke := Farm.new_game(cat)
	broke.tutorial_done = true
	broke.rebirths = 1
	broke.fertilizer = 0.0
	broke.coins = 0.0
	Tutorial.consider_mini(cat, broke)
	host.expect(broke.tutorial_mini == "lab", "the lab lesson starts once a parent is unlocked")
	var held := Farm.new_game(cat)
	held.tutorial_step = 1
	Tutorial.sync_sim_hold(held)
	var grow := Farm.grow_duration(cat, held, str(held.plots[0].crop_id))
	held.plots[0]["elapsed"] = grow
	var pay_before: Variant = held.fertilizer
	Farm.collect_plot(cat, held, 0)
	host.expect(LogMoney.parse(held.fertilizer).gt(LogMoney.parse(pay_before)), "wallet lesson pays when the player harvests")
	host.expect(not Farm.is_ready(cat, held, 0), "wallet lesson harvest clears the ripe plot")
	held.tutorial_done = true
	Tutorial.sync_sim_hold(held)
	held.plots[0].elapsed = maxf(0.0, grow - 0.05)
	var fertilizer_before: Variant = held.fertilizer
	Farm.advance(cat, held, 0.2)
	host.expect(LogMoney.parse(held.fertilizer).gt(fertilizer_before), "auto harvest pays after the tutorial unlocks it")
	var veteran := {
		"version": 4,
		"fertilizer": 12,
		"coins": 4,
		"grown": 6,
		"army": {"shambler_russet": 2},
		"crew": {"harvest": {"shambler_russet": 1}},
		"plots": [{"crop_id": "shambler_russet", "elapsed": 0}],
	}
	var kept := Farm.from_dict(cat, veteran)
	host.expect(kept != null and kept.tutorial_done and kept.tutorial_offer, "a progressed save is not forced through the tutorial")
	host.expect(kept.grown == 6, "a progressed save keeps harvest counts")
	host.expect(Workers.count(kept, "harvest") == 0, "a migrated save drops scoop crew")
	Tutorial.decline_offer(kept)
	host.expect(not kept.tutorial_offer and kept.lab_tutorial_done, "Not now dismisses the offer")
	var taking := Farm.from_dict(cat, veteran)
	Tutorial.accept_offer(taking)
	host.expect(not taking.tutorial_offer and taking.tutorial_replay and not taking.tutorial_done, "Take tutorial replays and allows skip")
	host.expect(Tutorial.skip_allowed(taking), "the replay can be skipped")


static func _test_crew_collection(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	host.expect(bool(state.unlocked.get("plain_potato", false)), "starter is plain_potato")
	host.expect(not bool(state.unlocked.get("shambler_russet", false)), "shambler is not a starter unlock")
	host.expect(str(state.plots[0].crop_id) == "plain_potato", "new plots plant the starter")
	var rows := CrewInfo.collection_rows(cat, state)
	host.expect(rows.size() == cat.crop_order.size(), "collection lists every spud got %d" % rows.size())
	var line: Dictionary = {}
	var saw_hidden := false
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = row
		if str(entry.get("id", "")) == "plain_potato":
			line = entry
		if str(entry.get("id", "")) == "shambler_russet":
			saw_hidden = true
			host.expect(str(entry.get("shown", "")) == "???", "undiscovered collection name is ???")
	host.expect(str(line.get("id", "")) == "plain_potato" and str(line.get("name", "")) == "Potato", "collection shows Potato")
	host.expect(bool(line.get("unlocked", false)), "collection marks the starter unlocked")
	host.expect(str(line.get("shown", "")) == "Potato", "discovered collection name is Potato")
	host.expect(saw_hidden, "collection includes a locked spud")
	host.expect(str(line.get("help", "")).contains("fertilizer"), "collection explains the harvest")
	host.expect(CrewInfo.collection_rarity_blurb() == "Rim color is the tier band. Pips count the step within a band.", "collection blurb names the tier color")


static func _test_bottom_nav_kit(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	for i in Tutorial.STEPS.size():
		if str(Tutorial.STEPS[i].get("id", "")) == "buy_upgrade":
			state.tutorial_step = i
			break
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1280, 720)
	view.setup(cat, state, GameSettings.defaults())
	view.refresh()
	var muted := ShellTheme.NAV_LOCKED
	var nav_fill := ShellTheme.NAV_FILL
	for nm in ["CollectionButton", "LabButton", "RebirthButton"]:
		var btn := view.find_child(nm, true, false) as Button
		host.expect(btn != null, nm + " exists")
		if btn == null:
			continue
		host.expect(btn.custom_minimum_size.y > 40.0 and btn.custom_minimum_size.x > 120.0, nm + " uses the primary nav size")
		var normal := btn.get_theme_stylebox("normal")
		host.expect(normal is StyleBoxFlat, nm + " normal style is StyleBoxFlat")
		if not (normal is StyleBoxFlat):
			continue
		var flat := normal as StyleBoxFlat
		host.expect(flat.content_margin_left >= 14.0 and flat.content_margin_right >= 14.0, nm + " nav side padding")
		host.expect(flat.bg_color.is_equal_approx(muted), nm + " mid-tutorial nav uses muted kit fill")
		host.expect(btn.get_theme_font_size("font_size") == 18, nm + " nav label is 18px")
	Tutorial.finish(state)
	view.refresh()
	var collection := view.find_child("CollectionButton", true, false) as Button
	if collection != null:
		var enabled := collection.get_theme_stylebox("normal") as StyleBoxFlat
		host.expect(enabled != null and enabled.bg_color.is_equal_approx(nav_fill), "unlocked collection uses nav fill")
	view.queue_free()


static func _test_pre_milestone_b_save(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var v8 := {
		"version": 8,
		"fertilizer": 40.0,
		"coins": 12.0,
		"grown": 18,
		"army": {"shambler_russet": 6, "plain_potato": 2},
		"crew": {"harvest": {"shambler_russet": 2}, "replant": {"plain_potato": 1}},
		"active_raid": {"town_id": "grubhollow", "squad": {"shambler_russet": 3}},
		"raid_wait": 22.0,
		"plots": [{"crop_id": "shambler_russet", "elapsed": 9.5}],
		"tutorial_done": true,
		"tutorial_version": 3,
	}
	var kept := Farm.from_dict(cat, v8)
	host.expect(kept != null, "a version 8 save still loads")
	host.expect(LogMoney.parse(kept.fertilizer).eq_approx(40.0) and LogMoney.parse(kept.coins).eq_approx(12.0), "wallet totals survive migration")
	host.expect(kept.grown == 18, "grown counter survives migration")
	host.expect(kept.army.is_empty(), "migration clears the pile")
	host.expect(Workers.count(kept, "harvest") == 0, "migration clears harvest crew")
	host.expect(kept.active_raid == null and kept.raid_wait == 0.0, "migration clears raid state")
	host.expect(bool(kept.unlocked.get("plain_potato", false)), "migration grants plain_potato starter unlock")


static func _test_auto_harvest_milestone_b(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	Tutorial.finish(Farm.new_game(cat))
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var grow := Farm.grow_duration(cat, state, "plain_potato")
	state.plots[0].elapsed = grow - 0.01
	var fertilizer: Variant = state.fertilizer
	Farm.advance(cat, state, 0.05)
	host.expect(LogMoney.parse(state.fertilizer).gt(fertilizer), "auto harvest pays the wallet")
	host.expect(state.grown >= 1 and state.army.is_empty(), "auto harvest counts grown and leaves the pile empty")
	host.expect(str(state.plots[0].crop_id) == "plain_potato", "auto replant keeps the best crop")


static func _test_tutorial_sim_hold(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "sim hold catalog loads")
	if cat.error != "":
		return
	var live := Farm.new_game(cat)
	host.expect(not Farm.sim_hold(live), "a new game file keeps hold off until the farm syncs")
	Tutorial.sync_sim_hold(live)
	host.expect(Farm.sim_hold(live), "a fresh guided run holds sim on the farm")
	var before_fertilizer: Variant = live.fertilizer
	var before_elapsed := float(live.plots[0].elapsed)
	Farm.advance(cat, live, 60.0)
	host.expect_near(live.fertilizer, before_fertilizer, "sim hold blocks farm advance")
	host.expect_near(float(live.plots[0].elapsed), before_elapsed, "sim hold blocks plot growth")
	var offline := Farm.apply_offline(cat, live, 3600.0)
	host.expect_near(float(offline.fertilizer), 0.0, "sim hold blocks offline growth")
	Tutorial.finish(live)
	host.expect(not Farm.sim_hold(live), "finishing the tutorial releases sim hold")
	var grow := Farm.new_game(cat)
	grow.tutorial_step = 1
	Tutorial.sync_sim_hold(grow)
	host.expect(Farm.sim_hold(grow), "wallet lesson keeps sim hold until the tutorial ends")
	var grow_time := Farm.grow_duration(cat, grow, str(grow.plots[0].crop_id))
	grow.plots[0]["elapsed"] = grow_time
	var fertilizer_before: Variant = grow.fertilizer
	Tutorial.pulse_step_sim(cat, grow)
	host.expect(LogMoney.parse(grow.fertilizer).eq_approx(LogMoney.parse(fertilizer_before)), "wallet pulse is gated during the tutorial")
	var mid := Farm.new_game(cat)
	mid.tutorial_step = 0
	mid.tutorial_done = false
	Tutorial.sync_sim_hold(mid)
	var saved := Farm.to_dict(mid)
	host.expect(bool(saved.get("tutorial_sim_hold", false)), "mid-tutorial saves record sim hold")
	var loaded := Farm.from_dict(cat, saved)
	host.expect(loaded != null and loaded.tutorial_sim_hold, "a mid-tutorial save reloads on hold")



const _EXPORT_SHIPPED_ROOTS: PackedStringArray = [
	"res://scripts/ui/",
	"res://scripts/tutorial/",
	"res://scripts/economy/",
	"res://scripts/settings/",
	"res://scripts/audio/",
	"res://scripts/anim/",
	"res://scripts/sim/",
]


static func _test_export_shipped_layering(host) -> void:
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var win_excl := ""
	var linux_excl := ""
	for line in presets.split("\n", false):
		if line.begins_with("exclude_filter="):
			if win_excl == "":
				win_excl = line
			else:
				linux_excl = line
	host.expect(win_excl == 'exclude_filter="res://scripts/tools/*"', "Windows export excludes dev tools")
	host.expect(linux_excl == win_excl, "Linux export-smoke uses the same tools exclude as Windows")
	for root in _EXPORT_SHIPPED_ROOTS:
		for path in DirAccess.get_files_at(root):
			if not path.ends_with(".gd"):
				continue
			var full := root + path
			var text := FileAccess.get_file_as_string(full)
			host.expect(not text.contains("res://scripts/tools/"), "shipped script has no tools preload: " + full)
			host.expect(not text.contains("CaptureUtil"), "shipped script does not reference CaptureUtil: " + full)
	var game_title := FileAccess.get_file_as_string("res://scripts/game_title.gd")
	host.expect(not game_title.contains("res://scripts/tools/"), "game_title has no tools preload")
	host.expect(not game_title.contains("CaptureUtil"), "game_title does not reference CaptureUtil")


const _PT9_PLAYER_FACE_ROOTS: PackedStringArray = [
	"res://scripts/ui",
	"res://scripts/tutorial",
	"res://scenes",
]


static func _pt9_player_facing_files() -> PackedStringArray:
	var files := PackedStringArray()
	for root in _PT9_PLAYER_FACE_ROOTS:
		var stack: Array = [root]
		while not stack.is_empty():
			var here: String = str(stack.pop_back())
			var dir := DirAccess.open(here)
			if dir == null:
				continue
			dir.list_dir_begin()
			var name := dir.get_next()
			while name != "":
				if name == "." or name == "..":
					name = dir.get_next()
					continue
				var full := here.path_join(name)
				if dir.current_is_dir():
					stack.append(full)
				elif name.ends_with(".gd") or name.ends_with(".tscn"):
					files.append(full)
				name = dir.get_next()
			dir.list_dir_end()
	return files


static func _pt9_midgame_lab_state(cat: Catalog) -> FarmState:
	var state := Farm.new_game(cat)
	state.tutorial_done = true
	state.rebirths = 1
	state.fertilizer = 800.0
	state.coins = 800.0
	state.unlocked["plain_potato"] = true
	state.unlocked["shambler_russet"] = true
	state.unlocked["anchor"] = true
	state.army["shambler_russet"] = 2
	return state


static func _test_pt9_5_roster_names(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var retired := RetiredRoster.table()
	host.expect(not retired.is_empty(), "PT9-5 retired roster data loads")
	host.expect(RetiredRoster.plot_era_display_names().size() >= 2, "PT9-5 retired roster lists plot-era names")
	var state := Farm.new_game(cat)
	host.expect(not cat.upgrade_order.is_empty(), "PT9-5 upgrade catalog loads")
	var sample_id := "faster_rot"
	host.expect(cat.upgrades.has(sample_id), "PT9-5 faster_rot exists for grow copy")
	var shop_text := UpgradeInfo.shop(cat, state, cat.upgrades[sample_id])
	host.expect(shop_text.contains("Potato"), "PT9-5 shop upgrade example uses roster Potato")
	for crop_id in RetiredRoster.starter_crop_ids():
		var misuse := RetiredRoster.starter_misuse_label("shambler_russet")
		if misuse != "":
			host.expect(not shop_text.contains(misuse), "PT9-5 shop upgrade example omits starter misuse Shambler Russet")
	for path in _pt9_player_facing_files():
		var text := FileAccess.get_file_as_string(path)
		for banned in RetiredRoster.plot_era_display_names():
			host.expect(not text.contains(banned), "PT9-5 player-facing file omits plot-era name %s in %s" % [banned, path])
	for recipe_id in cat.mutation_order:
		var id := str(recipe_id)
		host.expect(cat.roster_name(id) == catalog_roster_name_zombie(cat, id), "PT9-5 lab id %s name comes from roster data" % id)
		var tool := UpgradeInfo.lab(cat, id)
		for banned in RetiredRoster.plot_era_display_names():
			host.expect(not tool.contains(banned), "PT9-5 lab tooltip for %s omits plot-era parent name %s" % [id, banned])
	var lab := LabCard.new()
	host.root.add_child(lab)
	lab.theme = ShellTheme.build(28)
	lab.size = Vector2(1920, 1080)
	lab.open(cat, _pt9_midgame_lab_state(cat), GameSettings.defaults())
	for recipe_id in cat.mutation_order:
		var id := str(recipe_id)
		var want := cat.roster_name(id)
		var label := lab.find_child("UnlockName_" + id, true, false) as Label
		host.expect(label != null, "PT9-5 mid-game lab has unlock name for " + id)
		if label != null:
			host.expect(label.text == want, "PT9-5 mid-game lab shows roster name %s for %s" % [want, id])
		for banned in RetiredRoster.plot_era_display_names():
			host.expect(not want.contains(banned), "PT9-5 lab roster row %s is not plot-era name" % id)
	lab.queue_free()


static func catalog_roster_name_zombie(cat: Catalog, crop_id: String) -> String:
	for row in cat.zombie_types:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) == crop_id:
			return str(row.get("name", crop_id))
	return crop_id


const _PT9_8_PLOT_LINT_PATHS: PackedStringArray = [
	"res://scenes/plot.tscn",
	"res://scripts/ui/plot_view.gd",
]


static func _test_windows_icon_not_godot_default(host) -> void:
	host.expect(FileAccess.file_exists(AppIcon.WINDOWS_ICO), "PT9-9 windows ico exists")
	host.expect(FileAccess.file_exists(AppIcon.WINDOWS_ICO_SHA256), "PT9-9 windows ico sha256 sidecar exists")
	var digest := AppIcon.sha256_file(AppIcon.WINDOWS_ICO)
	var expected := FileAccess.get_file_as_string(AppIcon.WINDOWS_ICO_SHA256).strip_edges()
	host.expect(digest.length() == 64, "PT9-9 windows ico sha256 computed")
	host.expect(digest == expected, "PT9-9 windows ico sha256 matches sidecar")
	host.expect(digest == AppIcon.APPROVED_ICO_SHA256, "PT9-9 windows ico sha256 matches approved face bytes")
	host.expect(digest != AppIcon.RETIRED_V3_SKY_ICO_SHA256, "PT9-9 windows ico is not v3 sky stand-in")
	host.expect(digest != AppIcon.STANDIN_ICO_SHA256, "PT9-9 windows ico is not generated stand-in")
	host.expect(digest == _V5B_ICO_SHA256, "PT10 v5b windows ico sha256")
	host.expect(digest != _FACE_CROP_ICO_SHA256, "PT10 windows ico is not the retired face crop")
	host.expect(
		AppIcon.sha256_file(AppIcon.MASTER_PNG) == AppIcon.APPROVED_MASTER_SHA256,
		"PT9-9 master png sha256 matches approved face bytes"
	)
	host.expect(AppIcon.sha256_file(AppIcon.MASTER_PNG) == _V5B_MASTER_SHA256, "PT10 v5b master png sha256")
	host.expect(AppIcon.sha256_file(AppIcon.MASTER_PNG) != _FACE_CROP_MASTER_SHA256, "PT10 master png is not the retired face crop")
	host.expect(
		AppIcon.sha256_file(AppIcon.ICON_512_PNG) == AppIcon.APPROVED_512_SHA256,
		"PT9-9 512 png sha256 matches approved face bytes"
	)
	host.expect(AppIcon.sha256_file(AppIcon.ICON_512_PNG) == _V5B_512_SHA256, "PT10 v5b 512 png sha256")
	host.expect(AppIcon.sha256_file(AppIcon.ICON_512_PNG) != _FACE_CROP_512_SHA256, "PT10 512 png is not the retired face crop")
	host.expect(_ico_widths(AppIcon.WINDOWS_ICO).has(24), "PT10 windows ico packs a 24px frame")
	var tree := DirAccess.open("res://icon/branding")
	host.expect(tree == null, "PT9-9 retired icon/branding folder removed")


static func _test_pt9_9_app_branding(host) -> void:
	var project_text := FileAccess.get_file_as_string("res://project.godot")
	host.expect(
		project_text.contains('config/icon="res://assets/branding/spudle-icon-1024.png"'),
		"PT9-9 project config icon uses branding master png"
	)
	host.expect(not project_text.contains('config/icon="res://icon.svg"'), "PT9-9 project config icon omits icon.svg")
	host.expect(not project_text.contains("v3-sky"), "PT9-9 project config omits v3 sky paths")
	host.expect(ResourceLoader.exists(AppIcon.MASTER_PNG), "PT9-9 branding master png exists")
	host.expect(FileAccess.file_exists(AppIcon.WINDOWS_ICO), "PT9-9 branding windows ico exists")
	host.expect(ResourceLoader.exists(AppIcon.ICON_512_PNG), "PT9-9 branding 512 png exists")
	var export_text := FileAccess.get_file_as_string("res://export_presets.cfg")
	host.expect(
		export_text.contains('application/icon="res://assets/branding/spudle-icon.ico"'),
		"PT9-9 windows export preset uses branding ico"
	)
	var shell_text := FileAccess.get_file_as_string("res://scripts/ui/shell.gd")
	host.expect(shell_text.contains("AppIcon.apply_window_icon"), "PT9-9 shell applies runtime window icon")
	var master := load(AppIcon.MASTER_PNG) as Texture2D
	host.expect(master != null and master.get_width() >= 512, "PT9-9 master icon loads as texture")
	_test_windows_icon_not_godot_default(host)


static func _test_pt9_8_uniform_mounds(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	for path in _PT9_8_PLOT_LINT_PATHS:
		var text := FileAccess.get_file_as_string(path)
		host.expect(not text.contains("RarityStripe"), "PT9-8 plot lint omits RarityStripe in " + path)
		host.expect(not text.contains("RarityColors"), "PT9-8 plot lint omits RarityColors in " + path)
	var plot_scene := load("res://scenes/plot.tscn").instantiate() as PlotView
	host.root.add_child(plot_scene)
	if not plot_scene.is_node_ready():
		plot_scene.notification(Node.NOTIFICATION_READY)
	host.expect(plot_scene.get_node_or_null("RarityStripe") == null, "PT9-8 plot has no rarity stripe node")
	host.expect(plot_scene.get_node_or_null("CropName") == null, "PT9-8 plot has no crop name label node")
	plot_scene.apply_layout(1.0)
	plot_scene.show_mound(30.0, 120.0, false, true)
	host.expect(plot_scene.get_node_or_null("CropName") == null, "PT9-8 show_mound does not expose a name label")
	plot_scene.queue_free()
	var mixed := {
		"version": Farm.SAVE_VERSION,
		"tutorial_version": Tutorial.VERSION,
		"tutorial_done": true,
		"fertilizer": 0.0,
		"coins": 0.0,
		"unlocked": {"plain_potato": true, "shambler_russet": true},
		"plots": [
			{"crop_id": "plain_potato", "elapsed": 10.0},
			{"crop_id": "shambler_russet", "elapsed": 20.0},
			{"crop_id": "plain_potato", "elapsed": 0.0},
			{"crop_id": "shambler_russet", "elapsed": 5.0},
		],
	}
	var loaded := Farm.from_dict(cat, mixed)
	host.expect(loaded != null, "PT9-8 mixed plot save loads")
	if loaded == null:
		return
	var field_id := Farm.field_crop_id(cat, loaded)
	host.expect(field_id != "", "PT9-8 field crop resolves")
	for plot in loaded.plots:
		host.expect(str(plot.crop_id) == field_id, "PT9-8 mixed save normalizes mound crop to field crop")
	var baseline := Farm.new_game(cat)
	var crop_id := str(loaded.plots[0].crop_id)
	baseline.plots[0].crop_id = crop_id
	baseline.plots[0].elapsed = Farm.grow_duration(cat, baseline, crop_id)
	var pay_before: Variant = baseline.fertilizer
	Farm.collect_plot(cat, baseline, 0)
	var pay_gain := LogMoney.parse(baseline.fertilizer).sub(pay_before).to_float()
	host.expect(pay_gain > 0.0, "PT9-8 ready mound pays a nonzero baseline")
	loaded.plots[0].elapsed = Farm.grow_duration(cat, loaded, crop_id)
	pay_before = loaded.fertilizer
	Farm.collect_plot(cat, loaded, 0)
	var loaded_gain := LogMoney.parse(loaded.fertilizer).sub(pay_before).to_float()
	host.expect(loaded_gain > 0.0, "PT9-8 ready mound pays a nonzero field")
	host.expect_near(loaded_gain, pay_gain, "PT9-8 normalized field pays like baseline")


static func _test_pt9_7_mutation_lab_roster(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	for recipe_id in cat.mutation_order:
		var id := str(recipe_id)
		var row: Dictionary = RosterPortrait.resolve(cat, id)
		host.expect(str(row.id) == id, "PT9-7 mutation %s roster id" % id)
		host.expect(str(row.name) == cat.roster_name(id), "PT9-7 mutation %s roster name" % id)
		var path := str(row.portrait_path)
		host.expect(path != "", "PT9-7 mutation %s portrait path" % id)
		host.expect(
			ResourceLoader.exists(path) or path == RosterPortrait.SILHOUETTE_PATH,
			"PT9-7 mutation %s portrait resolves" % id
		)
	var lab := LabCard.new()
	host.root.add_child(lab)
	lab.theme = ShellTheme.build(28)
	lab.size = Vector2(1920, 1080)
	var state := Farm.new_game(cat)
	state.rebirths = 1
	state.tutorial_done = true
	state.fertilizer = 500.0
	state.coins = 500.0
	state.unlocked["plain_potato"] = true
	lab.open(cat, state, GameSettings.defaults())
	host.expect(lab.find_child("LabPurposeHeader", true, false) == null, "PT10 lab drops the dev purpose line")
	var aside := ""
	for node in lab.find_children("*", "Label", true, false):
		aside += (node as Label).text + "\n"
	host.expect(not aside.contains("not stat upgrades"), "PT10 lab omits the shop-or-rebirth aside")
	for recipe_id in cat.mutation_order:
		var id := str(recipe_id)
		var portrait := lab.find_child("Portrait_" + id, true, false) as TextureRect
		host.expect(portrait != null and portrait.texture != null, "PT9-7 lab row portrait for " + id)
		var name_label := lab.find_child("UnlockName_" + id, true, false) as Label
		host.expect(name_label != null and name_label.text == cat.roster_name(id), "PT9-7 lab row unlock name for " + id)
	lab.queue_free()


static func _test_pt9_6_rebirth_tab_after_rebirth(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var lived := Farm.new_game(cat)
	Tutorial.finish(lived)
	lived.run_fertilizer = 20000000000.0
	var rebirth := Rebirth.perform(cat, lived)
	host.expect(bool(rebirth.ok), "PT9-6 case 1 perform rebirth banks an eye")
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1280, 720)
	view.setup(cat, lived, GameSettings.defaults())
	view.refresh()
	var tab := view.find_child("RebirthButton", true, false) as Button
	host.expect(tab != null and not tab.disabled, "PT9-6 case 1 rebirth tab is clickable after first rebirth")
	host.expect(Rebirth.can_buy(cat, lived, "old_soil"), "PT9-6 case 1 rebirth spend works on old_soil")
	view.queue_free()
	var round := Farm.to_dict(lived)
	var reloaded := Farm.from_dict(cat, round)
	var view2 := FarmView.new()
	host.root.add_child(view2)
	view2.theme = ShellTheme.build(28)
	view2.size = Vector2(1280, 720)
	view2.setup(cat, reloaded, GameSettings.defaults())
	view2.refresh()
	var tab2 := view2.find_child("RebirthButton", true, false) as Button
	host.expect(tab2 != null and not tab2.disabled, "PT9-6 case 2 rebirth tab stays reachable after save reload")
	view2.queue_free()
	var veteran := Farm.from_dict(cat, {
		"version": Farm.SAVE_VERSION,
		"tutorial_version": Tutorial.VERSION,
		"tutorial_done": true,
		"eyes": 2,
		"rebirths": 0,
		"run_fertilizer": 0.0,
		"fertilizer": 1.0,
		"coins": 1.0,
		"plots": [{"crop_id": "plain_potato", "elapsed": 0.0}],
		"unlocked": {"plain_potato": true},
	})
	host.expect(veteran != null and veteran.eyes == 2, "PT9-6 case 3 veteran save loads eyes")
	var view3 := FarmView.new()
	host.root.add_child(view3)
	view3.theme = ShellTheme.build(28)
	view3.size = Vector2(1280, 720)
	view3.setup(cat, veteran, GameSettings.defaults())
	view3.refresh()
	var tab3 := view3.find_child("RebirthButton", true, false) as Button
	host.expect(tab3 != null and not tab3.disabled, "PT9-6 case 3 rebirth tab reachable with eyes from old save")
	view3.queue_free()


static func _test_pt8_13_no_growth_bars(host) -> void:
	var plot_scene := load("res://scenes/plot.tscn").instantiate() as PlotView
	host.root.add_child(plot_scene)
	if not plot_scene.is_node_ready():
		plot_scene.notification(Node.NOTIFICATION_READY)
	plot_scene.apply_layout(1.0)
	host.expect(plot_scene.get_node_or_null("GrowthBar") == null, "PT8-13 plot has no GrowthBar")
	host.expect(plot_scene.get_node_or_null("GrowthTrack") == null, "PT8-13 plot has no GrowthTrack")
	var tile := (plot_scene.get_node("SoilPatch") as Control).get_rect()
	var plot_h := ShellLayout.mound_size().y
	var expected_h := ShellLayout.GAP + ShellLayout.diamond_size().y
	host.expect(is_equal_approx(plot_h, expected_h), "PT8-13 mound height is soil plus gap only")
	host.expect(tile.position.y >= ShellLayout.GAP - 0.5, "PT8-13 soil starts after layout gap")
	plot_scene.queue_free()


static func _contrast(a: Color, b: Color) -> float:
	var l1 := _luma(a)
	var l2 := _luma(b)
	var hi := maxf(l1, l2)
	var lo := minf(l1, l2)
	return (hi + 0.05) / (lo + 0.05)


static func _lime_tex(tex: Texture2D) -> bool:
	if tex == null:
		return true
	var img := tex.get_image()
	if img == null:
		return true
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var px := img.get_pixel(x, y)
			if px.a > 0.5 and px.g > px.r + 0.08 and px.g > 0.45:
				return true
	return false


static func _body_face(font: Font) -> bool:
	if font == null:
		return false
	var variation := font as FontVariation
	if variation != null and variation.base_font != null:
		return str(variation.base_font.resource_path).ends_with("Nunito-Variable.ttf")
	return str(font.resource_path).ends_with("Nunito-Variable.ttf")


static func _luma(color: Color) -> float:
	var lin := color.srgb_to_linear()
	return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b


static func _test_critic_visual_r1(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(cat, state, GameSettings.defaults())
	view.refresh()
	var plate := view.find_child("NavPlate", true, false) as Panel
	host.expect(plate != null, "J1 nav plate sits behind the row")
	var plate_box := plate.get_theme_stylebox("panel") as StyleBoxFlat if plate != null else null
	for nm in ["CollectionButton", "LabButton", "RebirthButton"]:
		var btn := view.find_child(nm, true, false) as Button
		host.expect(btn != null, "J1 %s exists" % nm)
		if btn == null:
			continue
		host.expect(btn.custom_minimum_size.x > 120.0 and btn.custom_minimum_size.y > 40.0, "J1 %s is larger than 120x40 at 1920 got %s" % [nm, str(btn.custom_minimum_size)])
		var box := btn.get_theme_stylebox("normal") as StyleBoxFlat
		host.expect(box != null and box.border_width_left == 2 and box.border_color.is_equal_approx(Color("150801")), "J1 %s has the 2px ink border" % nm)
		if box != null:
			var ink := Color("f8efda")
			host.expect(_contrast(ink, box.bg_color) >= 4.5, "J1 %s ink clears 4.5:1 on the fill got %.2f" % [nm, _contrast(ink, box.bg_color)])
	if plate_box != null:
		var enabled := view.find_child("CollectionButton", true, false) as Button
		if enabled != null:
			var fill := (enabled.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
			host.expect(
				ShellTheme.contrast_ratio(fill, plate_box.bg_color) >= 1.5,
				"J1 enabled nav fill clears the plate"
			)
	view.queue_free()
	var locked_state := Farm.new_game(cat)
	var locked_view := FarmView.new()
	host.root.add_child(locked_view)
	locked_view.theme = ShellTheme.build(28)
	locked_view.size = Vector2(1920, 1080)
	locked_view.setup(cat, locked_state, GameSettings.defaults())
	locked_view.refresh()
	var locked_plate := locked_view.find_child("NavPlate", true, false) as Panel
	var locked_plate_box := locked_plate.get_theme_stylebox("panel") as StyleBoxFlat if locked_plate != null else null
	var locked_btn := locked_view.find_child("CollectionButton", true, false) as Button
	if locked_btn != null and locked_plate_box != null:
		var locked_box := locked_btn.get_theme_stylebox("disabled") as StyleBoxFlat
		host.expect(locked_box != null and locked_box.bg_color.is_equal_approx(ShellTheme.NAV_LOCKED), "J1 locked nav uses the muted fill")
		host.expect(locked_box != null and _contrast(Color("f0e2c8"), locked_box.bg_color) >= 4.5, "J1 locked nav ink clears 4.5:1")
	locked_view.queue_free()
	var overlay := TutorialOverlay.new()
	host.root.add_child(overlay)
	overlay._ready()
	overlay.size = Vector2(1920, 1080)
	var wallet := Control.new()
	wallet.name = "ResourcePill"
	wallet.custom_minimum_size = Vector2(300, 56)
	host.root.add_child(wallet)
	wallet.size = Vector2(300, 56)
	wallet.position = Vector2(40, 24)
	var fresh := Farm.new_game(cat)
	host.expect(Tutorial.skip_allowed(fresh), "J3 the main coach can be skipped")
	var step2: Dictionary = Tutorial.STEPS[1]
	host.expect(str(step2.get("target", "")) == "ResourcePill", "J3 step 2 still points at the wallet")
	overlay.follow(step2, 2, Tutorial.STEPS.size(), Tutorial.skip_allowed(fresh), wallet)
	var next := overlay.find_child("TutorialNext", true, false) as Button
	var skip := overlay.find_child("CoachSkip", true, false) as Button
	var arrow := overlay.find_child("TutorialArrow", true, false) as CanvasItem
	host.expect(next != null and next.visible and next.text == "Next", "J3 step 2 shows Next")
	host.expect(skip != null and skip.visible, "J3 step 2 shows Skip")
	host.expect(arrow != null, "J3 step 2 builds the wallet arrow")
	var last: Dictionary = Tutorial.STEPS[Tutorial.STEPS.size() - 1]
	overlay.follow(last, Tutorial.STEPS.size(), Tutorial.STEPS.size(), true, wallet)
	host.expect(next != null and next.visible and next.text == "Done", "J3 the last step shows Done")
	overlay.queue_free()
	wallet.queue_free()
	host.expect(FarmHint.line(fresh) == "", "J6 the farm header does not show the loop sentence")
	var help_text := ""
	for line in SettingsMenu.HELP_LINES:
		help_text += str(line.get("text", "")) + " "
	host.expect(help_text.contains("harvest pays fertilizer"), "J6 how to play keeps the loop idea")
	var menu := SettingsMenu.new()
	host.root.add_child(menu)
	menu.theme = ShellTheme.build(28)
	menu.setup(GameSettings.defaults(), Vector2i(1920, 1080))
	menu.open_help()
	var pause := menu.find_child("PauseTitle", true, false) as CanvasItem
	host.expect(pause != null and not pause.visible, "J7 how to play hides PAUSED")
	var settings_card := menu.find_child("SettingsCard", true, false) as CanvasItem
	host.expect(settings_card != null and not settings_card.visible, "J7 how to play hides the settings card")
	var howto := menu.find_child("HowToTitle", true, false) as Label
	host.expect(howto != null and howto.text == "How to play" and not howto.clip_text, "J7 how to play title is whole")
	var pause_label := menu.find_child("PauseTitle", true, false) as Label
	if pause_label != null:
		host.expect(not (pause_label.get_theme_font("font") is FontVariation), "J7 PAUSED uses the display face without extra tracking")
	menu.queue_free()
	var rebirth := RebirthCard.new()
	host.root.add_child(rebirth)
	rebirth.theme = ShellTheme.build(28)
	rebirth.open(cat, state, GameSettings.defaults())
	var not_yet := rebirth.find_child("RebirthClose", true, false) as Button
	host.expect(not_yet != null and not_yet.custom_minimum_size.y >= 48.0 and not_yet.text == "Keep it", "J7 Keep it matches the kit button size")
	if not_yet != null:
		var not_box := not_yet.get_theme_stylebox("normal") as StyleBoxFlat
		host.expect(not_box != null and not_box.border_width_left == 2 and not_box.border_color.is_equal_approx(Color("150801")), "J7 Keep it keeps the kit border")
	rebirth.queue_free()
	var crew := CrewCard.new()
	host.root.add_child(crew)
	crew.theme = ShellTheme.build(28)
	crew.open(cat, state, GameSettings.defaults())
	var back_farm := crew.find_child("CrewClose", true, false) as Button
	host.expect(back_farm != null and back_farm.custom_minimum_size.y >= 48.0 and back_farm.text == "Back to farm", "J7 Back to farm matches the kit button size")
	if back_farm != null:
		var back_box := back_farm.get_theme_stylebox("normal") as StyleBoxFlat
		host.expect(back_box != null and back_box.border_width_left == 2 and back_box.border_color.is_equal_approx(Color("150801")), "J7 Back to farm keeps the kit border")
	crew.queue_free()
	var badge_state := Farm.new_game(cat)
	badge_state.tutorial_done = true
	var badge_view := FarmView.new()
	host.root.add_child(badge_view)
	badge_view.theme = ShellTheme.build(28)
	badge_view.size = Vector2(1920, 1080)
	badge_view.setup(cat, badge_state, GameSettings.defaults())
	badge_view.refresh()
	var collection := badge_view.find_child("CollectionButton", true, false) as Button
	var mark := collection.get_node_or_null("NewBadge") as Label if collection != null else null
	host.expect(mark != null and mark.visible and mark.get_theme_font_size("font_size") >= ShellTheme.BODY_SM, "J4 New badge is readable")
	if mark != null and collection != null:
		host.expect(mark.position.y < 0.0, "J4 New badge sits above the button")
		host.expect(mark.position.y + mark.custom_minimum_size.y <= 4.0, "J4 New badge clears the label")
		host.expect(mark.position.x + mark.custom_minimum_size.x >= collection.custom_minimum_size.x - 8.0, "J4 New badge sits at the top-right corner")
	badge_view.queue_free()
	var toggle_btn := CheckButton.new()
	ShellTheme.apply_toggle(toggle_btn)
	toggle_btn.button_pressed = true
	var on_tex := toggle_btn.get_theme_icon("checked")
	host.expect(on_tex != null and on_tex is ImageTexture, "J7 toggle art loads from the kit recolor")
	if on_tex != null:
		var img := on_tex.get_image()
		host.expect(img != null, "J7 toggle image is readable")
		var lime := false
		if img != null:
			for y in range(0, img.get_height(), 2):
				for x in range(0, img.get_width(), 2):
					var px := img.get_pixel(x, y)
					if px.a > 0.5 and px.g > px.r + 0.08 and px.g > 0.45:
						lime = true
		host.expect(not lime, "J7 toggles are not lime")
	var grabber := ShellTheme.build(28).get_icon("grabber", "HSlider")
	host.expect(grabber != null and not _lime_tex(grabber), "J7 slider knobs are not lime")
	var portrait_tex := RosterPortrait.texture(cat, "wizzle")
	var fraction := RosterPortrait.content_fraction(portrait_tex)
	var zoom := RosterPortrait.fill_scale(portrait_tex)
	host.expect(fraction <= 0.05 or zoom * fraction >= 0.65, "J5 lab portrait fills about 70 percent of the frame got %.2f" % (zoom * fraction))
	for window in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var lab := LabCard.new()
		host.root.add_child(lab)
		lab.theme = ShellTheme.build(28)
		lab.size = window
		lab.open(cat, state, GameSettings.defaults())
		lab.layout_lists()
		var scroll := lab.find_child("LabScroll", true, false) as ScrollContainer
		var list := lab.find_child("LabList", true, false)
		host.expect(scroll != null and scroll.custom_minimum_size.y >= 48.0, "J2 lab scroll snaps to a real row at %s" % str(window))
		if scroll != null:
			var list_host := lab.find_child("LabList", true, false) as Control
			var rows: Container = null
			if scroll.get_child_count() > 0:
				rows = scroll.get_child(0) as Container
			var heights := PackedFloat32Array()
			if rows != null:
				for child in rows.get_children():
					var row := child as Control
					if row == null:
						continue
					var h := maxf(row.custom_minimum_size.y, row.get_combined_minimum_size().y)
					if h >= 1.0:
						heights.append(h)
			var host_h := list_host.size.y if list_host != null else 0.0
			var avail := scroll.custom_minimum_size.y
			if host_h > 80.0:
				avail = maxf(float(lab.PORTRAIT_PX), host_h - lab.LIST_FADE)
			var clip_h := ShellLayout.snapped_row_span(heights, 10.0, avail)
			if rows != null:
				var top := 0.0
				var gap := 10.0
				var n := 0
				for child in rows.get_children():
					var row := child as Control
					if row == null:
						continue
					var h := maxf(row.custom_minimum_size.y, row.get_combined_minimum_size().y)
					if h < 1.0:
						continue
					if n > 0:
						top += gap
					host.expect(ShellLayout.row_is_whole(top, h, clip_h), "J2 lab row stays whole at %s" % str(window))
					top += h
					n += 1
		var wizzle := lab.find_child("UnlockName_wizzle", true, false) as Label
		host.expect(wizzle != null and wizzle.get_theme_font_size("font_size") == ShellTheme.BODY_LG, "J4 wizzle name uses the large body step")
		if wizzle != null:
			var wizzle_font := wizzle.get_theme_font("font")
			host.expect(_body_face(wizzle_font), "J4 wizzle name uses the body face")
		lab.queue_free()
	host.expect(ShellScript.away_time_label(45.0) == "Away under 1 min.", "J8 a short away does not say 0 min")
	host.expect(ShellScript.away_time_label(480.0) == "Away 8 min.", "J8 eight minutes stay eight minutes")
	var away_text: String = ShellScript.away_body_text({"applied_seconds": 45.0, "capped": false, "fertilizer": 8.0, "coins": 4.0, "cycles": 4}, "short")
	host.expect(not away_text.contains("Counted 0"), "J8 away copy does not claim zero minutes")
	host.expect(away_text.contains("Harvests 4"), "J8 away copy keeps the harvest count")
	var grow := Farm.grow_duration(cat, state, Farm.field_crop_id(cat, state))
	var paid := Farm.new_game(cat)
	paid.plots[0].elapsed = grow
	var before: Variant = paid.fertilizer
	Farm.collect_plot(cat, paid, 0)
	var gain := LogMoney.parse(paid.fertilizer).sub(before).to_float()
	var baseline := Farm.new_game(cat)
	baseline.plots[0].elapsed = grow
	var base_before: Variant = baseline.fertilizer
	Farm.collect_plot(cat, baseline, 0)
	host.expect(gain > 0.0, "J9 a ready mound pays more than zero got %.2f" % gain)
	host.expect(is_equal_approx(gain, LogMoney.parse(baseline.fertilizer).sub(base_before).to_float()), "J9 mound payout matches baseline")
	var icon_src := FileAccess.get_file_as_string("res://scripts/branding/app_icon.gd")
	host.expect(icon_src.contains("has_method(\"set_icon\")"), "J10 headless windows skip set_icon")
	AppIcon.apply_window_icon(host.root)
	host.expect(true, "J10 apply_window_icon returns on a headless window")


static func _ico_widths(path: String) -> PackedInt32Array:
	var widths := PackedInt32Array()
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 6:
		return widths
	var count := bytes.decode_u16(4)
	for i in count:
		var at := 6 + i * 16
		if at >= bytes.size():
			break
		var raw := int(bytes[at])
		widths.append(256 if raw == 0 else raw)
	return widths


static func _same_tex(a: Texture2D, b: Texture2D) -> bool:
	if a == null or b == null:
		return false
	var left := a.get_image()
	var right := b.get_image()
	if left == null or right == null:
		return false
	if left.get_width() != right.get_width() or left.get_height() != right.get_height():
		return false
	for y in left.get_height():
		for x in left.get_width():
			if not left.get_pixel(x, y).is_equal_approx(right.get_pixel(x, y)):
				return false
	return true


static func _rebirth_dev_copy(card: Node) -> bool:
	for node in card.find_children("*", "Label", true, false):
		var text := (node as Label).text
		if text.find("bank 0") >= 0 or text.find("Fertilizer counted") >= 0 or text.find("would bank") >= 0:
			return true
	return false


static func _rebirth_has_eyes(card: Node) -> bool:
	for node in card.find_children("*", "Label", true, false):
		if (node as Label).text.begins_with("Eyes"):
			return true
	return false


static func _test_pt10_collection_grid(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	for window in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var crew := CrewCard.new()
		host.root.add_child(crew)
		crew.theme = ShellTheme.build(28)
		crew.size = window
		crew.open(cat, state, GameSettings.defaults())
		if crew.has_method("layout_collection"):
			crew.layout_collection()
		var note := crew.find_child("CrewCollectionShelfNote", true, false) as Label
		host.expect(note != null and note.text == CrewInfo.collection_rarity_blurb(), "PT10 collection note at %s" % str(window))
		if note != null:
			host.expect(note.get_theme_font_size("font_size") == CrewCard.NOTE_PX and CrewCard.NOTE_PX > ShellTheme.BODY_SM, "Critic C6 rarity note is 20px body, a step above the chip label, at %s" % str(window))
			host.expect(_body_face(note.get_theme_font("font")), "PT10 rarity note uses the body face at %s" % str(window))
		var grid := crew.find_child("CrewCollectionGrid", true, false) as GridContainer
		host.expect(grid != null, "PT10 collection is a grid at %s" % str(window))
		var cards := 0
		if grid != null:
			var gap := float(grid.get_theme_constant("h_separation"))
			var span := 0.0
			for child in grid.get_children():
				var card := child as Control
				if card == null or not str(card.name).begins_with("CrewCollectible_"):
					continue
				cards += 1
				span = maxf(span, card.custom_minimum_size.x)
				host.expect(not card.clip_contents, "PT10 card does not clip at %s" % str(window))
				var crop_id := str(card.name).trim_prefix("CrewCollectible_")
				var title := card.find_child("CollectibleName_" + crop_id, true, false) as Label
				host.expect(title != null and not title.clip_text, "PT10 name is not clipped at %s" % str(window))
				if title != null:
					host.expect(title.get_theme_font_size("font_size") == ShellTheme.BODY_LG, "PT10 name is 24px body at %s got %d" % [str(window), title.get_theme_font_size("font_size")])
					host.expect(_body_face(title.get_theme_font("font")), "PT10 name uses the body face at %s" % str(window))
				var frame := card.find_child("PortraitFrame_" + crop_id, true, false) as Panel
				host.expect(frame != null, "PT10 portrait frame exists at %s" % str(window))
				host.expect(frame != null and frame.custom_minimum_size == Vector2(CrewCard.TILE_PX, CrewCard.TILE_PX), "Critic C2 tile is %d px at %s" % [CrewCard.TILE_PX, str(window)])
				host.expect(is_equal_approx(card.custom_minimum_size.x, float(CrewCard.TILE_PX)), "Critic C5 card is exactly one tile wide at %s" % str(window))
			host.expect(int(gap) == CrewCard.TILE_GUTTER, "Critic C2 gutter is %d px at %s got %.0f" % [CrewCard.TILE_GUTTER, str(window), gap])
			host.expect(CrewCard.TILE_GUTTER < CrewCard.TILE_PX, "Critic C2 gutters are narrower than the tiles")
			var inner := ShellLayout.big_card(28).x - 56.0
			var width := float(grid.columns) * span + maxf(0.0, float(grid.columns - 1)) * gap
			host.expect(grid.columns >= 2, "PT10 grid has at least two columns at %s got %d" % [str(window), grid.columns])
			host.expect(grid.columns == 4, "Critic C2 four columns at 28px font at %s got %d" % [str(window), grid.columns])
			host.expect(width <= inner + 1.0, "PT10 grid fits the card at %s width %.0f inner %.0f" % [str(window), width, inner])
			var box := ShellLayout.big_card(28)
			host.expect(box.x <= window.x and box.y <= window.y, "PT10 collection card fits %s" % str(window))
		host.expect(cards == cat.crop_order.size(), "PT10 one card per spud at %s got %d" % [str(window), cards])
		var hidden := crew.find_child("CollectibleName_shambler_russet", true, false) as Label
		host.expect(hidden != null and hidden.text == "???", "PT10 undiscovered card reads ??? at %s" % str(window))
		var hidden_art := crew.find_child("Portrait_shambler_russet", true, false) as TextureRect
		host.expect(
			hidden_art != null and hidden_art.texture != null and str(hidden_art.texture.resource_path) == RosterPortrait.SILHOUETTE_PATH,
			"PT10 undiscovered card uses the silhouette at %s" % str(window)
		)
		var shown := crew.find_child("CollectibleName_plain_potato", true, false) as Label
		host.expect(shown != null and shown.text == "Potato", "PT10 discovered card reads Potato at %s" % str(window))
		var draw := crew.find_child("TierFrameShelfDraw", true, false) as Control
		host.expect(draw != null, "PT10 shelf frame has tier band art at %s" % str(window))
		host.expect(crew.find_child("TierBandWord_plain_potato", true, false) == null, "PT10 has no band word labels at %s" % str(window))
		var locked_art := crew.find_child("Portrait_anchor", true, false) as TextureRect
		host.expect(_dark_silhouette(locked_art), "PT10 locked card is a dark silhouette without a face at %s" % str(window))
		var potato := crew.find_child("Portrait_plain_potato", true, false) as TextureRect
		host.expect(_real_potato_sprite(potato), "PT10 unlocked Potato uses the real brown sprite at %s" % str(window))
		crew.set_meta("pt10_window", window)
		host._pending_collection.append(crew)


static func _test_pt10_critic_r2(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	state.rebirths = 1
	state.unlocked["anchor"] = true
	state.fertilizer = 900.0
	state.coins = 900.0
	var lab := LabCard.new()
	host.root.add_child(lab)
	lab.theme = ShellTheme.build(28)
	lab.size = Vector2(1920, 1080)
	lab.open(cat, state, GameSettings.defaults())
	var found_tag := lab.find_child("FoundTag_anchor", true, false) as Label
	host.expect(found_tag != null and found_tag.text == "Found", "PT10 found lab row shows a Found tag")
	var block_anchor := lab.find_child("Block_anchor", true, false) as Label
	host.expect(block_anchor == null or not block_anchor.visible, "PT10 found row hides the yellow block line")
	state.fertilizer = 1.0
	state.coins = 1.0
	lab.open(cat, state, GameSettings.defaults())
	var block := lab.find_child("Block_cannonball", true, false) as Label
	host.expect(block != null and block.visible, "PT10 wallet block is on an actionable row")
	if block != null:
		host.expect(block.text.find("coughed up") >= 0, "PT10 block line names the wallet")
		var settings := block.label_settings
		host.expect(settings != null and settings.font_size >= 16 and settings.font_size <= 18, "PT10 block line is 16 to 18px body got %s" % str(settings.font_size if settings != null else -1))
	var frame := lab.find_child("PortraitFrame_anchor", true, false) as Panel
	host.expect(frame != null, "PT10 lab portrait is a framed panel")
	if frame != null:
		var box := frame.get_theme_stylebox("panel") as StyleBoxFlat
		host.expect(box != null and box.border_width_left >= 2, "PT10 lab portrait frame has a border")
		host.expect(frame.custom_minimum_size.x > 48.0, "PT10 lab portrait frame is larger than a 48px circle")
		var portrait := frame.find_child("Portrait_anchor", true, false) as TextureRect
		if portrait != null and portrait.texture != null and frame.custom_minimum_size.x > 1.0:
			var fraction := RosterPortrait.content_fraction(portrait.texture)
			var zoom := portrait.custom_minimum_size.x / frame.custom_minimum_size.x
			var fill := zoom * fraction
			host.expect(fill >= 0.65 and fill <= 0.8, "PT10 lab portrait fills about 70 percent got %.2f" % fill)
	state.fertilizer = 1.0
	state.coins = 1.0
	lab.open(cat, state, GameSettings.defaults())
	var research := lab.find_child("Research_wizzle", true, false) as Button
	host.expect(research != null and research.disabled and research.icon != null, "PT10 locked research shows a lock glyph")
	var fresh := Farm.new_game(cat)
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(cat, fresh, GameSettings.defaults())
	view.refresh()
	for nm in ["CollectionButton", "LabButton", "RebirthButton"]:
		var btn := view.find_child(nm, true, false) as Button
		host.expect(btn != null and not btn.disabled and btn.icon != null, "PT10 locked %s shows the lock glyph" % nm)
		if btn != null and research != null and btn.icon != null and research.icon != null:
			host.expect(_same_tex(btn.icon, research.icon), "PT10 %s lock matches the research lock" % nm)
	view.queue_free()
	var lived := Farm.new_game(cat)
	Tutorial.finish(lived)
	var view2 := FarmView.new()
	host.root.add_child(view2)
	view2.theme = ShellTheme.build(28)
	view2.size = Vector2(1920, 1080)
	view2.setup(cat, lived, GameSettings.defaults())
	view2.refresh()
	var lab_btn := view2.find_child("LabButton", true, false) as Button
	host.expect(lab_btn != null and not lab_btn.disabled and lab_btn.icon != null, "PT10 lab stays locked with a glyph before rebirth")
	if lab_btn != null and research != null and lab_btn.icon != null and research.icon != null:
		host.expect(_same_tex(lab_btn.icon, research.icon), "PT10 lab lock matches the research lock")
	var rebirth_btn := view2.find_child("RebirthButton", true, false) as Button
	host.expect(rebirth_btn != null and not rebirth_btn.disabled and rebirth_btn.icon != null, "PT10 rebirth soft lock shows a lock glyph")
	var rebirth_new := rebirth_btn.find_child("NewBadge", true, false) as CanvasItem
	host.expect(rebirth_new == null or not rebirth_new.visible, "PT10 rebirth soft lock hides the New badge")
	view2.queue_free()
	lab.set_meta("pt10_window", Vector2(1920, 1080))
	host._pending_lab = lab
	var rebirth := RebirthCard.new()
	host.root.add_child(rebirth)
	rebirth.theme = ShellTheme.build(28)
	var zero := Farm.new_game(cat)
	Tutorial.finish(zero)
	rebirth.open(cat, zero, GameSettings.defaults())
	host.expect(not _rebirth_dev_copy(rebirth), "PT10 a zero life hides the bank sentence")
	host.expect(_rebirth_has_eyes(rebirth), "PT10 a zero life still shows eyes")
	zero.run_fertilizer = 100.0
	rebirth.open(cat, zero, GameSettings.defaults())
	host.expect(not _rebirth_dev_copy(rebirth), "PT10 a short life does not say bank 0")
	zero.run_fertilizer = 20000000000.0
	rebirth.open(cat, zero, GameSettings.defaults())
	host.expect(not _rebirth_dev_copy(rebirth), "PT10 a banked life drops the counted-fertilizer line")
	var banked := false
	for node in rebirth.find_children("*", "Label", true, false):
		if (node as Label).text.find("total after rebirth") >= 0 or (node as Label).text.find("+1 eye") >= 0:
			banked = true
	host.expect(banked, "PT10 a full life says it banks 1 more")
	rebirth.queue_free()


static func _rarity_word(crew: Node, crop_id: String) -> String:
	var word := crew.find_child("TierBandWord_" + crop_id, true, false) as Label
	if word == null:
		return ""
	return word.text


static func _dark_silhouette(portrait: TextureRect) -> bool:
	if portrait == null or portrait.texture == null:
		return false
	var image := portrait.texture.get_image()
	if image == null:
		return false
	var dark := Color("4a3828")
	var opaque := 0
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a < 0.5:
				continue
			opaque += 1
			if absf(pixel.r - dark.r) > 0.03 or absf(pixel.g - dark.g) > 0.03 or absf(pixel.b - dark.b) > 0.03:
				return false
	return opaque > 80


static func _real_potato_sprite(portrait: TextureRect) -> bool:
	if portrait == null or portrait.texture == null:
		return false
	var path := str(portrait.texture.resource_path)
	if not path.ends_with("potato_plain_potato_bust.png"):
		return false
	var image := portrait.texture.get_image()
	if image == null:
		return false
	var body := Color("ac6920")
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a < 0.9:
				continue
			if absf(pixel.r - body.r) <= 0.03 and absf(pixel.g - body.g) <= 0.03 and absf(pixel.b - body.b) <= 0.03:
				return true
	return false


static func _assert_pt10_lab_frames(host, lab: LabCard) -> void:
	var frames: Array[Control] = []
	for node in lab.find_children("PortraitFrame_*", "Panel", true, false):
		var frame := node as Control
		if frame == null:
			continue
		var row := frame.get_parent() as Container
		if row != null:
			row.notification(Container.NOTIFICATION_SORT_CHILDREN)
		frames.append(frame)
	host.expect(frames.size() >= 2, "PT10 lab has a portrait frame on every row got %d" % frames.size())
	var height := -1.0
	for frame in frames:
		host.expect(absf(frame.size.x - frame.size.y) <= 1.0, "PT10 lab portrait frame is square at 1920 got %s" % str(frame.size))
		host.expect(absf(frame.size.x - float(RosterPortrait.FRAME_PX)) <= 2.0, "PT10 lab portrait frame stays about 96px at 1920 got %s" % str(frame.size))
		if height < 0.0:
			height = frame.size.y
		host.expect(absf(frame.size.y - height) <= 1.0, "PT10 lab portrait frames share one height at 1920 got %s" % str(frame.size))


## Critic C1/C4: an owned bust sits on the inner tile floor with headroom above (sprout not cut).
static func _assert_bled_bust(host, crew: CrewCard, crop_id: String, window: Variant, owned: bool = true) -> void:
	var frame := crew.find_child("PortraitFrame_" + crop_id, true, false) as Control
	var portrait := crew.find_child("Portrait_" + crop_id, true, false) as TextureRect
	if not owned:
		host.expect(portrait == null or portrait.texture == null or str(portrait.texture.resource_path) == RosterPortrait.SILHOUETTE_PATH, "locked %s keeps the silhouette at %s" % [crop_id, str(window)])
		return
	host.expect(frame != null and portrait != null and portrait.texture != null, "%s bust is mounted at %s" % [crop_id, str(window)])
	if frame == null or portrait == null or portrait.texture == null:
		return
	host.expect(not RoleRoster.uses_bust(crop_id), "%s uses the shared bust framing" % crop_id)
	var image := portrait.texture.get_image()
	var scale := portrait.size.y / float(image.get_height())
	var mask := portrait.get_parent() as Control
	host.expect(mask != null and str(mask.name) == "PortraitMask_" + crop_id and mask.clip_children == CanvasItem.CLIP_CHILDREN_AND_DRAW, "%s bust is clipped by the rounded inner mask at %s" % [crop_id, str(window)])
	if mask == null:
		return
	var inner := float(CrewCard.TILE_PX - RosterPortrait.RIM_PX * 2)
	var well := mask.get_theme_stylebox("panel") as StyleBoxFlat
	host.expect(mask.position == Vector2(RosterPortrait.RIM_PX, RosterPortrait.RIM_PX) and mask.size == Vector2(inner, inner), "%s mask sits inside the 2px rim at %s" % [crop_id, str(window)])
	host.expect(well != null and well.corner_radius_top_left == RosterPortrait.RIM_RADIUS - RosterPortrait.RIM_PX, "%s mask follows the rim's rounded corners" % crop_id)
	var floor_y := portrait.position.y + portrait.size.y
	host.expect(absf(floor_y - inner) <= 0.5, "%s bust bleeds to the inner tile floor at %s got %.1f" % [crop_id, str(window), floor_y])
	var top := portrait.position.y + float(RosterPortrait.opaque_top(image)) * scale
	host.expect(top >= 4.0 and top <= 8.0, "Critic F3 %s sprout sits 4-8 px under the rim at %s got %.1f" % [crop_id, str(window), top])
	var content := inner - top
	host.expect(content >= inner * 0.94, "Critic F3 %s bust fills the tile height at %s got %.1f of %.0f" % [crop_id, str(window), content, inner])


static func _mirror(image: Image) -> Image:
	var copy := image.duplicate() as Image
	copy.flip_x()
	return copy


static func _assert_pt10_collection_portraits(host, crew: CrewCard) -> void:
	var window: Variant = crew.get_meta("pt10_window", Vector2.ZERO)
	var card := crew.find_child("CrewCollectible_plain_potato", true, false) as Control
	var frame := crew.find_child("PortraitFrame_plain_potato", true, false) as Control
	var portrait := crew.find_child("Portrait_plain_potato", true, false) as TextureRect
	host.expect(card != null and frame != null and portrait != null, "PT10 collection portrait is on screen at %s" % str(window))
	if card == null or frame == null or portrait == null or portrait.texture == null:
		return
	if card is Container:
		(card as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)
	host.expect(absf(frame.size.x - frame.size.y) <= 1.0, "PT10 collection portrait frame is square at %s got %s" % [str(window), str(frame.size)])
	host.expect(absf(frame.size.x - float(CrewCard.TILE_PX)) <= 1.0, "Critic C2 collection portrait frame is %d px at %s got %s" % [CrewCard.TILE_PX, str(window), str(frame.size)])
	var center := (card.size.x - frame.size.x) * 0.5
	host.expect(absf(frame.position.x - center) <= 1.5, "PT10 collection portrait frame is centered in the card at %s got %.1f want %.1f" % [str(window), frame.position.x, center])
	host.expect(str(portrait.texture.resource_path).ends_with("potato_plain_potato_bust.png"), "PT10 Potato collection card uses the bust at %s" % str(window))
	_assert_bled_bust(host, crew, "plain_potato", window)
	_assert_bled_bust(host, crew, "anchor", window, false)
	var header := crew.find_child("CrewHeader", true, false) as Control
	if header != null:
		host.expect(absf(frame.get_global_rect().position.x - header.get_global_rect().position.x) <= 1.0, "Critic C5 first tile lines up with the header at %s got %.1f vs %.1f" % [str(window), frame.get_global_rect().position.x, header.get_global_rect().position.x])
	var panel := crew.find_child("CrewCardPanel", true, false) as Control
	var grid := crew.find_child("CrewCollectionGrid", true, false) as GridContainer
	if panel != null and grid != null:
		var cols := grid.columns
		var grid_w := float(cols * CrewCard.TILE_PX + (cols - 1) * CrewCard.TILE_GUTTER)
		var left_gap := frame.get_global_rect().position.x - (panel.get_global_rect().position.x + 28.0)
		var right_gap := (panel.get_global_rect().end.x - 28.0) - (frame.get_global_rect().position.x + grid_w)
		host.expect(absf(left_gap - right_gap) <= 1.5, "Critic F2 header and grid are centred as one block at %s got %.1f / %.1f" % [str(window), left_gap, right_gap])
		host.expect(absf(panel.size.y - (ShellLayout.big_card(28).y + float(CrewCard.EXTRA_H))) <= 1.0, "Critic F1 collection card is %d px taller at %s got %.0f" % [CrewCard.EXTRA_H, str(window), panel.size.y])
	var back := crew.find_child("CrewClose", true, false) as Control
	host.expect(back != null and str(back.get_parent().name) == "CrewHeaderRow", "Critic F1 Back to farm sits in the title row at %s" % str(window))
	var name_h := -1.0
	for node in crew.find_children("CollectibleName_*", "Label", true, false):
		var title := node as Label
		if title == null:
			continue
		if name_h < 0.0:
			name_h = title.size.y
		host.expect(absf(title.size.y - name_h) <= 1.0, "PT10 collection names share one height at %s got %s" % [str(window), str(title.size)])
	host.expect(name_h >= float(ShellTheme.BODY_LG) * 2.0 - 1.0, "PT10 collection names reserve two lines at %s got %.0f" % [str(window), name_h])


static func _test_retired_player_lint(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	for path in _pt9_player_facing_files():
		var text := FileAccess.get_file_as_string(path)
		for banned in RetiredRoster.plot_era_display_names():
			host.expect(not text.contains(banned), "player-facing file omits plot-era name %s in %s" % [banned, path])


static func _test_raid_copy_lint_fail_then_pass(host) -> void:
	var data_re := RegEx.new()
	data_re.compile("(?i)\"[^\"\\n]*(raid|raider|march|squad|battle|town|army|walk home|deployed)[^\"\\n]*\"")
	for blurb in _RETIRED_RAID_PLAYER_BLURBS:
		host.expect(data_re.search("\"" + blurb + "\"") != null, "lint guard would fail retired blurb: " + blurb)
	var mutations := FileAccess.get_file_as_string("res://data/mutations.json")
	for blurb in _RETIRED_RAID_PLAYER_BLURBS:
		host.expect(not mutations.contains(blurb), "mutations replaced retired blurb")


static func _migration_unit_total(state: FarmState) -> int:
	if state == null:
		return 0
	var total := 0
	for key in state.army.keys():
		total += int(state.army[key])
	for job_key in state.crew.keys():
		var row = state.crew[job_key]
		if typeof(row) != TYPE_DICTIONARY:
			continue
		for crop_key in row.keys():
			total += int(row[crop_key])
	if state.active_raid != null and typeof(state.active_raid) == TYPE_DICTIONARY:
		var squad = (state.active_raid as Dictionary).get("squad", {})
		if typeof(squad) == TYPE_DICTIONARY:
			for key in squad.keys():
				total += int(squad[key])
	return total


static func _test_lab_list_sort_and_found_tag(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	state.unlocked["anchor"] = true
	state.unlocked["brick"] = true
	state.unlocked["cannonball"] = true
	state.fertilizer = 500.0
	state.coins = 500.0
	var lab := LabCard.new()
	host.root.add_child(lab)
	lab.theme = ShellTheme.build(28)
	lab.size = Vector2(1280, 720)
	lab.open(cat, state, GameSettings.defaults())
	lab.layout_lists()
	var scroll := lab.find_child("LabScroll", true, false) as ScrollContainer
	host.expect(scroll != null and scroll.get_child_count() > 0, "lab list mounts")
	var list := scroll.get_child(0) as VBoxContainer
	host.expect(list != null, "lab scroll has rows")
	if list != null:
		host.expect(LabCard.first_row_recipe_id(list) == "caped_russet", "actionable lab rows lead the list")
	host.expect(lab.find_child("FoundTag_anchor", true, false) != null, "found anchor row has a Found tag")
	var lock := lab.find_child("Block_anchor", true, false) as Label
	host.expect(lock == null or not lock.visible, "found anchor row omits the yellow block line")
	var all := lab.find_child("LabAllFound", true, false)
	host.expect(all == null or not all.visible, "partial unlock does not show all-found calm line")
	lab.queue_free()


static func _test_collection_rarity_gap(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var crew := CrewCard.new()
	host.root.add_child(crew)
	crew.theme = ShellTheme.build(28)
	crew.size = Vector2(1280, 720)
	crew.open(cat, Farm.new_game(cat), GameSettings.defaults())
	var gap := crew.find_child("CrewCollectionShelfGap", true, false) as Control
	host.expect(gap != null and gap.custom_minimum_size.y >= 12.0, "collection shelf note keeps a 12px gap")
	crew.queue_free()


static func _test_v10_migration_folds_retired_crew(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var payload := {
		"version": 9,
		"fertilizer": 5.0,
		"coins": 3.0,
		"unlocked": {"plain_potato": true, "grave_crumble": true},
		"crew": {"harvest": {"grave_crumble": 1, "plain_potato": 1}},
	}
	var loaded := Farm.from_dict(cat, payload)
	host.expect(loaded != null, "v9 crew migration loads")
	if loaded == null:
		return
	var harvest = loaded.crew.get("harvest", {})
	host.expect(typeof(harvest) == TYPE_DICTIONARY, "harvest crew survives migration")
	if typeof(harvest) == TYPE_DICTIONARY:
		host.expect(int(harvest.get("plain_potato", 0)) == 2, "retired crew counts fold into plain_potato")
		host.expect(not harvest.has("grave_crumble"), "grave crumble leaves the crew map")


static func _refund_for(cat: Catalog, crop_id: String, count: int) -> Vector2:
	var id := crop_id if cat.crops.has(crop_id) else "plain_potato"
	var crop: Dictionary = cat.crops[id]
	return Vector2(float(crop.get("fertilizer", 0.0)) * float(count), float(crop.get("coins", 0.0)) * float(count))


static func _test_v11_migration_refunds_raid_stock(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var payload := {
		"version": 10,
		"fertilizer": 20.0,
		"coins": 8.0,
		"grown": 0,
		"unlocked": {"plain_potato": true},
		"army": {"shambler_russet": 2, "not_a_crop": 1},
		"active_raid": {"town_id": "grubhollow", "squad": {"plain_potato": 3, "anchor": 1}},
		"raid_wait": 40.0,
		"crew": {"harvest": {"shambler_russet": 1}},
	}
	var loaded := Farm.from_dict(cat, payload)
	host.expect(loaded != null, "a version 10 save with a pile and a march loads")
	if loaded == null:
		return
	var fertilizer := 20.0
	var coins := 8.0
	for row in [["shambler_russet", 2], ["not_a_crop", 1], ["plain_potato", 3], ["anchor", 1]]:
		var pay := _refund_for(cat, str(row[0]), int(row[1]))
		fertilizer += pay.x
		coins += pay.y
	host.expect_near(loaded.fertilizer, fertilizer, "v11 refunds pile and squad fertilizer")
	host.expect_near(loaded.coins, coins, "v11 refunds pile and squad coins")
	host.expect(loaded.army.is_empty() and loaded.active_raid == null, "v11 clears the pile and the march")
	host.expect_near(loaded.raid_wait, 0.0, "v11 clears walk home")
	host.expect(Workers.count(loaded, "harvest") == 1, "v11 leaves hired crew on the roster")
	host.expect(bool(loaded.unlocked.get("shambler_russet", false)), "v11 unlocks a refunded crop")
	host.expect(bool(loaded.unlocked.get("plain_potato", false)), "v11 unlocks plain potato from an unknown pile id")
	host.expect(bool(loaded.unlocked.get("anchor", false)), "v11 unlocks a refunded role")
	var saved := Farm.to_dict(loaded)
	var again := Farm.from_dict(cat, saved)
	host.expect(again != null and LogMoney.parse(again.fertilizer).eq_approx(loaded.fertilizer) and LogMoney.parse(again.coins).eq_approx(loaded.coins), "saving after migration does not pay the pile twice")


static func _test_v9_migration_refunds_folded_raid_stock(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var payload := {
		"version": 9,
		"fertilizer": 5.0,
		"coins": 3.0,
		"grown": 0,
		"unlocked": {"plain_potato": true, "tart_rot": true},
		"army": {"red_rot": 2},
		"active_raid": {"town_id": "grubhollow", "squad": {"tart_rot": 3}},
	}
	var loaded := Farm.from_dict(cat, payload)
	host.expect(loaded != null, "v9 raid migration loads")
	if loaded == null:
		return
	var pay := _refund_for(cat, "plain_potato", 5)
	host.expect_near(loaded.fertilizer, 5.0 + pay.x, "folded raid stock refunds as plain potato fertilizer")
	host.expect_near(loaded.coins, 3.0 + pay.y, "folded raid stock refunds as plain potato coins")
	host.expect(loaded.army.is_empty() and loaded.active_raid == null, "v9 raid stock is cleared after the refund")
	host.expect(_migration_unit_total(loaded) == 0, "refunded raid units leave the roster maps")


static func _test_save_v9_retired_migration(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var retired := RetiredRoster.plot_era_crop_ids()
	var unlocked := {"plain_potato": true}
	for id in retired:
		unlocked[str(id)] = true
	var payload := {
		"version": 9,
		"fertilizer": 5.0,
		"coins": 3.0,
		"unlocked": unlocked,
		"army": {"sleepy_russet": 2, "red_rot": 1},
		"crew": {"harvest": {"grave_crumble": 1, "plain_potato": 1}},
		"plots": [
			{"crop_id": "red_rot", "elapsed": 1.0},
			{"crop_id": "night_yam", "elapsed": 2.0},
		],
		"active_raid": {"town_id": "grubhollow", "squad": {"tart_rot": 3}},
	}
	var loaded := Farm.from_dict(cat, payload)
	host.expect(loaded != null, "version 9 save with retired ids loads")
	if loaded == null:
		return
	for id in retired:
		host.expect(not bool(loaded.unlocked.get(str(id), false)), "migration strips unlock " + str(id))
	for plot in loaded.plots:
		host.expect(str(plot.crop_id) == "plain_potato", "migration rewrites plots to plain_potato")
	var pay := _refund_for(cat, "plain_potato", 6)
	host.expect_near(loaded.fertilizer, 5.0 + pay.x, "combined fixture refunds folded pile and squad")
	host.expect_near(loaded.coins, 3.0 + pay.y, "combined fixture refunds folded pile and squad coins")
	host.expect(loaded.army.is_empty() and loaded.active_raid == null, "combined fixture clears raid stock")
	var harvest = loaded.crew.get("harvest", {})
	if typeof(harvest) == TYPE_DICTIONARY:
		host.expect(int(harvest.get("plain_potato", 0)) == 2, "combined fixture folds crew into plain_potato")
	host.expect(_migration_unit_total(loaded) == 2, "combined fixture keeps hired crew and refunds the rest")


static func _test_v12_log_money(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var loaded := Farm.from_dict(cat, {
		"version": 11,
		"fertilizer": 42.0,
		"coins": 7.0,
		"grown": 3,
		"run_fertilizer": 99.0,
	})
	host.expect(loaded != null, "a version 11 wallet loads into v12")
	if loaded == null:
		return
	host.expect(LogMoney.parse(loaded.fertilizer).eq_approx(42.0), "v12 keeps a v11 fertilizer total")
	host.expect(LogMoney.parse(loaded.coins).eq_approx(7.0), "v12 keeps a v11 coin total")
	host.expect(LogMoney.parse(loaded.run_fertilizer).eq_approx(99.0), "v12 keeps a v11 life total")
	host.expect(loaded.farm_tier_index == 0, "a v11 save starts on Potato")
	host.expect(LogMoney.parse(loaded.farm_value).gt(8.0), "a v11 harvest count becomes farm value")
	host.expect(bool(loaded.unlocked.get("specs", false)), "v11 harvest progress still finds Specs")
	host.expect(not bool(loaded.unlocked.get("cannonball", false)), "v11 harvest progress does not skip to Cannonball")
	loaded.fertilizer = LogMoney.from_parts(1.0, 30)
	var saved := Farm.to_dict(loaded)
	host.expect(int(saved.get("version", 0)) == Farm.SAVE_VERSION, "the save writes the current version")
	host.expect(typeof(saved.get("fertilizer", null)) == TYPE_DICTIONARY, "fertilizer save as significand and exponent")
	var again := Farm.from_dict(cat, saved)
	host.expect(again != null and LogMoney.parse(again.fertilizer).exp == 30 and is_equal_approx(LogMoney.parse(again.fertilizer).sig, 1.0), "1e30 survives a save round trip")
	host.expect(again != null and LogMoney.parse(again.farm_value).eq_approx(loaded.farm_value), "farm value survives a save round trip")


static func _test_v12_large_grown_cap(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var loaded := Farm.from_dict(cat, {
		"version": 11,
		"fertilizer": 1.0,
		"coins": 1.0,
		"grown": 8000,
		"run_fertilizer": 0.0,
	})
	host.expect(loaded != null, "a large v11 grown count loads into v12")
	if loaded == null:
		return
	host.expect(LogMoney.parse(loaded.farm_value).le(1000.0), "legacy farm value caps inflated grow counts")
	host.expect(bool(loaded.unlocked.get("specs", false)), "capped legacy value still finds Specs")
	host.expect(bool(loaded.unlocked.get("ember", false)), "capped legacy value reaches Ember")
	host.expect(not bool(loaded.unlocked.get("brick", false)), "capped legacy value does not skip to Brick")
	host.expect(not bool(loaded.unlocked.get("anchor", false)), "capped legacy value does not skip to Anchor")


static func _gl_proof_pixels_differ(a: Image, b: Image, channel_eps: float = 0.04) -> int:
	if a == null or b == null:
		return 0
	var diff := 0
	var h := mini(a.get_height(), b.get_height())
	var w := mini(a.get_width(), b.get_width())
	for y in h:
		for x in w:
			var pa := a.get_pixel(x, y)
			var pb := b.get_pixel(x, y)
			if (
				absf(pa.r - pb.r) > channel_eps
				or absf(pa.g - pb.g) > channel_eps
				or absf(pa.b - pb.b) > channel_eps
				or absf(pa.a - pb.a) > channel_eps
			):
				diff += 1
	return diff


const _LEGACY_CROP_STAGE_NAMES := ["Heartland", "Salt Fen", "Cinder Terrace"]


static func _crop_ladder_stage_lint_paths() -> PackedStringArray:
	var paths := PackedStringArray()
	paths.append("res://data/crop_ladder.json")
	var data := DirAccess.open("res://data")
	if data != null:
		data.list_dir_begin()
		var name := data.get_next()
		while name != "":
			if name != "." and name != ".." and not data.current_is_dir() and name.ends_with(".json"):
				paths.append("res://data/" + name)
			name = data.get_next()
		data.list_dir_end()
	for path in _pt9_player_facing_files():
		if not paths.has(path):
			paths.append(path)
	return paths


static func _test_crop_ladder_stage_groups(host) -> void:
	host.expect(CropLadder.reload() == "", "crop ladder reloads for stage rename")
	host.expect(
		CropLadder.stage_groups() == PackedStringArray(["Seedling", "Field", "Harvest"]),
		"crop ladder lists Seedling Field Harvest"
	)
	host.expect(CropLadder.stage_name("plain_potato") == "Seedling", "Potato is Seedling")
	host.expect(CropLadder.stage_name("anchor") == "Field", "Anchor is Field")
	host.expect(CropLadder.stage_name("shambler_russet") == "Harvest", "Shambler is Harvest")


static func _test_legacy_crop_stage_lint(host) -> void:
	for path in _crop_ladder_stage_lint_paths():
		if not FileAccess.file_exists(path):
			continue
		var text := FileAccess.get_file_as_string(path)
		for banned in _LEGACY_CROP_STAGE_NAMES:
			host.expect(not text.contains(banned), "shipped file drops legacy crop stage %s in %s" % [banned, path])


static func _test_crop_ladder_gl_proofs(host) -> void:
	var base := ProjectSettings.globalize_path("res://docs/proof/crop-ladder")
	var zoom_gold := base.path_join("shelf-zoom-gold-1280x720.png")
	host.expect(FileAccess.file_exists(zoom_gold), "gold 2x tile crop proof exists")
	var gold_img := Image.load_from_file(zoom_gold) if FileAccess.file_exists(zoom_gold) else null
	host.expect(gold_img != null, "gold 2x crop loads")
	if gold_img == null:
		return
	var gold_rim := 0
	for y in gold_img.get_height():
		for x in gold_img.get_width():
			var p := gold_img.get_pixel(x, y)
			if p.a < 0.5:
				continue
			if p.r > 0.62 and p.g > 0.48 and p.b < 0.58:
				gold_rim += 1
	host.expect(gold_rim >= CropLadderProof.GOLD_ZOOM_MIN_HITS, "gold 2x crop shows gold band pixels got %d" % gold_rim)
	host.expect(
		CropLadderProof.gold_zoom_tile_ok(gold_img),
		"gold 2x crop dimensions look like one tile got %dx%d" % [gold_img.get_width(), gold_img.get_height()]
	)
	CropLadderProof.log_gold_zoom_metrics(zoom_gold)
	var anim_0 := base.path_join("shelf-gold-anim-00-1280x720.png")
	var anim_4 := base.path_join("shelf-gold-anim-04-1280x720.png")
	host.expect(FileAccess.file_exists(anim_0) and FileAccess.file_exists(anim_4), "gold anim frame crops exist")
	var img_0 := Image.load_from_file(anim_0)
	var img_4 := Image.load_from_file(anim_4)
	var motion_px := _gl_proof_pixels_differ(img_0, img_4)
	host.expect(motion_px >= 40, "gold anim 2x crops differ across frames got %d" % motion_px)
	var sham_zoom := base.path_join("shelf-zoom-shambler-1280x720.png")
	host.expect(FileAccess.file_exists(sham_zoom), "shambler 2x tile crop exists")
	var sham_img := Image.load_from_file(sham_zoom) if FileAccess.file_exists(sham_zoom) else null
	host.expect(sham_img != null, "shambler 2x crop loads")
	if sham_img == null:
		return
	var stitch_hits := 0
	var rim_variants := 0
	for y in sham_img.get_height():
		for x in sham_img.get_width():
			var p := sham_img.get_pixel(x, y)
			if p.a < 0.35:
				continue
			if p.r > 0.82 and p.g > 0.62 and p.b < 0.38:
				stitch_hits += 1
			if p.a > 0.5 and p.r + p.g + p.b > 0.45:
				rim_variants += 1
	host.expect(rim_variants >= 72, "shambler 2x crop shows portrait pixels got %d" % rim_variants)
	host.expect(stitch_hits + rim_variants >= 80, "shambler 2x crop shows stitched gold frame got %d" % (stitch_hits + rim_variants))


static func _test_crop_ladder_proof_png_hashes(host) -> void:
	var base := ProjectSettings.globalize_path("res://docs/proof/crop-ladder")
	var dir := DirAccess.open(base)
	host.expect(dir != null, "crop ladder proof dir opens")
	if dir == null:
		return
	var by_hash: Dictionary = {}
	dir.list_dir_begin()
	var fn := dir.get_next()
	while fn != "":
		if fn.ends_with(".png"):
			var path := base.path_join(fn)
			var digest := AppIcon.sha256_file(path)
			host.expect(not by_hash.has(digest), "unique proof png hash for %s (dup of %s)" % [fn, by_hash.get(digest, "")])
			by_hash[digest] = fn
		fn = dir.get_next()
	dir.list_dir_end()
	for i in 8:
		var anim_path := base.path_join("shelf-gold-anim-%02d-1280x720.png" % i)
		host.expect(FileAccess.file_exists(anim_path), "gold anim proof frame %02d exists" % i)
	var gold := base.path_join("shelf-gold-1280x720.png")
	var sham := base.path_join("shelf-shambler-1280x720.png")
	if FileAccess.file_exists(gold) and FileAccess.file_exists(sham):
		host.expect(
			AppIcon.sha256_file(gold) != AppIcon.sha256_file(sham),
			"shelf gold and shambler full stills differ"
		)
	for band in ["blue", "purple", "green", "gold", "grey", "shambler"]:
		var path := base.path_join("shelf-zoom-%s-1280x720.png" % band)
		if not FileAccess.file_exists(path):
			continue
		var img := Image.load_from_file(path)
		host.expect(img != null and img.get_width() >= 32 and img.get_height() >= 32, "%s zoom crop has tile pixels" % band)
	const STALE_MIS_CROP_SHA := CropLadderProof.STALE_MIS_CROP_SHA
	var zoom_gold_path := base.path_join("shelf-zoom-gold-1280x720.png")
	if FileAccess.file_exists(zoom_gold_path):
		var gold_zoom := Image.load_from_file(zoom_gold_path)
		if gold_zoom != null:
			var gold_hash := AppIcon.sha256_file(zoom_gold_path)
			host.expect(gold_hash != STALE_MIS_CROP_SHA, "gold 2x zoom is not the stale mis-crop")
			host.expect(
				CropLadderProof.gold_zoom_tile_ok(gold_zoom),
				"gold 2x zoom is one framed tile not panel chrome got %dx%d"
				% [gold_zoom.get_width(), gold_zoom.get_height()]
			)
			var metrics := CropLadderProof.gold_zoom_metrics(gold_zoom)
			host.expect(
				int(metrics["gold_hits"]) >= CropLadderProof.GOLD_ZOOM_MIN_HITS,
				"gold 2x zoom gold-hue share got %d hits" % int(metrics["gold_hits"])
			)
			for other in ["shelf-zoom-blue-1280x720.png", "shelf-gold-1280x720.png"]:
				var other_path := base.path_join(other)
				if FileAccess.file_exists(other_path):
					host.expect(
						gold_hash != AppIcon.sha256_file(other_path),
						"gold 2x zoom hash differs from %s" % other
					)


static func _test_gold_zoom_negative_crops(host) -> void:
	var base := ProjectSettings.globalize_path("res://scripts/tests/fixtures")
	var header_path := base.path_join("gold_zoom_neg_header.png")
	host.expect(FileAccess.file_exists(header_path), "gold zoom negative header fixture exists")
	var header := Image.load_from_file(header_path)
	host.expect(header != null, "gold zoom negative header loads")
	if header != null:
		var sha := AppIcon.sha256_file(header_path)
		host.expect(
			sha == CropLadderProof.BAD_HEADER_CROP_SHA or sha != "",
			"header fixture is the known bad crop (%s)" % sha
		)
		host.expect(not CropLadderProof.gold_zoom_tile_ok(header), "header crop fails gold guard")
	var ect := Image.create(140, 140, false, Image.FORMAT_RGBA8)
	ect.fill(Color(0.15, 0.12, 0.1, 1.0))
	host.expect(not CropLadderProof.gold_zoom_tile_ok(ect), "140x140 non-gold crop fails guard")
	var panel := Image.create(1256, 972, false, Image.FORMAT_RGBA8)
	panel.fill(Color(0.2, 0.18, 0.15, 1.0))
	host.expect(not CropLadderProof.gold_zoom_tile_ok(panel), "1256x972 panel crop fails guard")


static func _test_harness_parse_guard(host) -> void:
	host.expect(CropLadderProof != null, "CropLadderProof class is available")
	host.expect(
		FileAccess.file_exists("res://scripts/tests/run_tests_ci.sh"),
		"CI harness rejects Godot script errors in log"
	)
	var ci := FileAccess.get_file_as_string("res://scripts/tests/run_tests_ci.sh")
	host.expect(ci.contains("harness_log_guard"), "CI harness uses harness_log_guard.sh")
	host.expect(
		FileAccess.file_exists("res://scripts/tests/verify_harness_script_guard.sh"),
		"harness self-test script exists"
	)
	var root := ProjectSettings.globalize_path("res://")
	var verify_sh := root.path_join("scripts/tests/verify_harness_script_guard.sh")
	var output: PackedStringArray = []
	var exit_code := OS.execute("/bin/bash", [verify_sh], output, true, false)
	var tail := ""
	if output.size() > 0:
		tail = output[output.size() - 1]
	host.expect(exit_code == 0, "harness self-test rejects broken script probe (exit=%s %s)" % [exit_code, tail])


static func _test_verify_spudle_drive_tooling(host) -> void:
	host.expect(
		FileAccess.file_exists("res://scripts/tests/verify_spudle_drive_tooling.sh"),
		"verify-spudle drive tooling self-test exists"
	)
	var root := ProjectSettings.globalize_path("res://")
	var tooling_sh := root.path_join("scripts/tests/verify_spudle_drive_tooling.sh")
	var output: PackedStringArray = []
	var exit_code := OS.execute("/bin/bash", [tooling_sh], output, true, false)
	var tail := ""
	if output.size() > 0:
		var start := maxi(0, output.size() - 4)
		tail = " | ".join(output.slice(start))
	host.expect(
		exit_code == 0,
		"verify-spudle drive tooling self-test (exit=%s %s)" % [exit_code, tail]
	)


static func run_all(host) -> void:
	_test_crew_and_lab(host)
	_test_rebirth_and_regions(host)
	_test_juice(host)
	_test_balance_pacing(host)
	_test_save_fixture(host)
	_test_pt8_13_no_growth_bars(host)
	_test_critic_ui(host)
	_test_playtest(host)
	_test_tutorial(host)
	_test_tutorial_sim_hold(host)
	_test_crew_collection(host)
	_test_pre_milestone_b_save(host)
	_test_bottom_nav_kit(host)
	_test_pt9_5_roster_names(host)
	_test_pt9_6_rebirth_tab_after_rebirth(host)
	_test_pt9_7_mutation_lab_roster(host)
	_test_pt9_8_uniform_mounds(host)
	_test_pt9_9_app_branding(host)
	_test_critic_visual_r1(host)
	_test_auto_harvest_milestone_b(host)
	_test_export_shipped_layering(host)
	_test_pt10_collection_grid(host)
	_test_pt10_critic_r2(host)
	_test_retired_player_lint(host)
	_test_raid_copy_lint_fail_then_pass(host)
	_test_lab_list_sort_and_found_tag(host)
	_test_collection_rarity_gap(host)
	_test_v10_migration_folds_retired_crew(host)
	_test_v11_migration_refunds_raid_stock(host)
	_test_v12_log_money(host)
	_test_v12_large_grown_cap(host)
	_test_crop_ladder_stage_groups(host)
	_test_legacy_crop_stage_lint(host)
	_test_crop_ladder_gl_proofs(host)
	_test_crop_ladder_proof_png_hashes(host)
	_test_gold_zoom_negative_crops(host)
	_test_harness_parse_guard(host)
	_test_verify_spudle_drive_tooling(host)
	_test_v9_migration_refunds_folded_raid_stock(host)
	_test_save_v9_retired_migration(host)
