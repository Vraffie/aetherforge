extends RefCounted
# Automaton prices, upgrades, shells and Cogs. The game only reads these. Tools may
# change single numbers for one run: set=automata.name:value. Change a table by
# editing it here. Changing a number never rejects a save or takes anything owned.

# --- tunable: prices in Cogs --------------------------------------------------

# By how many are already owned, one price for each automaton. The first is free,
# because only automatons earn Cogs. Raise: a bigger crew comes later.
static var count_prices: Array[int] = [0, 100, 800, 5000]
# "max" is the top level of an upgrade. The names (keys) are saved, so keep them.
# A level past the end of its price list asks the last price.
static var tracks: Dictionary = {
	"power": {"title": "Power", "max": 10},
	"speed": {"title": "Speed", "max": 10},
	"reach": {"title": "Reach", "max": 3},
}
# Power and Speed, by level. Raise: slower upgrades.
static var track_prices: Array[int] = [20, 35, 60, 100, 160, 260, 420, 650, 1000, 1500]
# Reach, by level. Raise: more rocks per swing come later.
static var reach_prices: Array[int] = [400, 2500, 12000]
# Each shell. Raise: shells come later.
static var shell_price: int = 600

# --- tunable: strength and speed ----------------------------------------------

# Share of the pickaxe's damage, in percent. Raise: stronger automatons.
static var damage_percent: int = 20
# Added to the share by each Power level. Raise: Power is worth more.
static var damage_step: int = 10
# Ticks between swings (20 a second). Raise: slower automatons.
static var swing_ticks: int = 30
# Ticks each Speed level takes off. Raise: Speed is worth more.
static var swing_step: int = 2
# Ticks to walk one rock spacing. Raise: longer trips between chosen rocks.
static var walk_ticks_per_cell: int = 8

# --- tunable: shells, in percent (100 is no bonus) ----------------------------

# Damage with the Breaker shell. Raise: it hits harder.
static var breaker_percent: int = 150
# Ore with the Hauler shell. Raise: more ore.
static var hauler_percent: int = 150
# XP with the Scholar shell. Raise: more XP.
static var scholar_percent: int = 150
# Cogs with the Tinker shell. Raise: more Cogs.
static var tinker_percent: int = 150

# --- tunable: Cogs ------------------------------------------------------------

# Floors deeper for each further Cog a rock is worth. Raise: Cogs grow more slowly.
static var rock_cogs_floors: int = 10

# --- tunable: Reforge ---------------------------------------------------------

# Whether a Reforge takes Power, Speed and Reach back to level 0. Automatons, Cogs
# and shells are always kept. On: each run buys the upgrades again.
static var levels_reset_on_reforge: bool = false
