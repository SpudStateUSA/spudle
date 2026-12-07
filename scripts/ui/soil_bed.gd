extends Control
class_name SoilBed

const STACK_Z := -10
const BED_COLOR := Color("5f3c19")
const SHADOW_COLOR := Color(0.28, 0.18, 0.08, 0.35)
const EDGE_SOFT_PX := 2.5


func _init() -> void:
	z_index = STACK_Z


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = STACK_Z


func _draw() -> void:
	if not has_meta("polygons"):
		return
	var polys: Variant = get_meta("polygons")
	if typeof(polys) != TYPE_ARRAY:
		return
	for entry in polys:
		if typeof(entry) != TYPE_PACKED_VECTOR2_ARRAY:
			continue
		var poly: PackedVector2Array = entry
		if poly.size() < 3:
			continue
		draw_colored_polygon(poly, BED_COLOR)
		var shadow := poly.duplicate()
		for i in shadow.size():
			shadow[i] += Vector2(0.0, EDGE_SOFT_PX)
		draw_colored_polygon(shadow, SHADOW_COLOR)


func set_plot_diamonds(diamonds: Array[PackedVector2Array]) -> void:
	set_meta("polygons", diamonds)
	queue_redraw()