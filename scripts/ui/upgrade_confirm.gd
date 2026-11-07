extends RefCounted
class_name UpgradeConfirm


static func icon_path(id: String) -> String:
	return str(FarmView.UPGRADE_ICONS.get(id, FarmView.UPGRADE_ICONS["extra_plot"]))


static func effect_delta_batch(catalog: Catalog, state: FarmState, id: String, levels: int) -> String:
	var qty := maxi(1, levels)
	if qty <= 1:
		return effect_delta(catalog, state, id)
	var upgrade: Dictionary = catalog.upgrades.get(id, {})
	var effect := str(upgrade.get("effect", ""))
	var after_state := state.clone()
	for _i in qty:
		if Farm.cost(catalog, after_state, id) < 0.0:
			break
		after_state.upgrade_levels[id] = Farm.level(after_state, id) + 1
	match effect:
		"grow_speed":
			var crop_id := _sample_crop(catalog, state)
			if crop_id == "":
				return effect_delta(catalog, state, id)
			var t0 := Farm.grow_duration(catalog, state, crop_id)
			var t1 := Farm.grow_duration(catalog, after_state, crop_id)
			return "%.2fs grow → %.2fs" % [t0, t1]
		"yield_mult":
			var m0 := Farm.yield_multiplier(catalog, state)
			var m1 := Farm.yield_multiplier(catalog, after_state)
			return "%d%% pay → %d%% pay" % [int(round(m0 * 100.0)), int(round(m1 * 100.0))]
		"plot_slots":
			var b0 := Farm.plot_count(catalog, state)
			var b1 := Farm.plot_count(catalog, after_state)
			return "%d plots → %d plots" % [b0, b1]
		"offline_seconds":
			var h0 := Farm.offline_cap(catalog, state) / 3600.0
			var h1 := Farm.offline_cap(catalog, after_state) / 3600.0
			return "%.1fh away → %.1fh away" % [h0, h1]
		"brain_flat", "coin_flat":
			var unit := "brains" if effect == "brain_flat" else "coins"
			var total0 := Farm.effect_total(catalog, state, effect)
			var total1 := Farm.effect_total(catalog, after_state, effect)
			return "+%s %s/crop → +%s" % [_fmt(total0), unit, _fmt(total1)]
		_:
			return effect_delta(catalog, state, id)


static func effect_delta(catalog: Catalog, state: FarmState, id: String) -> String:
	if catalog == null or state == null:
		return ""
	var upgrade: Dictionary = catalog.upgrades.get(id, {})
	var effect := str(upgrade.get("effect", ""))
	var per := float(upgrade.get("per_level", 0.0))
	var now_lv := Farm.level(state, id)
	var next_lv := now_lv + 1
	match effect:
		"plot_slots":
			var before := Farm.plot_count(catalog, state)
			var after_state := state.clone()
			after_state.upgrade_levels[id] = next_lv
			var after := Farm.plot_count(catalog, after_state)
			return "%d plots → %d plots" % [before, after]
		"grow_speed":
			var crop_id := _sample_crop(catalog, state)
			if crop_id == "":
				return ""
			var t0 := Farm.grow_duration(catalog, state, crop_id)
			var after_state := state.clone()
			after_state.upgrade_levels[id] = next_lv
			var t1 := Farm.grow_duration(catalog, after_state, crop_id)
			return "%.2fs grow → %.2fs" % [t0, t1]
		"yield_mult":
			var m0 := Farm.yield_multiplier(catalog, state)
			var after_state := state.clone()
			after_state.upgrade_levels[id] = next_lv
			var m1 := Farm.yield_multiplier(catalog, after_state)
			return "%d%% pay → %d%% pay" % [int(round(m0 * 100.0)), int(round(m1 * 100.0))]
		"offline_seconds":
			var h0 := Farm.offline_cap(catalog, state) / 3600.0
			var after_state := state.clone()
			after_state.upgrade_levels[id] = next_lv
			var h1 := Farm.offline_cap(catalog, after_state) / 3600.0
			return "%.1fh away → %.1fh away" % [h0, h1]
		"brain_flat", "coin_flat":
			var unit := "brains" if effect == "brain_flat" else "coins"
			var total0 := Farm.effect_total(catalog, state, effect)
			var after_state := state.clone()
			after_state.upgrade_levels[id] = next_lv
			var total1 := Farm.effect_total(catalog, after_state, effect)
			return "+%s %s/crop → +%s" % [_fmt(total0), unit, _fmt(total1)]
		_:
			return UpgradeCopy.line(upgrade)


static func _fmt(v: float) -> String:
	if is_equal_approx(v, round(v)):
		return str(int(round(v)))
	return str(snapped(v, 0.1))


static func _sample_crop(catalog: Catalog, state: FarmState) -> String:
	for p in state.plots:
		if typeof(p) == TYPE_DICTIONARY:
			var id := str((p as Dictionary).get("crop_id", ""))
			if id != "" and catalog.crops.has(id):
				return id
	if catalog.crop_order.size() > 0:
		return str(catalog.crop_order[0])
	return ""
