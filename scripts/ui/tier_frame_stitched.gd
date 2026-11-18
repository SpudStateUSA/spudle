extends Control
class_name TierFrameStitched

var rim := Color.WHITE


func _ready() -> void:
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var dash := 6.0
	var gap := 4.0
	var x := 2.0
	while x < w - 2.0:
		draw_line(Vector2(x, 2), Vector2(minf(x + dash, w - 2.0), 2), rim, 2.0)
		x += dash + gap
	x = 2.0
	while x < w - 2.0:
		draw_line(Vector2(x, h - 2), Vector2(minf(x + dash, w - 2.0), h - 2), rim, 2.0)
		x += dash + gap
	var y := 2.0
	while y < h - 2.0:
		draw_line(Vector2(2, y), Vector2(2, minf(y + dash, h - 2.0)), rim, 2.0)
		draw_line(Vector2(w - 2, y), Vector2(w - 2, minf(y + dash, h - 2.0)), rim, 2.0)
		y += dash + gap