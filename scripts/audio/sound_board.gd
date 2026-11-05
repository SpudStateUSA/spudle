extends Node
class_name SoundBoard

const POOL := 6

var table: SoundTable
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_msec: Dictionary = {}
var _warned: Dictionary = {}
var _beds: Dictionary = {}
var _bed_source: Dictionary = {}
var _voices_ready := false


func setup(next: SoundTable) -> void:
	table = next
	if table != null:
		table.index()
	if _voices_ready:
		return
	_voices_ready = true
	for i in POOL:
		var player := AudioStreamPlayer.new()
		player.name = "OneShot%d" % i
		player.volume_db = 0.0
		add_child(player)
		_pool.append(player)


func play(event: StringName) -> void:
	if table == null:
		return
	var cue := table.get_cue(event)
	if cue == null or cue.stream == null:
		if not _warned.has(event):
			_warned[event] = true
			push_warning("missing sound %s" % event)
		return
	var now := Time.get_ticks_msec()
	if cue.gap > 0.0 and _last_msec.has(event):
		# Hits in one tick share a clock, so the gap keeps the volley to one sound.
		var elapsed := float(now - int(_last_msec[event])) / 1000.0
		if elapsed < cue.gap:
			return
	_last_msec[event] = now
	if cue.loop:
		_play_bed(cue)
		return
	var player := _pool[_next]
	_next = (_next + 1) % POOL
	player.stream = cue.stream
	player.bus = String(cue.bus)
	player.volume_db = 0.0
	if player.is_inside_tree():
		player.play()


func silence() -> void:
	for key in _beds.keys():
		var bed := _beds[key] as AudioStreamPlayer
		if bed == null:
			continue
		bed.stop()
		bed.stream = null
	_beds.clear()
	_bed_source.clear()
	for player in _pool:
		if player == null:
			continue
		player.stop()
		player.stream = null


func _exit_tree() -> void:
	silence()


func _play_bed(cue: SoundCue) -> void:
	var key := String(cue.event)
	var bed := _beds.get(key) as AudioStreamPlayer
	if bed == null:
		bed = AudioStreamPlayer.new()
		bed.name = "Bed_" + key
		bed.volume_db = 0.0
		add_child(bed)
		_beds[key] = bed
	if bed.playing and _bed_source.get(key) == cue.stream:
		return
	if cue.stream is AudioStreamWAV:
		(cue.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif cue.stream is AudioStreamOggVorbis:
		(cue.stream as AudioStreamOggVorbis).loop = true
	bed.bus = String(cue.bus)
	bed.volume_db = 0.0
	_bed_source[key] = cue.stream
	bed.stream = cue.stream
	if bed.is_inside_tree():
		bed.play()
