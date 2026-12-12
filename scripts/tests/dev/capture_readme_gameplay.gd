extends SceneTree

## Captures README gameplay stills and a short frame sequence for docs/media/.

const SIZE := Vector2i(1920, 1080)
const FRAME_COUNT := 156
const FRAME_EVERY_MS := 83

var main: Node
var phase := "boot"
var frames := 0
var phase_started := 0
var gif_i := 0
var out_dir := ""


func _init() -> void:
	var rel := OS.get_environment("SPUD_README_MEDIA_OUT")
	if rel == "":
		rel = "docs/media"
	out_dir = ProjectSettings.globalize_path("res://").path_join(rel)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var frames_dir := out_dir.path_join("_gif_frames")
	DirAccess.make_dir_recursive_absolute(frames_dir)


func _process(_delta: float) -> bool:
	frames += 1
	match phase:
		"boot":
			if frames < 2:
				return false
			var packed := load("res://scenes/main.tscn") as PackedScene
			if packed == null:
				_fail("main scene failed to load")
			main = packed.instantiate()
			root.add_child(main)
			_go("size_title")
		"size_title":
			main.call("apply_window_size", SIZE)
			if frames < 8:
				return false
			_go("play")
		"play":
			if _shown("FarmView"):
				main.call("skip_tutorial")
				_go("farm")
			elif _shown("PlayButton"):
				_click(_must("PlayButton"))
				frames = 0
			elif _age() > 6.0:
				_fail("title did not reach play")
		"farm":
			if _age() < 0.45:
				return false
			_prime_readme_state()
			main.call("pose_ready_crop")
			if _age() < 0.9:
				return false
			_save_png("readme-farm.png")
			main.call("pose_shop_mixed_price_rows")
			_go("upgrades")
		"upgrades":
			if _age() < 0.55:
				return false
			_save_png("readme-upgrades.png")
			main.call("pose_lab")
			_go("research")
		"research":
			if _age() < 0.75 or not _shown("LabCard"):
				if _age() > 5.0:
					_fail("lab card did not open for research shot")
				return false
			_save_png("readme-research.png")
			main.call("pose_crew")
			_go("collection")
		"collection":
			if _age() < 0.55 or not _shown("CrewCard"):
				if _age() > 5.0:
					_fail("collection card did not open")
				return false
			_save_png("readme-collection.png")
			main.call("pose_rebirth")
			_go("prestige")
		"prestige":
			if _age() < 0.55 or not _shown("RebirthCard"):
				if _age() > 5.0:
					_fail("rebirth card did not open")
				return false
			_save_png("readme-prestige.png")
			_hide_cards_for_gif()
			_go("gif_setup")
		"gif_setup":
			if _age() < 0.35:
				return false
			_seed_gif_farm()
			gif_i = 0
			phase_started = Time.get_ticks_msec()
			_go("gif_capture")
		"gif_capture":
			_pulse_gif_tick()
			if Time.get_ticks_msec() - phase_started >= FRAME_EVERY_MS:
				_save_gif_frame(gif_i)
				gif_i += 1
				phase_started = Time.get_ticks_msec()
			if gif_i >= FRAME_COUNT:
				print("README_MEDIA ok stills=5 frames=", FRAME_COUNT, " out=", out_dir)
				quit(0)
	return false


func _go(next: String) -> void:
	phase = next
	phase_started = Time.get_ticks_msec()
	frames = 0


func _age() -> float:
	return float(Time.get_ticks_msec() - phase_started) / 1000.0


func _fail(reason: String) -> void:
	print("README_MEDIA FAIL ", reason)
	quit(1)


func _must(name: String) -> Node:
	var n := main.find_child(name, true, false)
	if n == null:
		_fail("missing node " + name)
	return n


func _shown(name: String) -> bool:
	var n := main.find_child(name, true, false)
	return n != null and n.visible


func _click(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).emit_signal("pressed")


func _prime_readme_state() -> void:
	var state = main.get("state")
	var catalog = main.get("catalog")
	if state == null:
		return
	Tutorial.finish(state)
	state.nav_force_locked = false
	state.rebirths = 1
	var eye_line := 20000000000.0
	if catalog != null and catalog.rules.has("rebirth"):
		eye_line = float(catalog.rules.rebirth.get("min_fertilizer", eye_line))
	state.run_fertilizer = LogMoney.larger(state.run_fertilizer, eye_line)
	state.fertilizer = LogMoney.larger(state.fertilizer, 500000.0)
	state.coins = LogMoney.larger(state.coins, 500000.0)
	main.get("view").refresh()


func _hide_cards_for_gif() -> void:
	main.call("_hide_cards")
	if main.has_method("skip_tutorial"):
		main.call("skip_tutorial")


func _seed_gif_farm() -> void:
	var state = main.get("state")
	var catalog = main.get("catalog")
	if state == null or catalog == null:
		return
	Tutorial.finish(state)
	state.plots.clear()
	var plot_count := mini(6, int(catalog.rules.get("max_plots", 4)))
	for i in plot_count:
		var crop := "shambler_russet" if i % 2 == 0 else "plain_potato"
		state.plots.append({"crop_id": crop, "elapsed": 0.0})
	main.get("view").refresh()


func _pulse_gif_tick() -> void:
	var state = main.get("state")
	var catalog = main.get("catalog")
	if state == null or catalog == null or state.plots.is_empty():
		return
	var tick := gif_i % 24
	if tick < 18:
		for i in state.plots.size():
			var p: Dictionary = state.plots[i]
			p["elapsed"] = float(p.get("elapsed", 0.0)) + 2.4
			var dur := Farm.grow_duration(catalog, state, str(p.get("crop_id", "")))
			if p["elapsed"] >= dur:
				p["elapsed"] = dur
			state.plots[i] = p
	elif tick == 18:
		Farm.collect_plot(catalog, state, 0)
		if state.plots.size() > 0:
			var p0: Dictionary = state.plots[0]
			p0["elapsed"] = 0.0
			state.plots[0] = p0
	main.get("view").refresh()


func _save_png(filename: String) -> void:
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("empty image for " + filename)
	if image.get_width() < 1280:
		_fail("width %d < 1280 for %s" % [image.get_width(), filename])
	var path := out_dir.path_join(filename)
	if image.save_png(path) != OK:
		_fail("save failed " + path)
	print("README_MEDIA shot ", path, " ", image.get_width(), "x", image.get_height())


func _save_gif_frame(index: int) -> void:
	var image := root.get_texture().get_image()
	if image == null:
		return
	var path := out_dir.path_join("_gif_frames/frame_%04d.png" % index)
	image.save_png(path)