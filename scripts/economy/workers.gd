extends RefCounted
class_name Workers

const HAUL_BONUS := 4
const GUARD_STEP := 0.08


static func job_full(catalog: Catalog, state: FarmState, job_id: String) -> String:
	if not catalog.jobs.has(job_id):
		return ""
	var job: Dictionary = catalog.jobs[job_id]
	if count(state, job_id) >= int(job.max):
		return "The crew is full."
	return ""


static func count(state: FarmState, job_id: String) -> int:
	var row = state.crew.get(job_id, null)
	if typeof(row) != TYPE_DICTIONARY:
		return 0
	var total := 0
	for key in row.keys():
		total += int(row[key])
	return total


static func assign(catalog: Catalog, state: FarmState, job_id: String, crop_id: String, delta: int) -> Dictionary:
	if delta != 1 and delta != -1:
		return {"ok": false, "reason": "Move one spud at a time."}
	if not catalog.jobs.has(job_id):
		return {"ok": false, "reason": "No such job."}
	if delta > 0:
		var full := job_full(catalog, state, job_id)
		if full != "":
			return {"ok": false, "reason": full}
		if int(state.army.get(crop_id, 0)) < 1:
			return {"ok": false, "reason": "The pile does not have that spud."}
		_move_army(state, crop_id, -1)
		_move_crew(state, job_id, crop_id, 1)
		return {"ok": true, "reason": ""}
	if _on_job(state, job_id, crop_id) < 1:
		return {"ok": false, "reason": "That spud is not on this job."}
	# The cap shrinks when a wheelbarrow spud leaves the job, so the pile is checked against that later cap.
	var haul_after := count(state, "haul")
	if job_id == "haul":
		haul_after -= 1
	var cap_after := _base_cap(catalog) + HAUL_BONUS * haul_after
	if _army_total(state) + 1 > cap_after:
		return {"ok": false, "reason": "The pile is full."}
	_move_crew(state, job_id, crop_id, -1)
	_move_army(state, crop_id, 1)
	return {"ok": true, "reason": ""}


static func stock_cap(catalog: Catalog, state: FarmState) -> int:
	return _base_cap(catalog) + HAUL_BONUS * count(state, "haul")


static func best_unlocked(catalog: Catalog, state: FarmState) -> String:
	return _best_unlocked(catalog, state)


static func retarget(catalog: Catalog, state: FarmState) -> void:
	retarget_all_plots(catalog, state)


static func retarget_all_plots(catalog: Catalog, state: FarmState) -> void:
	var best := _best_unlocked(catalog, state)
	if best == "":
		return
	for plot in state.plots:
		if typeof(plot) != TYPE_DICTIONARY:
			continue
		var old_id := str(plot.crop_id)
		if old_id == best:
			continue
		var old_dur := Farm.grow_duration(catalog, state, old_id)
		var new_dur := Farm.grow_duration(catalog, state, best)
		var ratio := 0.0
		if old_dur > 0.0:
			ratio = float(plot.elapsed) / old_dur
		plot.crop_id = best
		plot.elapsed = ratio * new_dur


static func live_scoop(catalog: Catalog, state: FarmState) -> int:
	var limit := count(state, "harvest")
	if limit <= 0:
		return 0
	var scooped := 0
	var n := Farm.plot_count(catalog, state)
	for i in n:
		if scooped >= limit:
			break
		if not Farm.is_ready(catalog, state, i):
			continue
		var result := Farm.collect_plot(catalog, state, i)
		if bool(result.ok):
			scooped += 1
	return scooped


static func guard_mult(state: FarmState) -> float:
	return 1.0 + GUARD_STEP * float(count(state, "guard"))


static func _best_unlocked(catalog: Catalog, state: FarmState) -> String:
	var best_id := ""
	var best_score := -1.0
	for crop_id in catalog.crop_order:
		if not bool(state.unlocked.get(crop_id, false)):
			continue
		var crop: Dictionary = catalog.crops[crop_id]
		var score := (float(crop.brains) + float(crop.coins)) / float(crop.grow_seconds)
		if score > best_score:
			best_score = score
			best_id = str(crop_id)
	return best_id


static func _base_cap(catalog: Catalog) -> int:
	if not catalog.rules.has("battle"):
		return 0
	return int(catalog.rules.battle.stock_cap)


static func _army_total(state: FarmState) -> int:
	var total := 0
	for key in state.army.keys():
		total += int(state.army[key])
	return total


static func _on_job(state: FarmState, job_id: String, crop_id: String) -> int:
	var row = state.crew.get(job_id, null)
	if typeof(row) != TYPE_DICTIONARY:
		return 0
	return int(row.get(crop_id, 0))


static func _move_army(state: FarmState, crop_id: String, delta: int) -> void:
	var next := int(state.army.get(crop_id, 0)) + delta
	if next <= 0:
		state.army.erase(crop_id)
	else:
		state.army[crop_id] = next


static func _move_crew(state: FarmState, job_id: String, crop_id: String, delta: int) -> void:
	var row: Dictionary = {}
	var existing = state.crew.get(job_id, null)
	if typeof(existing) == TYPE_DICTIONARY:
		row = existing
	var next := int(row.get(crop_id, 0)) + delta
	if next <= 0:
		row.erase(crop_id)
	else:
		row[crop_id] = next
	if row.is_empty():
		state.crew.erase(job_id)
	else:
		state.crew[job_id] = row
