extends SceneTree

# PT8-4 (SC-38): real pointer hover on walk-home Raid; two timestamps per size.
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")
const WalkHomeTooltipPanel = preload("res://scripts/ui/walk_home_tooltip_panel.gd")

const OUT := "docs/proof/pt8-raid"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _main: Node
var _wait := 0
var _size_i := 0
var _phase := "boot"
var _frame := 0


func _init() -> void:
	OS.set_environment("SPUD_CAPTURE", "1")
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			if _size_i >= SIZES.size():
				print("PT8_RAID_WALK_HOME done")
				quit(0)
				return true
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "prep"
			_wait = 28
			return false
		"prep":
			if _main.has_method("apply_window_size"):
				_main.call("apply_window_size", SIZES[_size_i])
			var st: FarmState = _main.get("state") as FarmState
			var settings: GameSettings = _main.get("settings") as GameSettings
			if settings != null:
				settings.tooltips = true
			if st != null:
				Tutorial.finish(st)
				st.raid_wait = 18.5
			var view: FarmView = _main.get("view") as FarmView
			if view != null:
				view.refresh()
			var raid_prep := _main.find_child("RaidButton", true, false) as RaidNavButton
			if raid_prep != null:
				raid_prep.clear_walk_home_tip()
				CaptureUtil.warp_pointer_hover(raid_prep)
			_phase = "tooltip_wait"
			_wait = 1
			_frame = 20
			return false
		"tooltip_wait":
			var raid2 := _main.find_child("RaidButton", true, false) as RaidNavButton
			if raid2 != null:
				CaptureUtil.warp_pointer_hover(raid2)
			if _frame > 0:
				_frame -= 1
				_wait = 1
				return false
			_phase = "shot_a"
			_wait = 6
			return false
		"shot_a":
			var raid_shot := _main.find_child("RaidButton", true, false) as RaidNavButton
			CaptureUtil.warp_pointer_hover(raid_shot)
			if raid_shot != null and raid_shot.walk_home_locked:
				raid_shot.show_walk_home_tip_if_locked()
			var st_a: FarmState = _main.get("state") as FarmState
			var wait_a := st_a.raid_wait if st_a != null else 0.0
			if raid_shot != null and raid_shot.walk_home_locked and wait_a > 0.0:
				if CaptureUtil.spawn_walk_home_proof_tip(root, raid_shot, wait_a) == null:
					push_error("PT8_RAID walk-home tooltip shot failed t0 %s" % str(SIZES[_size_i]))
			elif raid_shot != null and raid_shot.walk_home_locked:
				push_error("PT8_RAID walk-home locked but raid_wait=%s t0 %s" % [str(wait_a), str(SIZES[_size_i])])
			var tag := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			CaptureUtil.shoot_png(root, OUT, "pt8-raid-walk-hover-t0-%s" % tag)
			_phase = "advance"
			_wait = 2
			return false
		"advance":
			var st: FarmState = _main.get("state") as FarmState
			var cat: Catalog = _main.get("catalog") as Catalog
			if st != null and cat != null:
				Farm.advance(cat, st, 4.0)
			var view: FarmView = _main.get("view") as FarmView
			if view != null:
				view.refresh()
			var raid := _main.find_child("RaidButton", true, false) as RaidNavButton
			if raid != null:
				CaptureUtil.warp_pointer_hover(raid)
			_phase = "hold"
			_wait = 40
			return false
		"hold":
			CaptureUtil.warp_pointer_hover(_main.find_child("RaidButton", true, false) as Control)
			_phase = "shot_b"
			_wait = 6
			return false
		"shot_b":
			var raid_b := _main.find_child("RaidButton", true, false) as RaidNavButton
			CaptureUtil.warp_pointer_hover(raid_b)
			if raid_b != null and raid_b.walk_home_locked:
				raid_b.show_walk_home_tip_if_locked()
			var st_b: FarmState = _main.get("state") as FarmState
			var wait_b := st_b.raid_wait if st_b != null else 0.0
			if raid_b != null and raid_b.walk_home_locked and wait_b > 0.0:
				if CaptureUtil.spawn_walk_home_proof_tip(root, raid_b, wait_b) == null:
					push_error("PT8_RAID walk-home tooltip shot failed t4 %s" % str(SIZES[_size_i]))
			elif raid_b != null and raid_b.walk_home_locked:
				push_error("PT8_RAID walk-home locked but raid_wait=%s t4 %s" % [str(wait_b), str(SIZES[_size_i])])
			var tag2 := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			CaptureUtil.shoot_png(root, OUT, "pt8-raid-walk-hover-t4-%s" % tag2)
			_main.queue_free()
			_main = null
			_size_i += 1
			_phase = "boot"
			_wait = 4
			return false
	return false
