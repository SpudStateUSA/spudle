extends SceneTree

# SC-38: regenerate 2560×1440 raid walk-home proofs only.
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")

const OUT := "docs/proof/pt8-raid"
const SIZE := Vector2i(2560, 1440)

var _delegate: SceneTree
var _main: Node
var _wait := 0
var _phase := "boot"
var _frame := 0
var _pass_name := ""


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			root.size = SIZE
			_main.apply_window_size(SIZE)
			_main.call_deferred("_enter_farm")
			_phase = "prep"
			_wait = 52
			return false
		"prep":
			_main.apply_window_size(SIZE)
			var st: FarmState = _main.get("state") as FarmState
			var settings: GameSettings = _main.get("settings") as GameSettings
			settings.tooltips = true
			Tutorial.finish(st)
			st.raid_wait = 18.5
			(_main.get("view") as FarmView).refresh()
			var raid := _main.find_child("RaidButton", true, false) as RaidNavButton
			raid.clear_walk_home_tip()
			CaptureUtil.warp_pointer_hover(raid)
			_phase = "tooltip_wait"
			_frame = 42
			_wait = 1
			return false
		"tooltip_wait":
			var raid2 := _main.find_child("RaidButton", true, false) as RaidNavButton
			CaptureUtil.warp_pointer_hover(raid2)
			raid2._process(0.0)
			var tip := raid2.get_walk_home_tip_panel()
			if tip != null:
				tip._process(0.0)
			if _frame > 0:
				_frame -= 1
				_wait = 1
				return false
			_phase = "shot_a"
			_wait = 10
			return false
		"shot_a":
			_shoot("t0")
			_phase = "advance"
			_wait = 2
			return false
		"advance":
			var st: FarmState = _main.get("state") as FarmState
			var cat: Catalog = _main.get("catalog") as Catalog
			Farm.advance(cat, st, 4.0)
			(_main.get("view") as FarmView).refresh()
			CaptureUtil.warp_pointer_hover(_main.find_child("RaidButton", true, false) as Control)
			_phase = "hold"
			_frame = 48
			_wait = 1
			return false
		"hold":
			var raid := _main.find_child("RaidButton", true, false) as RaidNavButton
			CaptureUtil.warp_pointer_hover(raid)
			raid._process(0.0)
			var tip2 := raid.get_walk_home_tip_panel()
			if tip2 != null:
				tip2._process(0.0)
			if _frame > 0:
				_frame -= 1
				_wait = 1
				return false
			_phase = "shot_b"
			_wait = 10
			return false
		"shot_b":
			_shoot("t4")
			print("PT8_RAID_2560 done")
			quit(0)
			return true
	return false


func _shoot(tag: String) -> void:
	var raid := _main.find_child("RaidButton", true, false) as RaidNavButton
	CaptureUtil.warp_pointer_hover(raid)
	if not raid._pointer_over_raid():
		push_error("PT8_RAID_2560 pointer not over raid %s" % tag)
	if not raid.has_visible_walk_home_tip():
		push_error("PT8_RAID_2560 no live panel %s" % tag)
	var stem := "pt8-raid-walk-hover-%s-2560x1440" % tag
	CaptureUtil.shoot_png(root, OUT, stem)
	var path := OUT.path_join(stem + ".png")
	if raid.has_visible_walk_home_tip() and not CaptureUtil.proof_has_walk_home_band(path, raid):
		push_error("PT8_RAID_2560 pixel check failed %s" % path)
	_pass_name = stem
