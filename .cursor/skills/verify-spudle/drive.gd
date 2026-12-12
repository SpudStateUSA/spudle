extends SceneTree

var journey := "harvest"
var size := Vector2i(1280, 720)
var out := ""
var main: Node
var phase := "boot"
var frames := 0
var phase_started := 0
var wallet_before := Vector2(-1, -1)
var wallet_at_buy := Vector2(-1, -1)
var buy_name := ""
var dead := false
var next_harvest_poll_ms := 0
var tutorial_ids: PackedStringArray = PackedStringArray()
var tutorial_i := 0
var hired_crop := ""
var wallet_at_research := Vector2(-1, -1)
var _window_sized := false


func _init() -> void:
	journey = OS.get_environment("SPUD_VERIFY_JOURNEY")
	if journey == "":
		journey = "harvest"
	out = OS.get_environment("SPUD_VERIFY_OUT")
	if out == "":
		out = "/tmp/spud-verify-evidence"
	var size_text := OS.get_environment("SPUD_VERIFY_SIZE")
	if size_text == "":
		size_text = "1280x720"
	var parts := size_text.split("x")
	if parts.size() == 2:
		size = Vector2i(int(parts[0]), int(parts[1]))
	DirAccess.make_dir_recursive_absolute(out)
	if OS.get_environment("SPUD_CAPTURE") == "1":
		die("SPUD_CAPTURE is set. This drive is not a player session.")


func _process(_delta: float) -> bool:
	if dead:
		return true
	if main != null and _dismiss_find_notice():
		return false
	frames += 1
	if phase == "boot":
		if frames < 2:
			return false
		var packed := load("res://scenes/main.tscn") as PackedScene
		if packed == null:
			die("main scene failed to load")
		main = packed.instantiate()
		root.add_child(main)
		go("wait_ready")
		return false
	if phase == "wait_ready":
		if _wallet() != null and str((root as Window).title) == GameTitle.NAME and shown("PlayButton") and not shown("FarmView"):
			print("VERIFY ready")
			if OS.get_environment("SPUD_VERIFY_PROBE_FAIL") == "1":
				die("probe fail")
			if dead:
				return false
			_prove_art()
			if dead:
				return false
			_write_doctor()
			if dead:
				return false
			if journey == "doctor":
				print("VERIFY doctor OK")
				_quit_success()
				return true
			go("fit_title")
			return false
		if _age() > 8.0:
			die("window never became ready")
		return false
	if phase == "fit_title":
		var title_image := root.get_texture().get_image()
		var title_got := Vector2i.ZERO
		if title_image != null:
			title_got = Vector2i(title_image.get_width(), title_image.get_height())
		if title_got != size:
			if not _window_sized:
				main.call("apply_window_size", size)
				_window_sized = true
			if _age() > 4.0:
				die("title viewport is %s, wanted %s" % [str(title_got), str(size)])
			return false
		if shown("PlayButton") and not shown("Wallet") and not shown("FarmView") and _shows_title(title_image):
			_shot("title-%dx%d" % [size.x, size.y])
			click(_must("PlayButton"), "play")
			go("wait_farm")
			return false
		if _age() > 4.0:
			die("title screen was not ready to shoot")
		return false
	if phase == "wait_farm":
		if shown("FarmView") and shown("CollectionButton") and not shown("TitleScreen"):
			if journey == "playtest":
				go("playtest_fit")
			elif journey == "tutorial":
				go("tutorial_fit")
			else:
				go("open_settings")
			return false
		if _age() > 3.0:
			die("play did not open the farm")
		return false
	if phase == "tutorial_fit":
		var fitted := root.get_texture().get_image()
		var fitted_size := Vector2i.ZERO
		if fitted != null:
			fitted_size = Vector2i(fitted.get_width(), fitted.get_height())
		if fitted_size != size:
			if not _window_sized:
				main.call("apply_window_size", size)
				_window_sized = true
			if _age() > 4.0:
				die("tutorial viewport is %s, wanted %s" % [str(fitted_size), str(size)])
			return false
		if shown("CoachLine"):
			tutorial_ids = Tutorial.proof_ids()
			tutorial_i = 0
			go("tutorial_step")
			return false
		if _age() > 4.0:
			die("tutorial overlay did not appear")
		return false
	if phase == "tutorial_step":
		if tutorial_i >= tutorial_ids.size():
			main.call("pose_info_panel")
			go("tutorial_info")
			return false
		main.call("pose_tutorial", str(tutorial_ids[tutorial_i]))
		if _age() > 0.4:
			_shot("tutorial-%s-%dx%d" % [str(tutorial_ids[tutorial_i]), size.x, size.y])
			tutorial_i += 1
			phase_started = Time.get_ticks_msec()
		return false
	if phase == "tutorial_info":
		if _age() > 0.35 and shown("UpgradeInfo"):
			_shot("upgrade-info-%dx%d" % [size.x, size.y])
			main.call("pose_how_to")
			go("tutorial_help")
			return false
		if _age() > 4.0:
			die("upgrade info panel did not appear")
		return false
	if phase == "tutorial_help":
		if _age() > 0.35 and shown("HowToCard"):
			_shot("how-to-play-%dx%d" % [size.x, size.y])
			main.call("pose_tutorial", "collection_open")
			go("tutorial_collection")
			return false
		if _age() > 4.0:
			die("how to play card did not appear")
		return false
	if phase == "tutorial_collection":
		if _age() > 0.35 and shown("CoachLine"):
			_shot("tutorial-collection_open-%dx%d" % [size.x, size.y])
			main.call("pose_tutorial", "rebirth_preview")
			go("tutorial_rebirth_preview")
			return false
		if _age() > 4.0:
			die("collection tutorial step did not appear")
		return false
	if phase == "tutorial_rebirth_preview":
		if _age() > 0.35 and shown("CoachLine"):
			_shot("tutorial-rebirth_preview-%dx%d" % [size.x, size.y])
			main.call("pose_gated_nav")
			go("tutorial_nav")
			return false
		if _age() > 4.0:
			die("rebirth preview tutorial step did not appear")
		return false
	if phase == "tutorial_nav":
		if _age() > 0.35 and shown("CollectionButton") and shown("LabButton") and shown("RebirthButton"):
			var lab := main.find_child("LabButton", true, false) as BaseButton
			var rebirth := main.find_child("RebirthButton", true, false) as BaseButton
			if lab != null and rebirth != null and lab.disabled and rebirth.disabled:
				_shot("nav-gated-%dx%d" % [size.x, size.y])
				print("VERIFY OK tutorial")
				_quit_success()
				return true
		if _age() > 4.0:
			die("bottom nav did not appear")
		return false
	if phase == "playtest_fit":
		var fitted := root.get_texture().get_image()
		var fitted_size := Vector2i.ZERO
		if fitted != null:
			fitted_size = Vector2i(fitted.get_width(), fitted.get_height())
		if fitted_size != size:
			if not _window_sized:
				main.call("apply_window_size", size)
				_window_sized = true
			if _age() > 4.0:
				die("playtest viewport is %s, wanted %s" % [str(fitted_size), str(size)])
			return false
		if shown("CoachLine"):
			_shot("coach-%dx%d" % [size.x, size.y])
			main.call("pose_ready_crop")
			go("playtest_farm")
			return false
		if _age() > 4.0:
			die("coach mark did not appear")
		return false
	if phase == "playtest_farm":
		if _age() > 0.35:
			_shot("farm-%dx%d" % [size.x, size.y])
			_shot("nav-gated-%dx%d" % [size.x, size.y])
			main.call("skip_tutorial")
			main.call("open_settings_tab", "audio")
			go("playtest_audio")
			return false
		return false
	if phase == "playtest_audio":
		if shown("SettingsMenu") and _label_visible("Music") and _age() > 0.3:
			_shot("settings-audio-%dx%d" % [size.x, size.y])
			click(_must("SettingsClose"), "close settings")
			go("playtest_upgrades")
			return false
		if _age() > 4.0:
			die("audio settings did not show the music slider")
		return false
	if phase == "playtest_upgrades":
		if not shown("SettingsMenu") and _age() > 0.25:
			_shot("upgrades-%dx%d" % [size.x, size.y])
			main.call("pose_crew")
			go("playtest_crew")
			return false
		if _age() > 3.0:
			die("settings stayed open over the shop")
		return false
	if phase == "playtest_crew":
		if shown("CrewCard") and _age() > 0.35:
			_shot("crew-%dx%d" % [size.x, size.y])
			main.call("pose_lab")
			go("playtest_lab")
			return false
		if _age() > 4.0:
			die("crew card did not open")
		return false
	if phase == "playtest_lab":
		if shown("LabCard") and _age() > 0.35:
			_shot("lab-%dx%d" % [size.x, size.y])
			main.call("pose_rebirth")
			go("playtest_rebirth")
			return false
		if _age() > 4.0:
			die("lab card did not open")
		return false
	if phase == "playtest_rebirth":
		if shown("RebirthCard") and _age() > 0.35:
			_shot("rebirth-%dx%d" % [size.x, size.y])
			print("VERIFY OK playtest")
			_quit_success()
			return true
		if _age() > 4.0:
			die("rebirth card did not open")
		return false
	if phase == "open_settings":
		click(_must("SettingsButton"), "settings")
		go("wait_settings")
		return false
	if phase == "wait_settings":
		if shown("SettingsMenu"):
			if main.find_child("PauseTitle", true, false) == null:
				die("pause title logo is missing")
			go("open_video")
			return false
		if _age() > 3.0:
			die("settings card did not open")
		return false
	if phase == "open_video":
		click(_must("Tab_video"), "video tab")
		go("pick_resolution")
		return false
	if phase == "pick_resolution":
		if not shown("Resolution"):
			if _age() > 3.0:
				die("resolution list did not appear")
			return false
		_pick_resolution()
		go("wait_size")
		return false
	if phase == "wait_size":
		var image := root.get_texture().get_image()
		var got := Vector2i.ZERO
		if image != null:
			got = Vector2i(image.get_width(), image.get_height())
		# The first frame at the new size can be a cleared buffer. Wait until the kit panel is in it.
		if got == size and _shows_kit_panel(image):
			_shot("pause-%dx%d" % [size.x, size.y])
			click(_must("SettingsClose"), "close settings")
			go("wait_settings_closed")
			return false
		if _age() > 4.0:
			die("viewport is %s, wanted %s, and the pause panel was not on screen" % [str(got), str(size)])
		return false
	if phase == "wait_settings_closed":
		if not shown("SettingsMenu"):
			if journey == "rebirth":
				go("open_rebirth")
			else:
				if journey in ["harvest", "milestone", "crew"]:
					main.call("skip_tutorial")
				go("press_speed")
			return false
		if _age() > 3.0:
			die("settings card stayed open")
		return false
	if phase == "open_rebirth":
		click(_must("RebirthButton"), "rebirth")
		go("wait_rebirth")
		return false
	if phase == "wait_rebirth":
		if shown("RebirthCard"):
			var button := _must("DoRebirth")
			if not button.disabled:
				die("a new life offered a rebirth")
			var card := main.find_child("RebirthCard", true, false)
			var blob := ""
			for node in card.find_children("*", "Label", true, false):
				blob += (node as Label).text + "\n"
			if blob.find("Eyes 0") < 0 or (blob.find("bank 0") < 0 and blob.find("nothing banked") < 0):
				die("rebirth card did not show an empty life. " + blob)
			if not _hero_playing("idle"):
				die("the hero is not idling behind the rebirth card")
			_shot("rebirth-%dx%d" % [size.x, size.y])
			click(_must("RebirthClose"), "close rebirth")
			print("VERIFY OK rebirth")
			_quit_success()
			return true
		if _age() > 3.0:
			die("rebirth card did not open")
		return false
	if phase == "press_speed":
		_tap(KEY_T, "double time")
		go("wait_speed")
		return false
	if phase == "wait_speed":
		if status_text().find("2x") >= 0:
			wallet_before = _amounts(wallet_text())
			_write_text("wallet-before.txt", wallet_text())
			go("wait_ripe")
			return false
		if _age() > 3.0:
			die("double time did not stick. status=" + status_text())
		return false
	if phase == "wait_ripe":
		_poll_auto_harvest()
		var now := _amounts(wallet_text())
		if now.x > wallet_before.x or now.y > wallet_before.y:
			_write_text("wallet-after.txt", wallet_text())
			_shot("farm-%dx%d" % [size.x, size.y])
			if main.has_method("_stamp_and_save"):
				main.call("_stamp_and_save")
			_copy_save()
			var saved := _save_dict()
			var fertilizer := LogMoney.parse(saved.get("fertilizer", 0)).to_float()
			var coins := LogMoney.parse(saved.get("coins", 0)).to_float()
			if fertilizer <= 0.0 and coins <= 0.0:
				die("save wallet is still empty")
			print("VERIFY harvest ok ", wallet_text())
			if journey == "harvest":
				print("VERIFY OK harvest")
				_quit_success()
				return true
			if journey == "crew":
				go("open_crew")
				return false
			go("wait_buy")
			return false
		if _age() > 90.0:
			die("auto harvest did not pay the wallet")
		return false
	if phase == "open_crew":
		click(_must("CrewButton"), "the crew")
		go("wait_crew")
		return false
	if phase == "wait_crew":
		if shown("CrewCard"):
			hired_crop = _pile_crop()
			if hired_crop == "":
				die("scoop did not fill the pile")
			click(_must("JobPlus_harvest_" + hired_crop), "assign harvest")
			go("wait_assigned")
			return false
		if _age() > 3.0:
			die("crew card did not open")
		return false
	if phase == "wait_assigned":
		var saved := _save_dict()
		var crew = saved.get("crew", {})
		var harvest = {}
		if typeof(crew) == TYPE_DICTIONARY:
			harvest = crew.get("harvest", {})
		var hired := typeof(harvest) == TYPE_DICTIONARY and int(harvest.get(hired_crop, 0)) >= 1
		if hired:
			_shot("crew-%dx%d" % [size.x, size.y])
			_tap(KEY_M, "mutation lab")
			go("wait_lab")
			return false
		if _age() > 3.0:
			die("assign did not stick in the save")
		return false
	if phase == "wait_lab":
		if shown("LabCard"):
			go("lab_scroll_shot")
			return false
		if _age() > 3.0:
			die("lab card did not open")
		return false
	if phase == "lab_scroll_shot":
		var scroll := main.find_child("LabScroll", true, false) as ScrollContainer
		if scroll != null:
			var bar := scroll.get_v_scroll_bar()
			if bar.max_value > 0.0:
				scroll.scroll_vertical = int(bar.max_value * 0.45)
		_shot("lab-scrolled-%dx%d" % [size.x, size.y])
		go("wait_research")
		return false
	if phase == "wait_research":
		_poll_auto_harvest()
		var button := _must("Research_anchor")
		if not button.disabled:
			wallet_at_research = _amounts(wallet_text())
			click(button, "research anchor")
			go("wait_researched")
			return false
		if _age() > 540.0:
			die("anchor stayed too expensive. wallet=" + wallet_text())
		return false
	if phase == "wait_researched":
		var saved := _save_dict()
		var unlocked = saved.get("unlocked", {})
		var known := typeof(unlocked) == TYPE_DICTIONARY and bool(unlocked.get("anchor", false))
		var after := _amounts(wallet_text())
		var spent := after.x + after.y < wallet_at_research.x + wallet_at_research.y - 0.01
		if known and spent:
			_shot("lab-%dx%d" % [size.x, size.y])
			_copy_save()
			click(_must("SettingsButton"), "settings for crew key")
			go("wait_crew_settings")
			return false
		if _age() > 3.0:
			die("research did not land. wallet=" + wallet_text())
		return false
	if phase == "wait_crew_settings":
		if shown("SettingsMenu"):
			click(_must("Tab_controls"), "controls tab")
			go("prove_crew_key")
			return false
		if _age() > 3.0:
			die("settings did not open from the lab")
		return false
	if phase == "prove_crew_key":
		if shown("Bind_open_workers") and _label_visible("Open the crew"):
			_shot("settings-controls-%dx%d" % [size.x, size.y])
			click(_must("SettingsClose"), "close settings")
			print("VERIFY OK crew")
			_quit_success()
			return true
		if _age() > 3.0:
			die("crew key is missing from controls")
		return false
	if phase == "wait_buy":
		_poll_auto_harvest()
		var offer := _affordable_buy()
		if offer != null:
			buy_name = str(offer.name)
			wallet_at_buy = _amounts(wallet_text())
			click(offer, "buy")
			go("wait_bought")
			return false
		if _age() > 540.0:
			die("nothing became affordable. wallet=%s grown=%d" % [wallet_text(), _grown_count()])
		return false
	if phase == "wait_bought":
		if shown("ConfirmSpend"):
			die("a small buy opened the confirm card")
		var saved := _save_dict()
		var levels = saved.get("upgrade_levels", {})
		var level_id := buy_name.trim_prefix("Buy_")
		var recorded := typeof(levels) == TYPE_DICTIONARY and int(levels.get(level_id, 0)) >= 1
		var after := _amounts(wallet_text())
		var spent := after.x + after.y < wallet_at_buy.x + wallet_at_buy.y - 0.01
		if recorded and spent:
			print("VERIFY buy ok ", buy_name)
			go("open_controls")
			return false
		if _age() > 3.0:
			die("buy did not land. status=" + status_text() + " wallet=" + wallet_text())
		return false
	if phase == "open_controls":
		click(_must("SettingsButton"), "settings for controls")
		go("wait_controls_open")
		return false
	if phase == "wait_controls_open":
		if shown("SettingsMenu"):
			click(_must("Tab_controls"), "controls tab")
			go("prove_controls")
			return false
		if _age() > 3.0:
			die("settings did not reopen")
		return false
	if phase == "prove_controls":
		if not shown("Bind_start_or_skip_battle"):
			if _age() > 3.0:
				die("the spare bindings are not on the controls tab")
			return false
		if not _label_visible("Skip ahead") or not _label_visible("Huddle") or not _label_visible("Cheer"):
			die("the spare key labels are missing")
		_shot("settings-controls-%dx%d" % [size.x, size.y])
		click(_must("SettingsClose"), "close controls")
		go("wait_controls_closed")
		return false
	if phase == "wait_controls_closed":
		if not shown("SettingsMenu"):
			go("prove_idle")
			return false
		if _age() > 3.0:
			die("settings stayed open")
		return false
	if phase == "prove_idle":
		if shown("RaidButton") or shown("RaidPicker") or shown("BattleView"):
			die("the farm still shows a raid screen")
		if not shown("CollectionButton") or not shown("LabButton") or not shown("RebirthButton"):
			die("collection, lab, or rebirth nav is missing")
		if _grown_count() < 1:
			die("the idle loop has not harvested")
		_copy_save()
		print("VERIFY OK milestone")
		_quit_success()
		return true
	return false


func go(next: String) -> void:
	phase = next
	phase_started = Time.get_ticks_msec()


func _age() -> float:
	return float(Time.get_ticks_msec() - phase_started) / 1000.0


func _prove_art() -> void:
	if DirAccess.open("res://assets/art_drop") != null:
		die("assets/art_drop staging still exists")
	var wordmark := main.find_child("TitleWordmark", true, false) as TextureRect
	if wordmark == null or wordmark.texture == null:
		die("TitleWordmark is missing")
	if not str(wordmark.texture.resource_path).ends_with("spudle-wordmark-2x.png"):
		die("TitleWordmark is not the Spudle raster")
	var pause_logo := main.find_child("PauseTitle", true, false) as Label
	if pause_logo == null or pause_logo.text != "PAUSED":
		die("PauseTitle is missing")
	var pause_font := pause_logo.get_theme_font("font")
	if pause_font == null or not str(pause_font.resource_path).ends_with("LilitaOne-Regular.ttf"):
		die("PauseTitle is not the kit display face")
	if main.theme == null:
		die("shell has no Theme")
	var variation := main.theme.default_font as FontVariation
	if variation == null or variation.base_font == null:
		die("Theme is missing Lilita One")
	if not str(variation.base_font.resource_path).ends_with("LilitaOne-Regular.ttf"):
		die("Theme default font is not Lilita One")
	if not shown("PlayButton"):
		die("title Play button is not on screen")
	if shown("FarmView") or shown("Wallet"):
		die("title boot is showing the farm")
	var fertilizer := main.find_child("FertilizerIcon", true, false) as TextureRect
	if fertilizer == null or fertilizer.texture == null or not str(fertilizer.texture.resource_path).ends_with("glyph_fertilizer.png"):
		die("fertilizer HUD glyph is missing")
	var coin := main.find_child("CoinIcon", true, false) as TextureRect
	if coin == null or coin.texture == null or not str(coin.texture.resource_path).ends_with("glyph_coin.png"):
		die("coin HUD glyph is missing")
	var sample := main.find_child("Plot0", true, false)
	var potato: AnimatedSprite2D = null
	if sample != null:
		potato = sample.find_child("PotatoSprite", true, false) as AnimatedSprite2D
	if potato == null or potato.sprite_frames == null:
		die("farm plot sprite frames are missing")
	if not potato.sprite_frames.has_animation("ready"):
		die("farm plots are not on PlotSheets")
	var ready_tex := potato.sprite_frames.get_frame_texture("ready", 0) as AtlasTexture
	if ready_tex == null or ready_tex.atlas == null or not str(ready_tex.atlas.resource_path).ends_with("plot_ready.png"):
		die("plot ready animation is not plot_ready")
	if not potato.sprite_frames.has_animation("grow") or potato.sprite_frames.get_frame_count("grow") != 6:
		die("plot grow sheet frame count is wrong")
	var card := main.find_child("SettingsCard", true, false) as Panel
	var panel_box := card.get_theme_stylebox("panel") if card != null else null
	var panel_tex: Texture2D = (panel_box as StyleBoxTexture).texture if panel_box is StyleBoxTexture else null
	if panel_tex == null or not str(panel_tex.resource_path).ends_with("panel_frame.png"):
		die("settings card is not the kit panel")
	var quit_button := main.find_child("QuitButton", true, false) as Button
	var quit_box := quit_button.get_theme_stylebox("normal") as StyleBoxFlat if quit_button != null else null
	if quit_box == null or not quit_box.bg_color.is_equal_approx(Color("8a2f1f")):
		die("Quit is not the danger button")
	if not dead:
		print("VERIFY art kit wired")


func _write_doctor() -> void:
	var window := root as Window
	var data := OS.get_user_data_dir()
	var xdg := OS.get_environment("XDG_DATA_HOME")
	var lines := PackedStringArray()
	lines.append("version=" + str(Engine.get_version_info().string))
	lines.append("title=" + str(window.title))
	lines.append("user_data=" + data)
	lines.append("xdg=" + xdg)
	lines.append("window=" + str(DisplayServer.window_get_size()))
	lines.append("root=" + str(window.size))
	if xdg == "" or not data.begins_with(xdg):
		die("user data dir is " + data + " outside " + xdg)
	if _must("CollectionButton") == null:
		die("collection button missing")
	_write_text("doctor.txt", "\n".join(lines) + "\n")


func _pick_resolution() -> void:
	var resolution := main.find_child("Resolution", true, false) as OptionButton
	if resolution == null:
		die("Resolution is missing")
	var wanted := "%d x %d" % [size.x, size.y]
	var idx := -1
	var listed := PackedStringArray()
	for i in resolution.item_count:
		listed.append(resolution.get_item_text(i))
		if resolution.get_item_text(i) == wanted:
			idx = i
	if idx < 0:
		die("resolution list has no %s (%s)" % [wanted, ", ".join(listed)])
		return
	resolution.select(idx)
	resolution.item_selected.emit(idx)
	print("VERIFY resolution ", wanted)


func _grown_count() -> int:
	if not FileAccess.file_exists(_save_path()):
		return 0
	var text := FileAccess.get_file_as_string(_save_path())
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return 0
	return maxi(0, int(parsed.get("grown", 0)))


func _poll_auto_harvest() -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms < next_harvest_poll_ms:
		return
	next_harvest_poll_ms = now_ms + 500


func _affordable_buy() -> Button:
	for node in main.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null:
			continue
		if not str(button.name).begins_with("Buy_"):
			continue
		if button.disabled or not button.is_visible_in_tree():
			continue
		if button.text == "Maxed":
			continue
		return button
	return null


func _next_plus() -> Button:
	for node in main.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null:
			continue
		if not str(button.name).begins_with("SquadPlus_"):
			continue
		if button.disabled or not button.is_visible_in_tree():
			continue
		return button
	return null


func _battle_motion() -> bool:
	var view := main.find_child("BattleView", true, false) as CanvasItem
	if view == null or not view.is_visible_in_tree():
		return false
	for node in view.find_children("*", "AnimatedSprite2D", true, false):
		var sprite := node as AnimatedSprite2D
		if sprite.animation == "walk" or sprite.animation == "attack" or sprite.animation == "hit":
			return true
	return false


func _results_blob() -> String:
	var card := main.find_child("ResultsCard", true, false)
	if card == null:
		return ""
	var blob := ""
	for node in card.find_children("*", "Label", true, false):
		var label := node as Label
		if label != null:
			blob += label.text + "\n"
	return blob


func _notice_text() -> String:
	var label := main.find_child("LaterNotice", true, false)
	if label == null:
		return ""
	var blob := ""
	for node in label.find_children("*", "Label", true, false):
		blob += (node as Label).text
	return blob


func _label_visible(text: String) -> bool:
	for node in main.find_children("*", "Label", true, false):
		var label := node as Label
		if label != null and label.visible and label.text == text:
			return true
	return false


func _must(node_name: String) -> Button:
	var button := main.find_child(node_name, true, false) as Button
	if button == null:
		die("missing " + node_name)
	return button


func shown(node_name: String) -> bool:
	var node := main.find_child(node_name, true, false) as CanvasItem
	return node != null and node.is_visible_in_tree()


func _dismiss_find_notice() -> bool:
	if main == null:
		return false
	var notice := main.find_child("LaterNotice", true, false) as Control
	if notice == null or not notice.visible:
		return false
	var fine := main.find_child("Fine", true, false) as Control
	if fine == null or not fine.is_visible_in_tree():
		return false
	print("VERIFY click Fine find notice")
	click(fine, "dismiss find")
	return true


func click(button: Button, why: String) -> void:
	if button == null:
		die("missing button for " + why)
	if button.disabled or not button.is_visible_in_tree():
		die(why + " is not clickable (" + str(button.name) + ")")
	print("VERIFY click ", button.name, " ", button.text)
	button.pressed.emit()


func _tap(keycode: Key, why: String) -> void:
	print("VERIFY key ", why)
	var press := InputEventKey.new()
	press.keycode = keycode
	press.physical_keycode = keycode
	press.pressed = true
	press.echo = false
	Input.parse_input_event(press)
	var release := press.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)


func _prove_regions() -> void:
	if main.find_child("Region_heartland", true, false) == null:
		die("missing Region_heartland")
	if main.find_child("Region_salt_fen", true, false) != null or main.find_child("Region_cinder_terrace", true, false) != null:
		die("extra farm regions remain on the one Heartland plate")
	print("VERIFY heartland-only farm")


func _hero_playing(mode: String) -> bool:
	var scope: Node = main
	if mode == "walk":
		scope = main.find_child("BattleView", true, false)
	if scope == null:
		return false
	var hero := scope.find_child("HeroRig", true, false) as Node2D
	if hero == null or not hero.is_visible_in_tree():
		return false
	var player := hero.get_node_or_null("Anim") as AnimationPlayer
	if player == null or not player.is_playing():
		return false
	if str(player.current_animation) != mode:
		return false
	var body := hero.get_node_or_null(mode + "/body") as Sprite2D
	if body == null or body.texture == null:
		return false
	return str(body.texture.resource_path).ends_with(mode_file(mode))


func _hero_debug() -> String:
	var scope := main.find_child("BattleView", true, false)
	if scope == null:
		return "no BattleView"
	var hero := scope.find_child("HeroRig", true, false) as Node2D
	if hero == null:
		return "no HeroRig"
	var player := hero.get_node_or_null("Anim") as AnimationPlayer
	if player == null:
		return "no Anim visible=" + str(hero.is_visible_in_tree())
	var body := hero.get_node_or_null("walk/body") as Sprite2D
	var path := ""
	if body != null and body.texture != null:
		path = body.texture.resource_path
	return "anim=%s playing=%s visible=%s path=%s" % [
		str(player.current_animation),
		str(player.is_playing()),
		str(hero.is_visible_in_tree()),
		path,
	]


func mode_file(mode: String) -> String:
	if mode == "walk":
		return "walk34/body.png"
	return "idle_front/body.png"


func _wallet() -> Label:
	return main.find_child("Wallet", true, false) as Label


func wallet_text() -> String:
	var label := _wallet()
	if label == null:
		return ""
	return label.text


func status_text() -> String:
	var label := main.find_child("Status", true, false) as Label
	if label == null:
		return ""
	return label.text


func _amounts(text: String) -> Vector2:
	return Vector2(_amount_after(text, "Fertilizer"), _amount_after(text, "Coins"))


func _amount_after(text: String, key: String) -> float:
	var at := text.find(key)
	if at < 0:
		return -1.0
	var rest := text.substr(at + key.length()).strip_edges()
	if rest == "":
		return -1.0
	return _parse_short(rest.split(" ")[0])


func _parse_short(token: String) -> float:
	var mult := 1.0
	if token.ends_with("K"):
		mult = 1000.0
		token = token.left(token.length() - 1)
	elif token.ends_with("M"):
		mult = 1000000.0
		token = token.left(token.length() - 1)
	return float(token) * mult


func _shows_title(image: Image) -> bool:
	if image == null or image.is_empty():
		return false
	var plate := main.find_child("TitleBackground", true, false) as TextureRect
	var wordmark := main.find_child("TitleWordmark", true, false) as TextureRect
	if plate != null and plate.texture != null and wordmark != null and wordmark.visible:
		return true
	var color := image.get_pixel(8, 8)
	return color.r > 0.05 and color.r < 0.25 and color.g > 0.03 and color.g < color.r


func _shows_kit_panel(image: Image) -> bool:
	if image == null or image.is_empty():
		return false
	var color := image.get_pixel(int(image.get_width() / 2), int(image.get_height() / 2))
	return color.r > 0.07 and color.r > color.g + 0.02 and color.g > color.b


func _shot(name: String) -> void:
	var image := root.get_texture().get_image()
	if image == null:
		die("screenshot " + name + " had no image")
	if image.get_width() != size.x or image.get_height() != size.y:
		die("screenshot %s is %dx%d wanted %dx%d" % [name, image.get_width(), image.get_height(), size.x, size.y])
	var path := out.path_join(name + ".png")
	var err := image.save_png(path)
	if err != OK:
		die("screenshot save failed " + str(err))
	print("VERIFY shot ", path, " ", image.get_width(), "x", image.get_height())


func _save_path() -> String:
	return OS.get_user_data_dir().path_join("spudle_save.json")


func _pile_crop() -> String:
	var saved := _save_dict()
	var army = saved.get("army", {})
	if typeof(army) != TYPE_DICTIONARY:
		return ""
	var ids: Array = army.keys()
	ids.sort()
	for id in ids:
		if int(army[id]) > 0:
			return str(id)
	return ""


func _save_dict() -> Dictionary:
	var text := FileAccess.get_file_as_string(_save_path())
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		die("save is not an object")
	return parsed


func _copy_save() -> void:
	var text := FileAccess.get_file_as_string(_save_path())
	if text == "":
		die("save file missing")
	var file := FileAccess.open(out.path_join("save.json"), FileAccess.WRITE)
	file.store_string(text)


func _write_text(name: String, text: String) -> void:
	var file := FileAccess.open(out.path_join(name), FileAccess.WRITE)
	file.store_string(text)


func _quit_success() -> void:
	if dead:
		quit(1)
		return
	quit(0)


func die(reason: String) -> void:
	if dead:
		return
	dead = true
	print("VERIFY FAIL ", reason)
	if main != null:
		for node in main.find_children("*", "Button", true, false):
			var button := node as Button
			if button == null:
				continue
			print("BUTTON ", button.name, " visible=", button.is_visible_in_tree(), " disabled=", button.disabled, " text=", button.text)
	quit(1)
