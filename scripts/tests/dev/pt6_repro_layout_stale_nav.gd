extends SceneTree

## Reproduces the old failure class: lay out the iso field while BottomBar still sits
## at a stale position (before _layout_nav). Prints PT6_2_FAIL... for Dev Desk paste.

var _main: Node
var _step := 0
var _wait := 0


func _process(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	match _step:
		0:
			var packed := load("res://scenes/main.tscn") as PackedScene
			_main = packed.instantiate()
			root.add_child(_main)
			root.size = Vector2i(1280, 720)
			_wait = 8
			_step = 1
		1:
			if _main.get("catalog") == null:
				_wait = 2
				return false
			_main.call_deferred("_enter_farm")
			_wait = 35
			_step = 2
		2:
			var view: FarmView = _main.get("view") as FarmView
			var state: FarmState = _main.get("state") as FarmState
			var cat: Catalog = _main.get("catalog") as Catalog
			if view == null or state == null or cat == null:
				print("PT6_REPRO missing view/state/catalog")
				quit(1)
				return true
			state.tutorial_done = true
			state.tutorial_offer = false
			var MaxUpgradesBot := load("res://scripts/tests/dev/max_upgrades_bot.gd") as GDScript
			MaxUpgradesBot.max_all_catalog(cat, state)
			# Stale bar at the top of the farm: simulates layout before _layout_nav ran.
			var bar := view.find_child("BottomBar", true, false) as Control
			var field := view.find_child("IsoField", true, false) as Control
			if bar == null or field == null:
				print("PT6_REPRO missing BottomBar or IsoField")
				quit(1)
				return true
			var xf := view.get_global_transform().affine_inverse()
			var top_global := field.get_global_rect().position + Vector2(12, 12)
			bar.position = xf * top_global
			bar.reset_size()
			for c in bar.get_children():
				if c is Control:
					(c as Control).reset_size()
			view.call("_layout_iso")
			var msg := view.assert_max_plot_field_clearance()
			print("PT6_REPRO_RESULT ", msg)
			# Exit 0 when msg is non-empty (stale-nav repro shows PT6_2_FAIL); exit 2 when clearance already passes.
			quit(0 if msg != "" else 2)
			return true
	return false
