extends SceneTree

const OUT := "/agent/repos/spudpocalypse/docs/proof/roles-v1"

var _main: Node
var _step := 0
var _phase := "boot"
var _index := 0
var _plan: Array = []
var _lineup_size := Vector2i(1280, 720)


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PROOF", "1")
	DirAccess.make_dir_recursive_absolute(OUT)
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var tag := "%dx%d" % [size.x, size.y]
		_plan.append({"size": size, "name": "collection-fresh-%s" % tag, "kind": "collection_fresh"})
		_plan.append({"size": size, "name": "collection-full-%s" % tag, "kind": "collection_full"})
		_plan.append({"size": size, "name": "collection-full-roles-%s" % tag, "kind": "collection_bottom"})
		_plan.append({"size": size, "name": "lab-fresh-%s" % tag, "kind": "lab_fresh"})
		_plan.append({"size": size, "name": "lab-full-%s" % tag, "kind": "lab_full"})
		_plan.append({"size": size, "name": "farm-fresh-%s" % tag, "kind": "farm_fresh"})
		_plan.append({"size": size, "name": "farm-roles-%s" % tag, "kind": "farm_roles"})
		if size.x == 1280:
			_plan.append({"size": size, "name": "found-specs-%s" % tag, "kind": "found"})
	_plan.append({"size": Vector2i.ZERO, "name": "lineup-ingame-scale", "kind": "lineup"})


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
		_apply_size(_plan[_index])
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
	if _phase == "shot" and _step == 6:
		var posed: Dictionary = _plan[_index]
		_clear_proof_roles()
		if str(posed.kind) == "farm_roles" or str(posed.kind) == "lab_full":
			_stand_roles(str(posed.kind))
		if str(posed.kind) == "collection_fresh" or str(posed.kind) == "collection_full":
			var scroll := _main.find_child("CrewScroll", true, false) as ScrollContainer
			if scroll != null:
				scroll.scroll_vertical = 0
		elif str(posed.kind) == "collection_bottom":
			_scroll_to("tempo")
		elif str(posed.kind).begins_with("lab"):
			var lab := _main.find_child("LabCard", true, false)
			if lab != null and lab.has_method("layout_lists"):
				lab.layout_lists()
			var lab_scroll := _main.find_child("LabScroll", true, false) as ScrollContainer
			if lab_scroll != null:
				lab_scroll.scroll_vertical = 0
		return false
	if _phase == "shot" and _step >= 14:
		var shot: Dictionary = _plan[_index]
		var err := CaptureUtil.shoot_png(root, OUT, str(shot.name))
		var image := root.get_texture().get_image() if root.get_texture() != null else null
		var got := image.get_size() if image != null else Vector2i.ZERO
		print("CAPTURE_ROLES ", shot.name, " err=", err, " px=", got)
		if err != OK:
			quit(1)
			return true
		if str(shot.kind) == "collection_bottom":
			_zoom_card("riff", str(shot.name))
			_zoom_card("tempo", str(shot.name))
		_index += 1
		if _index >= _plan.size():
			quit(0)
			return true
		var prev: Dictionary = _plan[_index - 1]
		var nxt: Dictionary = _plan[_index]
		_phase = "resize" if prev.size != nxt.size or str(nxt.kind) == "lineup" else "pose"
		_step = 0
		return false
	if _step > 8000:
		push_error("CAPTURE_ROLES stalled")
		quit(1)
		return true
	return false


func _apply_size(shot: Dictionary) -> void:
	var kind := str(shot.kind)
	if kind == "lineup":
		var scale := RoleRoster.body_scale()
		var slot := int(ceil(200.0 * scale)) + 36
		_lineup_size = Vector2i(64 + slot * (1 + RoleRoster.ids().size()), 720)
		shot.size = _lineup_size
		print("CAPTURE_ROLES body_scale ", scale, " window ", _lineup_size)
	var size: Vector2i = shot.size
	root.size = size
	DisplayServer.window_set_size(size)
	if _main.has_method("apply_window_size") and kind != "lineup":
		_main.call("apply_window_size", size)
	if kind == "lineup":
		_main.visible = false


func _pose(shot: Dictionary) -> void:
	_clear_proof_roles()
	_hide_away()
	var later := _main.find_child("LaterNotice", true, false) as CanvasItem
	if later != null:
		later.visible = false
	var kind := str(shot.kind)
	if kind == "lineup":
		_draw_lineup()
		return
	_main.visible = true
	match kind:
		"collection_fresh":
			_fresh()
			_main.call("pose_crew")
		"collection_full":
			_full()
			_main.call("pose_crew")
			_scroll_to("plain_potato")
		"collection_bottom":
			_full()
			_main.call("pose_crew")
			_scroll_to("tempo")
		"lab_fresh":
			_fresh()
			_arm_lab()
			_main.call("pose_lab")
		"lab_full":
			_full()
			_arm_lab()
			_main.call("pose_lab")
		"farm_fresh":
			_fresh()
			_main.call("pose_bottom_nav")
		"farm_roles":
			_several()
			_main.call("pose_bottom_nav")
		"found":
			_fresh()
			_find_specs()
	_hide_away()


func _fresh() -> void:
	_main.call("pt7_farm_proof_prepare_starter")


func _full() -> void:
	_fresh()
	var state: FarmState = _main.get("state")
	if state == null:
		return
	for role_id in RoleRoster.ids():
		state.unlocked[role_id] = true


func _several() -> void:
	_fresh()
	var state: FarmState = _main.get("state")
	if state == null:
		return
	for role_id in ["riff", "tempo", "diggs", "ember", "doc", "anchor"]:
		state.unlocked[role_id] = true


func _clear_proof_roles() -> void:
	if _main == null:
		return
	var old := _main.find_child("ProofRoles", true, false)
	if old != null:
		old.free()


func _stand_roles(kind: String) -> void:
	if kind == "lab_full":
		_stand_lab_roles()
		return
	var view := _main.find_child("FarmView", true, false) as Control
	if view == null or view.size.x < 100.0:
		return
	var ids: Array[String] = ["riff", "tempo", "diggs", "doc", "anchor", "ember"]
	var shop := _main.find_child("ShopPanel", true, false) as Control
	var right := view.size.x - 420.0
	if shop != null and shop.position.x > 200.0:
		right = shop.position.x - 24.0
	_place_role_row(view, ids, 36.0, right, view.size.y - 148.0, 90)


func _stand_lab_roles() -> void:
	var lab := _main.find_child("LabCard", true, false) as Control
	var header := _main.find_child("LabHeader", true, false) as Control
	if lab == null or header == null or header.get_parent() == null:
		return
	var card := header.get_parent().get_parent() as Control
	if card == null:
		return
	var margin := card.position.x
	var ids: Array[String] = ["riff", "tempo", "diggs"]
	var width := minf(168.0, margin - 24.0)
	if width < 72.0:
		return
	var holder := Control.new()
	holder.name = "ProofRoles"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.z_index = 4
	lab.add_child(holder)
	var top := card.position.y + 24.0
	for i in ids.size():
		var sprite := _role_sprite(ids[i], width)
		sprite.position = Vector2((margin - width) * 0.5, top + float(i) * (width + 8.0))
		holder.add_child(sprite)


func _place_role_row(parent: Control, ids: Array[String], left: float, right: float, feet: float, layer: int) -> void:
	if right - left < 80.0:
		right = left + 80.0
	var holder := Control.new()
	holder.name = "ProofRoles"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.z_index = layer
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(holder)
	var slot := (right - left) / float(ids.size())
	var body := minf(slot - 8.0, 150.0)
	var width := body * RoleRoster.body_scale()
	for i in ids.size():
		var sprite := _role_sprite(ids[i], width)
		var cx := left + slot * (float(i) + 0.5)
		sprite.position = Vector2(cx - width * 0.5, feet - width)
		holder.add_child(sprite)


func _role_sprite(role_id: String, width: float) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_SCALE
	var atlas := AtlasTexture.new()
	atlas.atlas = load(RoleRoster.strip_path(role_id, "idle")) as Texture2D
	atlas.region = Rect2(0, 0, 256, 256)
	sprite.texture = atlas
	sprite.size = Vector2(width, width)
	return sprite


func _find_specs() -> void:
	var state: FarmState = _main.get("state")
	var catalog: Catalog = _main.get("catalog")
	if state == null or catalog == null or state.plots.is_empty():
		return
	state.plots[0].elapsed = Farm.grow_duration(catalog, state, "plain_potato")
	_main.call("_on_collect", 0)
	if _main.has_method("_present_finds"):
		_main.call("_present_finds")


func _arm_lab() -> void:
	var state: FarmState = _main.get("state")
	if state == null:
		return
	state.rebirths = 1
	state.brains = 900.0
	state.coins = 900.0
	var view := _main.find_child("FarmView", true, false)
	if view != null and view.has_method("refresh"):
		view.refresh()


func _hide_away() -> void:
	var away := _main.find_child("AwayPopup", true, false) as CanvasItem
	if away != null:
		away.visible = false


func _scroll_to(crop_id: String) -> void:
	var scroll := _main.find_child("CrewScroll", true, false) as ScrollContainer
	var card := _main.find_child("CrewCollectible_" + crop_id, true, false) as Control
	if scroll == null or card == null:
		return
	var top := card.get_global_rect().position.y - scroll.get_global_rect().position.y + float(scroll.scroll_vertical)
	scroll.scroll_vertical = int(maxf(0.0, top - 8.0))


func _zoom_card(crop_id: String, shot_name: String) -> void:
	var card := _main.find_child("CrewCollectible_" + crop_id, true, false) as Control
	var tex := root.get_texture()
	if card == null or tex == null or tex.get_image() == null:
		print("CAPTURE_ROLES zoom missing ", crop_id)
		return
	var image := tex.get_image()
	var rect := card.get_global_rect()
	var vis := root.get_visible_rect().size
	var scale := Vector2.ONE
	if vis.x > 1.0 and vis.y > 1.0:
		scale = Vector2(float(root.size.x) / vis.x, float(root.size.y) / vis.y)
	var cropped_rect := Rect2i(Vector2i(rect.position * scale), Vector2i(rect.size * scale))
	cropped_rect = cropped_rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if cropped_rect.size.x < 8 or cropped_rect.size.y < 8:
		print("CAPTURE_ROLES zoom empty ", crop_id, " ", cropped_rect)
		return
	var crop := image.get_region(cropped_rect)
	crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path := OUT.path_join("%s-%s-2x.png" % [crop_id, shot_name])
	var err := crop.save_png(path)
	print("CAPTURE_ROLES zoom ", crop_id, " err=", err, " px=", crop.get_size())


func _draw_lineup() -> void:
	var old := root.get_node_or_null("RoleLineup")
	if old != null:
		old.free()
	var layer := CanvasLayer.new()
	layer.name = "RoleLineup"
	layer.layer = 20
	root.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color("24180f")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bg)
	var scale := RoleRoster.body_scale()
	var layout := 200.0
	var slot := layout * scale + 36.0
	var feet := float(_lineup_size.y) * 0.78
	var ground := ColorRect.new()
	ground.color = Color("c4843a")
	ground.position = Vector2(0, feet)
	ground.size = Vector2(_lineup_size.x, 2)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ground)
	var ids: Array[String] = ["plain_potato"]
	for role_id in RoleRoster.ids():
		ids.append(role_id)
	var x := 32.0
	for id in ids:
		var sprite := Sprite2D.new()
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if id == "plain_potato":
			var tex := load(RoleRoster.POTATO_SPRITE) as Texture2D
			sprite.texture = tex
			var width := float(tex.get_width())
			var height := float(tex.get_height())
			var s := layout / width
			sprite.scale = Vector2(s, s)
			sprite.position = Vector2(x + slot * 0.5, feet - height * s * 0.5)
		else:
			var atlas := AtlasTexture.new()
			atlas.atlas = load(RoleRoster.strip_path(id, "idle")) as Texture2D
			atlas.region = Rect2(0, 0, 256, 256)
			sprite.texture = atlas
			var s := (layout / 256.0) * scale
			sprite.scale = Vector2(s, s)
			sprite.position = Vector2(x + slot * 0.5, feet - 128.0 * s)
		layer.add_child(sprite)
		var label := Label.new()
		label.text = "Potato" if id == "plain_potato" else id
		label.position = Vector2(x, feet + 12.0)
		label.size = Vector2(slot - 8.0, 28.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color("f0e2c8"))
		label.add_theme_font_size_override("font_size", 14)
		layer.add_child(label)
		x += slot
