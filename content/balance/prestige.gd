extends RefCounted
# Reforge pay, Heirlooms and the Bench. The game only reads these. Tools may
# change single numbers for one run: set=prestige.name:value. Change a table by
# editing it here. Changing a number never takes anything owned.
#
# NOT YET SAFE TO CHANGE in a released game: the pay numbers, every Heirloom and
# Bench price, and a lower "max" on the Temper items. The save check adds up the
# Temper a save has spent at today's prices and compares it with what its
# Reforges could have paid at today's rates, so a change can reject a real save.
# That ends when saves keep their own Temper record.

# --- tunable: Reforge pay -----------------------------------------------------

# The current player level at which Reforge pays. Raise: Reforge comes later.
static var gate_level: int = 15
# Temper at the gate level. Raise: short runs pay more.
static var gate_pay: int = 8
# Temper at the anchor level; the same slope continues beyond it. Raise: higher levels pay more.
static var full_pay: int = 16
# Level at full_pay. Raise: reward grows more slowly per level, independently of floors.
static var pay_anchor_level: int = 30
# The same two for the first Reforge only. Raise: a bigger first reward.
static var first_gate_pay: int = 8
static var first_full_pay: int = 16

# --- tunable: Heirloom prices -------------------------------------------------

# Each level costs this percent of the level before. Raise: later levels cost
# much more.
static var heirloom_level_growth: int = 125
# Multiplies every Heirloom and Great Heirloom price. Raise: all of them are
# slower to buy. The Bench is not affected.
static var heirloom_price_scale: int = 1

# --- Heirlooms ----------------------------------------------------------------

# "per" is what one level adds, "max" the top level and "base" the price of the
# first level after unlocking. The names (keys) are saved, so keep them.
static var heirlooms: Dictionary = {
	"maul": {"title": "Founder's Maul", "effect": "+%d%% pickaxe damage", "per": 15, "max": 20, "base": 2},
	"compass": {"title": "Lode Compass", "effect": "+%d%% ore from every rock", "per": 10, "max": 20, "base": 2},
	"coal": {"title": "Banked Coal", "effect": "refining takes %d%% less time", "per": 4, "max": 10, "base": 3},
	"pulse": {"title": "Deep Pulse", "effect": "cleared floors refill %d%% sooner", "per": 10, "max": 5, "base": 4},
	"spring": {"title": "Coiled Mainspring", "effect": "Automatons hit %d%% harder", "per": 10, "max": 20, "base": 2},
	"ledger": {"title": "Brass Ledger", "effect": "+%d%% Cogs", "per": 10, "max": 20, "base": 2},
	"quench": {"title": "Quench Stone", "effect": "+%d%% Temper from Reforge", "per": 10, "max": 10, "base": 4},
}
# "unlock" is the price of the first level of a Great Heirloom.
static var great_heirlooms: Dictionary = {
	"anvil": {"title": "Colossus Anvil", "effect": "+%d%% Temper from Reforge", "per": 10, "max": 5, "unlock": 24, "base": 12},
	"wedge": {"title": "Siege Wedge", "effect": "guardian armour is %d lower", "per": 2, "max": 5, "unlock": 16, "base": 8},
	"dowser": {"title": "Seam Dowser", "effect": "+%d%% vein chance", "per": 10, "max": 5, "unlock": 12, "base": 6},
	"lantern": {"title": "Night Lantern", "effect": "+%d min of time away counted", "per": 30, "max": 2, "unlock": 20, "base": 30},
}

# --- Bench --------------------------------------------------------------------

# The cost of the next level is "base" times its number.
static var bench: Dictionary = {
	"lessons": {"title": "Old Lessons", "effect": "+%d%% player XP", "per": 10, "max": 10, "base": 1},
	"scales": {"title": "Honest Scales", "effect": "+%d%% Gold from selling ore", "per": 10, "max": 10, "base": 1},
	"edge": {"title": "Kept Edge", "effect": "after a Reforge the pickaxe starts +%d higher", "per": 1, "max": 8, "base": 2},
	"breaker": {"title": "Gatebreaker", "effect": "+%d%% damage to guardians", "per": 10, "max": 10, "base": 2},
	"clockwork": {"title": "Clockwork Hammer", "effect": "unlocks automatic Reforge", "per": 1, "max": 1, "base": 10},
}

# --- Historical save bounds: frozen, not tunable ------------------------------
# Floor-era saves could legitimately earn these amounts per Reforge.
const LEGACY_BASE_PAY_CEILING: int = 16
const LEGACY_BONUSED_PAY_CEILING: int = 40
# Initial target for level-based automatic Reforge; existing floor settings migrate numerically.
const LEGACY_AUTO_FLOOR_LOW: int = 15
const LEGACY_AUTO_FLOOR_HIGH: int = 30
const AUTO_LEVEL_DEFAULT: int = 20
