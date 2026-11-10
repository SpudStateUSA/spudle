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
	var units: Array = sim.get("units", []) as Array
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
			var x := float(sim.get("lane_length", 0.0)) - SPACING * float(town_i + 1)
			units.append(_unit(uid, "town", type_id, types[type_id], x, town_hp_mult))
			uid += 1
			town_i += 1
	return sim


static func tick(sim: Dictionary, dt: float, commands: Dictionary = {}) -> void:
	if str(sim.get("outcome", "")) != "":
		return
	var rally: Dictionary = sim.get("rally", {}) as Dictionary
	var cheer: Dictionary = sim.get("cheer", {}) as Dictionary
	if bool(commands.get("rally", false)) and float(sim.get("rally_cd", 0.0)) <= 0.0:
		sim["rally_left"] = float(rally.get("duration", 0.0))
		sim["rally_cd"] = float(rally.get("cooldown", 0.0))
	if bool(commands.get("cheer", false)) and float(sim.get("cheer_cd", 0.0)) <= 0.0:
		for unit in sim.get("units", []) as Array:
			var u: Dictionary = unit as Dictionary
			if not bool(u.get("alive", false)) or str(u.get("side", "")) != "farm":
				continue
			var heal := float(u.get("max_hp", 0.0)) * float(cheer.get("heal_fraction", 0.0))
			u["hp"] = min(float(u.get("max_hp", 0.0)), float(u.get("hp", 0.0)) + heal)
		sim["cheer_cd"] = float(cheer.get("cooldown", 0.0))
	sim["rally_cd"] = max(0.0, float(sim.get("rally_cd", 0.0)) - dt)
	sim["cheer_cd"] = max(0.0, float(sim.get("cheer_cd", 0.0)) - dt)
	var damaged := {}
	var attacked := {}
	var moved := {}
	var origin := {}
	var actors: Array = []
	for unit in sim.get("units", []) as Array:
		var u: Dictionary = unit as Dictionary
		origin[int(u.get("uid", 0))] = float(u.get("x", 0.0))
		if bool(u.get("alive", false)):
			actors.append(u)
	actors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("uid", 0)) < int(b.get("uid", 0)))
	var melee := float(sim.get("melee_range", 0.0))
	for unit in actors:
		var u: Dictionary = unit as Dictionary
		if not bool(u.get("alive", false)):
			continue
		var enemy := _nearest(sim, u, origin)
		if enemy.is_empty():
			continue
		var self_x := float(origin[int(u.get("uid", 0))])
		var enemy_x := float(origin[int(enemy.get("uid", 0))])
		var dist := absf(enemy_x - self_x)
		if dist > melee:
			var step: float = minf(float(u.get("speed", 0.0)) * dt, dist - melee)
			var dir := 0.0
			if enemy_x > self_x:
				dir = 1.0
			elif enemy_x < self_x:
				dir = -1.0
			u["x"] = float(u.get("x", 0.0)) + dir * step
			u["cooldown"] = max(0.0, float(u.get("cooldown", 0.0)) - dt)
			moved[int(u.get("uid", 0))] = true
		else:
			u["cooldown"] = float(u.get("cooldown", 0.0)) - dt
			if float(u.get("cooldown", 0.0)) > 0.0:
				continue
			var mult := 1.0
			if str(u.get("side", "")) == "farm" and float(sim.get("rally_left", 0.0)) > 0.0:
				mult = float(rally.get("atk_mult", 1.0))
			enemy["hp"] = float(enemy.get("hp", 0.0)) - float(u.get("atk", 0.0)) * mult
			attacked[int(u.get("uid", 0))] = true
			damaged[int(enemy.get("uid", 0))] = true
			u["cooldown"] = float(u.get("interval", 0.0))
			if float(enemy.get("hp", 0.0)) <= 0.0:
				enemy["hp"] = 0.0
				enemy["alive"] = false
	sim["rally_left"] = max(0.0, float(sim.get("rally_left", 0.0)) - dt)
	sim["time"] = float(sim.get("time", 0.0)) + dt
	for unit in sim.get("units", []) as Array:
		var u: Dictionary = unit as Dictionary
		var uid := int(u.get("uid", 0))
		if not bool(u.get("alive", false)) or float(u.get("hp", 0.0)) <= 0.0:
			u["alive"] = false
			u["hp"] = 0.0
			u["state"] = "death"
		elif damaged.has(uid):
			u["state"] = "hit"
		elif attacked.has(uid):
			u["state"] = "attack"
		elif moved.has(uid):
			u["state"] = "walk"
		else:
			u["state"] = "idle"
	if _living(sim, "farm") == 0:
		sim["outcome"] = "lose"
	elif _living(sim, "town") == 0:
		sim["outcome"] = "win"
	elif float(sim.get("time", 0.0)) >= float(sim.get("max_seconds", 0.0)):
		sim["outcome"] = "lose"


static func resolve(sim: Dictionary, schedule: Array = []) -> Dictionary:
	var pending: Array = schedule.duplicate(true)
	var guard := 0
	while str(sim.get("outcome", "")) == "" and guard < 100000:
		guard += 1
		var commands := {"rally": false, "cheer": false}
		var i := pending.size() - 1
		while i >= 0:
			var item: Dictionary = pending[i]
			if is_equal_approx(float(item.get("time", -1)), float(sim.get("time", 0.0))):
				commands["rally"] = bool(commands.get("rally", false)) or bool(item.get("rally", false))
				commands["cheer"] = bool(commands.get("cheer", false)) or bool(item.get("cheer", false))
				pending.remove_at(i)
			i -= 1
		tick(sim, float(sim.get("tick_seconds", 0.0)), commands)
	return snapshot(sim)


static func snapshot(sim: Dictionary) -> Dictionary:
	var units: Array = []
	for unit in sim.get("units", []) as Array:
		var u: Dictionary = unit as Dictionary
		units.append({
			"uid": int(u.get("uid", 0)),
			"side": str(u.get("side", "")),
			"type_id": str(u.get("type_id", "")),
			"x": float(u.get("x", 0.0)),
			"hp": float(u.get("hp", 0.0)),
			"max_hp": float(u.get("max_hp", 0.0)),
			"state": str(u.get("state", "")),
			"alive": bool(u.get("alive", false)),
		})
	return {
		"time": float(sim.get("time", 0.0)),
		"max_seconds": float(sim.get("max_seconds", 0.0)),
		"outcome": str(sim.get("outcome", "")),
		"rally_cd": float(sim.get("rally_cd", 0.0)),
		"rally_left": float(sim.get("rally_left", 0.0)),
		"cheer_cd": float(sim.get("cheer_cd", 0.0)),
		"units": units,
	}


static func _unit(uid: int, side: String, type_id: String, row: Dictionary, x: float, guard_mult: float) -> Dictionary:
	var combat: Dictionary = row.get("combat", {}) as Dictionary
	var hp_mult := guard_mult
	var atk_mult := guard_mult if side == "farm" else 1.0
	var hp := float(combat.get("hp", 0.0)) * hp_mult
	return {
		"uid": uid,
		"side": side,
		"type_id": type_id,
		"hp": hp,
		"max_hp": hp,
		"atk": float(combat.get("atk", 0.0)) * atk_mult,
		"interval": float(combat.get("interval", 0.0)),
		"speed": float(combat.get("speed", 0.0)),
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
	var self_x := float(origin[int(unit.get("uid", 0))])
	for other in sim.get("units", []) as Array:
		var o: Dictionary = other as Dictionary
		if not bool(o.get("alive", false)) or str(o.get("side", "")) == str(unit.get("side", "")):
			continue
		var dist := absf(float(origin[int(o.get("uid", 0))]) - self_x)
		var ouid := int(o.get("uid", 0))
		if dist < best_dist - 0.0001 or (absf(dist - best_dist) <= 0.0001 and ouid < best_uid):
			best = o
			best_dist = dist
			best_uid = ouid
	return best


static func _living(sim: Dictionary, side: String) -> int:
	var count := 0
	for unit in sim.get("units", []) as Array:
		var u: Dictionary = unit as Dictionary
		if bool(u.get("alive", false)) and str(u.get("side", "")) == side:
			count += 1
	return count
