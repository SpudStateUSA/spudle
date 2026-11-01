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
	quit(0)


func _checkins(cat: Catalog, hours: int) -> void:
	var state := Farm.new_game(cat)
	var step := 300
	var limit := hours * 3600
	var t := 0
	var raids_won := 0
	var raids_lost := 0
	print("hour\tbrains\tcoins\tplots\tlevels")
	_print_row(cat, state, 0)
	while t < limit:
		Farm.apply_offline(cat, state, float(step))
		_buy_one(cat, state)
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


func _buy_one(cat: Catalog, state: FarmState) -> void:
	for id in BUY_ORDER:
		if not cat.upgrades.has(id):
			continue
		if Farm.can_buy(cat, state, id):
			Farm.buy(cat, state, id)
			return


func _print_row(cat: Catalog, state: FarmState, hour: int) -> void:
	var bits: PackedStringArray = PackedStringArray()
	for id in cat.upgrade_order:
		bits.append(id + ":" + str(Farm.level(state, id)))
	print(
		"%d\t%s\t%s\t%d\t%s"
		% [
			hour,
			BigNumber.format(state.brains),
			BigNumber.format(state.coins),
			Farm.plot_count(cat, state),
			",".join(bits),
		]
	)
