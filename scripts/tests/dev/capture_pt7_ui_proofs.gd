extends SceneTree

const CaptureUtil = preload("res://scripts/tools/capture_util.gd")
const OUT := "docs/proof/pt7-ui"

func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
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
			root.size = Vector2i(1920, 1080)
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", Vector2i(1920, 1080))
			_phase = "title"
			_wait = 8
			return false
		"title":
			CaptureUtil.shoot_png(root, OUT, "spudle-title-wordmark-1080")
			_phase = "farm"
			_main.call_deferred("_enter_farm")
			_wait = 12
			return false
		"farm":
			var st: FarmState = _main.get("state") as FarmState
			if st != null:
				Tutorial.finish(st)
				st.brains = 50000.0
				st.coins = 50000.0
			var view: FarmView = _main.get("view") as FarmView
			if view != null:
				view.refresh()
			CaptureUtil.shoot_png(root, OUT, "spudle-farm-wordmark-1080")
			_phase = "crew"
			if _main.has_method("_open_crew"):
				_main.call("_open_crew")
			_wait = 8
			return false
		"crew":
			CaptureUtil.shoot_png(root, OUT, "pt7-crew-collection-1080")
			_phase = "shop_batch"
			var crew := _main.find_child("CrewCard", true, false) as CanvasItem
			if crew != null:
				crew.visible = false
			var batch := _main.find_child("ShopBatchOption", true, false) as OptionButton
			if batch != null:
				batch.selected = 4
				batch.item_selected.emit(4)
			var view2: FarmView = _main.get("view") as FarmView
			if view2 != null:
				view2.refresh()
			var settings: GameSettings = _main.get("settings") as GameSettings
			if settings != null:
				settings.confirm_large_spend = true
				settings.large_spend_threshold = 0.01
			_main.call("_on_buy", "faster_rot", 5)
			_wait = 6
			_phase = "confirm"
			return false
		"confirm":
			CaptureUtil.shoot_png(root, OUT, "pt7-shop-batch-confirm-1080")
			print("PT7_UI_PROOFS done")
			quit(0)
			return true
		_:
			return false


var _main: Node
var _wait := 0
var _phase := "boot"
