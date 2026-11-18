extends RefCounted
class_name RosterPortrait

const SILHOUETTE_PATH := "res://assets/placeholders/potato_roster_silhouette.png"
const CONVENTION := "res://assets/placeholders/potato_%s.png"
const OUTLINE := Color("5a4430")

static var _outline_cache: Dictionary = {}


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
const RIM_PX := 2
const RIM_RADIUS := 10
## Bled busts (Critic C4/F3): the chest cut sits on the inner floor and the art covers this
## share of the inner tile height (about 112% of the r2 0.86), leaving ~5 px over the sprout.
## The bust lives in a rounded inner mask, so the rim clips its sides and stays intact.
const BLEED_FILL := 0.96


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


static func bleeds(tex: Texture2D) -> bool:
	if tex == null or tex.get_image() == null:
		return false
	var image := tex.get_image()
	var y := image.get_height() - 1
	var solid := 0
	for x in image.get_width():
		if image.get_pixel(x, y).a >= 0.5:
			solid += 1
	return solid >= int(image.get_width() * 0.2)


static func opaque_top(image: Image) -> int:
	if image == null:
		return 0
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a >= 0.16:
				return y
	return 0


static func mount_frame(parent: Node, tex: Texture2D, node_id: String, px: int = FRAME_PX, bust: bool = false, bleed: bool = false) -> Panel:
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
	box.set_border_width_all(RIM_PX)
	box.set_corner_radius_all(RIM_RADIUS)
	frame.add_theme_stylebox_override("panel", box)
	var portrait := TextureRect.new()
	portrait.name = "Portrait_" + node_id
	portrait.texture = tex
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var drawn := float(px)
	var origin := Vector2((float(px) - drawn) * 0.5, (float(px) - drawn) * 0.5)
	var holder: Control = frame
	if bust and tex != null and tex.get_image() != null:
		var image := tex.get_image()
		var place: Dictionary = RoleRoster.portrait_place(float(image.get_width()), RoleRoster.eye_y(node_id), RoleRoster.opaque_center_x(image), float(px))
		drawn = float(place.drawn)
		origin = place.position
		var outlined := _with_outline(tex, int(round(drawn)))
		if outlined != null:
			var ring := TextureRect.new()
			ring.name = "PortraitOutline_" + node_id
			ring.texture = outlined
			ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ring.stretch_mode = TextureRect.STRETCH_SCALE
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ring.custom_minimum_size = Vector2(drawn + 2.0, drawn + 2.0)
			ring.size = Vector2(drawn + 2.0, drawn + 2.0)
			ring.position = origin - Vector2.ONE
			frame.add_child(ring)
	elif bleed and bleeds(tex):
		var image := tex.get_image()
		var inner := float(px - RIM_PX * 2)
		var content := float(image.get_height() - opaque_top(image))
		drawn = inner * BLEED_FILL / content * float(image.get_height())
		origin = Vector2((inner - drawn) * 0.5, inner - drawn)
		var mask := Panel.new()
		mask.name = "PortraitMask_" + node_id
		mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mask.position = Vector2(RIM_PX, RIM_PX)
		mask.size = Vector2(inner, inner)
		mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		var well := StyleBoxFlat.new()
		well.bg_color = box.bg_color
		well.set_corner_radius_all(RIM_RADIUS - RIM_PX)
		mask.add_theme_stylebox_override("panel", well)
		frame.add_child(mask)
		holder = mask
	else:
		var zoom := fill_scale(tex)
		drawn = float(px) * zoom
		origin = Vector2((float(px) - drawn) * 0.5, (float(px) - drawn) * 0.5)
	portrait.custom_minimum_size = Vector2(drawn, drawn)
	portrait.size = Vector2(drawn, drawn)
	portrait.position = origin
	holder.add_child(portrait)
	parent.add_child(frame)
	return frame


static func _ink_if_empty(image: Image, px: int, py: int) -> void:
	if image.get_pixel(px, py).a < 0.2:
		image.set_pixel(px, py, OUTLINE)


static func _with_outline(tex: Texture2D, drawn: int) -> Texture2D:
	if tex == null or drawn < 2:
		return null
	var key := "%s:%d" % [tex.resource_path, drawn]
	if _outline_cache.has(key):
		return _outline_cache[key] as Texture2D
	var src := tex.get_image()
	if src == null:
		return null
	src = src.duplicate()
	src.resize(drawn, drawn, Image.INTERPOLATE_LANCZOS)
	var out := Image.create(drawn + 2, drawn + 2, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in drawn:
		for x in drawn:
			var pixel := src.get_pixel(x, y)
			if pixel.a < 0.2:
				continue
			out.set_pixel(x + 1, y + 1, pixel)
			_ink_if_empty(out, x, y + 1)
			_ink_if_empty(out, x + 2, y + 1)
			_ink_if_empty(out, x + 1, y)
			_ink_if_empty(out, x + 1, y + 2)
	var made := ImageTexture.create_from_image(out)
	_outline_cache[key] = made
	return made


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
