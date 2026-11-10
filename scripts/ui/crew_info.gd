extends RefCounted
class_name CrewInfo

const JOB_ICONS := {
	"harvest": "res://assets/ui/icons/icon_sprout.png",
	"replant": "res://assets/ui/icons/icon_seed.png",
	"haul": "res://assets/ui/icons/icon_coin.png",
	"guard": "res://assets/ui/icons/icon_shield.png",
}


static func job_icon(job_id: String) -> String:
	return str(JOB_ICONS.get(job_id, JOB_ICONS.harvest))


static func job_help(job_id: String) -> String:
	match job_id:
		"harvest":
			return "Scoop duty: each assigned spud scoops at most one ripe plot per farm tick (same wave as plot growth). Each hire removes one spud from the pile."
		"replant":
			return "Seed duty: after you scoop, replant plots with your best unlocked crop (by pay per second). Does not change payout math."
		"haul":
			return "Wheelbarrow: each hired spud adds %d pile slots (stock cap). Spuds leave the pile when hired." % Workers.HAUL_BONUS
		"guard":
			return "Night watch: each guard adds %.0f%% raid HP to marching spuds (stacks). Spuds leave the pile when hired." % (Workers.GUARD_STEP * 100.0)
		_:
			return "Assign spuds from the pile. Plus hires one, minus returns one if there is pile room."


static func collection_rarity_blurb() -> String:
	return "Rarity tints the plot stripe and lab cards only—no grow-time or scoop-pay bonus."


static func crop_rarity_line(catalog: Catalog, crop_id: String) -> String:
	if catalog == null or not catalog.crops.has(crop_id):
		return ""
	var crop: Dictionary = catalog.crops[crop_id]
	var rarity := str(crop.get("rarity", "common")).capitalize()
	var cosmetic := collection_rarity_blurb()
	var combat := ""
	for z in catalog.zombie_types:
		if typeof(z) == TYPE_DICTIONARY and str(z.get("id", "")) == crop_id and bool(z.get("playable", false)):
			combat = " Can march in raids when unlocked."
			break
	return "%s — %s%s" % [rarity, cosmetic, combat]


static func tally(state: FarmState, crop_id: String) -> Dictionary:
	var pile := int(state.army.get(crop_id, 0))
	var assigned := 0
	for key in state.crew.keys():
		var row = state.crew[key]
		if typeof(row) == TYPE_DICTIONARY:
			assigned += int(row.get(crop_id, 0))
	var deployed := 0
	if state.active_raid != null and typeof(state.active_raid) == TYPE_DICTIONARY:
		var squad = (state.active_raid as Dictionary).get("squad", {})
		if typeof(squad) == TYPE_DICTIONARY:
			deployed = int(squad.get(crop_id, 0))
	return {"pile": pile, "assigned": assigned, "deployed": deployed, "total": pile + assigned + deployed}


static func collection_rows(catalog: Catalog, state: FarmState) -> Array:
	var rows: Array = []
	if catalog == null or state == null:
		return rows
	for crop_id in catalog.crop_order:
		var id := str(crop_id)
		if not bool(state.unlocked.get(id, false)) and not _owns_any(state, id):
			continue
		var crop: Dictionary = catalog.crops[id]
		var t := tally(state, id)
		if t.total <= 0 and not bool(state.unlocked.get(id, false)):
			continue
		rows.append({
			"id": id,
			"name": str(crop.name),
			"rarity": str(crop.get("rarity", "common")),
			"tally": t,
			"help": crop_rarity_line(catalog, id),
		})
	return rows


static func _owns_any(state: FarmState, crop_id: String) -> bool:
	return tally(state, crop_id).total > 0
