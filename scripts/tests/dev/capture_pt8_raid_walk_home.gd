extends SceneTree

# PT8-4 (SC-38): real pointer hover on walk-home Raid; two timestamps per size.
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")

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
var _shot_name := ""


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
			_wait = 28 + _size_i * 12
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
			_frame = 28 + _size_i * 14
			return false
		"tooltip_wait":
			var raid2 := _main.find_child("RaidButton", true, false) as RaidNavButton
			if raid2 != null:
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
			_wait = 8
			return false
		"shot_a":
			var raid_shot := _main.find_child("RaidButton", true, false) as RaidNavButton
			CaptureUtil.warp_pointer_hover(raid_shot)
			_verify_live_tip(raid_shot, "t0")
			var tag := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			_shot_name = "pt8-raid-walk-hover-t0-%s" % tag
			CaptureUtil.shoot_png(root, OUT, _shot_name)
			_pixel_check(raid_shot, _shot_name)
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
			_wait = 1
			_frame = 40
			return false
		"hold":
			var raid_hold := _main.find_child("RaidButton", true, false) as RaidNavButton
			if raid_hold != null:
				CaptureUtil.warp_pointer_hover(raid_hold)
				raid_hold._process(0.0)
				var tip2 := raid_hold.get_walk_home_tip_panel()
				if tip2 != null:
					tip2._process(0.0)
			if _frame > 0:
				_frame -= 1
				_wait = 1
				return false
			_phase = "shot_b"
			_wait = 8
			return false
		"shot_b":
			var raid_b := _main.find_child("RaidButton", true, false) as RaidNavButton
			CaptureUtil.warp_pointer_hover(raid_b)
			_verify_live_tip(raid_b, "t4")
			var tag2 := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			_shot_name = "pt8-raid-walk-hover-t4-%s" % tag2
			CaptureUtil.shoot_png(root, OUT, _shot_name)
			_pixel_check(raid_b, _shot_name)
			_main.queue_free()
			_main = null
			_size_i += 1
			_phase = "boot"
			_wait = 4
			return false
	return false


func _verify_live_tip(raid: RaidNavButton, tag: String) -> void:
	if raid == null or not raid.walk_home_locked:
		push_error("PT8_RAID raid not walk-home locked %s %s" % [tag, str(SIZES[_size_i])])
		return
	if not raid._pointer_over_raid():
		push_error("PT8_RAID pointer not over raid %s %s" % [tag, str(SIZES[_size_i])])
	if not raid.has_visible_walk_home_tip():
		push_error("PT8_RAID no live walk-home panel %s %s" % [tag, str(SIZES[_size_i])])
	var tip := raid.get_walk_home_tip_panel()
	if tip == null or not tip.visible:
		push_error("PT8_RAID walk-home panel not visible %s %s" % [tag, str(SIZES[_size_i])])
		return
	for child in tip.get_children():
		if child is Label:
			var body := child as Label
			if not body.text.contains("Returns in"):
				push_error("PT8_RAID tooltip text missing Returns in (%s) %s %s" % [body.text, tag, str(SIZES[_size_i])])


func _pixel_check(raid: RaidNavButton, shot_stem: String) -> void:
	if raid == null or not raid.has_visible_walk_home_tip():
		return
	var path := OUT.path_join(shot_stem + ".png")
	if not CaptureUtil.proof_has_walk_home_band(path, raid):
		push_error("PT8_RAID proof PNG lacks readable tooltip band: %s" % path)
