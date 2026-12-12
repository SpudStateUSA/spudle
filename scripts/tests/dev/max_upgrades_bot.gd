extends SceneTree

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const OUT := "docs/proof/m7"

var _main: Node
var _wait := 0
var _size_i := 0
var _phase := "boot"


func _init() -> void:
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
		"size":
			if _size_i >= SIZES.size():
				print("MAX_UPGRADES_PROOF done")
				quit(0)
				return true
			root.size = SIZES[_size_i]
			if _main.has_method("apply_window_size"):
				_main.apply_window_size(SIZES[_size_i])
			_main.call_deferred("_enter_farm")
			_phase = "farm"
			_wait = 30
		"farm":
			_max_all(_main)
			var view: FarmView = _main.get("view")
			if view != null:
				view.refresh()
			_phase = "shot"
			_wait = 15
		"shot":
			var sz := SIZES[_size_i]
			var path := "%s/max-upgrades-field-%dx%d.png" % [OUT, sz.x, sz.y]
			var img := root.get_viewport().get_texture().get_image()
			img.save_png(path)
			print("MAX_UPGRADES_SHOT ", path)
			_size_i += 1
			_phase = "size"
			_wait = 2
	return false


static func max_all_catalog(cat: Catalog, state: FarmState) -> void:
	if cat == null or state == null:
		return
	for id in cat.upgrade_order:
		var up: Dictionary = cat.upgrades[id]
		var max_lv := int(up.get("max_level", 0))
		while true:
			if max_lv > 0 and Farm.level(state, id) >= max_lv:
				break
			if not Farm.can_buy(cat, state, id):
				state.fertilizer = LogMoney.parse(state.fertilizer).add(1.0e15)
				state.coins = LogMoney.parse(state.coins).add(1.0e15)
			var r := Farm.buy(cat, state, id)
			if not bool(r.ok):
				break


static func _max_all(main: Node) -> void:
	var cat: Catalog = main.get("catalog") as Catalog
	var state: FarmState = main.get("state") as FarmState
	max_all_catalog(cat, state)
