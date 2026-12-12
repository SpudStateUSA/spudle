extends RefCounted
class_name FarmArtR4Tests

const OPEN_PATH := "res://assets/ui/logo/potato_open.png"
const BLINK_PATH := "res://assets/ui/logo/potato_blink.png"
const WORDMARK_PATH := "res://assets/ui/logo/potato_wordmark.png"
const VERIFY_FARM_DOC := "res://.cursor/skills/verify-spudle/features/farm.md"
const FRAME_MARGIN := 28
const FRAME_INK := Color("1c1814")


static func run_all(host) -> void:
	_assert_iso_patterns(host)
	_assert_plot_anchor(host)
	_assert_shared_soil_centers(host)
	_assert_logo_placement(host)
	_assert_frame_margin(host)
	_assert_plate_and_logo_assets(host)
	_assert_verify_farm_feature_map(host)
	_assert_logo_motion(host)
	_assert_tier_plate_and_blink(host)
	_assert_plot_spacing(host)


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
	for window in [Vector2(1024, 576), Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var farm := Farm.new_game(shipped)
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = window
		view.setup(shipped, farm, GameSettings.defaults())
		_layout_probe(view, window, host)
		var center := view.soil_cluster_center_global()
		host.expect(absf(center.x - ShellLayout.FARM_PLATE_ANCHOR_UV.x * window.x) <= 1.0, "anchor x at %s got %s" % [str(window), str(center)])
		host.expect(absf(center.y - ShellLayout.FARM_PLATE_ANCHOR_UV.y * window.y) <= 1.0, "anchor y at %s got %s" % [str(window), str(center)])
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
		host.expect(absf(center.x - expected.x) <= 1.0 and absf(center.y - expected.y) <= 1.0, "cover anchor at %s" % str(window))
		view.queue_free()


static func _assert_shared_soil_centers(host) -> void:
	var shipped := Catalog.load_dir("res://data")
	if shipped.error != "":
		return
	var window := Vector2(1280, 720)
	var centers: Array[Vector2] = []
	for n in [4, 7, 12]:
		var farm := Farm.new_game(shipped)
		_stage_plot_count(shipped, farm, n)
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = window
		view.setup(shipped, farm, GameSettings.defaults())
		_layout_probe(view, window, host)
		centers.append(view.soil_cluster_center_global())
		view.queue_free()
	for i in centers.size():
		for j in range(i + 1, centers.size()):
			var counts := [4, 7, 12]
			host.expect(centers[i].distance_to(centers[j]) <= 0.5, "runtime soil center %d vs %d plots" % [counts[i], counts[j]])


static func _stage_plot_count(cat: Catalog, state: FarmState, target: int) -> void:
	state.tutorial_done = true
	while Farm.plot_count(cat, state) < target:
		if not Farm.can_buy(cat, state, "extra_plot"):
			state.fertilizer = LogMoney.parse(state.fertilizer).add(1.0e15)
			state.coins = LogMoney.parse(state.coins).add(1.0e15)
		var r := Farm.buy(cat, state, "extra_plot")
		if not bool(r.ok):
			break


static func _assert_logo_placement(host) -> void:
	var shipped := Catalog.load_dir("res://data")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	for window in [Vector2(1024, 576), Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.position = Vector2.ZERO
		view.size = window
		view.setup(shipped, farm, GameSettings.defaults())
		_layout_probe(view, window, host)
		var logo := view.find_child("LogoMark", true, false) as Control
		host.expect(logo != null, "LogoMark exists at %s" % str(window))
		if logo == null:
			view.queue_free()
			continue
		var top := view.find_child("TopBar", true, false)
		var ui_host := view.find_child("UiScaleHost", false, false)
		host.expect(ui_host != null, "UiScaleHost exists at %s" % str(window))
		host.expect(logo.get_parent() == ui_host, "LogoMark is window-rooted at %s" % str(window))
		host.expect(top != null and logo.get_parent() != top, "LogoMark not in TopBar at %s" % str(window))
		var expected := FarmView.logo_layout_rect(window)
		var global_pos := logo.get_global_rect().position
		var want_global := view.get_global_rect().position + expected.position
		host.expect(absf(global_pos.x - want_global.x) <= 1.0, "logo global x at %s got %.2f want %.2f" % [str(window), global_pos.x, want_global.x])
		host.expect(absf(global_pos.y - want_global.y) <= 1.0, "logo global y at %s got %.2f want %.2f" % [str(window), global_pos.y, want_global.y])
		var got_size := logo.get_global_rect().size
		host.expect(absf(got_size.x - expected.size.x) <= 1.0, "logo width at %s" % str(window))
		host.expect(absf(got_size.y - expected.size.y) <= 1.0, "logo height at %s" % str(window))
		view.queue_free()


static func _assert_frame_margin(host) -> void:
	var shipped := Catalog.load_dir("res://data")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1280, 720)
	view.setup(shipped, farm, GameSettings.defaults())
	_layout_probe(view, Vector2(1280, 720), host)
	var bg := view.find_child("Background", true, false) as ColorRect
	var frame := view.find_child("Frame", true, false) as MarginContainer
	host.expect(bg != null and frame != null, "farm frame nodes exist")
	if bg != null:
		host.expect(bg.color.is_equal_approx(FRAME_INK), "scene fill is frame ink")
	if frame != null:
		host.expect(frame.get_theme_constant("margin_left") == FRAME_MARGIN, "frame margin left")
		host.expect(frame.get_theme_constant("margin_top") == FRAME_MARGIN, "frame margin top")
	var vp := view.get_viewport() if view.is_inside_tree() else null
	var tex: ViewportTexture = vp.get_texture() if vp != null else null
	if tex != null:
		var img: Image = tex.get_image()
		if img != null and img.get_width() > FRAME_MARGIN and img.get_height() > FRAME_MARGIN:
			var sample := Color(img.get_pixel(int(FRAME_MARGIN * 0.5), int(FRAME_MARGIN * 0.5)))
			host.expect(sample.is_equal_approx(FRAME_INK), "viewport margin sample is #1c1814")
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


static func _assert_verify_farm_feature_map(host) -> void:
	var path := ProjectSettings.globalize_path(VERIFY_FARM_DOC)
	host.expect(FileAccess.file_exists(path), "verify-spudle farm feature map exists")
	if not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	for needle in ["2560", "PlateClip", "LogoMark", "iso_row_pattern", "07e03596", "centered", "native painted"]:
		host.expect(text.find(needle) >= 0, "farm.md mentions " + needle)


static func _layout_probe(view: FarmView, window: Vector2, _host) -> void:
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


static func _assert_tier_plate_and_blink(host) -> void:
	var shipped := Catalog.load_dir("res://data")
	if shipped.error != "":
		return
	var farm := Farm.new_game(shipped)
	for window in [Vector2(1024, 576), Vector2(1280, 720), Vector2(2560, 1440)]:
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = window
		view.setup(shipped, farm, GameSettings.defaults())
		_layout_probe(view, window, host)
		var bg := view.find_child("FarmBackground", true, false) as TextureRect
		host.expect(bg != null and bg.texture != null, "plate bound at %s" % str(window))
		if bg != null and bg.texture != null:
			host.expect(bg.texture.get_width() == 2560 and bg.texture.get_height() == 1440, "same 2560 plate at %s" % str(window))
		var logo := view.find_child("LogoMark", true, false) as LogoMark
		if logo != null:
			logo.set_motion_allowed(true)
			logo._begin_blink_close()
			var potato := logo.find_child("Potato", true, false) as TextureRect
			host.expect(str(potato.texture.resource_path).ends_with("potato_blink.png"), "blink at %s" % str(window))
			logo._on_blink_close_done()
			host.expect(str(potato.texture.resource_path).ends_with("potato_open.png"), "open restored at %s" % str(window))
		view.queue_free()


static func _assert_plot_spacing(host) -> void:
	var shipped := Catalog.load_dir("res://data")
	if shipped.error != "":
		return
	const MASTER := "res://assets/placeholders/potato_plain_potato_master_r3.png"
	var master := load(MASTER) as Texture2D
	var sprite_span := 176.0 + 6.0 * ShellLayout.potato_scale()
	if master != null:
		sprite_span = maxf(sprite_span, float(master.get_width()) * ShellLayout.potato_scale() * 0.34)
	for window in [Vector2(1024, 576), Vector2(1280, 720), Vector2(1920, 1080)]:
		var plot_count := 12 if window == Vector2(1280, 720) else 6
		var farm := Farm.new_game(shipped)
		_stage_plot_count(shipped, farm, plot_count)
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = window
		view.setup(shipped, farm, GameSettings.defaults())
		_layout_probe(view, window, host)
		var step := ShellLayout.pitch(ShellLayout.mound_box())
		var min_gap := INF
		host.expect(view.plot_nodes.size() >= plot_count, "spacing farm has %d plots at %s" % [plot_count, str(window)])
		for i in view.plot_nodes.size():
			var a := (view.plot_nodes[i] as Control).get_global_rect().get_center()
			for j in range(i + 1, view.plot_nodes.size()):
				min_gap = minf(min_gap, a.distance_to((view.plot_nodes[j] as Control).get_global_rect().get_center()))
		host.expect(min_gap >= step.x * 0.4, "plot centers keep a gap at %s (%.1f)" % [str(window), min_gap])
		host.expect(min_gap >= sprite_span * 0.45, "plot gap clears r3 sprite width at %s" % str(window))
		view.queue_free()