extends RefCounted
class_name ShellTheme

const LOCK := Color("ffe14d")
const INK := Color("f8efda")
const OUTLINE := Color("150801")
const NAV_FILL := Color("6b4424")
const NAV_FILL_HOVER := Color("7d5130")
const NAV_FILL_PRESSED := Color("5a3a1e")
const NAV_LOCKED := Color("3d2818")
const BODY_SM := 18
const BODY_LG := 24
const SCENE_BG := Color("1c1814")
const LANE := Color("8a7560")
const SCRIM := Color("0d080599")
const PRICE_FACE := Color("8a7f6c")
const PRICE_FACE_LOCKED := Color("5a5348")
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
	_buttons(theme, font_px)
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
	theme.set_font("font", "ShopMuted", body_font(400))
	theme.set_font_size("font_size", "ShopMuted", BODY_SM)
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
	theme.set_font("font", "ShopLevel", body_font(400))
	theme.set_font_size("font_size", "ShopLevel", BODY_SM)
	theme.set_color("font_color", "ShopLevel", Color("b3a18c"))
	theme.set_constant("outline_size", "ShopLevel", 0)
	theme.set_type_variation("ShopEffect", "Label")
	theme.set_font("font", "ShopEffect", body_font(400))
	theme.set_font_size("font_size", "ShopEffect", BODY_SM)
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


static func keep_icon_colors(button: Button, disabled_alpha: float = 1.0) -> void:
	if button == null:
		return
	var full := Color(1, 1, 1, 1)
	for icon_color in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
		button.add_theme_color_override(icon_color, full)
	button.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, disabled_alpha))


static func style_stepper(button: Button) -> void:
	paint(button, "stepper")


const REBIRTH_NOW_RIM := Color("e8b830")
const COIN_RIM := Color("ffe14d")
const FERTILIZER_RIM := Color("c08850")
const FERTILIZER_RIM_SHADE := Color("a06e40")


static func paint_rebirth_now(button: Button, locked: bool) -> void:
	if button == null or locked:
		return
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var source := button.get_theme_stylebox(state_name) as StyleBoxFlat
		if source == null:
			continue
		var box := source.duplicate() as StyleBoxFlat
		box.border_color = REBIRTH_NOW_RIM
		box.set_border_width_all(2)
		button.add_theme_stylebox_override(state_name, box)


static func paint_shop_price(button: Button, currency: String = "") -> void:
	if button == null:
		return
	var affordable := not button.disabled and button.text != "Maxed"
	paint(button, "price", "", not affordable)
	if not affordable:
		return
	for state_name in ["normal", "hover", "pressed", "focus"]:
		var source := button.get_theme_stylebox(state_name) as StyleBoxFlat
		if source == null:
			continue
		var box := source.duplicate() as StyleBoxFlat
		var fill: Color = Color("426e20")
		if state_name == "hover" or state_name == "focus":
			fill = Color("487826")
		elif state_name == "pressed":
			fill = Color("36591a")
		box.bg_color = fill
		box.border_color = OUTLINE
		if currency == "coins":
			box.border_color = COIN_RIM
		elif currency == "fertilizer":
			box.border_color = FERTILIZER_RIM
		box.set_border_width_all(2)
		button.add_theme_stylebox_override(state_name, box)
		button.add_theme_color_override(
			"font_color" if state_name == "normal" else "font_%s_color" % state_name,
			INK
		)


static func paint(button: Button, tier: String, label: String = "", locked: bool = false) -> void:
	if button == null:
		return
	if label != "":
		button.text = label
	var spec := _tier_spec(tier)
	var px := int(spec.px)
	if tier == "price":
		var shell_px := maxi(px, button.get_theme_default_font_size())
		spec.pad = float(maxi(8, int(ceil(8.0 * float(shell_px) / ShellLayout.BASE_FONT))))
		spec.pad_right = float(maxi(8, int(ceil(12.0 * float(shell_px) / ShellLayout.BASE_FONT))))
	var font: Font = (load(FONT_PATH) as Font) if bool(spec.lilita) else body_font(800)
	if font != null:
		button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", px)
	button.add_theme_constant_override("outline_size", 0)
	if tier != "price":
		button.clip_text = false
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT if tier == "price" else HORIZONTAL_ALIGNMENT_CENTER
	var text_w := 0.0
	if font != null and button.text != "":
		text_w = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_CENTER, -1, px).x
	var icon_extra := 0.0
	if tier == "price" and button.icon != null:
		icon_extra = 18.0 + 6.0 + 6.0
		button.add_theme_constant_override("icon_max_width", 18)
		button.add_theme_constant_override("h_separation", 6)
	elif button.icon != null and tier != "icon" and tier != "gear" and tier != "stepper":
		icon_extra = 32.0
	if locked:
		icon_extra = 32.0
		button.icon = _lock_glyph()
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 18)
	elif tier != "price":
		button.icon = null
		button.expand_icon = false
	var height := float(spec.h)
	var hpad := float(spec.pad)
	if tier == "price" and spec.has("pad_right"):
		hpad += float(spec.pad_right)
	else:
		hpad *= 2.0
	var width := maxf(float(spec.min_w), text_w + hpad + icon_extra)
	if tier == "price" and button.has_meta("shop_fixed_width"):
		width = float(button.get_meta("shop_fixed_width"))
	if tier == "icon" or tier == "gear" or tier == "stepper":
		width = height
	button.custom_minimum_size = Vector2(width, height)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state_name, _tier_box(spec, state_name, tier, locked))
		var color: Color = spec.color
		if tier == "price" and state_name == "disabled":
			color = Color("d8cbb6")
		elif tier != "row_locked" and (locked or state_name == "disabled"):
			color = Color("150801")
		elif tier == "tab" and (state_name == "hover" or state_name == "focus"):
			color = INK
		button.add_theme_color_override(_font_state(state_name), color)


static func _font_state(state_name: String) -> String:
	if state_name == "normal":
		return "font_color"
	return "font_%s_color" % state_name


static func _tier_spec(tier: String) -> Dictionary:
	var primary := {
		"h": 48, "pad": 24, "min_w": 128, "px": 22, "radius": 10, "lilita": true,
		"fill": Color("426e20"), "hover": Color("487826"), "pressed": Color("36591a"),
		"color": INK, "circle": false, "ghost": false, "indicator": "",
	}
	var secondary := {
		"h": 48, "pad": 20, "min_w": 112, "px": 22, "radius": 10, "lilita": false,
		"fill": Color("6b4424"), "hover": Color("7d5130"), "pressed": Color("5a3a1e"),
		"color": INK, "circle": false, "ghost": false, "indicator": "",
	}
	match tier:
		"primary", "small_primary":
			if tier == "small_primary":
				primary.h = 36
				primary.pad = 14
				primary.min_w = 72
				primary.px = 18
				primary.radius = 8
				primary.lilita = false
			return primary
		"secondary":
			return secondary
		"danger", "destructive":
			secondary.fill = Color("8a2f1f")
			secondary.hover = Color("9a3a2a")
			secondary.pressed = Color("762819")
			return secondary
		"small":
			secondary.h = 36
			secondary.pad = 14
			secondary.min_w = 72
			secondary.px = 18
			secondary.radius = 8
			return secondary
		"ghost":
			return {
				"h": 36, "pad": 14, "min_w": 72, "px": 18, "radius": 8, "lilita": false,
				"fill": Color(0, 0, 0, 0), "hover": Color("b3a18c", 0.16), "pressed": Color("b3a18c", 0.28),
				"color": Color("b3a18c"), "circle": false, "ghost": true, "indicator": "",
			}
		"tab":
			return {
				"h": 40, "pad": 16, "min_w": 96, "px": 18, "radius": 8, "lilita": false,
				"fill": Color("2a1d12"), "hover": Color("3a2a1c"), "pressed": Color("24180f"),
				"color": Color("b3a18c"), "circle": false, "ghost": false, "indicator": "",
			}
		"tab_on":
			return {
				"h": 40, "pad": 16, "min_w": 96, "px": 18, "radius": 8, "lilita": false,
				"fill": Color("734d25"), "hover": Color("734d25"), "pressed": Color("5e3e1e"),
				"color": INK, "circle": false, "ghost": false, "indicator": "left",
			}
		"nav":
			return {
				"h": 48, "pad": 16, "min_w": 128, "px": BODY_SM, "radius": 8, "lilita": false,
				"fill": NAV_FILL, "hover": NAV_FILL_HOVER, "pressed": NAV_FILL_PRESSED,
				"color": INK, "circle": false, "ghost": false, "indicator": "",
			}
		"nav_on":
			return {
				"h": 40, "pad": 16, "min_w": 96, "px": 18, "radius": 8, "lilita": false,
				"fill": Color("f8efda"), "hover": Color("f8efda"), "pressed": Color("e6dcc4"),
				"color": OUTLINE, "circle": false, "ghost": false, "indicator": "",
			}
		"icon":
			return {
				"h": 40, "pad": 0, "min_w": 40, "px": 18, "radius": 20, "lilita": true,
				"fill": Color("6b4424"), "hover": Color("7d5130"), "pressed": Color("5a3a1e"),
				"color": INK, "circle": true, "ghost": false, "indicator": "",
			}
		"gear":
			return {
				"h": 48, "pad": 0, "min_w": 48, "px": 18, "radius": 24, "lilita": true,
				"fill": Color(0, 0, 0, 0), "hover": Color("ffffff", 0.08), "pressed": Color("ffffff", 0.16),
				"color": INK, "circle": true, "ghost": true, "indicator": "",
			}
		"stepper":
			return {
				"h": 36, "pad": 0, "min_w": 36, "px": 22, "radius": 18, "lilita": true,
				"fill": Color("6b4424"), "hover": Color("7d5130"), "pressed": Color("5a3a1e"),
				"color": INK, "circle": true, "ghost": false, "indicator": "",
			}
		"price":
			return {
				"h": 40, "pad": 8, "min_w": 104, "px": 20, "radius": 8, "lilita": true,
				"fill": Color("8a7f6c"), "hover": Color("9a8e78"), "pressed": Color("756c5c"),
				"color": OUTLINE, "circle": false, "ghost": false, "indicator": "",
			}
		"row_on":
			return {
				"h": 44, "pad": 16, "min_w": 0, "px": 22, "radius": 8, "lilita": false,
				"fill": Color("426e20"), "hover": Color("487826"), "pressed": Color("36591a"),
				"color": INK, "circle": false, "ghost": false, "indicator": "",
			}
		"row_locked":
			return {
				"h": 44, "pad": 16, "min_w": 0, "px": 18, "radius": 0, "lilita": false,
				"fill": Color(0, 0, 0, 0), "hover": Color(0, 0, 0, 0), "pressed": Color(0, 0, 0, 0),
				"color": Color("b3a18c"), "circle": false, "ghost": true, "indicator": "",
			}
		_:
			return {
				"h": 44, "pad": 16, "min_w": 0, "px": 22, "radius": 8, "lilita": false,
				"fill": Color("2a1d12"), "hover": Color("3a2a1c"), "pressed": Color("24180f"),
				"color": INK, "circle": false, "ghost": false, "indicator": "",
			}


static func _tier_box(spec: Dictionary, state_name: String, tier: String, locked: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	var fill: Color = spec.fill
	if tier == "price" and (locked or state_name == "disabled"):
		fill = PRICE_FACE_LOCKED
	elif tier != "row_locked" and (locked or state_name == "disabled"):
		fill = Color("8a7f6c")
	elif state_name == "hover" or state_name == "focus":
		fill = spec.hover
	elif state_name == "pressed":
		fill = spec.pressed
	box.bg_color = fill
	box.draw_center = not bool(spec.ghost) or fill.a > 0.01
	var seamless := tier in ["tab", "tab_on"]
	var radius := int(spec.radius)
	box.set_corner_radius_all(radius)
	var pad := float(spec.pad)
	box.content_margin_left = pad
	box.content_margin_right = float(spec.pad_right) if tier == "price" and spec.has("pad_right") else pad
	var vpad := 4.0
	if bool(spec.circle):
		vpad = 0.0
	if state_name == "pressed":
		box.content_margin_top = vpad + 2.0
		box.content_margin_bottom = 0.0
		box.shadow_size = 0
		box.shadow_offset = Vector2.ZERO
	else:
		box.content_margin_top = vpad
		box.content_margin_bottom = vpad
		if not locked and not bool(spec.ghost) and not bool(spec.circle) and state_name != "disabled":
			box.shadow_color = Color("0d0805")
			box.shadow_offset = Vector2(0, 3)
			box.shadow_size = 0
	if bool(spec.ghost):
		box.border_color = Color("b3a18c")
		box.set_border_width_all(2)
		box.draw_center = fill.a > 0.01
	elif seamless:
		box.set_border_width_all(0)
		box.shadow_size = 0
		box.shadow_offset = Vector2.ZERO
	elif not locked and state_name == "focus":
		box.border_color = Color("ffe14d")
		box.set_border_width_all(2)
	elif not locked and state_name != "disabled":
		box.border_color = OUTLINE
		box.set_border_width_all(2)
	if str(spec.indicator) == "left":
		box.border_color = Color("ffe14d")
		box.border_width_left = 3
	return box


static func _lock_glyph() -> Texture2D:
	var image := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var ink := OUTLINE
	for y in range(7, 16):
		for x in range(3, 15):
			image.set_pixel(x, y, ink)
	for y in range(3, 9):
		image.set_pixel(5, y, ink)
		image.set_pixel(6, y, ink)
		image.set_pixel(11, y, ink)
		image.set_pixel(12, y, ink)
	for x in range(5, 13):
		image.set_pixel(x, 3, ink)
		image.set_pixel(x, 4, ink)
	return ImageTexture.create_from_image(image)


static func face_center_y(button_height: float, pressed: bool) -> float:
	var top := float(PRESSED_TOP if pressed else FACE_TOP)
	var bottom := float(PRESSED_BOTTOM if pressed else FACE_BOTTOM)
	return top + (button_height - top - bottom) * 0.5


static func _buttons(theme: Theme, font_px: int) -> void:
	_install_flat(theme, "Button", "primary")
	theme.set_type_variation("SecondaryButton", "Button")
	_install_flat(theme, "SecondaryButton", "secondary")
	theme.set_type_variation("DangerButton", "Button")
	_install_flat(theme, "DangerButton", "danger")
	_install_flat(theme, "OptionButton", "secondary")
	_option_arrow(theme)
	_flat_primary(theme)
	_shop_price(theme, font_px)


static func _install_flat(theme: Theme, type_name: String, tier: String) -> void:
	var spec := _tier_spec(tier)
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := _tier_box(spec, state_name, tier, false)
		if type_name == "OptionButton":
			box.content_margin_right = 48
		theme.set_stylebox(state_name, type_name, box)
	theme.set_color("font_color", type_name, spec.color)
	theme.set_color("font_hover_color", type_name, spec.color)
	theme.set_color("font_pressed_color", type_name, spec.color)
	theme.set_color("font_focus_color", type_name, spec.color)
	theme.set_color("font_disabled_color", type_name, OUTLINE)
	theme.set_constant("outline_size", type_name, 0)
	var font: Font = (load(FONT_PATH) as Font) if bool(spec.lilita) else body_font(800)
	if font != null:
		theme.set_font("font", type_name, font)
	theme.set_font_size("font_size", type_name, int(spec.px))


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
	var tip := StyleBoxFlat.new()
	tip.bg_color = INK
	tip.border_color = OUTLINE
	tip.set_border_width_all(2)
	tip.set_corner_radius_all(16)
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


static func _hover_knob(source: Texture2D) -> Texture2D:
	if source == null:
		return null
	var image := source.get_image()
	if image == null:
		return source
	var copy := image.duplicate()
	if copy.is_compressed():
		copy.decompress()
	for y in copy.get_height():
		for x in copy.get_width():
			var px: Color = copy.get_pixel(x, y)
			if px.a < 0.05:
				continue
			var lit: Color = px.lightened(0.35)
			lit.a = px.a
			copy.set_pixel(x, y, lit)
	return ImageTexture.create_from_image(copy)


static func _slider(theme: Theme) -> void:
	var track := _tex("%s/bars/bar_track.png" % UI, 24, 24, 24, 24)
	theme.set_stylebox("slider", "HSlider", track)
	var fill := _tinted_bar("%s/bars/bar_fill_growth.png" % UI, 16, 16, 16, 16)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob := _kit_toggle("%s/controls/slider_knob.png" % UI)
	if knob != null:
		theme.set_icon("grabber", "HSlider", knob)
		theme.set_icon("grabber_highlight", "HSlider", _hover_knob(knob))


static func _tinted_bar(path: String, ml: int, mt: int, mr: int, mb: int) -> StyleBoxTexture:
	var box := _tex(path, ml, mt, mr, mb)
	var tinted := _kit_toggle(path)
	if tinted != null:
		box.texture = tinted
	return box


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
	theme.set_color("button_checked_color", "CheckButton", Color.WHITE)
	theme.set_color("button_unchecked_color", "CheckButton", Color.WHITE)
	var on := toggle_icon(true)
	var off := toggle_icon(false)
	if on != null:
		theme.set_icon("checked", "CheckButton", on)
		theme.set_icon("checked_disabled", "CheckButton", on)
	if off != null:
		theme.set_icon("unchecked", "CheckButton", off)
		theme.set_icon("unchecked_disabled", "CheckButton", off)


static func apply_toggle(check: CheckButton) -> void:
	if check == null:
		return
	var on := toggle_icon(true)
	var off := toggle_icon(false)
	if on != null:
		check.add_theme_icon_override("checked", on)
		check.add_theme_icon_override("checked_disabled", on)
	if off != null:
		check.add_theme_icon_override("unchecked", off)
		check.add_theme_icon_override("unchecked_disabled", off)
	check.add_theme_color_override("button_checked_color", Color.WHITE)
	check.add_theme_color_override("button_unchecked_color", Color.WHITE)


static func toggle_icon(on: bool) -> Texture2D:
	var file := "toggle_on.png" if on else "toggle_off.png"
	return _kit_toggle("%s/controls/%s" % [UI, file])


static func _flat_primary(theme: Theme) -> void:
	theme.set_type_variation("PrimaryFlat", "Button")
	_install_flat(theme, "PrimaryFlat", "primary")


static func _shop_price(theme: Theme, font_px: int) -> void:
	theme.set_type_variation("ShopPriceButton", "Button")
	var side := maxi(8, int(ceil(12.0 * float(font_px) / ShellLayout.BASE_FONT)))
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = PRICE_FACE_LOCKED if state_name == "disabled" else PRICE_FACE
		box.set_corner_radius_all(12)
		box.content_margin_left = side
		box.content_margin_right = side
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
	var icon_full := Color(1, 1, 1, 1)
	for icon_color in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
		theme.set_color(icon_color, "ShopPriceButton", icon_full)
	theme.set_color("icon_disabled_color", "ShopPriceButton", Color(1, 1, 1, 0.6))


static func contrast_ratio(a: Color, b: Color) -> float:
	var l1 := _relative_luma(a)
	var l2 := _relative_luma(b)
	var hi := maxf(l1, l2)
	var lo := minf(l1, l2)
	return (hi + 0.05) / (lo + 0.05)


static func _relative_luma(color: Color) -> float:
	var lin := color.srgb_to_linear()
	return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b


static func _kit_toggle(path: String) -> Texture2D:
	var source := load(path) as Texture2D
	if source == null:
		return null
	var image := source.get_image()
	if image == null:
		image = Image.new()
		if image.load(path) != OK:
			return source
	var copy := Image.create(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	var dark := Color("3a2a1c")
	var light := Color("f8efda")
	for y in image.get_height():
		for x in image.get_width():
			var px := image.get_pixel(x, y)
			if px.a < 0.05:
				copy.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			if px.g <= px.r + 0.08 and px.g <= px.b + 0.08:
				copy.set_pixel(x, y, px)
				continue
			var lum := 0.2126 * px.r + 0.7152 * px.g + 0.0722 * px.b
			var t := clampf((lum - 0.12) / 0.62, 0.0, 1.0)
			var next := dark.lerp(light, t)
			next.a = px.a
			copy.set_pixel(x, y, next)
	return ImageTexture.create_from_image(copy)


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
