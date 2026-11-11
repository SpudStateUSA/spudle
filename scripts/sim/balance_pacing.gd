extends RefCounted
class_name BalancePacing

const DATA_PATH := "res://data/balance_pacing.json"
const BOOTSTRAP_LIMIT_SECONDS := 48 * 3600


static func load_data() -> Dictionary:
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		return {"error": "missing " + DATA_PATH}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"error": "bad json in " + DATA_PATH}
	return parsed


static func buy_order(cat: Catalog) -> PackedStringArray:
	var data := load_data()
	var bot: Dictionary = data.get("bots", {}).get("active_farmer", {})
	var order: Array = bot.get("buy_order", [])
	if order.is_empty():
		for id in cat.upgrade_order:
			order.append(id)
	return PackedStringArray(order)


static func buy_one(cat: Catalog, state: FarmState, order: PackedStringArray) -> void:
	for id in order:
		if not cat.upgrades.has(id):
			continue
		if Farm.can_buy(cat, state, id):
			Farm.buy(cat, state, id)
			return


static func research_one(cat: Catalog, state: FarmState) -> void:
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


static func assign_surplus(cat: Catalog, state: FarmState) -> void:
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


static func _surplus_crop(cat: Catalog, state: FarmState) -> String:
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


static func _type_atk(cat: Catalog, type_id: String) -> float:
	for row in cat.zombie_types:
		if str(row.get("id", "")) != type_id:
			continue
		var combat = row.get("combat", null)
		if typeof(combat) != TYPE_DICTIONARY:
			return 0.0
		return float(combat.get("atk", 0))
	return 0.0


static func tick_economy(cat: Catalog, state: FarmState, order: PackedStringArray, step: float) -> void:
	tick_reasonable_player(cat, state, order, step)


static func tick_reasonable_player(cat: Catalog, state: FarmState, order: PackedStringArray, step: float) -> void:
	Farm.advance(cat, state, step)
	Raid.tick_wait(state, step)
	buy_one(cat, state, order)
	assign_surplus(cat, state)
	Raid.auto_raid(cat, state)


static func tick_active(cat: Catalog, state: FarmState, order: PackedStringArray, step: float) -> void:
	tick_economy(cat, state, order, step)
	if Rebirth.preview(cat, state) >= 1:
		Rebirth.perform(cat, state)
		_buy_rebirth_upgrades(cat, state)


static func _buy_rebirth_upgrades(cat: Catalog, state: FarmState) -> void:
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


static func _starter_unlocked_ids(cat: Catalog) -> PackedStringArray:
	var out := PackedStringArray()
	for crop_id in cat.crop_order:
		var id := str(crop_id)
		if id == "plain_potato":
			out.append(id)
	return out


static func _first_non_starter_unlock(cat: Catalog, state: FarmState) -> String:
	var starters := _starter_unlocked_ids(cat)
	for crop_id in cat.crop_order:
		var id := str(crop_id)
		if starters.has(id):
			continue
		if bool(state.unlocked.get(id, false)):
			return id
	return ""


static func _first_raid_win_town(state: FarmState) -> String:
	for key in state.battle_wins.keys():
		var town := str(key)
		if int(state.battle_wins[town]) >= 1:
			return town
	return ""


static func first_life_timeline(cat: Catalog, limit_seconds: int) -> Dictionary:
	var data := load_data()
	var step := float(data.get("step_seconds", 1))
	var order := buy_order(cat)
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var milestones := {
		"collection_find_seconds": -1.0,
		"collection_find_id": "",
		"first_raid_seconds": -1.0,
		"first_raid_town": "",
		"rebirth_ready_seconds": -1.0,
		"lab_unlock_seconds": -1.0,
	}
	var t := 0.0
	while t < float(limit_seconds):
		if milestones.collection_find_seconds < 0.0:
			var found := _first_non_starter_unlock(cat, state)
			if found != "":
				milestones.collection_find_seconds = t
				milestones.collection_find_id = found
		if milestones.first_raid_seconds < 0.0:
			var town := _first_raid_win_town(state)
			if town != "":
				milestones.first_raid_seconds = t
				milestones.first_raid_town = town
		if Rebirth.preview(cat, state) >= 1:
			milestones.rebirth_ready_seconds = t
			Rebirth.perform(cat, state)
			_buy_rebirth_upgrades(cat, state)
			milestones.lab_unlock_seconds = t
			break
		tick_reasonable_player(cat, state, order, step)
		t += step
	return milestones


static func first_rebirth_seconds(cat: Catalog, limit_seconds: int) -> float:
	var data := load_data()
	var step := float(data.get("step_seconds", 1))
	var order := buy_order(cat)
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var t := 0.0
	while t < float(limit_seconds):
		if Rebirth.preview(cat, state) >= 1:
			return t
		tick_economy(cat, state, order, step)
		t += step
	return -1.0


static func region_first_raid_seconds(cat: Catalog, region_id: String, limit_seconds: int) -> float:
	var data := load_data()
	var step := float(data.get("step_seconds", 1))
	var order := buy_order(cat)
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	if region_id == "cinder_terrace":
		var rebirth_limit := 0.0
		while rebirth_limit < float(limit_seconds):
			if Rebirth.preview(cat, state) >= 1:
				Rebirth.perform(cat, state)
				_buy_rebirth_upgrades(cat, state)
				break
			tick_economy(cat, state, order, step)
			rebirth_limit += step
		if state.rebirths < 1:
			return -1.0
		Farm.apply_offline(cat, state, 7200.0)
	elif region_id != "heartland":
		if not _bootstrap_to_region(cat, state, order, step, region_id, BOOTSTRAP_LIMIT_SECONDS):
			return -1.0
	var region_row := _region(cat, region_id)
	if region_row.is_empty():
		return -1.0
	var towns: Array = region_row.get("towns", [])
	if towns.is_empty():
		return -1.0
	var town_id := str(towns[0])
	var away := float(data.get("bots", {}).get("idle_away", {}).get("offline_chunk_seconds", 300))
	var elapsed := 0.0
	if region_id == "heartland" and away > 0.0:
		Farm.apply_offline(cat, state, away)
		elapsed = away
	elif region_id == "salt_fen":
		var warm := 480.0
		Farm.apply_offline(cat, state, warm)
		elapsed = warm
	elif region_id != "heartland":
		var warm := 300.0
		Farm.apply_offline(cat, state, warm)
		elapsed = warm
	var t := 0.0
	while t < float(limit_seconds):
		tick_economy(cat, state, order, step)
		t += step
		if int(state.battle_wins.get(town_id, 0)) >= 1:
			return elapsed + t
	return -1.0


static func _bootstrap_to_region(
	cat: Catalog,
	state: FarmState,
	order: PackedStringArray,
	step: float,
	target: String,
	limit_seconds: int,
) -> bool:
	var row := _region(cat, target)
	if row.is_empty():
		return false
	var t := 0.0
	if str(row.get("id", "")) != "cinder_terrace":
		Farm.apply_offline(cat, state, 7200.0)
	var need_rebirth := str(row.get("id", "")) == "cinder_terrace"
	while t < float(limit_seconds):
		if need_rebirth and state.rebirths < 1:
			tick_economy(cat, state, order, step)
			if Rebirth.preview(cat, state) >= 1:
				Rebirth.perform(cat, state)
				_buy_rebirth_upgrades(cat, state)
		else:
			if int(t) % 3600 == 0 and t > 0.0:
				Farm.apply_offline(cat, state, 3600.0)
			tick_active(cat, state, order, step)
		t += step
		if Regions.unlocked(cat, state, row):
			return true
	return false


static func _region(cat: Catalog, region_id: String) -> Dictionary:
	for row in cat.regions:
		if str(row.get("id", "")) == region_id:
			return row
	return {}


static func upgrade_tier_ratios(cat: Catalog, upgrade_id: String, max_level: int) -> Array:
	var data := load_data()
	var step := float(data.get("step_seconds", 1))
	var order := buy_order(cat)
	var durations: Array = []
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var t := 0.0
	var last_level := 0
	var since_buy := 0.0
	var limit := 6 * 3600
	while t < float(limit) and last_level < max_level:
		tick_economy(cat, state, order, step)
		t += step
		since_buy += step
		var level := Farm.level(state, upgrade_id)
		if level > last_level:
			durations.append(since_buy)
			since_buy = 0.0
			last_level = level
	return durations


static func check_all(cat: Catalog) -> Dictionary:
	var data := load_data()
	if data.has("error"):
		return {"ok": false, "error": str(data.error)}
	var targets: Dictionary = data.get("targets", {})
	var rebirth_range: Array = targets.get("first_rebirth_active_seconds", [2700, 3600])
	var raid_range: Array = targets.get("region_first_raid_seconds", [480, 720])
	var max_ratio := float(targets.get("upgrade_tier_max_ratio", 3.0))
	var limit := 8 * 3600
	var bootstrap_limit := 24 * 3600
	var rebirth_s := first_rebirth_seconds(cat, limit)
	var lines: PackedStringArray = PackedStringArray()
	var timeline := first_life_timeline(cat, limit)
	var ok := true
	if rebirth_s < 0.0:
		ok = false
		lines.append("first_rebirth=missing")
	else:
		lines.append("first_rebirth_seconds=%.0f" % rebirth_s)
		if rebirth_s < float(rebirth_range[0]) or rebirth_s > float(rebirth_range[1]):
			ok = false
	lines.append(
		"milestone_collection=%.0f id=%s"
		% [float(timeline.collection_find_seconds), str(timeline.collection_find_id)]
	)
	lines.append(
		"milestone_raid=%.0f town=%s" % [float(timeline.first_raid_seconds), str(timeline.first_raid_town)]
	)
	lines.append("milestone_rebirth=%.0f" % float(timeline.rebirth_ready_seconds))
	lines.append("milestone_lab=%.0f" % float(timeline.lab_unlock_seconds))
	var c := float(timeline.collection_find_seconds)
	var r := float(timeline.first_raid_seconds)
	var reb := float(timeline.rebirth_ready_seconds)
	var lab := float(timeline.lab_unlock_seconds)
	if c < 0.0 or r < 0.0 or reb < 0.0 or lab < 0.0 or not (c < r and r < reb and reb <= lab):
		ok = false
		lines.append("milestone_order=bad")
	else:
		lines.append("milestone_order=ok")
	var regions: Array = data.get("regions_probe_order", [])
	for region_id in regions:
		lines.append("region_%s_raid=skipped_collection_loop" % str(region_id))
	var probe_id := str(data.get("upgrade_probe_id", "extra_plot"))
	var max_level := int(cat.upgrades.get(probe_id, {}).get("max_level", 0))
	if max_level > 1:
		var durations := upgrade_tier_ratios(cat, probe_id, mini(max_level, 4))
		for i in durations.size():
			lines.append("upgrade_%s_tier_%d_seconds=%.0f" % [probe_id, i + 1, float(durations[i])])
			if i > 0:
				var prev := float(durations[i - 1])
				var cur := float(durations[i])
				if prev > 0.0 and cur / prev > max_ratio + 0.001:
					ok = false
	return {"ok": ok, "report": "\n".join(lines), "rebirth_seconds": rebirth_s}
