extends Control
class_name SuperFertilizerIconStack

var halo_alpha := 0.25:
	set(value):
		halo_alpha = value
		if _ring != null:
			_ring.modulate.a = halo_alpha

var _ring: TextureRect


func _ready() -> void:
	_ring = TextureRect.new()
	_ring.name = "SuperFertilizerHaloRing"
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.custom_minimum_size = size
	_ring.size = size
	_ring.texture = _build_ring_texture()
	_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring.stretch_mode = TextureRect.STRETCH_SCALE
	_ring.modulate.a = halo_alpha
	add_child(_ring)
	move_child(_ring, 0)


func _build_ring_texture() -> ImageTexture:
	var halo := FarmView.SUPER_FERTILIZER_GLOW_HALO
	var extent := int(FarmView.SHOP_BADGE + halo * 2.0)
	var img := Image.create(extent, extent, false, Image.FORMAT_RGBA8)
	var center := Vector2((extent - 1) * 0.5, (extent - 1) * 0.5)
	var inner := FarmView.SHOP_BADGE * 0.5 - 1.0
	var outer := inner + halo
	for y in extent:
		for x in extent:
			var dist := Vector2(float(x), float(y)).distance_to(center)
			var alpha := 0.0
			if dist >= inner and dist <= outer:
				alpha = 1.0 - (dist - inner) / halo
				alpha = clampf(alpha, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.88, 0.31, alpha))
	return ImageTexture.create_from_image(img)