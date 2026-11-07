extends SceneTree

const CaptureUtil = preload("res://scripts/tools/capture_util.gd")
const Workers = preload("res://scripts/economy/workers.gd")
const OUT := "docs/proof/pt7-ui"


func _init() -> void:
	OS.set_environment("SPUD_PT7_UI_PROOF", "1")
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
			_wait = 12
			return false
		"title":
			var title := _main.find_child("TitleScreen", true, false) as CanvasItem
			var farm := _main.find_child("FarmView", true, false) as CanvasItem
			if title != null and title.visible and (farm == null or not farm.visible):
				CaptureUtil.shoot_png(root, OUT, "spudle-title-wordmark-1080")
				_phase = "farm_prep"
				_main.call_deferred("_enter_farm")
				_wait = 16
			else:
				_wait = 4
			return false
		"farm_prep":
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
				Workers.assign(catalog, st, "replant", "red_rot", 1)
			if settings != null:
				settings.tooltips = true
				settings.confirm_large_spend = true
				settings.large_spend_threshold = 0.01
			if view != null:
				view.setup(catalog, st, settings)
				view.refresh()
			_phase = "crew"
			if _main.has_method("_open_crew"):
				_main.call("_open_crew")
			_wait = 10
			return false
		"crew":
			var crew_root := _main.find_child("CrewCard", true, false) as CrewCard
			if crew_root != null:
				for node in crew_root.find_children("*", "ScrollContainer", true, false):
					var scroll := node as ScrollContainer
					if scroll != null:
						scroll.scroll_vertical = 0
			_wait = 2
			_phase = "crew_shot"
			return false
		"crew_shot":
			CaptureUtil.shoot_png(root, OUT, "pt7-crew-collection-1080")
			_phase = "crew_help"
			var duty := _main.find_child("CrewDuty", true, false) as Control
			if duty != null:
				CaptureUtil.hover_for_tooltip(duty)
			_wait = 55
			return false
		"crew_help":
			CaptureUtil.shoot_png(root, OUT, "pt7-crew-help-1080")
			_phase = "shop_selector"
			var crew := _main.find_child("CrewCard", true, false) as CanvasItem
			if crew != null:
				crew.visible = false
			var batch := _main.find_child("ShopBatchOption", true, false) as OptionButton
			if batch != null:
				batch.show_popup()
			_wait = 8
			return false
		"shop_selector":
			CaptureUtil.shoot_png(root, OUT, "pt7-shop-batch-selector-1080")
			var batch2 := _main.find_child("ShopBatchOption", true, false) as OptionButton
			if batch2 != null:
				var popup := batch2.get_popup()
				if popup != null:
					popup.hide()
				batch2.selected = 4
				batch2.item_selected.emit(4)
			var view2: FarmView = _main.get("view") as FarmView
			if view2 != null:
				view2.refresh()
			var buy := _main.find_child("Buy_faster_rot", true, false) as Button
			if buy != null:
				buy.pressed.emit()
			_phase = "shop_confirm"
			_wait = 12
			return false
		"shop_confirm":
			CaptureUtil.shoot_png(root, OUT, "pt7-shop-batch-confirm-1080")
			print("PT7_UI_PROOFS done")
			quit(0)
			return true
		_:
			return false


var _main: Node
var _wait := 0
var _phase := "boot"
