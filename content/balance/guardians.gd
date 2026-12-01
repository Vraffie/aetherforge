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
static var armour_share: int = 340
# Raise: more time to deal damage in one fight.
static var fight_ticks: int = 600
# Wait after a fight that did not finish it. Raise: longer between tries.
static var cooldown_ticks: int = 6000
# First defeat pays reward_bars plus reward_bars_each times the guardian's number.
static var reward_bars: int = 3
static var reward_bars_each: int = 1
# Cogs paid, in rocks of the guardian's floor. Raise: more Cogs.
static var reward_cog_rocks: int = 20

# --- Structural: each change needs its own stage; the tools refuse these ----
const SPACING: int = 3 # A guardian on every third floor.
const COUNT: int = 10
