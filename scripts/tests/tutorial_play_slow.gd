extends "res://scripts/tests/tutorial_play.gd"

const STALL_AFTER_IDLE := 120.0

var step_idle := 30.0
var stall_after_idle := STALL_AFTER_IDLE
var step_phase := "idle"
var idle_left := 0.0
var act_age := 0.0


func setup(host: SceneTree) -> void:
	var from_env := OS.get_environment("SPUD_STEP_IDLE")
	if from_env != "":
		step_idle = maxf(1.0, float(from_env))
	var stall_env := OS.get_environment("SPUD_STALL_AFTER_IDLE")
	if stall_env != "":
		stall_after_idle = maxf(5.0, float(stall_env))
	max_age = 9000.0
	super.setup(host)


func _drive(state: FarmState, step: Dictionary, delta: float) -> void:
	var id := str(step.get("id", ""))
	var event_name := str(step.get("event", ""))
	if id != step_id:
		step_id = id
		step_phase = "idle"
		idle_left = step_idle
		act_age = 0.0
		seen[id] = true
		if phase == "fresh" and id == "grow" and grow_at < 0:
			grow_at = Time.get_ticks_msec()
		return
	if phase == "fresh" and grow_at >= 0 and id != "grow" and grow_ms < 0:
		grow_ms = Time.get_ticks_msec() - grow_at
	if step_phase == "idle":
		idle_left -= delta
		if idle_left > 0.0:
			return
		step_phase = "act"
		act_age = 0.0
	act_age += delta
	if act_age > stall_after_idle:
		var target := _click_target(state, event_name)
		var target_name := ""
		if target != null:
			target_name = str(target.name)
		_fail("step %s stalled %.0fs after a %.0fs wait (%s on %s)" % [id, act_age, step_idle, target_name, event_name])
		return
	if event_name == "plot_ripe":
		return
	if event_name == "scooped_all" and not _any_ready(state):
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
