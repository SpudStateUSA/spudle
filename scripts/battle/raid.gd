extends RefCounted
class_name Raid


static func note_harvest(catalog: Catalog, state: FarmState, crop_id: String, count: int) -> void:
	if not _has_battle(catalog) or count <= 0:
		return
	state.grown += count
	RoleRoster.claim(catalog, state)
	if not bool(state.unlocked.get(crop_id, false)):
		return
	var room := Workers.stock_cap(catalog, state) - army_total(state)
	var add := mini(count, maxi(0, room))
	if add <= 0:
		return
	state.army[crop_id] = int(state.army.get(crop_id, 0)) + add


static func tick_wait(state: FarmState, seconds: float) -> void:
	if seconds <= 0.0:
		return
	state.raid_wait = max(0.0, state.raid_wait - seconds)


## Walk-home countdown copy from [member FarmState.raid_wait] (farm Raid hover tooltip).
static func walk_home_chip_text(wait_seconds: float) -> String:
	var wait := maxf(0.0, wait_seconds)
	if wait <= 0.0:
		return ""
	if wait < 1.0:
		return "Returns now"
	if wait < 60.0:
		return "Returns in %ds" % int(ceil(wait - 0.001))
	var total := int(ceil(wait - 0.001))
	var minutes := int(float(total) / 60.0)
	var seconds := total % 60
	return "Returns in %d:%02d" % [minutes, seconds]


static func walk_home_tooltip(wait_seconds: float) -> String:
	var countdown := walk_home_chip_text(wait_seconds)
	if countdown == "":
		return ""
	return "The squad is walking home. %s." % countdown


static func army_total(state: FarmState) -> int:
	var total := 0
	for key in state.army.keys():
		total += int(state.army[key])
	return total


static func town_by_id(catalog: Catalog, town_id: String) -> Dictionary:
	for town in catalog.towns:
		if str(town.get("id", "")) == town_id:
			return town
	return {}


static func first_unlocked_town_id(catalog: Catalog, state: FarmState) -> String:
	if catalog == null or state == null:
		return ""
	for town in catalog.towns:
		if typeof(town) != TYPE_DICTIONARY:
			continue
		if town_unlocked(catalog, state, town):
			return str(town.get("id", ""))
	return ""


static func town_unlocked(catalog: Catalog, state: FarmState, town: Dictionary) -> bool:
	if not _has_battle(catalog) or town.is_empty():
		return false
	if state.grown < int(catalog.rules.battle.unlock_grown):
		return false
	var region := Regions.for_town(catalog, str(town.get("id", "")))
	if not region.is_empty() and not Regions.unlocked(catalog, state, region):
		return false
	var requires := str(town.get("requires", ""))
	if requires == "":
		return true
	return int(state.battle_wins.get(requires, 0)) >= 1


static func begin_raid(catalog: Catalog, state: FarmState, town_id: String, squad: Dictionary) -> Dictionary:
	if not _has_battle(catalog):
		return {"ok": false, "reason": "No towns are on the map."}
	if state.active_raid != null:
		return {"ok": false, "reason": "A squad is already out."}
	if state.raid_wait > 0.0:
		return {"ok": false, "reason": "The squad is still walking home."}
	if state.grown < int(catalog.rules.battle.unlock_grown):
		return {"ok": false, "reason": "Grow a few more spuds before they march."}
	var town := town_by_id(catalog, town_id)
	if town.is_empty() or not _defenders(town):
		return {"ok": false, "reason": "That town is not on the map."}
	if not town_unlocked(catalog, state, town):
		return {"ok": false, "reason": "That town is still shut."}
	var size := 0
	for key in squad.keys():
		var count := int(squad[key])
		if count <= 0:
			return {"ok": false, "reason": "Pick at least one spud."}
		if count > int(state.army.get(str(key), 0)):
			return {"ok": false, "reason": "The pile does not have that many."}
		if not bool(state.unlocked.get(str(key), false)):
			return {"ok": false, "reason": "That spud is still locked."}
		if not _playable_combat(catalog, str(key)):
			return {"ok": false, "reason": "That spud does not march."}
		size += count
	if size < 1:
		return {"ok": false, "reason": "Pick at least one spud."}
	if size > int(catalog.rules.battle.squad_size):
		return {"ok": false, "reason": "That squad is too big for the lane."}
	for key in squad.keys():
		var id := str(key)
		state.army[id] = int(state.army.get(id, 0)) - int(squad[key])
		if int(state.army[id]) <= 0:
			state.army.erase(id)
	state.active_raid = {"town_id": town_id, "squad": squad.duplicate(true)}
	return {"ok": true, "reason": ""}


static func settle_raid(catalog: Catalog, state: FarmState, sim: Dictionary) -> Dictionary:
	if state.active_raid == null:
		return {"ok": false}
	var raid: Dictionary = state.active_raid
	var town := town_by_id(catalog, str(raid.town_id))
	var squad: Dictionary = raid.squad
	# Clear before paying so a second call, or a crash after this line, cannot pay twice.
	state.active_raid = null
	var before := {}
	for row in catalog.towns:
		before[str(row.get("id", ""))] = town_unlocked(catalog, state, row)
	var outcome := str(sim.get("outcome", "lose"))
	var pay := Regions.pay(catalog, town, outcome == "win")
	var brains := float(pay.brains)
	var coins := float(pay.coins)
	state.brains += brains
	state.coins += coins
	Rebirth.note(state, brains)
	if outcome == "win":
		var won := str(town.get("id", ""))
		state.battle_wins[won] = int(state.battle_wins.get(won, 0)) + 1
	RoleRoster.claim(catalog, state)
	var survivors := _survivors(sim)
	var fallen := {}
	for key in squad.keys():
		var id := str(key)
		var left := int(squad[key]) - int(survivors.get(id, 0))
		if left > 0:
			fallen[id] = left
	_return_survivors(catalog, state, survivors)
	state.raid_wait = float(town.get("cooldown_seconds", 0))
	var unlocked := ""
	for row in catalog.towns:
		var id := str(row.get("id", ""))
		if not bool(before.get(id, false)) and town_unlocked(catalog, state, row):
			unlocked = id
	return {
		"ok": true,
		"outcome": outcome,
		"brains": brains,
		"coins": coins,
		"survivors": survivors,
		"fallen": fallen,
		"town_id": str(town.get("id", "")),
		"unlocked": unlocked,
	}


static func finish_pending(catalog: Catalog, state: FarmState) -> Dictionary:
	if state.active_raid == null:
		return {"ok": false}
	var raid: Dictionary = state.active_raid
	var town := town_by_id(catalog, str(raid.town_id))
	if town.is_empty() or not _defenders(town):
		var squad: Dictionary = (raid.squad as Dictionary).duplicate(true)
		state.active_raid = null
		_refund(state, squad)
		return {"ok": false}
	var sim := make_sim(catalog, state, raid.squad, town)
	BattleSim.resolve(sim)
	return settle_raid(catalog, state, sim)


static func auto_raid(catalog: Catalog, state: FarmState) -> Dictionary:
	if not _has_battle(catalog) or state.active_raid != null:
		return {"ok": false}
	if state.raid_wait > 0.0 or state.grown < int(catalog.rules.battle.unlock_grown):
		return {"ok": false}
	if army_total(state) < 1:
		return {"ok": false}
	var squad := _auto_squad(catalog, state)
	if squad.is_empty():
		return {"ok": false}
	var chosen: Dictionary = {}
	for i in range(catalog.towns.size() - 1, -1, -1):
		var town: Dictionary = catalog.towns[i]
		if not _defenders(town) or not town_unlocked(catalog, state, town):
			continue
		chosen = town
		break
	if chosen.is_empty():
		return {"ok": false}
	# The furthest open town is the march, win or lose. Skipping a loss would hide the frontier.
	var sim := make_sim(catalog, state, squad, chosen)
	BattleSim.resolve(sim)
	var begun := begin_raid(catalog, state, str(chosen.id), squad)
	if not bool(begun.ok):
		return begun
	return settle_raid(catalog, state, sim)


static func make_sim(catalog: Catalog, state: FarmState, squad: Dictionary, town: Dictionary) -> Dictionary:
	var hp := Regions.modifier(catalog, str(town.get("id", "")), "defender_hp")
	return BattleSim.build(catalog, squad, town, Workers.guard_mult(state), hp)


static func _has_battle(catalog: Catalog) -> bool:
	return catalog.rules.has("battle")


static func _defenders(town: Dictionary) -> bool:
	var rows = town.get("defenders", [])
	return typeof(rows) == TYPE_ARRAY and not rows.is_empty()


static func _playable_combat(catalog: Catalog, type_id: String) -> bool:
	for row in catalog.zombie_types:
		if str(row.get("id", "")) != type_id:
			continue
		return bool(row.get("playable", false)) and typeof(row.get("combat", null)) == TYPE_DICTIONARY
	return false


static func auto_squad(catalog: Catalog, state: FarmState) -> Dictionary:
	return _auto_squad(catalog, state)


static func _auto_squad(catalog: Catalog, state: FarmState) -> Dictionary:
	var ranked: Array = []
	for row in catalog.zombie_types:
		if not bool(row.get("playable", false)):
			continue
		var combat = row.get("combat", null)
		if typeof(combat) != TYPE_DICTIONARY:
			continue
		ranked.append(row)
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var atk_a := float(a.combat.atk)
		var atk_b := float(b.combat.atk)
		if not is_equal_approx(atk_a, atk_b):
			return atk_a > atk_b
		return str(a.id) < str(b.id)
	)
	var slots := int(catalog.rules.battle.squad_size)
	var squad := {}
	for row in ranked:
		if slots <= 0:
			break
		var id := str(row.id)
		if not bool(state.unlocked.get(id, false)):
			continue
		var have := int(state.army.get(id, 0))
		var take := mini(have, slots)
		if take <= 0:
			continue
		squad[id] = take
		slots -= take
	return squad


static func _survivors(sim: Dictionary) -> Dictionary:
	var counts := {}
	for unit in sim.units:
		if str(unit.side) != "farm" or not bool(unit.alive):
			continue
		var id := str(unit.type_id)
		counts[id] = int(counts.get(id, 0)) + 1
	return counts


static func _refund(state: FarmState, counts: Dictionary) -> void:
	for key in counts.keys():
		var n := int(counts[key])
		if n <= 0:
			continue
		var id := str(key)
		state.army[id] = int(state.army.get(id, 0)) + n


static func _return_survivors(catalog: Catalog, state: FarmState, counts: Dictionary) -> void:
	var cap := Workers.stock_cap(catalog, state)
	for key in counts.keys():
		var id := str(key)
		var left := int(counts[key])
		while left > 0 and army_total(state) < cap:
			state.army[id] = int(state.army.get(id, 0)) + 1
			left -= 1
