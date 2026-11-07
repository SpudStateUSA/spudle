extends Button
class_name RaidNavButton

const TooltipWrap = preload("res://scripts/ui/tooltip_wrap.gd")


func _make_custom_tooltip(for_text: String) -> Control:
	var text := for_text if for_text != "" else tooltip_text
	if text == "":
		return Control.new()
	return TooltipWrap.panel(text, get_viewport_rect().size)
