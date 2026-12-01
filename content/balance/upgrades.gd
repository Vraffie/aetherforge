extends RefCounted
# Pickaxe, field kit and Workshop tracks. The game only reads these. Tools may
# change single numbers for one run: set=upgrades.name:value. Change a table by
# editing it here. Changing a number never rejects a save or takes a level.

# --- tunable: tracks ----------------------------------------------------------

# "max" is the top level and "unlock" the player level that opens a track. The
# names (keys) are saved, so keep them.
#
# "price" is paid in bars. A track starts on bar number "bar" (0 is the first) and
# moves to the next bar every "levels" levels. The first level on a bar costs
# "amount" bars, each further one on it "step" more, and the price also rises by 1
# every "grow_every" levels (0: never). Past the last bar, the last bar is asked.
#
# Workshop tracks have "base" instead: they climb through the four alloys, and the
# first level paid in each alloy costs "base".
static var tracks: Dictionary = {
	"pickaxe": {"menu": "Upgrades", "title": "Pickaxe", "max": 40, "price": {"bar": 0, "levels": 4, "amount": 1, "step": 1, "grow_every": 0}},
	"drill": {"menu": "Upgrades", "title": "Drill speed", "max": 8, "price": {"bar": 0, "levels": 1, "amount": 3, "step": 0, "grow_every": 1}},
	"swing": {"menu": "Upgrades", "title": "Swing speed", "max": 8, "price": {"bar": 0, "levels": 2, "amount": 3, "step": 2, "grow_every": 0}},
	"sweep": {"menu": "Upgrades", "title": "Swing width", "max": 8, "unlock": 4, "price": {"bar": 0, "levels": 1, "amount": 5, "step": 0, "grow_every": 2}},
	"aim": {"menu": "Upgrades", "title": "Critical chance", "max": 10, "unlock": 2, "price": {"bar": 0, "levels": 2, "amount": 2, "step": 2, "grow_every": 0}},
	"impact": {"menu": "Upgrades", "title": "Critical force", "max": 10, "unlock": 5, "price": {"bar": 1, "levels": 2, "amount": 3, "step": 1, "grow_every": 0}},
	"prospect": {"menu": "Upgrades", "title": "Prospecting", "max": 20, "unlock": 3, "price": {"bar": 0, "levels": 2, "amount": 2, "step": 1, "grow_every": 0}},
	"study": {"menu": "Field kit", "title": "Field notes", "max": 10, "unlock": 7, "price": {"bar": 1, "levels": 2, "amount": 3, "step": 1, "grow_every": 0}},
	"grease": {"menu": "Field kit", "title": "Gear grease", "max": 10, "unlock": 11, "price": {"bar": 2, "levels": 2, "amount": 3, "step": 1, "grow_every": 0}},
	"salvage": {"menu": "Field kit", "title": "Cog salvage", "max": 10, "unlock": 15, "price": {"bar": 3, "levels": 2, "amount": 3, "step": 1, "grow_every": 0}},
	"edge": {"menu": "Workshop", "title": "Tempered edge", "max": 20, "base": 1},
	"seams": {"menu": "Workshop", "title": "Rich seams", "max": 20, "base": 2},
	"bellows": {"menu": "Workshop", "title": "Bellows", "max": 10, "base": 1},
}

# --- tunable: Workshop depth limit --------------------------------------------

# The highest Workshop level on floor 1. Raise: more levels from the start.
static var workshop_cap_base: int = 3
# Floors deeper for each further level. Raise: the limit climbs more slowly.
static var workshop_cap_floors: int = 2
