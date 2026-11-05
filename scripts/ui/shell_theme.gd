extends RefCounted
class_name ShellTheme

const LOCK := Color("ffe14d")
const INK := Color("f8efda")
const OUTLINE := Color("150801")
const SCENE_BG := Color("1c1814")
const LANE := Color("8a7560")
const SCRIM := Color("0d080599")
const PRICE_FACE := Color("8a7f6c")
const FONT_PATH := "res://assets/fonts/LilitaOne-Regular.ttf"
const BODY_FONT_PATH := "res://assets/fonts/Nunito-Variable.ttf"
# Nunito is a variable font. Its default instance is weight 200, and a string
# key in variation_opentype is stored without changing the glyphs. The text
# server applies the axis only when the key is the OpenType tag 'wght'.
const WGHT_TAG := 2003265652
const UI := "res://assets/ui"

const FACE_TOP := 6
const FACE_BOTTOM := 20
const PRESSED_TOP := 8
const PRESSED_BOTTOM := 18
const SIDE := 24
const KIT_HEIGHT := 64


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
	theme.set_type_variation("PanelHeader", "Label")
	theme.set_font("font", "PanelHeader", theme.default_font)
	theme.set_font_size("font_size", "PanelHeader", 28)
	theme.set_color("font_color", "PanelHeader", INK)
	theme.set_color("font_outline_color", "PanelHeader", OUTLINE)
	theme.set_constant("outline_size", "PanelHeader", 4)
	theme.set_type_variation("ShopMuted", "Label")
	theme.set_font_size("font_size", "ShopMuted", 16)
	theme.set_color("font_color", "ShopMuted", Color("b3a18c"))
	theme.set_color("font_outline_color", "ShopMuted", OUTLINE)
	theme.set_constant("outline_size", "ShopMuted", 4)
	theme.set_type_variation("ShopTitleLine", "Label")
	theme.set_font("font", "ShopTitleLine", theme.default_font)
	theme.set_font_size("font_size", "ShopTitleLine", 22)
	theme.set_color("font_color", "ShopTitleLine", INK)
	theme.set_color("font_outline_color", "ShopTitleLine", OUTLINE)
	theme.set_constant("outline_size", "ShopTitleLine", 4)
	theme.set_type_variation("ShopLevel", "Label")
	theme.set_font("font", "ShopLevel", ThemeDB.fallback_font)
	theme.set_font_size("font_size", "ShopLevel", 14)
	theme.set_color("font_color", "ShopLevel", Color("b3a18c"))
	theme.set_constant("outline_size", "ShopLevel", 0)
	theme.set_type_variation("ShopEffect", "Label")
	theme.set_font("font", "ShopEffect", ThemeDB.fallback_font)
	theme.set_font_size("font_size", "ShopEffect", 16)
	theme.set_color("font_color", "ShopEffect", Color("b3a18c"))
	theme.set_constant("outline_size", "ShopEffect", 0)
	return theme


static func style_panel_header(label: Label) -> void:
	# LabelSettings is what the label paints. Theme overrides alone were losing to the shell theme.
	var base := load(FONT_PATH) as FontFile
	var settings := LabelSettings.new()
	settings.font_size = 28
	settings.font_color = INK
	settings.outline_size = 4
	settings.outline_color = OUTLINE
	if base != null:
		settings.font = base
		label.add_theme_font_override("font", base)
	label.label_settings = settings
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", INK)
	label.add_theme_constant_override("outline_size", 4)


static func body_font(weight: int = 400) -> Font:
	var file := load(BODY_FONT_PATH) as FontFile
	if file == null:
		return null
	var variation := FontVariation.new()
	variation.base_font = file
	variation.set_variation_opentype({WGHT_TAG: weight})
	return variation


static func style_body(label: Label, px: int = 16, bold: bool = false, color: Color = Color("f0e2c8")) -> void:
	var settings := LabelSettings.new()
	settings.font_size = px
	settings.font_color = color
	settings.outline_size = 0
	var font := body_font(700 if bold else 400)
	if font != null:
		settings.font = font
		label.add_theme_font_override("font", font)
	label.label_settings = settings
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))


static func pin_kit_height(button: Button, width: float = -1.0) -> void:
	if button == null:
		return
	var next_width := button.custom_minimum_size.x
	if width > 0.0:
		next_width = width
	button.custom_minimum_size = Vector2(next_width, float(KIT_HEIGHT))


static func style_sized(label: Label, px: int, color: Color, use_lilita: bool) -> void:
	var settings := LabelSettings.new()
	settings.font_size = px
	settings.font_color = color
	settings.outline_size = 0
	if use_lilita:
		var base := load(FONT_PATH) as FontFile
		if base != null:
			settings.font = base
			label.add_theme_font_override("font", base)
		settings.outline_size = 4
		settings.outline_color = OUTLINE
	label.label_settings = settings
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)


static func kit_button_width(font: Font, font_px: int, label: String) -> float:
	var size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_px)
	return maxf(size.x + float(SIDE * 2), 96.0)


static func fit_primary_button(button: Button, theme: Theme, label: String, height: float = 64.0) -> void:
	var font := theme.get_font("font", "Button")
	var px := theme.get_font_size("font_size", "Button")
	if px < 1:
		px = theme.default_font_size
	button.text = label
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(kit_button_width(font, px, label), height)


static func lift_lstar(color: Color, factor: float) -> Color:
	var lin := color.srgb_to_linear()
	var y := 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b
	y = maxf(y, 0.0001)
	var lstar := (116.0 * pow(y, 1.0 / 3.0) - 16.0) if y > 0.008856 else (y * 903.3)
	var next := clampf(lstar * factor, 1.0, 100.0)
	var scale := next / maxf(lstar, 0.001)
	return Color(
		clampf(lin.r * scale, 0.0, 1.0),
		clampf(lin.g * scale, 0.0, 1.0),
		clampf(lin.b * scale, 0.0, 1.0),
		color.a
	).linear_to_srgb()


static func style_stepper(button: Button) -> void:
	button.custom_minimum_size = Vector2(64, 64)
	button.size = Vector2(64, 64)
	button.clip_text = false
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var font := load(FONT_PATH) as FontFile
	if font != null:
		button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 20)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(color_name, INK)
	button.add_theme_constant_override("outline_size", 0)
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("6b4424") if state_name == "hover" or state_name == "focus" else Color("5a3617")
		if state_name == "pressed":
			box.bg_color = Color("3f2610")
		if state_name == "disabled":
			box.bg_color = Color("8a7f6c")
		box.set_corner_radius_all(32)
		box.content_margin_left = 4
		box.content_margin_top = 4
		box.content_margin_right = 4
		box.content_margin_bottom = 4
		button.add_theme_stylebox_override(state_name, box)


static func face_center_y(button_height: float, pressed: bool) -> float:
	var top := float(PRESSED_TOP if pressed else FACE_TOP)
	var bottom := float(PRESSED_BOTTOM if pressed else FACE_BOTTOM)
	return top + (button_height - top - bottom) * 0.5


static func _buttons(theme: Theme) -> void:
	# Vertical slice pair stays under the 64px kit height so the caps do not overlap.
	_button_set(theme, "Button", "btn_green", 32, 16, 32, 16)
	theme.set_type_variation("SecondaryButton", "Button")
	_button_set(theme, "SecondaryButton", "btn_soil", 32, 16, 32, 16)
	theme.set_type_variation("BattleButton", "Button")
	_button_set(theme, "BattleButton", "btn_battle", 32, 16, 32, 16)
	theme.set_type_variation("DangerButton", "Button")
	_button_set(theme, "DangerButton", "btn_danger", 32, 16, 32, 16)
	_button_set(theme, "OptionButton", "btn_soil", 32, 16, 32, 16)
	_option_arrow(theme)
	_flat_primary(theme)
	_shop_price(theme)


static func _apply_kit_margins(box: StyleBoxTexture, state_name: String) -> void:
	var pressed := state_name == "pressed"
	box.content_margin_left = SIDE
	box.content_margin_right = SIDE
	box.content_margin_top = PRESSED_TOP if pressed else FACE_TOP
	box.content_margin_bottom = PRESSED_BOTTOM if pressed else FACE_BOTTOM


static func _button_set(
	theme: Theme,
	type_name: String,
	stem: String,
	ml: int,
	mt: int,
	mr: int,
	mb: int,
) -> void:
	for pair in [
		["normal", "normal"],
		["hover", "hover"],
		["pressed", "pressed"],
		["disabled", "disabled"],
		["focus", "hover"],
	]:
		var state_name := str(pair[0])
		var box := _tex(
			"%s/buttons/%s_%s.png" % [UI, stem, pair[1]],
			ml,
			mt,
			mr,
			mb,
		)
		_apply_kit_margins(box, state_name)
		box.expand_margin_bottom = 0
		if type_name == "OptionButton":
			box.content_margin_right = 48
		theme.set_stylebox(state_name, type_name, box)
	theme.set_color("font_color", type_name, INK)
	theme.set_color("font_hover_color", type_name, INK)
	theme.set_color("font_pressed_color", type_name, INK)
	theme.set_color("font_focus_color", type_name, INK)
	theme.set_color("font_disabled_color", type_name, INK)
	theme.set_color("font_outline_color", type_name, OUTLINE)
	theme.set_constant("outline_size", type_name, 6)
	if type_name == "BattleButton":
		var fist := load("%s/icons/glyph_fist_battle.png" % UI) as Texture2D
		if fist != null:
			theme.set_icon("icon", type_name, fist)
			theme.set_constant("icon_max_width", type_name, 32)
			theme.set_constant("h_separation", type_name, 8)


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
	var shop_panel := _tex("%s/panels/panel_plain.png" % UI, 32, 32, 32, 32)
	shop_panel.content_margin_left = 16
	shop_panel.content_margin_right = 16
	shop_panel.content_margin_top = 16
	shop_panel.content_margin_bottom = 16
	theme.set_type_variation("ShopPanel", "Panel")
	theme.set_stylebox("panel", "ShopPanel", shop_panel)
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
		box.bg_color = lift_lstar(fill, 1.08) if state_name == "hover" or state_name == "focus" else fill
		box.set_corner_radius_all(16)
		box.content_margin_left = SIDE
		box.content_margin_right = SIDE
		if state_name == "pressed":
			box.content_margin_top = PRESSED_TOP
			box.content_margin_bottom = PRESSED_BOTTOM
		else:
			box.content_margin_top = FACE_TOP
			box.content_margin_bottom = FACE_BOTTOM
		theme.set_stylebox(state_name, "PrimaryFlat", box)
	var disabled := _tex("%s/buttons/btn_soil_disabled.png" % UI, 32, 16, 32, 16)
	_apply_kit_margins(disabled, "disabled")
	disabled.expand_margin_bottom = 0
	theme.set_stylebox("disabled", "PrimaryFlat", disabled)
	theme.set_color("font_color", "PrimaryFlat", INK)
	theme.set_color("font_hover_color", "PrimaryFlat", INK)
	theme.set_color("font_pressed_color", "PrimaryFlat", INK)
	theme.set_color("font_focus_color", "PrimaryFlat", INK)
	theme.set_color("font_disabled_color", "PrimaryFlat", OUTLINE)
	theme.set_color("font_outline_color", "PrimaryFlat", OUTLINE)
	theme.set_constant("outline_size", "PrimaryFlat", 6)


static func _shop_price(theme: Theme) -> void:
	theme.set_type_variation("ShopPriceButton", "Button")
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = PRICE_FACE
		box.set_corner_radius_all(12)
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		theme.set_stylebox(state_name, "ShopPriceButton", box)
	theme.set_color("font_color", "ShopPriceButton", INK)
	theme.set_color("font_hover_color", "ShopPriceButton", INK)
	theme.set_color("font_pressed_color", "ShopPriceButton", INK)
	theme.set_color("font_focus_color", "ShopPriceButton", INK)
	theme.set_color("font_disabled_color", "ShopPriceButton", OUTLINE)
	theme.set_color("font_outline_color", "ShopPriceButton", OUTLINE)
	theme.set_constant("outline_size", "ShopPriceButton", 4)
	theme.set_constant("icon_max_width", "ShopPriceButton", 24)
	theme.set_constant("h_separation", "ShopPriceButton", 8)
	var icon_ink := Color(1, 1, 1, 1)
	for icon_color in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color", "icon_disabled_color"]:
		theme.set_color(icon_color, "ShopPriceButton", icon_ink)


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
