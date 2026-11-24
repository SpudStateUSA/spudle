extends Control
class_name BandCrossSparkleDraw

var ring := Color.WHITE
var strength := 1.0


func _ready() -> void:
	set_process(true)
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if size.x < 8.0 or strength <= 0.001:
		return
	var fill := ring
	fill.a = 0.72 * strength
	draw_rect(Rect2(Vector2.ZERO, size).grow(6.0 * strength), fill, true)
	var inner := Rect2(Vector2(4.0, 4.0), size - Vector2(8.0, 8.0))
	var rim := ring
	rim.a = 0.95 * strength
	draw_rect(inner, rim, false, 4.0)