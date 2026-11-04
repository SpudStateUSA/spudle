extends Control
class_name RaidPicker

signal march(town_id: String, squad: Dictionary)
signal closed

var catalog: Catalog
var state: FarmState
var settings: GameSettings
var _town := ""
var _squad: Dictionary = {}
var _card: Panel
var _towns: VBoxContainer
var _detail: VBoxContainer
var _squad_box: VBoxContainer
var _march: Button
var _town_column: VBoxContainer


func open(next_catalog: Catalog, next_state: FarmState, next_settings: GameSettings) -> void:
	catalog = next_catalog
	state = next_state
	settings = next_settings
	_squad = {}
	_town = ""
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


func _build() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_STOP
	add_child(dim)
	_card = Panel.new()
	_card.set_anchors_preset(PRESET_CENTER)
	_card.offset_left = -460
	_card.offset_top = -320
	_card.offset_right = 460
	_card.offset_bottom = 320
	add_child(_card)
	var columns := HBoxContainer.new()
	columns.set_anchors_preset(PRESET_FULL_RECT)
	columns.offset_left = 28
	columns.offset_top = 24
	columns.offset_right = -28
	columns.offset_bottom = -24
	columns.add_theme_constant_override("separation", 16)
	_card.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(320, 0)
	left.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_child(left)
	_town_column = left
	var title := Label.new()
	title.text = "Nearby towns"
	title.add_theme_color_override("font_color", Color("f0e2c8"))
	left.add_child(title)
	_towns = VBoxContainer.new()
	_towns.size_flags_vertical = SIZE_EXPAND_FILL
	left.add_child(_towns)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_child(right)
	_detail = VBoxContainer.new()
	_detail.size_flags_vertical = SIZE_EXPAND_FILL
	right.add_child(_detail)
	_squad_box = VBoxContainer.new()
	right.add_child(_squad_box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(row)
	var back := Button.new()
	back.name = "RaidClose"
	back.text = "Stay home"
	back.theme_type_variation = &"SecondaryButton"
	back.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	row.add_child(back)
	_march = Button.new()
	_march.name = "MarchButton"
	_march.text = "March"
	_march.theme_type_variation = &"BattleButton"
	_march.pressed.connect(_emit_march)
	row.add_child(_march)


func _fill() -> void:
	for child in _towns.get_children():
		child.queue_free()
	for child in _detail.get_children():
		child.queue_free()
	for child in _squad_box.get_children():
		child.queue_free()
	var groups: Array = catalog.regions
	if groups.is_empty():
		groups = [{"id": "towns", "name": "Towns", "blurb": "", "towns": []}]
		for town in catalog.towns:
			groups[0].towns.append(str(town.get("id", "")))
	for region in groups:
		var heading := Label.new()
		heading.name = "Region_" + str(region.get("id", ""))
		var title := str(region.get("name", ""))
		if str(region.get("modifier", "none")) == "reward_brains":
			title += "  · brains x%s" % str(region.get("mult", 1))
		elif str(region.get("modifier", "none")) == "reward_coins":
			title += "  · coins x%s" % str(region.get("mult", 1))
		elif str(region.get("modifier", "none")) == "defender_hp":
			title += "  · tougher x%s" % str(region.get("mult", 1))
		heading.text = title
		heading.add_theme_color_override("font_color", Color("f0e2c8"))
		_towns.add_child(heading)
		for town_id in region.towns:
			var town := Raid.town_by_id(catalog, str(town_id))
			if town.is_empty():
				continue
			var id := str(town.get("id", ""))
			var button := Button.new()
			button.name = "Town_" + id
			var town_name := str(town.get("name", id))
			var open_town := Raid.town_unlocked(catalog, state, town)
			button.text = town_name if open_town else "Locked. " + town_name
			button.disabled = not open_town
			button.theme_type_variation = &"SecondaryButton"
			button.pressed.connect(_select_town.bind(id))
			_towns.add_child(button)
			if not open_town:
				var lock := Label.new()
				lock.name = "Lock_" + id
				lock.theme_type_variation = "LockLine"
				lock.text = Regions.lock_text(catalog, state, town)
				lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lock.clip_text = false
				_towns.add_child(lock)
	var town := Raid.town_by_id(catalog, _town)
	if town.is_empty():
		_march.disabled = true
		return
	var heading := Label.new()
	heading.text = str(town.get("name", ""))
	heading.add_theme_color_override("font_color", Color("f0e2c8"))
	_detail.add_child(heading)
	var blurb := Label.new()
	blurb.text = str(town.get("blurb", ""))
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.add_theme_color_override("font_color", Color("b3a18c"))
	_detail.add_child(blurb)
	var rewards := Regions.pay(catalog, town, true)
	var pay := Label.new()
	pay.text = "If it goes well: %s brains, %s coins." % [str(rewards.brains), str(rewards.coins)]
	pay.add_theme_color_override("font_color", Color("f0e2c8"))
	_detail.add_child(pay)
	for defender in town.defenders:
		var type_id := str(defender.get("type", ""))
		var line := Label.new()
		line.text = "%s x%s" % [_type_name(type_id), str(defender.get("count", 0))]
		line.add_theme_color_override("font_color", Color("b3a18c"))
		_detail.add_child(line)
	var cap := int(catalog.rules.battle.squad_size)
	var note := Label.new()
	note.text = "Pile %d. Squad %d of %d." % [Raid.army_total(state), _squad_total(), cap]
	note.add_theme_color_override("font_color", Color("f0e2c8"))
	_squad_box.add_child(note)
	for row in catalog.zombie_types:
		if not bool(row.get("playable", false)):
			continue
		var id := str(row.get("id", ""))
		var have := int(state.army.get(id, 0))
		if have <= 0 and int(_squad.get(id, 0)) <= 0:
			continue
		var line := HBoxContainer.new()
		var name_label := Label.new()
		name_label.text = str(row.get("name", id))
		name_label.size_flags_horizontal = SIZE_EXPAND_FILL
		name_label.add_theme_color_override("font_color", Color("f0e2c8"))
		line.add_child(name_label)
		var minus := Button.new()
		minus.name = "SquadMinus_" + id
		minus.text = "-"
		minus.theme_type_variation = &"SecondaryButton"
		minus.disabled = int(_squad.get(id, 0)) <= 0
		minus.pressed.connect(_change.bind(id, -1))
		line.add_child(minus)
		var count := Label.new()
		count.text = str(int(_squad.get(id, 0)))
		count.custom_minimum_size = Vector2(36, 0)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.add_theme_color_override("font_color", Color("f0e2c8"))
		line.add_child(count)
		var plus := Button.new()
		plus.name = "SquadPlus_" + id
		plus.text = "+"
		plus.theme_type_variation = &"SecondaryButton"
		plus.disabled = _squad_total() >= cap or int(_squad.get(id, 0)) >= have
		plus.pressed.connect(_change.bind(id, 1))
		line.add_child(plus)
		_squad_box.add_child(line)
	_march.disabled = _squad_total() < 1 or not Raid.town_unlocked(catalog, state, town)


func _fit_card() -> void:
	var font_px := get_theme_default_font_size()
	if font_px < 1:
		font_px = 28
	var box := ShellLayout.big_card(font_px)
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 0.5
	_card.anchor_bottom = 0.5
	_card.offset_left = -box.x * 0.5
	_card.offset_right = box.x * 0.5
	_card.offset_top = -box.y * 0.5
	_card.offset_bottom = box.y * 0.5
	_card.custom_minimum_size = box
	if _town_column != null:
		_town_column.custom_minimum_size.x = ShellLayout.town_column(font_px)


func _select_town(id: String) -> void:
	_town = id
	_fill()


func _change(id: String, delta: int) -> void:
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
	_fill()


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


func _type_name(id: String) -> String:
	for row in catalog.zombie_types:
		if str(row.get("id", "")) == id:
			return str(row.get("name", id))
	return id
