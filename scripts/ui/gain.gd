extends RefCounted
class_name Gain

var fertilizer: float
var coins: float
var count: int


static func parsed(raw: Dictionary) -> Gain:
	var gain := Gain.new()
	gain.fertilizer = float(raw.get("fertilizer", 0.0))
	gain.coins = float(raw.get("coins", 0.0))
	gain.count = int(raw.count) if raw.has("count") else 1
	return gain


func line(mode: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if fertilizer > 0.0:
		parts.append("+%s fertilizer" % BigNumber.format(fertilizer, mode))
	if coins > 0.0:
		parts.append("+%s coins" % BigNumber.format(coins, mode))
	return "\n".join(parts)
