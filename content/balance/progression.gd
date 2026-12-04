extends RefCounted
# Player level and XP, time away, refining and the market. The game only reads
# these. Tools may change single numbers for one run:
# set=progression.name:value. Change a table by editing it here.

# --- tunable: player level ----------------------------------------------------

# NOT YET SAFE TO CHANGE in a released game: the three level costs. A save holds
# XP, not a level, so a higher cost lowers the level of an existing save and
# closes what that level had opened.
#
# Points from level L to the next: base + step * (L - 1) + curve * (L - 1)^2.
# Raise any of them: levels come more slowly.
static var level_cost_base: int = 15
static var level_cost_step: int = 5
static var level_cost_curve: int = 1
# The highest level before any guardian is beaten. Raise: more levels early.
static var level_first_limit: int = 5
# Levels each beaten guardian adds to that limit. Raise: guardians open more.
static var level_limit_step: int = 5
# Raises the limit for each guardian rank cleared after the first.
static var rank_level_step: int = 10
# XP points for one rock, by the material of its floor.
static var rock_xp: Array[int] = [1, 2, 3, 4, 6, 8, 11, 15, 20, 27]

# --- tunable: time away -------------------------------------------------------

# Seconds away counted from the start. Raise: more is earned while away.
static var offline_seconds: int = 8 * 3600
# The most that research and Heirlooms can raise it to. The offline research
# (+7 h) and a full Night Lantern (+1 h) reach it exactly.
static var offline_seconds_most: int = 16 * 3600
# Percent of the counted time that is played out. 75: 8 h away plays as 6 h and
# 16 h as 12 h, so being away still pays well but playing pays more. Must be
# 1 to 100. Raise: time away is worth more.
static var offline_percent: int = 75

# --- tunable: refining --------------------------------------------------------

# Ore for one bar. Raise: bars are dearer.
static var refine_cost: int = 5
# Time of one batch, in ticks. Raise: refining is slower.
static var refine_ticks: int = 60

# --- tunable: market ----------------------------------------------------------

# Gold for one ore, by tier. Every price must be above 0.
static var market_prices: Array[int] = [1, 2, 3, 4, 6, 8, 11, 14, 18, 23]
# "amount" is the percent one level adds, "max" the top level and "cost" the base
# price in Gold. The names (keys) are saved, so keep them.
static var market_gear: Dictionary = {
	"whetstone": {"title": "Whetstone", "effect": "damage", "amount": 5, "max": 20, "cost": 40},
	"sacks": {"title": "Deep Sacks", "effect": "ore", "amount": 4, "max": 10, "cost": 60},
	"notes": {"title": "Field Notes", "effect": "xp", "amount": 5, "max": 10, "cost": 50},
}
# Percent of pickaxe damage for each filled contract. Raise: contracts are worth more.
static var contract_damage: int = 2
# The most contracts between two Reforges. Raise: more damage can be bought.
static var contract_max: int = 200
# Bars the first contract asks for; each later one asks one more.
static var contract_first_order: int = 2
