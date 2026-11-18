extends SceneTree

const OUT := "/agent/repos/spudpocalypse/docs/proof/crop-ladder"

const ZOOM_TILES := {
	"grey": "plain_potato",
	"green": "ember",
	"blue": "anchor",
	"purple": "caped_russet",
	"gold": "spudnik",
}

var _main: Node
var _step := 0
var _phase := "boot"
var _index := 0
var _plan: Array = []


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
		var wait_steps := 30 if kind_wait == "zoom" or kind_wait == "hud_zoom" else 10
		if _step < wait_steps:
			return false
		if not _check(shot):
			push_error("CAPTURE_LADDER missing pose " + str(shot.name))
			quit(1)
			return true
		var err := OK
		var kind := str(shot.kind)
		if kind == "zoom" or kind == "hud_zoom":
			err = _shoot_zoom(shot)
		else:
			err = CaptureUtil.shoot_png(root, OUT, str(shot.name))
		var image := root.get_texture().get_image() if root.get_texture() != null else null
		var got := image.get_size() if image != null else Vector2i.ZERO
		print("CAPTURE_LADDER ", shot.name, " err=", err, " px=", got)
		if err != OK:
			quit(1)
			return true
		if kind != "zoom" and kind != "hud_zoom" and (got.x < 1280 or got.y < 720):
			quit(1)
			return true
		_index += 1
		if _index >= _plan.size():
			quit(0)
			return true
		_phase = "resize"
		_step = 0
		return false
	if _step > 8000:
		push_error("CAPTURE_LADDER stalled")
		quit(1)
		return true
	return false


func _hud_zoom_from_ring(name: String) -> int:
	var path := OUT.path_join("hud-ring-1280x720.png")
	var ring := Image.load_from_file(path)
	if ring == null:
		return ERR_CANT_OPEN
	var region := Rect2i(1004, 64, 52, 52)
	var slice := ring.get_region(region)
	slice.resize(region.size.x * 2, region.size.y * 2, Image.INTERPOLATE_NEAREST)
	return slice.save_png(OUT.path_join(name + ".png"))


func _shoot_zoom(shot: Dictionary) -> int:
	var kind := str(shot.kind)
	var target: Control = null
	if kind == "hud_zoom":
		return _hud_zoom_from_ring(str(shot.name))
	else:
		var crop_id := str(shot.get("crop_id", ""))
		_scroll_to(crop_id)
		var card := _main.find_child("CrewCollectible_" + crop_id, true, false) as Control
		if card != null:
			target = card.find_child("PortraitFrame_" + crop_id, true, false) as Control
			if target == null:
				target = card
	if target == null:
		return ERR_CANT_CREATE
	var rect := target.get_global_rect()
	if rect.size.x < 8.0:
		var scroll := _main.find_child("CrewScroll", true, false) as ScrollContainer
		if scroll != null:
			scroll.scroll_vertical += 40
		rect = target.get_global_rect()
	var crop := Rect2i(int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)).grow(6)
	if crop.size.x < 16:
		crop = Rect2i(crop.position.x, crop.position.y, 48, 48)
	return CaptureUtil.shoot_crop(root, OUT, str(shot.name), crop, 2)


func _pose(shot: Dictionary) -> void:
	var kind := str(shot.kind)
	if kind == "zoom":
		_scroll_to(str(shot.get("crop_id", "")))
		return
	if kind == "hud_zoom":
		_main.call("pt7_farm_proof_prepare_starter")
		if _main.has_method("_enter_farm"):
			_main.call("_enter_farm")
		var crew_card = _main.get("crew_card")
		if crew_card != null:
			crew_card.visible = false
		_main.call("crop_ladder_proof_hud_tier")
		var view = _main.get("view")
		if view != null and view.has_method("refresh"):
			view.call("refresh")
		return
	if kind == "gold":
		_scroll_to("spudnik")
		return
	if kind == "shambler":
		_prepare_shelf()
		_scroll_to("shambler_russet")
		var scroll := _main.find_child("CrewScroll", true, false) as ScrollContainer
		if scroll != null:
			var bar := scroll.get_v_scroll_bar()
			if bar != null:
				scroll.scroll_vertical = int(bar.max_value)
		return
	if kind == "hud":
		_main.call("pt7_farm_proof_prepare_starter")
		_main.call("crop_ladder_proof_hud_tier")
		return
	if kind == "harvest":
		_main.call("pt7_farm_proof_prepare_starter")
		_main.call("crop_ladder_proof_harvest_chip")
		return
	if kind == "sparkle":
		_main.call("pt7_farm_proof_prepare_starter")
		state_farm_ready_for_sparkle()
		_main.call("crop_ladder_proof_upgrade_sparkle")
		return
	_main.call("pt7_farm_proof_prepare_starter")
	var later := _main.find_child("LaterNotice", true, false) as CanvasItem
	if later != null:
		later.visible = false
	var state: FarmState = _main.get("state")
	if state == null:
		return
	if kind == "farm":
		state.farm_tier_index = 0
		if bool(shot.get("ready", false)):
			state.farm_value = CropLadder.upgrade_goal(1)
		else:
			state.farm_value = LogMoney.from_number(23.0)
		var view = _main.get("view")
		if view != null and view.has_method("refresh"):
			view.call("refresh")
		_main.call("pose_bottom_nav")
		var scroll := _main.find_child("ShopScroll", true, false) as ScrollContainer
		if scroll != null:
			scroll.scroll_vertical = 0
		return
	_prepare_shelf()
	if kind == "shelf":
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
		return
	for index in CropLadder.count():
		var id := CropLadder.crop_id_for(index)
		if id != "":
			state.unlocked[id] = true
	_main.call("pose_crew")
	var crew := _main.find_child("CrewScroll", true, false) as ScrollContainer
	if crew != null:
		crew.scroll_vertical = 0


func _scroll_to(crop_id: String) -> void:
	_prepare_shelf()
	var scroll := _main.find_child("CrewScroll", true, false) as ScrollContainer
	var card := _main.find_child("CrewCollectible_" + crop_id, true, false) as Control
	if scroll == null or card == null or card.is_queued_for_deletion():
		print("CAPTURE_LADDER scroll missing ", crop_id)
		return
	var top := card.get_global_rect().position.y - scroll.get_global_rect().position.y + float(scroll.scroll_vertical)
	var centered := top - scroll.size.y * 0.35 + card.size.y * 0.5
	scroll.scroll_vertical = int(maxf(0.0, centered))


func _check(shot: Dictionary) -> bool:
	var kind := str(shot.kind)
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
	var note := _main.find_child("CrewCollectionShelfNote", true, false) as Label
	if note == null or note.text != CrewInfo.collection_rarity_blurb():
		print("CAPTURE_LADDER note ", note, " text ", note.text if note != null else "")
		return false
	if _main.find_child("TierBandWord_plain_potato", true, false) != null:
		return false
	var layers := _main.find_children("TierFrameShelfDraw", "Control", true, false)
	return layers.size() >= 5