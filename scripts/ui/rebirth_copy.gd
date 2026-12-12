extends RefCounted
class_name RebirthCopy

const RESETS := "Resets: field, fertilizer, coins, shop levels."
const STAYS := "Stays: eyes, rebirth upgrades, collection."
const COACH_STAYS := "These bonuses survive a rebirth.\n" + RESETS + "\n" + STAYS


static func card_note() -> String:
	return "%s %s" % [RESETS, STAYS]


static func coach_what_stays_body() -> String:
	return COACH_STAYS


static func confirm_loss_suffix() -> String:
	return " %s %s" % [RESETS, STAYS]