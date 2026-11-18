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
		# A later frame at 1920 drops the shelf note, so the shelf shots stay at 1280.
		if size.x <= 1280:
			_plan.append({"size": size, "name": "shelf-bands-%s" % tag, "kind": "shelf"})
			_plan.append({"size": size, "name": "shelf-gold-%s" % tag, "kind": "gold"})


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
	if _phase == "shot" and _step >= 4:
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
	if str(shot.kind) == "gold":
		_scroll_to("spudnik")
		return
	_main.call("pt7_farm_proof_prepare_starter")
	var later := _main.find_child("LaterNotice", true, false) as CanvasItem
	if later != null:
		later.visible = false
	var state: FarmState = _main.get("state")
	if state == null:
		return
	var kind := str(shot.kind)
	if kind == "farm":
		state.farm_tier_index = 0
		state.farm_value = CropLadder.upgrade_goal(1)
		_main.call("pose_bottom_nav")
		var scroll := _main.find_child("ShopScroll", true, false) as ScrollContainer
		if scroll != null:
			scroll.scroll_vertical = 0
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
		return button.text.begins_with("Upgrade farm to ")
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
