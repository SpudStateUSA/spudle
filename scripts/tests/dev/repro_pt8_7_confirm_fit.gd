extends SceneTree

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]

var _main: Node
var _wait := 0
var _phase := "boot"
var _size_i := 0
var _failed := false


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			_phase = "size"
			_wait = 3
		"size":
			if _size_i >= SIZES.size():
				if _failed:
					quit(1)
				else:
					print("REPRO_PT8_7_FIT PASS")
					quit(0)
				return true
			var sz := SIZES[_size_i]
			root.size = sz
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", sz)
			_main.call_deferred("_enter_farm")
			_phase = "pose"
			_wait = 25
		"pose":
			if _main.has_method("pose_spend_confirm_max"):
				_main.call("pose_spend_confirm_max")
			else:
				# fallback until pose exists
				var state: FarmState = _main.get("state") as FarmState
				var settings: GameSettings = _main.get("settings") as GameSettings
				var view: FarmView = _main.get("view") as FarmView
				state.tutorial_done = true
				settings.confirm_large_spend = true
				settings.large_spend_threshold = 0.01
				state.brains = 1.0e15
				state.upgrade_levels.erase("faster_rot")
				view.refresh()
				var batch := _main.find_child("ShopBatchOption", true, false) as OptionButton
				if batch != null:
					batch.selected = 4
					batch.item_selected.emit(4)
					view.refresh()
				_main.call("_on_buy", "faster_rot", 0, true)
			_phase = "measure"
			_wait = 10
		"measure":
			var confirm_card: Control = _main.get("confirm_card") as Control
			var yes := _main.find_child("ConfirmYes", true, false) as Control
			var no := _main.find_child("ConfirmNo", true, false) as Control
			if confirm_card == null or yes == null or no == null:
				push_error("REPRO_PT8_7_FIT missing nodes at %s" % str(SIZES[_size_i]))
				_failed = true
			else:
				var inner := Rect2(confirm_card.global_position + Vector2(28, 28), confirm_card.size - Vector2(56, 56))
				var ye := yes.get_global_rect()
				var ne := no.get_global_rect()
				var pad := 2.0
				for name in ["ConfirmYes", "ConfirmNo"]:
					var r: Rect2 = ye if name == "ConfirmYes" else ne
					if r.position.x < inner.position.x - pad or r.end.x > inner.end.x + pad:
						push_error("REPRO_PT8_7_FIT %s horizontal overflow at %s btn=%s inner=%s" % [name, SIZES[_size_i], r, inner])
						_failed = true
					if r.position.y < inner.position.y - pad or r.end.y > inner.end.y + pad:
						push_error("REPRO_PT8_7_FIT %s vertical overflow at %s btn=%s inner=%s" % [name, SIZES[_size_i], r, inner])
						_failed = true
				print("REPRO_PT8_7_FIT size=", SIZES[_size_i], " card=", confirm_card.size, " inner=", inner, " yes=", ye, " no=", ne)
			_size_i += 1
			_phase = "size"
			_wait = 3
	return false
