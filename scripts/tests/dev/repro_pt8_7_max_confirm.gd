extends SceneTree

var _main: Node
var _wait := 0
var _phase := "boot"
var _max_qty := 0
var _lv_before := 0


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			_phase = "farm"
			_wait = 30
		"farm":
			_main.call("_enter_farm")
			_phase = "setup"
			_wait = 20
		"setup":
			var catalog: Catalog = _main.get("catalog") as Catalog
			var state: FarmState = _main.get("state") as FarmState
			var settings: GameSettings = _main.get("settings") as GameSettings
			Tutorial.finish(state)
			state.brains = 99999.0
			settings.confirm_large_spend = true
			settings.large_spend_threshold = 0.01
			var max_quote := Farm.quote_batch(catalog, state, "faster_rot", 0, true)
			_max_qty = int(max_quote.quantity)
			_lv_before = Farm.level(state, "faster_rot")
			var batch := _main.find_child("ShopBatchOption", true, false) as OptionButton
			if batch != null:
				batch.selected = 4
				batch.item_selected.emit(4)
			var view: FarmView = _main.get("view") as FarmView
			if view != null:
				view.refresh()
			_phase = "buy"
			_wait = 5
		"buy":
			var buy := _main.find_child("Buy_faster_rot", true, false) as Button
			buy.pressed.emit()
			_phase = "yes"
			_wait = 5
		"yes":
			var yes := _main.find_child("ConfirmYes", true, false) as Button
			yes.pressed.emit()
			_phase = "check"
			_wait = 5
		"check":
			var state: FarmState = _main.get("state") as FarmState
			var got := Farm.level(state, "faster_rot") - _lv_before
			print("REPRO_PT8_7 max_qty=", _max_qty, " bought_levels=", got)
			if got != _max_qty:
				push_error("REPRO_PT8_7 FAIL expected %d levels got %d" % [_max_qty, got])
				quit(1)
				return true
			print("REPRO_PT8_7 PASS")
			quit(0)
			return true
	return false
