extends RefCounted
class_name FarmHint

const LINE := "Loop: grow plots, harvest pays the wallet, upgrade, then open Collection."


static func line(state: FarmState) -> String:
	if state == null:
		return ""
	if state.tutorial_done and (state.rebirths > 0 or state.eyes > 0):
		return ""
	return LINE
