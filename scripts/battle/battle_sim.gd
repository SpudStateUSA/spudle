extends RefCounted
class_name BattleSim

const SPACING := 28.0


static func build(catalog: Catalog, squad: Dictionary, town: Dictionary, guard_mult: float = 1.0, town_hp_mult: float = 1.0) -> Dictionary:
	var rules: Dictionary = catalog.rules.battle
	var types := _types(catalog)
	var sim := {
		"time": 0.0,
		"outcome": "",
		"tick_seconds": float(rules.tick_seconds),
		"max_seconds": float(rules.max_seconds),
		"melee_range": float(rules.melee_range),
		"lane_length": float(rules.lane_length),
		"rally": (rules.rally as Dictionary).duplicate(true),
		"rally_cd": 0.0,
		"rally_left": 0.0,
		"cheer": (rules.cheer as Dictionary).duplicate(true),
		"cheer_cd": 0.0,
		"units": [],
	}
	var units: Array = sim.units
	var uid := 1
	var farm_i := 0
	var ids: Array = squad.keys()
	ids.sort()
	for type_id in ids:
		var count := int(squad[type_id])
		for _n in count:
			units.append(_unit(uid, "farm", str(type_id), types[str(type_id)], SPACING * float(farm_i + 1), guard_mult))
			uid += 1
			farm_i += 1
	var town_i := 0
	for row in town.defenders:
		var type_id := str(row.type)
		for _n in int(row.count):
			var x := float(sim.lane_length) - SPACING * float(town_i + 1)
			units.append(_unit(uid, "town", type_id, types[type_id], x, town_hp_mult))
			uid += 1
			town_i += 1
	return sim


static func tick(sim: Dictionary, dt: float, commands: Dictionary = {}) -> void:
	if str(sim.outcome) != "":
		return
	var rally: Dictionary = sim.rally
	var cheer: Dictionary = sim.cheer
	if bool(commands.get("rally", false)) and float(sim.rally_cd) <= 0.0:
		sim.rally_left = float(rally.duration)
		sim.rally_cd = float(rally.cooldown)
	if bool(commands.get("cheer", false)) and float(sim.cheer_cd) <= 0.0:
		for unit in sim.units:
			if not bool(unit.alive) or str(unit.side) != "farm":
				continue
			var heal := float(unit.max_hp) * float(cheer.heal_fraction)
			unit.hp = min(float(unit.max_hp), float(unit.hp) + heal)
		sim.cheer_cd = float(cheer.cooldown)
	sim.rally_cd = max(0.0, float(sim.rally_cd) - dt)
	sim.cheer_cd = max(0.0, float(sim.cheer_cd) - dt)
	var damaged := {}
	var attacked := {}
	var moved := {}
	var origin := {}
	var actors: Array = []
	for unit in sim.units:
		origin[int(unit.uid)] = float(unit.x)
		if bool(unit.alive):
			actors.append(unit)
	actors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.uid) < int(b.uid))
	var melee := float(sim.melee_range)
	for unit in actors:
		if not bool(unit.alive):
			continue
		var enemy := _nearest(sim, unit, origin)
		if enemy.is_empty():
			continue
		var self_x := float(origin[int(unit.uid)])
		var enemy_x := float(origin[int(enemy.uid)])
		var dist := absf(enemy_x - self_x)
		if dist > melee:
			var step: float = minf(float(unit.speed) * dt, dist - melee)
			var dir := 0.0
			if enemy_x > self_x:
				dir = 1.0
			elif enemy_x < self_x:
				dir = -1.0
			unit.x = float(unit.x) + dir * step
			unit.cooldown = max(0.0, float(unit.cooldown) - dt)
			moved[int(unit.uid)] = true
		else:
			unit.cooldown = float(unit.cooldown) - dt
			if float(unit.cooldown) > 0.0:
				continue
			var mult := 1.0
			if str(unit.side) == "farm" and float(sim.rally_left) > 0.0:
				mult = float(rally.atk_mult)
			enemy.hp = float(enemy.hp) - float(unit.atk) * mult
			attacked[int(unit.uid)] = true
			damaged[int(enemy.uid)] = true
			unit.cooldown = float(unit.interval)
			if float(enemy.hp) <= 0.0:
				enemy.hp = 0.0
				enemy.alive = false
	sim.rally_left = max(0.0, float(sim.rally_left) - dt)
	sim.time = float(sim.time) + dt
	for unit in sim.units:
		var uid := int(unit.uid)
		if not bool(unit.alive) or float(unit.hp) <= 0.0:
			unit.alive = false
			unit.hp = 0.0
			unit.state = "death"
		elif damaged.has(uid):
			unit.state = "hit"
		elif attacked.has(uid):
			unit.state = "attack"
		elif moved.has(uid):
			unit.state = "walk"
		else:
			unit.state = "idle"
	if _living(sim, "farm") == 0:
		sim.outcome = "lose"
	elif _living(sim, "town") == 0:
		sim.outcome = "win"
	elif float(sim.time) >= float(sim.max_seconds):
		sim.outcome = "lose"


static func resolve(sim: Dictionary, schedule: Array = []) -> Dictionary:
	var pending: Array = schedule.duplicate(true)
	var guard := 0
	while str(sim.outcome) == "" and guard < 100000:
		guard += 1
		var commands := {"rally": false, "cheer": false}
		var i := pending.size() - 1
		while i >= 0:
			var item: Dictionary = pending[i]
			if is_equal_approx(float(item.get("time", -1)), float(sim.time)):
				commands.rally = commands.rally or bool(item.get("rally", false))
				commands.cheer = commands.cheer or bool(item.get("cheer", false))
				pending.remove_at(i)
			i -= 1
		tick(sim, float(sim.tick_seconds), commands)
	return snapshot(sim)


static func snapshot(sim: Dictionary) -> Dictionary:
	var units: Array = []
	for unit in sim.units:
		units.append({
			"uid": int(unit.uid),
			"side": str(unit.side),
			"type_id": str(unit.type_id),
			"x": float(unit.x),
			"hp": float(unit.hp),
			"max_hp": float(unit.max_hp),
			"state": str(unit.state),
			"alive": bool(unit.alive),
		})
	return {
		"time": float(sim.time),
		"max_seconds": float(sim.max_seconds),
		"outcome": str(sim.outcome),
		"rally_cd": float(sim.rally_cd),
		"rally_left": float(sim.rally_left),
		"cheer_cd": float(sim.cheer_cd),
		"units": units,
	}


static func _unit(uid: int, side: String, type_id: String, row: Dictionary, x: float, guard_mult: float) -> Dictionary:
	var combat: Dictionary = row.combat
	var hp_mult := guard_mult
	var atk_mult := guard_mult if side == "farm" else 1.0
	var hp := float(combat.hp) * hp_mult
	return {
		"uid": uid,
		"side": side,
		"type_id": type_id,
		"hp": hp,
		"max_hp": hp,
		"atk": float(combat.atk) * atk_mult,
		"interval": float(combat.interval),
		"speed": float(combat.speed),
		"x": x,
		"cooldown": 0.0,
		"alive": true,
		"state": "idle",
	}


static func _types(catalog: Catalog) -> Dictionary:
	var out := {}
	for row in catalog.zombie_types:
		out[str(row.get("id", ""))] = row
	return out


static func _nearest(sim: Dictionary, unit: Dictionary, origin: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_dist := INF
	var best_uid := 1 << 30
	var self_x := float(origin[int(unit.uid)])
	for other in sim.units:
		if not bool(other.alive) or str(other.side) == str(unit.side):
			continue
		var dist := absf(float(origin[int(other.uid)]) - self_x)
		var ouid := int(other.uid)
		if dist < best_dist - 0.0001 or (absf(dist - best_dist) <= 0.0001 and ouid < best_uid):
			best = other
			best_dist = dist
			best_uid = ouid
	return best


static func _living(sim: Dictionary, side: String) -> int:
	var count := 0
	for unit in sim.units:
		if bool(unit.alive) and str(unit.side) == side:
			count += 1
	return count
