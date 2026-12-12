extends RefCounted

class_name EconomyTests

static func _test_format(host) -> void:
	host.expect(BigNumber.format(0.0) == "0", "format zero")
	host.expect(BigNumber.format(999.0) == "999", "format below K")
	host.expect(BigNumber.format(12.5) == "12.5", "format one decimal")
	host.expect(BigNumber.format(1500.0) == "1.50K", "format thousands")
	host.expect(BigNumber.format(1000000.0) == "1.00M", "format millions")
	host.expect(BigNumber.format(1500000000.0) == "1.50B", "format billions")
	host.expect(BigNumber.format(-1500.0) == "-1.50K", "format negative")
	host.expect(BigNumber.format(12345.0) == "12.3K", "format three sig figs")
	host.expect(BigNumber.format(LogMoney.from_parts(1.0, 15)) == "1.00q", "format quadrillion suffix")
	host.expect(BigNumber.format(LogMoney.from_parts(1.0, 18)) == "1.00Q", "format quintillion suffix")
	host.expect(BigNumber.format(LogMoney.from_parts(1.0, 21)) == "1.00s", "format sextillion suffix")
	host.expect(BigNumber.format(LogMoney.from_parts(1.0, 24)) == "1.00S", "format septillion suffix")
	host.expect(BigNumber.format(LogMoney.from_parts(1.0, 30)) == "1.00e30", "format short past suffix list uses scientific")
	host.expect(BigNumber.format(LogMoney.from_parts(1.0, 30), "letters") == "1.00ab", "format letters at 1e30")


static func _test_growth_and_collect(host) -> void:
	var cat: Catalog = host.fixture()
	host.expect(cat.error == "", "fixture catalog loads")
	var state := Farm.new_game(cat)
	host.expect(state.plots.size() == 2, "new game opens starting plots")
	Farm.advance(cat, state, 3.0)
	var early := Farm.collect_plot(cat, state, 0)
	host.expect(not bool(early.ok), "unready plot pays nothing")
	host.expect_near(state.fertilizer, 0.0, "unready collect keeps fertilizer")
	Farm.advance(cat, state, 7.0)
	host.expect(Farm.is_ready(cat, state, 0), "plot is ready at its grow time")
	var paid := Farm.collect_plot(cat, state, 0)
	host.expect(bool(paid.ok), "ready plot collects")
	host.expect_near(float(paid.fertilizer), 2.0, "collect pays crop fertilizer")
	host.expect_near(float(paid.coins), 1.0, "collect pays crop coins")
	host.expect_near(state.fertilizer, 2.0, "wallet receives fertilizer")
	var again := Farm.collect_plot(cat, state, 0)
	host.expect(not bool(again.ok), "second collect without growth pays nothing")
	host.expect_near(state.fertilizer, 2.0, "second collect does not double fertilizer")
	Farm.advance(cat, state, 10.0)
	Farm.advance(cat, state, 50.0)
	host.expect(Farm.is_ready(cat, state, 0), "online growth waits at ready")
	var one := Farm.collect_plot(cat, state, 0)
	var payout: Dictionary = Farm.payout(cat, state, str(state.plots[0].crop_id))
	host.expect_near(float(one.fertilizer), float(payout.fertilizer), "waiting plot pays a single harvest")


static func _test_costs_and_effects(host) -> void:
	var cat: Catalog = host.fixture()
	var state := Farm.new_game(cat)
	host.expect_near(Farm.cost(cat, state, "plots"), 10.0, "first cost is the base")
	state.coins = 10.0
	host.expect(Farm.can_buy(cat, state, "plots"), "exact coins can buy")
	var bought := Farm.buy(cat, state, "plots")
	host.expect(bool(bought.ok), "buy spends")
	host.expect_near(state.coins, 0.0, "buy subtracts the cost")
	host.expect(Farm.level(state, "plots") == 1, "buy raises the level")
	host.expect(Farm.plot_count(cat, state) == 3, "plot upgrade opens a plot")
	host.expect(state.plots.size() == 3, "new plot is in the state")
	host.expect_near(Farm.cost(cat, state, "plots"), 20.0, "cost scales by growth")
	var broke := Farm.buy(cat, state, "plots")
	host.expect(not bool(broke.ok), "short wallet cannot buy")
	host.expect(Farm.level(state, "plots") == 1, "failed buy keeps the level")
	host.expect_near(state.coins, 0.0, "failed buy keeps the coins")
	state.coins = 1000.0
	Farm.buy(cat, state, "plots")
	host.expect(Farm.level(state, "plots") == 2, "second plot buy lands")
	host.expect(Farm.cost(cat, state, "plots") < 0.0, "maxed upgrade has no cost")
	host.expect(not Farm.can_buy(cat, state, "plots"), "maxed upgrade cannot be bought")
	var capped := Farm.buy(cat, state, "plots")
	host.expect(not bool(capped.ok), "buying maxed again changes nothing")
	host.expect(Farm.level(state, "plots") == 2, "maxed level stays")

	var speed := Farm.new_game(cat)
	speed.fertilizer = 5.0
	host.expect_near(Farm.grow_duration(cat, speed, "spud_a"), 10.0, "base grow duration")
	host.expect(bool(Farm.buy(cat, speed, "speed").ok), "speed upgrade buys")
	host.expect_near(Farm.grow_duration(cat, speed, "spud_a"), 5.0, "speed upgrade halves grow time")
	Farm.advance(cat, speed, 5.0)
	host.expect(Farm.is_ready(cat, speed, 0), "faster plot is ready on the new timer")

	var rich := Farm.new_game(cat)
	rich.coins = 8.0
	rich.fertilizer = 100.0
	Farm.buy(cat, rich, "yield")
	Farm.buy(cat, rich, "gray")
	Farm.advance(cat, rich, 10.0)
	var paid := Farm.collect_plot(cat, rich, 0)
	host.expect_near(float(paid.fertilizer), 6.0, "flat fertilizer are multiplied by yield")
	host.expect_near(float(paid.coins), 2.0, "yield doubles coin payout")


static func _test_offline_cap(host) -> void:
	var cat: Catalog = host.fixture()
	var state := Farm.new_game(cat)
	var report := Farm.apply_offline(cat, state, 250.0)
	host.expect(bool(report.capped), "offline time above the cap is marked capped")
	host.expect_near(float(report.applied_seconds), 100.0, "offline apply stops at the cap")
	var expected: Dictionary = host._capped_offline_wallet(cat, state, 100.0)
	host.expect(int(report.cycles) >= 1, "capped offline completes cycles")
	host.expect_near(float(report.fertilizer), float(expected.fertilizer), "capped offline fertilizer")
	host.expect_near(float(report.coins), float(expected.coins), "capped offline coins")
	host.expect_near(state.fertilizer, float(expected.fertilizer), "offline fertilizer land in the wallet")
	var longer := Farm.new_game(cat)
	longer.fertilizer = 4.0
	Farm.buy(cat, longer, "nap")
	host.expect_near(Farm.offline_cap(cat, longer), 150.0, "nap upgrade raises the cap")
	var raised := Farm.apply_offline(cat, longer, 1000.0)
	host.expect_near(float(raised.applied_seconds), 150.0, "raised cap is what gets applied")


static func _test_resume_is_stable(host) -> void:
	var cat: Catalog = host.fixture()
	var state := Farm.new_game(cat)
	state.saved_at = 1000
	var first := Farm.resume(cat, state, 1030)
	host.expect(int(first.cycles) > 0, "resume banks the gap")
	var fertilizer: Variant = state.fertilizer
	var coins: Variant = state.coins
	var second := Farm.resume(cat, state, 1030)
	host.expect(int(second.cycles) == 0, "resume at the same timestamp banks nothing")
	host.expect_near(state.fertilizer, fertilizer, "second resume keeps fertilizer")
	host.expect_near(state.coins, coins, "second resume keeps coins")
	host.expect(state.saved_at == 1030, "resume stamps the timestamp it applied")


static func _test_save_round_trip(host) -> void:
	var cat: Catalog = host.fixture()
	var state := Farm.new_game(cat)
	state.fertilizer = 12.5
	state.coins = 3.0
	state.saved_at = 50
	state.upgrade_levels["plots"] = 1
	Farm._ensure_plots(cat, state)
	state.plots[0].elapsed = 4.25
	var path := "/tmp/spudle-test-save.json"
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	DirAccess.remove_absolute(path + ".tmp")
	host.expect(SaveGame.write(state, path), "save writes")
	host.expect(FileAccess.file_exists(path), "save file exists")
	host.expect(not FileAccess.file_exists(path + ".tmp"), "temp save is not left behind")
	var loaded := SaveGame.load_or_new(cat, path)
	host.expect_near(loaded.fertilizer, 12.5, "load keeps fertilizer")
	host.expect_near(loaded.coins, 3.0, "load keeps coins")
	host.expect(loaded.saved_at == 50, "load keeps timestamp")
	host.expect(Farm.level(loaded, "plots") == 1, "load keeps upgrade level")
	host.expect_near(float(loaded.plots[0].elapsed), 4.25, "load keeps plot progress")
	loaded.fertilizer = 99.0
	host.expect(SaveGame.write(loaded, path), "second save writes")
	var again := SaveGame.load_or_new(cat, path)
	host.expect_near(again.fertilizer, 99.0, "second save replaces the first")
	host.expect_near(again.coins, 3.0, "second save keeps coins")
	var junk := {"version": 99, "fertilizer": 5}
	var rejected = Farm.from_dict(cat, junk)
	host.expect(rejected == null, "unknown save version is rejected")
	DirAccess.remove_absolute(path)


static func _test_bad_catalog(host) -> void:
	var rules := {
		"starting_plots": 1,
		"max_plots": 2,
		"base_offline_seconds": 10.0,
		"autosave_seconds": 15.0,
		"starting_fertilizer": 0.0,
		"starting_coins": 0.0,
		"plot_crop_pattern": ["spud_a"],
		"crew_stock_cap": 24,
	}
	var crops: Array = [
		{"id": "spud_a", "name": "A", "grow_seconds": 10.0, "fertilizer": 1.0, "coins": 1.0},
	]
	var bad: Array = [
		{"id": "nope", "name": "Nope", "description": "", "currency": "coins", "base_cost": 1.0, "cost_growth": 1.5, "max_level": 0, "effect": "battle_damage", "per_level": 1.0},
	]
	var cat := Catalog.from_parts(rules, crops, bad, [], [], [], [])
	host.expect(cat.error.begins_with("unknown effect"), "unknown effect is rejected")
	var dup_crops: Array = crops.duplicate(true)
	dup_crops.append({"id": "spud_a", "name": "A2", "grow_seconds": 4.0, "fertilizer": 1.0, "coins": 1.0})
	var dup := Catalog.from_parts(rules, dup_crops, [
		{"id": "ok", "name": "Ok", "description": "", "currency": "coins", "base_cost": 1.0, "cost_growth": 1.5, "max_level": 0, "effect": "coin_flat", "per_level": 1.0},
	], [], [], [], [])
	host.expect(dup.error.begins_with("duplicate crop"), "duplicate crop id is rejected")


static func _test_shipped_catalog(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "shipped catalog loads: " + cat.error)
	if cat.error != "":
		return
	host.expect(cat.crop_order.size() >= 3, "at least 3 crops")
	host.expect(cat.upgrade_order.size() >= 6, "at least 6 upgrades")
	host.expect(cat.buildings.size() >= 4, "buildings catalog is present")
	host.expect(int(cat.rules.crew_stock_cap) == 24, "crew stock cap is 24")
	host.expect(cat.zombie_types.size() >= 3, "zombie types catalog is present")
	var state := Farm.new_game(cat)
	host.expect(state.plots.size() == int(cat.rules.starting_plots), "shipped new game matches starting plots")
	host.expect(GameTitle.NAME == "Spudle", "title constant")


static func _test_format_shop(host) -> void:
	host.expect(BigNumber.format_shop(12.5) == "13", "shop short rounds under 1K")
	host.expect(BigNumber.format_shop(438050000000000.0) == "438T", "shop short drops decimals at T")
	host.expect(BigNumber.format_shop(1630000000000000.0) == "2q", "shop short rounds suffix roll")
	host.expect(BigNumber.format_shop(1500.0) == "2K", "shop short rounds thousands")
	host.expect(BigNumber.format(12.5) == "12.5", "wallet short keeps one decimal")
	host.expect(BigNumber.format_shop(1500.0, "scientific") == "2e3", "shop scientific integer mantissa")
	host.expect(BigNumber.format_shop(12.5, "scientific") == "13", "shop scientific under 1K is whole")
	host.expect(BigNumber.format_shop(1500000.0, "engineering") == "2e6", "shop engineering integer mantissa")
	host.expect(BigNumber.format_shop(100000.0, "engineering") == "100e3", "shop engineering 100e3 mantissa")
	host.expect(BigNumber.format_shop(12000.0, "engineering") == "12e3", "shop engineering 12e3 mantissa")
	host.expect(BigNumber.format_shop(999500.0, "engineering") == "1e6", "shop engineering 1000-roll to next exponent")


static func _test_number_modes(host) -> void:
	host.expect(BigNumber.format(1500.0, "scientific") == "1.50e3", "scientific thousands")
	host.expect(BigNumber.format(1500000.0, "engineering") == "1.50e6", "engineering millions")
	host.expect(BigNumber.format(12.5, "scientific") == "1.25e1", "scientific small")
	host.expect(BigNumber.format(0.0, "scientific") == "0", "scientific zero")
	host.expect(BigNumber.format(-1500.0, "scientific") == "-1.50e3", "scientific negative")
	host.expect(BigNumber.format(1500.0) == "1.50K", "default format stays short")


static func _test_notation_matrix(host) -> void:
	var modes := ["short", "letters", "scientific", "engineering"]
	for exp in range(3, 61, 3):
		var money := LogMoney.from_parts(1.0, exp)
		for mode in modes:
			var wallet := BigNumber.format(money, mode)
			host.expect(wallet != "", "format %s at 1e%d" % [mode, exp])
			var shop := BigNumber.format_shop(money, mode)
			host.expect(shop != "", "format_shop %s at 1e%d" % [mode, exp])
	host.expect(
		BigNumber.format(LogMoney.from_parts(9.999, 26), "letters") == "1.00aa",
		"999.9 S rolls to 1 aa in letters"
	)
	host.expect(
		BigNumber.format(LogMoney.from_parts(9.999, 26), "short") == "1.00e27",
		"999.9 S rolls to scientific in short mode"
	)
	host.expect(BigNumber.format(LogMoney.from_parts(1.5, 3), "letters") == "1.50K", "letters below 1e27 matches short")
	host.expect(BigNumber.format_shop(LogMoney.from_parts(1.5, 27), "letters") == "2aa", "letters shop at 1e27")
	host.expect(BigNumber.format_shop(1500.0, "letters") == "2K", "letters shop below 1e27")
	var path := "/tmp/spudle-settings-format.cfg"
	DirAccess.remove_absolute(path)
	GameSettings.save_to(GameSettings.defaults(), path)
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("gameplay", "number_format", "nope")
	cfg.save(path)
	var after := GameSettings.load_from(path)
	host.expect(after.number_format == "short", "unknown saved format falls back to short")
	DirAccess.remove_absolute(path)



static func _test_upgrade_batch(host) -> void:
	var cat: Catalog = host.fixture()
	var state := Farm.new_game(cat)
	state.fertilizer = 1e9
	var single := Farm.cost(cat, state, "speed")
	host.expect(single > 0.0, "batch fixture has a speed price")
	var quote5 := Farm.quote_batch(cat, state, "speed", 5, false)
	host.expect(int(quote5.quantity) == 5, "a 5x quote buys five levels")
	var sim_cost := 0.0
	var sim := state.clone()
	for _i in 5:
		var price := Farm.cost(cat, sim, "speed")
		sim_cost += price
		sim.fertilizer = LogMoney.parse(sim.fertilizer).sub(price)
		sim.upgrade_levels["speed"] = Farm.level(sim, "speed") + 1
	host.expect_near(float(quote5.total_cost), sim_cost, "batch quote sums the cost curve")
	var poor := Farm.new_game(cat)
	var bumped := poor.clone()
	bumped.upgrade_levels["speed"] = 1
	var second := Farm.cost(cat, bumped, "speed")
	poor.fertilizer = single + second - 0.01
	var partial := Farm.quote_batch(cat, poor, "speed", 5, false)
	host.expect(int(partial.quantity) == 1, "batch stops when funds run out")
	poor = Farm.new_game(cat)
	poor.fertilizer = single + second + 0.01
	partial = Farm.quote_batch(cat, poor, "speed", 5, false)
	host.expect(int(partial.quantity) == 2, "batch buys two when two are affordable")
	var bought := Farm.buy_batch(cat, poor, "speed", 5, false)
	host.expect(int(bought.quantity) == 2, "batch buy matches the partial quote")
	var maxed := Farm.new_game(cat)
	maxed.coins = 1e12
	var cap: Dictionary = cat.upgrades["plots"]
	var cap_lv := int(cap.max_level)
	var max_q := Farm.quote_batch(cat, maxed, "plots", 0, true)
	host.expect(int(max_q.quantity) == cap_lv, "max buys through the level cap")
	var max_buyer := Farm.new_game(cat)
	max_buyer.fertilizer = 1e12
	var max_quote := Farm.quote_batch(cat, max_buyer, "speed", 0, true)
	var max_qty := int(max_quote.quantity)
	host.expect(max_qty > 5, "max quote returns many levels")
	var fertilizer_before: Variant = max_buyer.fertilizer
	var lv_before := Farm.level(max_buyer, "speed")
	var max_purchase := Farm.buy_batch(cat, max_buyer, "speed", max_qty, false)
	host.expect(int(max_purchase.quantity) == max_qty, "buy uses the max quote quantity exactly")
	host.expect(Farm.level(max_buyer, "speed") == lv_before + max_qty, "max purchase applies every quoted level")


static func _test_batch_max_quote_matches_mode(host) -> void:
	var cat: Catalog = host.fixture()
	var state := Farm.new_game(cat)
	state.fertilizer = 1e9
	var five := Farm.quote_batch(cat, state, "speed", 5, false)
	var maxed := Farm.quote_batch(cat, state, "speed", 0, true)
	host.expect(int(maxed.quantity) > int(five.quantity), "max mode quotes more than 5x")
	var requote := Farm.quote_batch(cat, state, "speed", 0, true)
	host.expect(int(requote.quantity) == int(maxed.quantity), "shell max path requotes the same qty")
	var bought := Farm.buy_batch(cat, state, "speed", int(maxed.quantity), false)
	host.expect(int(bought.quantity) == int(maxed.quantity), "purchase buys the full max quote")


static func _test_rarity_no_economy_bonus(host) -> void:
	var cat: Catalog = Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	if not cat.crops.has("shambler_russet") or not cat.crops.has("anchor"):
		return
	var common := Farm.grow_duration(cat, state, "shambler_russet")
	var uncommon := Farm.grow_duration(cat, state, "anchor")
	var pay_a: Dictionary = Farm.payout(cat, state, "shambler_russet")
	var pay_b: Dictionary = Farm.payout(cat, state, "anchor")
	host.expect_near(common, float(cat.crops.shambler_russet.grow_seconds), "common grow ignores rarity")
	host.expect_near(uncommon, float(cat.crops.anchor.grow_seconds), "uncommon grow ignores rarity")
	host.expect(
		float(cat.crops.shambler_russet.fertilizer) != float(cat.crops.anchor.fertilizer)
			or str(cat.crops.shambler_russet.rarity) != str(cat.crops.anchor.rarity),
		"fixture crops differ by design"
	)
	host.expect_near(float(pay_a.fertilizer), float(cat.crops.shambler_russet.fertilizer), "common pay uses crop fertilizer only")
	host.expect_near(float(pay_b.fertilizer), float(cat.crops.anchor.fertilizer), "uncommon pay uses crop fertilizer only")


static func _test_harvest_one_per_worker(host) -> void:
	var cat: Catalog = Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	state.crew["harvest"] = {"shambler_russet": 2}
	for i in Farm.plot_count(cat, state):
		var plot: Dictionary = state.plots[i]
		plot.elapsed = Farm.grow_duration(cat, state, str(plot.crop_id))
	var n := Workers.live_scoop(cat, state)
	host.expect(n <= 2, "live scoop harvests at most one plot per worker")
	host.expect(n == 2, "two workers scoop two ripe plots in one tick")


static func _test_log_money_and_upgrade(host) -> void:
	var huge := LogMoney.from_parts(1.0, 30)
	var back := LogMoney.parse(huge.to_dict())
	host.expect(back.exp == 30 and is_equal_approx(back.sig, 1.0), "1e30 round trips through a save dict")
	host.expect(huge.add(1.0).eq_approx(huge), "a small addend drops beside 1e30")
	host.expect(huge.gt(LogMoney.from_parts(1.0, 20)), "1e30 is greater than 1e20")
	host.expect(LogMoney.from_number(5.0).sub(3.0).eq_approx(2.0), "small money subtracts")
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		host.expect(false, "upgrade catalog loads " + cat.error)
		return
	var state := Farm.new_game(cat)
	state.upgrade_levels["faster_rot"] = 2
	state.rebirth_levels["old_soil"] = 1
	state.farm_value = CropLadder.upgrade_goal(1)
	host.expect(Farm.can_upgrade_farm(cat, state), "the farm can upgrade when the goal is met")
	host.expect(not Farm.can_upgrade_farm(cat, Farm.new_game(cat)), "a fresh farm cannot upgrade")
	var result := Farm.upgrade_farm(cat, state)
	host.expect(bool(result.ok), "upgrade farm succeeds")
	host.expect(state.farm_tier_index == 1, "upgrade farm bumps the tier")
	host.expect(Farm.field_crop_id(cat, state) == "specs", "the field grows the next crop")
	host.expect(str(state.plots[0].crop_id) == "specs", "plots replant onto the new crop")
	host.expect(int(state.upgrade_levels.get("faster_rot", 0)) == 2, "upgrade farm keeps shop levels")
	host.expect(int(state.rebirth_levels.get("old_soil", 0)) == 1, "upgrade farm keeps rebirth levels")
	host.expect(LogMoney.parse(state.fertilizer).eq_approx(0.0), "upgrade farm resets fertilizer")
	host.expect(LogMoney.parse(state.farm_value).eq_approx(0.0), "upgrade farm resets the shelf meter")
	host.expect(bool(state.unlocked.get("specs", false)), "upgrade farm puts the new crop on the shelf")
	var ladder: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/crop_ladder.json"))
	var crops: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/crops.json"))
	host.expect(typeof(ladder) == TYPE_DICTIONARY and typeof(crops) == TYPE_ARRAY, "ladder files parse")
	if typeof(ladder) != TYPE_DICTIONARY or typeof(crops) != TYPE_ARRAY:
		return
	var by_id := {}
	for row in crops:
		by_id[str(row.get("id", ""))] = row
	for row in ladder.get("tiers", []):
		var id := str(row.get("crop_id", ""))
		var crop: Dictionary = by_id.get(id, {})
		host.expect(is_equal_approx(float(crop.get("fertilizer", -1)), float(row.get("fertilizer", -2))), id + " fertilizer match the ladder")
		host.expect(is_equal_approx(float(crop.get("coins", -1)), float(row.get("coins", -2))), id + " coins match the ladder")


static func _test_tier_band_pips(host) -> void:
	var want := {
		"plain_potato": {"band": "grey", "pip": 1},
		"specs": {"band": "grey", "pip": 2},
		"cannonball": {"band": "grey", "pip": 3},
		"ember": {"band": "green", "pip": 1},
		"brick": {"band": "green", "pip": 2},
		"deputy": {"band": "green", "pip": 3},
		"anchor": {"band": "blue", "pip": 1},
		"diggs": {"band": "blue", "pip": 2},
		"patch": {"band": "blue", "pip": 3},
		"tempo": {"band": "blue", "pip": 4},
		"riff": {"band": "purple", "pip": 1},
		"doc": {"band": "purple", "pip": 2},
		"souffle": {"band": "purple", "pip": 3},
		"caped_russet": {"band": "purple", "pip": 4},
		"spudnik": {"band": "gold", "pip": 1},
		"wizzle": {"band": "gold", "pip": 2},
		"shambler_russet": {"band": "gold", "pip": 3},
	}
	host.expect(CropLadder.count() == 17, "ladder has 17 tiers")
	for i in CropLadder.count():
		var id := CropLadder.crop_id_for(i)
		host.expect(want.has(id), id + " is in the tier pip table")
		if not want.has(id):
			continue
		var row: Dictionary = want[id]
		host.expect(CropLadder.band(id) == str(row.band), id + " band id")
		host.expect(CropLadder.pip_in_band(id) == int(row.pip), id + " pip in band")
		var style := CropLadder.frame_style(id)
		host.expect(str(style.get("rim", "")) != "", id + " has a data rim color")
	host.expect(bool(CropLadder.frame_style("shambler_russet").get("stitched", false)), "shambler uses stitched frame data")


static func _test_shelf_ladder_order(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		host.expect(false, "shelf order catalog loads")
		return
	var state := Farm.new_game(cat)
	state.unlocked["specs"] = true
	state.unlocked["shambler_russet"] = true
	var rows: Array = CrewInfo.collection_rows(cat, state)
	host.expect(rows.size() == CropLadder.count(), "shelf lists every ladder tier")
	for i in rows.size():
		var row: Dictionary = rows[i]
		host.expect(CropLadder.index_of(str(row.get("id", ""))) == i, "shelf row %d is ladder order" % i)
	host.expect(str(rows[0].get("id", "")) == "plain_potato", "shelf starts at Potato")
	host.expect(str(rows[16].get("id", "")) == "shambler_russet", "shelf ends at Shambler")


static func _test_tier_perks(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	host.expect(CropLadder.tier_effect_total(state, "lab_cost_mult") == 0.0, "no lab perk before unlock")
	state.unlocked["specs"] = true
	host.expect(is_equal_approx(CropLadder.tier_effect_total(state, "lab_cost_mult"), -0.05), "Specs cuts lab cost")
	host.expect(is_equal_approx(Lab.recipe_cost_mult(state), 0.95), "Specs lab mult is 0.95")
	state.unlocked["tempo"] = true
	host.expect(is_equal_approx(Farm.grow_multiplier(cat, state), 1.08), "Tempo speeds growth")
	state.unlocked["spudnik"] = true
	host.expect(is_equal_approx(Farm.offline_cap(cat, state) - float(cat.rules.base_offline_seconds), 3600.0), "Spudnik adds offline cap")
	host.expect(not Farm.tap_nudge_grow(cat, state, 0), "tap nudge waits for Cannonball")
	state.unlocked["cannonball"] = true
	state.plots[0].elapsed = 0.0
	host.expect(Farm.tap_nudge_grow(cat, state, 0), "Cannonball nudges a growing plot")
	host.expect(float(state.plots[0].elapsed) >= 6.0, "tap nudge advances elapsed")


static func _test_upgrade_farm_shop_button(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var settings := GameSettings.defaults()
	var state := Farm.new_game(cat)
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1280, 720)
	view.setup(cat, state, settings)
	view.refresh()
	var locked := view.find_child("UpgradeFarmButton", true, false) as Button
	host.expect(locked != null, "upgrade farm button shows on tier 0")
	host.expect(locked.disabled, "upgrade farm button is disabled when goal unmet")
	host.expect(locked.text.find("/") > 0, "locked upgrade shows progress fraction")
	state.farm_value = CropLadder.upgrade_goal(1)
	view.refresh()
	var ready := view.find_child("UpgradeFarmButton", true, false) as Button
	host.expect(ready != null and not ready.disabled, "upgrade farm button enables at goal")
	view.queue_free()


static func run_all(host) -> void:
	_test_format(host)
	_test_format_shop(host)
	_test_growth_and_collect(host)
	_test_costs_and_effects(host)
	_test_offline_cap(host)
	_test_resume_is_stable(host)
	_test_save_round_trip(host)
	_test_bad_catalog(host)
	_test_shipped_catalog(host)
	_test_number_modes(host)
	_test_notation_matrix(host)
	_test_upgrade_batch(host)
	_test_batch_max_quote_matches_mode(host)
	_test_rarity_no_economy_bonus(host)
	_test_harvest_one_per_worker(host)
	_test_log_money_and_upgrade(host)
	_test_tier_band_pips(host)
	_test_shelf_ladder_order(host)
	_test_tier_perks(host)
	_test_upgrade_farm_shop_button(host)
