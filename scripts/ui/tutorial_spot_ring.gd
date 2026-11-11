extends Control
class_name TutorialSpotRing


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	var inset := 2.0
	var r := Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0))
	draw_rect(r, Color("ffe14d"), false, 3.0)
