extends RefCounted
class_name UpgradeInfo

const EXAMPLE_CROP := "plain_potato"


static func shop(catalog: Catalog, state: FarmState, upgrade: Dictionary) -> String:
	return _effect_text(catalog, state, upgrade, false)


static func rebirth(catalog: Catalog, state: FarmState, row: Dictionary) -> String:
	return _effect_text(catalog, state, row, true)


static func lab(catalog: Catalog, recipe_id: String) -> String:
	if not catalog.mutations.has(recipe_id) or not catalog.crops.has(recipe_id):
		return ""
	var recipe: Dictionary = catalog.mutations[recipe_id]
	var crop: Dictionary = catalog.crops[recipe_id]
	var parents: Array = recipe.get("parents", [])
	var names: PackedStringArray = []
	for parent_id in parents:
		var parent := str(parent_id)
		if catalog.crops.has(parent):
			names.append(str(catalog.crops[parent].get("name", parent)))
		else:
			names.append(parent)
	return "%s\n%s\nCosts %s brains and %s coins.\nParents: %s.\nLost on rebirth." % [
		str(crop.get("name", recipe_id)),
		str(recipe.get("blurb", "")),
		_num(float(recipe.get("brains", 0))),
		_num(float(recipe.get("coins", 0))),
		", ".join(names),
	]


static func _effect_text(catalog: Catalog, state: FarmState, row: Dictionary, stays: bool) -> String:
	var effect := str(row.get("effect", ""))
	var per := float(row.get("per_level", 0))
	var id := str(row.get("id", ""))
	var level := Rebirth.level(state, id) if stays else Farm.level(state, id)
	var max_level := int(row.get("max_level", 0))
	var lines: PackedStringArray = []
	lines.append(_benefit(effect, per))
	lines.append(_now(catalog, state, effect, per, level))
	if max_level > 0 and level >= max_level:
		lines.append("Max level %d." % max_level)
	else:
		lines.append(_next(catalog, state, effect, per, level))
		lines.append("Max level %d." % max_level if max_level > 0 else "No level cap.")
	lines.append("Stays after a rebirth." if stays else "Lost on rebirth.")
	return "\n".join(lines)


static func _benefit(effect: String, per: float) -> String:
	match effect:
		"plot_slots":
			if is_equal_approx(per, 1.0):
				return "One more plot per level."
			return "%s more plots per level." % _num(per)
		"grow_speed":
			return "Plots finish %s%% faster per level." % _num(per * 100.0)
		"yield_mult":
			return "Each harvest pays %s%% more per level." % _num(per * 100.0)
		"offline_seconds":
			return "+%s hours of growth while you are away, per level." % _num(per / 3600.0)
		"brain_flat":
			return "+%s brains per crop, per level." % _num(per)
		"coin_flat":
			return "+%s coins per crop, per level." % _num(per)
		"start_brains":
			return "The next life starts with %s extra brains per level." % _num(per)
		_:
			return "Each level changes the farm."


static func _now(catalog: Catalog, state: FarmState, effect: String, per: float, level: int) -> String:
	var crop := _example(catalog)
	var crop_id := str(crop.get("id", ""))
	var name := str(crop.get("name", "A crop"))
	match effect:
		"plot_slots":
			return "Level %d. You have %d plots." % [level, Farm.plot_count(catalog, state)]
		"grow_speed":
			var live := Farm.grow_duration(catalog, state, crop_id)
			return "Level %d. A %s takes %ss now. The base grow time is %ss." % [
				level, name, _num(live), _num(float(crop.get("grow_seconds", 0))),
			]
		"yield_mult", "brain_flat", "coin_flat":
			var pay := Farm.payout(catalog, state, crop_id)
			return "Level %d is %s from this row. A %s pays %s brains and %s coins." % [
				level, _row_amount(effect, per, level), name, _num(float(pay.brains)), _num(float(pay.coins)),
			]
		"offline_seconds":
			return "Level %d. Away growth is capped at %s hours." % [level, _num(Farm.offline_cap(catalog, state) / 3600.0)]
		"start_brains":
			var start := float(catalog.rules.get("starting_brains", 0)) + Farm.effect_total(catalog, state, "start_brains")
			return "Level %d. The next life starts with %s brains." % [level, _num(start)]
		_:
			return "Level %d." % level


static func _next(catalog: Catalog, state: FarmState, effect: String, per: float, level: int) -> String:
	var crop := _example(catalog)
	var crop_id := str(crop.get("id", ""))
	var name := str(crop.get("name", "A crop"))
	var upcoming := level + 1
	match effect:
		"plot_slots":
			var cap := int(catalog.rules.get("max_plots", 99))
			var plots := mini(cap, Farm.plot_count(catalog, state) + int(round(per)))
			return "Next level: %d plots." % plots
		"grow_speed":
			var base := float(crop.get("grow_seconds", 0))
			var seconds := base / maxf(0.05, Farm.grow_multiplier(catalog, state) + per)
			return "Next level: %s%%, so a %s takes %ss." % [_num(upcoming * per * 100.0), name, _num(seconds)]
		"yield_mult", "brain_flat", "coin_flat":
			var pay := _payout_plus(catalog, state, crop_id, effect, per)
			return "Next level: %s. A %s would pay %s brains and %s coins." % [
				_row_amount(effect, per, upcoming), name, _num(pay.x), _num(pay.y),
			]
		"offline_seconds":
			return "Next level: %s hours away." % _num((Farm.offline_cap(catalog, state) + per) / 3600.0)
		"start_brains":
			var start := float(catalog.rules.get("starting_brains", 0)) + Farm.effect_total(catalog, state, "start_brains") + per
			return "Next level: the next life starts with %s brains." % _num(start)
		_:
			return "Next level: %d." % upcoming


static func _payout_plus(catalog: Catalog, state: FarmState, crop_id: String, effect: String, per: float) -> Vector2:
	if not catalog.crops.has(crop_id):
		return Vector2.ZERO
	var crop: Dictionary = catalog.crops[crop_id]
	var mult := Farm.yield_multiplier(catalog, state)
	var brains := Farm.effect_total(catalog, state, "brain_flat")
	var coins := Farm.effect_total(catalog, state, "coin_flat")
	if effect == "yield_mult":
		mult += per
	elif effect == "brain_flat":
		brains += per
	elif effect == "coin_flat":
		coins += per
	return Vector2(
		maxf(0.0, (float(crop.get("brains", 0)) + brains) * maxf(0.0, mult)),
		maxf(0.0, (float(crop.get("coins", 0)) + coins) * maxf(0.0, mult))
	)


static func _row_amount(effect: String, per: float, level: int) -> String:
	if effect == "brain_flat" or effect == "coin_flat":
		return _num(level * per)
	return "%s%%" % _num(level * per * 100.0)


static func _example(catalog: Catalog) -> Dictionary:
	var pattern: Array = []
	if typeof(catalog.rules) == TYPE_DICTIONARY and catalog.rules.has("plot_crop_pattern"):
		pattern = catalog.rules.plot_crop_pattern
	for raw_id in pattern:
		var crop_id := str(raw_id)
		if catalog.crops.has(crop_id):
			var crop: Dictionary = catalog.crops[crop_id].duplicate(true)
			crop["id"] = crop_id
			return crop
	if catalog.crops.has(EXAMPLE_CROP):
		var fallback: Dictionary = catalog.crops[EXAMPLE_CROP].duplicate(true)
		fallback["id"] = EXAMPLE_CROP
		return fallback
	if catalog.crop_order.is_empty():
		return {}
	var id := str(catalog.crop_order[0])
	var first: Dictionary = catalog.crops[id].duplicate(true)
	first["id"] = id
	return first


static func _num(value: float) -> String:
	if is_equal_approx(value, round(value)):
		return str(int(round(value)))
	return str(snapped(value, 0.1))
