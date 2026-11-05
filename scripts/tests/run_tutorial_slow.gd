extends SceneTree

var passed := 0
var failed := 0
var _driver = null


func _init() -> void:
	var script: GDScript = load("res://scripts/tests/tutorial_play_slow.gd")
	if script == null:
		print("FAIL tutorial slow script missing")
		quit(1)
		return
	_driver = script.new()
	_driver.setup(self)


func _process(delta: float) -> bool:
	if _driver == null:
		return true
	if _driver.tick(delta):
		if failed > 0:
			print("FAILED %d passed %d" % [failed, passed])
			quit(1)
		else:
			print("OK %d slow tests" % passed)
			quit(0)
		return true
	return false


func expect(cond: bool, name: String) -> void:
	if cond:
		passed += 1
		print("PASS ", name)
	else:
		failed += 1
		print("FAIL ", name)
