extends RefCounted
class_name Lab


static func can_research(catalog: Catalog, state: FarmState, recipe_id: String) -> bool:
	return block(catalog, state, recipe_id) == ""


static func research(catalog: Catalog, state: FarmState, recipe_id: String) -> Dictionary:
	var reason := block(catalog, state, recipe_id)
	if reason != "":
		return {"ok": false, "reason": reason}
	var recipe: Dictionary = catalog.mutations[recipe_id]
	state.brains -= float(recipe.brains)
	state.coins -= float(recipe.coins)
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
	if state.brains + 0.0001 < float(recipe.brains) or state.coins + 0.0001 < float(recipe.coins):
		return "That costs more than the dirt has coughed up."
	return ""
