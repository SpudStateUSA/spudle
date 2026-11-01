extends RefCounted
class_name RarityColors

const NORMAL := {
	"common": Color("7d9a3a"),
	"uncommon": Color("d4b15a"),
	"rare": Color("b15ad4"),
}

const COLORBLIND := {
	"common": Color("0072b2"),
	"uncommon": Color("e69f00"),
	"rare": Color("f0e442"),
}


static func color_for(rarity: String, colorblind: bool) -> Color:
	var table: Dictionary = COLORBLIND if colorblind else NORMAL
	if table.has(rarity):
		return table[rarity]
	return table["common"]
