extends RefCounted
## Balance numbers for the mine and the held pickaxe. Ticks are twentieths of a
## second. Change a value, then compare with tools/balance.sh try. The game only
## reads these; only tools and tests may change them while running.

# --- Tunable ---------------------------------------------------------------
# Rock health = ceil(ceil(rock_base * rock_growth^(floor - 1)) * rock_percent / 100).
# Guardians use the inner part, so rock_base and rock_growth move them too.
# Raise: every rock and guardian is tougher.
static var rock_base: float = 8.0
# Raise: deeper floors get tougher faster than shallow ones.
static var rock_growth: float = 1.25
# Raise: every run gets longer. Guardians are not changed.
static var rock_percent: int = 220
# Health set by hand for single floors, {floor: health}. Empty = formula only.
# Health must never fall from one floor to the next.
static var rock_overrides: Dictionary = {}

# Raise: automatic mining strikes less often.
static var strike_ticks: int = 10
# Raise: Drill stops shortening the strike interval sooner.
static var strike_ticks_min: int = 2
# Raise: a cleared floor takes longer to refill.
static var respawn_ticks: int = 20

# Raise: one level of defense power costs more first-material bars.
static var power_bars: int = 2
# Raise: more levels of defense power can be bought.
static var power_max: int = 20

# Hundredths of a swing per second while held. Raise: faster from the start.
static var swing_base_rate: int = 200
# Raise: each swing speed level gives more.
static var swing_rate_step: int = 25
# Percent chance of a critical hit per level. Raise: each level gives more.
static var crit_step: int = 4
# Percent of a normal hit a critical hit does. Raise: stronger from the start.
static var crit_force_base: int = 150
# Raise: each critical force level gives more.
static var crit_force_step: int = 10
# How far a wide swing reaches to each side, in rock spacings: a square.
# Raise: a wide swing can catch rocks further away.
static var swing_reach: float = 1.5

# --- Structural: each change needs its own stage; the tools refuse these ----
const ROCKS_PER_SCREEN: int = 20
# How many of a floor's rocks are on screen at once; the next face shows when these break.
const ROCKS_PER_FACE: int = 10
const MAX_FLOOR: int = 30
