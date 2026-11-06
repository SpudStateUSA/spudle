extends SceneTree

# Captures spend confirm at 1280x720 and 1920x1080 for docs/proof/m7/
const OUT := "docs/proof/m7"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]

var _main: Node
var _wait := 0
var _phase := "boot"
var _size_i := 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			_phase = "prep_size"
			_wait = 3
		"prep_size":
			if _size_i >= SIZES.size():
				print("PT6_CONFIRM_SCREENSHOTS done")
				quit(0)
				return true
			var sz := SIZES[_size_i]
			root.size = sz
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", sz)
			_main.call_deferred("_enter_farm")
			_phase = "after_farm"
			_wait = 25
		"after_farm":
			var cat: Catalog = _main.get("catalog")
			var state: FarmState = _main.get("state")
			var settings: GameSettings = _main.get("settings")
			if cat == null or state == null or settings == null:
				push_error("PT6_CONFIRM missing catalog/state/settings")
				quit(1)
				return true
			state.tutorial_done = true
			settings.confirm_large_spend = true
			settings.large_spend_threshold = 1.0
			state.brains = 1.0e15
			state.coins = 1.0e15
			_main.call("_on_buy", "extra_plot")
			_phase = "shot"
			_wait = 8
		"shot":
			var sz := SIZES[_size_i]
			var path := "%s/pt6-spend-confirm-%dx%d.png" % [OUT, sz.x, sz.y]
			var img := root.get_viewport().get_texture().get_image()
			img.save_png(path)
			print("PT6_CONFIRM_SHOT ", path)
			var confirm: Panel = _main.get("confirm")
			if confirm != null:
				confirm.visible = false
			_size_i += 1
			_phase = "prep_size"
			_wait = 2
	return false
