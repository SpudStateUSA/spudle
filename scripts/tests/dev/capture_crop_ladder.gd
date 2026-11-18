extends SceneTree

const OUT := "/agent/repos/spudpocalypse/docs/proof/crop-ladder"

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
		_plan.append({"size": size, "name": "farm-upgrade-%s" % tag, "kind": "farm"})
		if size.x <= 1280:
			_plan.append({"size": size, "name": "shelf-bands-%s" % tag, "kind": "shelf"})
			_plan.append({"size": size, "name": "shelf-gold-%s" % tag, "kind": "gold"})
			_plan.append({"size": size, "name": "shelf-shambler-%s" % tag, "kind": "shambler"})
			_plan.append({"size": size, "name": "hud-ring-%s" % tag, "kind": "hud"})
			_plan.append({"size": size, "name": "harvest-chip-%s" % tag, "kind": "harvest"})
			_plan.append({"size": size, "name": "upgrade-sparkle-%s" % tag, "kind": "sparkle"})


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
	if _phase == "shot" and _step >= 10:
		var shot: Dictionary = _plan[_index]
		if not _check(str(shot.kind)):
			push_error("CAPTURE_LADDER missing pose " + str(shot.name))
			quit(1)
			return true
		var err := CaptureUtil.shoot_png(root, OUT, str(shot.name))
		var image := root.get_texture().get_image() if root.get_texture() != null else null
		var got := image.get_size() if image != null else Vector2i.ZERO
		print("CAPTURE_LADDER ", shot.name, " err=", err, " px=", got)
		if err != OK or got.x < 1280 or got.y < 720:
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


func _pose(shot: Dictionary) -> void:
	var kind := str(shot.kind)
	if kind == "gold":
		_scroll_to("spudnik")
		return
	if kind == "shambler":
		_prepare_shelf()
		_scroll_to("shambler_russet")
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
		state.farm_value = CropLadder.upgrade_goal(1)
		_main.call("pose_bottom_nav")
		var scroll := _main.find_child("ShopScroll", true, false) as ScrollContainer
		if scroll != null:
			scroll.scroll_vertical = 0
		return
	_prepare_shelf()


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
	scroll.scroll_vertical = int(maxf(0.0, top - 8.0))


func _check(kind: String) -> bool:
	if kind == "farm":
		var button := _main.find_child("UpgradeFarmButton", true, false) as Button
		if button == null or not button.visible:
			return false
		print("CAPTURE_LADDER button ", button.text)
		return button.text.begins_with("Upgrade farm to ") and button.text.find("5×") >= 0
	if kind == "hud":
		var hud := _main.find_child("CropHudWrap", true, false) as Panel
		return hud != null and hud.visible
	if kind == "harvest":
		return _main.find_child("HarvestValueChip", true, false) != null
	if kind == "sparkle":
		var portrait := _main.find_child("UpgradeFarmPortrait", true, false)
		if portrait == null:
			return false
		for child in portrait.get_children():
			if str(child.name).begins_with("BandCrossSparkle"):
				return true
		return _main.find_child("UpgradeFarmButton", true, false) != null
	if kind == "gold":
		var card := _main.find_child("CrewCollectible_spudnik", true, false) as Control
		return card != null and card.is_visible_in_tree()
	if kind == "shambler":
		var sham := _main.find_child("CrewCollectible_shambler_russet", true, false) as Control
		var stitched := _main.find_child("TierFrameStitched", true, false)
		return sham != null and stitched != null and sham.is_visible_in_tree()
	var note := _main.find_child("CrewCollectionShelfNote", true, false) as Label
	if note == null or note.text != "Color marks the ladder tier.":
		print("CAPTURE_LADDER note ", note, " text ", note.text if note != null else "")
		return false
	var words: Array[String] = []
	for node in _main.find_children("TierBandWord_*", "Label", true, false):
		var label := node as Label
		if label != null and label.text != "":
			words.append(label.text)
	print("CAPTURE_LADDER bands ", words)
	return words.has("Grey") and words.has("Green") and words.has("Blue") and words.has("Purple") and words.has("Gold")