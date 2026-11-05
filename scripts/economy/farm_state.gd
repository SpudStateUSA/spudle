extends RefCounted
class_name FarmState

var brains: float = 0.0
var coins: float = 0.0
var upgrade_levels: Dictionary = {}
var plots: Array = []
var saved_at: int = 0
var grown: int = 0
var army: Dictionary = {}
var battle_wins: Dictionary = {}
var raid_wait: float = 0.0
var active_raid = null
var crew: Dictionary = {}
var unlocked: Dictionary = {}
var eyes: int = 0
var rebirth_levels: Dictionary = {}
var rebirths: int = 0
var run_brains: float = 0.0
var tutorial_done: bool = false
var tutorial_step: int = 0


func clone() -> FarmState:
	var copy := FarmState.new()
	copy.brains = brains
	copy.coins = coins
	copy.saved_at = saved_at
	copy.grown = grown
	copy.raid_wait = raid_wait
	copy.upgrade_levels = upgrade_levels.duplicate(true)
	copy.plots = plots.duplicate(true)
	copy.army = army.duplicate(true)
	copy.battle_wins = battle_wins.duplicate(true)
	copy.crew = crew.duplicate(true)
	copy.unlocked = unlocked.duplicate(true)
	copy.eyes = eyes
	copy.rebirths = rebirths
	copy.run_brains = run_brains
	copy.tutorial_done = tutorial_done
	copy.tutorial_step = tutorial_step
	copy.rebirth_levels = rebirth_levels.duplicate(true)
	if active_raid == null:
		copy.active_raid = null
	else:
		copy.active_raid = (active_raid as Dictionary).duplicate(true)
	return copy
