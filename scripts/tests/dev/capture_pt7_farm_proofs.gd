extends SceneTree

# PT7-5: six farm shots at 720p / 1080p / 1440p — **starter** (min plot count) and **max 12** plots.
# Requires Spud's **Grok** plate at assets/farm/farm_background.png (1280×720 source).
# Starter: SPUD_PT7_FARM_PROOF=1 makes Shell use Farm.new_game (see shell.gd). Max: MaxUpgradesBot.
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")
const MaxUpgradesBot = preload("res://scripts/tests/dev/max_upgrades_bot.gd")

const OUT := "docs/proof"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _main: Node
var _wait := 0
var _size_i := 0
var _phase := "boot"


func _init() -> void:
	# Match other capture tooling: skip saves, enter farm immediately, freeze sim advance (see shell.gd).
	OS.set_environment("SPUD_CAPTURE", "1")
	OS.set_environment("SPUD_PT7_FARM_PROOF", "1")
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			_phase = "size"
			_wait = 2
			return false
		"size":
			if _size_i >= SIZES.size():
				print("PT7_FARM_PROOFS done")
				quit(0)
				return true
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "pose_starter"
			_wait = 25
			return false
		"pose_starter":
			# Each resolution must start from true new_game + no tutorial (not max-upgraded state from prior size).
			if _main.has_method("pt7_farm_proof_prepare_starter"):
				_main.call("pt7_farm_proof_prepare_starter")
			var cat: Catalog = _main.get("catalog") as Catalog
			var st: FarmState = _main.get("state") as FarmState
			if cat != null and st != null:
				var want := int(cat.rules.starting_plots)
				var got := Farm.plot_count(cat, st)
				print("PT7_FARM starter plots want=", want, " got=", got)
				if got != want:
					push_error("PT7_FARM starter plot_count mismatch want %d got %d" % [want, got])
					quit(1)
					return true
			var view: FarmView = _main.get("view") as FarmView
			var stacked := _stacked_farm_chrome(view)
			if stacked != "":
				push_error("PT7_FARM stacked chrome: " + stacked)
				quit(1)
				return true
			if view != null:
				view.pose_for_shot()
				view.refresh()
			_phase = "shot_starter"
			_wait = 15
			return false
		"shot_starter":
			var sz := SIZES[_size_i]
			var err := CaptureUtil.shoot_png(root, OUT, "pt7-farm-starter-%d" % sz.y)
			print("PT7_FARM starter err=", err, " ", OUT.path_join("pt7-farm-starter-%d.png" % sz.y))
			if err != OK:
				push_error("PT7_FARM starter capture failed err=%d" % err)
				quit(1)
				return true
			_phase = "max"
			_wait = 5
			return false
		"max":
			MaxUpgradesBot._max_all(_main)
			var view2: FarmView = _main.get("view") as FarmView
			if view2 != null:
				view2.pose_for_shot()
				view2.refresh()
			_phase = "shot_max"
			_wait = 15
			return false
		"shot_max":
			var sz2 := SIZES[_size_i]
			var plot_n := 0
			var cat: Catalog = _main.get("catalog") as Catalog
			var st: FarmState = _main.get("state") as FarmState
			if cat != null and st != null:
				plot_n = Farm.plot_count(cat, st)
			var cap_plots := int(cat.rules.max_plots) if cat != null else 12
			print("PT7_FARM max plots got=", plot_n, " cap=", cap_plots)
			if plot_n != cap_plots:
				push_error("PT7_FARM max plot_count mismatch want %d got %d" % [cap_plots, plot_n])
				quit(1)
				return true
			var err2 := CaptureUtil.shoot_png(root, OUT, "pt7-farm-max%d-%d" % [plot_n, sz2.y])
			print("PT7_FARM max err=", err2, " ", OUT.path_join("pt7-farm-max%d-%d.png" % [plot_n, sz2.y]))
			if err2 != OK:
				push_error("PT7_FARM max capture failed err=%d" % err2)
				quit(1)
				return true
			_size_i += 1
			_phase = "size"
			_wait = 2
			return false
		_:
			return false


func _stacked_farm_chrome(view: FarmView) -> String:
	if view == null:
		return "missing FarmView"
	var fields := 0
	var bars := 0
	var plates := 0
	for node in view.find_children("*", "Control", true, false):
		var name := str(node.name)
		if name == "IsoField":
			fields += 1
		elif name == "BottomBar":
			bars += 1
		elif name == "FarmBackground":
			plates += 1
	if fields != 1 or bars != 1 or plates != 1:
		return "IsoField=%d BottomBar=%d FarmBackground=%d" % [fields, bars, plates]
	return ""
