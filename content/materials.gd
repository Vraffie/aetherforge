extends RefCounted
# The Hollow's materials (world 1, floors 1-30). One ore per three floors, one bar
# per ore, and four alloys that each join two bars. Names are original.
# Stock items are numbered: bars 0-9, then alloys 10-13.
const FLOORS_PER_ORE: int = 3
const ORES: Array[String] = ["Cinderite", "Mossiron", "Palecopper", "Gloomsilver", "Rustvein", "Duskcobalt", "Boneglass", "Emberquartz", "Voidtin", "Hollowgold"]
const ALLOYS: Array[Dictionary] = [
	{"name": "Kilnsteel", "parts": [0, 1]},
	{"name": "Gravebrass", "parts": [3, 4]},
	{"name": "Wyrmglass", "parts": [6, 7]},
	{"name": "Crownmetal", "parts": [8, 9]},
]
const BARS: int = 10
const ITEMS: int = 14

static func tier_of(floor_number: int) -> int:
	return clampi((floor_number - 1) / FLOORS_PER_ORE, 0, BARS - 1)

static func first_floor(tier: int) -> int:
	return tier * FLOORS_PER_ORE + 1

# Short name, for places where the amount already says what kind of thing it is.
static func short_name(item: int) -> String:
	return ORES[item] if item < BARS else ALLOYS[item - BARS].name

static func item_name(item: int, amount: int = 1) -> String:
	if item >= BARS:
		return short_name(item)
	return "%s %s" % [ORES[item], "bar" if amount == 1 else "bars"]

# Rows for content/registry.gd, which checks ids and dependencies.
static func registry_rows() -> Array:
	var rows: Array = []
	for tier in range(BARS):
		var key: String = ORES[tier].to_lower()
		rows.append({"id": "ore.hollow." + key})
		rows.append({"id": "bar.hollow." + key, "requires": ["ore.hollow." + key]})
	for alloy in ALLOYS:
		var needs: Array = []
		for part in alloy.parts:
			needs.append("bar.hollow." + ORES[part].to_lower())
		rows.append({"id": "alloy.hollow." + alloy.name.to_lower(), "requires": needs})
	return rows
