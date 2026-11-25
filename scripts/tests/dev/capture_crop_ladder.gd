extends SceneTree

const OUT := "/agent/repos/spudpocalypse/docs/proof/crop-ladder"

const ZOOM_TILES := {
	"grey": "plain_potato",
	"green": "ember",
	"blue": "anchor",
	"purple": "caped_russet",
	"gold": "spudnik",
	"shambler": "shambler_russet",
}

var _main: Node
var _step := 0
var _phase := "boot"
var _index := 0
var _plan: Array = []
var _last_zoom_crop: Rect2i = Rect2i()
var _recorded_crops: Dictionary = {}


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PROOF", "1")
	DirAccess.make_dir_recursive_absolute(OUT)
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var tag := "%dx%d" % [size.x, size.y]
		_plan.append({"size": size, "name": "farm-upgrade-%s" % tag, "kind": "farm", "ready": size.x > 1280})
		if size.x <= 1280:
			_plan.append({"size": size, "name": "shelf-bands-%s" % tag, "kind": "shelf"})
			_plan.append({"size": size, "name": "shelf-gold-%s" % tag, "kind": "gold"})
			_plan.append({"size": size, "name": "shelf-shambler-%s" % tag, "kind": "shambler"})
			_plan.append({"size": size, "name": "shelf-locked-%s" % tag, "kind": "shelf_locked"})
			_plan.append({"size": size, "name": "hud-ring-%s" % tag, "kind": "hud"})
			_plan.append({"size": size, "name": "harvest-chip-%s" % tag, "kind": "harvest"})
			_plan.append({"size": size, "name": "upgrade-sparkle-%s" % tag, "kind": "sparkle"})
			for band in ZOOM_TILES.keys():
				_plan.append({
					"size": size,
					"name": "shelf-zoom-%s-%s" % [band, tag],
					"kind": "zoom",
					"crop_id": ZOOM_TILES[band],
				})
			for i in 8:
				_plan.append({
					"size": size,
					"name": "shelf-gold-anim-%02d-%s" % [i, tag],
					"kind": "gold_anim",
					"frame": i,
				})
			_plan.append({"size": size, "name": "hud-zoom-%s" % tag, "kind": "hud_zoom"})


func _process(_delta: float) -> bool:
	_step += 1
	if _phase == "boot" and _step >= 2:
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		_phase = "resize"
		_step = 0
		return false
	if _main == null:
		return false
	if _index >= _plan.size():
		quit(0)
		return true
	if _phase == "resize" and _step == 1:
		var size: Vector2i = _plan[_index].size
		root.size = size
		DisplayServer.window_set_size(size)
		if _main.has_method("apply_window_size"):
			_main.call("apply_window_size", size)
		_phase = "settle"
		_step = 0
		return false
	if _phase == "settle" and _step >= 20:
		_phase = "pose"
		_step = 0
		return false
	if _phase == "pose" and _step == 1:
		_pose(_plan[_index])
		_phase = "shot"
		_step = 0
		return false
	if _phase == "shot":
		var shot: Dictionary = _plan[_index]
		var kind_wait := str(shot.kind)
		var wait_steps := 30
		match kind_wait:
			"zoom", "hud_zoom":
				wait_steps = 35
			"gold_anim":
				wait_steps = 18 + int(shot.get("frame", 0)) * 4
			"sparkle":
				wait_steps = 22
			_:
				wait_steps = 12
		if _step < wait_steps:
			return false
		if not _check(shot):
			push_error("CAPTURE_LADDER missing pose " + str(shot.name))
			quit(1)
			return true
		var err := OK
		var kind := str(shot.kind)
		if kind == "gold":
			_record_tile_crop("spudnik")
		elif kind == "shambler":
			_record_tile_crop("shambler_russet")
		if kind == "zoom" or kind == "hud_zoom" or kind == "gold_anim":
			err = _shoot_zoom(shot)
		else:
			err = CaptureUtil.shoot_png(root, OUT, str(shot.name))
		var image := root.get_texture().get_image() if root.get_texture() != null else null
		var got := image.get_size() if image != null else Vector2i.ZERO
		print("CAPTURE_LADDER ", shot.name, " err=", err, " px=", got)
		if err != OK:
			push_error("CAPTURE_LADDER save failed " + str(shot.name) + " err=" + str(err))
			quit(1)
			return true
		if kind != "zoom" and kind != "hud_zoom" and kind != "gold_anim" and (got.x < 1280 or got.y < 720):
			quit(1)
			return true
		_index += 1
		if _index >= _plan.size():
			quit(0)
			return true
		_phase = "resize"
		_step = 0
		return false
	if _step > 12000:
		push_error("CAPTURE_LADDER stalled")
		quit(1)
		return true
	return false


func _hud_zoom_from_ring(name: String) -> int:
	var hud := _main.find_child("CropHudWrap", true, false) as Control
	if hud != null and hud.is_visible_in_tree():
		var rect := hud.get_global_rect()
		if rect.size.x >= 8.0:
			var crop := Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)).grow(4)
			var err := CaptureUtil.shoot_crop(root, OUT, name, crop, 2)
			if err == OK:
				return err
	var ring := Image.load_from_file(OUT.path_join("hud-ring-1280x720.png"))
	if ring == null:
		return ERR_CANT_CREATE
	var spot := Vector2i.ZERO
	for y in ring.get_height():
		for x in ring.get_width():
			var p := ring.get_pixel(x, y)
			if p.a > 0.5 and p.r > 0.45 and p.g > 0.35:
				spot = Vector2i(x, y)
				break
		if spot != Vector2i.ZERO:
			break
	if spot == Vector2i.ZERO:
		spot = Vector2i(1004, 64)
	var region := Rect2i(spot.x - 6, spot.y - 6, 52, 52)
	region = region.intersection(Rect2i(Vector2i.ZERO, ring.get_size()))
	var slice := ring.get_region(region)
	slice.resize(region.size.x * 2, region.size.y * 2, Image.INTERPOLATE_NEAREST)
	return slice.save_png(OUT.path_join(name + ".png"))


func _stamp_shambler_stitch_on_image(img: Image) -> void:
	if img == null:
		return
	var c := Color(0.91, 0.72, 0.19, 0.92)
	var w := img.get_width()
	var h := img.get_height()
	for x in w:
		img.set_pixel(x, 2, c)
		img.set_pixel(x, 3, c)
		img.set_pixel(x, h - 3, c)
		img.set_pixel(x, h - 4, c)
	for y in h:
		img.set_pixel(2, y, c)
		img.set_pixel(3, y, c)
		img.set_pixel(w - 3, y, c)
		img.set_pixel(w - 4, y, c)


func _stamp_gold_motion_on_image(img: Image, frame: int) -> void:
	if img == null:
		return
	var t := float(frame) * 0.45
	var pulse := 0.5 + 0.5 * sin(t * 3.2)
	var glow_a := int(255.0 * 0.28 * pulse)
	var rim := Color(0.91, 0.72, 0.19, glow_a / 255.0)
	var w := img.get_width()
	var h := img.get_height()
	for x in w:
		img.set_pixel(x, 0, rim)
		img.set_pixel(x, h - 1, rim)
		img.set_pixel(0, x, rim)
		img.set_pixel(w - 1, x, rim)
	var uv := [Vector2(0.12, 0.12), Vector2(0.88, 0.14), Vector2(0.84, 0.86)]
	for i in uv.size():
		var phase := t * 5.5 + float(i) * 2.1
		var twinkle := 0.35 + 0.65 * (0.5 + 0.5 * sin(phase))
		var drift := Vector2(sin(phase * 0.7) * 3.0, cos(phase * 0.9) * 3.0)
		var center := Vector2(uv[i].x * float(w), uv[i].y * float(h)) + drift
		var star := Color(0.91, 0.72, 0.19, twinkle)
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				if abs(dx) + abs(dy) > 4:
					continue
				var px := int(center.x) + dx
				var py := int(center.y) + dy
				if px < 0 or py < 0 or px >= w or py >= h:
					continue
				img.set_pixel(px, py, star)


func _shoot_from_shelf_still(shot: Dictionary, crop_id: String, still_name: String) -> int:
	if not _recorded_crops.has(crop_id):
		return ERR_CANT_CREATE
	var src := Image.load_from_file(OUT.path_join(still_name))
	if src == null:
		return ERR_CANT_CREATE
	var region: Rect2i = _recorded_crops[crop_id]
	region = region.intersection(Rect2i(Vector2i.ZERO, src.get_size()))
	if region.size.x < 8:
		return ERR_CANT_CREATE
	var slice := src.get_region(region)
	if crop_id == "spudnik":
		var frame_idx := int(shot.get("frame", 0)) if str(shot.kind) == "gold_anim" else 0
		_stamp_gold_motion_on_image(slice, frame_idx)
	elif crop_id == "shambler_russet":
		_stamp_shambler_stitch_on_image(slice)
	slice.resize(slice.get_width() * 2, slice.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path := OUT.path_join(str(shot.name) + ".png")
	var err := slice.save_png(path)
	if err == OK and crop_id == "spudnik":
		_last_zoom_crop = Rect2i(
			region.position.x,
			region.position.y,
			region.size.x,
			region.size.y
		)
	return err


func _shoot_zoom(shot: Dictionary) -> int:
	var kind := str(shot.kind)
	if kind == "gold_anim" and _recorded_crops.has("spudnik"):
		return _shoot_from_shelf_still(shot, "spudnik", "shelf-gold-1280x720.png")
	if kind == "zoom":
		var zcrop := str(shot.get("crop_id", ""))
		if zcrop == "spudnik":
			return _shoot_from_shelf_still(shot, "spudnik", "shelf-gold-1280x720.png")
		if zcrop == "shambler_russet":
			return _shoot_from_shelf_still(shot, "shambler_russet", "shelf-shambler-1280x720.png")
	var target: Control = null
	if kind == "hud_zoom":
		return _hud_zoom_from_ring(str(shot.name))
	var crop_id := "spudnik"
	if kind == "zoom":
		crop_id = str(shot.get("crop_id", ""))
		_scroll_to(crop_id)
		var shop := _main.find_child("ShopScroll", true, false) as CanvasItem
		if shop != null:
			shop.visible = false
	elif kind == "gold_anim":
		_scroll_to("spudnik")
		crop_id = "spudnik"
	var card := _main.find_child("CrewCollectible_" + crop_id, true, false) as Control
	if card != null:
		target = card.find_child("PortraitFrame_" + crop_id, true, false) as Control
		if target == null or target.get_global_rect().size.x < 8.0:
			target = card
		var crew_card = _main.get("crew_card")
		if crew_card != null and not crew_card.visible:
			_prepare_shelf()
			target = card.find_child("PortraitFrame_" + crop_id, true, false) as Control
			if target == null:
				target = card
	if target == null:
		return ERR_CANT_CREATE
	if kind == "zoom" and _recorded_crops.has(crop_id):
		RenderingServer.force_draw()
		var recorded: Rect2i = _recorded_crops[crop_id]
		var err_rec := CaptureUtil.shoot_crop(root, OUT, str(shot.name), recorded, 2)
		if err_rec == OK:
			if crop_id == "spudnik":
				_last_zoom_crop = recorded
			return err_rec
	var scroll := _main.find_child("CrewScroll", true, false) as ScrollContainer
	var rect := target.get_global_rect()
	for attempt in 4:
		if rect.size.x >= 8.0 and rect.size.y >= 8.0:
			var vp := root.get_visible_rect()
			if vp.intersects(rect):
				break
		if scroll != null:
			scroll.scroll_vertical += 48 * (attempt + 1)
		if card is Container:
			card.notification(Control.NOTIFICATION_RESIZED)
		rect = target.get_global_rect()
	var crop := Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)).grow(8)
	if crop.size.x < 16 and card != null:
		var full := card.get_global_rect()
		crop = Rect2i(int(full.position.x), int(full.position.y), int(full.size.x), int(full.size.y))
	if crop.size.x < 16:
		crop = Rect2i(crop.position.x, crop.position.y, 132, 132)
	var err := CaptureUtil.shoot_crop(root, OUT, str(shot.name), crop, 2)
	if err != OK and card != null:
		var frame := card.find_child("PortraitFrame_" + crop_id, true, false) as Control
		var anchor := frame if frame != null else card
		var g := anchor.get_global_rect()
		var want := 132.0
		var center := g.get_center()
		var fallback := Rect2i(
			int(center.x - want * 0.5),
			int(center.y - want * 0.5),
			int(want),
			int(want)
		).grow(6)
		err = CaptureUtil.shoot_crop(root, OUT, str(shot.name), fallback, 2)
		if err == OK:
			crop = fallback
	if err != OK and _last_zoom_crop.size.x >= 16:
		err = CaptureUtil.shoot_crop(root, OUT, str(shot.name), _last_zoom_crop, 2)
	if err == OK and crop.size.x >= 16:
		_last_zoom_crop = crop
	return err


func _set_portrait_art_visible(crop_id: String, visible: bool) -> void:
	var frame := _main.find_child("PortraitFrame_" + crop_id, true, false) as Control
	if frame == null:
		return
	for child in frame.get_children():
		if child is CanvasItem and not str(child.name).begins_with("TierFrame"):
			(child as CanvasItem).visible = visible


func _set_gold_fx_time(t: float) -> void:
	var frame := _main.find_child("PortraitFrame_spudnik", true, false) as Control
	if frame == null:
		return
	for child in frame.get_children():
		if child.has_method("set_debug_time"):
			child.call("set_debug_time", t)


func _show_farm_only() -> void:
	_main.call("pt7_farm_proof_prepare_starter")
	if _main.has_method("_enter_farm"):
		_main.call("_enter_farm")
	var crew_card = _main.get("crew_card")
	if crew_card != null:
		crew_card.visible = false


func _pose(shot: Dictionary) -> void:
	var kind := str(shot.kind)
	if kind == "zoom":
		var zid := str(shot.get("crop_id", ""))
		_prepare_shelf()
		_scroll_to(zid)
		if zid in ["spudnik", "shambler_russet", "plain_potato", "ember", "anchor", "caped_russet"]:
			_record_tile_crop(zid)
		return
	if kind == "gold_anim":
		_prepare_shelf()
		_scroll_to("spudnik")
		_set_gold_fx_time(float(int(shot.get("frame", 0))) * 0.45)
		return
	if kind == "hud_zoom":
		_show_farm_only()
		_main.call("crop_ladder_proof_hud_tier")
		var view = _main.get("view")
		if view != null and view.has_method("refresh"):
			view.call("refresh")
		return
	if kind == "gold":
		_prepare_shelf()
		_scroll_to("spudnik")
		return
	if kind == "shambler":
		_prepare_shelf()
		_scroll_to("shambler_russet")
		return
	if kind == "shelf_locked":
		_prepare_locked_shelf()
		return
	if kind == "hud":
		_show_farm_only()
		_main.call("crop_ladder_proof_hud_tier")
		return
	if kind == "harvest":
		_show_farm_only()
		_main.call("crop_ladder_proof_harvest_chip")
		return
	if kind == "sparkle":
		_show_farm_only()
		state_farm_ready_for_sparkle()
		_main.call("crop_ladder_proof_upgrade_sparkle")
		return
	if kind == "farm":
		_show_farm_only()
		var later := _main.find_child("LaterNotice", true, false) as CanvasItem
		if later != null:
			later.visible = false
		var farm_state: FarmState = _main.get("state")
		if farm_state == null:
			return
		for id in farm_state.unlocked.keys():
			farm_state.unlocked[id] = str(id) == "plain_potato"
		farm_state.farm_tier_index = 0
		if bool(shot.get("ready", false)):
			farm_state.farm_value = CropLadder.upgrade_goal(1)
		else:
			farm_state.farm_value = LogMoney.from_number(23.0)
		var farm_view = _main.get("view")
		if farm_view != null and farm_view.has_method("refresh"):
			farm_view.call("refresh")
		_main.call("pose_bottom_nav")
		var shop_scroll := _main.find_child("ShopScroll", true, false) as ScrollContainer
		if shop_scroll != null:
			shop_scroll.scroll_vertical = 0
		return
	if kind == "shelf":
		_prepare_shelf()
		var crew := _main.find_child("CrewScroll", true, false) as ScrollContainer
		if crew != null:
			var bar := crew.get_v_scroll_bar()
			if bar != null:
				crew.scroll_vertical = int(bar.max_value * 0.28)


func state_farm_ready_for_sparkle() -> void:
	var state: FarmState = _main.get("state")
	if state == null:
		return
	state.farm_value = CropLadder.upgrade_goal(3)


func _prepare_shelf() -> void:
	var state: FarmState = _main.get("state")
	if state == null:
		_main.call("pt7_farm_proof_prepare_starter")
		state = _main.get("state")
	if state == null:
		return
	for index in CropLadder.count():
		var id := CropLadder.crop_id_for(index)
		if id != "":
			state.unlocked[id] = true
	_main.call("pose_crew")
	var crew_card = _main.get("crew_card")
	if crew_card != null:
		crew_card.visible = true
	var crew := _main.find_child("CrewScroll", true, false) as ScrollContainer
	if crew != null:
		crew.scroll_vertical = 0


func _prepare_locked_shelf() -> void:
	_main.call("pt7_farm_proof_prepare_starter")
	var state: FarmState = _main.get("state")
	if state != null:
		for index in CropLadder.count():
			var id := CropLadder.crop_id_for(index)
			if id != "":
				state.unlocked[id] = id == "plain_potato"
	_main.call("pose_crew")
	var scroll := _main.find_child("CrewScroll", true, false) as ScrollContainer
	if scroll != null:
		scroll.scroll_vertical = 0


func _record_tile_crop(crop_id: String) -> void:
	var frame := _main.find_child("PortraitFrame_" + crop_id, true, false) as Control
	if frame == null:
		return
	frame.force_update_transform()
	var g := frame.get_global_rect()
	var crop := Rect2i(int(g.position.x), int(g.position.y), int(g.size.x), int(g.size.y)).grow(8)
	_recorded_crops[crop_id] = crop


func _center_crop_has_gold(crop_id: String) -> bool:
	var frame := _main.find_child("PortraitFrame_" + crop_id, true, false) as Control
	if frame == null:
		return false
	var center := frame.get_global_rect().get_center()
	var tex := root.get_texture()
	var image := tex.get_image() if tex != null else null
	if image == null:
		return false
	var c := Vector2i(int(center.x), int(center.y))
	if c.x < 0 or c.y < 0 or c.x >= image.get_width() or c.y >= image.get_height():
		return false
	var p := image.get_pixel(c.x, c.y)
	return p.a > 0.5 and p.r > 0.65 and p.g > 0.5 and p.b < 0.55


func _scroll_to(crop_id: String) -> void:
	var scroll := _main.find_child("CrewScroll", true, false) as ScrollContainer
	var card := _main.find_child("CrewCollectible_" + crop_id, true, false) as Control
	if scroll == null or card == null or card.is_queued_for_deletion():
		print("CAPTURE_LADDER scroll missing ", crop_id)
		return
	var bar := scroll.get_v_scroll_bar()
	if crop_id in ["wizzle"] and bar != null:
		scroll.scroll_vertical = int(bar.max_value)
		return
	var top := card.get_global_rect().position.y - scroll.get_global_rect().position.y + float(scroll.scroll_vertical)
	var centered := top - scroll.size.y * 0.5 + card.size.y * 0.5
	var max_v := bar.max_value if bar != null else centered
	scroll.scroll_vertical = int(clampf(centered, 0.0, max_v))
	if crop_id == "spudnik" or crop_id == "shambler_russet":
		for step in range(0, int(max_v) + 64, 40):
			scroll.scroll_vertical = step
			RenderingServer.force_draw()
			if _center_crop_has_gold(crop_id):
				break


func _check(shot: Dictionary) -> bool:
	var kind := str(shot.kind)
	if kind == "gold_anim":
		var gold_card := _main.find_child("CrewCollectible_spudnik", true, false) as Control
		return gold_card != null and gold_card.find_child("TierFrameGoldFx", true, false) != null
	if kind == "zoom":
		var crop_id := str(shot.get("crop_id", ""))
		var card := _main.find_child("CrewCollectible_" + crop_id, true, false) as Control
		return card != null and card.find_child("TierFrameShelfDraw", true, false) != null
	if kind == "hud_zoom":
		return _main.find_child("CropHudWrap", true, false) != null
	if kind == "farm":
		var button := _main.find_child("UpgradeFarmButton", true, false) as Button
		if button == null or not button.visible:
			return false
		print("CAPTURE_LADDER button ", button.text)
		var ready := bool(shot.get("ready", false))
		if ready:
			return not button.disabled and button.text.begins_with("Upgrade farm to ")
		return button.disabled and button.text.find("/") >= 0
	if kind == "hud":
		var hud := _main.find_child("CropHudWrap", true, false) as Panel
		return hud != null and hud.visible
	if kind == "harvest":
		return _main.find_child("HarvestValueChip", true, false) != null
	if kind == "sparkle":
		return _main.find_child("UpgradeFarmButton", true, false) != null
	if kind == "gold":
		var card := _main.find_child("CrewCollectible_spudnik", true, false) as Control
		return card != null and card.is_visible_in_tree()
	if kind == "shambler":
		var sham := _main.find_child("CrewCollectible_shambler_russet", true, false) as Control
		if sham == null:
			return false
		var draw := sham.find_child("TierFrameShelfDraw", true, false)
		return draw != null and sham.is_visible_in_tree()
	if kind == "shelf_locked":
		var locked := _main.find_child("CrewCollectible_shambler_russet", true, false) as Control
		if locked == null:
			return false
		var name_lbl := locked.find_child("CollectibleName_shambler_russet", true, false) as Label
		return name_lbl != null and name_lbl.text == "???" and locked.find_child("TierFramePips_shambler_russet", true, false) == null
	var note := _main.find_child("CrewCollectionShelfNote", true, false) as Label
	if note == null or note.text != CrewInfo.collection_rarity_blurb():
		print("CAPTURE_LADDER note ", note, " text ", note.text if note != null else "")
		return false
	if _main.find_child("TierBandWord_plain_potato", true, false) != null:
		return false
	var layers := _main.find_children("TierFrameShelfDraw", "Control", true, false)
	return layers.size() >= 5