extends Control
class_name BattleView

signal finished(sim: Dictionary)
signal dismissed
signal hit_landed

var catalog: Catalog
var settings: GameSettings
var sim: Dictionary = {}
var paused := false
var hold := false
var _town_name := ""
var _speed_i := 0
var _accum := 0.0
var _want_rally := false
var _want_cheer := false
var _sent := false
var _frames: Dictionary = {}
var _sprites: Dictionary = {}
var _field: Control
var _ground: ColorRect
var _results_dim: ColorRect
var _time: Label
var _rally: Button
var _cheer: Button
var _speed: Button
var _results: Panel
var _results_title: Label
var _results_grid: GridContainer


func begin(next_catalog: Catalog, next_settings: GameSettings, next_sim: Dictionary, town_name: String) -> void:
	catalog = next_catalog
	settings = next_settings
	sim = next_sim
	_town_name = town_name
	_speed_i = 0
	_accum = 0.0
	_want_rally = false
	_want_cheer = false
	_sent = false
	paused = false
	hold = false
	if _field == null:
		_build()
	visible = true
	_set_results_visible(false)
	_speed.text = "Speed %sx" % str(_speeds()[0])
	_fit_top_bar()
	_spawn()
	_sync(false)


func showing_results() -> bool:
	return _results != null and _results.visible


func skip() -> void:
	if sim.is_empty():
		return
	if str(sim.outcome) == "":
		BattleSim.resolve(sim)
	_sync(false)
	_emit_finished()


func step_for_pose() -> void:
	if sim.is_empty() or str(sim.get("outcome", "")) != "":
		return
	BattleSim.tick(sim, float(sim.tick_seconds), {})
	_sync(true)


func press_rally() -> void:
	if sim.is_empty() or float(sim.rally_cd) > 0.0 or str(sim.outcome) != "":
		return
	_want_rally = true


func press_cheer() -> void:
	if sim.is_empty() or float(sim.cheer_cd) > 0.0:
		return
	_want_cheer = true


func cycle_speed() -> void:
	var speeds := _speeds()
	_speed_i = (_speed_i + 1) % speeds.size()
	_speed.text = "Speed %sx" % str(speeds[_speed_i])
	_fit_top_bar()


func show_results(receipt: Dictionary) -> void:
	if _field == null:
		_build()
	visible = true
	_set_results_visible(true)
	var won := str(receipt.get("outcome", "")) == "win"
	var name := _town_name
	if name == "":
		var town := Raid.town_by_id(catalog, str(receipt.get("town_id", "")))
		name = str(town.get("name", "The town"))
	_results_title.text = "%s yields." % name if won else "%s kept its snacks." % name
	ShellTheme.style_panel_header(_results_title)
	_clear_results()
	_add_result_row("Brains", "+%s" % BigNumber.format(float(receipt.get("brains", 0)), settings.number_format))
	_add_result_row("Coins", "+%s" % BigNumber.format(float(receipt.get("coins", 0)), settings.number_format))
	_add_result_row("Still shambling", _names(receipt.get("survivors", {})))
	_add_result_row("Back in the dirt", _names(receipt.get("fallen", {})))
	var unlocked := str(receipt.get("unlocked", ""))
	if unlocked != "":
		var next := Raid.town_by_id(catalog, unlocked)
		_add_result_row("Next gate", str(next.get("name", unlocked)))
	var font_px := get_theme_default_font_size()
	if font_px < 1:
		font_px = 28
	_wrap_result_labels(ShellLayout.reading_width(font_px))
	ShellLayout.center_on(_results, ShellLayout.reading_width(font_px))
	PanelMotion.reveal(_results, settings)


func _process(delta: float) -> void:
	if hold or sim.is_empty() or not visible or paused or showing_results():
		return
	if str(sim.outcome) != "":
		_sync(false)
		_emit_finished()
		return
	var scale := float(_speeds()[_speed_i])
	_accum += delta * scale
	var tick := float(sim.tick_seconds)
	var steps := 0
	while _accum >= tick and steps < 8 and str(sim.outcome) == "":
		_accum -= tick
		var commands := {"rally": _want_rally, "cheer": _want_cheer}
		_want_rally = false
		_want_cheer = false
		var rally_ready := float(sim.rally_cd) <= 0.0
		BattleSim.tick(sim, tick, commands)
		if bool(commands.rally) and rally_ready and float(sim.rally_left) > 0.0:
			_shake()
		_sync(true)
		steps += 1
	if str(sim.outcome) != "":
		_emit_finished()


func _build() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.name = "BattleBackground"
	bg.color = ShellTheme.SCENE_BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	_field = Control.new()
	_field.name = "BattleField"
	_field.set_anchors_preset(PRESET_FULL_RECT)
	_field.mouse_filter = MOUSE_FILTER_IGNORE
	_field.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_field)
	_ground = ColorRect.new()
	_ground.color = ShellTheme.LANE
	_ground.name = "BattleLane"
	_ground.anchor_left = 0.08
	_ground.anchor_right = 0.92
	_ground.anchor_top = 0.70
	_ground.anchor_bottom = 0.78
	_ground.mouse_filter = MOUSE_FILTER_IGNORE
	_field.add_child(_ground)
	if not resized.is_connected(_on_resized):
		resized.connect(_on_resized)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 28)
	add_child(margin)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.size_flags_vertical = SIZE_EXPAND_FILL
	column.mouse_filter = MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	column.add_child(bar)
	var title := Label.new()
	title.name = "BattleTown"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color("f0e2c8"))
	bar.add_child(title)
	_time = Label.new()
	_time.name = "BattleTime"
	_time.add_theme_color_override("font_color", Color("b3a18c"))
	bar.add_child(_time)
	_rally = Button.new()
	_rally.name = "RallyButton"
	_rally.theme_type_variation = &"SecondaryButton"
	_rally.pressed.connect(press_rally)
	bar.add_child(_rally)
	_cheer = Button.new()
	_cheer.name = "CheerButton"
	_cheer.theme_type_variation = &"SecondaryButton"
	_cheer.pressed.connect(press_cheer)
	bar.add_child(_cheer)
	_speed = Button.new()
	_speed.name = "SpeedButton"
	_speed.theme_type_variation = &"SecondaryButton"
	_speed.pressed.connect(cycle_speed)
	bar.add_child(_speed)
	var skip_button := Button.new()
	skip_button.name = "SkipButton"
	skip_button.text = "Skip"
	skip_button.theme_type_variation = &"SecondaryButton"
	skip_button.pressed.connect(skip)
	bar.add_child(skip_button)
	_results_dim = ColorRect.new()
	_results_dim.color = ShellTheme.SCRIM
	_results_dim.set_anchors_preset(PRESET_FULL_RECT)
	_results_dim.visible = false
	_results_dim.mouse_filter = MOUSE_FILTER_STOP
	_results_dim.z_index = 30
	add_child(_results_dim)
	_results = Panel.new()
	_results.name = "ResultsCard"
	_results.visible = false
	_results.z_index = 40
	_results.set_anchors_preset(PRESET_CENTER)
	_results.offset_left = -280
	_results.offset_top = -190
	_results.offset_right = 280
	_results.offset_bottom = 190
	_results.mouse_filter = MOUSE_FILTER_STOP
	add_child(_results)
	var results_margin := MarginContainer.new()
	results_margin.set_anchors_preset(PRESET_FULL_RECT)
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		results_margin.add_theme_constant_override(side, 24)
	_results.add_child(results_margin)
	var results_column := VBoxContainer.new()
	results_column.size_flags_horizontal = SIZE_EXPAND_FILL
	results_column.size_flags_vertical = SIZE_EXPAND_FILL
	results_column.add_theme_constant_override("separation", 16)
	results_margin.add_child(results_column)
	_results_title = Label.new()
	_results_title.name = "ResultsTitle"
	_results_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_results_title.clip_text = false
	ShellTheme.style_panel_header(_results_title)
	results_column.add_child(_results_title)
	_results_grid = GridContainer.new()
	_results_grid.name = "ResultsGrid"
	_results_grid.columns = 2
	_results_grid.size_flags_horizontal = SIZE_EXPAND_FILL
	_results_grid.add_theme_constant_override("h_separation", 24)
	_results_grid.add_theme_constant_override("v_separation", 8)
	results_column.add_child(_results_grid)
	var dismiss := Button.new()
	dismiss.name = "ResultsDismiss"
	dismiss.text = "Back"
	dismiss.pressed.connect(func() -> void:
		visible = false
		dismissed.emit()
	)
	ShellTheme.pin_kit_height(dismiss)
	results_column.add_child(dismiss)


func _set_results_visible(show_card: bool) -> void:
	if _results_dim != null:
		_results_dim.visible = show_card
	if _results != null:
		_results.visible = show_card


func _clear_results() -> void:
	if _results_grid == null:
		return
	for child in _results_grid.get_children():
		_results_grid.remove_child(child)
		child.free()


func _add_result_row(label_text: String, value_text: String) -> void:
	if _results_grid == null:
		return
	var label := Label.new()
	label.name = "ResultsLabel"
	label.text = label_text
	label.size_flags_horizontal = SIZE_SHRINK_BEGIN
	ShellTheme.style_body(label, 18, true, Color("b3a18c"))
	_results_grid.add_child(label)
	var value := Label.new()
	value.name = "ResultsValue"
	value.text = value_text
	value.size_flags_horizontal = SIZE_EXPAND_FILL
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ShellTheme.style_body(value, 18, true, ShellTheme.INK)
	_results_grid.add_child(value)


func _on_resized() -> void:
	_sync(false)


func _spawn() -> void:
	for child in _field.get_children():
		if child is AnimatedSprite2D:
			child.queue_free()
	_sprites.clear()
	var hero := _field.get_node_or_null("HeroRig") as CutoutRig
	if hero == null:
		hero = CutoutRig.new()
		hero.name = "HeroRig"
		_field.add_child(hero)
		hero.build()
	var title := get_node_or_null("BattleTown")
	if title == null:
		title = find_child("BattleTown", true, false)
	if title is Label:
		(title as Label).text = _town_name
	_rally.text = str(catalog.rules.battle.rally.name)
	_cheer.text = str(catalog.rules.battle.cheer.name)
	if not sim.has("units"):
		return
	for unit in sim.units:
		var type_id := str(unit.type_id)
		var frames := _frames_for(type_id)
		var sprite := AnimatedSprite2D.new()
		sprite.name = "Fighter%d" % int(unit.uid)
		sprite.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.sprite_frames = frames
		sprite.centered = true
		if frames != null and frames.has_animation("idle"):
			sprite.play("idle")
		sprite.animation_finished.connect(_on_anim_finished.bind(sprite))
		_field.add_child(sprite)
		_sprites[int(unit.uid)] = sprite


func _sync(from_tick: bool) -> void:
	if _field == null or sim.is_empty() or not sim.has("lane_length"):
		return
	var rules: Dictionary = catalog.rules.battle
	var lane := float(sim.lane_length)
	var layout := float(rules.sprite_layout)
	var width := size.x
	var height := size.y
	_time.text = "%ss" % str(int(float(sim.time)))
	_rally.disabled = float(sim.rally_cd) > 0.0 or _want_rally
	_cheer.disabled = float(sim.cheer_cd) > 0.0 or _want_cheer
	if width < 10.0 or height < 10.0:
		return
	var flash := not settings.reduced_flashing
	for unit in sim.units:
		var uid := int(unit.uid)
		var sprite := _sprites.get(uid) as AnimatedSprite2D
		if sprite == null:
			continue
		var row := _type_row(str(unit.type_id))
		var frame_size := float(row.get("animations", {}).get("frame_size", 256))
		var pivot: Array = row.get("animations", {}).get("pivot", [frame_size * 0.5, frame_size])
		var s := layout / frame_size
		var facing := 1.0 if str(unit.side) == "farm" else -1.0
		var feet := Vector2(width * (0.12 + 0.76 * (float(unit.x) / lane)), height * 0.70)
		sprite.scale = Vector2(facing * s, s)
		sprite.position = feet + Vector2((frame_size * 0.5 - float(pivot[0])) * s, (frame_size * 0.5 - float(pivot[1])) * s)
		sprite.z_index = int(float(unit.x) / 40.0)
		var logical := str(unit.state)
		if logical == "hit" and from_tick:
			hit_landed.emit()
		_play_state(sprite, logical, from_tick, flash)
	var hero := _field.get_node_or_null("HeroRig") as CutoutRig
	if hero != null:
		hero.scale = Vector2.ONE * (layout / 380.0)
		hero.position = Vector2(width * 0.08, height * 0.70)
		hero.z_index = 1
		if str(sim.get("outcome", "")) == "":
			hero.play_walk()
		else:
			hero.play_idle()


func _play_state(sprite: AnimatedSprite2D, logical: String, from_tick: bool, flash: bool) -> void:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(logical):
		return
	if logical == "death":
		if sprite.animation != "death":
			sprite.play("death")
			sprite.modulate = Color.WHITE
		return
	if logical == "hit" or logical == "attack":
		var showing := sprite.animation == logical and sprite.is_playing()
		if from_tick or not showing:
			sprite.play(logical)
			if logical == "hit":
				if flash:
					sprite.modulate = Color(1.0, 0.65, 0.65)
					var tween := sprite.create_tween()
					tween.tween_property(sprite, "modulate", Color.WHITE, 0.18)
				else:
					sprite.modulate = Color.WHITE
		return
	if _holding(sprite):
		return
	if sprite.animation != logical:
		sprite.play(logical)
		sprite.modulate = Color.WHITE


func _holding(sprite: AnimatedSprite2D) -> bool:
	var anim := str(sprite.animation)
	if anim != "attack" and anim != "hit" and anim != "death":
		return false
	return sprite.is_playing()


func _on_anim_finished(sprite: AnimatedSprite2D) -> void:
	if sprite.animation == "death":
		sprite.pause()
		sprite.frame = sprite.sprite_frames.get_frame_count("death") - 1


func _emit_finished() -> void:
	if _sent:
		return
	_sent = true
	finished.emit(sim)


func _wrap_result_labels(width: float) -> void:
	if _results_title != null:
		_results_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_results_title.clip_text = false
		_results_title.custom_minimum_size.x = maxf(0.0, width - 48.0)
	if _results_grid != null:
		_results_grid.custom_minimum_size.x = maxf(0.0, width - 48.0)


func _shake() -> void:
	if not GameSettings.allows_shake(settings) or _field == null:
		return
	var tween := create_tween()
	tween.tween_property(_field, "position", Vector2(4, -2), 0.04)
	tween.tween_property(_field, "position", Vector2(-3, 1), 0.04)
	tween.tween_property(_field, "position", Vector2.ZERO, 0.05)


func _speeds() -> Array:
	return catalog.rules.battle.speeds


func _frames_for(type_id: String) -> SpriteFrames:
	if _frames.has(type_id):
		return _frames[type_id]
	var row := _type_row(type_id)
	if row.is_empty() or AnimLibrary.validate(row) != "":
		return null
	var frames := AnimLibrary.build(row)
	_frames[type_id] = frames
	return frames


func _type_row(type_id: String) -> Dictionary:
	for row in catalog.zombie_types:
		if str(row.get("id", "")) == type_id:
			return row
	return {}


func _names(counts) -> String:
	if typeof(counts) != TYPE_DICTIONARY or counts.is_empty():
		return "nobody"
	var parts: PackedStringArray = PackedStringArray()
	for key in counts.keys():
		parts.append("%s x%s" % [_type_name(str(key)), str(counts[key])])
	return ", ".join(parts)


func _type_name(id: String) -> String:
	var row := _type_row(id)
	if row.is_empty():
		return id
	return str(row.get("name", id))


func _fit_top_bar() -> void:
	for node_name in ["RallyButton", "CheerButton", "SpeedButton", "SkipButton"]:
		var button := find_child(node_name, true, false) as Button
		if button == null:
			continue
		var label := button.text
		if label == "":
			label = node_name
		var font := button.get_theme_font("font")
		var px := button.get_theme_font_size("font_size")
		if px < 1:
			px = 28
		var width := ShellTheme.kit_button_width(font, px, label)
		button.custom_minimum_size = Vector2(width, float(ShellTheme.KIT_HEIGHT))
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
			var src := button.get_theme_stylebox(state_name)
			if src == null:
				continue
			var box := src.duplicate()
			if box is StyleBox:
				(box as StyleBox).expand_margin_bottom = 0
			button.add_theme_stylebox_override(state_name, box)
