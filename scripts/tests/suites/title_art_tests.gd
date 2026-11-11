extends RefCounted
class_name TitleArtTests


static func run_all(host) -> void:
	_test_wordmark_ink_heights(host)
	_test_wordmark_layout_smoke(host)
	_test_title_background_asset(host)
	_test_play_slot(host)
	_test_controls_clear_hero(host)


static func _probe() -> TitleScreen:
	return TitleScreen.new()


static func _test_wordmark_ink_heights(host) -> void:
	var screen := _probe()
	var ink_720 := screen.painted_wordmark_ink_height(Vector2(1280, 720))
	var ink_1080 := screen.painted_wordmark_ink_height(Vector2(1920, 1080))
	host.expect(ink_720 >= 48, "wordmark painted ink height is at least 48px at 1280x720 got %d" % ink_720)
	host.expect(ink_1080 >= 48, "wordmark painted ink height is at least 48px at 1920x1080 got %d" % ink_1080)


static func _test_wordmark_layout_smoke(host) -> void:
	var screen := _probe()
	var vp720 := Vector2(1280, 720)
	var rect := screen.wordmark_layout_rect(vp720)
	host.expect(absf(rect.position.y - 36.0) < 1.0, "wordmark top is 5 percent at 720p")
	host.expect(absf(screen.wordmark_display_width(vp720) - 440.0) < 1.0, "wordmark width is 440 at 720p")
	host.expect(absf(rect.size.y - 163.0) < 2.0, "wordmark display height is 163 at 720p")
	host.expect(rect.position.y + rect.size.y <= 199.0, "wordmark bottom stays above the sprout at 720p")
	var vp2520 := Vector2(2520, 1080)
	host.expect(absf(screen.wordmark_display_width(vp2520) - 660.0) < 2.0, "wordmark width scales by height on ultrawide")
	host.expect(absf(screen.wordmark_display_width(vp2520) - vp2520.x * 0.34375) > 100.0, "wordmark does not scale by viewport width on ultrawide")


static func _test_title_background_asset(host) -> void:
	host.expect(FileAccess.file_exists("res://assets/ui/title/title_bg.png"), "title_bg ships in repo")
	var tex := load("res://assets/ui/title/title_bg.png") as Texture2D
	if tex != null:
		host.expect(tex.get_width() == 2520 and tex.get_height() == 1080, "title_bg is the 2520x1080 plate")


static func _test_play_slot(host) -> void:
	for vp in [Vector2(1280, 720), Vector2(1920, 1080)]:
		var play := TitleScreen.play_layout_rect(vp)
		var scale := TitleScreen.viewport_scale(vp)
		var top_y := TitleScreen.PLAY_SLOT_TOP_Y * scale
		var bottom_y := TitleScreen.PLAY_SLOT_BOTTOM_Y * scale
		host.expect(play.position.y >= top_y - 2.0, "play top is in the approved slot at %s got %.1f" % [str(vp), play.position.y])
		host.expect(play.position.y + play.size.y <= bottom_y + 2.0, "play bottom is in the approved slot at %s got %.1f" % [str(vp), play.position.y + play.size.y])
		host.expect(play.size.x >= 280.0 * scale - 2.0, "play is the wide CTA at %s" % str(vp))
		host.expect(play.size.y >= 58.0 * scale - 2.0 and play.size.y <= 72.0 * scale + 2.0, "play height matches the title CTA at %s" % str(vp))


static func _test_controls_clear_hero(host) -> void:
	# Hero boxes come from measure_title_hero_bbox.gd (cover-fit title_bg, mound + sprout mask).
	for vp in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2520, 1080)]:
		var mound := TitleScreen.hero_mound_rect(vp)
		var play := TitleScreen.play_layout_rect(vp)
		host.expect(play.position.y + play.size.y <= vp.y * 0.95 + 0.5, "play bottom stays on the 5 percent margin at %s" % str(vp))
		if vp == Vector2(1280, 720):
			host.expect(play.position.y >= 618.0, "play top stays in the title CTA slot at 720p")
		var names := ["Play", "Settings", "Quit game"]
		var idx := 0
		for rect in TitleScreen.title_control_rects(vp):
			host.expect(not TitleScreen.rects_intersect(rect, mound), "%s %s stays off the hero mound at %s" % [names[idx], str(rect), str(vp)])
			idx += 1
		var sizes := TitleScreen.secondary_size_estimates(vp)
		var corner := TitleScreen.secondary_layout_rects(vp, sizes[0], sizes[1])
		var margin_x := vp.x * 0.05
		host.expect(absf(corner[1].position.x + corner[1].size.x - (vp.x - margin_x)) < 2.5, "quit is right aligned to the side margin at %s" % str(vp))
		host.expect(absf(corner[0].position.y + corner[0].size.y - vp.y * 0.95) < 2.5, "settings bottom aligns with play at %s" % str(vp))
		host.expect(absf(corner[1].position.y + corner[1].size.y - vp.y * 0.95) < 2.5, "quit bottom aligns with play at %s" % str(vp))
