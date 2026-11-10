extends RefCounted
class_name RoleTests


static func run_all(host) -> void:
	_test_pose_table(host)
	_test_coverage_and_bytes(host)
	_test_one_body_scale(host)
	_test_bust_placement(host)
	_test_old_save(host)
	_test_field_stays_shared(host)


static func _test_pose_table(host) -> void:
	var mapped := RoleRoster.pose_to_states()
	var seen := {}
	for pose in mapped.keys():
		var states = mapped[pose]
		host.expect(typeof(states) == TYPE_ARRAY, "pose %s lists states" % str(pose))
		if typeof(states) != TYPE_ARRAY:
			continue
		for state_name in states:
			var key := str(state_name)
			host.expect(not seen.has(key), "state %s is mapped once" % key)
			seen[key] = str(pose)
	for state_name in AnimLibrary.STATES:
		host.expect(seen.has(state_name), "pose table covers " + state_name)
	host.expect(seen.get("idle", "") == "idle" and seen.get("grow", "") == "idle" and seen.get("ready", "") == "idle", "idle pose fills idle, grow, and ready")
	host.expect(seen.get("walk", "") == "walk", "walk pose fills walk")
	host.expect(seen.get("harvest", "") == "cheer" and seen.get("attack", "") == "cheer", "cheer pose fills harvest and attack")
	host.expect(seen.get("hit", "") == "startled" and seen.get("death", "") == "startled", "startled pose fills hit and death")
	host.expect(RoleRoster.ids().size() == 15, "the roster has 15 roles got %d" % RoleRoster.ids().size())
	for row in RoleRoster.roles():
		host.expect(typeof(row) == TYPE_DICTIONARY and not row.has("scale"), "a role row has no display scale")
		if typeof(row) == TYPE_DICTIONARY:
			host.expect(str(row.get("slug", "")) == str(row.get("id", "")), "role slug %s is the crop id" % str(row.get("slug", "")))


static func _test_coverage_and_bytes(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "role catalog loads " + cat.error)
	if cat.error != "":
		return
	var by_id := {}
	for row in cat.zombie_types:
		if typeof(row) == TYPE_DICTIONARY:
			by_id[str(row.get("id", ""))] = row
	for row in RoleRoster.roles():
		var id := str(row.get("id", ""))
		host.expect(cat.crops.has(id), id + " is a collectible")
		var portrait := str(cat.crops[id].get("portrait", "")) if cat.crops.has(id) else ""
		host.expect(portrait == RoleRoster.bust_path(id), id + " portrait is the bust")
		var bust_hash := FileAccess.get_sha256(RoleRoster.bust_path(id))
		host.expect(bust_hash == str(row.get("bust_sha256", "")), id + " bust bytes are the source file")
		var zombie = by_id.get(id, null)
		host.expect(typeof(zombie) == TYPE_DICTIONARY, id + " has a sprite row")
		if typeof(zombie) != TYPE_DICTIONARY:
			continue
		var states: Dictionary = zombie.get("animations", {}).get("states", {})
		for state_name in AnimLibrary.STATES:
			var spec = states.get(state_name, null)
			host.expect(typeof(spec) == TYPE_DICTIONARY, id + " " + state_name + " is in the sprite row")
			if typeof(spec) != TYPE_DICTIONARY:
				continue
			host.expect(str(spec.get("strip", "")) == RoleRoster.strip_path(id, state_name), id + " " + state_name + " uses its strip")
			host.expect(int(spec.get("frames", 0)) == 6, id + " " + state_name + " has 6 frames")
			host.expect(FileAccess.file_exists(str(spec.get("strip", ""))), id + " " + state_name + " strip exists")
		var idle := _frame(RoleRoster.strip_path(id, "idle"), 0)
		var grow := _frame(RoleRoster.strip_path(id, "grow"), 0)
		var walk := _frame(RoleRoster.strip_path(id, "walk"), 0)
		var idle_copy := _frame(RoleRoster.strip_path(id, "idle"), 3)
		host.expect(idle != null and grow != null and _same(idle, grow), id + " grow repeats the idle pose")
		host.expect(idle != null and idle_copy != null and _same(idle, idle_copy), id + " strip repeats one pose across frames")
		host.expect(idle != null and walk != null and not _same(idle, walk), id + " walk is a different pose")
	host.expect(str(cat.crops["plain_potato"].get("portrait", "")) == RoleRoster.POTATO_BUST, "Potato portrait is the bust")


static func _test_one_body_scale(host) -> void:
	var scale := RoleRoster.body_scale()
	host.expect(scale > 0.0, "body scale is measured got %s" % str(scale))
	var again := RoleRoster.body_scale()
	host.expect(is_equal_approx(scale, again), "body scale is one cached factor")
	var potato := RoleRoster.potato_body()
	var median := RoleRoster.median_role_body()
	var frame := float(RoleRoster.table().get("frame_size", 256))
	var potato_frac := float(potato.height) / float(potato.width)
	var role_frac := median / frame * scale
	host.expect(absf(potato_frac - role_frac) < 0.02, "scaled role bodies match the Potato body got %.3f want %.3f" % [role_frac, potato_frac])
	var cat := Catalog.load_dir("res://data")
	var state := Farm.new_game(cat)
	for role_id in RoleRoster.ids():
		state.unlocked[role_id] = true
	var winner := Workers.best_unlocked(cat, state)
	host.expect(winner == "plain_potato", "unlocked roles do not replace the Potato mound got " + winner)


static func _test_bust_placement(host) -> void:
	var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in range(40, 230):
		for x in range(20, 230):
			image.set_pixel(x, y, Color("ac6920"))
	var eye := 140
	for x in range(100, 120):
		image.set_pixel(x, eye, Color(1, 1, 1, 1))
	var center := RoleRoster.opaque_center_x(image)
	var place: Dictionary = RoleRoster.portrait_place(256.0, float(eye), center, 96.0)
	var drawn := float(place.drawn)
	var pos: Vector2 = place.position
	var scale := drawn / 256.0
	var eye_on_frame := pos.y + float(eye) * scale
	host.expect(absf(eye_on_frame - 96.0 * 0.45) <= 0.5, "bust eyes land at 45 percent of the tile got %.1f" % eye_on_frame)
	var left := pos.x + 20.0 * scale
	host.expect(left > 1.0, "bust content stays off the left edge got %.1f" % left)
	var diggs := load(RoleRoster.bust_path("diggs")) as Texture2D
	var riff := load(RoleRoster.bust_path("riff")) as Texture2D
	host.expect(diggs != null and riff != null, "Riff and Diggs busts load")
	if diggs != null:
		var art := diggs.get_image()
		var diggs_place: Dictionary = RoleRoster.portrait_place(float(art.get_width()), RoleRoster.eye_y("diggs"), RoleRoster.opaque_center_x(art), 96.0)
		var diggs_pos: Vector2 = diggs_place.position
		var diggs_scale := float(diggs_place.drawn) / float(art.get_width())
		var diggs_left := diggs_pos.x + float(RoleRoster.opaque_min_x(art)) * diggs_scale
		host.expect(diggs_left > 1.0, "Diggs bust is re-centered off the left edge got %.1f" % diggs_left)
	var frame := RosterPortrait.mount_frame(host.root, diggs, "diggs", 96, true)
	var box := frame.get_theme_stylebox("panel") as StyleBoxFlat
	host.expect(box != null and box.bg_color.is_equal_approx(Color("3a2a1c")), "portrait well is #3a2a1c")
	host.expect(box != null and box.border_width_left == 2 and box.border_color.is_equal_approx(Color("c4843a")), "portrait rim is a 2px warm line")
	var locked := Image.load_from_file(ProjectSettings.globalize_path(RosterPortrait.SILHOUETTE_PATH))
	host.expect(locked != null, "locked silhouette loads")
	if locked != null:
		var fill := Color("4a3828")
		var well := Color("3a2a1c")
		var matched := false
		for y in locked.get_height():
			for x in locked.get_width():
				var pixel := locked.get_pixel(x, y)
				if pixel.a < 0.5:
					continue
				matched = absf(pixel.r - fill.r) <= 0.03 and absf(pixel.g - fill.g) <= 0.03 and absf(pixel.b - fill.b) <= 0.03
				if matched:
					break
			if matched:
				break
		host.expect(matched, "locked silhouette is #4a3828")
		host.expect(fill.r > well.r and fill.g > well.g, "locked silhouette stays lighter than the portrait well")


static func _test_old_save(host) -> void:
	host.expect(Farm.SAVE_VERSION == 9, "save version stays 9")
	var cat := Catalog.load_dir("res://data")
	var old := Farm.from_dict(cat, {
		"version": 1,
		"brains": 3.0,
		"coins": 1.0,
		"plots": [{"crop_id": "plain_potato", "elapsed": 1.0}],
	})
	host.expect(old != null, "a version 1 save still loads")
	if old == null:
		return
	host.expect(bool(old.unlocked.get("plain_potato", false)), "a version 1 save keeps Potato")
	host.expect(not bool(old.unlocked.get("riff", false)), "a version 1 save does not unlock Riff")
	host.expect(not bool(old.unlocked.get("tempo", false)), "a version 1 save does not unlock Tempo")


static func _test_field_stays_shared(host) -> void:
	var ready := PlotSheets.build().get_frame_texture("ready", 0) as AtlasTexture
	host.expect(ready != null and ready.atlas != null and str(ready.atlas.resource_path).ends_with("plot_ready.png"), "farm mounds stay on the shared plot sheet")


static func _frame(path: String, index: int) -> Image:
	var tex := load(path) as Texture2D
	if tex == null or tex.get_image() == null:
		return null
	var image := tex.get_image()
	var size := 256
	if image.get_width() < size * (index + 1) or image.get_height() < size:
		return null
	var frame := Image.create(size, size, false, image.get_format())
	frame.blit_rect(image, Rect2i(index * size, 0, size, size), Vector2i.ZERO)
	return frame


static func _same(left: Image, right: Image) -> bool:
	if left.get_width() != right.get_width() or left.get_height() != right.get_height():
		return false
	for y in range(0, left.get_height(), 8):
		for x in range(0, left.get_width(), 8):
			if not left.get_pixel(x, y).is_equal_approx(right.get_pixel(x, y)):
				return false
	return true
