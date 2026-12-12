extends RefCounted
class_name FarmState

var _fertilizer: LogMoney
var _coins: LogMoney
var _run_fertilizer: LogMoney
## Fertilizer plus coins from harvests since the last farm upgrade or rebirth.
## Spending does not reduce it, so shelf goals stay reachable after a shop purchase.
var _farm_value: LogMoney
var farm_tier_index: int = 0
var fertilizer:
	get:
		return _fertilizer
	set(value):
		_fertilizer = LogMoney.parse(value)
var coins:
	get:
		return _coins
	set(value):
		_coins = LogMoney.parse(value)
var run_fertilizer:
	get:
		return _run_fertilizer
	set(value):
		_run_fertilizer = LogMoney.parse(value)
var farm_value:
	get:
		return _farm_value
	set(value):
		_farm_value = LogMoney.parse(value)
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
var tutorial_done: bool = false
var tutorial_step: int = 0
var tutorial_version: int = 0
var tutorial_replay: bool = false
var tutorial_setup: String = ""
var tutorial_mini: String = ""
var tutorial_mini_step: int = 0
var tutorial_focus: String = ""
var lab_tutorial_done: bool = false
var rebirth_tutorial_done: bool = false
var tutorial_badges: Dictionary = {}
var tutorial_offer: bool = false
var tutorial_sim_hold: bool = false
## When true (proof / dev only), bottom nav stays locked like an early tutorial beat
## even if `tutorial_done` is true — no coach card because there is no active step.
var nav_force_locked: bool = false
## When >= 0, overrides GameSettings.shop_batch_index for this save (-1 = use settings only).
var shop_batch_index: int = -1
var ripened_plots: Array[int] = []
## Finds earned this frame. Not saved. Loading clears it so an old save does not replay the moment.
var pending_finds: PackedStringArray = PackedStringArray()
var collection_focus: String = ""
## Last crop unlocked via finds (collection sort / scroll).
var latest_unlock: String = ""


func _init() -> void:
	_fertilizer = LogMoney.zero()
	_coins = LogMoney.zero()
	_run_fertilizer = LogMoney.zero()
	_farm_value = LogMoney.zero()


func clone() -> FarmState:
	var copy := FarmState.new()
	copy.fertilizer = fertilizer
	copy.coins = coins
	copy.farm_value = farm_value
	copy.farm_tier_index = farm_tier_index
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
	copy.run_fertilizer = run_fertilizer
	copy.tutorial_done = tutorial_done
	copy.tutorial_step = tutorial_step
	copy.tutorial_version = tutorial_version
	copy.tutorial_replay = tutorial_replay
	copy.tutorial_setup = tutorial_setup
	copy.tutorial_mini = tutorial_mini
	copy.tutorial_mini_step = tutorial_mini_step
	copy.tutorial_focus = tutorial_focus
	copy.lab_tutorial_done = lab_tutorial_done
	copy.rebirth_tutorial_done = rebirth_tutorial_done
	copy.tutorial_badges = tutorial_badges.duplicate(true)
	copy.tutorial_offer = tutorial_offer
	copy.tutorial_sim_hold = tutorial_sim_hold
	copy.nav_force_locked = nav_force_locked
	copy.shop_batch_index = shop_batch_index
	copy.latest_unlock = latest_unlock
	copy.collection_focus = collection_focus
	copy.ripened_plots = ripened_plots.duplicate()
	copy.rebirth_levels = rebirth_levels.duplicate(true)
	if active_raid == null:
		copy.active_raid = null
	else:
		copy.active_raid = (active_raid as Dictionary).duplicate(true)
	return copy
