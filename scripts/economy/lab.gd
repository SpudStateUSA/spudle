extends RefCounted
class_name Lab

const ALREADY := "That spud is already in the dirt."


static func already_found(state: FarmState, recipe_id: String) -> bool:
	return state != null and bool(state.unlocked.get(recipe_id, false))


static func row_bucket(catalog: Catalog, state: FarmState, recipe_id: String) -> int:
	if already_found(state, recipe_id):
		return 2
	if can_research(catalog, state, recipe_id):
		return 0
	return 1


static func sorted_recipe_ids(catalog: Catalog, state: FarmState) -> PackedStringArray:
	var out := PackedStringArray()
	if catalog == null:
		return out
	var pairs: Array = []
	for recipe_id in catalog.mutation_order:
		var id := str(recipe_id)
		pairs.append({"id": id, "bucket": row_bucket(catalog, state, id), "order": catalog.mutation_order.find(id)})
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.bucket) != int(b.bucket):
			return int(a.bucket) < int(b.bucket)
		return int(a.order) < int(b.order)
	)
	for row in pairs:
		out.append(str(row.id))
	return out


static func display_block(catalog: Catalog, state: FarmState, recipe_id: String) -> String:
	if already_found(state, recipe_id):
		return ""
	return block(catalog, state, recipe_id)


static func can_research(catalog: Catalog, state: FarmState, recipe_id: String) -> bool:
	return block(catalog, state, recipe_id) == ""


static func research(catalog: Catalog, state: FarmState, recipe_id: String) -> Dictionary:
	var reason := block(catalog, state, recipe_id)
	if reason != "":
		return {"ok": false, "reason": reason}
	var recipe: Dictionary = catalog.mutations[recipe_id]
	var mult := recipe_cost_mult(state)
	state.fertilizer = LogMoney.parse(state.fertilizer).sub(float(recipe.fertilizer) * mult).max_zero()
	state.coins = LogMoney.parse(state.coins).sub(float(recipe.coins) * mult).max_zero()
	state.unlocked[recipe_id] = true
	RoleRoster.claim(catalog, state)
	return {"ok": true, "reason": ""}


static func block(catalog: Catalog, state: FarmState, recipe_id: String) -> String:
	if not catalog.mutations.has(recipe_id):
		return "No such recipe."
	if bool(state.unlocked.get(recipe_id, false)):
		return "That spud is already in the dirt."
	var recipe: Dictionary = catalog.mutations[recipe_id]
	var parents: Array = recipe.parents
	for parent_id in parents:
		if not bool(state.unlocked.get(str(parent_id), false)):
			return "The parent spuds are still locked."
	var cost_mult := maxf(0.1, 1.0 + CropLadder.tier_effect_total(state, "lab_cost_mult"))
	var fertilizer_cost := float(recipe.fertilizer) * cost_mult
	var coins_cost := float(recipe.coins) * cost_mult
	if not LogMoney.parse(state.fertilizer).ge(fertilizer_cost) or not LogMoney.parse(state.coins).ge(coins_cost):
		return "That costs more than the dirt has coughed up."
	return ""


static func recipe_cost_mult(state: FarmState) -> float:
	return maxf(0.1, 1.0 + CropLadder.tier_effect_total(state, "lab_cost_mult"))
