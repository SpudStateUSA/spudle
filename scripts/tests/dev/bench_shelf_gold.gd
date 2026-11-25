extends SceneTree

const FRAMES := 400
const WARMUP := 90

var _crew: CrewCard
var _step := 0
var _warmup := WARMUP
var _left := FRAMES
var _acc := 0.0


func _init() -> void:
	OS.set_environment("SPUD_BENCH", "shelf_gold")


func _process(delta: float) -> bool:
	_step += 1
	if _step == 2:
		_boot()
		return false
	if _crew == null:
		return false
	if _warmup > 0:
		_warmup -= 1
		RenderingServer.force_draw()
		return false
	if _left > 0:
		_acc += delta
		_left -= 1
		RenderingServer.force_draw()
		return false
	var avg := _acc / float(FRAMES) * 1000.0
	print(
		"BENCH_SHELF_GOLD motion=%s frames=%d avg_ms=%.3f" %
		[str(OS.get_environment("SPUD_BENCH_MOTION") != "0"), FRAMES, avg]
	)
	quit(0)
	return true


func _boot() -> void:
	var cat := Catalog.load_dir("res://data")
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	for index in CropLadder.count():
		var id := CropLadder.crop_id_for(index)
		if id != "":
			state.unlocked[id] = true
	var settings := GameSettings.defaults()
	if OS.get_environment("SPUD_BENCH_MOTION") == "0":
		settings.reduced_flashing = true
	_crew = CrewCard.new()
	_crew.name = "BenchCrew"
	_crew.theme = ShellTheme.build(28)
	_crew.size = Vector2(1280, 720)
	root.add_child(_crew)
	_crew.open(cat, state, settings)