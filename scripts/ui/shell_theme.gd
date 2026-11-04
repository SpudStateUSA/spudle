extends RefCounted
class_name ShellTheme

const LOCK := Color("ffe14d")
const INK := Color("f8efda")
const OUTLINE := Color("150801")
const FONT_PATH := "res://assets/fonts/LilitaOne-Regular.ttf"
const UI := "res://assets/ui"


static func build(font_px: int) -> Theme:
	var theme := Theme.new()
	var size := maxi(font_px, 22)
	theme.default_font_size = size
	var base := load(FONT_PATH) as FontFile
	if base != null:
		var variation := FontVariation.new()
		variation.base_font = base
		variation.spacing_glyph = int(round(float(size) * 0.06))
		theme.default_font = variation
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_outline_color", "Label", OUTLINE)
	theme.set_constant("outline_size", "Label", 6)
	_buttons(theme)
	_panels(theme)
	_slider(theme)
	_toggle(theme)
	theme.set_type_variation("LockLine", "Label")
	theme.set_color("font_color", "LockLine", LOCK)
	theme.set_color("font_outline_color", "LockLine", OUTLINE)
	theme.set_constant("outline_size", "LockLine", 6)
	theme.set_type_variation("TitleMark", "Label")
	theme.set_font("font", "TitleMark", theme.default_font)
	theme.set_color("font_color", "TitleMark", INK)
	theme.set_color("font_outline_color", "TitleMark", OUTLINE)
	theme.set_constant("outline_size", "TitleMark", 6)
	return theme


static func _buttons(theme: Theme) -> void:
	# Corner radius on the 2x buttons is 32. Battle's left cap includes the fist.
	_button_set(theme, "Button", "btn_green", 32, 32, 32, 32, 28)
	theme.set_type_variation("SecondaryButton", "Button")
	_button_set(theme, "SecondaryButton", "btn_soil", 32, 32, 32, 32, 28)
	theme.set_type_variation("BattleButton", "Button")
	# 4px lip is texture y104-107. A 24px bottom slice starts on that lip so it stretches full width inside the stroke.
	_button_set(theme, "BattleButton", "btn_battle", 112, 32, 32, 24, 112)
	theme.set_type_variation("DangerButton", "Button")
	_button_set(theme, "DangerButton", "btn_danger", 32, 32, 32, 32, 28)
	# OptionButton inherits Button, which would paint every video row green.
	_button_set(theme, "OptionButton", "btn_soil", 32, 32, 32, 32, 28)
	_option_arrow(theme)
	_flat_primary(theme)


static func _button_set(
	theme: Theme,
	type_name: String,
	stem: String,
	ml: int,
	mt: int,
	mr: int,
	mb: int,
	content_left: int,
) -> void:
	for pair in [
		["normal", "normal"],
		["hover", "hover"],
		["pressed", "pressed"],
		["disabled", "disabled"],
		["focus", "hover"],
	]:
		var box := _tex(
			"%s/buttons/%s_%s.png" % [UI, stem, pair[1]],
			ml,
			mt,
			mr,
			mb,
		)
		var top := 14
		var bottom := 14
		# Red lip is texture y104-107 on the 128px battle art, 24px from the bottom.
		if stem == "btn_battle":
			bottom = 30
		if str(pair[0]) == "pressed":
			top += 4
			if stem != "btn_battle":
				bottom = 10
		box.content_margin_left = content_left
		var right := 28
		if type_name == "OptionButton":
			right = 48
		box.content_margin_right = right
		box.content_margin_top = top
		box.content_margin_bottom = bottom
		theme.set_stylebox(str(pair[0]), type_name, box)
	theme.set_color("font_color", type_name, INK)
	theme.set_color("font_hover_color", type_name, INK)
	theme.set_color("font_pressed_color", type_name, INK)
	theme.set_color("font_focus_color", type_name, INK)
	theme.set_color("font_disabled_color", type_name, INK)
	theme.set_color("font_outline_color", type_name, OUTLINE)
	theme.set_constant("outline_size", type_name, 6)


static func _panels(theme: Theme) -> void:
	var frame := _tex("%s/panels/panel_frame.png" % UI, 48, 48, 48, 48)
	frame.content_margin_left = 40
	frame.content_margin_right = 40
	frame.content_margin_top = 40
	frame.content_margin_bottom = 40
	theme.set_stylebox("panel", "Panel", frame)
	theme.set_stylebox("panel", "PanelContainer", frame)
	var plain := _tex("%s/panels/panel_plain.png" % UI, 32, 32, 32, 32)
	plain.content_margin_left = 24
	plain.content_margin_right = 24
	plain.content_margin_top = 24
	plain.content_margin_bottom = 24
	theme.set_type_variation("PlainPanel", "Panel")
	theme.set_stylebox("panel", "PlainPanel", plain)
	var tip := _tex("%s/panels/tooltip.png" % UI, 32, 32, 32, 32)
	tip.content_margin_left = 24
	tip.content_margin_right = 24
	tip.content_margin_top = 16
	tip.content_margin_bottom = 16
	theme.set_stylebox("panel", "TooltipPanel", tip)
	theme.set_color("font_color", "TooltipLabel", OUTLINE)
	theme.set_constant("outline_size", "TooltipLabel", 0)
	for rarity in ["common", "uncommon", "rare", "epic", "legendary"]:
		var card_name := "RarityCard_%s" % rarity
		theme.set_type_variation(card_name, "Panel")
		var card := _tex("%s/panels/card_%s.png" % [UI, rarity], 40, 40, 40, 40)
		card.content_margin_left = 28
		card.content_margin_right = 28
		card.content_margin_top = 28
		card.content_margin_bottom = 28
		theme.set_stylebox("panel", card_name, card)


static func _slider(theme: Theme) -> void:
	var track := _tex("%s/bars/bar_track.png" % UI, 24, 24, 24, 24)
	theme.set_stylebox("slider", "HSlider", track)
	var fill := _tex("%s/bars/bar_fill_growth.png" % UI, 16, 16, 16, 16)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob := load("%s/controls/slider_knob.png" % UI) as Texture2D
	if knob != null:
		theme.set_icon("grabber", "HSlider", knob)
		theme.set_icon("grabber_highlight", "HSlider", knob)


static func _toggle(theme: Theme) -> void:
	# The toggle art is the whole control. An empty box keeps the green button off it.
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		theme.set_stylebox(state_name, "CheckButton", StyleBoxEmpty.new())
	theme.set_constant("icon_max_width", "CheckButton", 96)
	theme.set_color("font_color", "CheckButton", INK)
	theme.set_color("font_hover_color", "CheckButton", INK)
	theme.set_color("font_pressed_color", "CheckButton", INK)
	theme.set_color("font_disabled_color", "CheckButton", INK)
	theme.set_color("font_outline_color", "CheckButton", OUTLINE)
	theme.set_constant("outline_size", "CheckButton", 6)
	var on := load("%s/controls/toggle_on.png" % UI) as Texture2D
	var off := load("%s/controls/toggle_off.png" % UI) as Texture2D
	if on != null:
		theme.set_icon("checked", "CheckButton", on)
		theme.set_icon("checked_disabled", "CheckButton", on)
	if off != null:
		theme.set_icon("unchecked", "CheckButton", off)
		theme.set_icon("unchecked_disabled", "CheckButton", off)


static func _flat_primary(theme: Theme) -> void:
	theme.set_type_variation("PrimaryFlat", "Button")
	var fill := Color("426e20")
	for state_name in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = fill
		box.set_corner_radius_all(16)
		box.content_margin_left = 24
		box.content_margin_right = 24
		box.content_margin_top = 12
		box.content_margin_bottom = 12
		theme.set_stylebox(state_name, "PrimaryFlat", box)
	var disabled := _tex("%s/buttons/btn_green_disabled.png" % UI, 32, 32, 32, 32)
	disabled.content_margin_left = 24
	disabled.content_margin_right = 24
	disabled.content_margin_top = 12
	disabled.content_margin_bottom = 12
	theme.set_stylebox("disabled", "PrimaryFlat", disabled)
	theme.set_color("font_color", "PrimaryFlat", INK)
	theme.set_color("font_hover_color", "PrimaryFlat", INK)
	theme.set_color("font_pressed_color", "PrimaryFlat", INK)
	theme.set_color("font_focus_color", "PrimaryFlat", INK)
	theme.set_color("font_disabled_color", "PrimaryFlat", OUTLINE)
	theme.set_color("font_outline_color", "PrimaryFlat", OUTLINE)
	theme.set_constant("outline_size", "PrimaryFlat", 6)


static func _option_arrow(theme: Theme) -> void:
	var source := load("%s/controls/arrow_right.png" % UI) as Texture2D
	if source == null:
		return
	var image := source.get_image()
	if image == null:
		return
	image.rotate_90(CLOCKWISE)
	image.resize(24, 24, Image.INTERPOLATE_LANCZOS)
	var arrow := ImageTexture.create_from_image(image)
	theme.set_icon("arrow", "OptionButton", arrow)
	theme.set_constant("arrow_margin", "OptionButton", 16)
	theme.set_constant("icon_max_width", "OptionButton", 24)


static func _tex(path: String, ml: int, mt: int, mr: int, mb: int) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	var texture := load(path) as Texture2D
	if texture != null:
		box.texture = texture
	box.texture_margin_left = ml
	box.texture_margin_top = mt
	box.texture_margin_right = mr
	box.texture_margin_bottom = mb
	return box
