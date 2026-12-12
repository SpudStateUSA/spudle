extends Control
class_name SuperFertilizerIconStack

var halo_alpha := 0.25:
	set(value):
		halo_alpha = value
		queue_redraw()


func _draw() -> void:
	if halo_alpha <= 0.001:
		return
	var center := size * 0.5
	var inner := FarmView.SHOP_BADGE * 0.5 - 0.5
	var outer := inner + FarmView.SUPER_FERTILIZER_GLOW_HALO
	var rings := int(FarmView.SUPER_FERTILIZER_GLOW_HALO)
	for step in rings:
		var t := float(step + 1) / float(rings)
		var radius := lerpf(outer, inner + 1.0, 1.0 - t)
		var band := Color(1.0, 0.88, 0.31, halo_alpha * (1.0 - t))
		draw_arc(center, radius, 0.0, TAU, 96, band, 2.25, true)