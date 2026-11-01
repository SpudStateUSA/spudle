extends RefCounted
class_name FarmState

var brains: float = 0.0
var coins: float = 0.0
var upgrade_levels: Dictionary = {}
var plots: Array = []
var saved_at: int = 0


func clone() -> FarmState:
	var copy := FarmState.new()
	copy.brains = brains
	copy.coins = coins
	copy.saved_at = saved_at
	copy.upgrade_levels = upgrade_levels.duplicate(true)
	copy.plots = plots.duplicate(true)
	return copy
