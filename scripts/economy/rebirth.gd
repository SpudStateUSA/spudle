extends RefCounted
class_name Rebirth

const EFFECTS: PackedStringArray = [
	"grow_speed",
	"yield_mult",
	"fertilizer_flat",
	"coin_flat",
	"offline_seconds",
	"start_fertilizer",
]


static func preview(catalog: Catalog, state: FarmState) -> int:
	var rules = catalog.rules.get("rebirth", null)
	if typeof(rules) != TYPE_DICTIONARY:
		return 0
	var per := float(rules.get("fertilizer_per_eye", 0))
	var minimum := float(rules.get("min_fertilizer", per))
	var run := LogMoney.parse(state.run_fertilizer)
	if per <= 0.0 or run.lt(minimum):
		return 0
	var lg := 0.5 * (run.log10_value() - (log(per) / log(10.0)))
	if is_nan(lg) or lg < 0.0:
		return 0
	if lg > 9.0:
		lg = 9.0
	return int(floor(pow(10.0, lg) + 0.000000001))


static func nav_soft_lock(catalog: Catalog, state: FarmState) -> bool:
	if state == null:
		return true
	if state.rebirths >= 1 or state.eyes > 0:
		return false
	return preview(catalog, state) < 1


static func note(state: FarmState, fertilizer) -> void:
	var earned := LogMoney.parse(fertilizer)
	if earned.sig <= 0.0:
		return
	state.run_fertilizer = LogMoney.parse(state.run_fertilizer).add(earned)


static func level(state: FarmState, id: String) -> int:
	return int(state.rebirth_levels.get(id, 0))


static func effect_total(catalog: Catalog, state: FarmState, effect: String) -> float:
	var total := 0.0
	for id in catalog.rebirth_order:
		var row: Dictionary = catalog.rebirth[id]
		if str(row.effect) != effect:
			continue
		total += float(level(state, id)) * float(row.per_level)
	return total


static func cost(catalog: Catalog, state: FarmState, id: String) -> int:
	if not catalog.rebirth.has(id):
		return -1
	var row: Dictionary = catalog.rebirth[id]
	var current := level(state, id)
	var max_level := int(row.max_level)
	if max_level > 0 and current >= max_level:
		return -1
	return int(round(float(row.base_cost) * pow(float(row.cost_growth), float(current))))


static func can_buy(catalog: Catalog, state: FarmState, id: String) -> bool:
	var price := cost(catalog, state, id)
	if price < 0:
		return false
	return state.eyes >= price


static func buy(catalog: Catalog, state: FarmState, id: String) -> Dictionary:
	if not can_buy(catalog, state, id):
		return {"ok": false, "cost": 0}
	var price := cost(catalog, state, id)
	state.eyes -= price
	state.rebirth_levels[id] = level(state, id) + 1
	return {"ok": true, "cost": price}


static func perform(catalog: Catalog, state: FarmState) -> Dictionary:
	var gain := preview(catalog, state)
	if gain < 1:
		return {"ok": false, "eyes": 0}
	state.eyes += gain
	state.rebirths += 1
	Farm.reset_run(catalog, state)
	RoleRoster.claim(catalog, state)
	return {"ok": true, "eyes": gain}
