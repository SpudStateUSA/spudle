extends Control
class_name RaidPicker

signal march(town_id: String, squad: Dictionary)
signal closed
signal town_chosen
signal fighter_added

const MODAL_POS := Vector2(360, 120)
const MODAL_SIZE := Vector2(1200, 820)
const PAD := 32.0
const HEADER_H := 72.0
const FOOTER_H := 64.0

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var _town := ""
var _town_picked := false
var _squad: Dictionary = {}
var _card: Panel
var _towns: VBoxContainer
var _detail: VBoxContainer
var _squad_box: VBoxContainer
var _hint: Label
var _march: Button


func open(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	_squad = {}
	_town = ""
	_town_picked = false
	for town in catalog.towns:
		if Raid.town_unlocked(catalog, state, town):
			_town = str(town.get("id", ""))
			break
	if _card == null:
		_build()
	visible = true
	_fill()
	_fit_card()
	PanelMotion.reveal(_card, settings)


func try_march() -> void:
	if _march == null or _march.disabled:
		return
	_emit_march()


func fill_for_pose() -> void:
	if catalog == null or state == null:
		return
	var cap := int(catalog.rules.battle.squad_size)
	_squad = {}
	var left := cap
	for row in catalog.zombie_types:
		if typeof(row) != TYPE_DICTIONARY or not bool(row.get("playable", false)):
			continue
		var id := str(row.get("id", ""))
		var have := int(state.army.get(id, 0))
		if have < 1 or left < 1:
			continue
		var take := mini(have, left)
		_squad[id] = take
		left -= take
	_fill()


func _build() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "RaidScrim"
	dim.color = ShellTheme.SCRIM
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_STOP
	add_child(dim)
	_card = Panel.new()
	_card.name = "RaidCard"
	_card.position = MODAL_POS
	_card.size = MODAL_SIZE
	_card.custom_minimum_size = MODAL_SIZE
	add_child(_card)
	var header := HBoxContainer.new()
	header.name = "RaidHeader"
	header.position = Vector2(PAD, PAD)
	header.size = Vector2(MODAL_SIZE.x - PAD * 2.0, HEADER_H)
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(header)
	var title := Label.new()
	title.name = "RaidTitle"
	title.text = "Raid the towns"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lilita(title, 40, Color("f8efda"))
	header.add_child(title)
	var header_close := Button.new()
	header_close.name = "RaidHeaderClose"
	header_close.text = "X"
	ShellTheme.paint(header_close, "icon", "X")
	header_close.pressed.connect(_close)
	header.add_child(header_close)
	var body_top := PAD + HEADER_H
	var body_h := MODAL_SIZE.y - PAD - HEADER_H - 16.0 - FOOTER_H - PAD
	var columns := HBoxContainer.new()
	columns.name = "RaidColumns"
	columns.position = Vector2(PAD, body_top)
	columns.size = Vector2(MODAL_SIZE.x - PAD * 2.0, body_h)
	columns.add_theme_constant_override("separation", 20)
	_card.add_child(columns)
	var left_scroll := ScrollContainer.new()
	left_scroll.name = "TownScroll"
	left_scroll.custom_minimum_size = Vector2(220, 0)
	left_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(left_scroll)
	_towns = VBoxContainer.new()
	_towns.name = "TownList"
	_towns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_towns.add_theme_constant_override("separation", 8)
	left_scroll.add_child(_towns)
	var right_scroll := ScrollContainer.new()
	right_scroll.name = "RaidDetailScroll"
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.custom_minimum_size = Vector2(360, 0)
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(right_scroll)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	right_scroll.add_child(right)
	_detail = VBoxContainer.new()
	_detail.name = "RaidDetail"
	_detail.add_theme_constant_override("separation", 8)
	right.add_child(_detail)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	right.add_child(gap)
	_squad_box = VBoxContainer.new()
	_squad_box.name = "SquadList"
	_squad_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_squad_box.add_theme_constant_override("separation", 0)
	right.add_child(_squad_box)
	var footer := HBoxContainer.new()
	footer.name = "RaidFooter"
	footer.position = Vector2(PAD, MODAL_SIZE.y - PAD - FOOTER_H)
	footer.size = Vector2(MODAL_SIZE.x - PAD * 2.0, FOOTER_H)
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	_card.add_child(footer)
	_hint = Label.new()
	_hint.name = "SquadHint"
	_hint.text = "Add a crew member to march."
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ShellTheme.style_body(_hint, 18, false, Color("b3a18c"))
	footer.add_child(_hint)
	var back := Button.new()
	back.name = "RaidClose"
	ShellTheme.paint(back, "secondary", "Stay home")
	back.pressed.connect(_close)
	footer.add_child(back)
	_march = Button.new()
	_march.name = "MarchButton"
	ShellTheme.paint(_march, "primary", "March")
	_march.pressed.connect(_emit_march)
	footer.add_child(_march)
	_fit_card()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_card()


func _fit_card() -> void:
	if _card == null:
		return
	var avail := size
	if avail.x < 200.0 or avail.y < 200.0:
		return
	var card_size := Vector2(minf(MODAL_SIZE.x, avail.x - 48.0), minf(MODAL_SIZE.y, avail.y - 48.0))
	var card_pos := MODAL_POS
	if card_pos.x + card_size.x > avail.x or card_pos.y + card_size.y > avail.y:
		card_pos = (avail - card_size) * 0.5
	_card.position = card_pos
	_card.size = card_size
	_card.custom_minimum_size = card_size
	var header := _card.find_child("RaidHeader", true, false) as Control
	if header != null:
		header.position = Vector2(PAD, PAD)
		header.size = Vector2(card_size.x - PAD * 2.0, HEADER_H)
	var columns := _card.find_child("RaidColumns", true, false) as Control
	var body_top := PAD + HEADER_H
	var body_h := card_size.y - PAD - HEADER_H - 16.0 - FOOTER_H - PAD
	if columns != null:
		columns.position = Vector2(PAD, body_top)
		columns.custom_minimum_size = Vector2(0, 0)
		columns.size = Vector2(card_size.x - PAD * 2.0, maxf(80.0, body_h))
		columns.clip_contents = false
	var footer := _card.find_child("RaidFooter", true, false) as Control
	if footer != null:
		footer.position = Vector2(PAD, card_size.y - PAD - FOOTER_H)
		footer.size = Vector2(card_size.x - PAD * 2.0, FOOTER_H)


func _fill() -> void:
	_clear(_towns)
	_clear(_detail)
	_clear(_squad_box)
	var groups: Array = catalog.regions
	if groups.is_empty():
		groups = [{"id": "towns", "name": "Towns", "blurb": "", "towns": []}]
		for town in catalog.towns:
			groups[0].towns.append(str(town.get("id", "")))
	for region in groups:
		var heading := Label.new()
		heading.name = "Region_" + str(region.get("id", ""))
		heading.text = str(region.get("name", ""))
		heading.custom_minimum_size = Vector2(0, 40)
		_lilita(heading, 22, Color("b3a18c"))
		_towns.add_child(heading)
		for town_id in region.towns:
			var town := Raid.town_by_id(catalog, str(town_id))
			if town.is_empty():
				continue
			_add_town(town)
	var town := Raid.town_by_id(catalog, _town)
	if town.is_empty():
		_march.disabled = true
		_hint.visible = true
		return
	var name := Label.new()
	name.name = "RaidTownName"
	name.text = str(town.get("name", ""))
	_lilita(name, 28, Color("f8efda"))
	_detail.add_child(name)
	var blurb := Label.new()
	blurb.name = "RaidFlavor"
	blurb.text = _clip(str(town.get("blurb", "")), 45)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ShellTheme.style_body(blurb, 18, false, Color("f8efda"))
	_use_weight(blurb, 600)
	_detail.add_child(blurb)
	var rewards := Regions.pay(catalog, town, true)
	var pay_row := HBoxContainer.new()
	pay_row.add_theme_constant_override("separation", 8)
	_detail.add_child(pay_row)
	pay_row.add_child(_icon("res://assets/ui/icons/glyph_brain.png"))
	var pay := Label.new()
	pay.name = "RaidRewards"
	pay.text = "%s brains · %s coins" % [_amount(float(rewards.brains)), _amount(float(rewards.coins))]
	pay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ShellTheme.style_body(pay, 22, true, Color("ffe14d"))
	_use_weight(pay, 800)
	pay_row.add_child(pay)
	pay_row.add_child(_icon("res://assets/ui/icons/glyph_coin.png"))
	var region := Regions.for_town(catalog, _town)
	var modifier := str(region.get("modifier", "none"))
	if modifier != "" and modifier != "none":
		var chip := Label.new()
		chip.name = "RaidModifier"
		chip.text = _modifier_text(modifier, float(region.get("mult", 1)))
		ShellTheme.style_body(chip, 18, false, Color("f8efda"))
		_detail.add_child(chip)
	var cap := int(catalog.rules.battle.squad_size)
	var squad_head := HBoxContainer.new()
	squad_head.add_theme_constant_override("separation", 12)
	_squad_box.add_child(squad_head)
	var squad_title := Label.new()
	squad_title.name = "SquadHeader"
	squad_title.text = "Squad %d/%d" % [_squad_total(), cap]
	_lilita(squad_title, 22, Color("f8efda"))
	squad_head.add_child(squad_title)
	var pile := Label.new()
	pile.name = "PileChip"
	pile.text = "Available %d" % Raid.army_total(state)
	ShellTheme.style_body(pile, 18, false, Color("b3a18c"))
	squad_head.add_child(pile)
	var unit_scroll := ScrollContainer.new()
	unit_scroll.name = "UnitScroll"
	unit_scroll.custom_minimum_size = Vector2(0, 48 * 5)
	unit_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	unit_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_squad_box.add_child(unit_scroll)
	var units := VBoxContainer.new()
	units.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_scroll.add_child(units)
	for row in catalog.zombie_types:
		if typeof(row) != TYPE_DICTIONARY or not bool(row.get("playable", false)):
			continue
		var id := str(row.get("id", ""))
		var have := int(state.army.get(id, 0))
		if have <= 0 and int(_squad.get(id, 0)) <= 0:
			continue
		units.add_child(_unit_row(row, id, have, cap))
	var open_town := Raid.town_unlocked(catalog, state, town)
	_march.disabled = _squad_total() < 1 or not open_town
	_hint.visible = _squad_total() < 1
	layout_lists()


func layout_lists() -> void:
	var town_scroll := find_child("TownScroll", true, false) as ScrollContainer
	_snap_scroll(_towns, town_scroll, 8.0)
	var unit_scroll := find_child("UnitScroll", true, false) as ScrollContainer
	var units: Container = null
	if unit_scroll != null and unit_scroll.get_child_count() > 0:
		units = unit_scroll.get_child(0) as Container
	_snap_scroll(units, unit_scroll, 0.0)


func _snap_scroll(box: Container, scroll: ScrollContainer, gap: float) -> void:
	if box == null or scroll == null:
		return
	var heights := PackedFloat32Array()
	for child in box.get_children():
		var row := child as Control
		if row == null:
			continue
		heights.append(maxf(row.custom_minimum_size.y, row.get_combined_minimum_size().y))
	var avail := scroll.size.y
	if avail < 48.0:
		avail = scroll.custom_minimum_size.y
	if avail < 48.0:
		avail = 240.0
	var span := ShellLayout.snapped_row_span(heights, gap, avail)
	if span < 1.0:
		return
	scroll.custom_minimum_size.y = span
	scroll.size.y = span
	scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func _add_town(town: Dictionary) -> void:
	var id := str(town.get("id", ""))
	var open_town := Raid.town_unlocked(catalog, state, town)
	var selected := open_town and id == _town
	var button := Button.new()
	button.name = "Town_" + id
	button.text = str(town.get("name", id))
	button.disabled = not open_town
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var tier := "row_locked" if not open_town else ("row_on" if selected else "row")
	ShellTheme.paint(button, tier, button.text)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if open_town:
		button.pressed.connect(_select_town.bind(id))
	_towns.add_child(button)
	if open_town:
		return
	var lock := Label.new()
	lock.name = "Lock_" + id
	lock.text = Regions.lock_text(catalog, state, town)
	lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lock.clip_text = false
	ShellTheme.style_body(lock, 18, true, Color("b3a18c"))
	_towns.add_child(lock)


func _unit_row(row: Dictionary, id: String, have: int, cap: int) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.custom_minimum_size = Vector2(0, 48)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.clip_contents = false
	line.add_theme_constant_override("separation", 8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var bust_tex := RosterPortrait.texture(catalog, id)
	RosterPortrait.mount_frame(line, bust_tex, id, 32, RoleRoster.uses_bust(id))
	var name_label := Label.new()
	name_label.text = str(row.get("name", id))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.clip_text = false
	ShellTheme.style_body(name_label, ShellTheme.BODY_LG, true, Color("f8efda"))
	line.add_child(name_label)
	var minus := Button.new()
	minus.name = "SquadMinus_" + id
	minus.text = "-"
	minus.disabled = int(_squad.get(id, 0)) <= 0
	minus.pressed.connect(_change.bind(id, -1))
	ShellTheme.style_stepper(minus)
	line.add_child(minus)
	var count := Label.new()
	count.text = str(int(_squad.get(id, 0)))
	count.custom_minimum_size = Vector2(40, 36)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lilita(count, 22, Color("f8efda"))
	line.add_child(count)
	var plus := Button.new()
	plus.name = "SquadPlus_" + id
	plus.text = "+"
	plus.disabled = _squad_total() >= cap or int(_squad.get(id, 0)) >= have
	plus.pressed.connect(_change.bind(id, 1))
	ShellTheme.style_stepper(plus)
	line.add_child(plus)
	return line


func _close() -> void:
	visible = false
	closed.emit()


func chosen_town() -> String:
	return _town


func player_picked_town() -> bool:
	return _town_picked


func fighter_count() -> int:
	return _squad_total()


func _select_town(id: String) -> void:
	_town_picked = true
	_town = id
	town_chosen.emit()
	# Rebuild after the pressed signal returns. Freeing the clicked row mid-signal
	# locks the button and drops the click.
	call_deferred("_fill")


func _change(id: String, delta: int) -> void:
	var before := _squad_total()
	var have := int(state.army.get(id, 0))
	var next := clampi(int(_squad.get(id, 0)) + delta, 0, have)
	var others := _squad_total() - int(_squad.get(id, 0))
	var cap := int(catalog.rules.battle.squad_size)
	if others + next > cap:
		next = cap - others
	if next <= 0:
		_squad.erase(id)
	else:
		_squad[id] = next
	if _squad_total() > before:
		fighter_added.emit()
	call_deferred("_fill")


func _emit_march() -> void:
	if _march.disabled:
		return
	var squad := _squad.duplicate(true)
	visible = false
	march.emit(_town, squad)


func _squad_total() -> int:
	var total := 0
	for key in _squad.keys():
		total += int(_squad[key])
	return total


func _clear(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		node.remove_child(child)
		child.free()


func _use_weight(label: Label, weight: int) -> void:
	var font := ShellTheme.body_font(weight)
	if font == null:
		return
	label.add_theme_font_override("font", font)
	if label.label_settings != null:
		label.label_settings.font = font


func _lilita(label: Label, px: int, color: Color) -> void:
	ShellTheme.style_sized(label, px, color, true)


func _lilita_button(button: Button, px: int) -> void:
	var font := load(ShellTheme.FONT_PATH) as Font
	if font != null:
		button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", px)
	button.add_theme_color_override("font_color", Color("f8efda"))
	button.add_theme_color_override("font_hover_color", Color("f8efda"))
	button.add_theme_color_override("font_pressed_color", Color("f8efda"))
	button.add_theme_color_override("font_disabled_color", Color("150801"))
	button.add_theme_constant_override("outline_size", 0)


func _nunito(control: Control, px: int, bold: bool) -> void:
	var font := ShellTheme.body_font(700 if bold else 400)
	if font != null and control is Button:
		(control as Button).add_theme_font_override("font", font)
		(control as Button).add_theme_font_size_override("font_size", px)
	elif font != null and control is Label:
		(control as Label).add_theme_font_override("font", font)
		(control as Label).add_theme_font_size_override("font_size", px)


func _icon(path: String) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load(path)
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return icon


func _amount(value: float) -> String:
	if is_equal_approx(value, round(value)):
		return str(int(round(value)))
	return str(snapped(value, 0.1))


func _modifier_text(modifier: String, mult: float) -> String:
	var shown := _amount(mult)
	if modifier == "reward_brains":
		return "Brains x%s" % shown
	if modifier == "reward_coins":
		return "Coins x%s" % shown
	if modifier == "defender_hp":
		return "Tougher x%s" % shown
	return modifier


func _clip(text: String, limit: int) -> String:
	if text.length() <= limit:
		return text
	return text.substr(0, limit)
