extends SceneTree

const EconomyTests = preload("res://scripts/tests/suites/economy_tests.gd")
const FarmView = preload("res://scripts/ui/farm_view.gd")


func _init() -> void:
	var host := _Host.new()
	EconomyTests._test_format_shop(host)
	if not host.ok:
		push_error("REPRO_PT8_11_SHOP_FORMAT FAIL")
		for line in host.lines:
			push_error(line)
		quit(1)
		return
	print("REPRO_PT8_11_SHOP_FORMAT PASS")
	quit(0)


class _Host:
	var ok := true
	var lines: PackedStringArray = []

	func expect(cond: bool, msg: String) -> void:
		if not cond:
			ok = false
			lines.append(msg)
