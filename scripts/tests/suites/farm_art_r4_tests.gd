extends RefCounted
class_name FarmArtR4Tests

const OPEN_PATH := "res://assets/ui/logo/potato_open.png"
const BLINK_PATH := "res://assets/ui/logo/potato_blink.png"
const WORDMARK_PATH := "res://assets/ui/logo/potato_wordmark.png"


static func run_all(host) -> void:
	_assert_iso_patterns(host)
	_assert_plot_anchor(host)
	_assert_plate_and_logo_assets(host)
	_assert_logo_motion(host)


static func _assert_iso_patterns(host) -> void:
	var step := ShellLayout.pitch(ShellLayout.mound_box())
	var expected := {
		1: [1],
		2: [2],
		3: [3],
		4: [2, 2],
		5: [1, 3, 1],
		6: [2, 2, 2],
		7: [2, 3, 2],
		8: [2, 4, 2],
		9: [3, 3, 3],
		10: [3, 4, 3],
		11: [4, 3, 4],
		12: [4, 4, 4],
	}
	for n in range(1, 13):
		var pattern := ShellLayout.iso_row_pattern(n)
		host.expect(pattern.size() == expected[n].size(), "iso_row_pattern(%d) row count" % n)
		for i in pattern.size():
			host.expect(pattern[i] == expected[n][i], "iso_row_pattern(%d) row %d width" % [n, i])
		host.expect(ShellLayout.iso_spots(n, step).size() == n, "iso_spots(%d) count" % n)
		var spots := ShellLayout.iso_spots(n, step)
		for i in spots.size():
			for j in range(i + 1, spots.size()):
				host.expect(spots[i].distance_to(spots[j]) >= step.x * 0.4, "iso plots %d/%d gap n=%d" % [i, j, n])


static func _assert_plot_anchor(host) -> void:
	var shipped := Catalog.load_dir("res://data")
	host.expect(shipped.error == "", "farm r4 catalog loads")
	if shipped.error != "":
		return
	var plate := load("res://assets/farm/farm_background.png") as Texture2D
	var plate_size := Vector2(2560.0, 1440.0)
	if plate != null:
		plate_size = Vector2(float(plate.get_width()), float(plate.get_height()))
	for window in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var farm := Farm.new_game(shipped)
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = window
		view.setup(shipped, farm, GameSettings.defaults())
		_layout_probe(view, window, host)
		var center := view.soil_cluster_center_global()
		host.expect(absf(center.x - ShellLayout.FARM_PLATE_ANCHOR_UV.x * window.x) <= 4.0, "anchor x at %s got %s" % [str(window), str(center)])
		host.expect(absf(center.y - ShellLayout.FARM_PLATE_ANCHOR_UV.y * window.y) <= 4.0, "anchor y at %s got %s" % [str(window), str(center)])
		view.queue_free()
	for window in [Vector2(1920, 1200), Vector2(3440, 1440)]:
		var farm := Farm.new_game(shipped)
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = window
		view.setup(shipped, farm, GameSettings.defaults())
		_layout_probe(view, window, host)
		var center := view.soil_cluster_center_global()
		var expected := ShellLayout.farm_plate_anchor_in_window(window, plate_size)
		host.expect(center.distance_to(expected) <= 4.0, "cover anchor at %s" % str(window))
		view.queue_free()


static func _assert_plate_and_logo_assets(host) -> void:
	var plate := load("res://assets/farm/farm_background.png") as Texture2D
	if plate != null:
		host.expect(plate.get_width() == 2560 and plate.get_height() == 1440, "farm plate is 2560x1440")
	var shipped := Catalog.load_dir("res://data")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(shipped, farm, GameSettings.defaults())
	_layout_probe(view, Vector2(1920, 1080), host)
	host.expect(view.find_child("FarmBackground", true, false) != null, "FarmBackground exists")
	var field := view.find_child("IsoField", true, false)
	var bg := view.find_child("FarmBackground", true, false)
	if field != null and bg != null:
		host.expect(bg.get_parent() != field, "FarmBackground is not under IsoField")
	var logo := view.find_child("LogoMark", true, false) as LogoMark
	host.expect(logo != null, "LogoMark on farm HUD")
	if logo != null:
		var wm := logo.find_child("Wordmark", true, false) as Control
		var potato := logo.find_child("Potato", true, false) as Control
		host.expect(wm != null and potato != null, "logo layers exist")
	view.queue_free()
	for path in [OPEN_PATH, BLINK_PATH, WORDMARK_PATH]:
		var tex := load(path) as Texture2D
		host.expect(tex != null and tex.get_width() == 423 and tex.get_height() == 186, "logo size %s" % path)


static func _layout_probe(view: FarmView, window: Vector2, host) -> void:
	view.size = window
	var field := view.find_child("IsoField", true, false) as Control
	if field != null:
		field.size = Vector2(maxf(480.0, window.x * 0.52), maxf(360.0, window.y * 0.46))
	view.refresh()


static func _assert_logo_motion(host) -> void:
	var logo := LogoMark.new()
	host.root.add_child(logo)
	logo.set_motion_allowed(true)
	var ys: Array[float] = []
	for _i in 120:
		logo.simulate_seconds(0.05)
		ys.append(logo.bob_offset())
	host.expect(ys.min() >= -2.01 and ys.max() <= 2.01, "bob stays within amplitude")
	logo._begin_blink_close()
	var potato := logo.find_child("Potato", true, false) as TextureRect
	host.expect(str(potato.texture.resource_path).ends_with("potato_blink.png"), "blink texture during close")
	logo._on_blink_close_done()
	host.expect(str(potato.texture.resource_path).ends_with("potato_open.png"), "open texture restored")
	logo.simulate_click()
	host.expect(str(potato.texture.resource_path).ends_with("potato_blink.png"), "squash uses blink eyes")
	host.expect(logo._squash_tween != null and logo._squash_tween.is_running(), "squash tween runs")
	if logo._squash_tween != null and logo._squash_tween.is_valid():
		logo._squash_tween.custom_step(0.35)
	host.expect(potato.scale.is_equal_approx(Vector2.ONE), "squash settles")
	logo.set_motion_allowed(false)
	logo.simulate_click()
	host.expect(potato.scale.is_equal_approx(Vector2.ONE), "no squash when motion off")
	logo.queue_free()