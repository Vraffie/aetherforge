extends RefCounted
# Blast kegs, Lode, geodes, chests and veins. The game only reads these. Tools may
# change single numbers for one run: set=drops.name:value. Change a table by
# editing it here. Changing a number never rejects a save.

# --- tunable: blast kegs ------------------------------------------------------

# Raise: kegs open on a deeper floor.
static var keg_unlock_floor: int = 6
# Raise: more kegs can be stored.
static var keg_capacity: int = 3
# Ticks to refill one keg, 20 a second. Raise: fewer kegs.
static var keg_refill_ticks: int = 3600
# Pickaxe hits a keg does to every rock. Raise: stronger kegs.
static var keg_hits: int = 8

# --- tunable: Lode ------------------------------------------------------------

# From common to rare. "percent" adds up to 100. Raise "yield": that grade pays more.
static var lode_grades: Array[Dictionary] = [
	{"title": "Lode", "percent": 90, "yield": 1},
	{"title": "Bright lode", "percent": 9, "yield": 5},
	{"title": "Pure lode", "percent": 1, "yield": 25},
]
# Rocks without Lode before one is certain. Raise: longer bad luck.
static var lode_find_limit: int = 40
# Lode rocks without the rarest grade before it is certain. Raise: longer bad luck.
static var lode_best_limit: int = 100
# "per" is the effect of one level, "max" the top level; the next level costs
# "base" times its number. The names (keys) are saved, so keep them.
static var lode_upgrades: Dictionary = {
	"edge": {"title": "Lode edge", "effect": "+%d%% pickaxe damage", "per": 5, "max": 20, "base": 3},
	"satchel": {"title": "Keg satchel", "effect": "Carry %d more blast kegs", "per": 1, "max": 5, "base": 8},
	"fuse": {"title": "Quick fuses", "effect": "Kegs refill in %d%% less time", "per": 10, "max": 5, "base": 8},
	"powder": {"title": "Dense powder", "effect": "+%d%% keg damage", "per": 20, "max": 10, "base": 5},
	"spare": {"title": "Lucky wick", "effect": "%d%% chance a throw keeps its keg", "per": 4, "max": 5, "base": 10},
}

# --- tunable: geodes ----------------------------------------------------------

# Chance for each broken rock. Raise: more geodes.
static var geode_find_percent: int = 2
# Rocks without a geode before one is certain. Raise: longer bad luck.
static var geode_find_limit: int = 100
# Geodes without the best grade before it is certain. Raise: longer bad luck.
static var geode_best_limit: int = 30
# From common to best. "percent" adds up to 100; "worth" scales what is inside.
static var geode_grades: Array[Dictionary] = [
	{"id": "plain", "title": "Plain", "percent": 70, "worth": 1},
	{"id": "bright", "title": "Bright", "percent": 25, "worth": 3},
	{"id": "radiant", "title": "Radiant", "percent": 5, "worth": 10},
]
# Times the Cogs and the XP one rock on the floor gives. Raise: richer geodes.
static var geode_cogs_per_worth: int = 10
static var geode_xp_per_worth: int = 10

# --- tunable: chests ----------------------------------------------------------

# Rocks for each Salvage Cache. Raise: fewer caches.
static var cache_rocks: int = 20
# Rocks for each of the first Sigil Coffers; later ones cost more each time.
static var coffer_rocks: int = 60
# What caches hold, in the order they open: [kind, amount].
static var chest_supplies: Array = [["ore", 5], ["bars", 1], ["marks", 5]]

# --- tunable: veins -----------------------------------------------------------

# Numbered as the stock items are: 0-9 follow the ores, 10-13 the alloys. Raise
# "per": carving that kind gives more.
static var vein_kinds: Array[Dictionary] = [
	{"effect": "damage", "per": 3},
	{"effect": "ore", "per": 3},
	{"effect": "xp", "per": 3},
	{"effect": "cogs", "per": 4},
	{"effect": "crew", "per": 3},
	{"effect": "gold", "per": 3},
	{"effect": "luck", "per": 4},
	{"effect": "yield", "per": 5},
	{"effect": "ore", "per": 5},
	{"effect": "damage", "per": 5},
	{"effect": "damage", "per": 5},
	{"effect": "gold", "per": 6},
	{"effect": "luck", "per": 6},
	{"effect": "yield", "per": 8},
]
# `permille` is the chance of the form, `limit` the most veins it takes to see that
# form or a better one, and `pays` how many veins it is worth.
static var vein_forms: Array[Dictionary] = [
	{"title": "Plain", "permille": 700, "pays": 1, "limit": 0},
	{"title": "Banded", "permille": 190, "pays": 2, "limit": 12},
	{"title": "Sunlit", "permille": 70, "pays": 5, "limit": 30},
	{"title": "Prismatic", "permille": 30, "pays": 25, "limit": 100},
	{"title": "Starlit", "permille": 9, "pays": 100, "limit": 350},
	{"title": "Eclipse", "permille": 1, "pays": 500, "limit": 2000},
]
# A vein turns up in one rock in this many: the first ore, plus the step for each
# later one. Raise: rarer veins.
static var vein_rarity_base: int = 15
static var vein_rarity_step: int = 3
static var vein_alloy_rarity_base: int = 60
static var vein_alloy_rarity_step: int = 20
# A vein is certain within this many times its usual wait. Raise: longer bad luck.
static var vein_certain: int = 3
# Top carve level. The next level costs the base times its number, in veins.
static var vein_carve_max: int = 10
static var vein_ore_carve_base: int = 10
static var vein_alloy_carve_base: int = 8
# To survey an ore: this many bars (once more for every tier) and veins of the ore
# before it. To survey an alloy: bars of it and veins of each part.
static var vein_survey_bars: int = 5
static var vein_survey_veins: int = 15
static var vein_alloy_survey_bars: int = 2
static var vein_alloy_survey_veins: int = 10
