extends RefCounted
class_name Tutorial

const VERSION := 4

## Collection loop (milestone B): grow → wallet → upgrade → collection → rebirth preview.
const STEPS: Array[Dictionary] = [
	{
		"id": "grow",
		"title": "Plots grow",
		"body": "Each plot ripens on its own.\nThis first one is sped up.",
		"target": "Plot0",
		"event": "plot_ripe",
		"setup": "speed_crop",
	},
	{
		"id": "wallet_gain",
		"title": "Harvest pays out",
		"body": "Ripe plots pay fertilizer and coins when you harvest.\nTap a ripe plot to scoop it in.",
		"target": "ResourcePill",
		"event": "wallet_updated",
		"setup": "speed_all",
	},
	{
		"id": "buy_upgrade",
		"title": "Spend fertilizer",
		"body": "Upgrades change how the farm works.\nYou can afford Super Fertilizer. Buy it.",
		"target": "Buy_super_fertilizer",
		"event": "bought_upgrade",
		"setup": "grant_upgrade",
	},
	{
		"id": "collection_open",
		"title": "Your collection",
		"body": "Every spud you unlock lives here.\nOpen Collection to see what you own.",
		"target": "CollectionButton",
		"event": "collection_opened",
	},
	{
		"id": "rebirth_preview",
		"title": "Rebirth preview",
		"body": "Later you can spend this life's fertilizer for eyes.\nYou'll return stronger — the field resets.",
		"target": "RebirthButton",
		"event": "acknowledge",
	},
]

const LAB_STEPS: Array[Dictionary] = [
	{
		"id": "lab_open",
		"title": "The lab is open",
		"body": "You can afford a research.\nOpen the lab.",
		"target": "LabButton",
		"event": "lab_opened",
	},
	{
		"id": "lab_research",
		"title": "Research",
		"body": "Research buys role spuds you have not found yet.\nYou can afford this one. Research it.",
		"target": "Research_anchor",
		"event": "researched",
		"setup": "grant_research",
	},
]

const REBIRTH_STEPS: Array[Dictionary] = [
	{
		"id": "rebirth_open",
		"title": "An eye is ready",
		"body": "This life has earned a rebirth.\nOpen the card.",
		"target": "RebirthButton",
		"event": "rebirth_opened",
	},
	{
		"id": "rebirth_stay",
		"title": "What stays",
		"body": RebirthCopy.COACH_STAYS,
		"target": "RebirthIcon_old_soil",
		"event": "acknowledge",
	},
]

const TIPS := {
	"collection": "Collection: every spud type you have unlocked.",
	"lab": "Lab: research new spuds (after your first rebirth).",
	"rebirth": "Rebirth: bank eyes; a few upgrades carry over.",
}

const SYSTEMS: PackedStringArray = ["collection", "lab", "rebirth"]

const STEP_DWELL_MS: Dictionary = {
	"grow": 1000,
	"wallet_gain": 1000,
	"buy_upgrade": 900,
}


static func prepare_new(state: FarmState) -> void:
	state.tutorial_version = VERSION
	state.tutorial_done = false
	state.tutorial_step = 0
	state.tutorial_replay = false
	state.tutorial_setup = ""
	state.tutorial_mini = ""
	state.tutorial_mini_step = 0
	state.tutorial_focus = ""
	state.lab_tutorial_done = false
	state.rebirth_tutorial_done = false
	state.tutorial_badges = {}
	state.tutorial_offer = false
	state.tutorial_sim_hold = false
	state.nav_force_locked = false


## Clears transient tutorial UI (offer + setup id) so screenshot poses match the intended step.
static func reset_shot(state: FarmState) -> void:
	if state == null:
		return
	state.tutorial_offer = false
	state.tutorial_setup = ""
	state.tutorial_mini = ""
	state.tutorial_mini_step = 0
	state.tutorial_focus = ""
	state.nav_force_locked = false


static func migrate(state: FarmState, data: Dictionary) -> void:
	var saved := int(data.get("tutorial_version", 0))
	if saved < VERSION:
		if progressed(data):
			_keep_progress(state)
			return
		prepare_new(state)
		return
	state.tutorial_version = saved
	state.tutorial_done = bool(data.get("tutorial_done", false))
	state.tutorial_step = clampi(int(data.get("tutorial_step", 0)), 0, STEPS.size())
	state.tutorial_replay = bool(data.get("tutorial_replay", false))
	state.tutorial_setup = str(data.get("tutorial_setup", ""))
	state.tutorial_mini = str(data.get("tutorial_mini", ""))
	state.tutorial_mini_step = maxi(0, int(data.get("tutorial_mini_step", 0)))
	state.tutorial_focus = str(data.get("tutorial_focus", ""))
	state.lab_tutorial_done = bool(data.get("lab_tutorial_done", false))
	state.rebirth_tutorial_done = bool(data.get("rebirth_tutorial_done", false))
	state.tutorial_offer = bool(data.get("tutorial_offer", false))
	state.tutorial_badges = {}
	var badges = data.get("tutorial_badges", {})
	if typeof(badges) == TYPE_DICTIONARY:
		for key in badges.keys():
			if bool(badges[key]):
				state.tutorial_badges[str(key)] = true
	if data.has("tutorial_sim_hold"):
		state.tutorial_sim_hold = bool(data.get("tutorial_sim_hold", false))
	else:
		sync_sim_hold(state)
	state.nav_force_locked = bool(data.get("nav_force_locked", false))


static func active(state: FarmState) -> bool:
	return not current(state).is_empty()


static func current(state: FarmState) -> Dictionary:
	if state == null:
		return {}
	if not state.tutorial_done:
		if state.tutorial_step < 0 or state.tutorial_step >= STEPS.size():
			return {}
		return STEPS[state.tutorial_step]
	if state.tutorial_mini == "lab":
		return _mini_step(LAB_STEPS, state.tutorial_mini_step, state.tutorial_focus)
	if state.tutorial_mini == "rebirth":
		return _mini_step(REBIRTH_STEPS, state.tutorial_mini_step, state.tutorial_focus)
	return {}


static func progress(state: FarmState) -> Vector2i:
	var step := current(state)
	if step.is_empty():
		return Vector2i.ZERO
	if not state.tutorial_done:
		return Vector2i(state.tutorial_step + 1, STEPS.size())
	if state.tutorial_mini == "lab":
		return Vector2i(state.tutorial_mini_step + 1, LAB_STEPS.size())
	return Vector2i(state.tutorial_mini_step + 1, REBIRTH_STEPS.size())


static func on_event(state: FarmState, event_name: String) -> bool:
	var step := current(state)
	if step.is_empty() or str(step.get("event", "")) != event_name:
		return false
	_advance(state)
	sync_sim_hold(state)
	return true


static func sync_sim_hold(state: FarmState) -> void:
	if state == null:
		return
	state.tutorial_sim_hold = active(state) and not state.tutorial_offer


static func wallet_lesson(state: FarmState) -> bool:
	if state == null or state.tutorial_done:
		return false
	return str(current(state).get("id", "")) == "wallet_gain"


static func coach_dwell_ms(state: FarmState) -> int:
	if state == null:
		return 600
	var step := current(state)
	if step.is_empty():
		return 600
	var id := str(step.get("id", ""))
	return int(STEP_DWELL_MS.get(id, 600))


static func allows_find_modal(state: FarmState) -> bool:
	if state == null or state.tutorial_done:
		return true
	return state.tutorial_step >= _index_of("collection_open")


static func pulse_key(state: FarmState) -> String:
	if state == null or not state.tutorial_sim_hold:
		return ""
	if not state.tutorial_done:
		return "m:%d" % state.tutorial_step
	if state.tutorial_mini == "lab":
		return "l:%d" % state.tutorial_mini_step
	if state.tutorial_mini == "rebirth":
		return "r:%d" % state.tutorial_mini_step
	return ""


static func automation_allowed(state: FarmState) -> bool:
	return state == null or state.tutorial_done


static func pulse_step_sim(catalog: Catalog, state: FarmState) -> void:
	if not automation_allowed(state):
		return
	if catalog == null or state == null:
		return
	var step := current(state)
	if step.is_empty():
		return
	var id := str(step.get("id", ""))
	var event := str(step.get("event", ""))
	if id == "grow" and event == "plot_ripe":
		_pulse_plots_to_ripe(catalog, state, 1)
		if Farm.is_ready(catalog, state, 0):
			state.ripened_plots.clear()
			on_event(state, "plot_ripe")
	elif id == "wallet_gain" and event == "wallet_updated":
		var fertilizer_before: Variant = state.fertilizer
		_pulse_plots_to_ripe(catalog, state, Farm.plot_count(catalog, state))
		Farm.advance(catalog, state, 0.25, true)
		if LogMoney.parse(state.fertilizer).gt(LogMoney.parse(fertilizer_before).add(0.001)):
			on_event(state, "wallet_updated")


static func _pulse_plots_to_ripe(catalog: Catalog, state: FarmState, count: int) -> void:
	var n := mini(count, Farm.plot_count(catalog, state))
	var max_left := 0.0
	for i in n:
		if Farm.is_ready(catalog, state, i):
			continue
		var plot: Dictionary = state.plots[i]
		var grow := Farm.grow_duration(catalog, state, str(plot.get("crop_id", "")))
		max_left = maxf(max_left, maxf(0.0, grow - float(plot.elapsed)))
	if max_left > 0.0:
		Farm.advance(catalog, state, max_left, true)


static func sim_progress_snapshot(state: FarmState) -> Dictionary:
	if state == null:
		return {}
	return {
		"tutorial_step": state.tutorial_step,
		"tutorial_done": state.tutorial_done,
		"tutorial_mini": state.tutorial_mini,
		"tutorial_mini_step": state.tutorial_mini_step,
		"fertilizer": LogMoney.parse(state.fertilizer).to_dict(),
		"coins": LogMoney.parse(state.coins).to_dict(),
		"plots": state.plots.duplicate(true),
		"grown": state.grown,
	}


static func back(state: FarmState) -> void:
	if state == null:
		return
	if state.tutorial_done:
		if state.tutorial_mini_step > 0:
			state.tutorial_mini_step -= 1
			state.tutorial_setup = ""
		return
	if state.tutorial_step > 0:
		state.tutorial_step -= 1
		state.tutorial_setup = ""
	sync_sim_hold(state)


static func skip_allowed(state: FarmState) -> bool:
	return state != null and active(state)


static func skip(state: FarmState) -> bool:
	if not skip_allowed(state):
		return false
	if not state.tutorial_done:
		state.tutorial_done = true
		state.tutorial_step = STEPS.size()
		state.tutorial_setup = ""
		return true
	if state.tutorial_mini == "lab":
		state.lab_tutorial_done = true
	elif state.tutorial_mini == "rebirth":
		state.rebirth_tutorial_done = true
	state.tutorial_mini = ""
	state.tutorial_setup = ""
	sync_sim_hold(state)
	return true


static func progressed(data: Dictionary) -> bool:
	if int(data.get("grown", 0)) > 0:
		return true
	if _positive_counts(data.get("upgrade_levels", {})):
		return true
	return _crew_counts(data.get("crew", {}))


static func accept_offer(state: FarmState) -> void:
	if state == null:
		return
	state.tutorial_offer = false
	state.lab_tutorial_done = false
	state.rebirth_tutorial_done = false
	replay(state)


static func decline_offer(state: FarmState) -> void:
	if state == null:
		return
	state.tutorial_offer = false
	finish(state)


static func crew_acts(state: FarmState) -> bool:
	if state == null:
		return false
	if state.tutorial_done:
		return true
	return state.tutorial_step > _index_of("wallet_gain")


static func replay(state: FarmState) -> void:
	if state == null:
		return
	state.tutorial_version = VERSION
	state.tutorial_done = false
	state.tutorial_step = 0
	state.tutorial_replay = true
	state.tutorial_setup = ""
	state.tutorial_mini = ""
	state.tutorial_mini_step = 0
	sync_sim_hold(state)


static func finish(state: FarmState) -> void:
	if state == null:
		return
	state.tutorial_version = VERSION
	state.tutorial_done = true
	state.tutorial_step = STEPS.size()
	state.tutorial_replay = false
	state.tutorial_setup = ""
	state.tutorial_mini = ""
	state.tutorial_mini_step = 0
	state.lab_tutorial_done = true
	state.rebirth_tutorial_done = true
	state.nav_force_locked = false
	sync_sim_hold(state)


static func take_setup(state: FarmState) -> String:
	var step := current(state)
	if step.is_empty():
		return ""
	var setup := str(step.get("setup", ""))
	var id := str(step.get("id", ""))
	if setup == "" or state.tutorial_setup == id:
		return ""
	state.tutorial_setup = id
	return setup


static func target_for(state: FarmState, ctx: Dictionary) -> String:
	var step := current(state)
	if step.is_empty():
		return ""
	var event_name := str(step.get("event", ""))
	if event_name == "collection_opened" and not bool(ctx.get("collection_open", false)):
		return "CollectionButton"
	if event_name == "results_seen" and bool(ctx.get("results_open", false)):
		return "ResultsDismiss"
	if event_name == "researched" and not bool(ctx.get("lab_open", false)):
		return "LabButton"
	if event_name == "acknowledge" and state.tutorial_mini == "rebirth" and not bool(ctx.get("rebirth_open", false)):
		return "RebirthButton"
	var named := str(step.get("target", ""))
	if event_name == "researched" and state.tutorial_focus != "":
		return "Research_%s" % state.tutorial_focus
	return named


## Nav button visibility (not the same as rebirth "card locked" affordance).
static func nav_unlocked(state: FarmState, system: String) -> bool:
	if state == null:
		return false
	if state.nav_force_locked:
		return state.tutorial_step >= _nav_index(system)
	if state.tutorial_done:
		if system == "lab":
			return lab_unlocked(state)
		return true
	return state.tutorial_step >= _nav_index(system)


static func lab_unlocked(state: FarmState) -> bool:
	if state == null:
		return false
	return state.rebirths >= 1


static func badge_due(state: FarmState, system: String) -> bool:
	if not nav_unlocked(state, system):
		return false
	return not bool(state.tutorial_badges.get(system, false))


static func ack_badge(state: FarmState, system: String) -> void:
	if state == null:
		return
	state.tutorial_badges[system] = true


static func tip(system: String) -> String:
	return str(TIPS.get(system, ""))


static func fresh_tip(state: FarmState) -> String:
	for sys in SYSTEMS:
		if badge_due(state, sys):
			return tip(sys)
	return ""


static func consider_mini(catalog: Catalog, state: FarmState) -> void:
	if state == null or catalog == null or not state.tutorial_done or state.tutorial_mini != "":
		return
	if state.rebirths < 1:
		return
	if not state.lab_tutorial_done:
		var recipe := _lesson_recipe(catalog, state)
		if recipe != "":
			state.tutorial_mini = "lab"
			state.tutorial_mini_step = 0
			state.tutorial_focus = recipe
			state.tutorial_setup = ""
			return
	if not state.rebirth_tutorial_done and Rebirth.preview(catalog, state) >= 1:
		state.tutorial_mini = "rebirth"
		state.tutorial_mini_step = 0
		state.tutorial_setup = ""


static func proof_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for s in STEPS:
		ids.append(str(s.get("id", "")))
	for s in LAB_STEPS:
		ids.append(str(s.get("id", "")))
	for s in REBIRTH_STEPS:
		ids.append(str(s.get("id", "")))
	return ids


static func _advance(state: FarmState) -> void:
	state.tutorial_setup = ""
	if not state.tutorial_done:
		state.tutorial_step += 1
		if state.tutorial_step >= STEPS.size():
			state.tutorial_done = true
		return
	state.tutorial_mini_step += 1
	var count := REBIRTH_STEPS.size()
	if state.tutorial_mini == "lab":
		count = LAB_STEPS.size()
	if state.tutorial_mini_step < count:
		return
	if state.tutorial_mini == "lab":
		state.lab_tutorial_done = true
	elif state.tutorial_mini == "rebirth":
		state.rebirth_tutorial_done = true
	state.tutorial_mini = ""
	state.tutorial_mini_step = 0


static func _mini_step(rows: Array[Dictionary], index: int, focus: String) -> Dictionary:
	if index < 0 or index >= rows.size():
		return {}
	var step := rows[index].duplicate(true)
	if str(step.get("event", "")) == "researched" and focus != "":
		step["target"] = "Research_%s" % focus
	return step


static func _nav_index(system: String) -> int:
	match system:
		"collection":
			return _index_of("collection_open")
		"lab":
			return STEPS.size()
		"rebirth":
			return _index_of("rebirth_preview")
		_:
			return STEPS.size()


static func _index_of(id: String) -> int:
	for i in STEPS.size():
		if str(STEPS[i].get("id", "")) == id:
			return i
	return STEPS.size()


static func _keep_progress(state: FarmState) -> void:
	state.tutorial_version = VERSION
	state.tutorial_done = true
	state.tutorial_step = STEPS.size()
	state.tutorial_replay = false
	state.tutorial_setup = ""
	state.tutorial_mini = ""
	state.tutorial_mini_step = 0
	state.tutorial_focus = ""
	state.nav_force_locked = false
	state.lab_tutorial_done = state.rebirths >= 1
	state.rebirth_tutorial_done = true
	state.tutorial_offer = true
	state.tutorial_badges = {}


static func _positive_counts(raw) -> bool:
	if typeof(raw) != TYPE_DICTIONARY:
		return false
	for key in raw.keys():
		if int(raw[key]) > 0:
			return true
	return false


static func _crew_counts(raw) -> bool:
	if typeof(raw) != TYPE_DICTIONARY:
		return false
	for job in raw.keys():
		var crops = raw[job]
		if typeof(crops) != TYPE_DICTIONARY:
			continue
		for crop_id in crops.keys():
			if int(crops[crop_id]) > 0:
				return true
	return false


static func _lesson_recipe(catalog: Catalog, state: FarmState) -> String:
	var affordable := _ready_recipe(catalog, state)
	if affordable != "":
		return affordable
	for recipe_id in catalog.mutation_order:
		if bool(state.unlocked.get(str(recipe_id), false)):
			continue
		var recipe: Dictionary = catalog.mutations[str(recipe_id)]
		var parents: Array = recipe.get("parents", [])
		var ready := true
		for parent_id in parents:
			if not bool(state.unlocked.get(str(parent_id), false)):
				ready = false
				break
		if ready:
			return str(recipe_id)
	return ""


static func _ready_recipe(catalog: Catalog, state: FarmState) -> String:
	for recipe_id in catalog.mutation_order:
		if Lab.can_research(catalog, state, str(recipe_id)):
			return str(recipe_id)
	return ""


## Retained for tests: "visible" means the slot exists (nav bar); unlock is `nav_unlocked`.
static func system_visible(state: FarmState, system: String) -> bool:
	return state != null and system != ""


static func nav_interactive(state: FarmState, system: String) -> bool:
	return nav_unlocked(state, system)


static func nav_lock_reason(_catalog: Catalog, state: FarmState, system: String) -> String:
	if state == null:
		return ""
	match system:
		"collection":
			return "Unlocks after you buy your first upgrade."
		"rebirth":
			return "Rebirth opens after you open Collection."
		"lab":
			return "Lab opens after your first rebirth."
		_:
			return ""


static func rebirth_soft_lock_reason(catalog: Catalog) -> String:
	var minimum := 15000
	if catalog != null and catalog.rules.has("rebirth"):
		minimum = int(catalog.rules.rebirth.get("min_fertilizer", minimum))
	return "Rebirth opens after %s fertilizer this life." % BigNumber.format(minimum)
