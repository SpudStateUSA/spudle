extends SceneTree

const OUT := "docs/proof/crop-ladder"
const CropLadderProof = preload("res://scripts/tools/crop_ladder_proof.gd")

const GOLD_ANIM_TIMES := [0.0, 0.35, 0.7, 1.05, 1.4, 1.75, 2.1, 2.45]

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
var _gold_still_hash := ""


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PROOF", "1")
	OS.set_environment("SPUD_PROOF_SEED", "crop_ladder_4242")
	seed(4242)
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
				wait_steps = 48
			"gold", "shambler":
				wait_steps = 28
			"gold_anim":
				wait_steps = 32 + int(shot.get("frame", 0)) * 6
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
		if kind == "gold_anim":
			err = CaptureUtil.shoot_png(root, OUT, str(shot.name))
		elif kind == "zoom" or kind == "hud_zoom":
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
		if kind == "gold_anim" and (got.x < 1280 or got.y < 720):
			quit(1)
			return true
		if kind != "zoom" and kind != "hud_zoom" and kind != "gold_anim" and (got.x < 1280 or got.y < 720):
			quit(1)
			return true
		if kind == "gold":
			_gold_still_hash = _file_sha256(OUT.path_join(str(shot.name) + ".png"))
		elif kind == "shambler":
			var sham_hash := _file_sha256(OUT.path_join(str(shot.name) + ".png"))
			if _gold_still_hash != "" and sham_hash == _gold_still_hash:
				push_error("CAPTURE_LADDER shelf-gold and shelf-shambler stills identical")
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


func _shoot_spudnik_tile_zoom(name: String) -> int:
	_prepare_shelf()
	_scroll_to("spudnik", true, true)
	for _i in 12:
		RenderingServer.force_draw()
	var crew_card = _main.get("crew_card")
	var card := crew_card.find_child(CropLadderProof.SPUDNIK_CARD_NODE, true, false) as Control if crew_card != null else null
	if card == null:
		card = _main.find_child(CropLadderProof.SPUDNIK_CARD_NODE, true, false) as Control
	if card == null or not card.is_visible_in_tree():
		push_error("CAPTURE_LADDER spudnik card not visible")
		return ERR_CANT_CREATE
	var tile := card.find_child(CropLadderProof.SPUDNIK_TILE_NODE, true, false) as Control
	if tile == null:
		push_error("CAPTURE_LADDER spudnik portrait frame missing")
		return ERR_CANT_CREATE
	var canvas := CropLadderProof.control_canvas_rect(tile, 4.0)
	if canvas.position.y < 200.0:
		push_error("CAPTURE_LADDER spudnik tile rect too high (header) %s" % str(canvas))
		return ERR_CANT_CREATE
	var cap := {
		"path": tile.get_path(),
		"canvas_rect": canvas,
		"fb_rect": CropLadderProof.canvas_rect_to_framebuffer(root, canvas),
	}
	var crop: Rect2i = cap["fb_rect"]
	var out_side := crop.size.x * 2
	if out_side < CropLadderProof.GOLD_ZOOM_MIN_SIDE or crop.size.y * 2 < CropLadderProof.GOLD_ZOOM_MIN_SIDE:
		push_error("CAPTURE_LADDER spudnik tile crop too small %s" % str(crop.size))
		return ERR_CANT_CREATE
	var err := CaptureUtil.shoot_crop(root, OUT, name, crop, 2)
	if err != OK:
		return err
	var out_path := OUT.path_join(name + ".png")
	var saved := Image.load_from_file(out_path)
	if not CropLadderProof.gold_zoom_matches_capture_rect(saved, crop, 2):
		push_error("CAPTURE_LADDER gold zoom crop size mismatches tile rect")
		return ERR_CANT_CREATE
	if not CropLadderProof.gold_zoom_tile_ok(saved):
		var m := CropLadderProof.gold_zoom_metrics(saved)
		var b := CropLadderProof.gold_border_metrics(saved)
		push_error(
			"CAPTURE_LADDER gold zoom failed tile guards %s hits=%s frac=%s border=%s canvas=%s fb=%s"
			% [
				str(m.get("width", 0)),
				str(m.get("gold_hits", 0)),
				str(m.get("gold_frac", 0.0)),
				str(b.get("gold_frac", 0.0)),
				str(cap.get("canvas_rect", Rect2())),
				str(crop),
			]
		)
		return ERR_CANT_CREATE
	CropLadderProof.log_gold_zoom_capture(out_path, cap["path"], cap["canvas_rect"], crop)
	return OK


func _shoot_zoom(shot: Dictionary) -> int:
	var kind := str(shot.kind)
	if kind == "hud_zoom":
		return _hud_zoom_from_ring(str(shot.name))
	var crop_id := "spudnik"
	if kind == "zoom":
		crop_id = str(shot.get("crop_id", ""))
		if crop_id == "spudnik":
			return _shoot_spudnik_tile_zoom(str(shot.name))
		var shop := _main.find_child("ShopScroll", true, false) as CanvasItem
		if shop != null:
			shop.visible = false
	elif kind == "gold_anim":
		crop_id = "spudnik"
		var frame_i := clampi(int(shot.get("frame", 0)), 0, GOLD_ANIM_TIMES.size() - 1)
		var anim_t: float = GOLD_ANIM_TIMES[frame_i]
		OS.set_environment("SPUD_GOLD_FRAME", str(anim_t / 0.45))
		_set_gold_fx_time(anim_t)
		RenderingServer.force_draw()
	elif kind == "zoom" and str(shot.get("crop_id", "")) == "spudnik":
		OS.set_environment("SPUD_GOLD_FRAME", "0")
		_set_gold_fx_time(0.0)
		RenderingServer.force_draw()
	var rescroll := kind != "gold_anim"
	var gold_motion := kind == "gold_anim"
	var crop := _live_portrait_crop(crop_id, rescroll, gold_motion)
	if crop.size.x < 8:
		return ERR_CANT_CREATE
	return CaptureUtil.shoot_crop(root, OUT, str(shot.name), crop, 2)


func _framebuffer_rect(canvas: Rect2) -> Rect2i:
	var vp := root.get_visible_rect()
	var on_screen := canvas.intersection(vp)
	if on_screen.size.x < 4.0 or on_screen.size.y < 4.0:
		return Rect2i()
	var tex_size: Vector2i = root.get_texture().get_size() if root.get_texture() != null else Vector2i.ZERO
	if tex_size.x < 8:
		return Rect2i()
	var vis := vp.size
	var scale := Vector2.ONE
	if vis.x > 1.0 and vis.y > 1.0:
		scale = Vector2(float(tex_size.x) / vis.x, float(tex_size.y) / vis.y)
	var pos := on_screen.position
	if vp.position.x != 0.0 or vp.position.y != 0.0:
		pos -= vp.position
	return Rect2i(
		int(pos.x * scale.x),
		int(pos.y * scale.y),
		maxi(8, int(on_screen.size.x * scale.x)),
		maxi(8, int(on_screen.size.y * scale.y))
	).grow(maxi(4, int(8.0 * scale.x)))


func _portrait_canvas_rect(card: Control, crop_id: String) -> Rect2:
	var frame := card.find_child("PortraitFrame_" + crop_id, true, false) as Control
	if frame != null:
		frame.force_update_transform()
		var g := frame.get_global_rect()
		if g.size.x >= 8.0 and g.size.y >= 8.0:
			return g
	var card_g := card.get_global_rect()
	return Rect2(card_g.position, Vector2(132.0, 132.0))


func _live_portrait_crop(crop_id: String, rescroll: bool = true, gold_motion: bool = false) -> Rect2i:
	var card := _main.find_child("CrewCollectible_" + crop_id, true, false) as Control
	if card == null:
		return Rect2i()
	var passes := 1 if not rescroll else 2
	for nudge_pass in passes:
		if rescroll:
			_scroll_to(crop_id, nudge_pass == 0)
		card.force_update_transform()
		RenderingServer.force_draw()
		var rect: Rect2
		if crop_id == "spudnik" and not gold_motion:
			var frame := card.find_child("PortraitFrame_" + crop_id, true, false) as Control
			if frame != null:
				frame.force_update_transform()
				rect = frame.get_global_rect()
			else:
				rect = _portrait_canvas_rect(card, crop_id)
		elif gold_motion:
			var motion := card.find_child("TierFrameGoldFx", true, false) as Control
			if motion == null:
				motion = card.find_child("TierFrameShelfDraw", true, false) as Control
			if motion != null:
				motion.force_update_transform()
				rect = motion.get_global_rect()
			else:
				rect = _portrait_canvas_rect(card, crop_id)
		else:
			rect = _portrait_canvas_rect(card, crop_id)
		var margin := 8.0 if gold_motion else 4.0
		var min_crop := 64 if crop_id == "spudnik" and not gold_motion else 8
		var crop := _framebuffer_rect(rect.grow(margin))
		if crop.size.x >= min_crop and crop.size.y >= min_crop:
			return crop
		var center := rect.get_center()
		if center == Vector2.ZERO:
			center = _portrait_canvas_rect(card, crop_id).get_center()
		crop = _framebuffer_rect(Rect2(center - Vector2(70, 70), Vector2(140, 140)))
		if crop.size.x >= min_crop and crop.size.y >= min_crop:
			return crop
	return Rect2i()


func _set_portrait_art_visible(crop_id: String, visible: bool) -> void:
	var frame := _main.find_child("PortraitFrame_" + crop_id, true, false) as Control
	if frame == null:
		return
	for child in frame.get_children():
		if child is CanvasItem and not str(child.name).begins_with("TierFrame"):
			(child as CanvasItem).visible = visible


func _set_gold_fx_time(t: float) -> void:
	OS.set_environment("SPUD_GOLD_FRAME", str(t / 0.45))
	for fx in _main.find_children("TierFrameGoldFx", "Control", true, false):
		if fx.has_method("set_debug_time"):
			fx.call("set_debug_time", t)
	for draw in _main.find_children("TierFrameShelfDraw", "Control", true, false):
		var shelf := draw as TierFrameShelfDraw
		if shelf != null and shelf.crop_id == "spudnik" and draw.has_method("set_debug_time"):
			draw.call("set_debug_time", t)
	RenderingServer.force_draw()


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
		_prepare_shelf()
		_scroll_to(str(shot.get("crop_id", "")))
		return
	if kind == "gold_anim":
		_prepare_shelf()
		_scroll_to("spudnik")
		var fi := clampi(int(shot.get("frame", 0)), 0, GOLD_ANIM_TIMES.size() - 1)
		var anim_t: float = GOLD_ANIM_TIMES[fi]
		OS.set_environment("SPUD_GOLD_FRAME", str(anim_t / 0.45))
		_set_gold_fx_time(anim_t)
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
		_scroll_to("spudnik", true, true)
		return
	if kind == "shambler":
		_prepare_shelf()
		_scroll_to("shambler_russet", true, true)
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
	var later := _main.find_child("LaterNotice", true, false) as CanvasItem
	if later != null:
		later.visible = false
	var confirm := _main.find_child("ConfirmSpend", true, false) as CanvasItem
	if confirm != null:
		confirm.visible = false
	var crew_card = _main.get("crew_card")
	if crew_card != null:
		crew_card.visible = true
	var crew_card_ref = _main.get("crew_card")
	if crew_card_ref != null and crew_card_ref.has_method("layout_collection"):
		crew_card_ref.layout_collection()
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


func _file_sha256(path: String) -> String:
	return AppIcon.sha256_file(path)


func _scroll_to(crop_id: String, nudge_up: bool = true, still: bool = false) -> void:
	var scroll := _main.find_child("CrewScroll", true, false) as ScrollContainer
	var card := _main.find_child("CrewCollectible_" + crop_id, true, false) as Control
	if scroll == null or card == null or card.is_queued_for_deletion():
		print("CAPTURE_LADDER scroll missing ", crop_id)
		return
	var bar := scroll.get_v_scroll_bar()
	if crop_id in ["spudnik", "shambler_russet"]:
		scroll.scroll_vertical = 0
		card.force_update_transform()
		RenderingServer.force_draw()
		var frame := card.find_child("PortraitFrame_" + crop_id, true, false) as Control
		var target := frame if frame != null else card
		scroll.ensure_control_visible(target)
		if still and bar != null:
			var inner_y := target.position.y
			if frame != null:
				inner_y = frame.position.y + card.position.y
			var center := inner_y + target.size.y * 0.5
			scroll.scroll_vertical = int(
				clampf(center - scroll.size.y * 0.38, 0.0, bar.max_value)
			)
		elif not still:
			scroll.scroll_vertical = int(maxi(0.0, card.position.y - 8.0))
			scroll.ensure_control_visible(target)
	else:
		scroll.ensure_control_visible(card)
		if nudge_up:
			var ladder_idx := CropLadder.index_of(crop_id)
			var nudge := 80 if ladder_idx >= 10 else (40 if ladder_idx >= 5 else 16)
			scroll.scroll_vertical = maxi(0, scroll.scroll_vertical - nudge)
	card.force_update_transform()
	RenderingServer.force_draw()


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
		var card := _main.find_child(CropLadderProof.SPUDNIK_CARD_NODE, true, false) as Control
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
		var goal_lbl := locked.find_child("ShelfGoal_shambler_russet", true, false) as Label
		return (
			name_lbl != null
			and name_lbl.text == "???"
			and locked.find_child("TierFramePips_shambler_russet", true, false) == null
			and goal_lbl != null
			and goal_lbl.visible
			and goal_lbl.text.begins_with("Unlocks at ")
		)
	var note := _main.find_child("CrewCollectionShelfNote", true, false) as Label
	if note == null or note.text != CrewInfo.collection_rarity_blurb():
		print("CAPTURE_LADDER note ", note, " text ", note.text if note != null else "")
		return false
	if _main.find_child("TierBandWord_plain_potato", true, false) != null:
		return false
	var layers := _main.find_children("TierFrameShelfDraw", "Control", true, false)
	return layers.size() >= 5