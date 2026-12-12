extends RefCounted
class_name CropLadder

const DATA_PATH := "res://data/crop_ladder.json"

const BAND_RARITY := {
	"grey": "common",
	"green": "uncommon",
	"blue": "rare",
	"purple": "epic",
	"gold": "legendary",
}

static var _table: Dictionary = {}
static var _loaded := false


static func reload() -> String:
	_loaded = false
	_table = {}
	return _ensure()


static func tiers() -> Array:
	if _ensure() != "":
		return []
	var rows = _table.get("tiers", [])
	if typeof(rows) != TYPE_ARRAY:
		return []
	return rows


static func count() -> int:
	return tiers().size()


static func collection_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for i in count():
		out.append(crop_id_for(i))
	return out


static func tier(index: int) -> Dictionary:
	var rows := tiers()
	if index < 0 or index >= rows.size():
		return {}
	var row = rows[index]
	if typeof(row) != TYPE_DICTIONARY:
		return {}
	return row


static func crop_id_for(index: int) -> String:
	return str(tier(index).get("crop_id", ""))


static func index_of(crop_id: String) -> int:
	var rows := tiers()
	for i in rows.size():
		var row = rows[i]
		if typeof(row) == TYPE_DICTIONARY and str(row.get("crop_id", "")) == crop_id:
			return i
	return -1


static func upgrade_goal(index: int) -> LogMoney:
	return LogMoney.parse(tier(index).get("upgrade_goal", 0))


static func shelf_goal(crop_id: String) -> LogMoney:
	return LogMoney.parse(tier(index_of(crop_id)).get("shelf_goal", 0))


static func band(crop_id: String) -> String:
	return str(tier(index_of(crop_id)).get("tier_band", ""))


static func band_word(band_name: String) -> String:
	if band_name == "":
		return ""
	return band_name.substr(0, 1).to_upper() + band_name.substr(1)


static func band_color(band_name: String, colorblind: bool = false) -> Color:
	var style := band_style_for_band(band_name)
	var hex := str(style.get("rim", ""))
	if hex != "" and not colorblind:
		return Color(hex)
	var key := str(BAND_RARITY.get(band_name, "common"))
	return RarityColors.color_for(key, colorblind)


static func frame_outline_hex() -> String:
	if _ensure() != "":
		return OUTLINE_FALLBACK
	return str(_table.get("frame_outline", OUTLINE_FALLBACK))


static func frame_well_hex() -> String:
	if _ensure() != "":
		return WELL_FALLBACK
	return str(_table.get("frame_well", WELL_FALLBACK))


const OUTLINE_FALLBACK := "#1a120b"
const WELL_FALLBACK := "#3a2a1c"


static func band_style_for_band(band_name: String) -> Dictionary:
	if _ensure() != "":
		return {}
	var styles = _table.get("band_styles", {})
	if typeof(styles) != TYPE_DICTIONARY:
		return {}
	var row = styles.get(band_name, {})
	if typeof(row) != TYPE_DICTIONARY:
		return {}
	return row


static func frame_style(crop_id: String) -> Dictionary:
	var band_name := band(crop_id)
	if crop_id == "shambler_russet":
		var sham := band_style_for_band("shambler")
		if not sham.is_empty():
			return sham
	return band_style_for_band(band_name)


static func pip_in_band(crop_id: String) -> int:
	var index := index_of(crop_id)
	if index < 0:
		return 0
	var band_name := band(crop_id)
	var count := 0
	for i in index + 1:
		if band(crop_id_for(i)) == band_name:
			count += 1
	return clampi(count, 1, 4)


static func pip_in_band_index(tier_index: int) -> int:
	return pip_in_band(crop_id_for(tier_index))


static func perk(crop_id: String) -> String:
	var row := tier(index_of(crop_id))
	var blurb := str(row.get("perk_blurb", ""))
	if blurb == "":
		return ""
	return blurb


static func perk_effects(crop_id: String) -> Array:
	var raw = tier(index_of(crop_id)).get("perk_effects", [])
	if typeof(raw) != TYPE_ARRAY:
		return []
	return raw


static func tier_effect_total(state: FarmState, effect_type: String) -> float:
	if state == null or effect_type == "":
		return 0.0
	var total := 0.0
	for i in count():
		var id := crop_id_for(i)
		if not bool(state.unlocked.get(id, false)):
			continue
		for eff in perk_effects(id):
			if typeof(eff) != TYPE_DICTIONARY:
				continue
			if str(eff.get("type", "")) == effect_type:
				total += float(eff.get("value", 0.0))
	return total


static func stage_name(crop_id: String) -> String:
	return str(tier(index_of(crop_id)).get("stage", ""))


static func stage_groups() -> PackedStringArray:
	if _ensure() != "":
		return PackedStringArray()
	var stages = _table.get("stages", [])
	if typeof(stages) != TYPE_ARRAY:
		return PackedStringArray()
	var out := PackedStringArray()
	for s in stages:
		out.append(str(s))
	return out


static func display_name(crop_id: String) -> String:
	var name := str(tier(index_of(crop_id)).get("display_name", ""))
	if name == "":
		return crop_id
	return name


static func apply(cat: Catalog) -> String:
	var err := _ensure()
	if err != "":
		return err
	if cat == null:
		return "catalog is missing"
	for row in tiers():
		var id := str(row.get("crop_id", ""))
		if id == "" or not cat.crops.has(id):
			return "ladder crop missing from catalog: " + id
		var crop: Dictionary = cat.crops[id]
		crop["fertilizer"] = float(row.get("fertilizer", 0.0))
		crop["coins"] = float(row.get("coins", 0.0))
		crop["grow_seconds"] = float(row.get("grow_seconds", 0.0))
		var shown := str(row.get("display_name", ""))
		if shown != "":
			crop["name"] = shown
	return ""


static func _ensure() -> String:
	if _loaded:
		return str(_table.get("_error", ""))
	_loaded = true
	_table = {}
	if not FileAccess.file_exists(DATA_PATH):
		_table["_error"] = "crop ladder file is missing"
		return str(_table["_error"])
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		_table["_error"] = "crop ladder is not an object"
		return str(_table["_error"])
	var rows = parsed.get("tiers", [])
	if typeof(rows) != TYPE_ARRAY or rows.size() != 17:
		_table["_error"] = "crop ladder needs 17 tiers"
		return str(_table["_error"])
	var seen := {}
	var last_upgrade := LogMoney.zero()
	var last_shelf := LogMoney.zero()
	for i in rows.size():
		var row = rows[i]
		if typeof(row) != TYPE_DICTIONARY:
			_table["_error"] = "ladder tier is not an object"
			return str(_table["_error"])
		var id := str(row.get("crop_id", ""))
		if id == "" or seen.has(id):
			_table["_error"] = "ladder crop ids must be unique"
			return str(_table["_error"])
		seen[id] = true
		if int(row.get("tier", -1)) != i:
			_table["_error"] = "ladder tier index is out of order"
			return str(_table["_error"])
		if float(row.get("grow_seconds", 0.0)) <= 0.0:
			_table["_error"] = id + " needs a grow time"
			return str(_table["_error"])
		if i > 0:
			var goal := LogMoney.parse(row.get("upgrade_goal", 0))
			if not goal.ge(last_upgrade):
				_table["_error"] = id + " upgrade goal must not drop"
				return str(_table["_error"])
			last_upgrade = goal
		var shelf := LogMoney.parse(row.get("shelf_goal", 0))
		if i > 0 and shelf.lt(last_shelf):
			_table["_error"] = id + " shelf goal must not drop"
			return str(_table["_error"])
		last_shelf = shelf
	if str(rows[0].get("crop_id", "")) != "plain_potato":
		_table["_error"] = "ladder must start at plain_potato"
		return str(_table["_error"])
	if str(rows[16].get("crop_id", "")) != "shambler_russet":
		_table["_error"] = "ladder must end at shambler_russet"
		return str(_table["_error"])
	var styles = parsed.get("band_styles", {})
	if typeof(styles) != TYPE_DICTIONARY:
		_table["_error"] = "ladder needs band_styles"
		return str(_table["_error"])
	for band_id in ["grey", "green", "blue", "purple", "gold", "shambler"]:
		if not styles.has(band_id):
			_table["_error"] = "band_styles missing " + band_id
			return str(_table["_error"])
	var stages = parsed.get("stages", [])
	if typeof(stages) != TYPE_ARRAY or stages.size() != 3:
		_table["_error"] = "ladder needs three stage groups"
		return str(_table["_error"])
	var want_groups := PackedStringArray(["Seedling", "Field", "Harvest"])
	for i in 3:
		if str(stages[i]) != want_groups[i]:
			_table["_error"] = "ladder stage group %d must be %s" % [i, want_groups[i]]
			return str(_table["_error"])
	var allowed := {}
	for name in want_groups:
		allowed[name] = true
	for row in rows:
		var stage := str(row.get("stage", ""))
		if not allowed.has(stage):
			_table["_error"] = "ladder tier uses unknown stage " + stage
			return str(_table["_error"])
	_table = parsed
	return ""
