extends SceneTree

func _init() -> void:
	var shipped := Catalog.load_dir("res://data")
	var state := Farm.new_game(shipped)
	state.coins = 8.0
	var settings := GameSettings.defaults()
	var shop_view := FarmView.new()
	root.add_child(shop_view)
	shop_view.theme = ShellTheme.build(28)
	shop_view.setup(shipped, state, settings)
	shop_view.refresh()
	var pricey := shop_view.find_child("Buy_extra_gray_matter", true, false) as Button
	var box := pricey.get_theme_stylebox("disabled") as StyleBoxFlat
	var got := box.bg_color if box != null else Color()
	var want := ShellTheme.PRICE_FACE_LOCKED
	if box != null and got.is_equal_approx(want):
		print("REPRO_PT8_9_PRICE_FACE PASS")
		call_deferred("quit", 0)
		return
	print("FAIL disabled shop price face is locked dimmer not affordable tan got %s want %s" % [str(got), str(want)])
	call_deferred("quit", 1)
