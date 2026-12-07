extends RefCounted
class_name PotatoSpriteR3Tests

const MaxUpgradesBot = preload("res://scripts/tests/dev/max_upgrades_bot.gd")

const SPRITE_435 := "res://assets/placeholders/potato_plain_potato.png"
const SPRITE_512 := "res://assets/poses/F1c_pose_512_1.png"
const BUST := "res://assets/placeholders/potato_plain_potato_bust.png"
const MASTER := "res://assets/placeholders/potato_plain_potato_master_r3.png"
const PLOT_GROW := "res://assets/plots/plot_grow.png"
const PLOT_READY := "res://assets/plots/plot_ready.png"
const PLOT_HARVEST := "res://assets/plots/plot_harvest.png"
const SHAMBLER_SPRITE := "res://assets/placeholders/potato_shambler_russet.png"

const SHA_435 := "62376a59152138be733fca5b9431029c09ed64b7c13f2619cf499d8c4649c4fb"
const SHA_512 := "e11fd8c7f8f31bd2d36e56503052b7044d655df36d796fddee627f32d04b11ed"
const SHA_MASTER := "340f0e3244a8dcb9d2877126c360e3f3eaf8851a98ac5d3b175b29d15598db99"
const SHA_BUST := "4256efd09a352e6e5d7e9c86fe1b7ee74afa05813948995b3906788023d84a64"
const SHA_PLOT_GROW_MAIN := "744835f2d37bd755f1a04a367f093f2733b60cb03da2d6fb925782571d56d73d"
const SHA_PLOT_READY_MAIN := "4cd10978aa7fede42a42b1c29c64a470186097bf636673076c461be3a6d81127"
const SHA_PLOT_HARVEST_MAIN := "a702f27d1ab3058ba30416a0d0a4a60a47c2dd928b066e3fdf7f22b389b62e54"

const FEET_512_Y := 495
const MID_512_X := 255
const FEET_435_Y := 434
const MID_435_X := 216

const VERIFY_ART_DOC := "res://.cursor/skills/verify-spudle/features/art.md"


static func run_all(host) -> void:
	_assert_sha_pins(host)
	_assert_feet_anchors(host)
	_assert_plot_clip_spots(host)
	_assert_max_plot_clearance_tiers(host)
	_assert_shambler_untouched(host)
	_assert_verify_feature_map(host)


static func _assert_sha_pins(host) -> void:
	host.expect(AppIcon.sha256_file(SPRITE_435) == SHA_435, "plain potato 435 sha256")
	host.expect(AppIcon.sha256_file(SPRITE_512) == SHA_512, "farm potato 512 sha256")
	host.expect(AppIcon.sha256_file(MASTER) == SHA_MASTER, "potato r3 master sha256")
	host.expect(AppIcon.sha256_file(BUST) == SHA_BUST, "plain potato bust sha256")
	host.expect(AppIcon.sha256_file(PLOT_GROW) == SHA_PLOT_GROW_MAIN, "plot_grow matches main")
	host.expect(AppIcon.sha256_file(PLOT_READY) == SHA_PLOT_READY_MAIN, "plot_ready matches main")
	host.expect(AppIcon.sha256_file(PLOT_HARVEST) == SHA_PLOT_HARVEST_MAIN, "plot_harvest matches main")


static func _measure_feet(tex: Texture2D) -> Vector2:
	if tex == null:
		return Vector2(-1, -1)
	var image := tex.get_image()
	if image == null:
		return Vector2(-1, -1)
	var w := image.get_width()
	var h := image.get_height()
	var x0 := int(float(w) * 0.35)
	var x1 := int(float(w) * 0.65)
	var feet := -1
	for y in range(h - 1, -1, -1):
		for x in range(x0, x1):
			if image.get_pixel(x, y).a > 40.0 / 255.0:
				feet = y
				break
		if feet >= 0:
			break
	var min_x := w
	var max_x := -1
	for y in h:
		for x in w:
			if image.get_pixel(x, y).a > 40.0 / 255.0:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
	var mid := float(w) * 0.5
	if max_x >= min_x:
		mid = float(min_x + max_x) * 0.5
	return Vector2(mid, float(feet))


static func _assert_feet_anchors(host) -> void:
	var s435 := load(SPRITE_435) as Texture2D
	var s512 := load(SPRITE_512) as Texture2D
	var a435 := _measure_feet(s435)
	var a512 := _measure_feet(s512)
	host.expect(int(a435.y) == FEET_435_Y, "435 feet y got %s" % str(a435.y))
	host.expect(absf(a435.x - float(MID_435_X)) <= 1.0, "435 mid x got %s" % str(a435.x))
	host.expect(int(a512.y) == FEET_512_Y, "512 feet y got %s" % str(a512.y))
	host.expect(absf(a512.x - float(MID_512_X)) <= 1.0, "512 mid x got %s" % str(a512.x))


static func _assert_plot_clip_spots(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "potato r3 catalog loads")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	MaxUpgradesBot.max_all_catalog(cat, state)
	host.expect(Farm.plot_count(cat, state) == 12, "twelve plots for clip check")
	var view := FarmView.new()
	host.root.add_child(view)
	view.theme = ShellTheme.build(28)
	view.size = Vector2(1920, 1080)
	view.setup(cat, state, GameSettings.defaults())
	view.refresh()
	for n in [4, 7, 12]:
		var idx: int = int(n) - 1
		var plot := view.plot_nodes[idx] as PlotView
		host.expect(plot != null, "plot spot n=%d exists" % n)
		if plot == null:
			continue
		if not plot.is_node_ready():
			plot.notification(Node.NOTIFICATION_READY)
		plot.show_mound(999.0, 120.0, true, false)
		var soil := plot.find_child("SoilPatch", true, false) as Control
		var potato := plot.find_child("PotatoSprite", true, false) as AnimatedSprite2D
		host.expect(soil != null and potato != null, "plot n=%d has soil and sprite" % n)
		if soil == null or potato == null:
			continue
		var min_soil := 176.0 + 6.0 * ShellLayout.potato_scale()
		host.expect(soil.get_rect().size.x >= min_soil - 0.6, "plot n=%d soil wide enough for r3 potato arms" % n)
		var point := potato.global_position
		var local: Vector2 = plot.get_global_transform().affine_inverse() * point
		host.expect(bool(plot.call("_has_point", local)), "plot n=%d potato center on its tile" % n)
	view.queue_free()


static func _assert_max_plot_clearance_tiers(host) -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	MaxUpgradesBot.max_all_catalog(cat, state)
	for window in [Vector2(1024, 576), Vector2(1280, 720), Vector2(2560, 1440)]:
		var view := FarmView.new()
		host.root.add_child(view)
		view.theme = ShellTheme.build(28)
		view.size = window
		view.setup(cat, state, GameSettings.defaults())
		view.refresh()
		for plot in view.plot_nodes:
			if plot is PlotView:
				(plot as PlotView).show_mound(999.0, 120.0, true, false)
		var clearance := view.assert_max_plot_field_clearance()
		host.expect(clearance == "", "max plots clear nav at %s %s" % [str(window), clearance])
		var step := ShellLayout.pitch(ShellLayout.mound_box())
		var spots := ShellLayout.iso_spots(12, step)
		for i in spots.size():
			for j in range(i + 1, spots.size()):
				host.expect(spots[i].distance_to(spots[j]) >= step.x * 0.4, "iso spot gap at %s plots %d/%d" % [str(window), i, j])
		view.queue_free()


static func _assert_shambler_untouched(host) -> void:
	host.expect(FileAccess.file_exists(SHAMBLER_SPRITE), "shambler sprite still present")
	var tex := load(SHAMBLER_SPRITE) as Texture2D
	host.expect(tex != null and tex.get_width() > 0, "shambler sprite loads")


static func _assert_verify_feature_map(host) -> void:
	if not FileAccess.file_exists(VERIFY_ART_DOC):
		host.expect(false, "verify-spudle art feature map missing")
		return
	var text := FileAccess.get_file_as_string(VERIFY_ART_DOC)
	host.expect(text.contains("potato_plain_potato"), "verify art map mentions plain potato icon path")
	host.expect(text.contains("F1c_pose_512_1"), "verify art map mentions farm potato 512 pose")