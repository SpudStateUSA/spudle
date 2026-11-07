extends SceneTree

# PT8 SC-38: integration — real warp + live walk-home panel (requires Xvfb / display).
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")

var _failures := 0
var _phase := "boot"
var _wait := 0
var _frames := 0
var _view: FarmView
var _raid: RaidNavButton


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			var shipped := Catalog.load_dir("res://data")
			if shipped.error != "":
				_record_fail("catalog %s" % shipped.error)
				_finish()
				return true
			var farm := Farm.new_game(shipped)
			Tutorial.finish(farm)
			farm.raid_wait = 9.0
			_view = FarmView.new()
			root.add_child(_view)
			_view.theme = ShellTheme.build(28)
			_view.size = Vector2(1920, 1080)
			_view.setup(shipped, farm, GameSettings.defaults())
			_view.refresh()
			_raid = _view.find_child("RaidButton", true, false) as RaidNavButton
			_phase = "settle"
			_wait = 10
			return false
		"settle":
			CaptureUtil.warp_pointer_hover(_raid)
			_phase = "tick"
			_frames = 36
			_wait = 0
			return false
		"tick":
			CaptureUtil.warp_pointer_hover(_raid)
			_raid._process(0.016)
			var tip := _raid.get_walk_home_tip_panel()
			if tip != null:
				tip._process(0.016)
			_frames -= 1
			if _frames > 0:
				_wait = 1
				return false
			if not _raid._pointer_over_raid():
				_record_fail("pointer not over raid after warp")
			elif not _raid.has_visible_walk_home_tip():
				_record_fail("no live walk-home panel after warp")
			else:
				var hover := _raid.get_walk_home_tip_panel()
				var body: Label = null
				for child in hover.get_children():
					if child is Label:
						body = child as Label
				if body == null or not body.text.contains("Returns in"):
					_record_fail("panel text missing countdown")
				else:
					print("RAID_HOVER_INTEGRATION PASS walk-home hover warp")
			_finish()
			return true
	return false


func _record_fail(msg: String) -> void:
	push_error("RAID_HOVER_INTEGRATION FAIL %s" % msg)
	_failures += 1


func _finish() -> void:
	if _failures > 0:
		print("RAID_HOVER_INTEGRATION FAILED %d" % _failures)
		quit(1)
		return
	print("RAID_HOVER_INTEGRATION OK")
	quit(0)
