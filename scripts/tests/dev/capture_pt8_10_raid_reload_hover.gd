extends SceneTree

# PT8-10: walk-home hover after save reload (single countdown card only).
const CaptureUtil = preload("res://scripts/tools/capture_util.gd")

const OUT := "docs/proof/pt8-raid"
const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var _view: FarmView
var _wait := 0
var _size_i := 0
var _phase := "boot"
var _frame := 0
var _save_path := "/tmp/spud-pt8-10-raid-reload.json"
var _catalog: Catalog


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		"boot":
			if _size_i >= SIZES.size():
				print("PT8_10_RAID_RELOAD done")
				quit(0)
				return true
			_catalog = Catalog.load_dir("res://data")
			if _catalog.error != "":
				push_error("PT8_10 catalog %s" % _catalog.error)
				quit(1)
				return true
			var farm := Farm.new_game(_catalog)
			Tutorial.finish(farm)
			farm.raid_wait = 22.0
			if not SaveGame.write(farm, _save_path):
				push_error("PT8_10 save failed")
				quit(1)
				return true
			var loaded := SaveGame.load_or_new(_catalog, _save_path)
			_view = FarmView.new()
			root.add_child(_view)
			_view.theme = ShellTheme.build(28)
			_view.size = Vector2(SIZES[_size_i])
			_view.setup(_catalog, loaded, GameSettings.defaults())
			var settings := _view.get("settings") as GameSettings
			if settings != null:
				settings.tooltips = true
			_view.refresh()
			_phase = "hover_wait"
			_wait = 6
			_frame = 24
			return false
		"hover_wait":
			var raid := _view.find_child("RaidButton", true, false) as RaidNavButton
			if raid != null:
				if raid.tooltip_text != "":
					push_error("PT8_10 native tooltip_text should be empty after reload at %s" % str(SIZES[_size_i]))
				raid.clear_walk_home_tip()
				CaptureUtil.warp_pointer_hover(raid)
				raid._process(0.0)
				var tip := raid.get_walk_home_tip_panel()
				if tip != null:
					tip._process(0.0)
			if _frame > 0:
				_frame -= 1
				_wait = 1
				return false
			_phase = "shot"
			_wait = 4
			return false
		"shot":
			var raid_shot := _view.find_child("RaidButton", true, false) as RaidNavButton
			CaptureUtil.warp_pointer_hover(raid_shot)
			if raid_shot == null or not raid_shot.has_visible_walk_home_tip():
				push_error("PT8_10 reload missing live panel %s" % str(SIZES[_size_i]))
			var tag := "%dx%d" % [SIZES[_size_i].x, SIZES[_size_i].y]
			var stem := "pt8-10-raid-walk-reload-%s" % tag
			CaptureUtil.shoot_png(root, OUT, stem)
			if raid_shot != null:
				var path := OUT.path_join(stem + ".png")
				if not CaptureUtil.proof_has_walk_home_band(path, raid_shot):
					push_error("PT8_10 reload proof lacks tooltip band %s" % path)
			_view.queue_free()
			_view = null
			DirAccess.remove_absolute(_save_path)
			_size_i += 1
			_phase = "boot"
			_wait = 2
			return false
	return false
