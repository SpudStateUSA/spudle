extends SceneTree

const CaptureUtil = preload("res://scripts/tools/capture_util.gd")
const Workers = preload("res://scripts/economy/workers.gd")
const OUT := "docs/proof/pt7-ui"


func _init() -> void:
	OS.set_environment("SPUD_PT7_UI_PROOF", "1")
	OS.set_environment("SPUD_CAPTURE", "1")


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			root.size = Vector2i(1920, 1080)
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", Vector2i(1920, 1080))
			_main.call_deferred("_enter_farm")
			_phase = "prep"
			_wait = 18
			return false
		"prep":
			var catalog: Catalog = _main.get("catalog") as Catalog
			var st: FarmState = _main.get("state") as FarmState
			var settings: GameSettings = _main.get("settings") as GameSettings
			var view: FarmView = _main.get("view") as FarmView
			if catalog != null and st != null:
				Tutorial.finish(st)
				st.brains = 500000.0
				st.coins = 500000.0
				st.unlocked["shambler_russet"] = true
				st.unlocked["red_rot"] = true
				st.army["shambler_russet"] = 8
				st.army["red_rot"] = 3
				Workers.assign(catalog, st, "harvest", "shambler_russet", 2)
			if settings != null:
				settings.tooltips = true
			if view != null:
				view.setup(catalog, st, settings)
				view.refresh()
			_main.call("_open_crew")
			_phase = "hover"
			_wait = 10
			return false
		"hover":
			var duty := _main.find_child("CrewDuty", true, false) as Control
			if duty != null:
				CaptureUtil.hover_for_tooltip(duty)
			_wait = 55
			_phase = "shot"
			return false
		"shot":
			CaptureUtil.shoot_png(root, OUT, "pt7-crew-help-1080")
			print("PT7_CREW_HELP_ONLY done")
			quit(0)
			return true
		_:
			return false


var _main: Node
var _wait := 0
var _phase := "boot"
