extends Label

const TooltipWrap = preload("res://scripts/ui/tooltip_wrap.gd")


func _make_custom_tooltip(for_text: String) -> Control:
	var vp := get_viewport_rect().size
	return TooltipWrap.panel(for_text if for_text != "" else tooltip_text, vp)
