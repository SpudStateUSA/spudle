extends SceneTree

# PT8-6: flat iso grid (~28°) + hidden crop names; starter / mid (8) / max plots at 720·1080·1440.
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")
const MaxUpgradesBot = preload("res://scripts/tests/dev/max_upgrades_bot.gd")

const OUT := "docs/proof/pt8-6"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _main: Node
var _wait := 0
var _size_i := 0
var _stage_i := 0
var _stages: PackedStringArray = ["starter", "mid", "max"]
var _phase := "boot"


func _init() -> void:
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
				_phase = "hover"
				_wait = 4
				return false
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_stage_i = 0
			_phase = "prep"
			_wait = 22
			return false
		"prep":
			if _main.has_method("pt7_farm_proof_prepare_starter"):
				_main.call("pt7_farm_proof_prepare_starter")
			var cat: Catalog = _main.get("catalog") as Catalog
			var st: FarmState = _main.get("state") as FarmState
			var stage := _stages[_stage_i]
			if cat != null and st != null:
				if stage == "mid":
					while Farm.plot_count(cat, st) < 8:
						if not Farm.can_buy(cat, st, "extra_plot"):
							st.brains = LogMoney.parse(st.brains).add(1.0e12)
							st.coins = LogMoney.parse(st.coins).add(1.0e12)
						Farm.buy(cat, st, "extra_plot")
				elif stage == "max":
					MaxUpgradesBot.max_all_catalog(cat, st)
			var view: FarmView = _main.get("view") as FarmView
			if view != null:
				view.pose_for_shot()
				view.refresh()
			_phase = "shot"
			_wait = 8
			return false
		"shot":
			var sz := SIZES[_size_i]
			var tag := "%s-%dx%d" % [_stages[_stage_i], sz.x, sz.y]
			var err := CaptureUtil.shoot_png(root, OUT, "pt8-6-farm-%s" % tag)
			if err != OK:
				push_error("PT8_6 capture failed " + tag)
				quit(1)
				return true
			_stage_i += 1
			if _stage_i >= _stages.size():
				_size_i += 1
				_phase = "size"
				_wait = 3
			else:
				_phase = "prep"
				_wait = 6
			return false
		"hover":
			root.size = Vector2i(1920, 1080)
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", Vector2i(1920, 1080))
			if _main.has_method("pt7_farm_proof_prepare_starter"):
				_main.call("pt7_farm_proof_prepare_starter")
			var view: FarmView = _main.get("view") as FarmView
			if view != null and view.plot_nodes.size() > 0:
				view.pose_for_shot()
				view.refresh()
				var plot := view.plot_nodes[0] as PlotView
				CaptureUtil.warp_pointer_hover(plot)
				plot._sync_crop_name_visible()
			_wait = 10
			_phase = "hover_shot"
			return false
		"hover_shot":
			CaptureUtil.shoot_png(root, OUT, "pt8-6-farm-hover-name-1920x1080")
			print("PT8_6_ISO_PROOFS done")
			quit(0)
			return true
	return false
