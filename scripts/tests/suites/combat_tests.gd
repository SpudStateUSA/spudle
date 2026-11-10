extends RefCounted

class_name CombatTests

static func _test_battles(host) -> void:
	var long: Catalog = host._battle_catalog(12.0)
	host.expect(long.error == "", "battle fixture loads " + long.error)
	var town: Dictionary = long.towns[0]
	var plain := BattleSim.build(long, {"spud_a": 1}, town)
	host.expect_near(float(plain.units[0].x), 28.0, "farm spud starts one spacing in")
	host.expect_near(float(plain.units[1].x), 172.0, "dummy starts one spacing in from the far end")
	BattleSim.resolve(plain)
	host.expect(str(plain.outcome) == "win", "one spud beats the dummy")
	host.expect_near(float(plain.time), 8.0, "the walk and two swings take 8 seconds")
	host.expect_near(float(host._farm_unit(plain).hp), 7.0, "the dummy lands one hit before it falls")
	var rallied := BattleSim.build(long, {"spud_a": 1}, town)
	BattleSim.resolve(rallied, [{"time": 5.0, "rally": true}])
	host.expect(str(rallied.outcome) == "win", "rally still wins")
	host.expect_near(float(rallied.time), 6.0, "rally drops the dummy on the first swing")
	host.expect_near(float(host._farm_unit(rallied).hp), 10.0, "rally kills before the dummy swings")
	var cheered := BattleSim.build(long, {"spud_a": 1}, town)
	BattleSim.resolve(cheered, [{"time": 6.0, "cheer": true}])
	host.expect(str(cheered.outcome) == "win", "cheer still wins")
	host.expect_near(float(host._farm_unit(cheered).hp), 10.0, "cheer tops the spud back up")
	var short: Catalog = host._battle_catalog(6.0)
	var timed := BattleSim.build(short, {"spud_a": 1}, short.towns[0])
	BattleSim.resolve(timed)
	host.expect(str(timed.outcome) == "lose", "a short clock is a loss")
	host.expect_near(float(timed.time), 6.0, "timeout stamps the clock")
	host.expect_near(float(host._farm_unit(timed).hp), 7.0, "the spud is still standing at the timeout")

	var state := Farm.new_game(long)
	Farm.advance(long, state, 10.0)
	var paid := Farm.collect_plot(long, state, 0)
	host.expect(bool(paid.ok), "battle fixture can harvest")
	host.expect(state.grown == 1, "a scoop counts as grown")
	host.expect(int(state.army.get("spud_a", 0)) == 0, "harvest does not fill the pile")
	host.expect(not bool(Farm.collect_plot(long, state, 0).ok), "a second scoop without growth pays nothing")
	host.expect(state.grown == 1, "a missed scoop does not grow the pile")
	state.army["spud_a"] = 4
	var brains := state.brains
	Farm.advance(long, state, 10.0)
	var capped := Farm.collect_plot(long, state, 0)
	host.expect(bool(capped.ok), "a ripe plot still pays when the pile is full")
	host.expect(state.brains > brains, "a ripe plot still receives brains")
	host.expect(state.grown == 2, "a ripe plot still counts as grown")
	host.expect(Raid.army_total(state) == 4, "the pile is unchanged by harvest")

	var early := Farm.new_game(long)
	early.grown = 1
	early.army = {"spud_a": 1}
	host.expect(not bool(Raid.begin_raid(long, early, "alpha", {"spud_a": 1}).ok), "a raid before the grown mark is refused")
	early.grown = 2
	host.expect(not bool(Raid.begin_raid(long, early, "alpha", {"spud_a": 2}).ok), "a raid over the pile is refused")
	host.expect(int(early.army.spud_a) == 1, "a refused raid keeps the pile")
	host.expect(not bool(Raid.begin_raid(long, early, "beta", {"spud_a": 1}).ok), "the second town stays shut")
	var begun := Raid.begin_raid(long, early, "alpha", {"spud_a": 1})
	host.expect(bool(begun.ok), "an unlocked raid leaves")
	host.expect(int(early.army.get("spud_a", 0)) == 0, "the marching spud leaves the pile")
	var fight := BattleSim.build(long, {"spud_a": 1}, long.towns[0])
	BattleSim.resolve(fight)
	var before_brains := early.brains
	var before_coins := early.coins
	var receipt := Raid.settle_raid(long, early, fight)
	host.expect(bool(receipt.ok), "a finished raid pays")
	host.expect_near(early.brains, before_brains + 10.0, "a win pays the town brains")
	host.expect_near(early.coins, before_coins + 7.0, "a win pays the town coins")
	host.expect(int(early.battle_wins.get("alpha", 0)) == 1, "a win is recorded")
	host.expect_near(early.raid_wait, 10.0, "a win starts the walk home")
	host.expect(int(early.army.get("spud_a", 0)) == 1, "the survivor comes home")
	host.expect(str(receipt.unlocked) == "beta", "the next town opens")
	var paid_brains := early.brains
	host.expect(not bool(Raid.settle_raid(long, early, fight).ok), "paying twice is refused")
	host.expect_near(early.brains, paid_brains, "a second pay does not change brains")

	var loss_state := Farm.new_game(short)
	loss_state.grown = 2
	loss_state.army = {"spud_a": 1}
	host.expect(bool(Raid.begin_raid(short, loss_state, "alpha", {"spud_a": 1}).ok), "a doomed raid can still leave")
	var doom := BattleSim.build(short, {"spud_a": 1}, short.towns[0])
	BattleSim.resolve(doom)
	var loss := Raid.settle_raid(short, loss_state, doom)
	host.expect(str(loss.outcome) == "lose", "timeout settles as a loss")
	host.expect(int(loss.get("survivors", {}).get("spud_a", 0)) == 1, "a timeout still sends the spud home")
	host.expect_near(loss_state.brains, 1.0, "a loss pays the consolation once")
	host.expect(int(loss_state.battle_wins.get("alpha", 0)) == 0, "a loss does not open the next town")
	host.expect(not bool(Raid.settle_raid(short, loss_state, doom).ok), "consolation is not paid twice")
	Raid.tick_wait(loss_state, 10.0)
	loss_state.army = {"spud_a": 1}
	host.expect(bool(Raid.begin_raid(short, loss_state, "alpha", {"spud_a": 1}).ok), "the walk home ends and another raid can leave")

	var saved := Farm.new_game(long)
	saved.grown = 3
	saved.army = {"spud_b": 2}
	saved.battle_wins = {"alpha": 1}
	saved.raid_wait = 4.5
	saved.active_raid = {"town_id": "beta", "squad": {"spud_b": 1}}
	var path := "/tmp/spudpocalypse-battle-save.json"
	host.expect(SaveGame.write(saved, path), "battle save writes")
	var loaded := SaveGame.load_or_new(long, path)
	host.expect(loaded.grown == 3, "save keeps grown")
	host.expect(loaded.army.is_empty(), "migrated save drops the pile")
	host.expect(int(loaded.battle_wins.get("alpha", 0)) == 1, "save keeps wins")
	host.expect_near(loaded.raid_wait, 0.0, "migrated save clears walk home")
	host.expect(str(loaded.active_raid.town_id) == "beta", "save keeps the raid in progress")
	host.expect(Raid.walk_home_chip_text(12.4) == "Returns in 13s", "walk-home text rounds seconds up")
	host.expect(Raid.walk_home_chip_text(0.0) == "", "walk-home text clears when done")
	host.expect(Raid.walk_home_tooltip(8.25).contains("Returns in 9s"), "walk-home tooltip uses raid_wait")
	host.expect(Raid.walk_home_chip_text(0.5) == "Returns now", "chip shows now under one second")
	host.expect(Raid.walk_home_chip_text(65.0) == "Returns in 1:05", "chip formats minutes on a long walk")
	Raid.tick_wait(loaded, 2.0)
	host.expect_near(loaded.raid_wait, 2.5, "offline-style tick shaves the walk home")
	host.expect(Raid.walk_home_chip_text(loaded.raid_wait) == "Returns in 3s", "chip tracks ticked wait")
	var legacy := Farm.from_dict(long, {"version": 1, "brains": 3, "coins": 1, "upgrade_levels": {}, "plots": []})
	host.expect(legacy != null, "a version 1 farm still loads")
	host.expect(legacy.grown == 0, "a version 1 farm has not grown a pile")
	host.expect(legacy.army.is_empty(), "a version 1 farm has an empty pile")
	host.expect(legacy.active_raid == null, "a version 1 farm has no raid")
	DirAccess.remove_absolute(path)

	var pending := Farm.new_game(long)
	pending.grown = 2
	pending.army = {"spud_a": 1}
	pending.brains = 0.0
	host.expect(bool(Raid.begin_raid(long, pending, "alpha", {"spud_a": 1}).ok), "a pending raid leaves")
	var finished := Raid.finish_pending(long, pending)
	host.expect(bool(finished.ok) and str(finished.outcome) == "win", "coming back settles the raid")
	host.expect(pending.active_raid == null, "a settled raid is no longer pending")
	var settled_brains := pending.brains
	host.expect(not bool(Raid.finish_pending(long, pending).ok), "settling again does nothing")
	host.expect_near(pending.brains, settled_brains, "settling again keeps the wallet")

	var shy := Farm.new_game(short)
	shy.grown = 2
	shy.army = {"spud_a": 1}
	var lost := Raid.auto_raid(short, shy)
	host.expect(bool(lost.ok) and str(lost.outcome) == "lose", "the idle policy marches a raid it would lose")
	host.expect_near(shy.brains, 1.0, "a lost idle raid pays consolation")
	host.expect(int(shy.army.get("spud_a", 0)) == 1, "a lost timeout still sends the spud home")
	host.expect(shy.active_raid == null, "a settled loss is not left pending")
	var bold := Farm.new_game(long)
	bold.grown = 2
	bold.army = {"spud_a": 1}
	var auto := Raid.auto_raid(long, bold)
	host.expect(bool(auto.ok) and str(auto.outcome) == "win", "the idle policy takes a raid it can win")
	host.expect_near(bold.brains, 10.0, "the idle raid pays the reward")
	host.expect(int(bold.army.get("spud_a", 0)) == 1, "the idle raid brings the survivor home")

	var shipped := Catalog.load_dir("res://data")
	host.expect(shipped.error == "", "shipped battle catalog loads " + shipped.error)
	if shipped.error != "":
		return
	var fighters := 0
	for row in shipped.zombie_types:
		host.expect(typeof(row.get("combat", null)) == TYPE_DICTIONARY, "combat row for " + str(row.get("id", "?")))
		fighters += 1
	host.expect(fighters >= 6, "playable spuds and town defenders are both in the catalog")
	var defended := 0
	for town_row in shipped.towns:
		if typeof(town_row.get("defenders", null)) == TYPE_ARRAY:
			defended += 1
	host.expect(defended == 7, "seven towns can be raided")
	var farm := Farm.new_game(shipped)
	Tutorial.finish(farm)
	Farm.apply_offline(shipped, farm, 300.0)
	farm.grown = maxi(farm.grown, int(shipped.rules.battle.unlock_grown))
	farm.army["plain_potato"] = 6
	var brains_before := farm.brains
	var coins_before := farm.coins
	var first := Raid.auto_raid(shipped, farm)
	host.expect(bool(first.ok) and str(first.outcome) == "win", "a five minute nap can win Grubhollow")
	var reward: Dictionary = shipped.towns[0].rewards
	host.expect_near(farm.brains, brains_before + float(reward.brains), "Grubhollow brains match the catalog")
	host.expect_near(farm.coins, coins_before + float(reward.coins), "Grubhollow coins match the catalog")



static func run_all(host) -> void:
	_test_battles(host)
