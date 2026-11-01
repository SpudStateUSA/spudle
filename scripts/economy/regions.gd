extends RefCounted
class_name Regions

const MODIFIERS: PackedStringArray = ["none", "reward_brains", "reward_coins", "defender_hp"]


static func for_town(catalog: Catalog, town_id: String) -> Dictionary:
	for region in catalog.regions:
		var towns: Array = region.towns
		if towns.has(town_id):
			return region
	return {}


static func unlocked(catalog: Catalog, state: FarmState, region: Dictionary) -> bool:
	if region.is_empty():
		return true
	var gate: Dictionary = region.unlock
	var kind := str(gate.get("kind", ""))
	if kind == "start":
		return true
	if kind == "town":
		return int(state.battle_wins.get(str(gate.get("town", "")), 0)) >= 1
	if kind == "rebirths":
		return state.rebirths >= int(gate.get("count", 1))
	return false


static func modifier(catalog: Catalog, town_id: String, modifier_id: String) -> float:
	var region := for_town(catalog, town_id)
	if region.is_empty() or str(region.get("modifier", "")) != modifier_id:
		return 1.0
	return float(region.get("mult", 1.0))


static func pay(catalog: Catalog, town: Dictionary, won: bool) -> Dictionary:
	var purse: Dictionary = town.consolation if not won else town.rewards
	var town_id := str(town.get("id", ""))
	var brains := float(purse.get("brains", 0)) * modifier(catalog, town_id, "reward_brains")
	var coins := float(purse.get("coins", 0)) * modifier(catalog, town_id, "reward_coins")
	return {"brains": brains, "coins": coins}


static func lock_text(catalog: Catalog, state: FarmState, town: Dictionary) -> String:
	var region := for_town(catalog, str(town.get("id", "")))
	if not region.is_empty() and not unlocked(catalog, state, region):
		var gate: Dictionary = region.unlock
		if str(gate.get("kind", "")) == "rebirths":
			return "Waiting on a rebirth."
		if str(gate.get("kind", "")) == "town":
			var needed := Raid.town_by_id(catalog, str(gate.get("town", "")))
			var who := str(needed.get("name", str(gate.get("town", ""))))
			return "Waiting on " + who + "."
		return "Still shut."
	var requires := str(town.get("requires", ""))
	if requires == "":
		return "Grow a few more spuds."
	var needed := Raid.town_by_id(catalog, requires)
	return "Waiting on " + str(needed.get("name", requires)) + "."
