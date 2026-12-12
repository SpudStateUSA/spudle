extends RefCounted
class_name UpgradeCopy

## One sentence from effect + per_level. The shop adds "Lv N" itself.


static func line(upgrade: Dictionary) -> String:
	var effect := str(upgrade.get("effect", ""))
	var per := float(upgrade.get("per_level", 0))
	match effect:
		"plot_slots":
			if is_equal_approx(per, 1.0):
				return "One more plot."
			return "%s more plots." % _num(per)
		"grow_speed":
			return "Grows %s%% faster." % _num(per * 100.0)
		"yield_mult":
			return "Pays %s%% more." % _num(per * 100.0)
		"offline_seconds":
			var hours := per / 3600.0
			if hours <= 1.0 + 0.001:
				return "Away earnings cap +%s h." % _num(hours)
			return "Away earnings cap +%s h." % _num(hours)
		"fertilizer_flat":
			return "+%s fertilizer per spud." % _num(per)
		"coin_flat":
			return "+%s coins per spud." % _num(per)
		_:
			return str(upgrade.get("description", ""))


static func _num(value: float) -> String:
	if is_equal_approx(value, round(value)):
		return str(int(round(value)))
	return str(snapped(value, 0.1))
