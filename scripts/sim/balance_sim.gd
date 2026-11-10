extends SceneTree

const BUY_ORDER: PackedStringArray = [
	"extra_plot",
	"fatter_yield",
	"pocket_lint",
	"extra_gray_matter",
	"faster_rot",
	"longer_nap",
]


func _init() -> void:
	var hours := 8
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--hours" and i + 1 < args.size():
			hours = max(1, int(args[i + 1]))
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		print("catalog error: ", cat.error)
		quit(1)
		return
	print("policy=game_closed_5min_then_buy_one")
	print("buy_order=" + ",".join(BUY_ORDER))
	print("limiter=crop grow_seconds and upgrade cost_growth")
	print("spread=0 deterministic")
	print("hours=%d" % hours)
	_checkins(cat, hours)
	_closed(cat, hours)
	_rebirth_lives(cat, hours)
	quit(0)


func _checkins(cat: Catalog, hours: int) -> void:
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var step := 300
	var limit := hours * 3600
	var t := 0
	var raids_won := 0
	var raids_lost := 0
	print("hour\tbrains\tcoins\tplots\tlevels\tcrew\tunlocked")
	_print_row(cat, state, 0)
	while t < limit:
		Farm.apply_offline(cat, state, float(step))
		_buy_one(cat, state)
		_research_one(cat, state)
		_assign_surplus(cat, state)
		var raid := Raid.auto_raid(cat, state)
		if bool(raid.get("ok", false)):
			if str(raid.outcome) == "win":
				raids_won += 1
			else:
				raids_lost += 1
			print(
				"raid t=%d town=%s outcome=%s brains=%s coins=%s"
				% [
					t + step,
					str(raid.town_id),
					str(raid.outcome),
					BigNumber.format(float(raid.brains)),
					BigNumber.format(float(raid.coins)),
				]
			)
		t += step
		if t % 3600 == 0:
			_print_row(cat, state, t / 3600)
	print("raids_won=%d raids_lost=%d" % [raids_won, raids_lost])


func _closed(cat: Catalog, hours: int) -> void:
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var report := Farm.apply_offline(cat, state, float(hours * 3600))
	print(
		"closed_hours=%d applied_seconds=%s capped=%s brains=%s coins=%s cycles=%s"
		% [
			hours,
			str(report.applied_seconds),
			str(report.capped),
			BigNumber.format(float(report.brains)),
			BigNumber.format(float(report.coins)),
			str(report.cycles),
		]
	)


func _research_one(cat: Catalog, state: FarmState) -> void:
	var chosen := ""
	var brains := INF
	var coins := INF
	for id in cat.mutation_order:
		if not Lab.can_research(cat, state, id):
			continue
		var recipe: Dictionary = cat.mutations[id]
		var next_brains := float(recipe.brains)
		var next_coins := float(recipe.coins)
		var cheaper := next_brains < brains - 0.0001
		var tie := is_equal_approx(next_brains, brains) and next_coins < coins - 0.0001
		if cheaper or tie:
			chosen = id
			brains = next_brains
			coins = next_coins
	if chosen != "":
		Lab.research(cat, state, chosen)


func _assign_surplus(cat: Catalog, state: FarmState) -> void:
	if not cat.rules.has("battle"):
		return
	var keep := int(cat.rules.battle.squad_size)
	var order: PackedStringArray = ["harvest", "replant", "guard", "haul"]
	var guard := 0
	while Raid.army_total(state) > keep and guard < 1000:
		guard += 1
		var crop_id := _surplus_crop(cat, state)
		if crop_id == "":
			return
		var moved := false
		for job_id in order:
			if not cat.jobs.has(job_id):
				continue
			var job: Dictionary = cat.jobs[job_id]
			if Workers.count(state, job_id) >= int(job.max):
				continue
			var result := Workers.assign(cat, state, job_id, crop_id, 1)
			if bool(result.ok):
				moved = true
				break
		if not moved:
			return


func _surplus_crop(cat: Catalog, state: FarmState) -> String:
	var chosen := ""
	var atk := INF
	for key in state.army.keys():
		var id := str(key)
		if int(state.army[id]) <= 0:
			continue
		var row_atk := _type_atk(cat, id)
		if chosen == "" or row_atk < atk - 0.0001 or (is_equal_approx(row_atk, atk) and id < chosen):
			atk = row_atk
			chosen = id
	return chosen


func _type_atk(cat: Catalog, id: String) -> float:
	for row in cat.zombie_types:
		if str(row.get("id", "")) != id:
			continue
		var combat = row.get("combat", null)
		if typeof(combat) != TYPE_DICTIONARY:
			return 0.0
		return float(combat.get("atk", 0))
	return 0.0


func _buy_one(cat: Catalog, state: FarmState) -> void:
	for id in BUY_ORDER:
		if not cat.upgrades.has(id):
			continue
		if Farm.can_buy(cat, state, id):
			Farm.buy(cat, state, id)
			return


func _rebirth_lives(cat: Catalog, hours: int) -> void:
	var threshold := 2000.0
	print("rebirth_lives=%d threshold=%s spread=0" % [3, str(int(threshold))])
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var previous := -1.0
	for life in range(1, 4):
		var hit := -1.0
		var t := 0
		var limit := hours * 3600
		var step := 300
		var earned_h1 := -1.0
		while t < limit:
			Farm.apply_offline(cat, state, float(step))
			_buy_one(cat, state)
			_research_one(cat, state)
			_assign_surplus(cat, state)
			Raid.auto_raid(cat, state)
			t += step
			if t == 3600:
				earned_h1 = state.run_brains
			if hit < 0.0 and state.brains + 0.001 >= threshold:
				hit = float(t) / 3600.0
		var gain := Rebirth.preview(cat, state)
		print(
			"life=%d hour_at_%d=%s brains_h1=%s brains=%s run_brains=%s eyes=%d rebirths=%d preview=%d soil=%d yield=%d"
			% [
				life,
				int(threshold),
				str(hit),
				BigNumber.format(earned_h1),
				BigNumber.format(state.brains),
				BigNumber.format(state.run_brains),
				state.eyes,
				state.rebirths,
				gain,
				Rebirth.level(state, "old_soil"),
				Rebirth.level(state, "remembered_yield"),
			]
		)
		if previous >= 0.0 and hit >= 0.0:
			print("life=%d faster_than_previous=%s" % [life, str(hit < previous - 0.001)])
		previous = hit
		var banked := Rebirth.perform(cat, state)
		print("rebirth life=%d ok=%s gained=%s" % [life, str(banked.ok), str(int(banked.get("eyes", 0)))])
		_buy_rebirth(cat, state)


func _buy_rebirth(cat: Catalog, state: FarmState) -> void:
	var guard := 0
	while guard < 12:
		guard += 1
		var bought := false
		for id in cat.rebirth_order:
			if str(cat.rebirth[id].effect) == "start_brains":
				continue
			if Rebirth.can_buy(cat, state, id):
				Rebirth.buy(cat, state, id)
				bought = true
				break
		if not bought:
			return


func _print_row(cat: Catalog, state: FarmState, hour: int) -> void:
	var bits: PackedStringArray = PackedStringArray()
	for id in cat.upgrade_order:
		bits.append(id + ":" + str(Farm.level(state, id)))
	var crew_bits: PackedStringArray = PackedStringArray()
	for job_id in cat.job_order:
		crew_bits.append(str(job_id) + ":" + str(Workers.count(state, str(job_id))))
	var unlocked: PackedStringArray = PackedStringArray()
	for crop_id in cat.crop_order:
		if bool(state.unlocked.get(crop_id, false)):
			unlocked.append(str(crop_id))
	print(
		"%d\t%s\t%s\t%d\t%s\t%s\t%s"
		% [
			hour,
			BigNumber.format(state.brains),
			BigNumber.format(state.coins),
			Farm.plot_count(cat, state),
			",".join(bits),
			",".join(crew_bits),
			",".join(unlocked),
		]
	)
