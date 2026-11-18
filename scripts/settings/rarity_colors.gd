extends RefCounted
class_name RarityColors

## Standard loot ladder: grey common, green uncommon, blue rare, purple epic, gold legendary.
## Every swatch is at least 4.5:1 on the card fill #1a120b.
const NORMAL := {
	"common": Color("b8b2a8"),
	"uncommon": Color("6fbf4a"),
	"rare": Color("4f9cf0"),
	"epic": Color("b07ae8"),
	"legendary": Color("e8b830"),
}

## Okabe-Ito hues for colorblind mode, same 4.5:1 floor on #1a120b.
const COLORBLIND := {
	"common": Color("b8b2a8"),
	"uncommon": Color("56b4e9"),
	"rare": Color("e69f00"),
	"epic": Color("cc79a7"),
	"legendary": Color("f0e442"),
}


static func color_for(rarity: String, colorblind: bool) -> Color:
	var table: Dictionary = COLORBLIND if colorblind else NORMAL
	if table.has(rarity):
		return table[rarity]
	return table["common"]
