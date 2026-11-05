extends RefCounted
class_name Tutorial

const VERSION := 2

const STEPS: Array[Dictionary] = [
	{
		"id": "welcome",
		"title": "The farm",
		"body": "These plots are the whole loop.\nGrow a spud, scoop it, then spend what it pays.",
		"target": "IsoField",
		"event": "acknowledge",
	},
	{
		"id": "grow",
		"title": "Plots grow",
		"body": "Each plot fills a bar on its own.\nThis first one is sped up. Watch it finish.",
		"target": "Plot0",
		"event": "plot_ripe",
		"setup": "speed_crop",
	},
	{
		"id": "scoop_one",
		"title": "Scoop a plot",
		"body": "A full bar means the spud is ripe.\nClick that plot. It joins your pile.",
		"target": "Plot0",
		"event": "scooped_one",
	},
	{
		"id": "pile",
		"title": "Your pile",
		"body": "Scooped spuds are your army.\nRaids spend the pile. Coins and brains are the wallet.",
		"target": "ResourcePill",
		"event": "acknowledge",
	},
	{
		"id": "scoop_all",
		"title": "Scoop the row",
		"body": "The green button scoops every ripe plot.\nWait for the bars, then press it once.",
		"target": "ScoopButton",
		"event": "scooped_all",
		"setup": "speed_all",
	},
	{
		"id": "buy_upgrade",
		"title": "Spend a brain",
		"body": "Upgrades change how the farm works.\nGray matter is paid for. Buy it.",
		"target": "Buy_extra_gray_matter",
		"event": "bought_upgrade",
		"setup": "grant_upgrade",
	},
	{
		"id": "buy_plot",
		"title": "Another plot",
		"body": "More dirt means more spuds.\nBuy the extra plot.",
		"target": "Buy_extra_plot",
		"event": "bought_plot",
		"setup": "grant_plot",
	},
	{
		"id": "crew_open",
		"title": "The crew",
		"body": "A hired spud works while you do something else.\nOpen Crew.",
		"target": "CrewButton",
		"event": "crew_opened",
	},
	{
		"id": "crew_assign",
		"title": "Scoop duty",
		"body": "Put one spud on Scoop duty.\nIt harvests a ripe plot for you.",
		"target": "JobPlus_harvest_shambler_russet",
		"event": "crew_assigned",
	},
	{
		"id": "raid_open",
		"title": "A raid",
		"body": "Raids spend the pile and pay you back.\nOpen Raid. The first town is unlocked for this lesson.",
		"target": "RaidButton",
		"event": "raid_opened",
		"setup": "arm_raid",
	},
	{
		"id": "raid_town",
		"title": "Pick a town",
		"body": "Grubhollow is the first fight.\nClick the town.",
		"target": "Town_grubhollow",
		"event": "town_picked",
	},
	{
		"id": "raid_fighter",
		"title": "Add a fighter",
		"body": "The squad is who actually marches.\nAdd one spud.",
		"target": "SquadPlus_shambler_russet",
		"event": "fighter_added",
	},
	{
		"id": "raid_march",
		"title": "March",
		"body": "March sends the squad out.\nYou cannot add more once they leave.",
		"target": "MarchButton",
		"event": "marched",
	},
	{
		"id": "huddle",
		"title": "Spud huddle",
		"body": "Huddle pulls your fighters together in a fight.\nPress it while the battle is still going.",
		"target": "RallyButton",
		"event": "huddled",
	},
	{
		"id": "results",
		"title": "The receipt",
		"body": "A win pays brains and coins, then the town waits.\nRead it, then head back.",
		"target": "ResultsDismiss",
		"event": "results_seen",
	},
	{
		"id": "away",
		"title": "While you are away",
		"body": "Plots keep growing for up to 2 hours with the game closed.\nThe pile gets those spuds too, until it is full.",
		"target": "IsoField",
		"event": "acknowledge",
	},
	{
		"id": "preview_lab",
		"title": "The lab",
		"body": "The lab breeds a new crop from parents you already grow.\nIt stays locked until you can pay for a recipe.",
		"target": "LabButton",
		"event": "acknowledge",
	},
	{
		"id": "preview_rebirth",
		"title": "Rebirth",
		"body": "Rebirth spends this life's brains for eyes.\nA few bonuses stay. The field does not.",
		"target": "RebirthButton",
		"event": "acknowledge",
	},
]

const LAB_STEPS: Array[Dictionary] = [
	{
		"id": "lab_open",
		"title": "The lab is open",
		"body": "You can pay for a recipe.\nOpen the lab.",
		"target": "LabButton",
		"event": "lab_opened",
	},
	{
		"id": "lab_research",
		"title": "Research",
		"body": "Research spends brains and coins for a new crop.\nThis one is paid for. Research it.",
		"target": "Research_sleepy_russet",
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
		"body": "These bonuses survive a rebirth.\nThe field, the crew, and the lab do not.",
		"target": "RebirthIcon_old_soil",
		"event": "acknowledge",
	},
]

const TIPS := {
	"crew": "Crew scoops and plants for you.",
	"raid": "Raids spend the pile and pay brains.",
	"lab": "The lab breeds a new crop.",
	"rebirth": "Rebirth keeps a few bonuses forever.",
}

const SYSTEMS: PackedStringArray = ["crew", "raid", "lab", "rebirth"]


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
	return true


static func catch_up(catalog: Catalog, state: FarmState, ctx: Dictionary, marks: Dictionary) -> bool:
	if state == null or catalog == null:
		return false
	var step := current(state)
	if step.is_empty():
		return false
	var event_name := str(step.get("event", ""))
	if event_name == "" or event_name == "acknowledge":
		return false
	match event_name:
		"raid_opened":
			if bool(ctx.get("raid_open", false)):
				return on_event(state, "raid_opened")
		"plot_ripe":
			if not state.ripened_plots.is_empty():
				return false
			if Farm.is_ready(catalog, state, 0):
				return on_event(state, "plot_ripe")
		"scooped_one":
			if Raid.army_total(state) > int(marks.get("army", 0)):
				return on_event(state, "scooped_one")
		"scooped_all":
			if Raid.army_total(state) > int(marks.get("army", 0)) and not _any_ready(catalog, state):
				return on_event(state, "scooped_all")
		"bought_upgrade":
			if Farm.level(state, "extra_gray_matter") > int(marks.get("gray_level", 0)):
				return on_event(state, "bought_upgrade")
		"bought_plot":
			if Farm.plot_count(catalog, state) > int(marks.get("plot_count", 0)):
				return on_event(state, "bought_plot")
		"crew_assigned":
			if int(marks.get("harvest", 0)) < int(ctx.get("harvest", 0)):
				return on_event(state, "crew_assigned")
		"town_picked":
			if bool(ctx.get("town_picked", false)) or _raid_resolved(ctx):
				return on_event(state, "town_picked")
		"fighter_added":
			if _raid_resolved(ctx):
				return on_event(state, "fighter_added")
			if int(ctx.get("fighter_count", 0)) > int(marks.get("squad", 0)):
				return on_event(state, "fighter_added")
		"marched":
			if _raid_resolved(ctx):
				return on_event(state, "marched")
		"huddled":
			if bool(ctx.get("results_open", false)) or bool(ctx.get("battle_resolved", false)):
				return on_event(state, "huddled")
		"results_seen":
			if str(step.get("id", "")) == "results" and not bool(ctx.get("results_open", false)) and bool(marks.get("saw_results", false)):
				return on_event(state, "results_seen")
		"researched":
			var focus := str(state.tutorial_focus)
			if focus != "" and bool(state.unlocked.get(focus, false)):
				return on_event(state, "researched")
	return false


static func _raid_resolved(ctx: Dictionary) -> bool:
	return bool(ctx.get("battle_active", false)) or bool(ctx.get("battle_resolved", false))


static func _any_ready(catalog: Catalog, state: FarmState) -> bool:
	for i in state.plots.size():
		if Farm.is_ready(catalog, state, i):
			return true
	return false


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


static func skip_allowed(state: FarmState) -> bool:
	return state != null and state.tutorial_replay and active(state)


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
	return true


static func progressed(data: Dictionary) -> bool:
	if int(data.get("grown", 0)) > 0:
		return true
	if _positive_counts(data.get("army", {})):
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
	# The scoop lesson has to see a ripe plot. Minis start after that lesson.
	if state == null or state.tutorial_done:
		return true
	return state.tutorial_step > _index_of("crew_assign")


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
	if event_name == "crew_assigned" and not bool(ctx.get("crew_open", false)):
		return "CrewButton"
	if event_name == "town_picked" and not bool(ctx.get("raid_open", false)):
		return "RaidButton"
	if event_name == "fighter_added" and not bool(ctx.get("raid_open", false)):
		return "RaidButton"
	if event_name == "marched" and not bool(ctx.get("raid_open", false)):
		return "RaidButton"
	if event_name == "huddled" and not bool(ctx.get("battle_open", false)):
		return "RaidButton"
	if event_name == "huddled" and bool(ctx.get("results_open", false)):
		return "ResultsDismiss"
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


static func system_visible(state: FarmState, system: String) -> bool:
	if state == null:
		return false
	if state.tutorial_done:
		return true
	return state.tutorial_step >= _intro_index(system)


static func badge_due(state: FarmState, system: String) -> bool:
	if not system_visible(state, system):
		return false
	return not bool(state.tutorial_badges.get(system, false))


static func ack_badge(state: FarmState, system: String) -> void:
	if state == null:
		return
	state.tutorial_badges[system] = true


static func tip(system: String) -> String:
	return str(TIPS.get(system, ""))


static func fresh_tip(state: FarmState) -> String:
	for system in SYSTEMS:
		if badge_due(state, system):
			return tip(system)
	return ""


static func consider_mini(catalog: Catalog, state: FarmState) -> void:
	if state == null or catalog == null or not state.tutorial_done or state.tutorial_mini != "":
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
	for step in STEPS:
		ids.append(str(step.get("id", "")))
	for step in LAB_STEPS:
		ids.append(str(step.get("id", "")))
	for step in REBIRTH_STEPS:
		ids.append(str(step.get("id", "")))
	return ids


static func _advance(state: FarmState) -> void:
	state.tutorial_setup = ""
	if not state.tutorial_done:
		state.tutorial_step += 1
		if state.tutorial_step >= STEPS.size():
			state.tutorial_done = true
		return
	state.tutorial_mini_step += 1
	var count := LAB_STEPS.size() if state.tutorial_mini == "lab" else REBIRTH_STEPS.size()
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


static func _intro_index(system: String) -> int:
	match system:
		"crew":
			return _index_of("crew_open")
		"raid":
			return _index_of("raid_open")
		"lab":
			return _index_of("preview_lab")
		"rebirth":
			return _index_of("preview_rebirth")
		_:
			return 0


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
	state.lab_tutorial_done = true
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
