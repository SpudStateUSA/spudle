extends SceneTree

# PT7-5: six farm shots at 720p / 1080p / 1440p — **starter** (min plot count) and **max 12** plots.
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
			var view: FarmView = _main.get("view") as FarmView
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
			var err2 := CaptureUtil.shoot_png(root, OUT, "pt7-farm-max%d-%d" % [plot_n, sz2.y])
			print("PT7_FARM max err=", err2, " ", OUT.path_join("pt7-farm-max%d-%d.png" % [plot_n, sz2.y]))
			_size_i += 1
			_phase = "size"
			_wait = 2
			return false
		_:
			return false
