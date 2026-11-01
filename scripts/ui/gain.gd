extends RefCounted
class_name Gain

var brains: float
var coins: float
var count: int


static func parsed(raw: Dictionary) -> Gain:
	var gain := Gain.new()
	gain.brains = float(raw.get("brains", 0.0))
	gain.coins = float(raw.get("coins", 0.0))
	gain.count = int(raw.count) if raw.has("count") else 1
	return gain


func line(mode: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if brains > 0.0:
		parts.append("+%s brains" % BigNumber.format(brains, mode))
	if coins > 0.0:
		parts.append("+%s coins" % BigNumber.format(coins, mode))
	return "\n".join(parts)
