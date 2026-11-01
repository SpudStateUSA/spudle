extends Resource
class_name SoundTable

const HARVEST := &"harvest"
const BUY := &"buy"
const HIT := &"hit"
const REBIRTH := &"rebirth"
const PRESS := &"press"
const PANEL := &"panel"
const MUSIC := &"music"
const AMBIENCE := &"ambience"

const ORDER: PackedStringArray = [
	"harvest", "buy", "hit", "rebirth", "press", "panel", "music", "ambience",
]

const BUSES: PackedStringArray = ["Music", "SFX", "UI", "Ambience"]

const BUS_OF := {
	HARVEST: &"SFX",
	BUY: &"SFX",
	HIT: &"SFX",
	REBIRTH: &"SFX",
	PRESS: &"UI",
	PANEL: &"UI",
	MUSIC: &"Music",
	AMBIENCE: &"Ambience",
}

@export var cues: Array[SoundCue] = []

var _by_name: Dictionary = {}
var _indexed := false


func index() -> void:
	_by_name.clear()
	for cue in cues:
		if cue == null:
			continue
		_by_name[cue.event] = cue
	_indexed = true


func get_cue(event: StringName) -> SoundCue:
	if not _indexed:
		index()
	return _by_name.get(event) as SoundCue


func missing() -> PackedStringArray:
	var problems := PackedStringArray()
	var counts := {}
	for cue in cues:
		if cue == null:
			problems.append("null cue")
			continue
		var event_name := String(cue.event)
		counts[event_name] = int(counts.get(event_name, 0)) + 1
		if not ORDER.has(event_name):
			problems.append("event %s is not in ORDER" % event_name)
		var bus_name := String(cue.bus)
		if not BUSES.has(bus_name):
			problems.append("bus %s" % bus_name)
		elif BUS_OF.has(StringName(event_name)) and String(BUS_OF[StringName(event_name)]) != bus_name:
			problems.append("bus %s on %s" % [bus_name, event_name])
		if cue.stream == null:
			problems.append("null stream on %s" % event_name)
		if cue.loop and cue.stream == null:
			problems.append("looping cue with a null stream")
		var loops := event_name == String(MUSIC) or event_name == String(AMBIENCE)
		if loops and not cue.loop:
			problems.append("%s does not loop" % event_name)
		if cue.loop and not loops:
			problems.append("loop on %s" % event_name)
	for event_name in counts.keys():
		if int(counts[event_name]) > 1:
			problems.append("duplicate %s" % event_name)
	for event_name in ORDER:
		if int(counts.get(event_name, 0)) == 0:
			problems.append("missing %s" % event_name)
	index()
	return problems
