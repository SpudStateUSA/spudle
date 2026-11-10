extends RefCounted
class_name FarmHint

const LINE := "Loop: grow plots, Scoop the pile, upgrade, then Raid for brains."


static func line(state: FarmState) -> String:
	if state == null:
		return ""
	if state.tutorial_done and (state.rebirths > 0 or state.eyes > 0):
		return ""
	return LINE
