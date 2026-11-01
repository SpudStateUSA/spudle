extends RefCounted
class_name RowCopy

class Offer:
	var title: String
	var body: String
	var button: String
	var tip: String
	var disabled: bool


static func shop(catalog: Catalog, state: FarmState, id: String, tooltips: bool, mode: String) -> Offer:
	var offer := Offer.new()
	var upgrade: Dictionary = catalog.upgrades[id]
	offer.title = "%s  lv %d" % [str(upgrade.name), Farm.level(state, id)]
	offer.body = str(upgrade.description)
	offer.tip = offer.body if tooltips else ""
	var price := Farm.cost(catalog, state, id)
	if price < 0.0:
		offer.button = "Maxed"
		offer.disabled = true
		return offer
	var currency := str(upgrade.currency)
	offer.button = "Buy  %s %s" % [BigNumber.format(price, mode), currency]
	offer.disabled = not Farm.can_buy(catalog, state, id)
	var have := state.brains if currency == "brains" else state.coins
	if have + 0.0001 < price:
		offer.body += " Short %s %s." % [BigNumber.format(price - have, mode), currency]
	return offer


static func rebirth(catalog: Catalog, state: FarmState, id: String, tooltips: bool) -> Offer:
	var offer := Offer.new()
	var row: Dictionary = catalog.rebirth[id]
	offer.title = "%s  lv %d" % [str(row.name), Rebirth.level(state, id)]
	offer.body = str(row.description)
	offer.tip = offer.body if tooltips else ""
	var price := Rebirth.cost(catalog, state, id)
	if price < 0:
		offer.button = "Maxed"
		offer.disabled = true
		return offer
	offer.button = "Spend %d eyes" % price
	offer.disabled = not Rebirth.can_buy(catalog, state, id)
	if state.eyes < price:
		offer.body += " Short %d eyes." % (price - state.eyes)
	return offer
