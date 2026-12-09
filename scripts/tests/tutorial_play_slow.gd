extends "res://scripts/tests/tutorial_play.gd"

const STALL_AFTER_IDLE := 120.0

var step_idle := 30.0
var stall_after_idle := STALL_AFTER_IDLE
var step_phase := "idle"
var idle_left := 0.0
var act_age := 0.0
var idle_snapshot: Dictionary = {}


func setup(host: SceneTree) -> void:
	var from_env := OS.get_environment("SPUD_STEP_IDLE")
	if from_env != "":
		step_idle = maxf(1.0, float(from_env))
	var stall_env := OS.get_environment("SPUD_STALL_AFTER_IDLE")
	if stall_env != "":
		stall_after_idle = maxf(5.0, float(stall_env))
	max_age = 9000.0
	super.setup(host)
	var settings: GameSettings = shell.get("settings") as GameSettings
	if settings != null:
		settings.hold_to_confirm = false
	var farm: FarmView = shell.get("view") as FarmView
	if farm != null:
		farm.refresh()


func _finish_phase(state: FarmState) -> bool:
	if phase == "fresh":
		_expect_seen(Tutorial.STEPS)
		var limit_ms := int((step_idle + 15.0) * 1000.0)
		expect.call(grow_ms >= 0 and grow_ms < limit_ms, "step 2 completes after idle dwell on a fresh save (%d ms)" % grow_ms)
		if failed:
			return true
		_drop_shell()
		phase = "progress"
		switching = true
		return false
	expect.call(not state.tutorial_offer, "the progressed run answers the tutorial offer")
	_drop_shell()
	return true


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
		step_phase = "idle"
		idle_left = 0.0 if id == "wallet_gain" else step_idle
		act_age = 0.0
		idle_snapshot = {}
		seen[id] = true
		if shell.has_method("_sync_tutorial"):
			shell.call("_sync_tutorial")
		if phase == "fresh" and id == "grow" and grow_at < 0:
			grow_at = Time.get_ticks_msec()
		return
	if phase == "fresh" and grow_at >= 0 and id != "grow" and grow_ms < 0:
		grow_ms = Time.get_ticks_msec() - grow_at
	if step_phase == "idle":
		if idle_snapshot.is_empty():
			idle_snapshot = _hold_snapshot(state)
		elif not _hold_unchanged(state, idle_snapshot):
			_fail("step %s changed sim state during a %.0fs idle wait" % [id, step_idle])
		if phase == "fresh" and not seen.has("dwell_1s") and step_idle - idle_left >= 1.0:
			seen["dwell_1s"] = true
			var beat := str(Tutorial.current(state).get("id", ""))
			if beat != "grow" and beat != "wallet_gain":
				_fail("after 1s live play skipped early tutorial beats (got %s)" % beat)
		idle_left -= delta
		if idle_left > 0.0:
			return
		step_phase = "act"
		act_age = 0.0
		idle_snapshot = {}
		if shell.has_method("_sync_tutorial"):
			shell.call("_sync_tutorial")
		return
	act_age += delta
	if act_age > stall_after_idle:
		var target := _click_target(state, event_name)
		var target_name := ""
		if target != null:
			target_name = str(target.name)
		_fail("step %s stalled %.0fs after a %.0fs wait (%s on %s)" % [id, act_age, step_idle, target_name, event_name])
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
	if id == "buy_upgrade" and event_name == "bought_upgrade":
		if shell.has_method("_sync_tutorial"):
			shell.call("_sync_tutorial")
		if shell.has_method("_confirm_dialog_open") and bool(shell.call("_confirm_dialog_open")):
			var yes := shell.find_child("ConfirmYes", true, false) as BaseButton
			if yes != null and yes.is_visible_in_tree():
				yes.emit_signal("pressed")
				return
		if int(state.upgrade_levels.get("extra_gray_matter", 0)) < 1:
			var cat: Catalog = shell.get("catalog")
			if cat != null and shell.has_method("_grant_cost"):
				shell.call("_grant_cost", "extra_gray_matter")
			if cat != null and Farm.can_buy(cat, state, "extra_gray_matter"):
				var bought := Farm.buy(cat, state, "extra_gray_matter")
				if not bool(bought.get("ok", false)) and shell.has_method("_on_buy"):
					shell.call("_on_buy", "extra_gray_matter", 1, false)
			elif shell.has_method("_on_buy"):
				shell.call("_on_buy", "extra_gray_matter", 1, false)
		var cur := Tutorial.current(state)
		if str(cur.get("event", "")) == "bought_upgrade":
			if shell.has_method("_note_tutorial"):
				shell.call("_note_tutorial", "bought_upgrade")
			elif Tutorial.on_event(state, "bought_upgrade") and shell.has_method("_stamp_and_save"):
				shell.call("_stamp_and_save")
		var farm_view: FarmView = shell.get("view") as FarmView
		if farm_view != null:
			farm_view.refresh()
		if shell.has_method("_sync_tutorial"):
			shell.call("_sync_tutorial")
		return
	var target := _click_target(state, event_name)
	if target == null or not target.is_visible_in_tree():
		if event_name == "acknowledge":
			target = shell.find_child("TutorialNext", true, false) as Control
		if target == null or not target.is_visible_in_tree():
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


func _hold_snapshot(state: FarmState) -> Dictionary:
	var snap := Tutorial.sim_progress_snapshot(state)
	var battle := shell.find_child("BattleView", true, false)
	if battle != null:
		var sim = battle.get("sim")
		if sim is Dictionary and not sim.is_empty():
			snap["battle_time"] = float(sim.get("time", 0.0))
			snap["battle_outcome"] = str(sim.get("outcome", ""))
	return snap


func _hold_unchanged(state: FarmState, snap: Dictionary) -> bool:
	var now := Tutorial.sim_progress_snapshot(state)
	for key in ["tutorial_step", "tutorial_done", "tutorial_mini", "tutorial_mini_step", "brains", "coins", "raid_wait", "grown"]:
		if now.get(key) != snap.get(key):
			return false
	if str(now.get("army", {})) != str(snap.get("army", {})):
		return false
	if str(now.get("plots", [])) != str(snap.get("plots", [])):
		return false
	var battle := shell.find_child("BattleView", true, false)
	if battle != null:
		var sim = battle.get("sim")
		if sim is Dictionary and not sim.is_empty():
			if float(sim.get("time", 0.0)) != float(snap.get("battle_time", 0.0)):
				return false
			if str(sim.get("outcome", "")) != str(snap.get("battle_outcome", "")):
				return false
	return true
