extends SceneTree

## Deterministic first-life pacing report for the active_farmer bot in data/balance_pacing.json.
func _init() -> void:
	var cat := Catalog.load_dir("res://data")
	if cat.error != "":
		print(cat.error)
		quit(1)
		return
	var limit := 4 * 3600
	var rebirth_s := BalancePacing.first_rebirth_seconds(cat, limit)
	var timeline := BalancePacing.first_life_timeline(cat, limit)
	var result := BalancePacing.check_all(cat)
	print("reasonable_player_pacing")
	print("first_rebirth_seconds=%.0f" % rebirth_s)
	print("collection_find_seconds=%.0f id=%s" % [float(timeline.collection_find_seconds), timeline.collection_find_id])
	print("raid_win_seconds=%.0f town=%s" % [float(timeline.first_raid_seconds), timeline.first_raid_town])
	print("rebirth_ready_seconds=%.0f" % float(timeline.rebirth_ready_seconds))
	print("lab_unlock_seconds=%.0f" % float(timeline.lab_unlock_seconds))
	print(result.report)
	print("ok=", result.ok)
	quit(0 if bool(result.ok) else 1)
