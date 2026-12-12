extends RefCounted
class_name Farm

const SAVE_VERSION := 13


static func sim_hold(state: FarmState) -> bool:
	return state != null and state.tutorial_sim_hold


static func new_game(catalog: Catalog) -> FarmState:
	var state := FarmState.new()
	_set_starter_wallet(catalog, state)
	state.crew = {}
	state.unlocked = _read_unlocks(catalog, null)
	_grant_reached_tiers(catalog, state)
	_ensure_plots(catalog, state)
	Tutorial.prepare_new(state)
	state.shop_batch_index = 0
	return state


static func reset_run(catalog: Catalog, state: FarmState) -> void:
	_set_starter_wallet(catalog, state)
	state.farm_tier_index = 0
	state.farm_value = LogMoney.zero()
	state.upgrade_levels = {}
	state.plots = []
	state.grown = 0
	state.army = {}
	state.battle_wins = {}
	state.raid_wait = 0.0
	state.active_raid = null
	state.crew = {}
	state.run_fertilizer = 0.0
	var kept_roles: Array[String] = []
	for key in state.unlocked.keys():
		var role_id := str(key)
		if RoleRoster.keeps_unlock(role_id) and bool(state.unlocked[key]):
			kept_roles.append(role_id)
	state.unlocked = _read_unlocks(catalog, null)
	for role_id in kept_roles:
		state.unlocked[role_id] = true
	_grant_reached_tiers(catalog, state)
	_ensure_plots(catalog, state)


static func level(state: FarmState, id: String) -> int:
	return int(state.upgrade_levels.get(id, 0))


static func effect_total(catalog: Catalog, state: FarmState, effect: String) -> float:
	var total := 0.0
	for id in catalog.upgrade_order:
		var upgrade: Dictionary = catalog.upgrades[id]
		if str(upgrade.effect) != effect:
			continue
		total += float(level(state, id)) * float(upgrade.per_level)
	total += Rebirth.effect_total(catalog, state, effect)
	total += CropLadder.tier_effect_total(state, effect)
	return total


static func plot_count(catalog: Catalog, state: FarmState) -> int:
	var count := int(catalog.rules.starting_plots) + int(effect_total(catalog, state, "plot_slots"))
	var cap := int(catalog.rules.max_plots)
	if count > cap:
		return cap
	if count < 1:
		return 1
	return count


static func grow_multiplier(catalog: Catalog, state: FarmState) -> float:
	return max(0.05, 1.0 + effect_total(catalog, state, "grow_speed"))


static func yield_multiplier(catalog: Catalog, state: FarmState) -> float:
	return max(0.0, 1.0 + effect_total(catalog, state, "yield_mult"))


static func offline_cap(catalog: Catalog, state: FarmState) -> float:
	return max(0.0, float(catalog.rules.base_offline_seconds) + effect_total(catalog, state, "offline_seconds"))


static func offline_cap_label(catalog: Catalog, state: FarmState) -> String:
	var seconds := offline_cap(catalog, state)
	var hours := seconds / 3600.0
	if is_equal_approx(fmod(hours, 1.0), 0.0):
		return "Offline gains capped at %dh." % int(hours)
	return "Offline gains capped at %s h." % _cap_hours_text(hours)


static func _cap_hours_text(hours: float) -> String:
	var rounded := snappedf(hours, 0.1)
	if is_equal_approx(rounded, float(int(rounded))):
		return str(int(rounded))
	return "%0.1f" % rounded


static func grow_duration(catalog: Catalog, state: FarmState, crop_id: String) -> float:
	var crop: Dictionary = catalog.crops[crop_id]
	return float(crop.grow_seconds) / grow_multiplier(catalog, state)


static func payout(catalog: Catalog, state: FarmState, crop_id: String) -> Dictionary:
	var crop: Dictionary = catalog.crops[crop_id]
	var mult := yield_multiplier(catalog, state)
	var fertilizer: float = maxf(0.0, (float(crop.fertilizer) + effect_total(catalog, state, "fertilizer_flat")) * mult)
	var coins: float = maxf(0.0, (float(crop.coins) + effect_total(catalog, state, "coin_flat")) * mult)
	return {"fertilizer": fertilizer, "coins": coins}


static func is_ready(catalog: Catalog, state: FarmState, index: int) -> bool:
	if index < 0 or index >= plot_count(catalog, state):
		return false
	var plot: Dictionary = state.plots[index]
	var grow := grow_duration(catalog, state, str(plot.crop_id))
	return float(plot.elapsed) + 0.0001 >= grow


static func advance(catalog: Catalog, state: FarmState, seconds: float, ignore_sim_hold: bool = false) -> void:
	if not ignore_sim_hold and sim_hold(state):
		return
	if not sim_hold(state) and Tutorial.crew_acts(state):
		Workers.retarget_all_plots(catalog, state)
	state.ripened_plots.clear()
	if seconds <= 0.0:
		return
	_ensure_plots(catalog, state)
	var n := plot_count(catalog, state)
	for i in n:
		var plot: Dictionary = state.plots[i]
		var grow := grow_duration(catalog, state, str(plot.crop_id))
		var before := float(plot.elapsed)
		plot.elapsed = min(before + seconds, grow)
		if before + 0.0001 < grow and float(plot.elapsed) + 0.0001 >= grow:
			state.ripened_plots.append(i)
	if not sim_hold(state) and Tutorial.crew_acts(state):
		_auto_harvest_ripe(catalog, state)


static func tap_nudge_grow(catalog: Catalog, state: FarmState, index: int) -> bool:
	var bump := CropLadder.tier_effect_total(state, "tap_grow_seconds")
	if bump <= 0.0:
		return false
	_ensure_plots(catalog, state)
	if index < 0 or index >= plot_count(catalog, state):
		return false
	if is_ready(catalog, state, index):
		return false
	var plot: Dictionary = state.plots[index]
	var grow := grow_duration(catalog, state, str(plot.crop_id))
	plot.elapsed = minf(float(plot.elapsed) + bump, grow)
	state.plots[index] = plot
	return true


static func collect_plot(catalog: Catalog, state: FarmState, index: int) -> Dictionary:
	_ensure_plots(catalog, state)
	if not is_ready(catalog, state, index):
		return {"ok": false, "fertilizer": 0.0, "coins": 0.0, "crop_id": ""}
	var plot: Dictionary = state.plots[index]
	var crop_id := str(plot.crop_id)
	var pay := payout(catalog, state, crop_id)
	_credit_harvest(state, pay.fertilizer, pay.coins)
	plot.elapsed = 0.0
	note_harvest(catalog, state, 1)
	_replant_to_best(catalog, state, index)
	return {"ok": true, "fertilizer": pay.fertilizer, "coins": pay.coins, "crop_id": crop_id}


static func note_harvest(catalog: Catalog, state: FarmState, count: int) -> void:
	if state == null or count <= 0:
		return
	state.grown += count
	RoleRoster.claim(catalog, state)


static func collect_ready(catalog: Catalog, state: FarmState) -> Dictionary:
	var fertilizer := 0.0
	var coins := 0.0
	var count := 0
	var plots: Array = []
	var n := plot_count(catalog, state)
	for i in n:
		var result := collect_plot(catalog, state, i)
		if not bool(result.ok):
			continue
		fertilizer += float(result.fertilizer)
		coins += float(result.coins)
		count += 1
		plots.append({
			"index": i,
			"fertilizer": float(result.fertilizer),
			"coins": float(result.coins),
			"crop_id": str(result.crop_id),
		})
	return {"ok": count > 0, "fertilizer": fertilizer, "coins": coins, "count": count, "plots": plots}


static func cost(catalog: Catalog, state: FarmState, id: String) -> float:
	var price := cost_money(catalog, state, id)
	if price == null:
		return -1.0
	return price.to_float()


static func cost_money(catalog: Catalog, state: FarmState, id: String) -> LogMoney:
	if catalog == null or state == null or not catalog.upgrades.has(id):
		return null
	var upgrade: Dictionary = catalog.upgrades[id]
	var current := level(state, id)
	var max_level := int(upgrade.max_level)
	if max_level > 0 and current >= max_level:
		return null
	var base := float(upgrade.base_cost)
	var growth := float(upgrade.cost_growth)
	if base <= 0.0 or is_nan(base):
		return null
	if current <= 0 or is_equal_approx(growth, 1.0):
		return LogMoney.from_number(base)
	var lg := log(base) / log(10.0) + float(current) * log(growth) / log(10.0)
	var exponent := int(floor(lg))
	var significand := pow(10.0, lg - float(exponent))
	return LogMoney.from_parts(significand, exponent)


static func can_buy(catalog: Catalog, state: FarmState, id: String) -> bool:
	var price := cost_money(catalog, state, id)
	if price == null:
		return false
	var upgrade: Dictionary = catalog.upgrades[id]
	var wallet = state.fertilizer if str(upgrade.currency) == "fertilizer" else state.coins
	return _can_afford(wallet, price)


static func buy(catalog: Catalog, state: FarmState, id: String) -> Dictionary:
	if not can_buy(catalog, state, id):
		return {"ok": false, "cost": 0.0}
	var price := cost_money(catalog, state, id)
	var upgrade: Dictionary = catalog.upgrades[id]
	_debit(state, str(upgrade.currency), price)
	state.upgrade_levels[id] = level(state, id) + 1
	_ensure_plots(catalog, state)
	RoleRoster.claim(catalog, state)
	return {"ok": true, "cost": price.to_float()}


## PT7-4: quote a multi-level purchase. [param want_count] is levels to buy; [param max_buy] uses all affordable levels.
static func quote_batch(catalog: Catalog, state: FarmState, id: String, want_count: int, max_buy: bool = false) -> Dictionary:
	var sim := state.clone()
	var qty := 0
	var total := LogMoney.zero()
	var currency := ""
	while true:
		if not max_buy and want_count > 0 and qty >= want_count:
			break
		var price := cost_money(catalog, sim, id)
		if price == null or not can_buy(catalog, sim, id):
			break
		if currency == "":
			currency = str(catalog.upgrades[id].currency)
		total = total.add(price)
		_debit(sim, currency, price)
		sim.upgrade_levels[id] = level(sim, id) + 1
		qty += 1
		if max_buy:
			continue
		if want_count > 0 and qty >= want_count:
			break
	return {"ok": qty > 0, "quantity": qty, "total_cost": total.to_float(), "currency": currency}


static func buy_batch(catalog: Catalog, state: FarmState, id: String, want_count: int, max_buy: bool = false) -> Dictionary:
	var quote := quote_batch(catalog, state, id, want_count, max_buy)
	if not bool(quote.ok):
		return {"ok": false, "cost": 0.0, "quantity": 0}
	var spent := LogMoney.zero()
	var bought := 0
	var currency := str(quote.currency)
	for _i in int(quote.quantity):
		if not can_buy(catalog, state, id):
			break
		var price := cost_money(catalog, state, id)
		if price == null:
			break
		_debit(state, currency, price)
		state.upgrade_levels[id] = level(state, id) + 1
		spent = spent.add(price)
		bought += 1
	_ensure_plots(catalog, state)
	if bought > 0:
		RoleRoster.claim(catalog, state)
	return {"ok": bought > 0, "cost": spent.to_float(), "quantity": bought}


static func apply_offline(catalog: Catalog, state: FarmState, seconds: float) -> Dictionary:
	if sim_hold(state):
		return {
			"applied_seconds": 0.0,
			"capped": false,
			"fertilizer": 0.0,
			"coins": 0.0,
			"cycles": 0,
		}
	var cap := offline_cap(catalog, state)
	var applied := seconds
	var capped := false
	if applied < 0.0:
		applied = 0.0
	if applied > cap:
		applied = cap
		capped = true
	var fertilizer_before := LogMoney.parse(state.fertilizer)
	var coins_before := LogMoney.parse(state.coins)
	var cycles := 0
	_ensure_plots(catalog, state)
	Workers.retarget_all_plots(catalog, state)
	var n := plot_count(catalog, state)
	for i in n:
		var plot: Dictionary = state.plots[i]
		var grow := grow_duration(catalog, state, str(plot.crop_id))
		if grow <= 0.0:
			continue
		var total := float(plot.elapsed) + applied
		var gained := int(floor(total / grow))
		plot.elapsed = total - float(gained) * grow
		if gained <= 0:
			continue
		var pay := payout(catalog, state, str(plot.crop_id))
		_credit_harvest(state, LogMoney.from_number(float(pay.fertilizer)).mul(float(gained)), LogMoney.from_number(float(pay.coins)).mul(float(gained)))
		cycles += gained
		note_harvest(catalog, state, gained)
	return {
		"applied_seconds": applied,
		"capped": capped,
		"fertilizer": LogMoney.parse(state.fertilizer).sub(fertilizer_before).to_float(),
		"coins": LogMoney.parse(state.coins).sub(coins_before).to_float(),
		"cycles": cycles,
	}


static func resume(catalog: Catalog, state: FarmState, now_unix: int) -> Dictionary:
	if sim_hold(state):
		state.saved_at = now_unix
		return {
			"applied_seconds": 0.0,
			"capped": false,
			"fertilizer": 0.0,
			"coins": 0.0,
			"cycles": 0,
		}
	var gap := 0
	if state.saved_at > 0 and now_unix > state.saved_at:
		gap = now_unix - state.saved_at
	var report := apply_offline(catalog, state, float(gap))
	state.saved_at = now_unix
	return report


static func to_dict(state: FarmState) -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at": state.saved_at,
		"fertilizer": LogMoney.parse(state.fertilizer).to_dict(),
		"coins": LogMoney.parse(state.coins).to_dict(),
		"farm_value": LogMoney.parse(state.farm_value).to_dict(),
		"farm_tier_index": state.farm_tier_index,
		"upgrade_levels": state.upgrade_levels.duplicate(true),
		"plots": state.plots.duplicate(true),
		"grown": state.grown,
		"army": {},
		"battle_wins": state.battle_wins.duplicate(true),
		"raid_wait": 0.0,
		"active_raid": null,
		"crew": state.crew.duplicate(true),
		"unlocked": state.unlocked.duplicate(true),
		"eyes": state.eyes,
		"rebirth_levels": state.rebirth_levels.duplicate(true),
		"rebirths": state.rebirths,
		"run_fertilizer": LogMoney.parse(state.run_fertilizer).to_dict(),
		"tutorial_done": state.tutorial_done,
		"tutorial_step": state.tutorial_step,
		"tutorial_version": state.tutorial_version,
		"tutorial_replay": state.tutorial_replay,
		"tutorial_setup": state.tutorial_setup,
		"tutorial_mini": state.tutorial_mini,
		"tutorial_mini_step": state.tutorial_mini_step,
		"tutorial_focus": state.tutorial_focus,
		"lab_tutorial_done": state.lab_tutorial_done,
		"rebirth_tutorial_done": state.rebirth_tutorial_done,
		"tutorial_badges": state.tutorial_badges.duplicate(true),
		"tutorial_offer": state.tutorial_offer,
		"tutorial_sim_hold": state.tutorial_sim_hold,
		"nav_force_locked": state.nav_force_locked,
		"shop_batch_index": state.shop_batch_index,
		"latest_unlock": state.latest_unlock,
		"collection_focus": state.collection_focus,
	}


static func from_dict(catalog: Catalog, data: Dictionary) -> FarmState:
	var version := int(data.get("version", 0))
	if version < 1 or version > SAVE_VERSION:
		return null
	var state := FarmState.new()
	state.latest_unlock = str(data.get("latest_unlock", ""))
	state.collection_focus = str(data.get("collection_focus", ""))
	state.fertilizer = _money_from_save(data.get("fertilizer", 0))
	state.coins = _money_from_save(data.get("coins", 0))
	state.farm_tier_index = clampi(int(data.get("farm_tier_index", 0)), 0, maxi(0, CropLadder.count() - 1))
	state.saved_at = int(data.get("saved_at", 0))
	state.grown = max(0, int(data.get("grown", 0)))
	state.raid_wait = max(0.0, float(data.get("raid_wait", 0)))
	state.army = _count_map(data.get("army", {}))
	state.battle_wins = _count_map(data.get("battle_wins", {}))
	state.crew = _read_crew(data.get("crew", {}))
	state.eyes = maxi(0, int(data.get("eyes", 0)))
	state.rebirths = maxi(0, int(data.get("rebirths", 0)))
	state.run_fertilizer = _money_from_save(data.get("run_fertilizer", 0))
	Tutorial.migrate(state, data)
	if data.has("shop_batch_index"):
		state.shop_batch_index = clampi(int(data.get("shop_batch_index", -1)), -1, 4)
	var rebirth_levels = data.get("rebirth_levels", {})
	if typeof(rebirth_levels) == TYPE_DICTIONARY:
		for key in rebirth_levels.keys():
			state.rebirth_levels[str(key)] = maxi(0, int(rebirth_levels[key]))
	var unlock_raw = data.get("unlocked", null) if data.has("unlocked") else null
	state.unlocked = _read_unlocks(catalog, unlock_raw)
	var raid = data.get("active_raid", null)
	if typeof(raid) == TYPE_DICTIONARY:
		state.active_raid = {
			"town_id": str(raid.get("town_id", "")),
			"squad": _count_map(raid.get("squad", {})),
		}
	else:
		state.active_raid = null
	var levels = data.get("upgrade_levels", {})
	if typeof(levels) == TYPE_DICTIONARY:
		for key in levels.keys():
			state.upgrade_levels[str(key)] = max(0, int(levels[key]))
	var rows = data.get("plots", [])
	if typeof(rows) == TYPE_ARRAY:
		for row in rows:
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var crop_id := str(row.get("crop_id", ""))
			if RetiredRoster.plot_era_crop_ids().has(crop_id):
				crop_id = "plain_potato"
			if not catalog.crops.has(crop_id):
				continue
			state.plots.append({
				"crop_id": crop_id,
				"elapsed": max(0.0, float(row.get("elapsed", 0))),
			})
	_migrate_retired_varieties(state, version)
	_migrate_collection_loop(catalog, state, version)
	if data.has("farm_value"):
		state.farm_value = _money_from_save(data.get("farm_value", 0))
	elif version < 12:
		state.farm_value = _legacy_farm_value(catalog, state.grown)
	_grant_reached_tiers(catalog, state)
	_ensure_plots(catalog, state)
	if _plots_need_normalize(catalog, state):
		normalize_field_plots(catalog, state)
	RoleRoster.claim(catalog, state)
	state.pending_finds.clear()
	return state


static func _migrate_collection_loop(catalog: Catalog, state: FarmState, from_version: int) -> void:
	if from_version < 9:
		state.army.clear()
		state.crew.clear()
		state.active_raid = null
		state.raid_wait = 0.0
	elif from_version < SAVE_VERSION:
		_refund_raid_stock(catalog, state)
		state.army.clear()
		state.active_raid = null
		state.raid_wait = 0.0
	if from_version < SAVE_VERSION and catalog.crops.has("plain_potato"):
		state.unlocked["plain_potato"] = true
		for i in state.plots.size():
			var plot: Dictionary = state.plots[i]
			if typeof(plot) != TYPE_DICTIONARY:
				continue
			if str(plot.get("crop_id", "")) == "shambler_russet" and not bool(state.unlocked.get("shambler_russet", false)):
				plot.crop_id = "plain_potato"
		normalize_field_plots(catalog, state)


static func _refund_raid_stock(catalog: Catalog, state: FarmState) -> void:
	var counts := {}
	_add_refund_counts(counts, state.army)
	if typeof(state.active_raid) == TYPE_DICTIONARY:
		_add_refund_counts(counts, (state.active_raid as Dictionary).get("squad", {}))
	for key in counts.keys():
		var n := int(counts[key])
		if n <= 0:
			continue
		var id := str(key)
		if not catalog.crops.has(id):
			id = "plain_potato"
		if not catalog.crops.has(id):
			continue
		state.unlocked[id] = true
		var crop: Dictionary = catalog.crops[id]
		# A refund pays the wallet only. It is not a harvest, so the shelf goal stays put.
		_add_wallet(state, LogMoney.from_number(float(crop.get("fertilizer", 0.0))).mul(float(n)), LogMoney.from_number(float(crop.get("coins", 0.0))).mul(float(n)))


static func _add_refund_counts(into: Dictionary, raw) -> void:
	if typeof(raw) != TYPE_DICTIONARY:
		return
	for key in raw.keys():
		var id := str(key)
		into[id] = int(into.get(id, 0)) + maxi(0, int(raw[key]))


static func _migrate_retired_varieties(state: FarmState, from_version: int) -> void:
	if from_version >= 10:
		return
	var retired := RetiredRoster.plot_era_crop_ids()
	if retired.is_empty():
		return
	var plain := "plain_potato"
	for id in retired:
		var crop_id := str(id)
		if state.unlocked.has(crop_id):
			state.unlocked.erase(crop_id)
		var pile := int(state.army.get(crop_id, 0))
		if pile > 0:
			state.army.erase(crop_id)
			state.army[plain] = int(state.army.get(plain, 0)) + pile
		for job_key in state.crew.keys():
			var row = state.crew[job_key]
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var n := int(row.get(crop_id, 0))
			if n <= 0:
				continue
			row.erase(crop_id)
			row[plain] = int(row.get(plain, 0)) + n
		if state.active_raid != null and typeof(state.active_raid) == TYPE_DICTIONARY:
			var squad = (state.active_raid as Dictionary).get("squad", {})
			if typeof(squad) == TYPE_DICTIONARY:
				var deployed := int(squad.get(crop_id, 0))
				if deployed > 0:
					squad.erase(crop_id)
					squad[plain] = int(squad.get(plain, 0)) + deployed
	for i in state.plots.size():
		var plot: Dictionary = state.plots[i]
		if typeof(plot) != TYPE_DICTIONARY:
			continue
		if retired.has(str(plot.get("crop_id", ""))):
			plot.crop_id = plain


static func _auto_harvest_ripe(catalog: Catalog, state: FarmState) -> void:
	var n := plot_count(catalog, state)
	for i in n:
		if not is_ready(catalog, state, i):
			continue
		collect_plot(catalog, state, i)


static func _replant_to_best(catalog: Catalog, state: FarmState, index: int) -> void:
	if index < 0 or index >= state.plots.size():
		return
	var best := Workers.best_unlocked(catalog, state)
	if best == "":
		return
	var plot: Dictionary = state.plots[index]
	plot.crop_id = best
	plot.elapsed = 0.0


static func _count_map(raw) -> Dictionary:
	var out := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for key in raw.keys():
		out[str(key)] = max(0, int(raw[key]))
	return out


static func _read_crew(raw) -> Dictionary:
	var out := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for job_key in raw.keys():
		var crops = raw[job_key]
		if typeof(crops) != TYPE_DICTIONARY:
			continue
		var counts := {}
		for crop_key in crops.keys():
			var n: int = maxi(0, int(crops[crop_key]))
			if n <= 0:
				continue
			counts[str(crop_key)] = n
		if not counts.is_empty():
			out[str(job_key)] = counts
	return out


static func _starter_ids(catalog: Catalog) -> PackedStringArray:
	var ids := PackedStringArray()
	var seen := {}
	for crop_id in catalog.rules.plot_crop_pattern:
		var id := str(crop_id)
		if seen.has(id):
			continue
		seen[id] = true
		ids.append(id)
	return ids


static func _read_unlocks(catalog: Catalog, raw) -> Dictionary:
	var unlocked := {}
	if typeof(raw) == TYPE_DICTIONARY:
		for key in raw.keys():
			var id := str(key)
			if catalog.crops.has(id) and bool(raw[key]):
				unlocked[id] = true
	for id in _starter_ids(catalog):
		unlocked[id] = true
	return unlocked


static func field_crop_id(catalog: Catalog, state: FarmState) -> String:
	if catalog == null or state == null:
		return ""
	var id := CropLadder.crop_id_for(state.farm_tier_index)
	if id != "" and catalog.crops.has(id):
		return id
	return _unlocked_pattern(catalog, state, 0)


static func can_upgrade_farm(catalog: Catalog, state: FarmState) -> bool:
	if catalog == null or state == null:
		return false
	var next := state.farm_tier_index + 1
	if next >= CropLadder.count():
		return false
	return LogMoney.parse(state.farm_value).ge(CropLadder.upgrade_goal(next))


static func next_farm_name(catalog: Catalog, state: FarmState) -> String:
	if catalog == null or state == null:
		return ""
	var id := CropLadder.crop_id_for(state.farm_tier_index + 1)
	if id == "" or not catalog.crops.has(id):
		return ""
	return catalog.roster_name(id)


static func upgrade_farm(catalog: Catalog, state: FarmState) -> Dictionary:
	if not can_upgrade_farm(catalog, state):
		return {"ok": false, "crop_id": "", "name": ""}
	state.farm_tier_index += 1
	_set_starter_wallet(catalog, state)
	state.farm_value = LogMoney.zero()
	state.plots.clear()
	_grant_reached_tiers(catalog, state)
	_ensure_plots(catalog, state)
	RoleRoster.claim(catalog, state)
	var id := field_crop_id(catalog, state)
	var shown := id
	if catalog.crops.has(id):
		shown = catalog.roster_name(id)
	return {"ok": true, "crop_id": id, "name": shown}


static func normalize_field_plots(catalog: Catalog, state: FarmState) -> void:
	if catalog == null or state == null:
		return
	Workers.retarget_all_plots(catalog, state)


static func _plots_need_normalize(catalog: Catalog, state: FarmState) -> bool:
	var target := field_crop_id(catalog, state)
	if target == "":
		return false
	for plot in state.plots:
		if typeof(plot) != TYPE_DICTIONARY:
			continue
		if str(plot.get("crop_id", "")) != target:
			return true
	return false


static func _ensure_plots(catalog: Catalog, state: FarmState) -> void:
	var pattern: Array = catalog.rules.plot_crop_pattern
	if pattern.is_empty():
		return
	var n := plot_count(catalog, state)
	var crop_id := field_crop_id(catalog, state)
	while state.plots.size() < n:
		state.plots.append({"crop_id": crop_id, "elapsed": 0.0})


static func _unlocked_pattern(catalog: Catalog, state: FarmState, index: int) -> String:
	var pattern: Array = catalog.rules.plot_crop_pattern
	var size := pattern.size()
	if size <= 0:
		return ""
	for step in size:
		var crop_id := str(pattern[(index + step) % size])
		if bool(state.unlocked.get(crop_id, false)):
			return crop_id
	return str(pattern[index % size])


static func _set_starter_wallet(catalog: Catalog, state: FarmState) -> void:
	var fertilizer := float(catalog.rules.starting_fertilizer) + Rebirth.effect_total(catalog, state, "start_fertilizer")
	state.fertilizer = maxf(0.0, fertilizer)
	state.coins = maxf(0.0, float(catalog.rules.starting_coins))


static func _grant_reached_tiers(catalog: Catalog, state: FarmState) -> void:
	if catalog == null or state == null:
		return
	var last := mini(state.farm_tier_index, CropLadder.count() - 1)
	if last < 0:
		return
	for i in last + 1:
		var id := CropLadder.crop_id_for(i)
		if id != "" and catalog.crops.has(id):
			state.unlocked[id] = true


static func _credit_harvest(state: FarmState, fertilizer, coins) -> void:
	var earned_fertilizer := LogMoney.parse(fertilizer).max_zero()
	var earned_coins := LogMoney.parse(coins).max_zero()
	_add_wallet(state, earned_fertilizer, earned_coins)
	if earned_fertilizer.sig > 0.0:
		state.farm_value = LogMoney.parse(state.farm_value).add(earned_fertilizer)
		Rebirth.note(state, earned_fertilizer)
	if earned_coins.sig > 0.0:
		state.farm_value = LogMoney.parse(state.farm_value).add(earned_coins)


static func _add_wallet(state: FarmState, fertilizer, coins) -> void:
	var earned_fertilizer := LogMoney.parse(fertilizer)
	var earned_coins := LogMoney.parse(coins)
	if earned_fertilizer.sig != 0.0:
		state.fertilizer = LogMoney.parse(state.fertilizer).add(earned_fertilizer).max_zero()
	if earned_coins.sig != 0.0:
		state.coins = LogMoney.parse(state.coins).add(earned_coins).max_zero()


static func _debit(state: FarmState, currency: String, price: LogMoney) -> void:
	if currency == "fertilizer":
		state.fertilizer = LogMoney.parse(state.fertilizer).sub(price).max_zero()
	else:
		state.coins = LogMoney.parse(state.coins).sub(price).max_zero()


static func _can_afford(wallet, price: LogMoney) -> bool:
	var have := LogMoney.parse(wallet)
	if have.ge(price):
		return true
	if price.log10_value() > 12.0:
		return false
	return have.to_float() + 0.0001 >= price.to_float()


static func _money_from_save(raw) -> LogMoney:
	return LogMoney.parse(raw).max_zero()


const LEGACY_VALUE_PER_GROW := 8.25
const LEGACY_GROW_CAP := 120


static func _legacy_farm_value(_catalog: Catalog, grown: int) -> LogMoney:
	if grown <= 0:
		return LogMoney.zero()
	var capped := mini(maxi(grown, 0), LEGACY_GROW_CAP)
	return LogMoney.from_number(float(capped) * LEGACY_VALUE_PER_GROW)
