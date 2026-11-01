extends RefCounted
class_name FarmHint

const LINE := "Click a ripe potato. The eyes are decorative. Probably."


static func line(state: FarmState) -> String:
	if state == null:
		return ""
	if state.grown > 0 or state.run_brains > 0.0 or state.rebirths > 0 or state.eyes > 0:
		return ""
	return LINE
