extends RefCounted
class_name Catalog

const EFFECTS: PackedStringArray = [
	"plot_slots",
	"grow_speed",
	"yield_mult",
	"offline_seconds",
	"brain_flat",
	"coin_flat",
]
const RARITIES: PackedStringArray = ["common", "uncommon", "rare"]

var rules: Dictionary = {}
var crops: Dictionary = {}
var crop_order: PackedStringArray = PackedStringArray()
var upgrades: Dictionary = {}
var upgrade_order: PackedStringArray = PackedStringArray()
var buildings: Array = []
var towns: Array = []
var zombie_types: Array = []
var jobs: Dictionary = {}
var job_order: PackedStringArray = PackedStringArray()
var mutations: Dictionary = {}
var mutation_order: PackedStringArray = PackedStringArray()
var regions: Array = []
var rebirth: Dictionary = {}
var rebirth_order: PackedStringArray = PackedStringArray()
var error: String = ""


static func load_dir(dir: String) -> Catalog:
	var rules_data = _read_json(dir.path_join("rules.json"))
	var crops_data = _read_json(dir.path_join("crops.json"))
	var upgrades_data = _read_json(dir.path_join("upgrades.json"))
	var buildings_data = _read_json(dir.path_join("buildings.json"))
	var towns_data = _read_json(dir.path_join("towns.json"))
	var types_data = _read_json(dir.path_join("zombie_types.json"))
	var jobs_data = _read_json(dir.path_join("jobs.json"))
	var mutations_data = _read_json(dir.path_join("mutations.json"))
	var regions_data = _read_json(dir.path_join("regions.json"))
	var rebirth_data = _read_json(dir.path_join("rebirth.json"))
	if rules_data == null or crops_data == null or upgrades_data == null or jobs_data == null or mutations_data == null or regions_data == null or rebirth_data == null:
		var broken := Catalog.new()
		broken.error = "missing catalog file in " + dir
		return broken
	if typeof(rules_data) != TYPE_DICTIONARY:
		var broken := Catalog.new()
		broken.error = "rules.json must be an object"
		return broken
	if typeof(crops_data) != TYPE_ARRAY or typeof(upgrades_data) != TYPE_ARRAY:
		var broken := Catalog.new()
		broken.error = "crops.json and upgrades.json must be arrays"
		return broken
	if typeof(buildings_data) != TYPE_ARRAY or typeof(towns_data) != TYPE_ARRAY or typeof(types_data) != TYPE_ARRAY:
		var broken := Catalog.new()
		broken.error = "buildings, towns, and zombie_types must be arrays"
		return broken
	if typeof(jobs_data) != TYPE_ARRAY or typeof(mutations_data) != TYPE_ARRAY:
		var broken := Catalog.new()
		broken.error = "jobs and mutations must be arrays"
		return broken
	if typeof(regions_data) != TYPE_ARRAY or typeof(rebirth_data) != TYPE_ARRAY:
		var broken := Catalog.new()
		broken.error = "regions and rebirth must be arrays"
		return broken
	var cat := from_parts(rules_data, crops_data, upgrades_data, buildings_data, towns_data, types_data, jobs_data, [], regions_data, rebirth_data)
	if cat.error != "":
		return cat
	var role_err := RoleRoster.apply(cat)
	if role_err != "":
		cat.error = role_err
		return cat
	role_err = _take_mutations(cat, mutations_data)
	if role_err != "":
		cat.error = role_err
	return cat


static func from_parts(
	rules_in: Dictionary,
	crop_rows: Array,
	upgrade_rows: Array,
	buildings_in: Array,
	towns_in: Array,
	types_in: Array,
	jobs_in: Array,
	mutations_in: Array,
	regions_in: Array = [],
	rebirth_in: Array = [],
) -> Catalog:
	var cat := Catalog.new()
	cat.buildings = buildings_in.duplicate(true)
	cat.towns = towns_in.duplicate(true)
	cat.zombie_types = types_in.duplicate(true)
	var err := _validate_rules(rules_in)
	if err != "":
		cat.error = err
		return cat
	cat.rules = rules_in.duplicate(true)
	err = _take_crops(cat, crop_rows)
	if err != "":
		cat.error = err
		return cat
	err = _take_jobs(cat, jobs_in)
	if err != "":
		cat.error = err
		return cat
	err = _take_mutations(cat, mutations_in)
	if err != "":
		cat.error = err
		return cat
	err = _take_upgrades(cat, upgrade_rows)
	if err != "":
		cat.error = err
		return cat
	err = _take_regions(cat, regions_in)
	if err != "":
		cat.error = err
		return cat
	err = _take_rebirth(cat, rebirth_in)
	if err != "":
		cat.error = err
		return cat
	var pattern: Array = cat.rules.plot_crop_pattern
	if pattern.is_empty():
		cat.error = "plot_crop_pattern is empty"
		return cat
	for crop_id in pattern:
		if not cat.crops.has(str(crop_id)):
			cat.error = "plot pattern names unknown crop " + str(crop_id)
			return cat
	if cat.rules.has("battle"):
		err = _validate_battle(cat)
		if err != "":
			cat.error = err
			return cat
	_sync_roster_names(cat)
	return cat


static func _sync_roster_names(cat: Catalog) -> void:
	for row in cat.zombie_types:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var id := str(row.get("id", ""))
		if id == "" or not cat.crops.has(id):
			continue
		var roster_name := str(row.get("name", ""))
		if roster_name != "":
			cat.crops[id]["name"] = roster_name


func roster_name(crop_id: String) -> String:
	var id := str(crop_id)
	for row in zombie_types:
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) == id:
			var nm := str(row.get("name", ""))
			if nm != "":
				return nm
	if crops.has(id):
		return str(crops[id].get("name", id))
	return id


static func _validate_rules(rules_in: Dictionary) -> String:
	for key in ["starting_plots", "max_plots", "base_offline_seconds", "autosave_seconds", "starting_brains", "starting_coins", "plot_crop_pattern"]:
		if not rules_in.has(key):
			return "rules missing " + key
	if typeof(rules_in.plot_crop_pattern) != TYPE_ARRAY:
		return "plot_crop_pattern must be an array"
	if int(rules_in.starting_plots) < 1:
		return "starting_plots must be at least 1"
	if int(rules_in.max_plots) < int(rules_in.starting_plots):
		return "max_plots is below starting_plots"
	if float(rules_in.base_offline_seconds) < 0.0:
		return "base_offline_seconds is negative"
	return ""


static func _take_crops(cat: Catalog, rows: Array) -> String:
	if rows.is_empty():
		return "crops catalog is empty"
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			return "crop row is not an object"
		var id := str(row.get("id", ""))
		if id == "":
			return "crop is missing an id"
		if cat.crops.has(id):
			return "duplicate crop id " + id
		var grow := float(row.get("grow_seconds", 0))
		if grow <= 0.0:
			return "crop " + id + " has no grow time"
		var rarity := str(row.get("rarity", "common"))
		if not RARITIES.has(rarity):
			return "crop " + id + " has a bad rarity"
		var portrait := str(row.get("portrait", ""))
		cat.crops[id] = {
			"id": id,
			"name": str(row.get("name", id)),
			"grow_seconds": grow,
			"brains": float(row.get("brains", 0)),
			"coins": float(row.get("coins", 0)),
			"rarity": rarity,
			"portrait": portrait,
		}
		cat.crop_order.append(id)
	return ""


static func _take_jobs(cat: Catalog, rows: Array) -> String:
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			return "job row is not an object"
		var id := str(row.get("id", ""))
		if id == "":
			return "job is missing an id"
		if cat.jobs.has(id):
			return "duplicate job id " + id
		var max_n := int(row.get("max", 0))
		if max_n < 1:
			return "job " + id + " has a bad max"
		if str(row.get("name", "")) == "":
			return "job " + id + " needs a name"
		cat.jobs[id] = {
			"id": id,
			"name": str(row.get("name", id)),
			"max": max_n,
		}
		cat.job_order.append(id)
	return ""


static func _take_mutations(cat: Catalog, rows: Array) -> String:
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			return "recipe row is not an object"
		var id := str(row.get("id", ""))
		if id == "":
			return "recipe is missing an id"
		if cat.mutations.has(id):
			return "duplicate recipe id " + id
		if not cat.crops.has(id):
			return "recipe " + id + " has no crop"
		var verb := str(row.get("verb", ""))
		if verb != "mutate" and verb != "splice":
			return "recipe " + id + " has a bad verb"
		var parents_raw = row.get("parents", [])
		if typeof(parents_raw) != TYPE_ARRAY or parents_raw.is_empty():
			return "recipe " + id + " has no parents"
		var parents: Array = []
		for parent_id in parents_raw:
			var pid := str(parent_id)
			if not cat.crops.has(pid):
				return "recipe " + id + " has an unknown parent"
			parents.append(pid)
		if verb == "mutate" and parents.size() != 1:
			return "recipe " + id + " mutate needs one parent"
		if verb == "splice" and parents.size() < 2:
			return "recipe " + id + " splice needs two parents"
		var cost = row.get("cost", null)
		if typeof(cost) != TYPE_DICTIONARY:
			return "recipe " + id + " has a bad cost"
		var brains := float(cost.get("brains", -1))
		var coins := float(cost.get("coins", -1))
		if brains < 0.0 or coins < 0.0:
			return "recipe " + id + " has a bad cost"
		var rarity := str(row.get("rarity", ""))
		if not RARITIES.has(rarity):
			return "recipe " + id + " has a bad rarity"
		var trait_name := str(row.get("trait", ""))
		var blurb := str(row.get("blurb", ""))
		if trait_name == "" or blurb == "":
			return "recipe " + id + " needs a trait and a blurb"
		cat.mutations[id] = {
			"id": id,
			"verb": verb,
			"parents": parents,
			"brains": brains,
			"coins": coins,
			"rarity": rarity,
			"trait": trait_name,
			"blurb": blurb,
		}
		cat.mutation_order.append(id)
	return ""


static func _take_upgrades(cat: Catalog, rows: Array) -> String:
	if rows.is_empty():
		return "upgrades catalog is empty"
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			return "upgrade row is not an object"
		var id := str(row.get("id", ""))
		if id == "":
			return "upgrade is missing an id"
		if cat.upgrades.has(id):
			return "duplicate upgrade id " + id
		var effect := str(row.get("effect", ""))
		if not EFFECTS.has(effect):
			return "unknown effect " + effect
		var currency := str(row.get("currency", ""))
		if currency != "brains" and currency != "coins":
			return "upgrade " + id + " has a bad currency"
		var growth := float(row.get("cost_growth", 0))
		if growth <= 0.0:
			return "upgrade " + id + " has a bad cost growth"
		cat.upgrades[id] = {
			"id": id,
			"name": str(row.get("name", id)),
			"description": str(row.get("description", "")),
			"currency": currency,
			"base_cost": float(row.get("base_cost", 0)),
			"cost_growth": growth,
			"max_level": int(row.get("max_level", 0)),
			"effect": effect,
			"per_level": float(row.get("per_level", 0)),
		}
		cat.upgrade_order.append(id)
	return ""


static func _take_regions(cat: Catalog, rows: Array) -> String:
	var town_ids := {}
	for town in cat.towns:
		if typeof(town) == TYPE_DICTIONARY:
			town_ids[str(town.get("id", ""))] = true
	var seen_town := {}
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			return "region row is not an object"
		var id := str(row.get("id", ""))
		if id == "":
			return "region is missing an id"
		for prior in cat.regions:
			if str(prior.get("id", "")) == id:
				return "duplicate region id " + id
		if str(row.get("name", "")) == "" or str(row.get("blurb", "")) == "":
			return "region " + id + " needs a name and a blurb"
		var modifier := str(row.get("modifier", ""))
		if not Regions.MODIFIERS.has(modifier):
			return "region " + id + " has a bad modifier"
		var mult := float(row.get("mult", 0))
		if mult <= 0.0:
			return "region " + id + " has a bad multiplier"
		var unlock = row.get("unlock", null)
		if typeof(unlock) != TYPE_DICTIONARY:
			return "region " + id + " has a bad unlock"
		var kind := str(unlock.get("kind", ""))
		var gate := {"kind": kind, "town": "", "count": 0}
		if kind == "start":
			pass
		elif kind == "town":
			var town_id := str(unlock.get("town", ""))
			if not town_ids.has(town_id):
				return "region " + id + " unlocks from an unknown town"
			gate.town = town_id
		elif kind == "rebirths":
			var count := int(unlock.get("count", 0))
			if count < 1:
				return "region " + id + " needs a rebirth count"
			gate.count = count
		else:
			return "region " + id + " has a bad unlock"
		var listed = row.get("towns", [])
		if typeof(listed) != TYPE_ARRAY or listed.is_empty():
			return "region " + id + " has no towns"
		var towns: Array = []
		for town_id in listed:
			var tid := str(town_id)
			if not town_ids.has(tid):
				return "region " + id + " names an unknown town"
			if seen_town.has(tid):
				return "town " + tid + " is in two regions"
			seen_town[tid] = true
			towns.append(tid)
		cat.regions.append({
			"id": id,
			"name": str(row.get("name", id)),
			"blurb": str(row.get("blurb", "")),
			"modifier": modifier,
			"mult": mult,
			"unlock": gate,
			"towns": towns,
		})
	if not rows.is_empty():
		for town_id in town_ids.keys():
			if str(town_id) != "" and not seen_town.has(str(town_id)):
				return "town " + str(town_id) + " is not in a region"
	return ""


static func _take_rebirth(cat: Catalog, rows: Array) -> String:
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			return "rebirth row is not an object"
		var id := str(row.get("id", ""))
		if id == "":
			return "rebirth upgrade is missing an id"
		if cat.rebirth.has(id):
			return "duplicate rebirth id " + id
		var effect := str(row.get("effect", ""))
		if not Rebirth.EFFECTS.has(effect):
			return "rebirth " + id + " has a bad effect"
		var growth := float(row.get("cost_growth", 0))
		if growth <= 0.0 or float(row.get("base_cost", 0)) <= 0.0:
			return "rebirth " + id + " has a bad cost"
		if str(row.get("name", "")) == "":
			return "rebirth " + id + " needs a name"
		cat.rebirth[id] = {
			"id": id,
			"name": str(row.get("name", id)),
			"description": str(row.get("description", "")),
			"base_cost": float(row.get("base_cost", 0)),
			"cost_growth": growth,
			"max_level": int(row.get("max_level", 0)),
			"effect": effect,
			"per_level": float(row.get("per_level", 0)),
		}
		cat.rebirth_order.append(id)
	if not rows.is_empty():
		var rules = cat.rules.get("rebirth", null)
		if typeof(rules) != TYPE_DICTIONARY or float(rules.get("brains_per_eye", 0)) <= 0.0 or float(rules.get("min_brains", -1)) < 0.0:
			return "rebirth rules are missing"
	return ""


static func _validate_battle(cat: Catalog) -> String:
	var battle = cat.rules.get("battle", null)
	if typeof(battle) != TYPE_DICTIONARY:
		return "battle rules must be an object"
	for key in ["stock_cap", "squad_size", "unlock_grown"]:
		if int(battle.get(key, 0)) < 1:
			return "battle " + key + " must be at least 1"
	if float(battle.get("tick_seconds", 0)) <= 0.0 or float(battle.get("max_seconds", 0)) <= 0.0:
		return "battle timing must be positive"
	if float(battle.get("melee_range", 0)) <= 0.0 or float(battle.get("lane_length", 0)) <= float(battle.get("melee_range", 0)):
		return "battle lane is shorter than melee range"
	if float(battle.get("sprite_layout", 0)) < 64.0:
		return "battle sprite layout is too small"
	var rally = battle.get("rally", null)
	if typeof(rally) != TYPE_DICTIONARY or float(rally.get("cooldown", 0)) <= 0.0 or float(rally.get("duration", 0)) <= 0.0 or float(rally.get("atk_mult", 0)) <= 0.0 or str(rally.get("name", "")) == "":
		return "battle rally is incomplete"
	var cheer = battle.get("cheer", null)
	var heal := float(cheer.get("heal_fraction", -1)) if typeof(cheer) == TYPE_DICTIONARY else -1.0
	if typeof(cheer) != TYPE_DICTIONARY or float(cheer.get("cooldown", 0)) <= 0.0 or heal < 0.0 or heal > 1.0 or str(cheer.get("name", "")) == "":
		return "battle cheer is incomplete"
	var speeds = battle.get("speeds", [])
	if typeof(speeds) != TYPE_ARRAY or speeds.is_empty():
		return "battle speeds are empty"
	for speed in speeds:
		if float(speed) <= 0.0:
			return "battle speed must be positive"
	var combat_ids := {}
	for row in cat.zombie_types:
		if typeof(row) != TYPE_DICTIONARY:
			return "zombie type is not an object"
		var id := str(row.get("id", ""))
		var combat = row.get("combat", null)
		if typeof(combat) != TYPE_DICTIONARY:
			return "zombie " + id + " has no combat"
		for stat in ["hp", "atk", "interval"]:
			if float(combat.get(stat, 0)) <= 0.0:
				return "zombie " + id + " has a bad " + stat
		if float(combat.get("speed", -1)) < 0.0:
			return "zombie " + id + " has a bad speed"
		combat_ids[id] = true
	var seen := {}
	for town in cat.towns:
		if typeof(town) != TYPE_DICTIONARY:
			return "town is not an object"
		var id := str(town.get("id", ""))
		if id == "" or seen.has(id):
			return "town id is missing or duplicated"
		seen[id] = true
		if str(town.get("name", "")) == "" or str(town.get("blurb", "")) == "":
			return "town " + id + " needs a name and a blurb"
		if float(town.get("cooldown_seconds", -1)) < 0.0:
			return "town " + id + " has a bad cooldown"
		for purse_name in ["rewards", "consolation"]:
			var purse = town.get(purse_name, null)
			if typeof(purse) != TYPE_DICTIONARY or float(purse.get("brains", -1)) < 0.0 or float(purse.get("coins", -1)) < 0.0:
				return "town " + id + " has a bad " + purse_name
		var requires := str(town.get("requires", ""))
		if requires != "" and not seen.has(requires):
			return "town " + id + " requires a later or unknown town"
		var defenders = town.get("defenders", [])
		if typeof(defenders) != TYPE_ARRAY or defenders.is_empty():
			return "town " + id + " has no defenders"
		for defender in defenders:
			if typeof(defender) != TYPE_DICTIONARY:
				return "town " + id + " defender is not an object"
			var type_id := str(defender.get("type", ""))
			if int(defender.get("count", 0)) < 1 or not combat_ids.has(type_id):
				return "town " + id + " defender is unknown"
	return ""


static func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		return null
	return JSON.parse_string(text)
