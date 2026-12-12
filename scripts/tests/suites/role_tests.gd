extends RefCounted
class_name RoleTests


static func run_all(host) -> void:
	_test_pose_table(host)
	_test_coverage_and_bytes(host)
	_test_one_body_scale(host)
	_test_bust_placement(host)
	_test_shambler_bust(host)
	_test_old_save(host)
	_test_stage_finds(host)
	_test_every_find_is_reachable(host)
	_test_find_notice(host)
	_test_find_notice_skip_matches_done(host)
	_test_lab_keeps_wizzle(host)
	_test_collection_top(host)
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
	var riff_frame := RosterPortrait.mount_frame(host.root, riff, "riff", 96, true)
	var riff_portrait := riff_frame.find_child("PortraitOutline_riff", true, false) as TextureRect
	host.expect(riff_portrait != null and riff_portrait.texture != null, "Riff bust mounts")
	if riff_portrait != null and riff_portrait.texture != null:
		var outlined := riff_portrait.texture.get_image()
		var ink := Color("5a4430")
		var found := false
		if outlined != null:
			for y in outlined.get_height():
				for x in outlined.get_width():
					var pixel := outlined.get_pixel(x, y)
					if pixel.a > 0.8 and absf(pixel.r - ink.r) < 0.03 and absf(pixel.g - ink.g) < 0.03 and absf(pixel.b - ink.b) < 0.03:
						found = true
						break
				if found:
					break
		host.expect(found, "Riff bust keeps a 1px #5a4430 outline")
	for role_id in ["spudnik", "wizzle"]:
		var bust := load(RoleRoster.bust_path(role_id)) as Texture2D
		host.expect(bust != null and bust.get_image() != null, role_id + " bust loads")
		if bust == null or bust.get_image() == null:
			continue
		var art := bust.get_image()
		var pupil := _pupil_y(art)
		var role_place: Dictionary = RoleRoster.portrait_place(float(art.get_width()), RoleRoster.eye_y(role_id), RoleRoster.opaque_center_x(art), 96.0)
		var role_pos: Vector2 = role_place.position
		var role_scale := float(role_place.drawn) / float(art.get_width())
		var on_frame := role_pos.y + pupil * role_scale
		host.expect(pupil > 0.0 and absf(on_frame - 96.0 * 0.45) <= 2.0, role_id + " eyes sit at 45 percent of the tile got %.1f pupil %.1f" % [on_frame, pupil])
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


static func _test_shambler_bust(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(str(cat.crops["shambler_russet"].get("portrait", "")) == RoleRoster.SHAMBLER_BUST, "Shambler portrait is its own bust")
	host.expect(RoleRoster.bust_path("shambler_russet") == RoleRoster.SHAMBLER_BUST, "Shambler bust path is the shambler bust")
	host.expect(not RoleRoster.uses_bust("shambler_russet"), "Shambler bust is framed like the role busts")
	var row := RosterPortrait.resolve(cat, "shambler_russet")
	host.expect(str(row.portrait_path) == RoleRoster.SHAMBLER_BUST and not bool(row.uses_placeholder), "Shambler collection art resolves to the bust")
	var tex := load(RoleRoster.SHAMBLER_BUST) as Texture2D
	var brick := load(RoleRoster.bust_path("brick")) as Texture2D
	host.expect(tex != null and tex.get_image() != null, "Shambler bust loads")
	if tex == null or tex.get_image() == null or brick == null:
		return
	var art := tex.get_image()
	host.expect(art.get_width() == 256 and art.get_height() == 256, "Shambler bust is 256 square like the role busts")
	var mine := RosterPortrait.fill_scale(tex)
	var theirs := RosterPortrait.fill_scale(brick)
	host.expect(absf(mine - theirs) <= 0.05, "Shambler bust fills the tile like Brick got %.2f vs %.2f" % [mine, theirs])
	var opaque_bottom := 0
	for x in art.get_width():
		if art.get_pixel(x, art.get_height() - 1).a > 0.9:
			opaque_bottom += 1
	host.expect(opaque_bottom > 120, "Shambler bust is cropped at the chest like the role busts got %d" % opaque_bottom)


static func _test_old_save(host) -> void:
	host.expect(Farm.SAVE_VERSION >= 12, "save version stays current")
	var cat := Catalog.load_dir("res://data")
	var old := Farm.from_dict(cat, {
		"version": 1,
		"fertilizer": 3.0,
		"coins": 1.0,
		"plots": [{"crop_id": "plain_potato", "elapsed": 1.0}],
	})
	host.expect(old != null, "a version 1 save still loads")
	if old == null:
		return
	host.expect(bool(old.unlocked.get("plain_potato", false)), "a version 1 save keeps Potato")
	host.expect(not bool(old.unlocked.get("riff", false)), "a version 1 save does not unlock Riff")
	host.expect(not bool(old.unlocked.get("tempo", false)), "a version 1 save does not unlock Tempo")
	host.expect(not bool(old.unlocked.get("specs", false)), "a version 1 save has not found Specs")


static func _test_stage_finds(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "find catalog loads " + cat.error)
	if cat.error != "":
		return
	var finds = RoleRoster.table().get("finds", [])
	host.expect(typeof(finds) == TYPE_ARRAY and finds.size() == 16, "the finds table has sixteen progression rows")
	var seen := {}
	if typeof(finds) == TYPE_ARRAY:
		for row in finds:
			var id := str(row.get("id", ""))
			host.expect((RoleRoster.is_role(id) or id == "shambler_russet") and not seen.has(id), "find row %s is unique" % id)
			seen[id] = true
	var fresh := Farm.new_game(cat)
	host.expect(not bool(fresh.unlocked.get("specs", false)), "a fresh save has not found Specs")
	var grow := Farm.grow_duration(cat, fresh, "plain_potato")
	fresh.plots[0].elapsed = grow
	var paid := Farm.collect_plot(cat, fresh, 0)
	host.expect(bool(paid.ok), "the first harvest pays")
	host.expect(bool(fresh.unlocked.get("specs", false)), "the first harvest finds Specs")
	host.expect(not bool(fresh.unlocked.get("cannonball", false)), "one harvest does not find Cannonball")
	host.expect(fresh.pending_finds.has("specs"), "the first harvest leaves a found moment")
	var shop := Farm.new_game(cat)
	shop.coins = 80.0
	host.expect(bool(Farm.buy(cat, shop, "extra_plot").ok), "the first extra plot can be bought")
	host.expect(not bool(shop.unlocked.get("deputy", false)), "a shop purchase does not find Deputy")
	host.expect(not bool(shop.unlocked.get("specs", false)), "a shop purchase does not find Specs")
	var ember_state := Farm.new_game(cat)
	_harvest_until(cat, ember_state, 15, 0.0)
	host.expect(bool(ember_state.unlocked.get("cannonball", false)), "fifteen harvests find Cannonball")
	host.expect(not bool(ember_state.unlocked.get("ember", false)), "fifteen harvests do not find Ember")
	host.expect(not bool(ember_state.unlocked.get("wizzle", false)), "fifteen harvests do not find Wizzle")
	var lab_state := Farm.new_game(cat)
	lab_state.rebirths = 1
	lab_state.fertilizer = 500.0
	lab_state.coins = 500.0
	host.expect(bool(Lab.research(cat, lab_state, "anchor").ok), "Anchor can be researched")
	host.expect(bool(lab_state.unlocked.get("anchor", false)), "researching Anchor unlocks Anchor")
	host.expect(not bool(lab_state.unlocked.get("wizzle", false)), "one recipe does not unlock Wizzle")
	var life := Farm.new_game(cat)
	life.plots[0].elapsed = Farm.grow_duration(cat, life, "plain_potato")
	Farm.collect_plot(cat, life, 0)
	life.run_fertilizer = 20000000000.0
	host.expect(bool(Rebirth.perform(cat, life).ok), "a life that found Specs can rebirth")
	host.expect(bool(life.unlocked.get("specs", false)), "a rebirth keeps Specs")
	host.expect(not bool(life.unlocked.get("doc", false)), "a rebirth does not find Doc")
	host.expect(not bool(life.unlocked.get("wizzle", false)), "a rebirth does not find Wizzle")
	host.expect(life.farm_tier_index == 0, "a rebirth returns the field to Potato")
	host.expect(life.grown == 0, "a rebirth still clears the harvest count")
	var v9 := {
		"version": 9,
		"fertilizer": 11.0,
		"coins": 7.0,
		"grown": 3,
		"battle_wins": {"grubhollow": 1},
		"rebirths": 0,
		"plots": [{"crop_id": "plain_potato", "elapsed": 4.0}],
		"unlocked": {"plain_potato": true},
		"upgrade_levels": {"extra_plot": 1},
	}
	var loaded := Farm.from_dict(cat, v9)
	host.expect(loaded != null, "a version 9 save still loads")
	if loaded == null:
		return
	host.expect(LogMoney.parse(loaded.fertilizer).eq_approx(11.0) and LogMoney.parse(loaded.coins).eq_approx(7.0), "a version 9 save keeps the wallet")
	host.expect(loaded.grown == 3, "a version 9 save keeps the harvest count")
	host.expect(int(loaded.battle_wins.get("grubhollow", 0)) == 1, "a version 9 save keeps the Grubhollow win")
	host.expect(str(loaded.plots[0].crop_id) == "plain_potato", "a version 9 save keeps the field")
	host.expect(int(loaded.upgrade_levels.get("extra_plot", 0)) == 1, "a version 9 save keeps Extra plot")
	host.expect(bool(loaded.unlocked.get("specs", false)), "a version 9 save past the first harvest finds Specs on load")
	host.expect(not bool(loaded.unlocked.get("deputy", false)), "a version 9 save with Extra plot does not find Deputy")
	host.expect(not bool(loaded.unlocked.get("anchor", false)), "a town win no longer finds Anchor")
	host.expect(not bool(loaded.unlocked.get("cannonball", false)), "three harvests do not find Cannonball")
	host.expect(not bool(loaded.unlocked.get("diggs", false)), "a version 9 save does not find Diggs without Marrow")
	host.expect(not bool(loaded.unlocked.get("wizzle", false)), "a version 9 save does not find Wizzle")
	host.expect(loaded.pending_finds.is_empty(), "loading does not replay the found moment")
	var again := Farm.from_dict(cat, Farm.to_dict(loaded))
	host.expect(again != null and LogMoney.parse(again.fertilizer).eq_approx(11.0) and again.grown == 3, "a version 9 save round-trips the wallet and the harvest count")
	host.expect(int(Farm.to_dict(loaded).get("version", 0)) == Farm.SAVE_VERSION, "the round trip upgrades to the current version")
	if again != null:
		host.expect(bool(again.unlocked.get("specs", false)) and not bool(again.unlocked.get("anchor", false)), "a version 9 save round-trips the harvest finds it earned")
		host.expect(not bool(again.unlocked.get("wizzle", false)), "a version 9 save round-trips without the finds it has not earned")
	loaded.farm_value = CropLadder.shelf_goal("cannonball")
	RoleRoster.claim(cat, loaded)
	host.expect(bool(loaded.unlocked.get("cannonball", false)), "a loaded save can still find Cannonball")
	host.expect(not bool(loaded.unlocked.get("wizzle", false)), "a later harvest still does not find Wizzle")
	var early := Farm.from_dict(cat, {"version": 9, "fertilizer": 2.0, "coins": 1.0, "grown": 0})
	host.expect(early != null and LogMoney.parse(early.fertilizer).eq_approx(2.0), "a version 9 save with no progress keeps its wallet")
	if early != null:
		host.expect(not bool(early.unlocked.get("specs", false)) and not bool(early.unlocked.get("doc", false)), "a version 9 save does not receive every role")


static func _test_lab_keeps_wizzle(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "lab catalog loads " + cat.error)
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	state.rebirths = 1
	for role_id in RoleRoster.ids():
		state.unlocked[role_id] = true
	var lab := LabCard.new()
	host.root.add_child(lab)
	lab.theme = ShellTheme.build(28)
	lab.size = Vector2(1280, 720)
	lab.open(cat, state, GameSettings.defaults())
	lab.open(cat, state, GameSettings.defaults())
	var host_box := lab.find_child("LabList", true, false) as Control
	if host_box != null:
		host_box.size = Vector2(860, 520)
	lab.layout_lists()
	var scroll := lab.find_child("LabScroll", true, false) as ScrollContainer
	var wizzle := lab.find_child("UnlockName_wizzle", true, false) as Label
	host.expect(scroll != null and wizzle != null, "the lab still lists Wizzle")
	if scroll != null and wizzle != null and scroll.get_child_count() > 0:
		var list_host := lab.find_child("LabList", true, false) as Control
		var rows := scroll.get_child(0) as Container
		var heights := PackedFloat32Array()
		if rows != null:
			for child in rows.get_children():
				var row := child as Control
				if row == null or row.is_queued_for_deletion():
					continue
				var h := maxf(row.custom_minimum_size.y, row.get_combined_minimum_size().y)
				if h >= 1.0:
					heights.append(h)
		var host_h := list_host.size.y if list_host != null else 0.0
		var avail := scroll.custom_minimum_size.y
		if host_h > 80.0:
			avail = maxf(float(lab.PORTRAIT_PX), host_h - lab.LIST_FADE)
		var clip_h := ShellLayout.snapped_row_span(heights, 10.0, avail)
		var top := 0.0
		var wizzle_top := -1.0
		var n := 0
		if rows != null:
			for child in rows.get_children():
				var row := child as Control
				if row == null or row.is_queued_for_deletion():
					continue
				var h := maxf(row.custom_minimum_size.y, row.get_combined_minimum_size().y)
				if h < 1.0:
					continue
				if n > 0:
					top += 10.0
				if row.find_child("UnlockName_wizzle", true, false) != null:
					wizzle_top = top
				host.expect(ShellLayout.row_is_whole(top, h, clip_h), "a lab row stays whole at 1280")
				top += h
				n += 1
		host.expect(wizzle_top >= 0.0, "Wizzle is in the lab list at 1280")
		host.expect(top > clip_h + 1.0, "the lab list scrolls at 1280 got content %.1f view %.1f" % [top, clip_h])
		host.expect(scroll.custom_minimum_size.y >= avail - 0.5, "lab scroll fills the list host at 1280")
	lab.queue_free()


static func _test_field_stays_shared(host) -> void:
	var ready := PlotSheets.build().get_frame_texture("ready", 0) as AtlasTexture
	host.expect(ready != null and ready.atlas != null and str(ready.atlas.resource_path).ends_with("plot_ready.png"), "farm mounds stay on the shared plot sheet")


static func _test_collection_top(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "collection catalog loads " + cat.error)
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	var crew := CrewCard.new()
	host.root.add_child(crew)
	crew.theme = ShellTheme.build(28)
	crew.size = Vector2(1280, 720)
	crew.open(cat, state, GameSettings.defaults())
	var scroll := crew.find_child("CrewScroll", true, false) as ScrollContainer
	var fade := crew.find_child("CrewTopFade", true, false) as TextureRect
	host.expect(scroll != null and absf(scroll.position.y - 14.0) <= 0.5, "collection scroll keeps 14px of top padding")
	host.expect(fade != null and fade.mouse_filter == Control.MOUSE_FILTER_IGNORE and absf(fade.size.y - 16.0) <= 0.5, "collection scroll fades under the header")
	crew.queue_free()


static func _pupil_y(image: Image) -> float:
	var hits: Array[float] = []
	var width := image.get_width()
	var height := image.get_height()
	for y in range(90, mini(height - 1, 230)):
		for x in range(50, mini(width - 1, 210)):
			var pixel := image.get_pixel(x, y)
			if pixel.a < 0.7 or pixel.r > 0.18 or pixel.g > 0.18 or pixel.b > 0.22:
				continue
			var near_white := false
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					if dx * dx + dy * dy > 10:
						continue
					var sample := image.get_pixel(x + dx, y + dy)
					if sample.a > 0.8 and sample.r > 0.86 and sample.g > 0.86 and sample.b > 0.8:
						near_white = true
						break
				if near_white:
					break
			if near_white:
				hits.append(float(y))
	if hits.is_empty():
		return -1.0
	hits.sort()
	return hits[hits.size() / 2]


static func _test_every_find_is_reachable(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "reachable catalog loads " + cat.error)
	if cat.error != "":
		return
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	_harvest_until(cat, state, 1, 0.0)
	host.expect(bool(state.unlocked.get("specs", false)), "the walk finds Specs")
	var finds = RoleRoster.table().get("finds", [])
	var previous := ""
	for row in finds:
		var id := str(row.get("id", ""))
		host.expect(str(row.get("kind", "")) == "farm_value", id + " is a farm value find")
		var goal := LogMoney.parse(row.get("goal", 0))
		var shy := Farm.new_game(cat)
		shy.farm_value = goal.sub(LogMoney.from_parts(1.0, goal.exp - 6))
		RoleRoster.claim(cat, shy)
		host.expect(not bool(shy.unlocked.get(id, false)), id + " stays locked under its shelf goal")
		state.farm_value = goal
		RoleRoster.claim(cat, state)
		host.expect(bool(state.unlocked.get(id, false)), "the walk finds " + id)
		if previous != "":
			host.expect(bool(state.unlocked.get(previous, false)), previous + " stays found")
		previous = id
	host.expect(bool(state.unlocked.get("shambler_russet", false)), "the walk finds Shambler Russet")
	var anchor_only := Farm.new_game(cat)
	anchor_only.farm_value = CropLadder.shelf_goal("anchor")
	RoleRoster.claim(cat, anchor_only)
	host.expect(bool(anchor_only.unlocked.get("anchor", false)), "the walk finds Anchor from farm value")
	host.expect(not bool(anchor_only.unlocked.get("spudnik", false)), "Spudnik stays a later find than Anchor")


static func _harvest_until(cat: Catalog, state: FarmState, grown_at: int, fertilizer_at: float, coins_at: float = 0.0) -> void:
	var guard := 0
	while guard < 20000 and (state.grown < grown_at or LogMoney.parse(state.run_fertilizer).lt(fertilizer_at) or LogMoney.parse(state.coins).lt(coins_at)):
		guard += 1
		if state.plots.is_empty():
			return
		var plot: Dictionary = state.plots[0]
		plot.elapsed = Farm.grow_duration(cat, state, str(plot.crop_id))
		if not bool(Farm.collect_plot(cat, state, 0).ok):
			return


static func _test_find_notice(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "find notice catalog loads " + cat.error)
	if cat.error != "":
		return
	var shell: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var state := Farm.new_game(cat)
	Tutorial.finish(state)
	shell.set("catalog", cat)
	shell.set("state", state)
	shell.set("settings", GameSettings.defaults())
	shell.theme = ShellTheme.build(28)
	var layer := CanvasLayer.new()
	shell.call("_build_notice", layer)
	host.root.add_child(layer)
	state.pending_finds = PackedStringArray(["specs"])
	shell.call("_present_finds")
	var notice := layer.find_child("LaterNotice", true, false) as Control
	var title := layer.find_child("FindTitle", true, false) as Label
	var frame := layer.find_child("PortraitFrame_specs", true, false) as Control
	var card := shell.get("notice_card") as Control
	host.expect(notice != null and notice.visible, "finding Specs opens the notice")
	host.expect(title != null and title.visible and title.text == "You found Specs.", "the find notice names Specs")
	host.expect(frame != null and frame.visible and absf(frame.size.x - 72.0) <= 1.0 and absf(frame.size.y - 72.0) <= 1.0, "the find notice shows a 72px bust")
	var art := layer.find_child("FindArt", true, false) as Control
	if art != null and title != null:
		host.expect(art.position.x + art.size.x <= title.position.x + 4.0, "the bust sits to the left of the title")
	var box_h := 0.0
	if card != null:
		box_h = card.custom_minimum_size.y
		if box_h < 1.0:
			box_h = card.offset_bottom - card.offset_top
	host.expect(box_h > 72.0 and box_h <= 260.0, "the find notice hugs its content got %.0f" % box_h)
	shell.call("_show_notice", "Nothing is attacking. Yet.")
	var body := shell.get("notice_body") as Label
	var find_row := layer.find_child("FindRow", true, false) as Control
	host.expect(body != null and body.visible and body.text == "Nothing is attacking. Yet.", "other notices keep their own copy")
	host.expect(find_row == null or not find_row.visible, "other notices do not show the find bust")
	if card != null:
		var notice_h := card.size.y
		if notice_h < 1.0:
			notice_h = card.get_combined_minimum_size().y
		host.expect(notice_h >= 80.0 and notice_h < 270.0, "other notices size to content got %.0f" % notice_h)
	layer.queue_free()
	shell.free()


static func _test_find_notice_skip_matches_done(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "find skip/done catalog loads " + cat.error)
	if cat.error != "":
		return
	var done_layout := _specs_find_layout(host, "done")
	var skip_layout := _specs_find_layout(host, "skip")
	if not bool(done_layout.get("ok", false)) or not bool(skip_layout.get("ok", false)):
		return
	host.expect((done_layout.rect as Rect2).is_equal_approx(skip_layout.rect as Rect2), "skip find notice matches done card rect")
	host.expect(done_layout.title_lines == skip_layout.title_lines, "skip find title line count matches done")
	host.expect(int(done_layout.title_lines) == 1, "specs find title stays on one line got %d" % int(done_layout.title_lines))
	host.expect((done_layout.fine_rect as Rect2).is_equal_approx(skip_layout.fine_rect as Rect2), "skip fine button matches done placement")
	host.expect(_fine_inside_card(done_layout.fine_rect as Rect2, done_layout.card_rect as Rect2), "done fine sits inside the frame")
	host.expect(_fine_inside_card(skip_layout.fine_rect as Rect2, skip_layout.card_rect as Rect2), "skip fine sits inside the frame")


static func _specs_find_layout(host, path: String) -> Dictionary:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		return {"ok": false}
	var shell: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var state := Farm.new_game(cat)
	shell.set("catalog", cat)
	shell.set("state", state)
	shell.set("settings", GameSettings.defaults())
	shell.theme = ShellTheme.build(28)
	var layer := CanvasLayer.new()
	shell.call("_build_notice", layer)
	host.root.add_child(layer)
	shell.call("apply_window_size", Vector2i(1280, 720))
	state.pending_finds = PackedStringArray(["specs"])
	if path == "done":
		Tutorial.finish(state)
		shell.call("_present_finds")
	else:
		shell.call("_present_finds")
		host.expect(shell.get("_deferred_finds").size() > 0, "specs find defers until tutorial ends")
		shell.call("skip_tutorial")
	for _frame in 3:
		shell.call("_process", 0.016)
	var find_row := layer.find_child("FindRow", true, false) as Control
	if find_row != null:
		find_row.notification(Container.NOTIFICATION_SORT_CHILDREN)
	var notice := layer.find_child("LaterNotice", true, false) as Control
	var card := shell.get("notice_card") as Control
	var title := layer.find_child("FindTitle", true, false) as Label
	var fine := layer.find_child("Fine", true, false) as Control
	if notice == null or not notice.visible or card == null or title == null or fine == null:
		host.expect(false, "specs find notice builds on the %s path" % path)
		layer.queue_free()
		shell.queue_free()
		return {"ok": false}
	var font := title.get_theme_font("font")
	var px := title.get_theme_font_size("font_size")
	if font == null:
		font = ThemeDB.fallback_font
	var layout := {
		"ok": true,
		"rect": card.get_global_rect(),
		"card_rect": card.get_global_rect(),
		"fine_rect": fine.get_global_rect(),
		"title_lines": _find_title_line_count(title, font, px),
	}
	layer.queue_free()
	shell.queue_free()
	return layout


static func _find_title_line_count(title: Label, font: Font, px: int) -> int:
	var one_h := font.get_height(px)
	if one_h < 1.0:
		one_h = font.get_string_size("Ag", HORIZONTAL_ALIGNMENT_LEFT, -1, px).y
	var wrap_w := title.size.x
	if wrap_w < 1.0:
		wrap_w = title.custom_minimum_size.x
	if wrap_w < 1.0:
		wrap_w = -1
	var block := font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, wrap_w, px)
	var block_h := maxf(title.get_rect().size.y, block.y)
	return maxi(1, int(round(block_h / maxf(1.0, one_h))))


static func _fine_inside_card(fine: Rect2, card: Rect2) -> bool:
	if card.size.x < 1.0 or card.size.y < 1.0:
		return false
	var inset := 2.0
	return (
		fine.position.x >= card.position.x - inset
		and fine.position.y >= card.position.y - inset
		and fine.end.x <= card.end.x + inset
		and fine.end.y <= card.end.y + inset
	)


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
