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
			return "Harvest duty (balance sim only): each worker picks at most one ripe plot per farm tick."
		"replant":
			return "Replant duty (balance sim only): sets plots to your best unlocked crop after harvest."
		"haul":
			return "Wheelbarrow: each hired spud adds %d pile slots (stock cap). Spuds leave the pile when hired." % Workers.HAUL_BONUS
		"guard":
			return "Night watch: each guard adds %.0f%% HP (stacks)." % (Workers.GUARD_STEP * 100.0)
		_:
			return "Assign spuds from the pile. Plus hires one, minus returns one if there is pile room."


static func collection_rarity_blurb() -> String:
	return "Rim color is the tier band. Pips count the step within a band."


static func crop_rarity_line(catalog: Catalog, crop_id: String) -> String:
	return shelf_help(catalog, null, crop_id)


static func tally(state: FarmState, crop_id: String) -> Dictionary:
	var pile := 0
	var assigned := 0
	for key in state.crew.keys():
		var row = state.crew[key]
		if typeof(row) == TYPE_DICTIONARY:
			assigned += int(row.get(crop_id, 0))
	return {"pile": pile, "assigned": assigned, "total": pile + assigned}


static func collection_rows(catalog: Catalog, state: FarmState) -> Array:
	var rows: Array = []
	if catalog == null or state == null:
		return rows
	for crop_id in CropLadder.collection_ids():
		if not catalog.crops.has(crop_id):
			continue
		var id := str(crop_id)
		var crop: Dictionary = catalog.crops[id]
		var unlocked := bool(state.unlocked.get(id, false))
		var roster_name := catalog.roster_name(id)
		var band := CropLadder.band(id)
		var goal := CropLadder.shelf_goal(id)
		var value_line := ""
		var perk := ""
		if unlocked:
			value_line = "%s fertilizer · %s coins" % [BigNumber.format(float(crop.get("fertilizer", 0.0))), BigNumber.format(float(crop.get("coins", 0.0)))]
			if not CropLadder.perk_effects(id).is_empty():
				perk = CropLadder.perk(id)
		var goal_line := "On the shelf"
		if goal.gt(0.0):
			goal_line = ("Unlocks at %s farm value" if not unlocked else "Unlocked at %s farm value") % BigNumber.format(goal)
		rows.append({
			"id": id,
			"name": roster_name,
			"shown": roster_name if unlocked else "???",
			"tier_band": band,
			"band_word": CropLadder.band_word(band),
			"value_line": value_line,
			"goal_line": goal_line,
			"perk": perk,
			"stage": CropLadder.stage_name(id),
			"unlocked": unlocked,
			"help": shelf_help(catalog, state, id),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return CropLadder.index_of(str(a.get("id", ""))) < CropLadder.index_of(str(b.get("id", "")))
	)
	return rows


static func _owns_any(state: FarmState, crop_id: String) -> bool:
	return tally(state, crop_id).total > 0


static func shelf_help(catalog: Catalog, state: FarmState, crop_id: String) -> String:
	if catalog == null or not catalog.crops.has(crop_id):
		return ""
	var unlocked := state != null and bool(state.unlocked.get(crop_id, false))
	var crop: Dictionary = catalog.crops[crop_id]
	var goal := CropLadder.shelf_goal(crop_id)
	var value_line := ""
	var perk := ""
	if unlocked:
		value_line = "%s fertilizer · %s coins" % [BigNumber.format(float(crop.get("fertilizer", 0.0))), BigNumber.format(float(crop.get("coins", 0.0)))]
		if not CropLadder.perk_effects(crop_id).is_empty():
			perk = CropLadder.perk(crop_id)
	var goal_line := "On the shelf"
	if goal.gt(0.0):
		goal_line = ("Unlocks at %s farm value" if not unlocked else "Unlocked at %s farm value") % BigNumber.format(goal)
	var stage := CropLadder.stage_name(crop_id)
	var parts: PackedStringArray = PackedStringArray()
	if stage != "":
		parts.append(stage)
	if perk != "":
		parts.append(perk)
	if value_line != "":
		parts.append(value_line)
	if goal_line != "":
		parts.append(goal_line)
	return ". ".join(parts)
