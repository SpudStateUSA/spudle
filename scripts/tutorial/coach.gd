extends RefCounted
class_name Coach

## One mark at a time. Each line is twelve words or fewer.
const LINES: PackedStringArray = [
	"Your potatoes are growing. Wait for the bar.",
	"Coins and brains. Spend them on upgrades.",
	"More plots, more potatoes.",
	"Your undead potatoes. Pick who fights.",
	"Add a fighter, then March.",
	"Wins pay brains and coins. Tougher towns pay more.",
	"Start over stronger.",
]


static func line(step: int) -> String:
	if step < 0 or step >= LINES.size():
		return ""
	return LINES[step]


static func words(text: String) -> int:
	var count := 0
	for part in text.split(" ", false):
		if part != "":
			count += 1
	return count


static func active(state: FarmState, ctx: Dictionary) -> bool:
	if state == null or state.tutorial_done:
		return false
	return _ready(state.tutorial_step, ctx)


static func dismiss(state: FarmState) -> void:
	if state == null or state.tutorial_done:
		return
	state.tutorial_step += 1
	if state.tutorial_step >= LINES.size():
		state.tutorial_done = true


static func skip(state: FarmState) -> void:
	if state == null:
		return
	state.tutorial_done = true
	state.tutorial_step = LINES.size()


static func replay(state: FarmState) -> void:
	if state == null:
		return
	state.tutorial_done = false
	state.tutorial_step = 0


static func _ready(step: int, ctx: Dictionary) -> bool:
	match step:
		0:
			return true
		1:
			return bool(ctx.get("ripe", false))
		2:
			return bool(ctx.get("can_upgrade", false))
		3:
			return bool(ctx.get("crew_ready", false))
		4:
			return bool(ctx.get("raid_open", false))
		5:
			return bool(ctx.get("results_open", false))
		6:
			return bool(ctx.get("rebirth_ready", false))
		_:
			return false
