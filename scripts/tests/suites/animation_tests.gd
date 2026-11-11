extends RefCounted

class_name AnimationTests

static func _test_animations(host) -> void:
	var cat := Catalog.load_dir("res://data")
	host.expect(cat.error == "", "animation catalog loads")
	if cat.error != "":
		return
	var crop_ids: Dictionary = {}
	for id in cat.crop_order:
		crop_ids[id] = true
	for row in cat.zombie_types:
		var problem := AnimLibrary.validate(row)
		host.expect(problem == "", "animation states for " + str(row.get("id", "?")) + " " + problem)
		var anim: Dictionary = row.get("animations", {})
		host.expect(int(anim.get("frame_size", 0)) >= 256, "frames are at least 256 so 4K stays sharp")
		if bool(row.get("playable", false)):
			host.expect(crop_ids.has(str(row.get("id", ""))), "playable type has a crop")
	var rig_problem := AnimLibrary.validate({"id": "hero", "rig": "res://assets/hero_rig/rig.json"})
	host.expect(rig_problem == "", "hero rig validates " + rig_problem)
	var hero := CutoutRig.new()
	hero.name = "HeroRig"
	host.root.add_child(hero)
	var built := hero.build()
	host.expect(built == "", "hero rig builds " + built)
	if built == "":
		hero.play_idle()
		var idle_path := hero.body_path("idle")
		hero.seek(0.0)
		var lid := hero.get_node("idle/body/eye_0_blink") as CanvasItem
		host.expect(lid != null and not lid.visible, "blink starts shut")
		hero.seek(0.5)
		host.expect(lid.visible, "blink opens on the idle lid frame")
		host.expect(hero.body_path("idle") == idle_path, "idle body texture stays the one file")
		host.expect(idle_path.ends_with("idle_front/body.png"), "idle body loads from body.png")
		hero.play_walk()
		var walk_path := hero.body_path("walk")
		hero.seek(0.0)
		hero.seek(0.5)
		host.expect(hero.body_path("walk") == walk_path, "walk body texture stays the one file")
		host.expect(walk_path.ends_with("walk34/body.png"), "walk body loads from its own body.png")
		host.expect(idle_path != walk_path, "each set keeps its own body")
		var idle_leg := hero.get_node("idle/body/leg_l") as Node2D
		var walk_leg := hero.get_node("walk/body/leg_near") as Node2D
		host.expect(idle_leg.position.y < 40.0 and idle_leg.position.y > -80.0, "idle leg sits on the body got " + str(idle_leg.position))
		host.expect(walk_leg.position.y < 40.0 and walk_leg.position.y > -80.0, "walk leg sits on the body got " + str(walk_leg.position))
	hero.free()
	var plot_problem := PlotSheets.validate()
	host.expect(plot_problem == "", "plot sheets validate " + plot_problem)
	var plot_frames := PlotSheets.build()
	host.expect(plot_frames.has_animation("ready"), "plot sheets include ready")
	host.expect(plot_frames.get_frame_count("grow") == 6, "plot grow has six frames")
	host.expect(plot_frames.get_frame_count("ready") == 6, "plot ready has six frames")
	host.expect(PlotSheets.grow_frame(0.0, 6) == 0, "grow scrub starts on frame 0")
	host.expect(PlotSheets.grow_frame(0.99, 6) == 5, "grow scrub reaches the sprout frame before ready")
	host.expect(PlotSheets.grow_frame(1.0, 6) == 5, "grow scrub clamps to the last frame")
	var ready_atlas := plot_frames.get_frame_texture("ready", 0) as AtlasTexture
	var grow_atlas := plot_frames.get_frame_texture("grow", 0) as AtlasTexture
	host.expect(ready_atlas != null and ready_atlas.atlas != null and str(ready_atlas.atlas.resource_path).ends_with("plot_ready.png"), "ready animation comes from plot_ready")
	host.expect(grow_atlas != null and grow_atlas.atlas != null and str(grow_atlas.atlas.resource_path).ends_with("plot_grow.png"), "grow animation comes from plot_grow")
	host.expect(DirAccess.open("res://assets/art_drop") == null, "art_drop staging is gone")
	host.expect(FileAccess.file_exists("res://assets/ui/title/title_bg.png"), "title background art is in place")
	host.expect(FileAccess.file_exists("res://assets/ui/logo/spudle-wordmark-2x.png"), "title wordmark art is in place")
	host.expect(FileAccess.file_exists("res://assets/fonts/LilitaOne-Regular.ttf"), "Lilita One is in place")
	var theme := ShellTheme.build(28)
	host.expect(theme != null, "ShellTheme builds")
	var variation := theme.default_font as FontVariation
	host.expect(variation != null and variation.base_font != null, "ShellTheme sets a font variation")
	host.expect(variation != null and variation.base_font != null and str(variation.base_font.resource_path).ends_with("LilitaOne-Regular.ttf"), "theme font is Lilita One")
	host.expect(variation != null and variation.spacing_glyph == 2, "caps tracking is 6 percent of 28")
	var green := theme.get_stylebox("normal", "Button") as StyleBoxFlat
	var soil := theme.get_stylebox("normal", "SecondaryButton") as StyleBoxFlat
	var battle := theme.get_stylebox("normal", "BattleButton") as StyleBoxFlat
	var danger := theme.get_stylebox("normal", "DangerButton") as StyleBoxFlat
	var panel := theme.get_stylebox("panel", "Panel") as StyleBoxTexture
	host.expect(green != null and green.bg_color.is_equal_approx(Color("426e20")), "primary button is the flat green")
	host.expect(green != null and is_equal_approx(green.content_margin_left, 24.0), "primary side padding is 24")
	host.expect(soil != null and soil.bg_color.is_equal_approx(Color("6b4424")), "secondary button is the flat soil")
	var option := theme.get_stylebox("normal", "OptionButton") as StyleBoxFlat
	host.expect(option != null and option.bg_color.is_equal_approx(Color("6b4424")), "option rows are flat soil")
	host.expect(battle != null and battle is StyleBoxFlat, "battle button is flat")
	host.expect(danger != null and danger.bg_color.is_equal_approx(Color("9b3a2e")), "quit button is the flat danger")
	var pressed := theme.get_stylebox("pressed", "Button") as StyleBoxFlat
	host.expect(pressed != null and pressed.shadow_offset == Vector2.ZERO, "pressed primary drops the shadow")
	host.expect(panel != null and panel.texture_margin_left == 48, "panel frame uses the 48px slice")
	var panel_import := FileAccess.get_file_as_string("res://assets/ui/panels/panel_frame.png.import")
	var plot_import := FileAccess.get_file_as_string("res://assets/plots/plot_ready.png.import")
	host.expect(panel_import.contains("mipmaps/generate=true"), "kit panel generates mipmaps")
	host.expect(plot_import.contains("mipmaps/generate=true"), "plot sheets generate mipmaps")



static func run_all(host) -> void:
	_test_animations(host)
