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
