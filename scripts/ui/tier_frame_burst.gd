extends Control
class_name TierFrameBurst

var fill := Color.WHITE


func _ready() -> void:
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var outer := minf(size.x, size.y) * 0.46
	var inner := outer * 0.42
	var pts := PackedVector2Array()
	for i in 8:
		var ang := TAU * float(i) / 8.0 - PI * 0.5
		var radius := outer if i % 2 == 0 else inner
		pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
	draw_colored_polygon(pts, fill)