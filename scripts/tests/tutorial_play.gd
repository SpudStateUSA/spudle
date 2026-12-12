extends RefCounted

var expect: Callable
var root: Window
var phase := "fresh"
var shell: Node
var age := 0.0
var empty_for := 0.0
var step_id := ""
var step_age := 0.0
var last_click := 0
var grow_at := -1
var grow_ms := -1
var seen := {}
var failed := false
var switching := false
var max_age := 180.0


func setup(host: SceneTree) -> void:
	expect = Callable(host, "expect")
	root = host.root
	_boot()


func tick(delta: float) -> bool:
	if failed:
		return true
	if switching:
		if shell != null and is_instance_valid(shell):
			return false
		shell = null
		switching = false
		_boot()
		return false
	if shell == null or not is_instance_valid(shell):
		_fail("the tutorial shell left the tree")
		return true
	age += delta
	if age > max_age:
		_fail("the %s tutorial did not finish (last step %s)" % [phase, step_id])
		return true
	if _click_title():
		return false
	if _dismiss_tutorial_offer():
		return false
	if _dismiss_find_notice():
		return false
	if _dismiss_away_popup():
		return false
	if _click_offer():
		return false
	var state: FarmState = shell.get("state")
	if state == null:
		return false
	var step := Tutorial.current(state)
	if step.is_empty():
		empty_for += delta
		if empty_for < 0.75 or not _phase_done(state):
			return false
		return _finish_phase(state)
	empty_for = 0.0
	_drive(state, step, delta)
	return failed


func _boot() -> void:
	var path := "user://tutorial_%s.json" % phase
	OS.set_environment("SPUD_SAVE", path)
	_clear_save(path)
	if phase == "progress":
		_write_veteran(path)
	age = 0.0
	empty_for = 0.0
	step_id = ""
	step_age = 0.0
	seen = {}
	shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.name = "PlayShell"
	root.add_child(shell)
	if shell.has_method("apply_window_size"):
		shell.apply_window_size(Vector2i(1280, 720))


func _finish_phase(state: FarmState) -> bool:
	if phase == "fresh":
		_expect_seen(Tutorial.STEPS)
		expect.call(grow_ms >= 0 and grow_ms < 3000, "step 2 completes within 3s on a fresh save (%d ms)" % grow_ms)
		if failed:
			return true
		_drop_shell()
		phase = "progress"
		switching = true
		return false
	# Progress = migrated save: main tutorial already finished; optional minis are offered separately.
	expect.call(not state.tutorial_offer, "the progressed run answers the tutorial offer")
	_drop_shell()
	return true


func _drop_shell() -> void:
	if shell != null and is_instance_valid(shell):
		shell.queue_free()


func _drive(state: FarmState, step: Dictionary, delta: float) -> void:
	var id := str(step.get("id", ""))
	var event_name := str(step.get("event", ""))
	if id == "wallet_gain" and not seen.has("grow"):
		seen["grow"] = true
		if phase == "fresh" and grow_ms < 0:
			grow_ms = 0
	if id != step_id:
		if step_id != "":
			seen[step_id] = true
		step_id = id
		step_age = 0.0
		seen[id] = true
		if phase == "fresh" and id == "grow" and grow_at < 0:
			grow_at = Time.get_ticks_msec()
	else:
		step_age += delta
	if phase == "fresh" and grow_at >= 0 and id != "grow" and grow_ms < 0:
		grow_ms = Time.get_ticks_msec() - grow_at
	var limit := 8.0
	if id == "grow":
		limit = 3.0
	elif id == "results":
		limit = 50.0
	if step_age > limit:
		var target := _click_target(state, event_name)
		var target_name := ""
		if target != null:
			target_name = str(target.name)
		_fail("step %s did not advance by clicking %s (%s)" % [id, target_name, event_name])
		return
	if event_name == "plot_ripe":
		if shell.has_method("_sync_tutorial"):
			shell.call("_sync_tutorial")
		var cat: Catalog = shell.get("catalog")
		if cat != null:
			var grow_time := Farm.grow_duration(cat, state, str(state.plots[0].crop_id))
			state.plots[0]["elapsed"] = grow_time
		if shell.has_method("_on_collect"):
			shell.call("_on_collect", 0)
		return
	if event_name == "wallet_updated":
		if str(Tutorial.current(state).get("event", "")) != "wallet_updated":
			return
		if shell.has_method("_sync_tutorial"):
			shell.call("_sync_tutorial")
		var cat: Catalog = shell.get("catalog")
		if cat != null:
			var grow_time := Farm.grow_duration(cat, state, str(state.plots[0].crop_id))
			state.plots[0]["elapsed"] = grow_time
		if shell.has_method("_on_collect"):
			shell.call("_on_collect", 0)
		shell.call("_note_wallet_gain")
		return
	if event_name == "collection_opened":
		var node := shell.find_child("CollectionButton", true, false) as Control
		if node != null:
			node.emit_signal("pressed")
			shell.call("_open_crew")
		return
	var target := _click_target(state, event_name)
	if target == null or not target.is_visible_in_tree():
		return
	if id == "buy_upgrade" and step_age > 1.5:
		var cat: Catalog = shell.get("catalog")
		if cat != null:
			var price := Farm.cost(cat, state, "super_fertilizer")
			if price >= 0.0:
				state.fertilizer = LogMoney.larger(state.fertilizer, price)
			if Farm.can_buy(cat, state, "super_fertilizer"):
				var bought := Farm.buy(cat, state, "super_fertilizer")
				if bool(bought.ok):
					shell.call("_note_tutorial", "bought_upgrade")
					shell.call("_stamp_and_save")
					return
	if target is Button and (target as Button).disabled:
		return
	if target.get_global_rect().size.x < 4.0 or target.get_global_rect().size.y < 4.0:
		return
	var now := Time.get_ticks_msec()
	if now - last_click < 350:
		return
	last_click = now
	_click(target)


func _click_target(state: FarmState, event_name: String) -> Control:
	if event_name == "acknowledge":
		return shell.find_child("TutorialNext", true, false) as Control
	var name := Tutorial.target_for(state, _ctx())
	if name == "":
		return null
	var node := shell.find_child(name, true, false) as Control
	if node != null:
		return node
	if name.begins_with("JobPlus_harvest"):
		var rows := shell.find_children("JobPlus_harvest_*", "Button", true, false)
		if rows.is_empty():
			return null
		return rows[0] as Control
	if name.begins_with("SquadPlus_"):
		var squad := shell.find_children("SquadPlus_*", "Button", true, false)
		if squad.is_empty():
			return null
		return squad[0] as Control
	return null


func _ctx() -> Dictionary:
	var battle := shell.find_child("BattleView", true, false)
	var battle_visible: bool = battle != null and bool(battle.visible)
	var results_open := false
	if battle != null and battle.has_method("showing_results"):
		results_open = bool(battle.call("showing_results"))
	var battle_open: bool = battle_visible and not results_open
	return {
		"crew_open": _shown("CrewCard"),
		"raid_open": _shown("RaidPicker"),
		"battle_open": battle_open,
		"results_open": results_open,
		"lab_open": _shown("LabCard"),
		"rebirth_open": _shown("RebirthCard"),
	}


func _click_title() -> bool:
	if str(shell.get("_screen")) != "title":
		return false
	var play := shell.find_child("PlayButton", true, false) as Control
	if play == null or not play.is_visible_in_tree():
		return false
	var now := Time.get_ticks_msec()
	if now - last_click < 400:
		return true
	last_click = now
	_click(play)
	return true


func _dismiss_away_popup() -> bool:
	var away := shell.find_child("AwayPopup", true, false) as Control
	if away == null or not away.visible:
		return false
	var dismiss := shell.find_child("AwayDismiss", true, false) as Control
	if dismiss == null or not dismiss.is_visible_in_tree():
		return false
	var now := Time.get_ticks_msec()
	if now - last_click < 350:
		return true
	last_click = now
	_click(dismiss)
	if shell.has_method("_sync_tutorial"):
		shell.call("_sync_tutorial")
	return true


func _dismiss_find_notice() -> bool:
	var notice := shell.find_child("LaterNotice", true, false) as Control
	if notice == null or not notice.visible:
		return false
	var fine := shell.find_child("Fine", true, false) as Control
	if fine == null or not fine.is_visible_in_tree():
		return false
	var now := Time.get_ticks_msec()
	if now - last_click < 350:
		return true
	last_click = now
	_click(fine)
	return true


func _dismiss_tutorial_offer() -> bool:
	# Migrated saves get `tutorial_offer` and a blocking dialog before minis; progress run declines it.
	if phase != "progress":
		return false
	var not_now := shell.find_child("NotNow", true, false) as Control
	if not_now == null or not not_now.is_visible_in_tree():
		return false
	var now := Time.get_ticks_msec()
	if now - last_click < 400:
		return true
	last_click = now
	_click(not_now)
	return true


func _click_offer() -> bool:
	var take := shell.find_child("TakeTutorial", true, false) as Control
	if take == null or not take.is_visible_in_tree():
		return false
	var now := Time.get_ticks_msec()
	if now - last_click < 400:
		return true
	last_click = now
	_click(take)
	return true


func _click(node: Control) -> void:
	var at := node.get_global_rect().get_center()
	var vp := node.get_viewport()
	if vp == null:
		return
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	vp.push_input(motion, true)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = at
	down.global_position = at
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	vp.push_input(down, true)
	var up := down.duplicate() as InputEventMouseButton
	up.pressed = false
	up.button_mask = 0
	vp.push_input(up, true)


func _any_ready(state: FarmState) -> bool:
	var catalog: Catalog = shell.get("catalog")
	if catalog == null:
		return false
	for i in state.plots.size():
		if Farm.is_ready(catalog, state, i):
			return true
	return false


func _phase_done(state: FarmState) -> bool:
	if not state.tutorial_done or state.tutorial_mini != "":
		return false
	if phase == "fresh":
		# Seven-beat main tutorial only; lab/rebirth minis unlock after first rebirth.
		return true
	return state.lab_tutorial_done and state.rebirth_tutorial_done and not state.tutorial_offer


func _shown(node_name: String) -> bool:
	var node := shell.find_child(node_name, true, false) as CanvasItem
	return node != null and node.visible


func _expect_seen(table: Array) -> void:
	for step in table:
		var id := str(step.get("id", ""))
		expect.call(bool(seen.get(id, false)), "%s run reaches %s by a real click" % [phase, id])


func _fail(message: String) -> void:
	failed = true
	expect.call(false, message)


func _clear_save(path: String) -> void:
	for suffix in ["", ".tmp", ".bak", ".bak.1", ".bak.2", ".unreadable"]:
		var candidate: String = path + str(suffix)
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(candidate))


func _write_veteran(path: String) -> void:
	var payload := {
		"version": 4,
		"fertilizer": 200,
		"coins": 120,
		"grown": 8,
		"run_fertilizer": 20000000000.0,
		"army": {"shambler_russet": 2},
		"crew": {"harvest": {"shambler_russet": 1}},
		"plots": [
			{"crop_id": "shambler_russet", "elapsed": 0},
			{"crop_id": "plain_potato", "elapsed": 0},
			{"crop_id": "plain_potato", "elapsed": 0},
			{"crop_id": "shambler_russet", "elapsed": 0},
		],
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(payload))
	file.close()
