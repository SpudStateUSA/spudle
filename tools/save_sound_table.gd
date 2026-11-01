extends SceneTree


func _init() -> void:
	var table := SoundTable.new()
	var cues: Array[SoundCue] = []
	cues.append(_cue(SoundTable.HARVEST, &"SFX", "res://assets/audio/harvest.wav", false, 0.0))
	cues.append(_cue(SoundTable.BUY, &"SFX", "res://assets/audio/buy.wav", false, 0.0))
	cues.append(_cue(SoundTable.HIT, &"SFX", "res://assets/audio/hit.wav", false, 0.08))
	cues.append(_cue(SoundTable.REBIRTH, &"SFX", "res://assets/audio/rebirth.wav", false, 0.0))
	cues.append(_cue(SoundTable.PRESS, &"UI", "res://assets/audio/press.wav", false, 0.0))
	cues.append(_cue(SoundTable.PANEL, &"UI", "res://assets/audio/panel.wav", false, 0.0))
	cues.append(_cue(SoundTable.MUSIC, &"Music", "res://assets/audio/music.wav", true, 0.0))
	cues.append(_cue(SoundTable.AMBIENCE, &"Ambience", "res://assets/audio/ambience.wav", true, 0.0))
	table.cues = cues
	var err := ResourceSaver.save(table, "res://assets/audio/sounds.tres")
	var problems := table.missing()
	print("save ", err, " missing ", " | ".join(problems))
	quit(0 if err == OK and problems.is_empty() else 1)


func _cue(event: StringName, bus: StringName, path: String, loop: bool, gap: float) -> SoundCue:
	var cue := SoundCue.new()
	cue.event = event
	cue.bus = bus
	cue.stream = load(path)
	cue.loop = loop
	cue.gap = gap
	return cue
