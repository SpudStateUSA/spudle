extends SceneTree

var _main: Node
var _wait := 0
var _step := 0


func _init() -> void:
	pass


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _main == null:
		var packed := load("res://scenes/main.tscn") as PackedScene
		_main = packed.instantiate()
		root.add_child(_main)
		root.size = Vector2i(1280, 720)
		_wait = 2
		return false
	match _step:
		0:
			_main.call_deferred("_enter_farm")
			_wait = 20
			_step = 1
		1:
			var menu: SettingsMenu = _main.get("menu")
			if menu == null:
				push_error("PT6_ESC no menu")
				quit(1)
				return true
			if menu.visible:
				menu.visible = false
			var e1 := InputEventKey.new()
			e1.keycode = KEY_ESCAPE
			e1.physical_keycode = KEY_ESCAPE
			e1.pressed = true
			_main.get_viewport().push_input(e1, true)
			var e1u := InputEventKey.new()
			e1u.keycode = KEY_ESCAPE
			e1u.physical_keycode = KEY_ESCAPE
			e1u.pressed = false
			_main.get_viewport().push_input(e1u, true)
			_wait = 2
			_step = 2
		2:
			var menu2: SettingsMenu = _main.get("menu")
			if not menu2.visible:
				print("PT6_ESC_FAIL menu not visible after first esc")
				quit(1)
				return true
			var e2 := InputEventKey.new()
			e2.keycode = KEY_ESCAPE
			e2.physical_keycode = KEY_ESCAPE
			e2.pressed = true
			_main.get_viewport().push_input(e2, true)
			var e2u := InputEventKey.new()
			e2u.keycode = KEY_ESCAPE
			e2u.physical_keycode = KEY_ESCAPE
			e2u.pressed = false
			_main.get_viewport().push_input(e2u, true)
			_wait = 2
			_step = 3
		3:
			var menu3: SettingsMenu = _main.get("menu")
			if menu3.visible:
				print("PT6_ESC_FAIL menu still visible after second esc")
				quit(1)
				return true
			print("PT6_ESC_OK esc opens settings esc closes")
			quit(0)
			return true
	return false
