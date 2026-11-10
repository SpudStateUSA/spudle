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
					print("REPRO_PT8_8_COPY PASS")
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
			_main.call("pose_spend_confirm_max")
			_phase = "measure"
			_wait = 10
		"measure":
			var confirm_card: Control = _main.get("confirm_card") as Control
			if confirm_card == null:
				push_error("REPRO_PT8_8_COPY missing confirm_card at %s" % str(SIZES[_size_i]))
				_failed = true
			else:
				var inner := Rect2(confirm_card.global_position + Vector2(28, 28), confirm_card.size - Vector2(56, 56))
				var pad := 2.0
				for node_name in ["ConfirmTitle", "ConfirmEffect", "ConfirmCost", "ConfirmActions"]:
					var ctrl := _main.find_child(node_name, true, false) as Control
					if ctrl == null:
						push_error("REPRO_PT8_8_COPY missing %s at %s" % [node_name, SIZES[_size_i]])
						_failed = true
						continue
					var r := ctrl.get_global_rect()
					if r.position.x < inner.position.x - pad or r.end.x > inner.end.x + pad:
						push_error("REPRO_PT8_8_COPY %s horizontal overflow at %s rect=%s inner=%s card=%s" % [node_name, SIZES[_size_i], r, inner, confirm_card.size])
						_failed = true
					if r.position.y < inner.position.y - pad or r.end.y > inner.end.y + pad:
						push_error("REPRO_PT8_8_COPY %s vertical overflow at %s rect=%s inner=%s card=%s" % [node_name, SIZES[_size_i], r, inner, confirm_card.size])
						_failed = true
				print("REPRO_PT8_8_COPY size=", SIZES[_size_i], " card=", confirm_card.size, " inner=", inner)
			_size_i += 1
			_phase = "size"
			_wait = 3
	return false
