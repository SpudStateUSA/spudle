extends RefCounted
class_name RosterPortrait

const SILHOUETTE_PATH := "res://assets/placeholders/potato_roster_silhouette.png"
const CONVENTION := "res://assets/placeholders/potato_%s.png"


static func resolve(catalog: Catalog, crop_id: String) -> Dictionary:
	var id := str(crop_id)
	var name := id
	var path := SILHOUETTE_PATH
	if catalog != null:
		name = catalog.roster_name(id)
	if catalog != null and catalog.crops.has(id):
		var crop: Dictionary = catalog.crops[id]
		var explicit := str(crop.get("portrait", ""))
		if explicit != "" and ResourceLoader.exists(explicit):
			path = explicit
		else:
			var guessed := CONVENTION % id
			if ResourceLoader.exists(guessed):
				path = guessed
			elif ResourceLoader.exists(SILHOUETTE_PATH):
				path = SILHOUETTE_PATH
	return {
		"id": id,
		"name": name,
		"portrait_path": path,
		"uses_placeholder": path == SILHOUETTE_PATH,
	}


const FILL_OF_FRAME := 0.70
const FRAME_PX := 96


static func content_fraction(tex: Texture2D) -> float:
	if tex == null:
		return 0.0
	var image := tex.get_image()
	if image == null:
		return 0.0
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a < 0.15:
				continue
			min_x = mini(min_x, x)
			min_y = mini(min_y, y)
			max_x = maxi(max_x, x)
			max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return 0.0
	var span := float(maxi(max_x - min_x + 1, max_y - min_y + 1))
	return span / float(maxi(image.get_width(), image.get_height()))


static func fill_scale(tex: Texture2D) -> float:
	var fraction := content_fraction(tex)
	if fraction <= 0.05:
		return 1.0
	return clampf(FILL_OF_FRAME / fraction, FILL_OF_FRAME, 2.4)


static func mount_frame(parent: Node, tex: Texture2D, node_id: String, px: int = FRAME_PX, bust: bool = false) -> Panel:
	var frame := Panel.new()
	frame.name = "PortraitFrame_" + node_id
	frame.custom_minimum_size = Vector2(px, px)
	frame.custom_maximum_size = Vector2(px, px)
	frame.size = Vector2(px, px)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(str(RoleRoster.table().get("well", "3a2a1c")))
	box.border_color = Color(str(RoleRoster.table().get("rim", "c4843a")))
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	frame.add_theme_stylebox_override("panel", box)
	var portrait := TextureRect.new()
	portrait.name = "Portrait_" + node_id
	portrait.texture = tex
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var drawn := float(px)
	var origin := Vector2((float(px) - drawn) * 0.5, (float(px) - drawn) * 0.5)
	if bust and tex != null and tex.get_image() != null:
		var image := tex.get_image()
		var place: Dictionary = RoleRoster.portrait_place(float(image.get_width()), RoleRoster.eye_y(node_id), RoleRoster.opaque_center_x(image), float(px))
		drawn = float(place.drawn)
		origin = place.position
	else:
		var zoom := fill_scale(tex)
		drawn = float(px) * zoom
		origin = Vector2((float(px) - drawn) * 0.5, (float(px) - drawn) * 0.5)
	portrait.custom_minimum_size = Vector2(drawn, drawn)
	portrait.size = Vector2(drawn, drawn)
	portrait.position = origin
	frame.add_child(portrait)
	parent.add_child(frame)
	return frame


static func texture(catalog: Catalog, crop_id: String) -> Texture2D:
	var row := resolve(catalog, crop_id)
	var path := str(row.portrait_path)
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return _fallback_silhouette()


static func _fallback_silhouette() -> Texture2D:
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fill := Color("5a4a3a", 0.85)
	var cx := 48
	var cy := 52
	for y in 96:
		for x in 96:
			var dx := (x - cx) / 32.0
			var dy := (y - cy) / 36.0
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, fill)
	var tex := ImageTexture.create_from_image(img)
	return tex
