extends RefCounted
## Balance numbers for the guardians. Ticks are twentieths of a second. Change a
## value, then compare with tools/balance.sh try. The game only reads these; only
## tools and tests may change them while running.

# --- Tunable ---------------------------------------------------------------
# Health, in rocks of the guardian's floor on the curve in mine.gd.
# Raise: every guardian takes longer.
static var health_rocks: int = 15
# Health set by hand for single guardians, {floor: health}. Empty = formula only.
static var health_overrides: Dictionary = {}
# Health for each point of armour, so both grow alike. Lower: more armour. Above 0.
static var armour_share: int = 2400
# Raise: more time to deal damage in one fight.
static var fight_ticks: int = 600
# Wait after a fight that did not finish it. Raise: longer between tries.
static var cooldown_ticks: int = 6000
# First defeat pays reward_bars plus reward_bars_each times the guardian's number.
static var reward_bars: int = 3
static var reward_bars_each: int = 1
# Cogs paid, in rocks of the guardian's floor. Raise: more Cogs.
static var reward_cog_rocks: int = 20

# Guardian ranks. After all ten are beaten they can be fought again, one rank at
# a time, in the same order.
# Raise: each rank has far more health than the one before.
static var rank_health_growth: int = 100
# Percent armour is multiplied by at each rank. Raise: ranks need a stronger hit.
static var rank_armour_percent: int = 150

# --- Structural: each change needs its own stage; the tools refuse these ----
const SPACING: int = 3 # A guardian on every third floor.
const COUNT: int = 10
# Guardians in the whole mine: the Hollow's ten, then one every third floor to floor 249.
# Ranks stay on the Hollow's ten; the deeper ones are beaten once.
const TOTAL: int = 83
# The highest rank. Saves count rank wins up to it.
const RANK_MAX: int = 6
