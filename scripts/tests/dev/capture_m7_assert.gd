extends RefCounted
class_name CaptureM7Assert


static func fail(msg: String) -> void:
	push_error("CAPTURE_M7_ASSERT: " + msg)


static func nav_gated(host: Node) -> bool:
	if host == null:
		fail("nav_gated: host null")
		return false
	var guide: TutorialOverlay = host.get("guide") as TutorialOverlay
	if guide != null and guide.visible:
		fail("nav_gated: tutorial overlay visible")
		return false
	var scoop := host.find_child("ScoopButton", true, false) as Button
	var chip := host.find_child("ScoopChip", true, false) as Button
	if scoop == null or not scoop.visible:
		fail("nav_gated: ScoopButton missing or hidden")
		return false
	if chip != null and chip.visible:
		fail("nav_gated: ScoopChip should be hidden")
		return false
	for nm in ["RaidButton", "CrewButton", "LabButton", "RebirthButton"]:
		var tab := host.find_child(nm, true, false) as Button
		if tab == null or not tab.visible:
			fail("nav_gated: %s missing or hidden" % nm)
			return false
		if not tab.disabled:
			fail("nav_gated: %s should be locked (disabled)" % nm)
			return false
	return true


static func scoop_chip(host: Node) -> bool:
	if host == null:
		fail("scoop_chip: host null")
		return false
	var scoop := host.find_child("ScoopButton", true, false) as Button
	var chip := host.find_child("ScoopChip", true, false) as Button
	if chip == null or not chip.visible:
		fail("scoop_chip: ScoopChip missing or hidden")
		return false
	if scoop != null and scoop.visible:
		fail("scoop_chip: ScoopButton should be hidden when chip shows")
		return false
	if chip.text.findn("crew") < 0 and chip.text.findn("scoop") < 0:
		fail("scoop_chip: unexpected chip text: %s" % chip.text)
		return false
	return true


static func spend_confirm(host: Node) -> bool:
	if host == null:
		fail("spend_confirm: host null")
		return false
	var panel: Panel = host.get("confirm") as Panel
	if panel == null or not panel.visible:
		fail("spend_confirm: confirm panel not visible")
		return false
	var body: Label = host.get("confirm_body") as Label
	var detail: Label = host.get("confirm_detail") as Label
	if body == null or detail == null:
		fail("spend_confirm: missing confirm labels")
		return false
	if body.text.findn("Spend") < 0:
		fail("spend_confirm: unexpected confirm title: %s" % body.text)
		return false
	if detail.text.length() < 4:
		fail("spend_confirm: empty detail")
		return false
	return true


static func tutorial_grow(host: Node) -> bool:
	if host == null:
		fail("tutorial_grow: host null")
		return false
	var guide: TutorialOverlay = host.get("guide") as TutorialOverlay
	if guide == null or not guide.visible:
		fail("tutorial_grow: coach not visible")
		return false
	var title := guide.find_child("TutorialTitle", true, false) as Label
	var prog := guide.find_child("TutorialProgress", true, false) as Label
	if title == null or prog == null:
		fail("tutorial_grow: missing title or progress")
		return false
	if title.text.findn("Plots grow") < 0:
		fail("tutorial_grow: want Plots grow, got: %s" % title.text)
		return false
	if prog.text.findn("Step 1 of 7") < 0:
		fail("tutorial_grow: want Step 1 of 7, got: %s" % prog.text)
		return false
	return true
